extends TestCase

const GAME := preload("res://tests/support/small_game.tscn")
const FRAME := 1.0 / 60.0
const LONG_GUNS: Array[int] = [1, 2, 3]
const RIFLE := 3
const BUTT_END := 0.3
const FRAMES_TO_AIM := 40

var _gun: Gun
var _switch: GunWeaponSwitch
var _camera: Camera3D


func test_right_wrist_comes_from_below_the_stock() -> void:
	_start()
	for index: int in LONG_GUNS:
		var model := _switch.models[index]
		var grips := WeaponGrips.new(model)
		var palm := model.global_transform.affine_inverse() * grips.held(WeaponGrips.HANDLE).palm
		var wrist := ArmReach.wrist_of(palm)
		assert_true(palm.origin.y < -0.035, "arma %d: mao embaixo, no punho" % index)
		assert_true(wrist.y < palm.origin.y - 0.01, "arma %d: pulso vem de baixo" % index)


func test_support_hand_holds_the_front_from_below() -> void:
	_start()
	for index: int in LONG_GUNS:
		var model := _switch.models[index]
		var grips := WeaponGrips.new(model)
		var to_model := model.global_transform.affine_inverse()
		var support := to_model * grips.held(WeaponGrips.SUPPORT).palm
		var handle := to_model * grips.held(WeaponGrips.HANDLE).palm
		assert_true(support.origin.z < handle.origin.z - 0.2, "arma %d: apoio na frente" % index)
		assert_true(support.origin.y < -0.02, "arma %d: apoio por baixo do cano" % index)


func test_long_guns_are_shouldered_when_aiming() -> void:
	_start()
	for index: int in LONG_GUNS:
		var eye := GunSight.marker(_switch.models[index])
		assert_true(eye != null, "arma %d sobe ate o olho" % index)
		assert_true(eye.position.z < BUTT_END, "arma %d: coronha no ombro" % index)


func test_rifle_reaches_the_eye_before_the_scope_opens() -> void:
	_start()
	_switch.equip(RIFLE)
	_switch.holster.amount = 0.0
	_gun.set_process(false)
	_press_aim(true)
	await tree.process_frame
	_gun.call("_update_pose_components", FRAME, _camera, true)
	assert_true(not _gun.scope_overlay.visible, "no primeiro instante a arma ainda sobe")
	assert_true(_switch.hand.model.visible, "e continua na tela")
	for frame: int in FRAMES_TO_AIM:
		_gun.call("_update_pose_components", FRAME, _camera, true)
	assert_true(_gun.scope_overlay.visible, "depois a luneta abre")
	_press_aim(false)
	await tree.process_frame
	_gun.call("_update_pose_components", FRAME, _camera, true)
	assert_true(not _gun.scope_overlay.visible, "soltar fecha a luneta")


func _press_aim(is_pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = is_pressed
	Input.parse_input_event(click)


func _start() -> void:
	var game := GAME.instantiate()
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	_camera = game.get_node("Player/Head/Camera") as Camera3D
	_gun = _camera.get_node("Gun") as Gun
	_switch = _gun.get("_switch")

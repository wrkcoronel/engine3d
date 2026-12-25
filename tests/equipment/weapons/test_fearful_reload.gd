extends TestCase

const GAME := preload("res://tests/support/small_game.tscn")
const WITH_MAGAZINE: Array[int] = [0, 2, 3]
const SEED := 3
const HAND_SLACK := 0.004
const LARGEST_SIGHT_ERROR := 0.3

var _gun: Gun
var _switch: GunWeaponSwitch
var _reloader: GunReloader
var _camera: Camera3D
var _rig: PlayerRig
var _last_step: LastStepOfFrame


func test_hand_holds_the_magazine_as_well_with_fear_as_without() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		var calm := await _slips_while_reloading(index, 0.0)
		var afraid := await _slips_while_reloading(index, 1.0)
		_assert_no_worse(afraid.x, calm.x, "arma %d: pente velho" % index)
		_assert_no_worse(afraid.y, calm.y, "arma %d: pente novo" % index)
	await tree.process_frame


func test_shot_in_the_middle_of_a_miss_seats_the_magazine() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		await _reload(index, 3)
		var reserve := _ammo().reserve
		await _wait_for_a_miss()
		var seconds := _reloader.interrupt(_gun.create_tween())
		await _wait(seconds + 0.1)
		var magazine := _switch.hand.magazine
		var distance := magazine.position.distance_to(_switch.hand.magazine_rest)
		assert_near(distance, 0.0, 0.0001, "arma %d: pente no lugar" % index)
		assert_eq(_ammo().loaded, 3, "arma %d: nao ganha bala" % index)
		assert_eq(_ammo().reserve, reserve, "arma %d: nao perde bala" % index)
		await _assert_next_reload_has_sound(index)


func test_putting_away_in_the_middle_of_a_miss_drops_the_magazine() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		await _reload(index, 3)
		await _wait_for_a_miss()
		var thrower := _reloader.swap().thrower
		var last := thrower.on_the_ground()[-1]
		_switch.put_away_weapon()
		assert_true(thrower.on_the_ground()[-1] != last, "arma %d: o novo cai" % index)
		await _wait(0.8)
		_switch.switch_to(index)
		await _wait(0.6)
		assert_true(_switch.hand.magazine.visible, "arma %d: volta com pente" % index)
		assert_eq(_ammo().loaded, 3, "arma %d: mesma municao" % index)
		await _assert_next_reload_has_sound(index)


func test_the_shot_goes_where_the_trembling_gun_points() -> void:
	await _start()
	var tremble: GunFearTremble = _gun.get("_tremble")
	var placer: GunModelPlacer = _gun.get("_placer")
	_gun.process_mode = Node.PROCESS_MODE_DISABLED
	for index: int in [0, 1, 2]:
		_hold(index)
		var marker: Marker3D = _gun.call("_current_check_marker")
		placer.place(1.0, marker, 0.0)
		var steady := _switch.hand.model.basis.orthonormalized()
		for frame: int in 200:
			tremble.update(1.0 / 60.0, 1.0, 1.0, 0.0)
			placer.add_move(tremble.position, tremble.rotation)
			placer.place(1.0, marker, 0.0)
			var turned := _switch.hand.model.basis.orthonormalized() * steady.inverse()
			var shot := tremble.sights_shift(false).basis * Vector3.FORWARD
			var error := rad_to_deg(shot.angle_to(turned * Vector3.FORWARD))
			assert_true(error < LARGEST_SIGHT_ERROR, "arma %d: errou %.2f graus" % [index, error])


func _start() -> void:
	var game := GAME.instantiate() as Node3D
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	(game.get_node("Entity") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_camera = game.get_node("Player/Head/Camera") as Camera3D
	_last_step = LastStepOfFrame.new()
	spawn(_last_step)
	_gun = _camera.get_node("Gun") as Gun
	_switch = _gun.get("_switch")
	_reloader = _gun.get("_reloader")
	_rig = _gun.get("_rig")
	await _wait(0.2)


func _hold(index: int) -> void:
	_switch.equip(index)
	_switch.holster.amount = 0.0


func _reload(index: int, loaded_rounds: int, fear := 1.0) -> void:
	_hold(index)
	_ammo().loaded = loaded_rounds
	await _wait(0.1)
	_rig.fear = fear
	_reloader.random.seed = SEED
	_gun.call("_start_reload")


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func _wait_for_swap(share: float) -> void:
	while _reloader.reloading and _reloader.steps_progress() < share:
		await tree.process_frame


func _wait_for_a_miss() -> void:
	while _reloader.reloading and _reloader.swap().misses_elapsed < 0.4:
		await tree.process_frame
	assert_true(_reloader.reloading, "esta no meio de um erro")


func _slips_while_reloading(index: int, fear: float) -> Vector2:
	_reloader.cancel()
	await _reload(index, 0, fear)
	var handling := _reloader.swap().handling
	await _wait_for_swap(handling.pull_starts_at + 0.02)
	var old_slip := await _slip_until(handling.thrown_at - 0.02)
	await _wait_for_swap(handling.leaves_pocket_at + 0.02)
	var new_slip := await _slip_until(MagazineHandling.SEATED_AT - 0.05)
	return Vector2(old_slip, new_slip)


func _slip_until(share: float) -> float:
	await _last_step.finished
	var held := _palm_in_magazine()
	var farthest := 0.0
	while _reloader.reloading and _reloader.steps_progress() < share:
		await _last_step.finished
		farthest = maxf(farthest, _palm_in_magazine().distance_to(held))
	return farthest


func _assert_no_worse(afraid: float, calm: float, label: String) -> void:
	var message := "%s soltou %.4f m, sem medo %.4f m" % [label, afraid, calm]
	assert_true(afraid < calm + HAND_SLACK, message)


func _assert_next_reload_has_sound(index: int) -> void:
	_ammo().loaded = 3
	_gun.call("_start_reload")
	var sounds: GunSounds = _gun.sounds
	assert_true(not sounds.reload.stream_paused, "arma %d: som nao fica pausado" % index)
	_reloader.cancel()


func _palm_in_magazine() -> Vector3:
	var anchor: HeldItemAnchor = _gun.get("_held_item")
	var palm := anchor.hands[HeldItemAnchor.LEFT_HAND].palm.origin
	var model := _switch.hand.model
	var in_model := model.global_transform.affine_inverse() * _switch.hand.magazine.global_transform
	var magazine_seen := model.get_global_transform_interpolated() * in_model
	return magazine_seen.affine_inverse() * palm


func _ammo() -> WeaponAmmo:
	var arsenal: GunArsenal = _gun.get("_arsenal")
	return arsenal.current_ammo()


class LastStepOfFrame:
	extends Node

	signal finished

	func _init() -> void:
		process_priority = 1000

	func _process(_delta: float) -> void:
		finished.emit()

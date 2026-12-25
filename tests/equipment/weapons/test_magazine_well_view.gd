extends TestCase

const GAME := preload("res://tests/support/small_game.tscn")
const WEAPONS_WITH_MAGAZINE: Array[int] = [0, 2, 3]
const FIELDS_OF_VIEW: Array[float] = [65.0, 80.0]
const SCREEN := Vector2(1920.0, 1080.0)
const PULLING_SHARES: Array[float] = [0.21, 0.24]
const SEATING_SHARES: Array[float] = [0.66, 0.7, 0.74]

var _gun: Gun
var _switch: GunWeaponSwitch
var _camera: Camera3D


func test_magazine_and_left_hand_are_seen_leaving_and_entering_the_gun() -> void:
	_start()
	for field_of_view: float in FIELDS_OF_VIEW:
		_camera.fov = field_of_view
		for index: int in WEAPONS_WITH_MAGAZINE:
			await _check_swap(index, field_of_view)


func test_empty_pistol_shows_the_slide_and_the_hand_on_it() -> void:
	_start()
	_camera.fov = FIELDS_OF_VIEW[0]
	await _start_empty_reload(0)
	var reloader: GunReloader = _gun.get("_reloader")
	while reloader.rack_share() < 0.45:
		await tree.create_timer(1.0 / 60.0).timeout
	var slide := _switch.hand.model.get_node(PistolSlideAction.SLIDE_PATH) as Node3D
	assert_true(slide.position.z > 0.03, "o ferrolho ainda esta puxado")
	var hands: GunHands = _gun.get("_hands")
	var travel: HandTravel = hands.get("_left")
	assert_eq(travel.contact, WeaponGrips.SLIDE, "a mao esquerda segura o ferrolho")
	_assert_in_view(slide.global_position, "ferrolho")
	_assert_in_view(_left_palm(), "mao no ferrolho")


func _start() -> void:
	var game := GAME.instantiate()
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	_gun = game.get_node("Player/Head/Camera/Gun") as Gun
	_switch = _gun.get("_switch")
	_camera = game.get_node("Player/Head/Camera") as Camera3D


func _start_empty_reload(index: int) -> void:
	_switch.equip(index)
	_switch.holster.holstered = false
	_switch.holster.amount = 0.0
	await tree.create_timer(0.3).timeout
	var arsenal: GunArsenal = _gun.get("_arsenal")
	arsenal.current_ammo().loaded = 0
	_gun.call("_start_reload")


func _check_swap(index: int, field_of_view: float) -> void:
	await _start_empty_reload(index)
	var reloader: GunReloader = _gun.get("_reloader")
	var label := "%s fov %.0f" % [_switch.hand.model.name, field_of_view]
	for share: float in PULLING_SHARES + SEATING_SHARES:
		while reloader.progress() < share:
			await tree.create_timer(1.0 / 60.0).timeout
		_assert_in_view(_magazine_center(), "%s: pente em %.2f" % [label, share])
		_assert_in_view(_left_palm(), "%s: mao em %.2f" % [label, share])
	reloader.cancel()


func _magazine_center() -> Vector3:
	var magazine := _switch.hand.magazine as MeshInstance3D
	return magazine.global_transform * magazine.get_aabb().get_center()


func _left_palm() -> Vector3:
	var anchor: HeldItemAnchor = _gun.get("_held_item")
	return anchor.hands[HeldItemAnchor.LEFT_HAND].palm.origin


func _assert_in_view(point: Vector3, label: String) -> void:
	var seen := _camera.get_global_transform_interpolated().affine_inverse() * point
	var half_height := -seen.z * tan(deg_to_rad(_camera.fov * 0.5))
	var half_width := half_height * SCREEN.x / SCREEN.y
	assert_true(seen.z < 0.0, "%s na frente da camera" % label)
	assert_true(absf(seen.y) < half_height, "%s dentro da altura da tela" % label)
	assert_true(absf(seen.x) < half_width, "%s dentro da largura da tela" % label)

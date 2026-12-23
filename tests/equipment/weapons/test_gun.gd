extends TestCase

const GAME_SCENE := "res://tests/support/small_game.tscn"
const GUN_PATH := "Player/Head/Camera/Gun"
const GUN_SCENE := "res://contexts/equipment/weapons/gun.tscn"
const WEAPON_COUNT := 4


func _spawn_gun() -> Node3D:
	var game := (load(GAME_SCENE) as PackedScene).instantiate() as Node3D
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	await tree.process_frame
	await tree.process_frame
	return game.get_node(GUN_PATH) as Node3D


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func test_every_weapon_shoots_and_reloads() -> void:
	var gun: Node3D = await _spawn_gun()
	var arsenal: GunArsenal = gun.get("_arsenal")
	var weapon_switch: GunWeaponSwitch = gun.get("_switch")
	var firing: GunFiring = gun.get("_firing")
	var cam := gun.get_viewport().get_camera_3d()
	for weapon_index: int in WEAPON_COUNT:
		weapon_switch.equip(weapon_index)
		await _wait(0.3)
		var ammo := arsenal.current_ammo()
		var before := ammo.loaded
		firing.shoot(cam, false, 0.0, 0.0)
		assert_eq(ammo.loaded, before - 1, "arma %d gastou uma bala" % weapon_index)
		await _wait(1.3)
		gun.call("_request_reload")
		var reload_time := arsenal.current_stats().reload_time
		var shells_time := arsenal.current_stats().shell_reload_time * 2.0
		await _wait(reload_time + shells_time + 0.3)
		assert_true(ammo.is_full(), "arma %d ficou cheia depois de recarregar" % weapon_index)


func test_number_keys_switch_through_all_weapons() -> void:
	var gun: Node3D = await _spawn_gun()
	var arsenal: GunArsenal = gun.get("_arsenal")
	var weapon_switch: GunWeaponSwitch = gun.get("_switch")
	for weapon_index: int in [3, 2, 1, 0]:
		weapon_switch.select(weapon_index)
		await _wait(0.9)
		assert_eq(arsenal.current_index, weapon_index, "trocou para a arma %d" % weapon_index)
		var model := weapon_switch.hand.model
		assert_true(model.visible, "a arma %d aparece na mao" % weapon_index)


func test_chamber_check_opens_the_pistol_slide() -> void:
	var gun: Node3D = await _spawn_gun()
	var check: AmmoCheck = gun.get("_check")
	var weapon_switch: GunWeaponSwitch = gun.get("_switch")
	check.start_chamber_check(false)
	await _wait(1.0)
	var slide := weapon_switch.hand.model.get_node(PistolSlideAction.SLIDE_PATH) as Node3D
	assert_true(slide.position.z > 0.02, "a corredica recua para mostrar a camara")
	await _wait(AmmoCheck.CHAMBER_CHECK_TIME + 0.5)
	assert_near(slide.position.z, 0.0, 0.002, "depois ela fecha")


func test_gun_works_alone_without_a_player() -> void:
	var scene := Node3D.new()
	var camera := Camera3D.new()
	scene.add_child(camera)
	var gun := (load(GUN_SCENE) as PackedScene).instantiate() as Node3D
	scene.add_child(gun)
	spawn(scene)
	camera.make_current()
	await tree.process_frame
	await tree.process_frame
	var arsenal: GunArsenal = gun.get("_arsenal")
	assert_true(arsenal.current_stats() != null, "arma segue de pe sem jogador")

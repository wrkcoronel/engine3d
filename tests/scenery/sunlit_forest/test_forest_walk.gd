extends TestCase

const SCENE_PATH := "res://app/forest_walk/forest_walk.tscn"


func test_forest_walk_scene() -> void:
	var scene := _open_scene()
	_check_scene_has_the_planted_forest(scene)
	await _check_gun_starts_put_away_and_can_be_drawn(scene)
	_check_campfire_sits_in_an_open_clearing(scene)
	_check_flashlight_is_on_the_chest_and_turns_off_with_f(scene)
	_check_player_starts_on_the_trail(scene)
	_check_fallen_logs_and_rocks_are_solid(scene)
	_check_pause_menu_only_has_what_exists_here(scene)


func _check_scene_has_the_planted_forest(scene: Node) -> void:
	var forest := scene.get_node("SunlitForest") as SunlitForest
	assert_true(forest.count_of("pine") > 400, "floresta com pinheiros")
	assert_true(forest.count_of("verge") > 1000, "capim na beira da trilha")


func _check_gun_starts_put_away_and_can_be_drawn(scene: Node) -> void:
	var gun := scene.get_node("Player/Head/Camera/Gun") as Gun
	var weapon_switch: GunWeaponSwitch = gun.get("_switch")
	await tree.process_frame
	await tree.process_frame
	assert_true(weapon_switch.holster.is_away(), "comeca guardada")
	assert_true(not weapon_switch.hand.model.visible, "guardada nao aparece")
	weapon_switch.select(0)
	await tree.create_timer(0.6).timeout
	assert_true(not weapon_switch.holster.holstered, "a tecla 1 saca")
	assert_true(weapon_switch.hand.model.visible, "sacada aparece")


func _check_campfire_sits_in_an_open_clearing(scene: Node) -> void:
	var forest := scene.get_node("SunlitForest") as SunlitForest
	var campfire := scene.get_node("Campfire") as Campfire
	assert_near(
		campfire.global_position.distance_to(forest.clearing_position()), 0.0, 0.01, "na clareira"
	)
	var center := forest.clearing_center()
	for node: Node in forest.get_node("Trees/Trunks").get_children():
		var trunk := node as CollisionShape3D
		var trunk_point := Vector2(trunk.position.x, trunk.position.z)
		assert_true(trunk_point.distance_to(center) > 2.5, "nenhuma arvore em cima do fogo")


func _check_flashlight_is_on_the_chest_and_turns_off_with_f(scene: Node) -> void:
	var flashlight := scene.get_node("Flashlight") as Flashlight
	assert_eq(flashlight.mount, Flashlight.Mount.CHEST, "presa no corpo")
	assert_true(flashlight.is_on(), "comeca acesa, porque a noite e um breu")
	var key := InputEventKey.new()
	key.keycode = Flashlight.TOGGLE_KEY
	key.pressed = true
	flashlight.handle_key(key)
	assert_true(not flashlight.is_on(), "a tecla F apaga")


func _check_player_starts_on_the_trail(scene: Node) -> void:
	var forest := scene.get_node("SunlitForest") as SunlitForest
	var player := scene.get_node("Player") as CharacterBody3D
	var position := Vector2(player.global_position.x, player.global_position.z)
	assert_near(forest.trail().distance_to(position), 0.0, 0.1, "comeca em cima da trilha")


func _check_pause_menu_only_has_what_exists_here(scene: Node) -> void:
	var menu := scene.get_node("PauseMenu") as PauseMenu
	assert_true(not menu.has_entity_options, "sem teleporte e sem entidade")
	var main_scene := ProjectSettings.get_setting("application/run/main_scene") as String
	assert_eq(ResourceUID.ensure_path(main_scene), SCENE_PATH, "a floresta e a cena principal")


func _open_scene() -> Node:
	var packed := load(SCENE_PATH) as PackedScene
	var scene := packed.instantiate()
	spawn(scene)
	return scene


func _check_fallen_logs_and_rocks_are_solid(scene: Node) -> void:
	var forest := scene.get_node("SunlitForest") as SunlitForest
	var solid_count := 0
	for label: String in ["log", "stump", "roots", "rock"]:
		solid_count += forest.count_of(label)
	var props := forest.get_node("Undergrowth/SolidProps")
	assert_eq(props.get_child_count(), solid_count, "cada tronco e pedra tem colisao")

extends TestCase

const FOREST_SCENE := "res://app/forest_walk/forest_walk.tscn"
const GRAB_DISTANCE := 2.0
const LONGEST_SCENE := 900
const FRAMES_TO_GRAB := 60
const FRAMES_TO_LIFT := 80
const FRAMES_TO_WIND := 185
const LANDING_GAP := 0.6
const PLACES_ALONG_TRAIL: Array[float] = [25.0, 60.0, 110.0, 150.0, 194.0]
const FACING_AWAY := PI

var _game: Node3D
var _entity: SpectralEntity
var _forest: SunlitForest
var _player: CharacterBody3D
var _health: PlayerHealth
var _rig: PlayerRig


func test_grab_throws_the_player_to_a_valid_place_along_the_trail() -> void:
	_open_forest()
	for place: float in PLACES_ALONG_TRAIL:
		await _stage_grab(_forest.standing_transform(place), 0.0)
		await _check_whole_scene("trilha %.0f m" % place)


func test_every_way_of_throwing_ends_on_the_feet() -> void:
	_open_forest()
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		_rig.captivity.forced_throw = throw
		await _stage_grab(_forest.standing_transform(194.0), 0.0)
		await _check_whole_scene("jeito %s" % PlayerCaptivity.Throw.find_key(throw))
		assert_eq(_rig.captivity.throw_style, throw, "jogado do jeito pedido")


func test_grab_from_behind() -> void:
	_open_forest()
	await _stage_grab(_forest.standing_transform(120.0), FACING_AWAY)
	await _check_whole_scene("pego por tras")


func test_grab_beside_the_invisible_wall() -> void:
	_open_forest()
	var area := _forest.walkable_area()
	for turn: float in [0.0, PI * 0.5, PI]:
		var spot := _on_ground(Vector3(area.end.x - 0.6, 0.0, 12.0))
		await _stage_grab(Transform3D(Basis(Vector3.UP, turn), spot), 0.0)
		await _check_whole_scene("parede com giro %.1f" % turn)


func test_grab_with_a_tree_behind_the_player() -> void:
	_open_forest()
	await tree.physics_frame
	var trunk := _nearest_trunk(_forest.standing_transform(150.0).origin)
	assert_true(not trunk.is_empty(), "ha um tronco perto")
	if trunk.is_empty():
		return
	var trunk_point: Vector3 = trunk["position"]
	var normal: Vector3 = trunk["normal"]
	var away := Vector3(normal.x, 0.0, normal.z).normalized()
	var beside_trunk := _on_ground(trunk_point + away * 0.6)
	await _stage_grab(Transform3D(Basis.looking_at(away), beside_trunk), 0.0)
	await _check_whole_scene("de costas para o tronco")


func test_walking_backwards_during_the_lunge_escapes() -> void:
	_open_forest()
	await _stage_grab(_forest.standing_transform(25.0), 0.0)
	_press_back_key(true)
	var was_grabbed := false
	for frame: int in FRAMES_TO_GRAB:
		await tree.physics_frame
		was_grabbed = was_grabbed or _rig.captivity.is_active()
	_press_back_key(false)
	assert_true(not was_grabbed, "quem recua escapa do bote")
	assert_eq(_health.health, PlayerHealth.MAX_HEALTH, "sem dano")


func test_player_is_released_unharmed_when_the_hunter_goes_away() -> void:
	_open_forest()
	var leave_by_region := func() -> void:
		_entity.change_region(_forest.walkable_area(), _forest.ground_height_at, 60.0)
	var leave_by_switch := func() -> void: _entity.set_entity_enabled(false)
	var leave_by_death := func() -> void: _entity.take_hit({}, Vector3.FORWARD, 100000.0)
	for leave: Callable in [leave_by_region, leave_by_switch, leave_by_death]:
		for wait: int in [FRAMES_TO_LIFT, FRAMES_TO_WIND]:
			await _stage_grab(_forest.standing_transform(110.0), 0.0)
			await _wait_until_held()
			await _wait_frames(wait)
			assert_true(_rig.captivity.is_held(), "ainda esta preso")
			leave.call()
			await _wait_until_free()
			_check_control_is_back("largado")
			assert_eq(_health.health, PlayerHealth.MAX_HEALTH, "largar nao machuca")


func test_pausing_in_the_middle_only_freezes_the_scene() -> void:
	_open_forest()
	await _stage_grab(_forest.standing_transform(60.0), 0.0)
	await _wait_until_held()
	await _wait_frames(FRAMES_TO_WIND)
	tree.paused = true
	var frozen_progress := _rig.captivity.progress
	for frame: int in 30:
		await tree.process_frame
	assert_near(_rig.captivity.progress, frozen_progress, 0.001, "cena parada na pausa")
	tree.paused = false
	await _check_whole_scene("depois da pausa")


func test_dying_in_the_fall_uses_the_death_screen() -> void:
	_open_forest()
	await _stage_grab(_forest.standing_transform(60.0), 0.0)
	_health.health = SpectralEntity.ATTACK_DAMAGE
	for frame: int in LONGEST_SCENE:
		await tree.physics_frame
		if _health.dead:
			break
	assert_true(_health.dead, "morre na queda")
	assert_true(tree.paused, "partida parada na tela de morte")
	for frame: int in 120:
		await tree.process_frame
	assert_true((_health.get_node("Message") as Control).visible, "mostra a mensagem")
	tree.paused = false


func _check_whole_scene(label: String) -> void:
	var held := false
	var clipped_frames := 0
	for frame: int in LONGEST_SCENE:
		await tree.physics_frame
		held = held or _rig.captivity.is_held()
		if held and _is_inside_something():
			clipped_frames += 1
		if held and not _rig.captivity.is_active():
			break
	assert_true(held, "%s: agarrado" % label)
	assert_eq(clipped_frames, 0, "%s: nunca dentro de arvore ou chao" % label)
	assert_eq(_health.health, 62, "%s: dano de um contato" % label)
	_check_control_is_back(label)
	var place := _player.global_position
	var area := _forest.walkable_area()
	assert_true(area.has_point(Vector2(place.x, place.z)), "%s: dentro do mapa" % label)
	var height := place.y - SunlitForest.EYE_HEIGHT - _forest.ground_height_at(place)
	assert_true(absf(height) < LANDING_GAP, "%s: no chao, sobra %.2f" % [label, height])
	var distance := place.distance_to(_entity.global_position)
	print("        %s: caiu a %.1f m do Hunter" % [label, distance])
	assert_true(distance > EntityBrain.STRIKE_RANGE, "%s: longe do proximo bote" % label)


func _check_control_is_back(label: String) -> void:
	assert_eq(_rig.captivity.state, PlayerCaptivity.State.FREE, "%s: controle volta" % label)
	assert_true(_rig.camera.position.is_zero_approx(), "%s: camera no lugar" % label)
	assert_true(_rig.camera.rotation.is_zero_approx(), "%s: camera sem giro" % label)
	assert_true(_player.get_collision_exceptions().is_empty(), "%s: volta a colidir" % label)


func _is_inside_something() -> bool:
	var body_core := CapsuleShape3D.new()
	body_core.radius = 0.3
	body_core.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body_core
	query.transform = Transform3D(Basis.IDENTITY, _player.global_position)
	query.collision_mask = 1
	query.exclude = [_entity.get_rid(), _player.get_rid()]
	return not _player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _open_forest() -> void:
	_game = (load(FOREST_SCENE) as PackedScene).instantiate() as Node3D
	spawn(_game)
	_entity = _game.get_node("Entity") as SpectralEntity
	_forest = _game.get_node("SunlitForest") as SunlitForest
	_player = _game.get_node("Player") as CharacterBody3D
	_health = _game.get_node("Health") as PlayerHealth
	_rig = _player.get_node("Rig") as PlayerRig


func _stage_grab(place: Transform3D, player_turn: float) -> void:
	_entity.change_region(_forest.walkable_area(), _forest.ground_height_at, 60.0)
	_entity.set_entity_enabled(true)
	_entity.set_hunter(false)
	_entity.set_hunter(true)
	_health.health = PlayerHealth.MAX_HEALTH
	_player.global_transform = place
	_player.velocity = Vector3.ZERO
	await tree.physics_frame
	var hunter_place := place.origin - place.basis.z * GRAB_DISTANCE
	hunter_place.y = _forest.ground_height_at(hunter_place) + 0.08
	_entity.global_position = hunter_place
	_entity.rotation.y = place.basis.get_euler().y + PI
	_player.rotate_y(player_turn)
	var brain: EntityBrain = _entity.get("_brain")
	brain.mode = EntityState.Mode.ATTACK
	brain.mode_timer = EntityBrain.CHASE_MAX
	brain.relentless = true


func _wait_until_held() -> void:
	for frame: int in FRAMES_TO_GRAB:
		await tree.physics_frame
		if _rig.captivity.is_held():
			return


func _wait_until_free() -> void:
	for frame: int in LONGEST_SCENE:
		await tree.physics_frame
		if not _rig.captivity.is_active():
			return


func _wait_frames(frames: int) -> void:
	for frame: int in frames:
		await tree.physics_frame


func _press_back_key(pressed: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_S
	key.keycode = KEY_S
	key.pressed = pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()


func _on_ground(point: Vector3) -> Vector3:
	return Vector3(point.x, _forest.ground_height_at(point) + SunlitForest.EYE_HEIGHT, point.z)


func _nearest_trunk(from: Vector3) -> Dictionary:
	var space := _player.get_world_3d().direct_space_state
	var nearest := {}
	var nearest_distance := INF
	for step: int in 48:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, step * TAU / 48.0)
		var query := PhysicsRayQueryParameters3D.create(from, from + direction * 25.0, 1)
		query.exclude = [_entity.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty() or absf((hit["normal"] as Vector3).y) > 0.2:
			continue
		var distance := from.distance_to(hit["position"] as Vector3)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = hit
	return nearest

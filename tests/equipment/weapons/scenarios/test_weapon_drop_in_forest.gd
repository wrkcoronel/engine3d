extends TestCase

const FOREST_SCENE := "res://app/forest_walk/forest_walk.tscn"
const THROW_SPEED := 7.2
const THROW_LIFT := 3.0
const HELD_HEIGHT := 1.1
const THROWS := 24
const LONGEST_WAIT_FRAMES := 600
const FARTHEST_WALK := 9.0
const PLAYER_RADIUS := 0.4
const PLACES_AROUND := 16

var _forest: SunlitForest
var _player: CharacterBody3D
var _rig: PlayerRig
var _drop: GunDrop
var _switch: GunWeaponSwitch


func _start() -> void:
	var game := (load(FOREST_SCENE) as PackedScene).instantiate()
	spawn(game)
	var entity := game.get_node("Entity") as SpectralEntity
	entity.process_mode = Node.PROCESS_MODE_DISABLED
	_forest = game.get_node("SunlitForest") as SunlitForest
	_player = game.get_node("Player") as CharacterBody3D
	_rig = _player.get_node("Rig") as PlayerRig
	var gun := game.get_node("Player/Head/Camera/Gun") as Gun
	_drop = gun.get("_drop")
	_switch = gun.get("_switch")
	var random: RandomNumberGenerator = _drop.get("_random")
	random.seed = 5


func _throw_from(place: Transform3D, weapon_index: int) -> DroppedWeapon:
	_player.global_transform = place.translated(Vector3.UP * HELD_HEIGHT)
	_player.reset_physics_interpolation()
	_switch.take_from_ground(weapon_index)
	await tree.physics_frame
	await tree.physics_frame
	var backwards := _player.global_basis.z
	_rig.captivity.throw_away(backwards * THROW_SPEED + Vector3.UP * THROW_LIFT)
	return _drop.lying_weapons()[-1]


func _wait_for_both(weapon: DroppedWeapon) -> void:
	for frame: int in LONGEST_WAIT_FRAMES:
		await tree.physics_frame
		if weapon.is_resting() and not _rig.captivity.is_active():
			return


func _can_stand_near(weapon: DroppedWeapon) -> bool:
	for reach: float in [0.5, 0.9, 1.3]:
		for place: int in PLACES_AROUND:
			var side := Vector3.FORWARD.rotated(Vector3.UP, TAU * place / PLACES_AROUND)
			if _can_stand_at(weapon.global_position + side * reach, weapon):
				return true
	return false


func _can_stand_at(spot: Vector3, weapon: DroppedWeapon) -> bool:
	var feet := Vector3(spot.x, _forest.ground_height_at(spot), spot.z)
	if feet.distance_to(weapon.global_position) > GunDrop.PICK_UP_DISTANCE:
		return false
	var capsule := CapsuleShape3D.new()
	capsule.radius = PLAYER_RADIUS
	capsule.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 1.05)
	query.collision_mask = 1
	return _player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func test_weapon_always_lies_within_reach_of_the_thrown_player() -> void:
	await _start()
	var trail_length := _forest.trail().length()
	var total_distance := 0.0
	for index: int in THROWS:
		var along := lerpf(6.0, trail_length - 1.0, float(index) / (THROWS - 1))
		var turned := Basis(Vector3.UP, TAU * index / 7.0)
		var place := _forest.standing_transform(along) * Transform3D(turned)
		var weapon: DroppedWeapon = await _throw_from(place, index % 4)
		await _wait_for_both(weapon)
		var ground := _forest.ground_height_at(weapon.global_position)
		var offset := weapon.global_position - _player.global_position
		var distance := Vector2(offset.x, offset.z).length()
		total_distance += distance
		assert_true(weapon.is_resting(), "arremesso %d: a arma parou" % index)
		assert_true(distance < FARTHEST_WALK, "arremesso %d: perto (%.1f m)" % [index, distance])
		assert_near(weapon.global_position.y, ground, 0.6, "arremesso %d: no chao" % index)
		var inside := _forest.walkable_area().has_point(
			Vector2(weapon.global_position.x, weapon.global_position.z)
		)
		assert_true(inside, "arremesso %d: dentro da area" % index)
		assert_true(_can_stand_near(weapon), "arremesso %d: da para chegar nela" % index)
	print("        distancia media ate a arma: %.1f m" % (total_distance / THROWS))


func test_weapon_thrown_at_the_edge_stays_inside() -> void:
	await _start()
	var area := _forest.walkable_area()
	var corner := area.position + Vector2(1.5, 1.5)
	var ground := _forest.ground_height_at(Vector3(corner.x, 0.0, corner.y))
	var outwards := Vector3(1.0, 0.0, 1.0).normalized()
	for weapon_index: int in 4:
		var spot := Vector3(corner.x, ground + SunlitForest.EYE_HEIGHT, corner.y)
		var place := Transform3D(Basis.looking_at(outwards), spot)
		var weapon: DroppedWeapon = await _throw_from(place, weapon_index)
		await _wait_for_both(weapon)
		var landed := Vector2(weapon.global_position.x, weapon.global_position.z)
		assert_true(area.has_point(landed), "arma %d nao sai da area" % weapon_index)

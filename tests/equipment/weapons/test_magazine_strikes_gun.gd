extends TestCase

const GAME := preload("res://tests/support/small_game.tscn")
const WITH_MAGAZINE: Array[int] = [0, 2, 3]
const FRAMES_PER_MISS := 24
const FARTHEST_LOOK := 0.15
const TOUCHING := 0.004
const CLEARLY_AWAY := 0.03
const DEEPEST_OVERLAP := 0.003
const SAMPLES_PER_EDGE := 3

var _switch: GunWeaponSwitch
var _camera: Camera3D
var _gun_mesh: TriangleMesh
var _magazine_points: PackedVector3Array


func test_every_miss_really_hits_the_gun_and_comes_back() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		_hold(index)
		for miss: int in ReloadFumble.MOST_MISSES:
			var gap_while_touching := _widest_gap(miss, _touching_shares())
			var gap_after := _widest_gap(miss, _shares_between(0.0, 1.0))
			var label := "arma %d erro %d" % [index, miss]
			assert_true(gap_while_touching < TOUCHING, "%s: a %.4f m" % [label, gap_while_touching])
			assert_true(gap_after > CLEARLY_AWAY, "%s: volta %.4f m" % [label, gap_after])


func test_the_magazine_does_not_go_through_the_gun() -> void:
	await _start()
	for index: int in WITH_MAGAZINE:
		_hold(index)
		for share: float in _touching_shares():
			var gap := _gap_at(0, share, Vector3.ZERO)
			assert_true(gap > -DEEPEST_OVERLAP, "arma %d: atravessou %.4f m" % [index, -gap])


func _widest_gap(miss: int, shares: Array[float]) -> float:
	var widest := -INF
	var hand_shake := Vector3(0.02, 0.02, 0.0)
	for share: float in shares:
		widest = maxf(widest, _gap_at(miss, share, hand_shake))
	return widest


func _gap_at(miss: int, share: float, hand_shake: Vector3) -> float:
	var swap := _swap_at(miss, share)
	swap.place(_camera, 0, hand_shake)
	var magazine := _switch.hand.magazine
	var gun := magazine.get_parent() as Node3D
	var in_gun := gun.global_transform.affine_inverse() * magazine.global_transform
	var toward_gun := -swap.handling.well_axis
	var look_from := swap.handling.well_axis * FARTHEST_LOOK
	var nearest := INF
	for point: Vector3 in _magazine_points:
		var start := in_gun * point + look_from
		var hit := _gun_mesh.intersect_ray(start, toward_gun)
		if hit.is_empty():
			continue
		var hit_position: Vector3 = hit.position
		nearest = minf(nearest, start.distance_to(hit_position) - FARTHEST_LOOK)
	return nearest


func _swap_at(miss: int, share: float) -> MagazineSwap:
	var swap := MagazineSwap.new()
	swap.attach(_switch.hand.model, _switch.hand.magazine, _switch.hand.magazine_rest)
	swap.handling = MagazineHandling.of(_switch.current_weapon().action)
	swap.set("_old_is_gone", true)
	swap.progress = swap.handling.reaches_well_at
	swap.misses_elapsed = miss + share
	return swap


func _touching_shares() -> Array[float]:
	return _shares_between(ReloadFumble.TOUCHES_AT, ReloadFumble.SLIDES_UNTIL)


func _shares_between(first: float, last: float) -> Array[float]:
	var shares: Array[float] = []
	for frame: int in FRAMES_PER_MISS:
		var along := float(frame) / FRAMES_PER_MISS
		shares.append(lerpf(first, last, along))
	return shares


func _start() -> void:
	var game := GAME.instantiate() as Node3D
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	_camera = game.get_node("Player/Head/Camera") as Camera3D
	var gun := _camera.get_node("Gun") as Gun
	_switch = gun.get("_switch")
	await tree.process_frame
	gun.process_mode = Node.PROCESS_MODE_DISABLED


func _hold(index: int) -> void:
	_switch.equip(index)
	var magazine := _switch.hand.magazine as MeshInstance3D
	var gun := magazine.get_parent() as Node3D
	var gun_faces := PackedVector3Array()
	for node: Node in _switch.hand.model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part == magazine or magazine.is_ancestor_of(part) or not part.is_visible_in_tree():
			continue
		var in_gun := gun.global_transform.affine_inverse() * part.global_transform
		gun_faces.append_array(in_gun * part.mesh.get_faces())
	_gun_mesh = TriangleMesh.new()
	_gun_mesh.create_from_faces(gun_faces)
	_magazine_points = _points_on(magazine.mesh.get_faces())


func _points_on(faces: PackedVector3Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for corner: int in range(0, faces.size(), 3):
		var first_edge := faces[corner + 1] - faces[corner]
		var second_edge := faces[corner + 2] - faces[corner]
		for first: int in SAMPLES_PER_EDGE:
			for second: int in SAMPLES_PER_EDGE - first:
				var along_first := first_edge * first / (SAMPLES_PER_EDGE - 1.0)
				var along_second := second_edge * second / (SAMPLES_PER_EDGE - 1.0)
				points.append(faces[corner] + along_first + along_second)
	return points

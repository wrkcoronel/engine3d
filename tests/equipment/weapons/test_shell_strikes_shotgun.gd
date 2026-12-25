extends TestCase

const GAME := preload("res://tests/support/small_game.tscn")
const SHOTGUN := 1
const SIDES: Array[float] = [-1.0, 1.0]
const TOUCHING_SHARES: Array[float] = [0.35, 0.42, 0.5, 0.58]
const FARTHEST_LOOK := 0.12
const TOUCHING := 0.003
const CLEARLY_AWAY := 0.03

var _camera: Camera3D
var _body: Node3D
var _shell: Node3D
var _shell_points := PackedVector3Array()
var _gun_mesh := TriangleMesh.new()


func test_every_missed_shell_really_hits_the_shotgun() -> void:
	await _start()
	for side: float in SIDES:
		for share: float in TOUCHING_SHARES:
			var gap := _gap_at(share, side)
			assert_true(absf(gap) < TOUCHING, "lado %d parte %.2f: a %.4f m" % [side, share, gap])
		assert_true(_gap_at(0.0, side) > CLEARLY_AWAY, "comeca afastado")
		assert_true(_gap_at(1.0, side) > CLEARLY_AWAY, "volta para tentar de novo")


func _gap_at(share: float, side: float) -> float:
	var pose := GunReloadPose.new()
	pose.shell_miss = share
	pose.slip_side = side
	var hovering := ShellReload.shell_place(_camera, _body, ShellReload.HOVERS_AT)
	var toward_gun := (hovering.basis * ShellReload.MISS_REACH).normalized()
	var place := hovering * ShellReload.missed_offset(pose)
	var nearest := INF
	for point: Vector3 in _shell_points:
		var start := place * point - toward_gun * FARTHEST_LOOK
		var hit := _gun_mesh.intersect_ray(start, toward_gun)
		if hit.is_empty():
			continue
		var hit_position: Vector3 = hit.position
		nearest = minf(nearest, start.distance_to(hit_position) - FARTHEST_LOOK)
	return nearest


func _start() -> void:
	var game := GAME.instantiate() as Node3D
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	_camera = game.get_node("Player/Head/Camera") as Camera3D
	var gun := _camera.get_node("Gun") as Gun
	var switch: GunWeaponSwitch = gun.get("_switch")
	switch.equip(SHOTGUN)
	await tree.process_frame
	gun.process_mode = Node.PROCESS_MODE_DISABLED
	_shell = switch.hand.model.get_node(ShellReload.SHELL_PATH) as Node3D
	_body = _shell.get_parent() as Node3D
	_shell_points = _faces_of(_shell, _shell)
	_remember_gun_shape(switch.hand.model)


func _remember_gun_shape(model: Node3D) -> void:
	var tube_mouth := model.get_node(ShellReload.TUBE_MOUTH_PATH) as Node3D
	_shell.visible = false
	tube_mouth.visible = false
	_gun_mesh.create_from_faces(_visible_faces_of(model, _body))


func _visible_faces_of(root: Node3D, space: Node3D) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.is_visible_in_tree():
			faces.append_array(_faces_in(part, space))
	return faces


func _faces_of(root: Node3D, space: Node3D) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		faces.append_array(_faces_in(node as MeshInstance3D, space))
	return faces


func _faces_in(part: MeshInstance3D, space: Node3D) -> PackedVector3Array:
	var in_space := space.global_transform.affine_inverse() * part.global_transform
	return in_space * part.mesh.get_faces()

extends TestCase

const HUNTER := preload("res://contexts/characters/entity/models/hunter/hunter.glb")
const INFLUENCES := 4
const FULL_WEIGHT := 65535
const FARTHEST_FROM_WRIST := 0.5
const MOST_STRETCH := 0.025

var _hand: PackedInt32Array
var _places := {}


func test_closed_hand_keeps_its_shape() -> void:
	var model := HUNTER.instantiate() as Node3D
	spawn(model)
	var fingers := HunterFingers.new(model)
	var hide := model.get_node(HunterFingers.SKELETON_PATH + "/Corpo") as MeshInstance3D
	_check_weights(fingers.hand_skin)
	for amount: float in [0.0, 0.5, 1.0]:
		fingers.curl(amount)
		_pose_hand(hide, fingers.hand_skin)
		assert_true(_places.size() > 1000, "a mao tem malha")
		assert_true(_farthest_from_wrist(hide) < FARTHEST_FROM_WRIST, "nada longe do pulso")
		var stretch := _most_stretched_edge(hide)
		assert_true(stretch < MOST_STRETCH, "malha esticada %.3f m, dedo %.1f" % [stretch, amount])


func _check_weights(skin: PackedByteArray) -> void:
	var worst := 0
	for vertex: int in floori(skin.size() / float(HunterFingers.BYTES_PER_VERTEX)):
		var total := 0
		for influence: int in INFLUENCES:
			total += _weight(skin, vertex, influence)
		worst = maxi(worst, absi(total - FULL_WEIGHT))
	assert_true(worst <= INFLUENCES, "a soma dos pesos e sempre 1")


func _pose_hand(hide: MeshInstance3D, skin: PackedByteArray) -> void:
	_places.clear()
	var skeleton := hide.get_parent() as Skeleton3D
	var matrices: Array[Transform3D] = []
	var hand_binds: Array[int] = []
	for bind: int in hide.skin.get_bind_count():
		var bone_name := hide.skin.get_bind_name(bind)
		var bone := skeleton.find_bone(bone_name)
		matrices.append(skeleton.get_bone_global_pose(bone) * hide.skin.get_bind_pose(bind))
		if bone_name == HunterFingers.WRIST_BONE or String(bone_name).contains("Dedo"):
			hand_binds.append(bind)
		if bone_name == HunterFingers.THUMB_BONE:
			hand_binds.append(bind)
	var vertices: PackedVector3Array = hide.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for vertex: int in vertices.size():
		var first_byte := vertex * HunterFingers.BYTES_PER_VERTEX
		if not hand_binds.has(skin.decode_u16(first_byte)):
			continue
		var place := Vector3.ZERO
		for influence: int in INFLUENCES:
			var bind := skin.decode_u16(first_byte + influence * 2)
			var weight := _weight(skin, vertex, influence) / float(FULL_WEIGHT)
			place += matrices[bind] * vertices[vertex] * weight
		_places[vertex] = place


func _farthest_from_wrist(hide: MeshInstance3D) -> float:
	var skeleton := hide.get_parent() as Skeleton3D
	var wrist_bone := skeleton.find_bone(HunterFingers.WRIST_BONE)
	var wrist := skeleton.get_bone_global_pose(wrist_bone).origin
	var farthest := 0.0
	for vertex: int in _places:
		var place: Vector3 = _places[vertex]
		farthest = maxf(farthest, place.distance_to(wrist))
	return farthest


func _most_stretched_edge(hide: MeshInstance3D) -> float:
	var indices: PackedInt32Array = hide.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var vertices: PackedVector3Array = hide.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var most_stretch := 0.0
	for corner: int in indices.size():
		var next := corner + 1
		if corner % 3 == 2:
			next = corner - 2
		if not _places.has(indices[corner]) or not _places.has(indices[next]):
			continue
		var from: Vector3 = _places[indices[corner]]
		var to: Vector3 = _places[indices[next]]
		var resting := vertices[indices[corner]].distance_to(vertices[indices[next]])
		most_stretch = maxf(most_stretch, from.distance_to(to) - resting)
	return most_stretch


func _weight(skin: PackedByteArray, vertex: int, influence: int) -> int:
	var first_byte := vertex * HunterFingers.BYTES_PER_VERTEX
	return skin.decode_u16(first_byte + HunterFingers.WEIGHTS_OFFSET + influence * 2)

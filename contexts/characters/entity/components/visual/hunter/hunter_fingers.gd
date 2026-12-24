class_name HunterFingers
extends RefCounted

const SKELETON_PATH := "Esqueleto/Skeleton3D"
const HIDE_NAME := "Corpo"
const WRIST_BONE := "osso_PulsoDireito"
const FINGER_BONE := "osso_DedoDireito%d"
const THUMB_BONE := "osso_PolegarDireito"
const JOINT_DEPTHS: Array[float] = [0.115, 0.25, 0.35]
const JOINT_CURLS: Array[float] = [0.1, 0.8, 1.7]
const JOINT_SOFTNESS := 0.02
const THUMB_ROOT := Vector3(0.082, 0.1, 0.024)
const THUMB_LINE: Array[Vector3] = [
	Vector3(0.03, 0.025, 0.008),
	Vector3(0.082, 0.1, 0.024),
	Vector3(0.094, 0.17, 0.046),
	Vector3(0.092, 0.215, 0.066),
	Vector3(0.084, 0.25, 0.1),
]
const FIRST_FINGER_LINE: Array[Vector3] = [
	Vector3(0.022, 0.01, 0.0),
	Vector3(0.05, 0.115, 0.0),
	Vector3(0.061, 0.24, -0.004),
	Vector3(0.068, 0.34, 0.024),
	Vector3(0.07, 0.44, 0.085),
]
const THUMB_CURL := 0.9
const BYTES_PER_VERTEX := 16
const WEIGHTS_OFFSET := 8
const FULL_WEIGHT := 65535.0

var hand_skin := PackedByteArray()

var _skeleton: Skeleton3D
var _bones: Array[int] = []
var _thumb := -1
var _wrist_place := Vector3.ZERO


func _init(model: Node3D) -> void:
	_skeleton = model.get_node(SKELETON_PATH) as Skeleton3D
	var wrist := _skeleton.find_bone(WRIST_BONE)
	_wrist_place = _skeleton.get_bone_global_rest(wrist).origin
	var parent := wrist
	for index: int in JOINT_DEPTHS.size():
		var joint := _wrist_place + HunterGrip.FINGERS * JOINT_DEPTHS[index]
		parent = _add_bone(FINGER_BONE % index, parent, joint)
		_bones.append(parent)
	_thumb = _add_bone(THUMB_BONE, wrist, _from_hand_space(THUMB_ROOT))
	_attach_hide()


func curl(amount: float) -> void:
	var finger_axis := HunterGrip.FINGERS.cross(HunterGrip.PALM).normalized()
	for index: int in _bones.size():
		_bend(_bones[index], finger_axis, JOINT_CURLS[index] * amount)
	var thumb_axis := HunterGrip.THUMB.cross(HunterGrip.PALM).normalized()
	_bend(_thumb, thumb_axis, THUMB_CURL * amount)


func _bend(bone: int, axis: Vector3, angle: float) -> void:
	var rest := _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(bone, rest * Quaternion(axis, angle))


func _add_bone(bone_name: String, parent: int, place: Vector3) -> int:
	var bone := _skeleton.add_bone(bone_name)
	var parent_rest := _skeleton.get_bone_global_rest(parent)
	_skeleton.set_bone_parent(bone, parent)
	_skeleton.set_bone_rest(bone, parent_rest.affine_inverse() * Transform3D(Basis(), place))
	_skeleton.reset_bone_pose(bone)
	return bone


func _attach_hide() -> void:
	var hide := _skeleton.get_node(HIDE_NAME) as MeshInstance3D
	var skin := hide.skin.duplicate() as Skin
	var wrist_bind := _bind_of(skin, WRIST_BONE)
	var binds: Array[int] = [wrist_bind]
	for bone: int in _bones + [_thumb]:
		var inverse_rest := _skeleton.get_bone_global_rest(bone).affine_inverse()
		binds.append(skin.get_bind_count())
		skin.add_named_bind(_skeleton.get_bone_name(bone), inverse_rest)
	var mesh := hide.mesh.duplicate() as ArrayMesh
	_give_hand_to_fingers(mesh, binds)
	hide.mesh = mesh
	hide.skin = skin


func _bind_of(skin: Skin, bone_name: String) -> int:
	for bind: int in skin.get_bind_count():
		if skin.get_bind_name(bind) == bone_name:
			return bind
	return -1


func _give_hand_to_fingers(mesh: ArrayMesh, binds: Array[int]) -> void:
	var surface := RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	var skin_bytes: PackedByteArray = surface["skin_data"]
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for vertex: int in vertices.size():
		var first_byte := vertex * BYTES_PER_VERTEX
		if skin_bytes.decode_u16(first_byte) != binds[0]:
			continue
		var place := _to_hand_space(vertices[vertex])
		if _is_thumb(place):
			var thumb_share := _share_past(THUMB_ROOT.y, place.y)
			_weigh(skin_bytes, first_byte, binds[0], binds[-1], thumb_share)
			continue
		for index: int in JOINT_DEPTHS.size():
			var share := _share_past(JOINT_DEPTHS[index], place.y)
			if share > 0.0:
				_weigh(skin_bytes, first_byte, binds[index], binds[index + 1], share)
	mesh.surface_update_skin_region(0, 0, skin_bytes)
	hand_skin = skin_bytes


func _weigh(bytes: PackedByteArray, first_byte: int, near: int, far: int, share: float) -> void:
	var far_weight := roundi(share * FULL_WEIGHT)
	var near_weight := roundi(FULL_WEIGHT) - far_weight
	bytes.encode_u16(first_byte, near)
	bytes.encode_u16(first_byte + 2, far)
	bytes.encode_u16(first_byte + WEIGHTS_OFFSET, near_weight)
	bytes.encode_u16(first_byte + WEIGHTS_OFFSET + 2, far_weight)


func _is_thumb(place: Vector3) -> bool:
	return _distance_to(THUMB_LINE, place) < _distance_to(FIRST_FINGER_LINE, place)


func _distance_to(line: Array[Vector3], place: Vector3) -> float:
	var nearest := INF
	for index: int in range(1, line.size()):
		var point := Geometry3D.get_closest_point_to_segment(place, line[index - 1], line[index])
		nearest = minf(nearest, point.distance_to(place))
	return nearest


func _share_past(joint_depth: float, depth: float) -> float:
	return smoothstep(joint_depth - JOINT_SOFTNESS, joint_depth + JOINT_SOFTNESS, depth)


func _to_hand_space(point: Vector3) -> Vector3:
	var offset := point - _wrist_place
	return Vector3(
		offset.dot(HunterGrip.THUMB), offset.dot(HunterGrip.FINGERS), offset.dot(HunterGrip.PALM)
	)


func _from_hand_space(place: Vector3) -> Vector3:
	var offset := HunterGrip.THUMB * place.x + HunterGrip.FINGERS * place.y
	return _wrist_place + offset + HunterGrip.PALM * place.z

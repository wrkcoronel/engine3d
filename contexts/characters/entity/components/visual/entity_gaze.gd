class_name EntityGaze
extends SkeletonModifier3D

const HEAD_BONE := "Cabeça"
const TURN_SPEED := 7.0
const WIDEST_YAW := 1.25
const WIDEST_PITCH := 0.8

var _yaw := 0.0
var _pitch := 0.0


static func angles_toward(offset: Vector3) -> Vector2:
	var flat_distance := Vector2(offset.x, offset.z).length()
	var yaw := atan2(offset.x, offset.z)
	var pitch := -atan2(offset.y, flat_distance)
	var limited_yaw := clampf(yaw, -WIDEST_YAW, WIDEST_YAW)
	var limited_pitch := clampf(pitch, -WIDEST_PITCH, WIDEST_PITCH)
	return Vector2(limited_yaw, limited_pitch)


func _process_modification_with_delta(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var skeleton := get_skeleton()
	var head := skeleton.find_bone(HEAD_BONE)
	var pose := skeleton.get_bone_global_pose(head)
	var offset := skeleton.to_local(camera.global_position) - pose.origin
	var wanted := angles_toward(offset)
	var smoothing := 1.0 - exp(-TURN_SPEED * delta)
	_yaw = lerpf(_yaw, wanted.x, smoothing)
	_pitch = lerpf(_pitch, wanted.y, smoothing)
	var looking := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	var rest := skeleton.get_bone_global_rest(head)
	pose.basis = looking * rest.basis
	skeleton.set_bone_global_pose(head, pose)

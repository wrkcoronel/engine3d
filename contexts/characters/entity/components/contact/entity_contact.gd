class_name EntityContact
extends RefCounted

const EYES_ABOVE_NECK := 0.27
const REACH_PITCH := -0.4
const REACH_YAW := 0.3
const REACH_DROP := -0.16
const HOOK_DEPTH := 0.5
const REACH_ELBOW := Vector3(0.6, -1.0, 0.0)
const HANGING_HAND := Vector3(0.6, 1.25, 0.15)
const REACH_TAKES_ARM := 0.3
const WITHDRAW_FREES_ARM := 0.7
const LONGEST_REACH := 1.7
const REACH_EASING := 0.6
const FASTEST_AIM_STEP := 0.05

var hand_target := Vector3.ZERO
var hand_weight := 0.0
var hand_is_empty := false
var hand_turn := 0.0
var elbow_direction := Vector3.DOWN
var finger_curl := 0.0
var other_hand_target := Vector3.ZERO
var other_hand_weight := 0.0
var other_elbow_direction := Vector3.DOWN
var chest_pitch := 0.0
var chest_yaw := 0.0
var chest_roll := 0.0
var hip_drop := 0.0

var _aimed_neck := Vector3.INF
var _last_share := 0.0


func reach_for(entity: Node3D, rig: PlayerRig, share: float) -> void:
	var reached := lerpf(share, smoothstep(0.0, 1.0, share), REACH_EASING)
	var neck := _follow_neck(neck_of(rig))
	var hanging := to_world(entity.global_position, entity.rotation.y, HANGING_HAND)
	neck = hanging + (neck - hanging).limit_length(LONGEST_REACH)
	var hook := hanging.lerp(neck, 0.5) + Vector3.DOWN * HOOK_DEPTH
	hand_target = KeyedTrack.arc(hanging, hook, neck, reached)
	var arm_share := REACH_TAKES_ARM
	if share < _last_share:
		arm_share = WITHDRAW_FREES_ARM
	_last_share = share
	hand_weight = smoothstep(0.0, arm_share, share)
	hand_turn = reached
	elbow_direction = to_world(Vector3.ZERO, entity.rotation.y, REACH_ELBOW)
	chest_pitch = REACH_PITCH * reached
	chest_yaw = REACH_YAW * reached
	hip_drop = REACH_DROP * reached


func _follow_neck(neck: Vector3) -> Vector3:
	if not _aimed_neck.is_finite():
		_aimed_neck = neck
	_aimed_neck = _aimed_neck.move_toward(neck, FASTEST_AIM_STEP)
	return _aimed_neck


func begin(_entity: CharacterBody3D, _rig: PlayerRig) -> void:
	pass


func advance(_delta: float) -> bool:
	return true


func finish() -> void:
	pass


func show_gripping_arm(_wrist: Vector3, _elbow: Vector3) -> void:
	pass


static func to_world(origin: Vector3, facing: float, place: Vector3) -> Vector3:
	var local := Vector3(place.x, place.y, -place.z)
	return origin + Basis(Vector3.UP, facing) * local


static func neck_of(rig: PlayerRig) -> Vector3:
	return rig.camera.global_position + Vector3.DOWN * EYES_ABOVE_NECK

class_name OldCarDriverArms
extends Node3D

enum Place { STEERING_WHEEL, GEAR_KNOB, HANDBRAKE }

const SKELETON_PATH := "Esqueleto/Skeleton3D"
const MATERIALS: Dictionary[String, Material] = {
	"Pele": PlayerArms.SKIN_MATERIAL,
	"Unhas": PlayerArms.NAIL_MATERIAL,
	"Manga": PlayerArms.SLEEVE_MATERIAL,
}
const MOVE_SECONDS := 0.2

var right_hand_place := Place.STEERING_WHEEL

var _bones: Array[ArmBones] = []
var _departure := HandPose.new()
var _last_right_pose := HandPose.new()
var _clock := MOVE_SECONDS

@onready var _skeleton := $Model.get_node(SKELETON_PATH) as Skeleton3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for mesh_name: String in MATERIALS:
		var mesh := _skeleton.get_node(mesh_name) as MeshInstance3D
		mesh.material_override = MATERIALS[mesh_name]
		mesh.custom_aabb = PlayerArms.LARGEST_REACH
		mesh.layers = CarTireFx.NOT_SEEN_BY_DECALS_LAYER
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: int in ArmSide.BOTH:
		_bones.append(ArmBones.new(_skeleton, side))


func send_right_hand_to(place: Place) -> void:
	if place == right_hand_place:
		return
	right_hand_place = place
	_departure = _last_right_pose
	_clock = 0.0


func is_right_hand_on(place: Place) -> bool:
	return right_hand_place == place and _clock >= MOVE_SECONDS


func update(left_pose: HandPose, right_pose: HandPose, delta: float) -> void:
	_clock += delta
	var arrived := smoothstep(0.0, MOVE_SECONDS, _clock)
	_last_right_pose = _departure.blended_with(right_pose, arrived)
	_reach(ArmSide.LEFT, left_pose)
	_reach(ArmSide.RIGHT, _last_right_pose)


func _reach(side: int, pose_in_car: HandPose) -> void:
	var pose := pose_in_car.moved_by(transform.affine_inverse())
	var wrist := ArmReach.wrist_of(pose.palm)
	var shoulder := ArmReach.shoulder_in_view(side)
	var reach := ArmReach.toward(shoulder, wrist, pose.elbow_direction)
	_bones[side].apply(reach, pose.palm.basis, pose.fingers)

class_name PlayerArms
extends Node3D

const GROUP := "player_arms"
const HELD_ITEM_LAYER := 2
const SKELETON_PATH := "Model/Esqueleto/Skeleton3D"
const SKIN_MATERIAL := preload("res://contexts/characters/player/arms/materials/arm_skin.tres")
const NAIL_MATERIAL := preload("res://contexts/characters/player/arms/materials/arm_nail.tres")
const SLEEVE_MATERIAL := preload("res://contexts/characters/player/arms/materials/arm_sleeve.tres")
const LARGEST_REACH := AABB(Vector3(-1.5, -1.5, -1.5), Vector3(3.0, 3.0, 3.0))
const SMALLEST_WEIGHT := 0.001
const AFTER_HELD_ITEMS := 100
const HEALTH_NAME := "Health"

var _bones: Array[ArmBones] = []
var _sources: Array[HandPoseSource] = []
var _context := HandPoseContext.new()

@onready var _skeleton: Skeleton3D = get_node(SKELETON_PATH)


static func find(tree: SceneTree) -> PlayerArms:
	return tree.get_first_node_in_group(GROUP) as PlayerArms


func _ready() -> void:
	add_to_group(GROUP)
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = AFTER_HELD_ITEMS
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_dress("Pele", SKIN_MATERIAL)
	_dress("Unhas", NAIL_MATERIAL)
	_dress("Manga", SLEEVE_MATERIAL)
	for side: int in ArmSide.BOTH:
		_bones.append(ArmBones.new(_skeleton, side))
	add_source(WeaponHands.new())
	add_source(CaptiveHands.new())


func add_source(source: HandPoseSource) -> void:
	_sources.append(source)


func remove_source(source: HandPoseSource) -> void:
	_sources.erase(source)


func _process(delta: float) -> void:
	if get_tree().paused:
		_hide_when_dead()
		return
	_context.rig = PlayerRig.find(get_tree())
	if _context.rig == null or not _context.rig.is_ready():
		visible = false
		return
	var camera := _context.rig.camera
	_context.view = camera.get_global_transform_interpolated()
	_context.smoothing_shift = _context.view * camera.global_transform.affine_inverse()
	_context.delta = delta
	_context.tree = get_tree()
	_context.world = get_world_3d()
	for source: HandPoseSource in _sources:
		source.update(_context)
	_show_hands(_context.rig.body.visible)


func _hide_when_dead() -> void:
	if _context.rig == null or not is_instance_valid(_context.rig):
		return
	var game := _context.rig.body.get_parent()
	var health := game.get_node_or_null(HEALTH_NAME) as PlayerHealth
	if health != null and health.dead:
		visible = false


func _show_hands(is_player_visible: bool) -> void:
	var poses: Array[HandPose] = [mixed_pose(ArmSide.LEFT), mixed_pose(ArmSide.RIGHT)]
	var is_any_raised := poses[0].weight + poses[1].weight > SMALLEST_WEIGHT
	visible = is_player_visible and is_any_raised
	if not visible:
		for bones: ArmBones in _bones:
			bones.forget_twist()
		return
	global_transform = _context.view
	var to_view := _context.view.affine_inverse()
	for side: int in ArmSide.BOTH:
		var pose := poses[side].moved_by(to_view)
		var wrist := ArmReach.wrist_of(pose.palm)
		var shoulder := ArmReach.shoulder_in_view(side) + pose.shoulder_shift
		var reach := ArmReach.toward(shoulder, wrist, pose.elbow_direction)
		_bones[side].apply(reach, pose.palm.basis, pose.fingers)


func mixed_pose(side: int) -> HandPose:
	var pose := RestingHands.pose(side).moved_by(_context.view)
	for source: HandPoseSource in _sources:
		var wanted := source.hands[side]
		if wanted.weight <= SMALLEST_WEIGHT:
			continue
		var highest_weight := maxf(pose.weight, wanted.weight)
		pose = pose.blended_with(wanted, wanted.weight)
		pose.weight = highest_weight
	return pose


func _dress(mesh_name: String, material: Material) -> void:
	var mesh := _skeleton.get_node(mesh_name) as MeshInstance3D
	mesh.material_override = material
	mesh.layers = HELD_ITEM_LAYER
	mesh.custom_aabb = LARGEST_REACH

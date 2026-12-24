class_name HunterHide
extends RefCounted

const HIDE_MATERIAL := preload("res://contexts/characters/entity/materials/hunter_hide.tres")
const FUR_MATERIAL := preload("res://contexts/characters/entity/materials/hunter_fur.tres")
const SKELETON_PATH := "Esqueleto/Skeleton3D"
const HIDE_NAME := "Corpo"
const FUR_NAME := "Pelagem"
const EYE_NAMES: Array[String] = ["OlhoEsquerdo", "OlhoDireito"]
const BONE_PREFIX := "osso_"
const LARGEST_REACH := AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 6.0, 6.0))

var _model: Node3D
var _skeleton: Skeleton3D
var _pivots: Array[Node3D] = []
var _bones_from_pivots: Array[Transform3D] = []


func _init(model: Node3D) -> void:
	_model = model
	_skeleton = model.get_node(SKELETON_PATH) as Skeleton3D
	_dress(HIDE_NAME, HIDE_MATERIAL)
	_dress(FUR_NAME, FUR_MATERIAL)
	for eye_name: String in EYE_NAMES:
		var eye := model.find_child(eye_name) as MeshInstance3D
		eye.material_override = EntitySkin.eye_material()
	_match_bones_to_pivots()


func follow_pivots() -> void:
	for bone: int in _pivots.size():
		var pivot_pose := _in_skeleton(_pivots[bone])
		_skeleton.set_bone_global_pose(bone, pivot_pose * _bones_from_pivots[bone])


func _dress(mesh_name: String, material: Material) -> void:
	var skin := _skeleton.get_node(mesh_name) as MeshInstance3D
	skin.material_override = material
	skin.custom_aabb = LARGEST_REACH


func _match_bones_to_pivots() -> void:
	for bone: int in _skeleton.get_bone_count():
		var pivot := _pivot_of(_skeleton.get_bone_name(bone))
		var pivot_rest := _in_skeleton(pivot)
		var bone_rest := _skeleton.get_bone_global_rest(bone)
		_pivots.append(pivot)
		_bones_from_pivots.append(pivot_rest.affine_inverse() * bone_rest)


func _pivot_of(bone_name: String) -> Node3D:
	var pivot_name := bone_name.trim_prefix(BONE_PREFIX)
	var pivot := _model.find_child(pivot_name) as Node3D
	if pivot == null:
		return _model
	return pivot


func _in_skeleton(pivot: Node3D) -> Transform3D:
	var pose := Transform3D.IDENTITY
	var node := pivot
	while node != _model:
		pose = node.transform * pose
		node = node.get_parent() as Node3D
	var skeleton_place := (_skeleton.get_parent() as Node3D).transform * _skeleton.transform
	return skeleton_place.affine_inverse() * pose

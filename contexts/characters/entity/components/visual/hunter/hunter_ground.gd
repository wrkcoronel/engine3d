class_name HunterGround
extends RefCounted

const PROBE_UP := .8
const PROBE_DOWN := 1.8

var _body: CharacterBody3D
var _ignored: Array[RID] = []


func _init(body: CharacterBody3D, ignored: Array[RID]) -> void:
	_body = body
	_ignored = ignored


func ankle_point(position: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
		position + Vector3.UP * PROBE_UP, position + Vector3.DOWN * PROBE_DOWN
	)
	query.exclude = [_body.get_rid()] + _ignored
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return position
	var hit_position := hit["position"] as Vector3
	var ankle_height: float = HunterMotionValues.BODY.ankle_height
	return Vector3(position.x, hit_position.y + ankle_height, position.z)

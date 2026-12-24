class_name BeamGlareGuard
extends RefCounted

const CLOSEST_SURFACE := 0.3
const COMFORTABLE_DISTANCE := 1.8
const DIMMEST_SHARE := 0.28
const ADAPTATION_SPEED := 3.0

var share := 1.0


static func share_at(distance: float) -> float:
	var comfort := smoothstep(CLOSEST_SURFACE, COMFORTABLE_DISTANCE, distance)
	return lerpf(DIMMEST_SHARE, 1.0, comfort)


static func distance_ahead(lamp: Node3D, holder: CollisionObject3D) -> float:
	var start := lamp.global_position
	var end := start - lamp.global_basis.z * COMFORTABLE_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(start, end)
	if holder != null:
		query.exclude = [holder.get_rid()]
	var hit := lamp.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return COMFORTABLE_DISTANCE
	var surface: Vector3 = hit["position"]
	return start.distance_to(surface)


func share_after(delta: float, distance: float) -> float:
	share = move_toward(share, share_at(distance), ADAPTATION_SPEED * delta)
	return share

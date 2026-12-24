class_name GroundSpot
extends RefCounted

const GROUND_LAYER := 1
const RAY_ABOVE := 0.3
const RAY_BELOW := 1.6
const FLATTEST_NORMAL := 0.5
const MIDDLE_OF_HAND := 0.015
const HALF_HAND_THICKNESS := 0.018

var place := Vector3.ZERO
var normal := Vector3.UP


static func below(point: Vector3, fallback_height: float, world: World3D) -> GroundSpot:
	var spot := GroundSpot.new()
	spot.place = Vector3(point.x, fallback_height, point.z)
	var from := point + Vector3.UP * RAY_ABOVE
	var to := point + Vector3.DOWN * RAY_BELOW
	var query := PhysicsRayQueryParameters3D.create(from, to, GROUND_LAYER)
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return spot
	var hit_normal: Vector3 = hit.normal
	spot.place = hit.position
	if hit_normal.y > FLATTEST_NORMAL:
		spot.normal = hit_normal
	return spot


func palm_down(heading: Vector3, height: float, elbow: Vector3, fingers: FingerPose) -> HandPose:
	var orientation := HandPose.palm_facing(heading.slide(normal), normal)
	return HandPose.create(place + normal * height, orientation, elbow, fingers)


func palm_up(heading: Vector3, height: float, elbow: Vector3, fingers: FingerPose) -> HandPose:
	var orientation := HandPose.palm_facing(heading.slide(normal), -normal)
	return HandPose.create(place + normal * height, orientation, elbow, fingers)


func lifted(pose: HandPose) -> HandPose:
	var back_up := pose.palm.basis.y.dot(normal)
	var clearance := MIDDLE_OF_HAND - HALF_HAND_THICKNESS * back_up
	var height := (pose.palm.origin - place).dot(normal)
	if height < clearance:
		pose.palm.origin += normal * (clearance - height)
	return pose

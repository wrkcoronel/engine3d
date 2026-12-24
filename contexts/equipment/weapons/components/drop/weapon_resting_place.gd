class_name WeaponRestingPlace
extends RefCounted

const WORLD_MASK := 1
const SEARCH_UP := 0.6
const SEARCH_DOWN := 20.0
const END_SHARE := 0.4
const TALLEST_STEP := 0.35
const SINK_IN_THE_GROUND := 0.008
const ROOM_ABOVE_GROUND := 0.22
const ROOM_THICKNESS := 0.12
const HEADINGS := 8

var _space: PhysicsDirectSpaceState3D
var _ignored: Array[RID]


func _init(space: PhysicsDirectSpaceState3D, ignored: Array[RID] = []) -> void:
	_space = space
	_ignored = ignored


func has_ground_below(point: Vector3) -> bool:
	return not _hit_below(point).is_empty()


func below(weapon: Transform3D, size: Vector3) -> Transform3D:
	for turn: int in HEADINGS:
		var place := _lying_at(weapon.origin, _turned(weapon.basis, turn), size)
		if has_room(place, size):
			return place
	return _lying_at(weapon.origin, weapon.basis, size)


func has_room(place: Transform3D, size: Vector3) -> bool:
	var room := BoxShape3D.new()
	room.size = Vector3(ROOM_THICKNESS, size.y, size.z)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.transform = place.translated(Vector3.UP * ROOM_ABOVE_GROUND)
	query.collision_mask = WORLD_MASK
	query.exclude = _ignored
	return _space.intersect_shape(query, 1).is_empty()


static func flat_heading(basis: Basis) -> Vector3:
	var forward := Vector3(basis.z.x, 0.0, basis.z.z)
	if forward.length() < 0.1:
		forward = Vector3(basis.y.x, 0.0, basis.y.z)
	return forward.normalized()


static func lying_basis(basis: Basis, along_ground: Vector3, normal: Vector3) -> Basis:
	var forward := along_ground.normalized()
	var side := (normal - forward * normal.dot(forward)).normalized()
	if basis.x.y < 0.0:
		side = -side
	return Basis(side, forward.cross(side), forward)


func _turned(basis: Basis, turn: int) -> Basis:
	return Basis(Vector3.UP, PI * turn / HEADINGS) * basis


func _lying_at(origin: Vector3, basis: Basis, size: Vector3) -> Transform3D:
	var hit := _hit_below(origin)
	if hit.is_empty():
		return Transform3D(basis, origin)
	var center: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var half_way := flat_heading(basis) * size.z * END_SHARE
	var front := _ground_near(center + half_way)
	var back := _ground_near(center - half_way)
	var lying := lying_basis(basis, front - back, normal)
	var middle := front.lerp(back, 0.5)
	var lift := size.x * 0.5 - SINK_IN_THE_GROUND
	return Transform3D(lying, middle + normal * lift)


func _ground_near(point: Vector3) -> Vector3:
	var hit := _hit_below(point)
	if hit.is_empty():
		return point
	var ground: Vector3 = hit["position"]
	if absf(ground.y - point.y) > TALLEST_STEP:
		return point
	return ground


func _hit_below(point: Vector3) -> Dictionary:
	var top := point + Vector3.UP * SEARCH_UP
	var bottom := point + Vector3.DOWN * SEARCH_DOWN
	var query := PhysicsRayQueryParameters3D.create(top, bottom, WORLD_MASK, _ignored)
	return _space.intersect_ray(query)

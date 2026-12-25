class_name Street
extends Node3D

const FAR_SIDE := 1.0
const NEAR_SIDE := -1.0
const LAMP_GAP := 0.9
const POLE_GAP := 1.9
const FIRST_POLE_AFTER_OPENING := 4.5

@export var lamp_spacing := 17.0
@export var pole_spacing := 25.0
@export var opening_width := 5.0

var _path: Curve2D
var _ground_height: Callable
var _half_width := 0.0
var _opening := Vector2.ZERO


func build(
	path: Curve2D,
	surface_height: Callable,
	ground_height: Callable,
	half_width: float,
	opening: Vector2
) -> void:
	_path = path
	_ground_height = ground_height
	_half_width = half_width
	_opening = opening
	add_child(RoadSurface.build(path, surface_height, half_width))
	_place_lamps()
	_place_poles()


func light_the_way(places: Array[Transform3D]) -> void:
	for place: Transform3D in places:
		var lamp := StreetLamp.new()
		lamp.transform = global_transform.affine_inverse() * place
		add_child(lamp)


func lamps() -> Array[StreetLamp]:
	var found: Array[StreetLamp] = []
	for child: Node in get_children():
		if child is StreetLamp:
			found.append(child as StreetLamp)
	return found


func _place_lamps() -> void:
	var opening_along := _path.get_closest_offset(_opening)
	var first := fmod(opening_along, lamp_spacing)
	for index: int in _count_from(first, lamp_spacing):
		var lamp := StreetLamp.new()
		lamp.transform = _roadside(first + index * lamp_spacing, FAR_SIDE, LAMP_GAP)
		add_child(lamp)


func _place_poles() -> void:
	var opening_along := _path.get_closest_offset(_opening)
	var first := fmod(opening_along + FIRST_POLE_AFTER_OPENING, pole_spacing)
	var placements: Array[Transform3D] = []
	for index: int in _count_from(first, pole_spacing):
		var placement := _roadside(first + index * pole_spacing, NEAR_SIDE, POLE_GAP)
		if _is_in_the_opening(placement.origin):
			continue
		placements.append(placement.rotated_local(Vector3.UP, PI * 0.5))
	add_child(PowerLine.build(placements))


func _count_from(first: float, spacing: float) -> int:
	return floori((_path.get_baked_length() - first) / spacing) + 1


func _is_in_the_opening(place: Vector3) -> bool:
	return absf(place.x - _opening.x) < opening_width * 0.5


func _roadside(distance_along: float, side: float, gap: float) -> Transform3D:
	var direction := RoadSurface.direction_at(_path, distance_along)
	var outward := direction.orthogonal() * side
	var point := _path.sample_baked(distance_along) + outward * (_half_width + gap)
	var place := Vector3(point.x, 0.0, point.y)
	place.y = _ground_height.call(place) as float
	var facing_road := Vector3(-outward.x, 0.0, -outward.y)
	return Transform3D(Basis.looking_at(facing_road), place)

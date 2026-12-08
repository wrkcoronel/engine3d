class_name HouseOpening
extends RefCounted

enum Wall { FRONT, BACK, WEST, EAST }

var wall: Wall
var label: String
var along_center: float
var width: float
var sill: float
var height: float


func _init(
	on_wall: Wall,
	opening_label: String,
	center: float,
	opening_width: float,
	sill_height: float,
	opening_height: float
) -> void:
	wall = on_wall
	label = opening_label
	along_center = center
	width = opening_width
	sill = sill_height
	height = opening_height


func along_min() -> float:
	return along_center - width * 0.5


func along_max() -> float:
	return along_center + width * 0.5


func bottom_y() -> float:
	return HouseLayout.FLOOR_TOP + sill


func top_y() -> float:
	return bottom_y() + height


func is_door() -> bool:
	return sill <= 0.0


func hole() -> Rect2:
	return Rect2(along_min(), bottom_y(), width, height)

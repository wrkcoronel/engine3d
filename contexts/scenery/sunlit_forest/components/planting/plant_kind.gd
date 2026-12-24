class_name PlantKind
extends RefCounted

const TREE_SINK_DEPTH := 0.28

var label := ""
var near_meshes: Array[String] = []
var mid_meshes: Array[String] = []
var far_meshes: Array[String] = []
var amount := 0
var spacing := 0.0
var closest_to_trail := 0.0
var farthest_from_trail := INF
var patchiness := 0.0
var smallest_scale := 1.0
var largest_scale := 1.0
var most_lean_degrees := 0.0
var sink_depth := 0.0
var near_distance := 20.0
var mid_distance := 45.0
var far_distance := 60.0
var trunk_radius := 0.0
var casts_shadow := true
var mid_casts_shadow := false
var follows_slope := false
var is_solid := false
var hides_things := false


func _init(plant_label: String, near: Array[String], mid: Array[String]) -> void:
	label = plant_label
	near_meshes = near
	mid_meshes = mid


func with_amount(plant_amount: int, plant_spacing: float) -> PlantKind:
	amount = plant_amount
	spacing = plant_spacing
	return self


func with_trail_band(closest: float, farthest: float) -> PlantKind:
	closest_to_trail = closest
	farthest_from_trail = farthest
	return self


func with_scale(smallest: float, largest: float) -> PlantKind:
	smallest_scale = smallest
	largest_scale = largest
	return self


func with_view(near: float, far: float) -> PlantKind:
	near_distance = near
	far_distance = far
	return self


func with_patchiness(share: float) -> PlantKind:
	patchiness = share
	return self


func with_far_meshes(far: Array[String], mid_view_distance: float) -> PlantKind:
	far_meshes = far
	mid_distance = mid_view_distance
	return self


func as_tree(radius: float, lean_degrees: float) -> PlantKind:
	trunk_radius = radius
	most_lean_degrees = lean_degrees
	mid_casts_shadow = true
	sink_depth = TREE_SINK_DEPTH
	return self


func as_ground_cover() -> PlantKind:
	casts_shadow = false
	follows_slope = true
	sink_depth = 0.03
	return self


func as_hiding_place() -> PlantKind:
	hides_things = true
	return self


func is_tree() -> bool:
	return trunk_radius > 0.0

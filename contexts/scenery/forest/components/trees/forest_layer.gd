class_name ForestLayer
extends RefCounted

var label := ""
var count := 0
var spacing := 1.0
var meshes: Array[ArrayMesh] = []
var far_meshes: Array[ArrayMesh] = []
var material: Material
var near_distance := 30.0
var far_distance := 0.0
var min_scale := 1.0
var max_scale := 1.0
var sink_depth := 0.0
var follows_slope := false
var casts_shadow := false
var collision_radius := 0.0
var collision_height := 0.0


func has_far_level() -> bool:
	return not far_meshes.is_empty()


func has_collision() -> bool:
	return collision_radius > 0.0

extends Node3D


func _ready() -> void:
	_place_bonfire_in_forest()
	_cut_pool_hole()


func _place_bonfire_in_forest() -> void:
	var forest := get_node_or_null("Forest") as Forest
	var bonfire := get_node_or_null("Bonfire") as Node3D
	if forest == null or bonfire == null:
		return
	bonfire.global_position = forest.clearing_world_position()


func _cut_pool_hole() -> void:
	var floor_body := get_node_or_null("World/Floor") as StaticBody3D
	var motel_env := get_node_or_null("MotelEnvironment") as Node3D
	if floor_body == null or motel_env == null:
		return
	var local_hole := PoolWaterVolume.basin_rect()
	var world_offset := Vector2(motel_env.global_position.x, motel_env.global_position.z)
	var world_hole := Rect2(local_hole.position + world_offset, local_hole.size)
	FloorCutout.cut_hole(floor_body, world_hole)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reload_scene"):
		get_tree().reload_current_scene()

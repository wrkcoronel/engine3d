class_name PlantStreamer
extends Node3D

const LOAD_MARGIN := 6.0
const UNLOAD_MARGIN := 10.0
const GROUPS_PER_FRAME := 1200
const TELEPORT_DISTANCE := 4.0
const TILE_SIZE := 28.0
const SWEEP_MARGIN := 14.0

var _groups: Array[PlantGroup] = []
var _groups_by_tile := {}
var _farthest_view := 0.0
var _nearby: Array[PlantGroup] = []
var _next_group := 0
var _last_viewer := Vector3.INF


func add_groups(groups: Array[PlantGroup]) -> void:
	_groups.append_array(groups)
	for group: PlantGroup in groups:
		_farthest_view = maxf(_farthest_view, group.view_end)
		_remember_tile(group)


func group_count() -> int:
	return _groups.size()


func shown_count() -> int:
	return get_child_count()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var viewer := to_local(camera.global_position)
	var jumped := viewer.distance_to(_last_viewer) > TELEPORT_DISTANCE
	_last_viewer = viewer
	if jumped:
		show_around(viewer)
		return
	sweep_nearby(viewer)


func show_around(viewer: Vector3) -> void:
	for group: PlantGroup in _groups:
		_refresh(group, viewer)
	_nearby.clear()
	_next_group = 0


func sweep_nearby(viewer: Vector3) -> void:
	if _next_group >= _nearby.size():
		_nearby = _groups_near(viewer)
		_next_group = 0
	var sweep_end := mini(_next_group + GROUPS_PER_FRAME, _nearby.size())
	for index: int in range(_next_group, sweep_end):
		_refresh(_nearby[index], viewer)
	_next_group = sweep_end


func _groups_near(viewer: Vector3) -> Array[PlantGroup]:
	var tile_reach := TILE_SIZE * 0.5 * sqrt(2.0)
	var reach := _farthest_view + UNLOAD_MARGIN + SWEEP_MARGIN + tile_reach
	var viewer_point := Vector2(viewer.x, viewer.z)
	var found: Array[PlantGroup] = []
	for tile: Vector2i in _groups_by_tile:
		var tile_center := (Vector2(tile) + Vector2.ONE * 0.5) * TILE_SIZE
		if tile_center.distance_to(viewer_point) > reach:
			continue
		var tile_groups: Array[PlantGroup] = _groups_by_tile[tile]
		found.append_array(tile_groups)
	return found


func _remember_tile(group: PlantGroup) -> void:
	var tile := ForestScatter.cell_of(Vector2(group.origin.x, group.origin.z), TILE_SIZE)
	if not _groups_by_tile.has(tile):
		var no_groups: Array[PlantGroup] = []
		_groups_by_tile[tile] = no_groups
	var tile_groups: Array[PlantGroup] = _groups_by_tile[tile]
	tile_groups.append(group)


func _refresh(group: PlantGroup, viewer: Vector3) -> void:
	var distance := group.distance_to(viewer)
	if group.is_shown():
		if distance > group.view_end + UNLOAD_MARGIN:
			group.remove()
		return
	if distance < group.view_end + LOAD_MARGIN:
		group.show_in(self)

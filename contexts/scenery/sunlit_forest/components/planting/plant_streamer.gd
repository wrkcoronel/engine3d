class_name PlantStreamer
extends Node3D

const LOAD_MARGIN := 6.0
const UNLOAD_MARGIN := 10.0
const GROUPS_PER_FRAME := 1200
const TELEPORT_DISTANCE := 4.0

var _groups: Array[PlantGroup] = []
var _next_group := 0
var _last_viewer := Vector3.INF


func add_groups(groups: Array[PlantGroup]) -> void:
	_groups.append_array(groups)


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
	for _step: int in mini(GROUPS_PER_FRAME, _groups.size()):
		_next_group = (_next_group + 1) % _groups.size()
		_refresh(_groups[_next_group], viewer)


func show_around(viewer: Vector3) -> void:
	for group: PlantGroup in _groups:
		_refresh(group, viewer)


func _refresh(group: PlantGroup, viewer: Vector3) -> void:
	var distance := group.distance_to(viewer)
	if group.is_shown():
		if distance > group.view_end + UNLOAD_MARGIN:
			group.remove()
		return
	if distance < group.view_end + LOAD_MARGIN:
		group.show_in(self)

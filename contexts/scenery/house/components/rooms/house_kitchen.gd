class_name HouseKitchen
extends RefCounted

const KICK_HEIGHT := 0.1
const CABINET_DEPTH := 0.6
const COUNTER_HEIGHT := 0.9
const COUNTER_THICKNESS := 0.04
const COUNTER_OVERHANG := 0.04
const DOOR_THICKNESS := 0.018
const UPPER_DEPTH := 0.33
const UPPER_BOTTOM := 1.42
const SINK_SPAN := Vector2(-0.47, 0.37)
const SINK_DEPTH_SPAN := Vector2(-1.98, -1.52)
const PENINSULA_X := Vector2(-1.62, -1.0)
const PENINSULA_END_Z := -0.35
const BACK_RUN_X := Vector2(-1.0, 1.8)
const STOVE_X := Vector2(0.75, 1.51)


static func build(parts: HouseParts) -> void:
	_add_back_cabinets(parts)
	_add_peninsula(parts)
	_add_counters(parts)
	_add_backsplash(parts)
	_add_sink(parts)
	_add_upper_cabinets(parts)
	_add_peninsula_uppers(parts)


static func counter_top() -> float:
	return HouseLayout.FLOOR_TOP + COUNTER_HEIGHT


static func back_face() -> float:
	return HouseLayout.inner_min_z()


static func door_front(
	parts: HouseParts, center: Vector3, door_size: Vector2, facing: Vector3, knob_offset: Vector2
) -> void:
	var sideways := Vector3(facing.z, 0.0, -facing.x)
	var facing_axis := facing.abs()
	var sideways_axis := sideways.abs()
	var slab := (
		sideways_axis * door_size.x + Vector3.UP * door_size.y + facing_axis * DOOR_THICKNESS
	)
	var slab_center := center + facing * DOOR_THICKNESS * 0.5
	parts.box("wood_cabinet", slab_center, slab)
	var panel_size := sideways_axis * (door_size.x - 0.08) + Vector3.UP * (door_size.y - 0.08)
	var panel := panel_size + facing_axis * 0.008
	parts.box("wood_cabinet", slab_center + facing * 0.012, panel)
	var knob_point := slab_center + sideways * knob_offset.x + Vector3.UP * knob_offset.y
	parts.ball("brass", knob_point + facing * 0.022, 0.014)


static func _add_back_cabinets(parts: HouseParts) -> void:
	_base_run(parts, Vector2(BACK_RUN_X.x, SINK_SPAN.x - 0.08), 1)
	_base_run(parts, Vector2(SINK_SPAN.x - 0.08, SINK_SPAN.y + 0.08), 2, 0.16)
	_base_run(parts, Vector2(SINK_SPAN.y + 0.08, STOVE_X.x), 1)
	_base_run(parts, Vector2(STOVE_X.y, BACK_RUN_X.y), 1)


static func _base_run(
	parts: HouseParts, x_span: Vector2, door_count: int, box_drop: float = 0.0
) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var front_z := back_face() + CABINET_DEPTH
	var under_counter := counter_top() - COUNTER_THICKNESS
	var box_low := Vector3(x_span.x, floor_top + KICK_HEIGHT, back_face())
	var box_high := Vector3(x_span.y, under_counter - box_drop, front_z)
	parts.span("wood_cabinet", box_low, box_high)
	if box_drop > 0.0:
		var apron_low := Vector3(x_span.x, box_high.y, front_z - 0.02)
		parts.span("wood_cabinet", apron_low, Vector3(x_span.y, under_counter, front_z))
	var kick_low := Vector3(x_span.x, floor_top, back_face())
	var kick_high := Vector3(x_span.y, floor_top + KICK_HEIGHT, front_z - 0.06)
	parts.span("shadow_black", kick_low, kick_high)
	var solid_low := Vector3(x_span.x, floor_top, back_face())
	var solid_high := Vector3(x_span.y, under_counter, front_z)
	parts.collider((solid_low + solid_high) * 0.5, solid_high - solid_low)
	var door_width := (x_span.y - x_span.x) / float(door_count)
	var drawer_y := counter_top() - COUNTER_THICKNESS - 0.09
	var door_y := floor_top + KICK_HEIGHT + 0.31
	for door_index: int in range(door_count):
		var door_x := x_span.x + door_width * (float(door_index) + 0.5)
		var drawer_center := Vector3(door_x, drawer_y, front_z)
		door_front(
			parts, drawer_center, Vector2(door_width - 0.03, 0.13), Vector3.BACK, Vector2.ZERO
		)
		var door_center := Vector3(door_x, door_y, front_z)
		var knob := Vector2(door_width * 0.35, 0.22)
		if door_index % 2 == 1:
			knob.x = -knob.x
		door_front(parts, door_center, Vector2(door_width - 0.03, 0.58), Vector3.BACK, knob)


static func _add_peninsula(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var low := Vector3(PENINSULA_X.x, floor_top + KICK_HEIGHT, back_face())
	var high := Vector3(PENINSULA_X.y, counter_top() - COUNTER_THICKNESS, PENINSULA_END_Z)
	parts.span("wood_cabinet", low, high)
	var solid_low := Vector3(PENINSULA_X.x, floor_top, back_face())
	parts.collider((solid_low + high) * 0.5, high - solid_low)
	var kick_low := Vector3(PENINSULA_X.x + 0.05, floor_top, back_face())
	var kick_high := Vector3(PENINSULA_X.y - 0.05, floor_top + KICK_HEIGHT, PENINSULA_END_Z - 0.05)
	parts.span("shadow_black", kick_low, kick_high)
	var free_start := back_face() + CABINET_DEPTH + 0.02
	var door_width := (PENINSULA_END_Z - free_start) * 0.5
	for door_index: int in range(2):
		var door_z := free_start + door_width * (float(door_index) + 0.5)
		var door_center := Vector3(PENINSULA_X.y, floor_top + KICK_HEIGHT + 0.36, door_z)
		var knob := Vector2(door_width * 0.35 * (1.0 - float(door_index) * 2.0), 0.25)
		door_front(parts, door_center, Vector2(door_width - 0.03, 0.66), Vector3.RIGHT, knob)
	var paneling_height := counter_top() - floor_top - 0.12
	var paneling_length := PENINSULA_END_Z - back_face()
	var paneling_z := (back_face() + PENINSULA_END_Z) * 0.5
	var paneling_center := Vector3(PENINSULA_X.x - 0.006, floor_top + 0.43, paneling_z)
	parts.box("wood_post", paneling_center, Vector3(0.012, paneling_height, paneling_length))


static func _add_counters(parts: HouseParts) -> void:
	var top := counter_top()
	var bottom := top - COUNTER_THICKNESS
	var front_z := back_face() + CABINET_DEPTH + COUNTER_OVERHANG
	_counter(parts, Vector3(BACK_RUN_X.x, bottom, back_face()), Vector3(SINK_SPAN.x, top, front_z))
	_counter(parts, Vector3(SINK_SPAN.y, bottom, back_face()), Vector3(STOVE_X.x, top, front_z))
	_counter(parts, Vector3(STOVE_X.y, bottom, back_face()), Vector3(BACK_RUN_X.y, top, front_z))
	_counter(
		parts,
		Vector3(SINK_SPAN.x, bottom, back_face()),
		Vector3(SINK_SPAN.y, top, SINK_DEPTH_SPAN.x)
	)
	_counter(
		parts, Vector3(SINK_SPAN.x, bottom, SINK_DEPTH_SPAN.y), Vector3(SINK_SPAN.y, top, front_z)
	)
	var peninsula_low := Vector3(PENINSULA_X.x - COUNTER_OVERHANG, bottom, back_face())
	var peninsula_high := Vector3(PENINSULA_X.y + 0.02, top, PENINSULA_END_Z + COUNTER_OVERHANG)
	_counter(parts, peninsula_low, peninsula_high)
	var edge_center := Vector3((BACK_RUN_X.x + STOVE_X.x) * 0.5, top - 0.02, front_z + 0.006)
	parts.box("trim_aluminum", edge_center, Vector3(STOVE_X.x - BACK_RUN_X.x, 0.04, 0.012))


static func _counter(parts: HouseParts, low: Vector3, high: Vector3) -> void:
	parts.solid_span("counter", low, high)


static func _add_backsplash(parts: HouseParts) -> void:
	var top := counter_top()
	var low := Vector3(PENINSULA_X.x, top, back_face())
	var high := Vector3(BACK_RUN_X.y, top + 0.3, back_face() + 0.008)
	parts.span("backsplash", low, high)


static func _add_sink(parts: HouseParts) -> void:
	var top := counter_top()
	var basin_bottom := top - 0.18
	var left_basin := Vector2(SINK_SPAN.x + 0.02, -0.06)
	var right_basin := Vector2(-0.02, SINK_SPAN.y - 0.02)
	var basin_depth := Vector2(SINK_DEPTH_SPAN.x + 0.02, SINK_DEPTH_SPAN.y - 0.02)
	for basin: Vector2 in [left_basin, right_basin]:
		_basin(parts, basin, basin_depth, basin_bottom)
	var divider_low := Vector3(-0.06, basin_bottom, SINK_DEPTH_SPAN.x)
	parts.span("porcelain", divider_low, Vector3(-0.02, top, SINK_DEPTH_SPAN.y))
	_add_sink_rim(parts, top)
	_add_faucet(parts, top)


static func _add_sink_rim(parts: HouseParts, top: float) -> void:
	var rim_top := top + 0.006
	var outer_low := Vector3(SINK_SPAN.x - 0.01, top, SINK_DEPTH_SPAN.x - 0.01)
	var outer_high := Vector3(SINK_SPAN.y + 0.01, rim_top, SINK_DEPTH_SPAN.y + 0.01)
	var inner_low := Vector3(SINK_SPAN.x + 0.02, top, SINK_DEPTH_SPAN.x + 0.02)
	var inner_high := Vector3(SINK_SPAN.y - 0.02, rim_top, SINK_DEPTH_SPAN.y - 0.02)
	parts.span("porcelain", outer_low, Vector3(outer_high.x, rim_top, inner_low.z))
	parts.span("porcelain", Vector3(outer_low.x, top, inner_high.z), outer_high)
	var left_high := Vector3(inner_low.x, rim_top, inner_high.z)
	parts.span("porcelain", Vector3(outer_low.x, top, inner_low.z), left_high)
	var right_low := Vector3(inner_high.x, top, inner_low.z)
	parts.span("porcelain", right_low, Vector3(outer_high.x, rim_top, inner_high.z))


static func _basin(parts: HouseParts, x_span: Vector2, z_span: Vector2, bottom: float) -> void:
	var top := counter_top()
	var wall := 0.01
	var low := Vector3(x_span.x, bottom, z_span.x)
	parts.span("porcelain", low, Vector3(x_span.y, bottom + wall, z_span.y))
	parts.span("porcelain", low, Vector3(x_span.y, top, z_span.x + wall))
	parts.span("porcelain", low, Vector3(x_span.x + wall, top, z_span.y))
	var far_corner := Vector3(x_span.y, top, z_span.y)
	parts.span("porcelain", Vector3(x_span.x, bottom, z_span.y - wall), far_corner)
	parts.span("porcelain", Vector3(x_span.y - wall, bottom, z_span.x), far_corner)
	var drain := Vector3((x_span.x + x_span.y) * 0.5, bottom + wall, (z_span.x + z_span.y) * 0.5)
	parts.cylinder("shadow_black", drain, 0.04, 0.003)


static func _add_faucet(parts: HouseParts, top: float) -> void:
	var base := Vector3(-0.04, top, -2.01)
	parts.cylinder("chrome", base, 0.03, 0.05)
	var riser_top := base + Vector3(0.0, 0.24, 0.0)
	var spout_end := riser_top + Vector3(0.0, 0.0, 0.21)
	parts.rod("chrome", base + Vector3(0.0, 0.05, 0.0), riser_top, 0.013)
	parts.rod("chrome", riser_top, spout_end, 0.012)
	parts.rod("chrome", spout_end, spout_end + Vector3(0.0, -0.05, 0.01), 0.012)
	parts.rod("chrome", base + Vector3(0.08, 0.06, 0.0), base + Vector3(0.15, 0.1, 0.05), 0.008)
	parts.cylinder("chrome", Vector3(0.2, top, -1.99), 0.018, 0.06)


static func _add_upper_cabinets(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var ceiling := HouseLayout.ceiling_y()
	var front_z := back_face() + UPPER_DEPTH
	var low_bottom := floor_top + UPPER_BOTTOM
	_open_upper(parts, Vector2(BACK_RUN_X.x, -0.6))
	_closed_upper(parts, Vector2(0.5, STOVE_X.x), low_bottom, front_z)
	_closed_upper(parts, STOVE_X, floor_top + 1.98, front_z)
	_closed_upper(parts, Vector2(STOVE_X.y, BACK_RUN_X.y), low_bottom, front_z)
	var fridge_span := Vector2(BACK_RUN_X.y + 0.02, HouseLayout.KITCHEN_EAST_X)
	_closed_upper(parts, fridge_span, floor_top + 1.85, back_face() + 0.62)
	var valance_low := Vector3(-0.6, floor_top + 2.08, back_face())
	parts.span("wood_cabinet", valance_low, Vector3(0.5, ceiling, back_face() + 0.12))


static func _closed_upper(
	parts: HouseParts, x_span: Vector2, bottom: float, front_z: float
) -> void:
	var ceiling := HouseLayout.ceiling_y()
	var low := Vector3(x_span.x, bottom, back_face())
	parts.span("wood_cabinet", low, Vector3(x_span.y, ceiling, front_z))
	var width := x_span.y - x_span.x
	var door_height := ceiling - bottom - 0.06
	var door_y := bottom + 0.03 + door_height * 0.5
	var door_center := Vector3((x_span.x + x_span.y) * 0.5, door_y, front_z)
	var knob := Vector2(width * 0.36, -door_height * 0.4)
	var door_size := Vector2(width - 0.03, door_height)
	door_front(parts, door_center, door_size, Vector3.BACK, knob)


static func _open_upper(parts: HouseParts, x_span: Vector2) -> void:
	var bottom := HouseLayout.FLOOR_TOP + UPPER_BOTTOM
	var ceiling := HouseLayout.ceiling_y()
	var front_z := back_face() + UPPER_DEPTH
	var width := x_span.y - x_span.x
	var height := ceiling - bottom
	var back := back_face()
	parts.span(
		"wood_cabinet", Vector3(x_span.x, bottom, back), Vector3(x_span.y, bottom + 0.02, front_z)
	)
	parts.span(
		"wood_cabinet", Vector3(x_span.x, bottom, back), Vector3(x_span.x + 0.02, ceiling, front_z)
	)
	var right_low := Vector3(x_span.y - 0.02, bottom, back)
	parts.span("wood_cabinet", right_low, Vector3(x_span.y, ceiling, front_z))
	var shelf_low := Vector3(x_span.x, bottom + 0.4, back)
	parts.span("wood_cabinet", shelf_low, Vector3(x_span.y, bottom + 0.415, front_z - 0.02))
	var hinge := Vector3(x_span.x + 0.005, bottom + 0.03, front_z)
	var door_width := width - 0.02
	var door_height := height - 0.06
	var yaw := deg_to_rad(-105.0)
	var door_basis := Basis(Vector3.UP, yaw)
	var door_middle := door_basis.x * door_width * 0.5 + Vector3.UP * door_height * 0.5
	var door_center := hinge + door_middle
	var door_size := Vector3(door_width, door_height, DOOR_THICKNESS)
	parts.turned_box("wood_cabinet", door_center, door_size, Vector3(0.0, yaw, 0.0))
	var knob_offset := door_basis.x * door_width * 0.36 + Vector3.DOWN * door_height * 0.4
	parts.ball("brass", door_center + knob_offset + door_basis.z * 0.022, 0.014)


static func _add_peninsula_uppers(parts: HouseParts) -> void:
	var bottom := HouseLayout.FLOOR_TOP + 1.55
	var ceiling := HouseLayout.ceiling_y()
	var z_span := Vector2(-1.75, -0.45)
	var low := Vector3(PENINSULA_X.x, bottom, z_span.x)
	parts.span("wood_cabinet", low, Vector3(PENINSULA_X.y, ceiling, z_span.y))
	var length := z_span.y - z_span.x
	var door_height := ceiling - bottom - 0.06
	var door_size := Vector2(length * 0.5 - 0.03, door_height)
	var door_y := bottom + 0.03 + door_height * 0.5
	var knob := Vector2(0.0, -0.25)
	for door_index: int in range(2):
		var door_z := z_span.x + length * (0.25 + 0.5 * float(door_index))
		var kitchen_door := Vector3(PENINSULA_X.y, door_y, door_z)
		door_front(parts, kitchen_door, door_size, Vector3.RIGHT, knob)
		if door_index == 1:
			continue
		var living_door := Vector3(PENINSULA_X.x, door_y, door_z)
		door_front(parts, living_door, door_size, Vector3.LEFT, knob)
	var hole_z := z_span.x + length * 0.75
	var hole_center := Vector3(PENINSULA_X.x + 0.01, door_y, hole_z)
	parts.box("shadow_black", hole_center, Vector3(0.02, door_height - 0.04, door_size.x - 0.02))
	var leaning_center := Vector3(PENINSULA_X.x - 0.16, HouseLayout.FLOOR_TOP + 0.34, -1.3)
	var leaning_size := Vector3(DOOR_THICKNESS, door_height, door_size.x)
	parts.turned_box("wood_cabinet", leaning_center, leaning_size, Vector3(0.0, 0.0, -0.38))

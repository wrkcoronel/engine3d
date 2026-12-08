class_name HouseWindows
extends RefCounted

const FRAME := 0.04
const GLASS_DEPTH := Vector2(0.05, 0.056)
const AIR_CONDITIONER_TOP := 0.42
const CURTAIN_DEPTH := 0.1


static func build(parts: HouseParts) -> void:
	for opening: HouseOpening in HouseLayout.openings():
		if opening.is_door():
			continue
		line_opening(parts, opening, FRAME, "trim_white")
		_add_glass(parts, opening)
		_add_sill(parts, opening)
		_add_outside_trim(parts, opening)
	_add_all_blinds(parts)
	_add_curtains(parts)
	_add_air_conditioner(parts)


static func line_opening(
	parts: HouseParts, opening: HouseOpening, thickness: float, material_name: String
) -> void:
	var bottom := opening.bottom_y()
	var left := Rect2(opening.along_min(), bottom, thickness, opening.height)
	var right := Rect2(opening.along_max() - thickness, bottom, thickness, opening.height)
	var head := Rect2(opening.along_min(), opening.top_y() - thickness, opening.width, thickness)
	var sides: Array[Rect2] = [left, right, head]
	if not opening.is_door():
		sides.append(Rect2(opening.along_min(), bottom, opening.width, thickness))
	for piece: Rect2 in sides:
		var frame_box := HouseWalls.wall_box(opening.wall, piece, 0.0, HouseLayout.WALL_THICKNESS)
		parts.solid_span(material_name, frame_box.position, frame_box.end)


static func glass_bottom(opening: HouseOpening) -> float:
	if opening.label == "bedroom_front":
		return opening.bottom_y() + AIR_CONDITIONER_TOP
	return opening.bottom_y() + FRAME


static func _add_glass(parts: HouseParts, opening: HouseOpening) -> void:
	var bottom := glass_bottom(opening)
	var top := opening.top_y() - FRAME
	var inner_width := opening.width - FRAME * 2.0
	var pane := Rect2(opening.along_min() + FRAME, bottom, inner_width, top - bottom)
	var glass_box := HouseWalls.wall_box(opening.wall, pane, GLASS_DEPTH.x, GLASS_DEPTH.y)
	var glass_material := "glass_window"
	if opening.label == "bath":
		glass_material = "glass_frosted"
	parts.span(glass_material, glass_box.position, glass_box.end)
	parts.collider(glass_box.get_center(), glass_box.size)
	if opening.width < 0.9:
		return
	var divider := Rect2(opening.along_center - 0.015, bottom, 0.03, top - bottom)
	var divider_box := HouseWalls.wall_box(opening.wall, divider, 0.03, 0.08)
	parts.span("trim_white", divider_box.position, divider_box.end)


static func _add_sill(parts: HouseParts, opening: HouseOpening) -> void:
	var sill_start := opening.along_min() - 0.04
	var sill_bottom := opening.bottom_y() - 0.02
	var sill := Rect2(sill_start, sill_bottom, opening.width + 0.08, 0.02)
	var depth := HouseLayout.WALL_THICKNESS
	var sill_box := HouseWalls.wall_box(opening.wall, sill, depth - 0.01, depth + 0.05)
	parts.span("trim_white", sill_box.position, sill_box.end)


static func _add_outside_trim(parts: HouseParts, opening: HouseOpening) -> void:
	var trim := 0.05
	var bottom := opening.bottom_y() - trim
	var top := opening.top_y()
	var full_height := top - bottom + trim
	var strips: Array[Rect2] = [
		Rect2(opening.along_min() - trim, bottom, trim, full_height),
		Rect2(opening.along_max(), bottom, trim, full_height),
		Rect2(opening.along_min(), top, opening.width, trim),
		Rect2(opening.along_min(), bottom, opening.width, trim),
	]
	for strip: Rect2 in strips:
		var strip_box := HouseWalls.wall_box(opening.wall, strip, -0.012, 0.0)
		parts.span("trim_aluminum", strip_box.position, strip_box.end)


static func _add_all_blinds(parts: HouseParts) -> void:
	var none := PackedInt32Array()
	_blind(parts, "living_front", 0.55, 0.9, none, PackedInt32Array([3, 4]))
	_blind(parts, "dining", 1.0, 0.25, none, PackedInt32Array([7, 8, 21]))
	_blind(parts, "kitchen", 1.0, 0.6, PackedInt32Array([3, 4]), none)
	_blind(parts, "bedroom_front", 1.0, 0.4, none, PackedInt32Array([5]))
	_blind(parts, "bedroom_back", 1.0, 0.3, none, PackedInt32Array([10, 11, 12]))
	_blind(parts, "living_west", 0.8, 1.1, PackedInt32Array([2, 5, 6, 14]), none)
	_blind(parts, "bedroom_east", 1.0, 0.2, none, none)


static func _blind(
	parts: HouseParts,
	label: String,
	drop: float,
	tilt: float,
	missing: PackedInt32Array,
	bent: PackedInt32Array
) -> void:
	var opening := HouseLayout.opening(label)
	var bottom := glass_bottom(opening)
	HouseBlinds.add_mini_blind(parts, opening, bottom, drop, tilt, missing, bent)


static func _add_curtains(parts: HouseParts) -> void:
	var living := HouseLayout.opening("living_front")
	_curtain_panel(parts, living, living.along_min() - 0.12, 7)
	_curtain_panel(parts, living, living.along_max() + 0.05, 6)
	_curtain_rod(parts, living)
	var dining := HouseLayout.opening("dining")
	_curtain_panel(parts, dining, dining.along_min() - 0.1, 5)
	_curtain_panel(parts, dining, dining.along_max() + 0.02, 6)
	_curtain_rod(parts, dining)
	var bedroom := HouseLayout.opening("bedroom_back")
	_curtain_panel(parts, bedroom, bedroom.along_max() - 0.05, 8)
	_curtain_rod(parts, bedroom)


static func _curtain_panel(
	parts: HouseParts, opening: HouseOpening, start_along: float, folds: int
) -> void:
	var depth := HouseLayout.WALL_THICKNESS + CURTAIN_DEPTH
	var top := opening.top_y() + 0.1
	var bottom := opening.bottom_y() - 0.15
	var middle_y := (top + bottom) * 0.5
	var fold_height := top - bottom
	var fold_yaw_axis := 0.0
	if not HouseWalls.runs_along_x(opening.wall):
		fold_yaw_axis = PI * 0.5
	for fold_index: int in range(folds):
		var along := start_along + float(fold_index) * 0.024
		var fold_side := 1.0
		if fold_index % 2 == 1:
			fold_side = -1.0
		var wobble := fold_side * 0.05
		var center := HouseWalls.point_on_wall(opening.wall, along, middle_y, depth + wobble)
		var turn := Vector3(0.0, fold_yaw_axis + fold_side * 0.9, 0.0)
		parts.turned_box("curtain", center, Vector3(0.05, fold_height, 0.012), turn)
	var tie_center := HouseWalls.point_on_wall(opening.wall, start_along + 0.07, middle_y, depth)
	parts.box("curtain", tie_center, Vector3(0.14, 0.04, 0.14))


static func _curtain_rod(parts: HouseParts, opening: HouseOpening) -> void:
	var depth := HouseLayout.WALL_THICKNESS + CURTAIN_DEPTH
	var rod_y := opening.top_y() + 0.12
	var start := HouseWalls.point_on_wall(opening.wall, opening.along_min() - 0.2, rod_y, depth)
	var end := HouseWalls.point_on_wall(opening.wall, opening.along_max() + 0.2, rod_y, depth)
	parts.rod("brass", start, end, 0.01)
	parts.ball("brass", start, 0.025)
	parts.ball("brass", end, 0.025)


static func _add_air_conditioner(parts: HouseParts) -> void:
	var opening := HouseLayout.opening("bedroom_front")
	var middle_x := opening.along_center
	var inner_face := HouseLayout.inner_max_z()
	var outer_face := HouseLayout.HALF_WIDTH
	var bottom := opening.bottom_y() + FRAME
	var top := opening.bottom_y() + AIR_CONDITIONER_TOP
	var middle_y := (bottom + top) * 0.5
	var body_low := Vector3(middle_x - 0.35, bottom, inner_face - 0.06)
	var body_high := Vector3(middle_x + 0.35, top, outer_face + 0.44)
	parts.solid_span("appliance_beige", body_low, body_high)
	var grille_z := inner_face - 0.065
	for slot_index: int in range(9):
		var slot_y := bottom + 0.05 + float(slot_index) * 0.028
		var slot_center := Vector3(middle_x - 0.08, slot_y, grille_z)
		parts.box("grille_dark", slot_center, Vector3(0.46, 0.012, 0.01))
	for dial_y: float in [bottom + 0.22, bottom + 0.12]:
		var dial_center := Vector3(middle_x + 0.25, dial_y, grille_z)
		parts.rod("black_plastic", dial_center, dial_center + Vector3(0.0, 0.0, -0.02), 0.022)
	for side: float in [-1.0, 1.0]:
		var panel_center := Vector3(middle_x + side * 0.405, middle_y, inner_face + 0.02)
		parts.box("plastic_grey", panel_center, Vector3(0.11, top - bottom, 0.02))
	var fin_z := outer_face + 0.445
	for fin_index: int in range(14):
		var fin_x := middle_x - 0.32 + float(fin_index) * 0.05
		parts.box("grille_dark", Vector3(fin_x, middle_y, fin_z), Vector3(0.008, 0.34, 0.01))
	var bracket_top := Vector3(middle_x, bottom - 0.02, outer_face + 0.3)
	var bracket_foot := Vector3(middle_x, bottom - 0.45, outer_face + 0.02)
	parts.rod("rust_metal", bracket_top, bracket_foot, 0.012)
	var drip_center := Vector3(middle_x + 0.2, bottom - 0.6, outer_face + 0.005)
	parts.box("rust_metal", drip_center, Vector3(0.05, 1.0, 0.004))

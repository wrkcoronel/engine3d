class_name HouseBedroom
extends RefCounted

const BED_X := Vector2(5.45, 6.85)
const BED_Z := Vector2(-2.06, -0.11)
const MATTRESS_TOP := 0.56
const NIGHTSTAND_X := Vector2(4.88, 5.38)
const NIGHTSTAND_Z := Vector2(-2.06, -1.6)
const NIGHTSTAND_HEIGHT := 0.6
const DRESSER_X := Vector2(5.65, 6.85)
const DRESSER_Z := Vector2(1.64, 2.06)
const DRESSER_HEIGHT := 0.85
const WARDROBE_X := Vector2(6.6, 7.16)
const WARDROBE_Z := Vector2(0.25, 1.45)
const WARDROBE_HEIGHT := 1.9


static func build(parts: HouseParts) -> void:
	_add_bed(parts)
	_add_bedding(parts)
	_add_nightstand(parts)
	_add_dresser(parts)
	_add_wardrobe(parts)
	HouseBedroomClutter.build(parts)


static func alarm_clock_transform() -> Transform3D:
	var top := HouseLayout.FLOOR_TOP + NIGHTSTAND_HEIGHT
	var face := Vector3(NIGHTSTAND_X.x + 0.2, top + 0.035, NIGHTSTAND_Z.y - 0.14)
	return Transform3D(Basis.IDENTITY, face)


static func dresser_top() -> float:
	return HouseLayout.FLOOR_TOP + DRESSER_HEIGHT


static func nightstand_top() -> float:
	return HouseLayout.FLOOR_TOP + NIGHTSTAND_HEIGHT


static func _add_bed(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var frame_low := Vector3(BED_X.x, floor_top + 0.1, BED_Z.x + 0.08)
	parts.span("wood_furniture", frame_low, Vector3(BED_X.y, floor_top + 0.3, BED_Z.y))
	var mattress_low := Vector3(BED_X.x + 0.03, floor_top + 0.3, BED_Z.x + 0.1)
	var mattress_high := Vector3(BED_X.y - 0.03, floor_top + MATTRESS_TOP, BED_Z.y - 0.03)
	parts.span("mattress", mattress_low, mattress_high)
	var head_low := Vector3(BED_X.x - 0.03, floor_top, BED_Z.x)
	parts.span("wood_furniture", head_low, Vector3(BED_X.y + 0.03, floor_top + 1.0, BED_Z.x + 0.06))
	var rail_center := Vector3((BED_X.x + BED_X.y) * 0.5, floor_top + 1.03, BED_Z.x + 0.04)
	parts.box("wood_furniture", rail_center, Vector3(BED_X.y - BED_X.x + 0.12, 0.06, 0.08))
	var foot_low := Vector3(BED_X.x - 0.02, floor_top, BED_Z.y - 0.05)
	parts.span("wood_furniture", foot_low, Vector3(BED_X.y + 0.02, floor_top + 0.62, BED_Z.y))
	for spindle_index: int in range(8):
		var spindle_x := BED_X.x + 0.15 + float(spindle_index) * 0.157
		var spindle_low := Vector3(spindle_x, floor_top + 0.62, BED_Z.y - 0.025)
		parts.rod("wood_furniture", spindle_low, spindle_low + Vector3.UP * 0.2, 0.012)
	var top_rail := Vector3((BED_X.x + BED_X.y) * 0.5, floor_top + 0.84, BED_Z.y - 0.025)
	parts.box("wood_furniture", top_rail, Vector3(BED_X.y - BED_X.x + 0.04, 0.04, 0.05))
	var block_low := Vector3(BED_X.x, floor_top, BED_Z.x)
	var block_high := Vector3(BED_X.y, floor_top + 0.6, BED_Z.y)
	parts.collider((block_low + block_high) * 0.5, block_high - block_low)


static func _add_bedding(parts: HouseParts) -> void:
	var top := HouseLayout.FLOOR_TOP + MATTRESS_TOP
	var middle_x := (BED_X.x + BED_X.y) * 0.5
	var sheet_turns: Array[Vector3] = [
		Vector3(0.04, 0.1, 0.03),
		Vector3(-0.05, -0.2, 0.06),
		Vector3(0.08, 0.35, -0.04),
		Vector3(-0.03, 0.6, 0.02),
	]
	for sheet_index: int in range(sheet_turns.size()):
		var sheet_z := BED_Z.x + 0.75 + float(sheet_index) * 0.3
		var sheet_center := Vector3(middle_x + 0.08 * float(sheet_index % 2), top + 0.03, sheet_z)
		parts.turned_box(
			"bedsheet", sheet_center, Vector3(1.0, 0.05, 0.42), sheet_turns[sheet_index]
		)
	var hanging := Vector3(BED_X.y + 0.03, top - 0.25, BED_Z.x + 1.2)
	parts.turned_box("bedsheet", hanging, Vector3(0.02, 0.55, 0.8), Vector3(0.0, 0.0, -0.08))
	var pooled := Vector3(BED_X.y + 0.2, HouseLayout.FLOOR_TOP + 0.025, BED_Z.x + 1.25)
	parts.turned_box("bedsheet", pooled, Vector3(0.38, 0.04, 0.7), Vector3(0.0, 0.2, 0.05))
	for pillow_x: float in [middle_x - 0.32, middle_x + 0.3]:
		var pillow := Vector3(pillow_x, top + 0.07, BED_Z.x + 0.32)
		parts.squashed_ball(
			"pillow", pillow, Vector3(0.3, 0.07, 0.18), Vector3(0.15, 0.1 * pillow_x, 0.05)
		)
	var fallen_pillow := Vector3(BED_X.x - 0.3, HouseLayout.FLOOR_TOP + 0.07, BED_Z.x + 0.9)
	parts.squashed_ball("pillow", fallen_pillow, Vector3(0.3, 0.07, 0.18), Vector3(0.0, 1.2, 0.1))
	var blanket := Vector3(middle_x - 0.1, top + 0.08, BED_Z.y - 0.35)
	parts.squashed_ball("blanket", blanket, Vector3(0.55, 0.1, 0.25), Vector3(0.0, 0.15, 0.04))
	parts.squashed_ball(
		"blanket",
		blanket + Vector3(0.35, 0.04, -0.1),
		Vector3(0.3, 0.09, 0.2),
		Vector3(0.1, 0.7, 0.0)
	)


static func _add_nightstand(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var top := nightstand_top()
	var low := Vector3(NIGHTSTAND_X.x, floor_top, NIGHTSTAND_Z.x)
	parts.solid_span("wood_furniture", low, Vector3(NIGHTSTAND_X.y, top, NIGHTSTAND_Z.y))
	var middle_x := (NIGHTSTAND_X.x + NIGHTSTAND_X.y) * 0.5
	var drawer := Vector3(middle_x, top - 0.12, NIGHTSTAND_Z.y)
	HouseKitchen.door_front(parts, drawer, Vector2(0.44, 0.16), Vector3.BACK, Vector2.ZERO)
	var door := Vector3(middle_x, floor_top + 0.24, NIGHTSTAND_Z.y)
	HouseKitchen.door_front(parts, door, Vector2(0.44, 0.34), Vector3.BACK, Vector2(0.16, 0.1))
	var lamp_base := Vector3(NIGHTSTAND_X.x + 0.12, top, NIGHTSTAND_Z.x + 0.14)
	parts.lathe("ceramic_plate", lamp_base, HouseProfiles.bottle(0.06, 0.24, 0.02), Vector3.ZERO)
	var shade_base := lamp_base + Vector3(0.0, 0.25, 0.0)
	parts.lathe(
		"lamp_shade", shade_base, HouseProfiles.shade(0.15, 0.1, 0.18), Vector3(0.0, 0.0, 0.12)
	)
	var clock := alarm_clock_transform().origin
	parts.box("black_plastic", clock + Vector3(0.0, 0.0, -0.032), Vector3(0.15, 0.07, 0.06))
	HouseSmallProps.tumbler(
		parts, Vector3(NIGHTSTAND_X.y - 0.1, top, NIGHTSTAND_Z.x + 0.15), "glass_clear"
	)
	HouseSmallProps.pill_bottle(parts, Vector3(NIGHTSTAND_X.y - 0.06, top, NIGHTSTAND_Z.y - 0.1))


static func _add_dresser(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var top := dresser_top()
	var front := DRESSER_Z.x
	var low := Vector3(DRESSER_X.x, floor_top, front)
	parts.solid_span("wood_furniture", low, Vector3(DRESSER_X.y, top, DRESSER_Z.y))
	var column_width := (DRESSER_X.y - DRESSER_X.x) * 0.5
	for row: int in range(3):
		for column: int in range(2):
			if row == 0 and column == 1:
				continue
			var drawer_x := DRESSER_X.x + column_width * (float(column) + 0.5)
			var drawer_y := floor_top + 0.17 + float(row) * 0.25
			var drawer := Vector3(drawer_x, drawer_y, front)
			HouseKitchen.door_front(
				parts, drawer, Vector2(column_width - 0.04, 0.21), Vector3.FORWARD, Vector2.ZERO
			)
	var open_x := DRESSER_X.x + column_width * 1.5
	var open_y := floor_top + 0.17
	var open_low := Vector3(open_x - column_width * 0.5 + 0.03, open_y - 0.1, front - 0.34)
	var open_high := Vector3(open_x + column_width * 0.5 - 0.03, open_y + 0.1, front)
	parts.span("wood_furniture", open_low, Vector3(open_high.x, open_low.y + 0.015, open_high.z))
	parts.span("wood_furniture", open_low, Vector3(open_high.x, open_high.y, open_low.z + 0.02))
	parts.span(
		"shadow_black",
		Vector3(open_low.x, open_y - 0.09, front - 0.01),
		Vector3(open_high.x, open_y + 0.1, front)
	)
	parts.turned_box(
		"cloth_blue",
		Vector3(open_x, open_y + 0.05, front - 0.2),
		Vector3(0.4, 0.1, 0.3),
		Vector3(0.1, 0.2, 0.0)
	)
	parts.turned_box(
		"cloth_red",
		Vector3(open_x - 0.1, open_y + 0.02, front - 0.42),
		Vector3(0.12, 0.3, 0.05),
		Vector3(1.0, 0.3, 0.0)
	)


static func _add_wardrobe(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var top := floor_top + WARDROBE_HEIGHT
	var front := WARDROBE_X.x
	var back := WARDROBE_X.y
	parts.span(
		"wood_furniture",
		Vector3(front, floor_top, WARDROBE_Z.x),
		Vector3(back, top, WARDROBE_Z.x + 0.02)
	)
	parts.span(
		"wood_furniture",
		Vector3(front, floor_top, WARDROBE_Z.y - 0.02),
		Vector3(back, top, WARDROBE_Z.y)
	)
	parts.span(
		"wood_furniture",
		Vector3(back - 0.02, floor_top, WARDROBE_Z.x),
		Vector3(back, top, WARDROBE_Z.y)
	)
	parts.span(
		"wood_furniture", Vector3(front, top - 0.03, WARDROBE_Z.x), Vector3(back, top, WARDROBE_Z.y)
	)
	parts.span(
		"wood_furniture",
		Vector3(front, floor_top, WARDROBE_Z.x),
		Vector3(back, floor_top + 0.08, WARDROBE_Z.y)
	)
	var block_low := Vector3(front, floor_top, WARDROBE_Z.x)
	parts.collider(
		(block_low + Vector3(back, top, WARDROBE_Z.y)) * 0.5,
		Vector3(back - front, WARDROBE_HEIGHT, WARDROBE_Z.y - WARDROBE_Z.x)
	)
	var rod_y := top - 0.18
	var rod_x := (front + back) * 0.5
	parts.rod(
		"chrome",
		Vector3(rod_x, rod_y, WARDROBE_Z.x + 0.02),
		Vector3(rod_x, rod_y, WARDROBE_Z.y - 0.02),
		0.012
	)
	var clothes: Array[String] = [
		"cloth_dark", "cloth_grey", "cloth_red", "cloth_blue", "cloth_dark", "cloth_grey"
	]
	for cloth_index: int in range(clothes.size()):
		var cloth_z := WARDROBE_Z.x + 0.15 + float(cloth_index) * 0.17
		var cloth := Vector3(rod_x, rod_y - 0.45, cloth_z)
		parts.turned_box(
			clothes[cloth_index],
			cloth,
			Vector3(0.45, 0.85, 0.05),
			Vector3(0.0, 0.0, 0.04 * float(cloth_index % 3))
		)
		parts.rod(
			"chrome", Vector3(rod_x, rod_y, cloth_z), Vector3(rod_x, rod_y - 0.06, cloth_z), 0.004
		)
	var closed_door := Vector3(front - 0.01, floor_top + WARDROBE_HEIGHT * 0.5, WARDROBE_Z.x + 0.3)
	parts.solid_box("wood_furniture", closed_door, Vector3(0.02, WARDROBE_HEIGHT - 0.04, 0.58))
	parts.ball("brass", closed_door + Vector3(-0.025, 0.0, 0.24), 0.014)
	var hinge := Vector3(front - 0.01, floor_top + 0.02, WARDROBE_Z.y)
	var door_size := Vector3(0.58, WARDROBE_HEIGHT - 0.04, 0.02)
	HouseDoorPanel.add(parts, hinge, Vector3.FORWARD, 100.0, door_size, "wood_furniture")

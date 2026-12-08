class_name HouseLivingRoom
extends RefCounted

const COUCH_X := Vector2(-6.35, -4.35)
const COUCH_Z := Vector2(1.2, 2.04)
const COFFEE_TABLE_X := Vector2(-5.95, -4.75)
const COFFEE_TABLE_Z := Vector2(0.0, 0.62)
const COFFEE_TABLE_HEIGHT := 0.42
const TV_STAND_X := Vector2(-6.35, -5.15)
const TV_STAND_Z := Vector2(-2.06, -1.56)
const TV_STAND_HEIGHT := 0.55
const TV_CENTER_X := -5.75
const SCREEN_SIZE := Vector2(0.56, 0.42)


static func build(parts: HouseParts) -> void:
	_add_couch(parts)
	_add_coffee_table(parts)
	_add_tv_stand(parts)
	_add_television(parts)
	_add_recliner(parts)
	_add_floor_lamp(parts, Vector3(-6.85, HouseLayout.FLOOR_TOP, 1.78))
	_add_rug(parts)


static func coffee_table_top() -> float:
	return HouseLayout.FLOOR_TOP + COFFEE_TABLE_HEIGHT


static func screen_center() -> Vector3:
	var screen_y := HouseLayout.FLOOR_TOP + TV_STAND_HEIGHT + 0.28
	return Vector3(TV_CENTER_X, screen_y, -1.598)


static func tv_glow_position() -> Vector3:
	return screen_center() + Vector3(0.0, 0.0, 0.35)


static func _add_couch(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var base_low := Vector3(COUCH_X.x, floor_top + 0.1, COUCH_Z.x)
	parts.span("fabric_couch", base_low, Vector3(COUCH_X.y, floor_top + 0.42, COUCH_Z.y))
	var back_low := Vector3(COUCH_X.x, floor_top + 0.42, COUCH_Z.y - 0.2)
	parts.span("fabric_couch", back_low, Vector3(COUCH_X.y, floor_top + 0.86, COUCH_Z.y))
	for arm_x: float in [COUCH_X.x + 0.11, COUCH_X.y - 0.11]:
		var arm_center := Vector3(arm_x, floor_top + 0.53, (COUCH_Z.x + COUCH_Z.y) * 0.5)
		parts.box("fabric_couch", arm_center, Vector3(0.22, 0.22, COUCH_Z.y - COUCH_Z.x))
		var roll_start := Vector3(arm_x, floor_top + 0.64, COUCH_Z.x + 0.08)
		parts.limb(
			"fabric_couch", roll_start, Vector3(arm_x, floor_top + 0.64, COUCH_Z.y - 0.1), 0.11
		)
	for foot_x: float in [COUCH_X.x + 0.06, COUCH_X.y - 0.06]:
		for foot_z: float in [COUCH_Z.x + 0.06, COUCH_Z.y - 0.06]:
			parts.box(
				"wood_furniture",
				Vector3(foot_x, floor_top + 0.05, foot_z),
				Vector3(0.06, 0.1, 0.06)
			)
	_add_couch_cushions(parts)
	var block_low := Vector3(COUCH_X.x, floor_top, COUCH_Z.x)
	var block_high := Vector3(COUCH_X.y, floor_top + 0.86, COUCH_Z.y)
	parts.collider((block_low + block_high) * 0.5, block_high - block_low)


static func _add_couch_cushions(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var seat_z := (COUCH_Z.x + COUCH_Z.y - 0.2) * 0.5 + 0.01
	var sags: Array[float] = [0.0, -0.035, -0.01]
	var tilts: Array[float] = [0.03, -0.02, 0.04]
	for cushion_index: int in range(3):
		var cushion_x := COUCH_X.x + 0.52 + float(cushion_index) * 0.52
		var seat_center := Vector3(cushion_x, floor_top + 0.49 + sags[cushion_index], seat_z)
		var seat_turn := Vector3(-0.04, 0.0, tilts[cushion_index])
		parts.turned_box("fabric_cushion", seat_center, Vector3(0.5, 0.14, 0.62), seat_turn)
		var back_center := Vector3(cushion_x, floor_top + 0.73, COUCH_Z.y - 0.28)
		var back_turn := Vector3(0.22, tilts[cushion_index] * 2.0, 0.0)
		parts.turned_box("fabric_cushion", back_center, Vector3(0.5, 0.42, 0.16), back_turn)
	var pillow_center := Vector3(COUCH_X.x + 0.4, floor_top + 0.68, COUCH_Z.x + 0.42)
	parts.turned_box("blanket", pillow_center, Vector3(0.36, 0.36, 0.11), Vector3(0.35, 0.4, 0.7))
	var drape_x := COUCH_X.x + 0.11
	var drape_top := Vector3(drape_x, floor_top + 0.76, COUCH_Z.x + 0.5)
	parts.turned_box("blanket", drape_top, Vector3(0.34, 0.03, 0.7), Vector3(0.0, 0.0, 0.1))
	var drape_side := Vector3(drape_x - 0.19, floor_top + 0.45, COUCH_Z.x + 0.52)
	parts.turned_box("blanket", drape_side, Vector3(0.03, 0.62, 0.66), Vector3(0.0, 0.0, -0.12))
	var drape_floor := Vector3(drape_x - 0.4, floor_top + 0.03, COUCH_Z.x + 0.45)
	parts.turned_box("blanket", drape_floor, Vector3(0.45, 0.04, 0.6), Vector3(0.0, 0.5, 0.06))


static func _add_coffee_table(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var top := coffee_table_top()
	var low := Vector3(COFFEE_TABLE_X.x, top - 0.035, COFFEE_TABLE_Z.x)
	parts.span("wood_furniture", low, Vector3(COFFEE_TABLE_X.y, top, COFFEE_TABLE_Z.y))
	var shelf_low := Vector3(COFFEE_TABLE_X.x + 0.05, floor_top + 0.1, COFFEE_TABLE_Z.x + 0.05)
	var shelf_high := Vector3(COFFEE_TABLE_X.y - 0.05, floor_top + 0.12, COFFEE_TABLE_Z.y - 0.05)
	parts.span("wood_furniture", shelf_low, shelf_high)
	var leg_height := COFFEE_TABLE_HEIGHT - 0.035
	for leg_x: float in [COFFEE_TABLE_X.x + 0.04, COFFEE_TABLE_X.y - 0.04]:
		for leg_z: float in [COFFEE_TABLE_Z.x + 0.04, COFFEE_TABLE_Z.y - 0.04]:
			var leg_center := Vector3(leg_x, floor_top + leg_height * 0.5, leg_z)
			parts.box("wood_furniture", leg_center, Vector3(0.05, leg_height, 0.05))
	var block_low := Vector3(COFFEE_TABLE_X.x, floor_top, COFFEE_TABLE_Z.x)
	var block_high := Vector3(COFFEE_TABLE_X.y, top, COFFEE_TABLE_Z.y)
	parts.collider((block_low + block_high) * 0.5, block_high - block_low)


static func _add_tv_stand(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var top := floor_top + TV_STAND_HEIGHT
	var back := TV_STAND_Z.x
	var front := TV_STAND_Z.y
	parts.span(
		"wood_furniture", Vector3(TV_STAND_X.x, top - 0.03, back), Vector3(TV_STAND_X.y, top, front)
	)
	parts.span(
		"wood_furniture",
		Vector3(TV_STAND_X.x, floor_top, back),
		Vector3(TV_STAND_X.y, floor_top + 0.06, front)
	)
	parts.span(
		"wood_furniture",
		Vector3(TV_STAND_X.x, floor_top + 0.26, back),
		Vector3(TV_STAND_X.y, floor_top + 0.28, front)
	)
	for side_x: float in [TV_STAND_X.x, TV_STAND_X.y - 0.03]:
		parts.span(
			"wood_furniture", Vector3(side_x, floor_top, back), Vector3(side_x + 0.03, top, front)
		)
	parts.span(
		"shadow_black",
		Vector3(TV_STAND_X.x, floor_top, back),
		Vector3(TV_STAND_X.y, top, back + 0.01)
	)
	var vcr_center := Vector3(TV_CENTER_X, floor_top + 0.325, -1.82)
	parts.box("black_plastic", vcr_center, Vector3(0.42, 0.09, 0.3))
	parts.box("screen_dark", vcr_center + Vector3(0.12, 0.01, 0.151), Vector3(0.1, 0.025, 0.003))
	parts.box(
		"shadow_black", vcr_center + Vector3(-0.08, 0.015, 0.151), Vector3(0.19, 0.012, 0.003)
	)
	for tape_index: int in range(4):
		var tape_center := Vector3(
			TV_CENTER_X - 0.1, floor_top + 0.075 + float(tape_index) * 0.027, -1.72
		)
		var tape_turn := Vector3(0.0, float(tape_index) * 0.12 - 0.2, 0.0)
		parts.turned_box("black_plastic", tape_center, Vector3(0.19, 0.025, 0.105), tape_turn)
		parts.turned_box(
			"label_white",
			tape_center + Vector3(0.0, 0.0, 0.053),
			Vector3(0.15, 0.015, 0.002),
			tape_turn
		)
	var block_low := Vector3(TV_STAND_X.x, floor_top, back)
	var block_high := Vector3(TV_STAND_X.y, top, front)
	parts.collider((block_low + block_high) * 0.5, block_high - block_low)


static func _add_television(parts: HouseParts) -> void:
	var bottom := HouseLayout.FLOOR_TOP + TV_STAND_HEIGHT
	var body_low := Vector3(TV_CENTER_X - 0.35, bottom, -1.98)
	var body_high := Vector3(TV_CENTER_X + 0.35, bottom + 0.54, -1.6)
	parts.solid_span("black_plastic", body_low, body_high)
	var tube_center := Vector3(TV_CENTER_X, bottom + 0.27, -2.02)
	parts.box("black_plastic", tube_center, Vector3(0.48, 0.4, 0.08))
	var screen := screen_center()
	parts.box("tv_static", screen, Vector3(SCREEN_SIZE.x, SCREEN_SIZE.y, 0.004))
	parts.box(
		"grille_dark", Vector3(TV_CENTER_X + 0.3, bottom + 0.1, -1.598), Vector3(0.06, 0.1, 0.003)
	)
	for knob_index: int in range(2):
		var knob := Vector3(TV_CENTER_X + 0.3, bottom + 0.3 + float(knob_index) * 0.1, -1.6)
		parts.rod("plastic_grey", knob, knob + Vector3(0.0, 0.0, 0.025), 0.018)
	var antenna_base := Vector3(TV_CENTER_X, bottom + 0.54, -1.85)
	parts.cylinder("black_plastic", antenna_base, 0.06, 0.03)
	parts.rod(
		"chrome",
		antenna_base + Vector3.UP * 0.03,
		antenna_base + Vector3(-0.28, 0.55, -0.05),
		0.004
	)
	parts.rod(
		"chrome", antenna_base + Vector3.UP * 0.03, antenna_base + Vector3(0.32, 0.48, 0.08), 0.004
	)


static func _add_recliner(parts: HouseParts) -> void:
	var yaw := 0.9
	var chair := Transform3D(Basis(Vector3.UP, yaw), Vector3(-6.55, HouseLayout.FLOOR_TOP, -0.6))
	var turn := Vector3(0.0, yaw, 0.0)
	parts.turned_box("vinyl_brown", chair * Vector3(0.0, 0.22, 0.0), Vector3(0.8, 0.36, 0.8), turn)
	parts.turned_box(
		"vinyl_brown",
		chair * Vector3(0.05, 0.47, 0.0),
		Vector3(0.6, 0.14, 0.62),
		turn + Vector3(0.0, 0.0, 0.05)
	)
	var back_turn := turn + Vector3(0.0, 0.0, 0.32)
	parts.turned_box(
		"vinyl_brown", chair * Vector3(-0.34, 0.75, 0.0), Vector3(0.18, 0.74, 0.74), back_turn
	)
	for side: float in [-1.0, 1.0]:
		var arm := chair * Vector3(0.02, 0.5, side * 0.33)
		parts.turned_box("vinyl_brown", arm, Vector3(0.74, 0.2, 0.14), turn)
	var tape := chair * Vector3(0.1, 0.545, 0.1)
	parts.turned_box("label_white", tape, Vector3(0.18, 0.004, 0.05), turn + Vector3(0.0, 0.7, 0.0))
	parts.collider(chair * Vector3(0.0, 0.45, 0.0), Vector3(0.8, 0.9, 0.8), turn)


static func _add_floor_lamp(parts: HouseParts, base: Vector3) -> void:
	parts.cylinder("brass", base, 0.13, 0.025)
	var pole_top := base + Vector3(0.02, 1.52, 0.01)
	parts.rod("brass", base, pole_top, 0.012)
	var shade_turn := Vector3(0.08, 0.0, 0.06)
	parts.lathe(
		"lamp_shade",
		pole_top + Vector3(0.0, -0.12, 0.0),
		HouseProfiles.shade(0.22, 0.14, 0.26),
		shade_turn
	)
	parts.ball("bulb_glass", pole_top + Vector3(0.0, -0.02, 0.0), 0.035)


static func _add_rug(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var low := Vector3(-6.45, floor_top + 0.005, -0.55)
	parts.span("rug", low, Vector3(-4.3, floor_top + 0.017, 1.1))

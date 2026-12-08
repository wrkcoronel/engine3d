class_name HouseDining
extends RefCounted

const TABLE_X := Vector2(-0.05, 1.15)
const TABLE_Z := Vector2(1.28, 2.06)
const TABLE_HEIGHT := 0.76
const TOP_THICKNESS := 0.04
const WOODEN_CHAIR_SEAT := Vector3(-0.33, 0.45, 1.62)
const VINYL_CHAIR_SEAT := Vector3(1.42, 0.46, 1.6)


static func build(parts: HouseParts) -> void:
	_add_table(parts)
	_add_wooden_chair(parts)
	_add_vinyl_chair(parts)
	_add_table_things(parts)


static func table_top() -> float:
	return HouseLayout.FLOOR_TOP + TABLE_HEIGHT


static func wooden_chair_seat() -> Vector3:
	return WOODEN_CHAIR_SEAT + Vector3.UP * HouseLayout.FLOOR_TOP


static func _add_table(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var top := table_top()
	var top_low := Vector3(TABLE_X.x, top - TOP_THICKNESS, TABLE_Z.x)
	parts.span("wood_table", top_low, Vector3(TABLE_X.y, top, TABLE_Z.y))
	var apron_low := Vector3(TABLE_X.x + 0.05, top - 0.12, TABLE_Z.x + 0.05)
	var apron_high := Vector3(TABLE_X.y - 0.05, top - TOP_THICKNESS, TABLE_Z.y - 0.05)
	parts.span("wood_table", apron_low, apron_high)
	var leg_height := TABLE_HEIGHT - TOP_THICKNESS
	for leg_x: float in [TABLE_X.x + 0.07, TABLE_X.y - 0.07]:
		for leg_z: float in [TABLE_Z.x + 0.07, TABLE_Z.y - 0.07]:
			var leg_center := Vector3(leg_x, floor_top + leg_height * 0.5, leg_z)
			parts.box("wood_table", leg_center, Vector3(0.05, leg_height, 0.05))
	var block_low := Vector3(TABLE_X.x, floor_top, TABLE_Z.x)
	var block_high := Vector3(TABLE_X.y, top, TABLE_Z.y)
	parts.collider((block_low + block_high) * 0.5, block_high - block_low)


static func _add_wooden_chair(parts: HouseParts) -> void:
	var seat := wooden_chair_seat()
	parts.box("wood_table", seat, Vector3(0.42, 0.04, 0.42))
	for corner: Vector2 in [
		Vector2(-0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, -0.18), Vector2(0.18, 0.18)
	]:
		var leg_top := seat + Vector3(corner.x, -0.02, corner.y)
		var leg_foot := Vector3(
			seat.x + corner.x * 1.12, HouseLayout.FLOOR_TOP, seat.z + corner.y * 1.12
		)
		parts.rod("wood_table", leg_top, leg_foot, 0.018)
	var back_x := seat.x - 0.19
	for post_z: float in [seat.z - 0.18, seat.z + 0.18]:
		var post_foot := Vector3(back_x, seat.y, post_z)
		parts.rod("wood_table", post_foot, post_foot + Vector3(-0.05, 0.5, 0.0), 0.017)
	for rail_index: int in range(3):
		var rail_z := seat.z - 0.14 + float(rail_index) * 0.14
		var bend := 0.0
		if rail_index != 1:
			bend = 0.025
		var rail_center := Vector3(back_x - 0.05 + bend, seat.y + 0.47, rail_z)
		var rail_turn := Vector3(0.0, (float(rail_index) - 1.0) * 0.35, 0.0)
		parts.turned_box("wood_post", rail_center, Vector3(0.035, 0.09, 0.15), rail_turn)
	var slat_center := Vector3(back_x - 0.03, seat.y + 0.26, seat.z)
	parts.box("wood_table", slat_center, Vector3(0.025, 0.05, 0.34))
	var block := Vector3(0.46, seat.y - HouseLayout.FLOOR_TOP + 0.02, 0.46)
	parts.collider(Vector3(seat.x, HouseLayout.FLOOR_TOP + block.y * 0.5, seat.z), block)


static func _add_vinyl_chair(parts: HouseParts) -> void:
	var seat := VINYL_CHAIR_SEAT + Vector3.UP * HouseLayout.FLOOR_TOP
	var yaw := 0.3
	var chair := Transform3D(Basis(Vector3.UP, yaw), seat)
	var turn := Vector3(0.0, yaw, 0.0)
	parts.turned_box("vinyl_black", seat, Vector3(0.42, 0.06, 0.42), turn)
	for corner: Vector2 in [
		Vector2(-0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, -0.18), Vector2(0.18, 0.18)
	]:
		var leg_top := chair * Vector3(corner.x, -0.03, corner.y)
		var leg_foot := (
			chair * Vector3(corner.x * 1.1, -seat.y + HouseLayout.FLOOR_TOP, corner.y * 1.1)
		)
		parts.rod("chrome", leg_top, leg_foot, 0.012)
	for side: float in [-0.14, 0.14]:
		var post_foot := chair * Vector3(0.19, 0.0, side)
		var post_top := chair * Vector3(0.23, 0.42, side)
		parts.rod("chrome", post_foot, post_top, 0.01)
	var back_center := chair * Vector3(0.24, 0.5, 0.0)
	parts.squashed_ball(
		"vinyl_black", back_center, Vector3(0.03, 0.15, 0.2), turn + Vector3(0.0, 0.0, 0.12)
	)
	var block := Vector3(0.46, seat.y - HouseLayout.FLOOR_TOP + 0.03, 0.46)
	var block_center := Vector3(seat.x, HouseLayout.FLOOR_TOP + block.y * 0.5, seat.z)
	parts.collider(block_center, block, turn)


static func _add_table_things(parts: HouseParts) -> void:
	var top := table_top()
	HouseSmallProps.plate(parts, Vector3(0.42, top, 1.55), 0.13, Vector3.ZERO)
	HouseSmallProps.bowl(parts, Vector3(0.43, top + 0.012, 1.55), true)
	HouseSmallProps.mug(parts, Vector3(0.88, top, 1.88), "mug_white", 0.6)
	var glass_base := Vector3(0.3, top, 1.76)
	HouseSmallProps.tumbler(parts, glass_base, "glass_clear")
	parts.cylinder("liquid_amber", glass_base + Vector3.UP * 0.004, 0.026, 0.045)
	HouseSmallProps.knife(parts, Vector3(0.64, top + 0.003, 1.47), 0.25)
	var remote := Vector3(0.78, top + 0.01, 1.42)
	parts.turned_box("black_plastic", remote, Vector3(0.18, 0.02, 0.05), Vector3(0.0, -0.2, 0.0))
	HouseSmallProps.bottle(parts, Vector3(1.02, top, 1.95), "glass_brown", Vector2(0.042, 0.28))
	HouseSmallProps.ashtray(parts, Vector3(0.95, top, 1.6), 4)
	HouseSmallProps.paper(parts, Vector3(0.68, top + 0.002, 1.93), Vector2(0.3, 0.22), 0.15)
	HouseSmallProps.paper(parts, Vector3(0.7, top + 0.005, 1.9), Vector2(0.3, 0.22), -0.1)
	for pill_offset: Vector2 in [Vector2(0.55, 1.72), Vector2(0.58, 1.69), Vector2(0.53, 1.66)]:
		parts.cylinder("plastic_white", Vector3(pill_offset.x, top, pill_offset.y), 0.006, 0.004)
	HouseSmallProps.pill_bottle(parts, Vector3(0.62, top, 1.8))
	var pack := Vector3(0.84, top + 0.011, 1.66)
	parts.turned_box("label_white", pack, Vector3(0.055, 0.022, 0.088), Vector3(0.0, 0.4, 0.0))
	parts.turned_box(
		"label_red",
		pack + Vector3(0.0, 0.012, 0.0),
		Vector3(0.056, 0.002, 0.03),
		Vector3(0.0, 0.4, 0.0)
	)

class_name HouseSlumpedFigure
extends RefCounted

const ARM_RADIUS := 0.052
const FOREARM_RADIUS := 0.044


static func build(parts: HouseParts) -> void:
	var seat := HouseDining.wooden_chair_seat()
	_add_legs(parts, seat)
	_add_body(parts, seat)
	_add_arms(parts, seat)
	_add_head(parts)


static func head_position() -> Vector3:
	var seat := HouseDining.wooden_chair_seat()
	return seat + Vector3(0.47, 0.42, -0.03)


static func _add_legs(parts: HouseParts, seat: Vector3) -> void:
	var hip_y := seat.y + 0.09
	var floor_top := HouseLayout.FLOOR_TOP
	parts.squashed_ball(
		"pants_dark", Vector3(seat.x - 0.04, hip_y, seat.z), Vector3(0.13, 0.1, 0.17), Vector3.ZERO
	)
	for side: float in [-1.0, 1.0]:
		var hip := Vector3(seat.x - 0.02, hip_y, seat.z + side * 0.09)
		var knee := Vector3(seat.x + 0.36, hip_y - 0.02, seat.z + side * 0.12)
		var ankle := Vector3(seat.x + 0.41, floor_top + 0.1, seat.z + side * 0.13)
		parts.limb("pants_dark", hip, knee, 0.072)
		parts.limb("pants_dark", knee, ankle, 0.055)
		var shoe_center := Vector3(ankle.x + 0.07, floor_top + 0.045, ankle.z)
		parts.turned_box(
			"shoe_black", shoe_center, Vector3(0.27, 0.09, 0.1), Vector3(0.0, side * 0.15, 0.0)
		)


static func _add_body(parts: HouseParts, seat: Vector3) -> void:
	var pelvis := Vector3(seat.x - 0.03, seat.y + 0.17, seat.z)
	var chest := Vector3(seat.x + 0.28, seat.y + 0.5, seat.z - 0.01)
	parts.limb("shirt_plaid", pelvis, chest, 0.16)
	var collar := chest + Vector3(0.05, 0.04, 0.0)
	parts.squashed_ball("shirt_plaid", collar, Vector3(0.1, 0.07, 0.17), Vector3(0.0, 0.0, -0.7))
	var neck_start := chest + Vector3(0.04, 0.05, 0.0)
	var neck_end := head_position() + Vector3(-0.08, -0.02, 0.0)
	parts.limb("skin", neck_start, neck_end, 0.048)


static func _add_arms(parts: HouseParts, seat: Vector3) -> void:
	var table_y := HouseDining.table_top() + FOREARM_RADIUS
	var reaching_shoulder := Vector3(seat.x + 0.26, seat.y + 0.52, seat.z + 0.19)
	var reaching_elbow := Vector3(seat.x + 0.44, table_y + 0.01, seat.z + 0.25)
	var reaching_wrist := Vector3(seat.x + 0.6, table_y, seat.z + 0.15)
	parts.limb("shirt_plaid", reaching_shoulder, reaching_elbow, ARM_RADIUS)
	parts.limb("shirt_plaid", reaching_elbow, reaching_wrist, FOREARM_RADIUS)
	var reaching_hand := reaching_wrist + Vector3(0.05, 0.005, -0.01)
	parts.squashed_ball("skin", reaching_hand, Vector3(0.055, 0.028, 0.045), Vector3(0.0, 0.5, 0.2))
	var finger_tip := reaching_hand + Vector3(0.03, 0.0, 0.035)
	parts.limb("skin", reaching_hand, finger_tip, 0.012)
	var folded_shoulder := Vector3(seat.x + 0.26, seat.y + 0.52, seat.z - 0.19)
	var folded_elbow := Vector3(seat.x + 0.45, table_y + 0.01, seat.z - 0.27)
	var folded_wrist := Vector3(seat.x + 0.56, table_y, seat.z + 0.03)
	parts.limb("shirt_plaid", folded_shoulder, folded_elbow, ARM_RADIUS)
	parts.limb("shirt_plaid", folded_elbow, folded_wrist, FOREARM_RADIUS)
	var folded_hand := folded_wrist + Vector3(0.03, 0.0, 0.05)
	parts.squashed_ball("skin", folded_hand, Vector3(0.05, 0.026, 0.05), Vector3(0.0, -0.4, 0.0))


static func _add_head(parts: HouseParts) -> void:
	var head := head_position()
	parts.squashed_ball("skin", head, Vector3(0.1, 0.112, 0.095), Vector3(0.0, 0.0, -1.1))
	var ear := head + Vector3(-0.01, 0.03, 0.09)
	parts.squashed_ball("skin", ear, Vector3(0.022, 0.03, 0.012), Vector3(0.0, 0.0, -0.4))
	var jaw := head + Vector3(0.05, -0.06, -0.01)
	parts.squashed_ball("skin", jaw, Vector3(0.06, 0.04, 0.07), Vector3(0.0, 0.0, -0.9))

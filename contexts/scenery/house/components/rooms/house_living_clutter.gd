class_name HouseLivingClutter
extends RefCounted


static func build(parts: HouseParts) -> void:
	var top := HouseLivingRoom.coffee_table_top()
	_add_coffee_table_things(parts, top)
	_add_pizza_box(parts, Vector3(-5.05, top, 0.33))
	_add_floor_things(parts)
	_add_entry_things(parts)
	_add_fallen_frame(parts, Vector3(-4.1, HouseLayout.FLOOR_TOP, -1.35))


static func _add_coffee_table_things(parts: HouseParts, top: float) -> void:
	HouseSmallProps.can(parts, Vector3(-5.85, top, 0.1), "can_silver", Vector3.ZERO)
	HouseSmallProps.can(parts, Vector3(-5.74, top, 0.16), "can_silver", Vector3.ZERO)
	HouseSmallProps.can(parts, Vector3(-5.3, top, 0.52), "can_blue", Vector3.ZERO)
	HouseSmallProps.crushed_can(parts, Vector3(-5.55, top + 0.02, 0.45), "can_silver", 0.4)
	HouseSmallProps.can(
		parts, Vector3(-5.62, top + 0.033, 0.3), "can_silver", Vector3(PI * 0.5, 0.0, 0.9)
	)
	HouseSmallProps.ashtray(parts, Vector3(-5.45, top, 0.15), 5)
	HouseSmallProps.mug(parts, Vector3(-5.85, top, 0.48), "mug_white", 1.2)
	var remote := Vector3(-5.25, top + 0.01, 0.1)
	parts.turned_box("black_plastic", remote, Vector3(0.2, 0.02, 0.055), Vector3(0.0, 0.7, 0.0))
	for button_index: int in range(3):
		var button := (
			remote
			+ Basis(Vector3.UP, 0.7) * Vector3(-0.05 + float(button_index) * 0.04, 0.012, 0.0)
		)
		parts.box("plastic_red", button, Vector3(0.012, 0.004, 0.012))
	var candle := Vector3(-5.12, top, 0.1)
	parts.cylinder("wax", candle, 0.035, 0.07)
	parts.cylinder("wax", candle, 0.06, 0.004)
	parts.rod("ash", candle + Vector3.UP * 0.07, candle + Vector3(0.0, 0.085, 0.003), 0.002)
	parts.turned_box(
		"plastic_red",
		Vector3(-5.2, top + 0.006, 0.23),
		Vector3(0.025, 0.012, 0.07),
		Vector3(0.0, 0.3, 0.0)
	)
	HouseSmallProps.pill_bottle(parts, Vector3(-5.66, top, 0.55))
	var shelf_top := HouseLayout.FLOOR_TOP + 0.12
	for magazine_index: int in range(3):
		var magazine := Vector3(
			-5.5 + float(magazine_index) * 0.04,
			shelf_top + 0.004 + float(magazine_index) * 0.006,
			0.3
		)
		parts.turned_box(
			"magazine",
			magazine,
			Vector3(0.22, 0.005, 0.3),
			Vector3(0.0, float(magazine_index) * 0.3, 0.0)
		)


static func _add_pizza_box(parts: HouseParts, base: Vector3) -> void:
	var yaw := -0.3
	var turn := Vector3(0.0, yaw, 0.0)
	var box_frame := Transform3D(Basis(Vector3.UP, yaw), base)
	parts.turned_box(
		"cardboard", box_frame * Vector3(0.0, 0.015, 0.0), Vector3(0.4, 0.03, 0.4), turn
	)
	var hinge := box_frame * Vector3(0.0, 0.03, -0.2)
	var lid_turn := Vector3(-1.95, yaw, 0.0)
	var lid_center := hinge + Basis.from_euler(lid_turn) * Vector3(0.0, 0.0, 0.2)
	parts.turned_box("cardboard", lid_center, Vector3(0.4, 0.008, 0.4), lid_turn)
	var slice_center := box_frame * Vector3(0.05, 0.035, 0.04)
	parts.turned_box(
		"pizza", slice_center, Vector3(0.16, 0.012, 0.12), turn + Vector3(0.0, 0.5, 0.0)
	)
	var crust := box_frame * Vector3(-0.08, 0.035, -0.06)
	parts.turned_box("pizza", crust, Vector3(0.1, 0.015, 0.025), turn + Vector3(0.0, -0.4, 0.0))


static func _add_floor_things(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP + 0.017
	HouseSmallProps.crushed_can(parts, Vector3(-4.6, floor_top + 0.02, 0.85), "can_silver", 1.7)
	HouseSmallProps.can(
		parts, Vector3(-6.15, floor_top + 0.033, 0.75), "can_blue", Vector3(PI * 0.5, 0.0, 2.2)
	)
	var jacket := Vector3(-4.6, floor_top + 0.03, -0.25)
	parts.turned_box("cloth_dark", jacket, Vector3(0.55, 0.05, 0.4), Vector3(0.05, 0.6, 0.0))
	parts.turned_box(
		"cloth_dark",
		jacket + Vector3(0.25, 0.02, 0.18),
		Vector3(0.45, 0.04, 0.12),
		Vector3(0.0, 1.4, 0.1)
	)
	for tape_index: int in range(2):
		var tape := Vector3(-5.6 + float(tape_index) * 0.25, floor_top + 0.013, -1.3)
		parts.turned_box(
			"black_plastic",
			tape,
			Vector3(0.19, 0.025, 0.105),
			Vector3(0.0, float(tape_index) * 1.1, 0.0)
		)
	HouseSmallProps.trash_bag(parts, Vector3(-3.4, HouseLayout.FLOOR_TOP + 0.24, -1.75), 0.26, 0.5)


static func _add_entry_things(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var front_face := HouseLayout.inner_max_z()
	var bat_foot := Vector3(-3.0, floor_top + 0.02, front_face - 0.15)
	parts.rod("wood_post", bat_foot, Vector3(-2.92, floor_top + 0.82, front_face - 0.04), 0.03)
	parts.ball("wood_post", bat_foot, 0.033)
	var rail_center := Vector3(-3.35, floor_top + 1.65, front_face - 0.015)
	parts.box("wood_furniture", rail_center, Vector3(0.5, 0.08, 0.02))
	for hook_offset: float in [-0.18, 0.0, 0.18]:
		var hook := rail_center + Vector3(hook_offset, 0.0, -0.01)
		parts.rod("brass", hook, hook + Vector3(0.0, 0.03, -0.06), 0.006)
	var coat_center := rail_center + Vector3(-0.15, -0.38, -0.08)
	parts.turned_box("cloth_dark", coat_center, Vector3(0.42, 0.72, 0.1), Vector3(0.05, 0.0, 0.04))
	var sleeve := coat_center + Vector3(0.2, -0.05, 0.02)
	parts.turned_box("cloth_dark", sleeve, Vector3(0.1, 0.6, 0.09), Vector3(0.0, 0.0, 0.1))
	var cap := rail_center + Vector3(0.18, -0.06, -0.06)
	parts.squashed_ball("cloth_red", cap, Vector3(0.1, 0.06, 0.1), Vector3(1.2, 0.0, 0.0))
	for shoe_index: int in range(3):
		var shoe := Vector3(-3.25 + float(shoe_index) * 0.2, floor_top + 0.05, front_face - 0.25)
		var shoe_turn := Vector3(0.0, 1.3 + float(shoe_index) * 0.5, float(shoe_index % 2) * 1.2)
		parts.turned_box("shoe_black", shoe, Vector3(0.28, 0.1, 0.11), shoe_turn)


static func _add_fallen_frame(parts: HouseParts, base: Vector3) -> void:
	var frame_center := base + Vector3(0.0, 0.03, 0.0)
	parts.turned_box(
		"wood_furniture", frame_center, Vector3(0.45, 0.02, 0.35), Vector3(0.05, 0.4, 0.0)
	)
	parts.turned_box(
		"photo",
		frame_center + Vector3(0.0, 0.012, 0.0),
		Vector3(0.38, 0.004, 0.28),
		Vector3(0.05, 0.4, 0.0)
	)
	var shard_turns: Array[Vector3] = [
		Vector3(0.0, 0.3, 0.1),
		Vector3(0.1, 1.2, 0.0),
		Vector3(0.0, 2.4, 0.05),
		Vector3(0.05, 3.1, 0.0),
		Vector3(0.0, 4.2, 0.1),
	]
	for shard_index: int in range(shard_turns.size()):
		var angle := float(shard_index) * 1.3
		var shard := base + Vector3(cos(angle) * 0.32, 0.006, sin(angle) * 0.25)
		parts.turned_box("glass_clear", shard, Vector3(0.07, 0.003, 0.04), shard_turns[shard_index])

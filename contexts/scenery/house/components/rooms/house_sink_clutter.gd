class_name HouseSinkClutter
extends RefCounted


static func build(parts: HouseParts) -> void:
	var top := HouseKitchen.counter_top()
	_add_left_basin(parts, top - 0.17)
	_add_right_basin(parts, top - 0.17)
	_add_left_counter(parts, top)
	_add_right_counter(parts, top)
	_add_stove_top(parts)
	_add_open_cabinet_shelves(parts)


static func _add_left_basin(parts: HouseParts, bottom: float) -> void:
	var leaning_base := Vector3(-0.26, bottom + 0.11, -1.86)
	HouseSmallProps.plate(parts, leaning_base, 0.13, Vector3(-1.15, 0.2, 0.0))
	HouseSmallProps.plate(parts, Vector3(-0.27, bottom, -1.7), 0.12, Vector3(0.05, 0.0, 0.04))
	HouseSmallProps.bowl(parts, Vector3(-0.17, bottom + 0.016, -1.66), true)
	HouseSmallProps.fork(parts, Vector3(-0.34, bottom + 0.02, -1.62), 0.6)
	HouseSmallProps.fork(parts, Vector3(-0.3, bottom + 0.025, -1.6), 0.9)
	HouseSmallProps.knife(parts, Vector3(-0.22, bottom + 0.03, -1.8), -0.4)


static func _add_right_basin(parts: HouseParts, bottom: float) -> void:
	var pot := HouseProfiles.open_cup(0.11, 0.115, 0.12, 0.004)
	parts.lathe("steel", Vector3(0.17, bottom, -1.76), pot, Vector3(0.0, 0.0, 0.05))
	var pan_base := Vector3(0.18, bottom + 0.125, -1.74)
	var pan_turn := Vector3(0.08, 0.0, -0.1)
	parts.lathe("copper", pan_base, HouseProfiles.open_cup(0.1, 0.13, 0.045, 0.004), pan_turn)
	var handle_start := pan_base + Vector3(0.12, 0.03, 0.04)
	var handle_end := handle_start + Vector3(0.22, 0.04, 0.08)
	parts.rod("pan_black", handle_start, handle_end, 0.012)
	var lid_base := pan_base + Vector3(-0.01, 0.03, 0.0)
	parts.lathe("glass_clear", lid_base, HouseProfiles.lid(0.11, 0.03), pan_turn)
	parts.ball("black_plastic", lid_base + Vector3(0.0, 0.035, 0.0), 0.014)
	var lying_mug := HouseProfiles.open_cup(0.04, 0.042, 0.095, 0.005)
	parts.lathe("mug_white", Vector3(0.05, bottom + 0.15, -1.6), lying_mug, Vector3(0.0, 0.0, 1.35))
	HouseSmallProps.tumbler(parts, Vector3(0.3, bottom, -1.6), "glass_clear")


static func _add_left_counter(parts: HouseParts, top: float) -> void:
	var holder := Vector3(-0.88, top, -1.95)
	parts.cylinder("black_plastic", holder, 0.07, 0.012)
	parts.cylinder("black_plastic", holder, 0.008, 0.32)
	parts.cylinder("paper_towel", holder + Vector3.UP * 0.015, 0.06, 0.27)
	parts.cylinder("cardboard", holder + Vector3.UP * 0.015, 0.02, 0.272)
	var sheet_center := holder + Vector3(0.0, 0.16, 0.062)
	parts.turned_box(
		"paper_towel", sheet_center, Vector3(0.1, 0.26, 0.002), Vector3(0.1, 0.0, 0.05)
	)
	HouseSmallProps.can(parts, Vector3(-0.92, top, -1.55), "can_red", Vector3.ZERO)
	HouseSmallProps.bowl(parts, Vector3(-0.7, top, -1.63), true)
	HouseSmallProps.mug(parts, Vector3(-0.62, top, -1.95), "mug_red", 2.4)
	_add_scissors(parts, Vector3(-0.6, top + 0.003, -1.5))
	var jug_base := Vector3(-1.35, top, -1.88)
	parts.lathe("glass_clear", jug_base, HouseProfiles.bottle(0.08, 0.27, 0.025), Vector3.ZERO)
	parts.cylinder("plastic_blue", jug_base + Vector3.UP * 0.27, 0.028, 0.025)
	_add_french_press(parts, Vector3(-1.45, top, -1.6))
	var soap_base := Vector3(0.3, top, -2.035)
	parts.lathe("plastic_green", soap_base, HouseProfiles.bottle(0.03, 0.19, 0.01), Vector3.ZERO)
	parts.cylinder("plastic_white", soap_base + Vector3.UP * 0.19, 0.012, 0.03)
	var sponge_center := Vector3(-0.04, top + 0.015, -1.74)
	parts.turned_box(
		"plastic_yellow", sponge_center, Vector3(0.09, 0.03, 0.06), Vector3(0.0, 0.3, 0.0)
	)


static func _add_right_counter(parts: HouseParts, top: float) -> void:
	var cup := HouseProfiles.open_cup(0.04, 0.052, 0.1, 0.003)
	for stack_index: int in range(3):
		var cup_base := Vector3(0.6, top + float(stack_index) * 0.086, -1.95)
		parts.lathe("noodle_cup", cup_base, cup, Vector3.ZERO)
	parts.cylinder("noodle_lid", Vector3(0.6, top + 0.272, -1.95), 0.053, 0.004)
	parts.lathe("noodle_cup", Vector3(0.62, top + 0.05, -1.68), cup, Vector3(1.4, 0.4, 0.0))
	HouseSmallProps.tumbler(parts, Vector3(0.52, top, -1.58), "glass_clear")
	var block := Vector3(1.66, top + 0.11, -1.95)
	parts.turned_box("wood_furniture", block, Vector3(0.12, 0.22, 0.16), Vector3(-0.3, 0.0, 0.0))
	for knife_index: int in range(4):
		var slot := block + Vector3(-0.04 + float(knife_index) * 0.027, 0.13, 0.03)
		parts.rod("black_plastic", slot, slot + Vector3(0.0, 0.09, 0.03), 0.009)


static func _add_stove_top(parts: HouseParts) -> void:
	var spots := HouseAppliances.burner_spots()
	var pot_base := spots[2] + Vector3(0.0, 0.01, 0.0)
	parts.lathe("steel", pot_base, HouseProfiles.open_cup(0.1, 0.1, 0.14, 0.004), Vector3.ZERO)
	parts.lathe(
		"steel", pot_base + Vector3.UP * 0.14, HouseProfiles.lid(0.102, 0.025), Vector3.ZERO
	)
	parts.ball("black_plastic", pot_base + Vector3.UP * 0.168, 0.012)
	for side: float in [-1.0, 1.0]:
		var handle_center := pot_base + Vector3(side * 0.115, 0.11, 0.0)
		parts.ring("black_plastic", handle_center, 0.02, 0.005, Vector3(PI * 0.5, 0.0, 0.0))
	var kettle_base := spots[1] + Vector3(0.0, 0.01, 0.0)
	parts.lathe("steel", kettle_base, HouseProfiles.bottle(0.09, 0.17, 0.035), Vector3.ZERO)
	var spout_start := kettle_base + Vector3(0.07, 0.07, 0.0)
	parts.rod("steel", spout_start, spout_start + Vector3(0.09, 0.07, 0.0), 0.012)
	var handle_center := kettle_base + Vector3(0.0, 0.19, 0.0)
	parts.ring("black_plastic", handle_center, 0.06, 0.008, Vector3(PI * 0.5, 0.0, 0.0))


static func _add_scissors(parts: HouseParts, center: Vector3) -> void:
	parts.ring("plastic_orange", center + Vector3(-0.03, 0.0, 0.018), 0.022, 0.006, Vector3.ZERO)
	parts.ring("plastic_orange", center + Vector3(-0.03, 0.0, -0.018), 0.022, 0.006, Vector3.ZERO)
	var blade_turn := Vector3(0.0, 0.12, 0.0)
	parts.turned_box(
		"steel", center + Vector3(0.06, 0.0, 0.005), Vector3(0.12, 0.003, 0.012), blade_turn
	)
	parts.turned_box(
		"steel", center + Vector3(0.06, 0.003, -0.005), Vector3(0.12, 0.003, 0.012), -blade_turn
	)


static func _add_french_press(parts: HouseParts, base: Vector3) -> void:
	parts.lathe("glass_clear", base, HouseProfiles.open_cup(0.048, 0.048, 0.2, 0.003), Vector3.ZERO)
	parts.cylinder("food", base + Vector3.UP * 0.004, 0.044, 0.05)
	parts.cylinder("plastic_red", base + Vector3.UP * 0.2, 0.052, 0.02)
	parts.rod("chrome", base + Vector3.UP * 0.22, base + Vector3.UP * 0.3, 0.004)
	parts.ball("black_plastic", base + Vector3.UP * 0.3, 0.016)
	for side: float in [-1.0, 1.0]:
		var rail_low := base + Vector3(0.0, 0.0, side * 0.052)
		parts.rod("plastic_red", rail_low, rail_low + Vector3.UP * 0.2, 0.005)
	var handle_low := base + Vector3(0.08, 0.04, 0.0)
	parts.rod("plastic_red", handle_low, handle_low + Vector3.UP * 0.13, 0.012)


static func _add_open_cabinet_shelves(parts: HouseParts) -> void:
	var lower_shelf := HouseLayout.FLOOR_TOP + HouseKitchen.UPPER_BOTTOM + 0.02
	var upper_shelf := lower_shelf + 0.395
	for stack_index: int in range(5):
		var plate_base := Vector3(-0.8, lower_shelf + float(stack_index) * 0.018, -1.9)
		HouseSmallProps.plate(parts, plate_base, 0.11, Vector3.ZERO)
	HouseSmallProps.can(parts, Vector3(-0.92, upper_shelf, -1.95), "label_red", Vector3.ZERO)
	HouseSmallProps.can(parts, Vector3(-0.85, upper_shelf, -1.95), "can_blue", Vector3.ZERO)
	HouseSmallProps.can(
		parts, Vector3(-0.7, upper_shelf, -1.92), "label_red", Vector3(0.0, 0.0, 1.5)
	)
	parts.box("cardboard", Vector3(-0.75, upper_shelf + 0.15, -2.0), Vector3(0.16, 0.3, 0.06))

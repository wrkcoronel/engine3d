class_name HouseBathroom
extends RefCounted

const TUB_FRONT_Z := -1.33
const TUB_HEIGHT := 0.5
const TUB_WALL := 0.08
const SURROUND_TOP := 1.95
const CURTAIN_ROD_HEIGHT := 1.95
const VANITY_X := Vector2(2.65, 3.15)
const VANITY_Z := Vector2(-1.25, -0.35)
const VANITY_HEIGHT := 0.8
const TOILET_CENTER := Vector3(4.12, 0.0, -0.55)


static func build(parts: HouseParts) -> void:
	_add_tub(parts)
	_add_tub_fixtures(parts)
	_add_toilet(parts)
	_add_vanity(parts)
	_add_mirror_and_light(parts)
	_add_small_things(parts)


static func shower_curtain_pivot() -> Vector3:
	var rod_y := HouseLayout.FLOOR_TOP + CURTAIN_ROD_HEIGHT
	return Vector3(HouseLayout.BATH_WEST_X + 0.55, rod_y, TUB_FRONT_Z + 0.03)


static func add_shower_curtain(parts: HouseParts) -> void:
	var curtain_height := CURTAIN_ROD_HEIGHT - 0.42
	for fold_index: int in range(22):
		var along := -0.5 + float(fold_index) * 0.045
		var fold_side := 1.0
		if fold_index % 2 == 1:
			fold_side = -1.0
		var center := Vector3(along, -curtain_height * 0.5 - 0.03, fold_side * 0.015)
		var turn := Vector3(0.0, fold_side * 0.7, 0.0)
		parts.turned_box("shower_curtain", center, Vector3(0.05, curtain_height, 0.004), turn)
		if fold_index % 3 == 0:
			parts.ring(
				"chrome", Vector3(along, 0.0, 0.0), 0.018, 0.003, Vector3(PI * 0.5, 0.0, 0.0)
			)


static func _add_tub(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var west := HouseLayout.BATH_WEST_X
	var east := HouseLayout.BATH_EAST_X
	var back := HouseLayout.inner_min_z()
	var rim := floor_top + TUB_HEIGHT
	parts.solid_span(
		"porcelain", Vector3(west, floor_top, back), Vector3(east, floor_top + 0.06, TUB_FRONT_Z)
	)
	parts.solid_span(
		"porcelain",
		Vector3(west, floor_top, TUB_FRONT_Z - TUB_WALL),
		Vector3(east, rim, TUB_FRONT_Z)
	)
	parts.solid_span(
		"porcelain", Vector3(west, floor_top, back), Vector3(east, rim, back + TUB_WALL)
	)
	parts.solid_span(
		"porcelain", Vector3(west, floor_top, back), Vector3(west + TUB_WALL, rim, TUB_FRONT_Z)
	)
	parts.solid_span(
		"porcelain", Vector3(east - TUB_WALL, floor_top, back), Vector3(east, rim, TUB_FRONT_Z)
	)
	var surround_top := floor_top + SURROUND_TOP
	parts.span("fiberglass", Vector3(west, rim, back), Vector3(east, surround_top, back + 0.01))
	parts.span(
		"fiberglass", Vector3(west, rim, back), Vector3(west + 0.01, surround_top, TUB_FRONT_Z)
	)
	parts.span(
		"fiberglass", Vector3(east - 0.01, rim, back), Vector3(east, surround_top, TUB_FRONT_Z)
	)
	var drain := Vector3(east - 0.25, floor_top + 0.06, (back + TUB_FRONT_Z) * 0.5)
	parts.cylinder("shadow_black", drain, 0.03, 0.003)
	var ring_low := Vector3(west + TUB_WALL, floor_top + 0.18, back + TUB_WALL)
	var ring_high := Vector3(east - TUB_WALL, floor_top + 0.2, back + TUB_WALL + 0.004)
	parts.span("food", ring_low, ring_high)


static func _add_tub_fixtures(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var east := HouseLayout.BATH_EAST_X - 0.01
	var middle_z := (HouseLayout.inner_min_z() + TUB_FRONT_Z) * 0.5
	var spout := Vector3(east, floor_top + 0.62, middle_z)
	parts.rod("chrome", spout, spout + Vector3(-0.14, -0.02, 0.0), 0.016)
	for handle_side: float in [-0.12, 0.12]:
		var handle := Vector3(east, floor_top + 0.82, middle_z + handle_side)
		parts.rod("chrome", handle, handle + Vector3(-0.05, 0.0, 0.0), 0.02)
	var head_arm := Vector3(east, floor_top + 1.8, middle_z)
	var head := head_arm + Vector3(-0.12, -0.05, 0.0)
	parts.rod("chrome", head_arm, head, 0.01)
	parts.lathe(
		"chrome",
		head + Vector3(0.0, -0.04, 0.0),
		HouseProfiles.lid(0.045, 0.04),
		Vector3(PI, 0.0, 0.0)
	)
	var rod_y := floor_top + CURTAIN_ROD_HEIGHT
	var rod_start := Vector3(HouseLayout.BATH_WEST_X + 0.01, rod_y, TUB_FRONT_Z + 0.03)
	var rod_end := Vector3(HouseLayout.BATH_EAST_X - 0.01, rod_y, TUB_FRONT_Z + 0.03)
	parts.rod("chrome", rod_start, rod_end, 0.012)
	var shelf_top := floor_top + TUB_HEIGHT
	HouseSmallProps.bottle(
		parts, Vector3(4.3, shelf_top, -2.03), "plastic_blue", Vector2(0.03, 0.2)
	)
	HouseSmallProps.bottle(
		parts, Vector3(4.2, shelf_top, -2.03), "plastic_white", Vector2(0.028, 0.17)
	)
	parts.box("wax", Vector3(2.78, shelf_top + 0.012, -2.03), Vector3(0.08, 0.025, 0.05))


static func _add_toilet(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var base := TOILET_CENTER + Vector3.UP * floor_top
	parts.lathe("porcelain", base, HouseProfiles.open_cup(0.13, 0.19, 0.4, 0.03), Vector3.ZERO)
	parts.cylinder("shadow_black", base + Vector3.UP * 0.25, 0.1, 0.004)
	parts.ring("plastic_white", base + Vector3.UP * 0.41, 0.165, 0.022, Vector3.ZERO)
	var east := HouseLayout.BATH_EAST_X
	var tank_low := Vector3(east - 0.2, floor_top + 0.38, base.z - 0.22)
	parts.span("porcelain", tank_low, Vector3(east - 0.01, floor_top + 0.8, base.z + 0.22))
	var lid_low := Vector3(east - 0.22, floor_top + 0.8, base.z - 0.24)
	parts.span("porcelain", lid_low, Vector3(east - 0.005, floor_top + 0.83, base.z + 0.24))
	var handle := Vector3(east - 0.21, floor_top + 0.74, base.z - 0.15)
	parts.box("chrome", handle, Vector3(0.012, 0.015, 0.08))
	var lid_center := Vector3(east - 0.25, floor_top + 0.62, base.z)
	parts.turned_box(
		"plastic_white", lid_center, Vector3(0.03, 0.42, 0.38), Vector3(0.0, 0.0, -0.18)
	)
	var block_low := Vector3(base.x - 0.22, floor_top, base.z - 0.24)
	var block_high := Vector3(east, floor_top + 0.44, base.z + 0.24)
	parts.collider((block_low + block_high) * 0.5, block_high - block_low)


static func _add_vanity(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var top := floor_top + VANITY_HEIGHT
	var low := Vector3(VANITY_X.x, floor_top, VANITY_Z.x)
	parts.solid_span("wood_cabinet", low, Vector3(VANITY_X.y, top - 0.03, VANITY_Z.y))
	parts.solid_span(
		"counter",
		Vector3(VANITY_X.x, top - 0.03, VANITY_Z.x - 0.02),
		Vector3(VANITY_X.y + 0.02, top, VANITY_Z.y + 0.02)
	)
	var door_width := (VANITY_Z.y - VANITY_Z.x) * 0.5
	for door_index: int in range(2):
		var door_z := VANITY_Z.x + door_width * (float(door_index) + 0.5)
		var door_center := Vector3(VANITY_X.y, floor_top + 0.42, door_z)
		var knob := Vector2(door_width * 0.35 * (1.0 - float(door_index) * 2.0), 0.2)
		HouseKitchen.door_front(
			parts, door_center, Vector2(door_width - 0.03, 0.62), Vector3.RIGHT, knob
		)
	var basin_base := Vector3((VANITY_X.x + VANITY_X.y) * 0.5, top, (VANITY_Z.x + VANITY_Z.y) * 0.5)
	parts.lathe(
		"porcelain", basin_base, HouseProfiles.open_cup(0.11, 0.16, 0.1, 0.01), Vector3.ZERO
	)
	parts.cylinder("shadow_black", basin_base + Vector3.UP * 0.011, 0.02, 0.002)
	var faucet := Vector3(VANITY_X.x + 0.05, top, basin_base.z)
	parts.cylinder("chrome", faucet, 0.022, 0.06)
	parts.rod("chrome", faucet + Vector3.UP * 0.06, faucet + Vector3(0.1, 0.08, 0.0), 0.01)


static func _add_mirror_and_light(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var wall_x := HouseLayout.BATH_WEST_X
	var middle_z := (VANITY_Z.x + VANITY_Z.y) * 0.5
	var cabinet_center := Vector3(wall_x + 0.04, floor_top + 1.45, middle_z)
	parts.box("trim_white", cabinet_center, Vector3(0.08, 0.62, 0.66))
	var mirror_center := cabinet_center + Vector3(0.042, 0.0, 0.0)
	parts.box("mirror", mirror_center, Vector3(0.004, 0.56, 0.6))
	var crack_turns: Array[float] = [0.5, -0.7, 1.2, -0.2]
	for crack_index: int in range(crack_turns.size()):
		var crack := (
			mirror_center
			+ Vector3(0.003, 0.08 - float(crack_index) * 0.05, 0.05 - float(crack_index) * 0.04)
		)
		parts.turned_box(
			"shadow_black",
			crack,
			Vector3(0.002, 0.2, 0.004),
			Vector3(crack_turns[crack_index], 0.0, 0.0)
		)
	var bar_center := Vector3(wall_x + 0.05, floor_top + 1.86, middle_z)
	parts.box("trim_aluminum", bar_center, Vector3(0.06, 0.08, 0.62))
	for bulb_index: int in range(3):
		var bulb := bar_center + Vector3(0.06, -0.02, -0.2 + float(bulb_index) * 0.2)
		parts.ball("bulb_glass", bulb, 0.04)


static func _add_small_things(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var top := floor_top + VANITY_HEIGHT
	var cup := Vector3(2.75, top, -1.15)
	HouseSmallProps.tumbler(parts, cup, "glass_clear")
	parts.rod("plastic_blue", cup + Vector3(0.0, 0.03, 0.0), cup + Vector3(0.02, 0.2, 0.02), 0.005)
	parts.rod(
		"plastic_red", cup + Vector3(0.01, 0.03, -0.01), cup + Vector3(-0.025, 0.19, -0.015), 0.005
	)
	HouseSmallProps.pill_bottle(parts, Vector3(3.05, top, -1.18))
	HouseSmallProps.pill_bottle(parts, Vector3(3.08, top, -1.08))
	parts.turned_box(
		"pill_orange",
		Vector3(3.0, top + 0.02, -0.46),
		Vector3(0.02, 0.04, 0.02),
		Vector3(PI * 0.5, 0.0, 0.3)
	)
	var mat_low := Vector3(3.2, floor_top + 0.005, -1.3)
	parts.span("bath_mat", mat_low, Vector3(3.9, floor_top + 0.015, -0.85))
	var bar_y := floor_top + 1.1
	var bar_z := HouseLayout.BATH_FRONT_Z - 0.04
	parts.rod("chrome", Vector3(4.02, bar_y, bar_z), Vector3(4.44, bar_y, bar_z), 0.01)
	parts.box("towel", Vector3(4.23, bar_y - 0.25, bar_z - 0.012), Vector3(0.38, 0.5, 0.012))
	parts.box("towel", Vector3(4.23, bar_y - 0.18, bar_z + 0.012), Vector3(0.38, 0.36, 0.012))
	var roll_center := Vector3(HouseLayout.BATH_EAST_X - 0.07, floor_top + 0.62, -0.12)
	var roll_axis := Vector3(0.0, 0.0, 0.07)
	parts.rod("chrome", roll_center - roll_axis, roll_center + roll_axis, 0.008)
	var wall_offset := Vector3(0.06, 0.0, 0.0)
	parts.rod("chrome", roll_center - roll_axis, roll_center - roll_axis + wall_offset, 0.006)
	parts.rod("chrome", roll_center + roll_axis, roll_center + roll_axis + wall_offset, 0.006)
	var roll_base := roll_center + Vector3(0.0, 0.0, -0.05)
	var roll_turn := Vector3(PI * 0.5, 0.0, 0.0)
	parts.lathe("paper_towel", roll_base, HouseProfiles.solid(0.055, 0.1), roll_turn)
	var bin_base := Vector3(3.35, floor_top, -0.12)
	parts.lathe(
		"plastic_white", bin_base, HouseProfiles.open_cup(0.1, 0.12, 0.25, 0.006), Vector3.ZERO
	)
	parts.squashed_ball(
		"paper",
		bin_base + Vector3(0.0, 0.25, 0.0),
		Vector3(0.06, 0.04, 0.05),
		Vector3(0.3, 0.0, 0.0)
	)
	var plunger_foot := Vector3(4.42, floor_top, 0.6)
	parts.lathe("plastic_red", plunger_foot, HouseProfiles.lid(0.07, 0.07), Vector3.ZERO)
	parts.rod(
		"wood_post",
		plunger_foot + Vector3.UP * 0.07,
		plunger_foot + Vector3(0.03, 0.55, 0.06),
		0.012
	)
	parts.turned_box(
		"magazine",
		Vector3(3.75, floor_top + 0.004, -0.2),
		Vector3(0.21, 0.006, 0.28),
		Vector3(0.0, 0.6, 0.0)
	)

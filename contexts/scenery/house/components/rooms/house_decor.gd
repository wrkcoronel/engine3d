class_name HouseDecor
extends RefCounted

const CLOCK_CENTER := Vector3(2.538, 2.62, -0.2)
const SMOKE_DETECTOR := Vector3(4.1, 2.9, 1.5)
const FRAME_DEPTH := 0.02


static func build(parts: HouseParts) -> void:
	_add_frames(parts)
	_add_kitchen_wall(parts)
	_add_ceiling_lights(parts)
	_add_ceiling_fan(parts, Vector3(-5.0, HouseLayout.ceiling_y(), 0.25))
	_add_hall_things(parts)
	_add_switches(parts)


static func clock_position() -> Vector3:
	return CLOCK_CENTER


static func smoke_led_position() -> Vector3:
	return SMOKE_DETECTOR + Vector3(0.03, -0.032, 0.0)


static func frame(
	parts: HouseParts, center: Vector3, facing: Vector3, size: Vector2, tilt: float
) -> void:
	var yaw := atan2(facing.x, facing.z)
	var turn := Vector3(0.0, yaw, tilt)
	var frame_basis := Basis.from_euler(turn)
	parts.turned_box(
		"wood_furniture",
		center + facing * FRAME_DEPTH * 0.5,
		Vector3(size.x, size.y, FRAME_DEPTH),
		turn
	)
	var picture := center + facing * (FRAME_DEPTH + 0.002)
	parts.turned_box("photo", picture, Vector3(size.x - 0.06, size.y - 0.06, 0.004), turn)
	var glass := center + facing * (FRAME_DEPTH + 0.005)
	parts.turned_box("glass_clear", glass, Vector3(size.x - 0.06, size.y - 0.06, 0.002), turn)
	var nail := center + frame_basis * Vector3(0.0, size.y * 0.5 + 0.02, 0.0)
	parts.ball("brass", nail, 0.004)


static func _add_frames(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var front := HouseLayout.inner_max_z()
	var back := HouseLayout.inner_min_z()
	var west := HouseLayout.inner_min_x()
	frame(parts, Vector3(-0.3, floor_top + 1.6, front), Vector3.FORWARD, Vector2(0.3, 0.38), 0.04)
	frame(parts, Vector3(west, floor_top + 1.55, 0.5), Vector3.RIGHT, Vector2(0.4, 0.3), -0.06)
	frame(parts, Vector3(west, floor_top + 1.3, 1.15), Vector3.RIGHT, Vector2(0.22, 0.28), 0.0)
	frame(parts, Vector3(-6.75, floor_top + 1.5, back), Vector3.BACK, Vector2(0.5, 0.38), 0.03)
	frame(parts, Vector3(3.3, floor_top + 1.55, front), Vector3.FORWARD, Vector2(0.26, 0.32), -0.12)
	frame(parts, Vector3(4.05, floor_top + 1.6, front), Vector3.FORWARD, Vector2(0.3, 0.24), 0.05)
	frame(
		parts,
		Vector3(HouseLayout.BEDROOM_WEST_X, floor_top + 1.5, -0.4),
		Vector3.RIGHT,
		Vector2(0.34, 0.44),
		0.08
	)


static func _add_kitchen_wall(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var wall_x := HouseLayout.KITCHEN_EAST_X
	var clock_turn := Vector3(0.0, 0.0, PI * 0.5)
	parts.lathe(
		"plastic_white",
		CLOCK_CENTER + Vector3(0.012, 0.0, 0.0),
		HouseProfiles.solid(0.15, 0.025),
		clock_turn
	)
	parts.lathe(
		"paper",
		CLOCK_CENTER + Vector3(-0.0135, 0.0, 0.0),
		HouseProfiles.solid(0.13, 0.002),
		clock_turn
	)
	parts.turned_box(
		"black_plastic",
		CLOCK_CENTER + Vector3(-0.017, 0.03, 0.02),
		Vector3(0.002, 0.08, 0.008),
		Vector3(-0.6, 0.0, 0.0)
	)
	parts.turned_box(
		"black_plastic",
		CLOCK_CENTER + Vector3(-0.018, -0.01, -0.04),
		Vector3(0.002, 0.1, 0.006),
		Vector3(1.9, 0.0, 0.0)
	)
	var phone := Vector3(wall_x - 0.04, floor_top + 1.4, 0.35)
	parts.box("appliance_beige", phone, Vector3(0.08, 0.22, 0.1))
	parts.turned_box(
		"appliance_beige",
		phone + Vector3(-0.05, 0.02, 0.0),
		Vector3(0.05, 0.21, 0.06),
		Vector3(0.0, 0.0, 0.05)
	)
	for coil_index: int in range(26):
		var coil_drop := -0.12 - float(coil_index) * 0.016
		var coil_sway := 0.03 * sin(float(coil_index) * 0.25)
		var coil := phone + Vector3(-0.07, coil_drop, coil_sway)
		parts.ring("black_plastic", coil, 0.012, 0.003, Vector3.ZERO)
	var calendar := Vector3(wall_x - 0.003, floor_top + 1.45, -0.45)
	parts.box("paper", calendar, Vector3(0.004, 0.42, 0.3))
	parts.box("label_red", calendar + Vector3(-0.002, 0.13, 0.0), Vector3(0.002, 0.12, 0.28))
	for row: int in range(4):
		var grid_line := calendar + Vector3(-0.003, -0.02 - float(row) * 0.05, 0.0)
		parts.box("black_plastic", grid_line, Vector3(0.001, 0.003, 0.26))


static func _add_ceiling_lights(parts: HouseParts) -> void:
	var ceiling := HouseLayout.ceiling_y()
	for spot: Vector3 in [
		Vector3(0.4, ceiling, -0.5), Vector3(3.2, ceiling, 1.5), Vector3(5.9, ceiling, 0.4)
	]:
		parts.cylinder("trim_aluminum", spot + Vector3(0.0, -0.015, 0.0), 0.16, 0.015)
		parts.lathe(
			"dome_glass",
			spot + Vector3(0.0, -0.13, 0.0),
			HouseProfiles.dome(0.15, 0.115),
			Vector3.ZERO
		)
		parts.ball("brass", spot + Vector3(0.0, -0.135, 0.0), 0.012)
	var pendant_top := Vector3(0.55, ceiling, 1.65)
	var pendant_shade := pendant_top + Vector3(0.0, -0.62, 0.0)
	parts.cylinder("brass", pendant_top + Vector3(0.0, -0.02, 0.0), 0.06, 0.02)
	parts.rod("brass", pendant_top, pendant_shade + Vector3.UP * 0.12, 0.004)
	parts.lathe("lamp_shade", pendant_shade, HouseProfiles.shade(0.2, 0.06, 0.13), Vector3.ZERO)
	parts.ball("bulb_glass", pendant_shade + Vector3(0.0, 0.05, 0.0), 0.04)


static func _add_ceiling_fan(parts: HouseParts, mount: Vector3) -> void:
	var hub := mount + Vector3(0.0, -0.3, 0.0)
	parts.rod("brass", mount, hub, 0.012)
	parts.cylinder("brass", hub + Vector3(0.0, -0.05, 0.0), 0.09, 0.1)
	parts.lathe(
		"dome_glass", hub + Vector3(0.0, -0.17, 0.0), HouseProfiles.dome(0.08, 0.12), Vector3.ZERO
	)
	for blade_index: int in range(5):
		var angle := TAU * float(blade_index) / 5.0 + 0.3
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var droop := 0.0
		if blade_index == 2:
			droop = 0.35
		var blade_center := hub + direction * 0.42 + Vector3(0.0, -0.02 - droop * 0.2, 0.0)
		var blade_turn := Vector3(0.12, -angle, droop)
		parts.turned_box("wood_furniture", blade_center, Vector3(0.55, 0.008, 0.13), blade_turn)
		parts.rod("brass", hub, hub + direction * 0.16, 0.008)
	parts.rod("brass", hub + Vector3(0.0, -0.1, 0.0), hub + Vector3(0.0, -0.4, 0.0), 0.0015)
	parts.ball("brass", hub + Vector3(0.0, -0.4, 0.0), 0.008)


static func _add_hall_things(parts: HouseParts) -> void:
	parts.cylinder("plastic_white", SMOKE_DETECTOR + Vector3(0.0, -0.03, 0.0), 0.065, 0.03)
	var thermostat := Vector3(4.2, HouseLayout.FLOOR_TOP + 1.45, HouseLayout.HALL_BACK_Z + 0.015)
	parts.box("appliance_beige", thermostat, Vector3(0.12, 0.08, 0.03))
	parts.box("screen_dark", thermostat + Vector3(0.0, 0.01, 0.016), Vector3(0.05, 0.025, 0.002))
	var runner_low := Vector3(2.75, HouseLayout.FLOOR_TOP + 0.005, 1.2)
	parts.span("rug", runner_low, Vector3(4.4, HouseLayout.FLOOR_TOP + 0.013, 1.85))


static func _add_switches(parts: HouseParts) -> void:
	var height := HouseLayout.FLOOR_TOP + 1.2
	var front := HouseLayout.inner_max_z()
	parts.box("plastic_white", Vector3(-1.62, height, front - 0.004), Vector3(0.07, 0.12, 0.008))
	parts.box(
		"plastic_white",
		Vector3(HouseLayout.KITCHEN_EAST_X - 0.004, height, 0.75),
		Vector3(0.008, 0.12, 0.07)
	)
	parts.box(
		"plastic_white",
		Vector3(HouseLayout.BEDROOM_WEST_X + 0.004, height, 0.9),
		Vector3(0.008, 0.12, 0.07)
	)
	parts.box(
		"plastic_white",
		Vector3(2.9, height, HouseLayout.HALL_BACK_Z + 0.004),
		Vector3(0.07, 0.12, 0.008)
	)

class_name HouseYard
extends RefCounted

const PORCH_LIGHT_ALONG := -1.55
const PORCH_LIGHT_HEIGHT := 1.95


static func build(parts: HouseParts) -> void:
	_add_ground(parts)
	_add_hitch(parts)
	_add_porch_light_fixture(parts)
	_add_meter(parts)
	_add_tires(parts)
	_add_propane_tank(parts)
	_add_trash(parts)
	_add_grill(parts)
	_add_lawn_chair(parts)
	_add_mailbox(parts)


static func porch_bulb_position() -> Vector3:
	var height := HouseLayout.FLOOR_TOP + PORCH_LIGHT_HEIGHT
	return Vector3(PORCH_LIGHT_ALONG, height, HouseLayout.HALF_WIDTH + 0.11)


static func _add_ground(parts: HouseParts) -> void:
	var yard := HouseLayout.YARD
	var low := Vector3(yard.position.x, 0.0, yard.position.y)
	var high := Vector3(yard.end.x, 0.01, yard.end.y)
	parts.span("yard_dirt", low, high)
	var drive_low := Vector3(3.5, 0.01, 3.0)
	var drive_high := Vector3(yard.end.x, 0.018, yard.end.y)
	parts.span("gravel", drive_low, drive_high)


static func _add_hitch(parts: HouseParts) -> void:
	var wall_x := -HouseLayout.HALF_LENGTH
	var coupler := Vector3(wall_x - 1.25, 0.42, 0.0)
	parts.rod("rust_metal", Vector3(wall_x, 0.42, 0.62), coupler, 0.04)
	parts.rod("rust_metal", Vector3(wall_x, 0.42, -0.62), coupler, 0.04)
	parts.box("rust_metal", coupler + Vector3(-0.12, 0.02, 0.0), Vector3(0.28, 0.12, 0.12))
	var jack_top := Vector3(wall_x - 0.85, 0.62, 0.14)
	var jack_foot := Vector3(wall_x - 0.85, 0.04, 0.14)
	parts.rod("rust_metal", jack_top, jack_foot, 0.035)
	parts.box("rust_metal", jack_foot, Vector3(0.2, 0.03, 0.2))
	parts.rod("rust_metal", jack_top, jack_top + Vector3(0.0, 0.05, 0.22), 0.01)
	parts.box("concrete_block", Vector3(wall_x - 1.05, 0.1, 0.0), Vector3(0.4, 0.2, 0.2))


static func _add_porch_light_fixture(parts: HouseParts) -> void:
	var bulb := porch_bulb_position()
	var plate_center := Vector3(bulb.x, bulb.y, HouseLayout.HALF_WIDTH + 0.008)
	parts.box("black_plastic", plate_center, Vector3(0.12, 0.2, 0.016))
	parts.rod("black_plastic", plate_center, bulb + Vector3(0.0, 0.1, 0.0), 0.012)
	var cap_center := bulb + Vector3(0.0, 0.1, 0.0)
	parts.lathe("black_plastic", cap_center, HouseProfiles.lid(0.075, 0.05), Vector3.ZERO)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		var bar_offset := Vector3(corner.x * 0.05, 0.0, corner.y * 0.05)
		var bar_top := cap_center + bar_offset
		var bar_bottom := bulb + bar_offset + Vector3(0.0, -0.09, 0.0)
		parts.rod("black_plastic", bar_top, bar_bottom, 0.005)
	parts.box("black_plastic", bulb + Vector3(0.0, -0.1, 0.0), Vector3(0.12, 0.012, 0.12))
	var wire_start := plate_center + Vector3(0.0, -0.1, 0.0)
	var wire_end := Vector3(bulb.x + 0.05, 0.8, HouseLayout.HALF_WIDTH + 0.01)
	parts.rod("black_plastic", wire_start, wire_end, 0.004)


static func _add_meter(parts: HouseParts) -> void:
	var meter_center := Vector3(6.8, 1.35, -HouseLayout.HALF_WIDTH - 0.06)
	parts.box("trim_aluminum", meter_center, Vector3(0.28, 0.4, 0.1))
	var dome_base := meter_center + Vector3(0.0, 0.0, -0.05)
	parts.lathe(
		"glass_clear", dome_base, HouseProfiles.solid(0.08, 0.06), Vector3(-PI * 0.5, 0.0, 0.0)
	)
	parts.rod("rust_metal", meter_center + Vector3(0.0, -0.2, 0.0), Vector3(6.8, 0.0, -2.26), 0.02)
	parts.ring("plastic_green", Vector3(6.4, 0.03, -2.75), 0.22, 0.012, Vector3.ZERO)
	parts.ring("plastic_green", Vector3(6.42, 0.05, -2.74), 0.2, 0.012, Vector3(0.05, 0.0, 0.0))


static func _add_tires(parts: HouseParts) -> void:
	parts.ring("rubber", Vector3(-6.2, 0.1, -3.1), 0.28, 0.1, Vector3.ZERO)
	parts.ring("rubber", Vector3(-6.18, 0.3, -3.08), 0.28, 0.1, Vector3(0.08, 0.0, 0.05))
	parts.ring("rubber", Vector3(3.0, 0.36, 2.55), 0.28, 0.1, Vector3(1.3, 0.0, 0.0))
	parts.collider(Vector3(-6.2, 0.2, -3.1), Vector3(0.72, 0.4, 0.72))


static func _add_propane_tank(parts: HouseParts) -> void:
	var base := Vector3(7.75, 0.0, -1.1)
	parts.limb("propane_white", base + Vector3(0.0, 0.22, 0.0), base + Vector3(0.0, 0.95, 0.0), 0.2)
	parts.ring("propane_white", base + Vector3(0.0, 1.17, 0.0), 0.12, 0.015, Vector3.ZERO)
	parts.cylinder("brass", base + Vector3(0.0, 1.15, 0.0), 0.025, 0.07)
	var hose_start := base + Vector3(0.0, 1.2, 0.0)
	var hose_end := Vector3(HouseLayout.HALF_LENGTH + 0.02, 0.9, -1.1)
	parts.rod("black_plastic", hose_start, hose_end, 0.008)
	parts.collider(base + Vector3(0.0, 0.6, 0.0), Vector3(0.42, 1.2, 0.42))


static func _add_trash(parts: HouseParts) -> void:
	parts.squashed_ball(
		"trash_bag", Vector3(-6.6, 0.22, 2.85), Vector3(0.3, 0.24, 0.27), Vector3(0.1, 0.4, 0.0)
	)
	parts.squashed_ball(
		"trash_bag", Vector3(-6.05, 0.2, 3.05), Vector3(0.26, 0.21, 0.3), Vector3(0.0, 1.1, 0.15)
	)
	parts.squashed_ball(
		"trash_bag", Vector3(-6.35, 0.5, 2.95), Vector3(0.24, 0.2, 0.22), Vector3(0.3, 0.0, 0.2)
	)
	parts.box("concrete_block", Vector3(-3.6, 0.1, 3.0), Vector3(0.4, 0.2, 0.2))
	parts.turned_box(
		"concrete_block", Vector3(-3.55, 0.3, 3.05), Vector3(0.4, 0.2, 0.2), Vector3(0.0, 0.6, 0.0)
	)
	parts.cylinder("can_silver", Vector3(-1.0, 0.0, 3.6), 0.033, 0.12)
	parts.turned_box(
		"can_silver", Vector3(-0.7, 0.03, 3.9), Vector3(0.06, 0.06, 0.12), Vector3(0.0, 0.7, 0.0)
	)


static func _add_grill(parts: HouseParts) -> void:
	var bowl_base := Vector3(-6.3, 0.62, -4.3)
	parts.lathe("rust_metal", bowl_base, HouseProfiles.bowl(0.28, 0.24), Vector3.ZERO)
	for leg_index: int in range(3):
		var angle := TAU * float(leg_index) / 3.0
		var foot := Vector3(-6.3 + cos(angle) * 0.3, 0.0, -4.3 + sin(angle) * 0.3)
		parts.rod("rust_metal", bowl_base + Vector3(0.0, 0.05, 0.0), foot, 0.012)
	var lid_center := Vector3(-5.85, 0.2, -4.7)
	parts.lathe("rust_metal", lid_center, HouseProfiles.lid(0.28, 0.2), Vector3(1.2, 0.3, 0.0))


static func _add_lawn_chair(parts: HouseParts) -> void:
	var chair := Transform3D(Basis.from_euler(Vector3(-1.35, 0.6, 0.0)), Vector3(-4.4, 0.86, -2.95))
	var turn := chair.basis.get_euler()
	parts.turned_box(
		"plastic_chair", chair * Vector3(0.0, 0.0, 0.0), Vector3(0.46, 0.03, 0.44), turn
	)
	parts.turned_box(
		"plastic_chair", chair * Vector3(0.0, 0.25, -0.22), Vector3(0.46, 0.48, 0.03), turn
	)
	for corner: Vector2 in [
		Vector2(-0.2, -0.19), Vector2(0.2, -0.19), Vector2(-0.2, 0.19), Vector2(0.2, 0.19)
	]:
		var leg_top := chair * Vector3(corner.x, 0.0, corner.y)
		var leg_bottom := chair * Vector3(corner.x * 1.1, -0.42, corner.y * 1.1)
		parts.rod("plastic_chair", leg_top, leg_bottom, 0.018)


static func _add_mailbox(parts: HouseParts) -> void:
	var post_foot := Vector3(8.8, 0.0, 9.7)
	parts.solid_box("wood_deck", post_foot + Vector3(0.0, 0.55, 0.0), Vector3(0.09, 1.1, 0.09))
	var box_center := post_foot + Vector3(0.0, 1.2, 0.0)
	parts.box("rust_metal", box_center, Vector3(0.22, 0.2, 0.46))
	var flag_center := box_center + Vector3(0.12, 0.08, 0.05)
	parts.turned_box("plastic_red", flag_center, Vector3(0.01, 0.16, 0.06), Vector3(0.0, 0.0, 0.5))

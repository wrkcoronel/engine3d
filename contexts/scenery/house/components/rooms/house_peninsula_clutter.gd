class_name HousePeninsulaClutter
extends RefCounted


static func build(parts: HouseParts) -> void:
	var top := HouseKitchen.counter_top()
	_add_drinks(parts, top)
	_add_bag_and_mail(parts, top)
	_add_toy_car(parts, Vector3(-1.42, top, -1.28))
	_add_keys(parts, Vector3(-1.12, top + 0.004, -1.05))
	_add_trash_corner(parts)


static func _add_drinks(parts: HouseParts, top: float) -> void:
	var soda_base := Vector3(-1.25, top, -0.62)
	parts.lathe("soda_dark", soda_base, HouseProfiles.bottle(0.055, 0.32, 0.016), Vector3.ZERO)
	parts.cylinder("label_red", soda_base + Vector3.UP * 0.1, 0.057, 0.1)
	parts.cylinder("plastic_red", soda_base + Vector3.UP * 0.32, 0.018, 0.02)
	var solo_cup := HouseProfiles.open_cup(0.032, 0.046, 0.12, 0.002)
	parts.lathe("plastic_red", Vector3(-1.47, top, -0.5), solo_cup, Vector3.ZERO)
	parts.lathe(
		"plastic_red", Vector3(-1.08, top + 0.045, -0.85), solo_cup, Vector3(PI * 0.5, 0.7, 0.0)
	)
	HouseSmallProps.bottle(parts, Vector3(-1.5, top, -0.86), "glass_green", Vector2(0.04, 0.3))
	HouseSmallProps.bottle(parts, Vector3(-1.36, top, -1.08), "glass_brown", Vector2(0.042, 0.26))
	HouseSmallProps.pill_bottle(parts, Vector3(-1.1, top, -0.44))
	HouseSmallProps.pill_bottle(parts, Vector3(-1.05, top, -0.5))
	var spilled_pill := Vector3(-1.02, top + 0.004, -0.6)
	parts.cylinder("plastic_white", spilled_pill, 0.006, 0.004)
	parts.cylinder("plastic_white", spilled_pill + Vector3(0.03, 0.0, 0.02), 0.006, 0.004)
	HouseSmallProps.ashtray(parts, Vector3(-1.5, top, -1.2), 5)


static func _add_bag_and_mail(parts: HouseParts, top: float) -> void:
	var bag_center := Vector3(-1.24, top + 0.09, -1.32)
	parts.squashed_ball("plastic_bag", bag_center, Vector3(0.12, 0.09, 0.1), Vector3(0.0, 0.3, 0.1))
	var handle_center := bag_center + Vector3(0.0, 0.1, 0.0)
	parts.ring("plastic_bag", handle_center, 0.04, 0.006, Vector3(PI * 0.5, 0.3, 0.0))
	HouseSmallProps.paper(parts, Vector3(-1.42, top + 0.002, -0.7), Vector2(0.22, 0.11), 0.2)
	HouseSmallProps.paper(parts, Vector3(-1.4, top + 0.005, -0.68), Vector2(0.24, 0.1), -0.15)
	HouseSmallProps.paper(parts, Vector3(-1.2, top + 0.002, -0.4), Vector2(0.28, 0.2), 0.5)


static func _add_toy_car(parts: HouseParts, base: Vector3) -> void:
	var turn := Vector3(0.0, 0.5, 0.0)
	var car_basis := Basis.from_euler(turn)
	parts.turned_box("toy_black", base + Vector3.UP * 0.035, Vector3(0.17, 0.035, 0.08), turn)
	var cabin_center := base + Vector3.UP * 0.065 + car_basis * Vector3(-0.015, 0.0, 0.0)
	parts.turned_box("toy_black", cabin_center, Vector3(0.09, 0.03, 0.07), turn)
	for corner: Vector2 in [Vector2(0.055, 0.042), Vector2(-0.055, 0.042)]:
		for side: float in [-1.0, 1.0]:
			var wheel := base + car_basis * Vector3(corner.x, 0.018, corner.y * side)
			var wheel_end := wheel + car_basis * Vector3(0.0, 0.0, 0.012 * side)
			parts.rod("rubber", wheel, wheel_end, 0.018)


static func _add_keys(parts: HouseParts, center: Vector3) -> void:
	parts.ring("chrome", center, 0.014, 0.002, Vector3.ZERO)
	parts.turned_box(
		"brass",
		center + Vector3(0.03, 0.0, 0.006),
		Vector3(0.045, 0.003, 0.014),
		Vector3(0.0, 0.3, 0.0)
	)
	parts.turned_box(
		"chrome",
		center + Vector3(0.02, 0.0, -0.025),
		Vector3(0.04, 0.003, 0.014),
		Vector3(0.0, -0.8, 0.0)
	)
	parts.box("black_plastic", center + Vector3(-0.03, 0.004, -0.01), Vector3(0.035, 0.008, 0.02))


static func _add_trash_corner(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var bin_base := Vector3(-0.78, floor_top, -1.12)
	var bin := HouseProfiles.open_cup(0.15, 0.18, 0.6, 0.01)
	parts.lathe("plastic_grey", bin_base, bin, Vector3.ZERO)
	HouseSmallProps.trash_bag(parts, bin_base + Vector3(0.0, 0.62, 0.0), 0.2, 0.4)
	HouseSmallProps.trash_bag(parts, Vector3(-0.42, floor_top + 0.22, -1.05), 0.24, 1.3)
	HouseSmallProps.crushed_can(parts, Vector3(-0.25, floor_top + 0.02, -1.0), "can_silver", 0.8)
	HouseSmallProps.paper(parts, Vector3(-0.85, floor_top + 0.002, -0.55), Vector2(0.2, 0.14), 1.1)
	var pizza_box := Vector3(-0.5, floor_top + 0.025, -0.6)
	parts.turned_box("cardboard", pizza_box, Vector3(0.4, 0.05, 0.4), Vector3(0.0, 0.25, 0.0))

class_name HouseBedroomClutter
extends RefCounted


static func build(parts: HouseParts) -> void:
	_add_dresser_top(parts, HouseBedroom.dresser_top())
	_add_floor_clothes(parts, HouseLayout.FLOOR_TOP)
	_add_laundry_basket(parts, Vector3(7.0, HouseLayout.FLOOR_TOP, -1.55))


static func _add_dresser_top(parts: HouseParts, top: float) -> void:
	var back_z := HouseBedroom.DRESSER_Z.y - 0.12
	var box_center := Vector3(5.85, top + 0.05, back_z)
	parts.box("wood_furniture", box_center, Vector3(0.2, 0.1, 0.13))
	parts.box("brass", box_center + Vector3(0.0, 0.0, -0.066), Vector3(0.03, 0.02, 0.004))
	for perfume_index: int in range(3):
		var perfume := Vector3(6.1 + float(perfume_index) * 0.07, top, back_z + 0.02)
		var size := Vector2(0.025, 0.1 + float(perfume_index) * 0.03)
		parts.lathe(
			"glass_clear", perfume, HouseProfiles.bottle(size.x, size.y, 0.008), Vector3.ZERO
		)
	var frame := Vector3(6.55, top + 0.012, back_z - 0.05)
	parts.turned_box("wood_furniture", frame, Vector3(0.18, 0.024, 0.24), Vector3(0.0, 0.25, 0.0))
	for coin_index: int in range(4):
		var coin := Vector3(6.3 + float(coin_index) * 0.03, top + 0.002, back_z - 0.14)
		parts.cylinder("brass", coin, 0.011, 0.002)
	var brush := Vector3(6.75, top + 0.02, back_z - 0.05)
	parts.turned_box("black_plastic", brush, Vector3(0.22, 0.03, 0.06), Vector3(0.0, 0.8, 0.0))


static func _add_floor_clothes(parts: HouseParts, floor_top: float) -> void:
	var piles: Array[Vector3] = [
		Vector3(5.2, floor_top + 0.03, 0.2),
		Vector3(5.9, floor_top + 0.025, 1.3),
		Vector3(6.4, floor_top + 0.03, -0.0),
		Vector3(4.95, floor_top + 0.02, -0.45),
	]
	var colors: Array[String] = ["cloth_grey", "cloth_blue", "cloth_dark", "cloth_red"]
	for pile_index: int in range(piles.size()):
		var turn := Vector3(0.05, float(pile_index) * 1.3, 0.02)
		parts.turned_box(colors[pile_index], piles[pile_index], Vector3(0.5, 0.04, 0.35), turn)
		var sleeve := piles[pile_index] + Vector3(0.2, 0.015, 0.12)
		parts.turned_box(
			colors[pile_index], sleeve, Vector3(0.4, 0.03, 0.1), turn + Vector3(0.0, 0.8, 0.0)
		)
	for shoe_index: int in range(2):
		var shoe := Vector3(5.1 + float(shoe_index) * 0.25, floor_top + 0.05, 0.75)
		var shoe_turn := Vector3(float(shoe_index) * 1.4, 0.4 + float(shoe_index) * 2.0, 0.0)
		parts.turned_box("shoe_black", shoe, Vector3(0.28, 0.1, 0.11), shoe_turn)


static func _add_laundry_basket(parts: HouseParts, base: Vector3) -> void:
	var basket := HouseProfiles.open_cup(0.13, 0.15, 0.4, 0.01)
	parts.lathe("plastic_white", base, basket, Vector3.ZERO)
	parts.squashed_ball(
		"cloth_grey", base + Vector3(0.0, 0.38, 0.0), Vector3(0.14, 0.08, 0.13), Vector3.ZERO
	)
	var hanging := base + Vector3(-0.12, 0.3, 0.05)
	parts.turned_box("cloth_blue", hanging, Vector3(0.05, 0.3, 0.12), Vector3(0.0, 0.0, 0.4))

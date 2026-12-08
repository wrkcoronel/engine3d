class_name HouseSmallProps
extends RefCounted

const BUTT_TURNS: Array[Vector3] = [
	Vector3(1.5, 0.3, 0.0),
	Vector3(1.4, 1.9, 0.2),
	Vector3(1.57, 3.1, 0.0),
	Vector3(1.3, 4.4, 0.3),
	Vector3(1.55, 5.5, 0.1),
]


static func mug(parts: HouseParts, base: Vector3, material_name: String, yaw: float) -> void:
	var body := HouseProfiles.open_cup(0.04, 0.042, 0.095, 0.005)
	var turn := Vector3(0.0, yaw, 0.0)
	parts.lathe(material_name, base, body, turn)
	var handle_offset := Basis(Vector3.UP, yaw) * Vector3(0.05, 0.05, 0.0)
	var handle_turn := Vector3(PI * 0.5, yaw, 0.0)
	parts.ring(material_name, base + handle_offset, 0.024, 0.006, handle_turn)


static func can(parts: HouseParts, base: Vector3, material_name: String, turn: Vector3) -> void:
	parts.lathe(material_name, base, HouseProfiles.can(0.033, 0.122), turn)


static func crushed_can(
	parts: HouseParts, center: Vector3, material_name: String, yaw: float
) -> void:
	var turn := Vector3(PI * 0.5, yaw, 0.3)
	parts.squashed_ball(material_name, center, Vector3(0.034, 0.05, 0.026), turn)


static func tumbler(parts: HouseParts, base: Vector3, material_name: String) -> void:
	var body := HouseProfiles.open_cup(0.03, 0.037, 0.11, 0.003)
	parts.lathe(material_name, base, body, Vector3.ZERO)


static func bottle(parts: HouseParts, base: Vector3, material_name: String, size: Vector2) -> void:
	var neck_radius := size.x * 0.32
	parts.lathe(
		material_name, base, HouseProfiles.bottle(size.x, size.y, neck_radius), Vector3.ZERO
	)
	var cap_base := base + Vector3.UP * size.y
	parts.cylinder("black_plastic", cap_base, neck_radius + 0.002, 0.02)
	var label_base := base + Vector3.UP * size.y * 0.2
	parts.cylinder("label_white", label_base, size.x + 0.001, size.y * 0.25)


static func plate(parts: HouseParts, base: Vector3, radius: float, turn: Vector3) -> void:
	parts.lathe("ceramic_plate", base, HouseProfiles.plate(radius), turn)


static func bowl(parts: HouseParts, base: Vector3, with_food: bool) -> void:
	parts.lathe("ceramic_plate", base, HouseProfiles.bowl(0.075, 0.055), Vector3.ZERO)
	if not with_food:
		return
	var food_center := base + Vector3(0.0, 0.025, 0.0)
	parts.squashed_ball("food", food_center, Vector3(0.055, 0.018, 0.05), Vector3(0.0, 0.4, 0.0))


static func pill_bottle(parts: HouseParts, base: Vector3) -> void:
	parts.cylinder("pill_orange", base, 0.02, 0.07)
	parts.cylinder("plastic_white", base + Vector3.UP * 0.07, 0.022, 0.018)


static func ashtray(parts: HouseParts, base: Vector3, butt_count: int) -> void:
	var tray := HouseProfiles.open_cup(0.05, 0.065, 0.03, 0.008)
	parts.lathe("glass_clear", base, tray, Vector3.ZERO)
	parts.cylinder("ash", base + Vector3.UP * 0.008, 0.045, 0.006)
	for butt_index: int in range(mini(butt_count, BUTT_TURNS.size())):
		var turn := BUTT_TURNS[butt_index]
		var angle := turn.y
		var offset := Vector3(cos(angle) * 0.03, 0.018, sin(angle) * 0.03)
		var butt_center := base + offset
		parts.turned_box("cigarette", butt_center, Vector3(0.008, 0.035, 0.008), turn)


static func paper(parts: HouseParts, center: Vector3, size: Vector2, yaw: float) -> void:
	var sheet := Vector3(size.x, 0.002, size.y)
	parts.turned_box("paper", center, sheet, Vector3(0.0, yaw, 0.0))


static func trash_bag(parts: HouseParts, center: Vector3, radius: float, yaw: float) -> void:
	var body := Vector3(radius, radius * 0.85, radius * 0.92)
	parts.squashed_ball("trash_bag", center, body, Vector3(0.0, yaw, 0.1))
	var knot := center + Vector3(0.0, radius * 0.85, 0.0)
	parts.squashed_ball("trash_bag", knot, Vector3(0.04, 0.06, 0.04), Vector3(0.3, yaw, 0.0))


static func knife(parts: HouseParts, center: Vector3, yaw: float) -> void:
	var turn := Vector3(0.0, yaw, 0.0)
	var direction := Basis(Vector3.UP, yaw) * Vector3(1.0, 0.0, 0.0)
	parts.turned_box("steel", center + direction * 0.06, Vector3(0.12, 0.003, 0.02), turn)
	parts.turned_box("black_plastic", center - direction * 0.05, Vector3(0.1, 0.016, 0.022), turn)


static func fork(parts: HouseParts, center: Vector3, yaw: float) -> void:
	var turn := Vector3(0.0, yaw, 0.0)
	parts.turned_box("steel", center, Vector3(0.18, 0.003, 0.016), turn)

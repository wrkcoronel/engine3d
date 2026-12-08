class_name HouseAppliances
extends RefCounted

const STOVE_X := HouseKitchen.STOVE_X
const STOVE_DEPTH := 0.66
const STOVE_HEIGHT := 0.9
const MICROWAVE_BOTTOM := 1.6
const MICROWAVE_HEIGHT := 0.34
const MICROWAVE_DEPTH := 0.38
const FRIDGE_X := Vector2(1.83, 2.53)
const FRIDGE_FRONT_Z := -1.34
const FRIDGE_HEIGHT := 1.72
const FREEZER_SPLIT := 1.22


static func build(parts: HouseParts) -> void:
	_add_stove(parts)
	_add_burners(parts)
	_add_microwave(parts)
	_add_fridge(parts)
	_add_fridge_door_things(parts)


static func microwave_clock_transform() -> Transform3D:
	var front_z := HouseLayout.inner_min_z() + MICROWAVE_DEPTH + 0.003
	var clock_y := HouseLayout.FLOOR_TOP + MICROWAVE_BOTTOM + MICROWAVE_HEIGHT - 0.06
	return Transform3D(Basis.IDENTITY, Vector3(STOVE_X.y - 0.1, clock_y, front_z))


static func fridge_hum_position() -> Vector3:
	var middle_x := (FRIDGE_X.x + FRIDGE_X.y) * 0.5
	return Vector3(middle_x, HouseLayout.FLOOR_TOP + 0.2, FRIDGE_FRONT_Z - 0.3)


static func burner_spots() -> Array[Vector3]:
	var top := HouseLayout.FLOOR_TOP + STOVE_HEIGHT + 0.02
	var spots: Array[Vector3] = []
	for burner_x: float in [0.94, 1.32]:
		for burner_z: float in [-1.92, -1.62]:
			spots.append(Vector3(burner_x, top, burner_z))
	return spots


static func _add_stove(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var back := HouseLayout.inner_min_z() + 0.01
	var front := back + STOVE_DEPTH
	var top := floor_top + STOVE_HEIGHT
	var body_low := Vector3(STOVE_X.x, floor_top, back)
	parts.solid_span("appliance_white", body_low, Vector3(STOVE_X.y, top, front))
	var cooktop_low := Vector3(STOVE_X.x, top, back)
	parts.span("appliance_white", cooktop_low, Vector3(STOVE_X.y, top + 0.02, front))
	var panel_low := Vector3(STOVE_X.x, top + 0.02, back)
	parts.span("appliance_white", panel_low, Vector3(STOVE_X.y, top + 0.24, back + 0.07))
	for knob_index: int in range(4):
		var knob_x := STOVE_X.x + 0.12 + float(knob_index) * 0.17
		var knob_center := Vector3(knob_x, top + 0.12, back + 0.07)
		parts.rod("black_plastic", knob_center, knob_center + Vector3(0.0, 0.0, 0.03), 0.022)
	var clock_center := Vector3((STOVE_X.x + STOVE_X.y) * 0.5, top + 0.18, back + 0.072)
	parts.box("screen_dark", clock_center, Vector3(0.12, 0.05, 0.004))
	var window_center := Vector3((STOVE_X.x + STOVE_X.y) * 0.5, floor_top + 0.5, front + 0.003)
	parts.box("screen_dark", window_center, Vector3(0.48, 0.26, 0.006))
	var handle_y := floor_top + 0.76
	var handle_start := Vector3(STOVE_X.x + 0.08, handle_y, front + 0.04)
	var handle_end := Vector3(STOVE_X.y - 0.08, handle_y, front + 0.04)
	parts.rod("chrome", handle_start, handle_end, 0.012)
	for bracket: Vector3 in [handle_start, handle_end]:
		parts.rod("chrome", bracket, bracket + Vector3(0.0, 0.0, -0.04), 0.008)
	var drawer_seam := Vector3((STOVE_X.x + STOVE_X.y) * 0.5, floor_top + 0.17, front + 0.002)
	parts.box("shadow_black", drawer_seam, Vector3(STOVE_X.y - STOVE_X.x - 0.04, 0.008, 0.004))


static func _add_burners(parts: HouseParts) -> void:
	var drip_pan := HouseProfiles.open_cup(0.1, 0.115, 0.012, 0.002)
	for spot: Vector3 in burner_spots():
		parts.lathe("steel", spot + Vector3(0.0, -0.006, 0.0), drip_pan, Vector3.ZERO)
		parts.ring("burner", spot + Vector3(0.0, 0.008, 0.0), 0.065, 0.006, Vector3.ZERO)
		parts.ring("burner", spot + Vector3(0.0, 0.008, 0.0), 0.04, 0.006, Vector3.ZERO)
		parts.ring("burner", spot + Vector3(0.0, 0.008, 0.0), 0.085, 0.005, Vector3.ZERO)


static func _add_microwave(parts: HouseParts) -> void:
	var bottom := HouseLayout.FLOOR_TOP + MICROWAVE_BOTTOM
	var top := bottom + MICROWAVE_HEIGHT
	var back := HouseLayout.inner_min_z()
	var front := back + MICROWAVE_DEPTH
	parts.span("black_plastic", Vector3(STOVE_X.x, bottom, back), Vector3(STOVE_X.y, top, front))
	var window_center := Vector3(STOVE_X.x + 0.27, (bottom + top) * 0.5, front + 0.002)
	parts.box("screen_dark", window_center, Vector3(0.44, 0.22, 0.004))
	var panel_center := Vector3(STOVE_X.y - 0.1, (bottom + top) * 0.5, front + 0.002)
	parts.box("grille_dark", panel_center, Vector3(0.16, MICROWAVE_HEIGHT - 0.04, 0.004))
	for row: int in range(4):
		for column: int in range(3):
			var button_x := STOVE_X.y - 0.15 + float(column) * 0.05
			var button_y := top - 0.12 - float(row) * 0.045
			var button := Vector3(button_x, button_y, front + 0.006)
			parts.box("plastic_grey", button, Vector3(0.035, 0.028, 0.006))
	var handle_x := STOVE_X.y - 0.2
	var handle_low := Vector3(handle_x, bottom + 0.05, front + 0.03)
	parts.rod("chrome", handle_low, handle_low + Vector3.UP * 0.24, 0.01)
	var vent_center := Vector3((STOVE_X.x + STOVE_X.y) * 0.5, bottom - 0.004, back + 0.2)
	parts.box("grille_dark", vent_center, Vector3(0.6, 0.008, 0.3))


static func _add_fridge(parts: HouseParts) -> void:
	var floor_top := HouseLayout.FLOOR_TOP
	var back := HouseLayout.inner_min_z() + 0.02
	var top := floor_top + FRIDGE_HEIGHT
	var low := Vector3(FRIDGE_X.x, floor_top, back)
	parts.solid_span("appliance_white", low, Vector3(FRIDGE_X.y, top, FRIDGE_FRONT_Z))
	var middle_x := (FRIDGE_X.x + FRIDGE_X.y) * 0.5
	var seam_center := Vector3(middle_x, floor_top + FREEZER_SPLIT, FRIDGE_FRONT_Z + 0.002)
	parts.box("shadow_black", seam_center, Vector3(FRIDGE_X.y - FRIDGE_X.x, 0.012, 0.004))
	var handle_x := FRIDGE_X.x + 0.06
	var freezer_low := Vector3(handle_x, floor_top + FREEZER_SPLIT + 0.08, FRIDGE_FRONT_Z + 0.04)
	parts.rod("appliance_white", freezer_low, freezer_low + Vector3.UP * 0.3, 0.014)
	var fridge_low := Vector3(handle_x, floor_top + 0.62, FRIDGE_FRONT_Z + 0.04)
	parts.rod("appliance_white", fridge_low, fridge_low + Vector3.UP * 0.5, 0.014)
	var grille_center := Vector3(middle_x, floor_top + 0.05, FRIDGE_FRONT_Z + 0.004)
	parts.box("grille_dark", grille_center, Vector3(FRIDGE_X.y - FRIDGE_X.x - 0.06, 0.07, 0.006))
	var cereal_base := Vector3(FRIDGE_X.x + 0.15, top, -1.4)
	parts.box("label_red", cereal_base + Vector3(0.0, 0.15, 0.0), Vector3(0.2, 0.3, 0.07))
	var second_box := cereal_base + Vector3(0.24, 0.13, 0.0)
	var second_turn := Vector3(0.0, 0.3, 0.0)
	parts.turned_box("cardboard", second_box, Vector3(0.19, 0.26, 0.07), second_turn)
	var bottle := HouseProfiles.bottle(0.045, 0.3, 0.014)
	parts.lathe("glass_brown", Vector3(FRIDGE_X.y - 0.1, top, -1.4), bottle, Vector3.ZERO)


static func _add_fridge_door_things(parts: HouseParts) -> void:
	var face_z := FRIDGE_FRONT_Z + 0.002
	var floor_top := HouseLayout.FLOOR_TOP
	var notes: Array[Vector4] = [
		Vector4(2.2, 1.05, 0.12, 0.1),
		Vector4(2.38, 0.95, 0.09, -0.15),
		Vector4(2.05, 0.72, 0.14, 0.05),
		Vector4(2.32, 1.45, 0.1, 0.2),
		Vector4(2.15, 1.5, 0.08, -0.08),
	]
	for note: Vector4 in notes:
		var center := Vector3(note.x, floor_top + note.y, face_z)
		var note_size := Vector3(note.z, note.z * 1.3, 0.002)
		parts.turned_box("paper", center, note_size, Vector3(0.0, 0.0, note.w))
		var magnet := center + Vector3(0.0, note.z * 0.55, 0.004)
		parts.box("plastic_red", magnet, Vector3(0.025, 0.025, 0.008))
	var photo_center := Vector3(2.35, floor_top + 0.7, face_z + 0.001)
	parts.turned_box("photo", photo_center, Vector3(0.1, 0.14, 0.002), Vector3(0.0, 0.0, -0.06))
	parts.box(
		"plastic_yellow", photo_center + Vector3(0.0, 0.08, 0.004), Vector3(0.03, 0.02, 0.008)
	)
	parts.box(
		"plastic_blue", Vector3(2.0, floor_top + 1.3, face_z + 0.004), Vector3(0.04, 0.03, 0.008)
	)
	parts.box(
		"plastic_green", Vector3(2.45, floor_top + 0.5, face_z + 0.004), Vector3(0.03, 0.04, 0.008)
	)

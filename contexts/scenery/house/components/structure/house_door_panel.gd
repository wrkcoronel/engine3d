class_name HouseDoorPanel
extends RefCounted

const KNOB_HEIGHT := 0.95
const KNOB_RADIUS := 0.027


static func add(
	parts: HouseParts,
	hinge: Vector3,
	closed_direction: Vector3,
	swing_degrees: float,
	door_size: Vector3,
	material_name: String
) -> Transform3D:
	var closed_yaw := atan2(-closed_direction.z, closed_direction.x)
	var yaw := closed_yaw + deg_to_rad(swing_degrees)
	var door_basis := Basis(Vector3.UP, yaw)
	var half_width := door_size.x * 0.5
	var half_height := door_size.y * 0.5
	var door_center := hinge + door_basis.x * half_width + Vector3.UP * half_height
	var turn := Vector3(0.0, yaw, 0.0)
	parts.solid_turned_box(material_name, door_center, door_size, turn)
	var door_frame := Transform3D(door_basis, door_center)
	_add_panel_insets(parts, door_frame, door_size, material_name)
	_add_knobs(parts, door_frame, door_size)
	_add_hinges(parts, door_frame, door_size)
	return door_frame


static func _add_panel_insets(
	parts: HouseParts, door_frame: Transform3D, door_size: Vector3, material_name: String
) -> void:
	var inset_size := Vector3(door_size.x * 0.32, door_size.y * 0.36, 0.008)
	var face_offset := door_size.z * 0.5 + 0.004
	var turn := door_frame.basis.get_euler()
	for face: float in [-1.0, 1.0]:
		for column: float in [-1.0, 1.0]:
			for row: float in [-1.0, 1.0]:
				var local_point := Vector3(
					column * door_size.x * 0.2, row * door_size.y * 0.22, face * face_offset
				)
				parts.turned_box(material_name, door_frame * local_point, inset_size, turn)


static func _add_knobs(parts: HouseParts, door_frame: Transform3D, door_size: Vector3) -> void:
	var knob_x := door_size.x * 0.5 - 0.07
	var knob_y := KNOB_HEIGHT - door_size.y * 0.5
	for face: float in [-1.0, 1.0]:
		var surface_point := door_frame * Vector3(knob_x, knob_y, face * door_size.z * 0.5)
		var knob_point := door_frame * Vector3(knob_x, knob_y, face * (door_size.z * 0.5 + 0.05))
		parts.rod("brass", surface_point, knob_point, 0.008)
		parts.ball("brass", knob_point, KNOB_RADIUS)
		var rose_point := door_frame * Vector3(knob_x, knob_y, face * (door_size.z * 0.5 + 0.004))
		parts.ball("brass", rose_point, 0.022)


static func _add_hinges(parts: HouseParts, door_frame: Transform3D, door_size: Vector3) -> void:
	var hinge_x := -door_size.x * 0.5
	var turn := door_frame.basis.get_euler()
	for height_share: float in [0.15, 0.85]:
		var hinge_y := door_size.y * (height_share - 0.5)
		var hinge_point := door_frame * Vector3(hinge_x, hinge_y, 0.0)
		parts.turned_box("brass", hinge_point, Vector3(0.012, 0.09, door_size.z + 0.01), turn)

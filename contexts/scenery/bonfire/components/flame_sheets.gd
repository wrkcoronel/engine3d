class_name FlameSheets
extends RefCounted

const COLUMN_NAME := "FlameColumn"
const SEED_PARAMETER := "flame_seed"
const SPREAD_PARAMETER := "flame_spread"


static func build(material: ShaderMaterial) -> Node3D:
	var column := Node3D.new()
	column.name = COLUMN_NAME
	_add_sheet(column, material, Vector3(0.0, 3.5, 0.0), Vector2(4.4, 7.0), 1.0, 0.55)
	_add_sheet(column, material, Vector3(0.05, 3.8, -0.05), Vector2(2.6, 7.6), 23.1, 0.4)
	_add_sheet(column, material, Vector3(0.2, 2.7, 0.15), Vector2(3.0, 5.4), 4.3, 0.5)
	_add_sheet(column, material, Vector3(-0.25, 2.4, -0.2), Vector2(3.0, 4.8), 7.7, 0.5)
	_add_sheet(column, material, Vector3(0.0, 1.0, 0.3), Vector2(3.6, 2.0), 11.1, 0.55)
	_add_sheet(column, material, Vector3(0.1, 0.95, -0.35), Vector2(3.4, 1.9), 13.9, 0.55)
	_add_sheet(column, material, Vector3(0.8, 1.05, 0.0), Vector2(1.8, 2.1), 17.3, 0.5)
	_add_sheet(column, material, Vector3(-0.8, 0.95, 0.1), Vector2(1.7, 1.9), 19.6, 0.5)
	return column


static func tallest_flame(column: Node3D) -> float:
	var tallest := 0.0
	for sheet: MeshInstance3D in sheets_of(column):
		var quad := sheet.mesh as QuadMesh
		var sheet_top := sheet.position.y + quad.size.y * 0.5
		tallest = maxf(tallest, sheet_top)
	return tallest


static func sheets_of(column: Node3D) -> Array[MeshInstance3D]:
	var sheets: Array[MeshInstance3D] = []
	for child: Node in column.get_children():
		var sheet := child as MeshInstance3D
		if sheet != null:
			sheets.append(sheet)
	return sheets


static func _add_sheet(
	column: Node3D,
	material: ShaderMaterial,
	center: Vector3,
	size: Vector2,
	flame_seed: float,
	spread: float
) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var sheet := MeshInstance3D.new()
	sheet.name = "Sheet%d" % column.get_child_count()
	sheet.mesh = quad
	sheet.material_override = material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = center
	sheet.custom_aabb = _billboard_box(size)
	sheet.set_instance_shader_parameter(SEED_PARAMETER, flame_seed)
	sheet.set_instance_shader_parameter(SPREAD_PARAMETER, spread)
	column.add_child(sheet)


static func _billboard_box(size: Vector2) -> AABB:
	var half_width := size.x * 0.5
	var half_height := size.y * 0.5
	var corner := Vector3(-half_width, -half_height, -half_width)
	var extent := Vector3(size.x, size.y, size.x)
	return AABB(corner, extent)

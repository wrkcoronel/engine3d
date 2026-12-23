class_name CampfireFlames
extends Node3D

const SHADER_PATH := "res://contexts/scenery/campfire/materials/campfire_flame.gdshader"
const TEXTURE_FOLDER := "res://contexts/scenery/campfire/textures/"
const LOW_FLAME_SHEET := "flame_sheet.png"
const TALL_FLAME_SHEET := "tall_flame_sheet.png"
const SHEET_CELLS := {
	LOW_FLAME_SHEET: Vector2(15.0, 4.0),
	TALL_FLAME_SHEET: Vector2(16.0, 4.0),
}
const LOW_FLAMES := 6
const TALL_FLAMES := 2


func build(random_seed: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	for flame_index: int in LOW_FLAMES:
		var angle := TAU * float(flame_index) / float(LOW_FLAMES)
		var spot := Vector3(cos(angle), 0.0, sin(angle)) * random.randf_range(0.08, 0.2)
		var height := random.randf_range(0.95, 1.45)
		var size := Vector2(height * 0.6, height)
		_add_flame(LOW_FLAME_SHEET, spot, size, 1.0, random)
	for _flame_index: int in TALL_FLAMES:
		var spot := Vector3(random.randf_range(-0.07, 0.07), 0.0, random.randf_range(-0.07, 0.07))
		var height := random.randf_range(1.6, 1.9)
		_add_flame(TALL_FLAME_SHEET, spot, Vector2(height * 0.55, height), 0.45, random)


func _add_flame(
	sheet_name: String,
	spot: Vector3,
	size: Vector2,
	brightness: float,
	random: RandomNumberGenerator
) -> void:
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0.0, 0.5, 0.0)
	var cells := SHEET_CELLS[sheet_name] as Vector2
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH) as Shader
	material.set_shader_parameter("flame_sheet", load(TEXTURE_FOLDER + sheet_name))
	material.set_shader_parameter("sheet_cells", cells)
	material.set_shader_parameter("start_frame", random.randf_range(0.0, cells.x * cells.y))
	material.set_shader_parameter("frames_per_second", random.randf_range(24.0, 31.0))
	material.set_shader_parameter("brightness", brightness)
	material.set_shader_parameter("mirrored", float(random.randi_range(0, 1)))
	var flame := MeshInstance3D.new()
	flame.mesh = quad
	flame.material_override = material
	flame.position = spot + Vector3.UP * 0.04
	flame.scale = Vector3(size.x, size.y, size.x)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.extra_cull_margin = 1.0
	flame.layers = CampfireModels.FIRE_LAYER
	add_child(flame)

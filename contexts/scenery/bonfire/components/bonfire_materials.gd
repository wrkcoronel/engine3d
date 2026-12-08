class_name BonfireMaterials
extends RefCounted

const CHARRED_WOOD_SHADER := "res://contexts/scenery/bonfire/materials/charred_wood.gdshader"
const COAL_BED_SHADER := "res://contexts/scenery/bonfire/materials/coal_bed.gdshader"
const EMBER_GLOW_SHADER := "res://contexts/scenery/bonfire/materials/ember_glow.gdshader"
const FLAME_SHADER := "res://contexts/scenery/bonfire/materials/flame.gdshader"
const STRAW_COLOR := Color(0.72, 0.6, 0.32)
const BURNT_STRAW_COLOR := Color(0.32, 0.24, 0.13)
const COAL_GLOW := {
	"ember_energy": 1.8,
	"base_glow": 0.35,
	"patch_energy": 0.8,
	"patch_scale": 6.0,
	"crack_scale": 9.0,
	"crack_width": 0.16,
	"crack_energy": 1.0,
	"rim_energy": 0.0,
	"fire_radius": 1.3,
}


static func charred_wood() -> ShaderMaterial:
	var wood := _shader_material(CHARRED_WOOD_SHADER)
	wood.next_pass = _shader_material(EMBER_GLOW_SHADER)
	return wood


static func flame() -> ShaderMaterial:
	return _shader_material(FLAME_SHADER)


static func glowing_coals() -> ShaderMaterial:
	var coals := _shader_material(COAL_BED_SHADER)
	var glow := _shader_material(EMBER_GLOW_SHADER)
	for setting_name: String in COAL_GLOW:
		glow.set_shader_parameter(setting_name, COAL_GLOW[setting_name])
	coals.next_pass = glow
	return coals


static func straw() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = STRAW_COLOR
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func hay_bale() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = STRAW_COLOR
	material.albedo_texture = _straw_streaks()
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(3.0, 3.0, 3.0)
	material.roughness = 1.0
	return material


static func burnt_straw() -> StandardMaterial3D:
	var material := straw()
	material.albedo_color = BURNT_STRAW_COLOR
	return material


static func _shader_material(shader_path: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(shader_path) as Shader
	return material


static func _straw_streaks() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.08
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.55, 0.5, 0.42), Color.WHITE])
	var texture := NoiseTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	return texture

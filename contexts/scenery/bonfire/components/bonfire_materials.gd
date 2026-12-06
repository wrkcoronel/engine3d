class_name BonfireMaterials
extends RefCounted

const CHARRED_WOOD_SHADER := "res://contexts/scenery/bonfire/materials/charred_wood.gdshader"
const STRAW_COLOR := Color(0.72, 0.6, 0.32)
const BURNT_STRAW_COLOR := Color(0.32, 0.24, 0.13)


static func charred_wood() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(CHARRED_WOOD_SHADER) as Shader
	return material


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

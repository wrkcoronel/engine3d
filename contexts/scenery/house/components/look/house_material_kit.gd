class_name HouseMaterialKit
extends RefCounted

const SHADER_FOLDER := "res://contexts/scenery/house/materials/"
const GRIME_SHADER := SHADER_FOLDER + "house_grime.gdshader"
const WALLPAPER_SHADER := SHADER_FOLDER + "house_wallpaper.gdshader"
const FLOOR_SHADER := SHADER_FOLDER + "house_floor.gdshader"
const WOOD_SHADER := SHADER_FOLDER + "house_wood.gdshader"
const SIDING_SHADER := SHADER_FOLDER + "house_siding.gdshader"
const CEILING_SHADER := SHADER_FOLDER + "house_ceiling.gdshader"
const TV_STATIC_SHADER := SHADER_FOLDER + "house_tv_static.gdshader"


static func grime(color: Color, dirt: float, roughness: float) -> ShaderMaterial:
	var material := shader_material(GRIME_SHADER)
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("dirt_amount", dirt)
	material.set_shader_parameter("roughness_value", roughness)
	return material


static func metal(color: Color, dirt: float, roughness: float, metallic: float) -> ShaderMaterial:
	var material := grime(color, dirt, roughness)
	material.set_shader_parameter("metallic_value", metallic)
	return material


static func speckled(
	color: Color, dirt: float, roughness: float, speckles: float
) -> ShaderMaterial:
	var material := grime(color, dirt, roughness)
	material.set_shader_parameter("speckle_amount", speckles)
	return material


static func wood(light: Color, dark: Color, grain: float, roughness: float) -> ShaderMaterial:
	var material := shader_material(WOOD_SHADER)
	material.set_shader_parameter("light_color", light)
	material.set_shader_parameter("dark_color", dark)
	material.set_shader_parameter("grain_frequency", grain)
	material.set_shader_parameter("roughness_value", roughness)
	return material


static func wallpaper(color: Color, with_band: bool, stripes: float) -> ShaderMaterial:
	var material := shader_material(WALLPAPER_SHADER)
	material.set_shader_parameter("wall_color", color)
	material.set_shader_parameter("stripe_amount", stripes)
	material.set_shader_parameter("floor_height", HouseLayout.FLOOR_TOP)
	material.set_shader_parameter("ceiling_height", HouseLayout.ceiling_y())
	var band_value := 0.0
	if with_band:
		band_value = 1.0
	material.set_shader_parameter("band_enabled", band_value)
	return material


static func flooring(first: Color, second: Color, tiles: float, fibers: float) -> ShaderMaterial:
	var material := shader_material(FLOOR_SHADER)
	material.set_shader_parameter("first_color", first)
	material.set_shader_parameter("second_color", second)
	material.set_shader_parameter("tile_amount", tiles)
	material.set_shader_parameter("fiber_amount", fibers)
	return material


static func siding(color: Color, stripe: Color, rust: float) -> ShaderMaterial:
	var material := shader_material(SIDING_SHADER)
	material.set_shader_parameter("siding_color", color)
	material.set_shader_parameter("stripe_color", stripe)
	material.set_shader_parameter("rust_amount", rust)
	return material


static func see_through(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic_specular = 0.7
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func mirror(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 1.0
	material.roughness = roughness
	return material


static func shader_material(path: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(path) as Shader
	return material

class_name HouseSurfaceMaterials
extends RefCounted

const YARD_LITTER_FOLDER := "res://assets/textures/forest_leaf_litter/"
const OLD_PLANKS_FOLDER := "res://assets/textures/old_planks/"


static func build() -> Dictionary:
	var palette: Dictionary = {}
	_add_walls(palette)
	_add_floors(palette)
	_add_wood(palette)
	_add_outside(palette)
	_add_trim_and_glass(palette)
	return palette


static func _add_walls(palette: Dictionary) -> void:
	palette["wallpaper"] = HouseMaterialKit.wallpaper(Color(0.82, 0.8, 0.72), true, 0.0)
	palette["bedroom_wall"] = HouseMaterialKit.wallpaper(Color(0.62, 0.66, 0.58), false, 1.0)
	palette["bath_wall"] = HouseMaterialKit.wallpaper(Color(0.7, 0.76, 0.78), false, 0.0)
	palette["backsplash"] = _backsplash()
	palette["ceiling"] = HouseMaterialKit.shader_material(HouseMaterialKit.CEILING_SHADER)


static func _add_floors(palette: Dictionary) -> void:
	var linoleum_light := Color(0.66, 0.6, 0.5)
	var linoleum_dark := Color(0.57, 0.52, 0.43)
	palette["linoleum"] = HouseMaterialKit.flooring(linoleum_light, linoleum_dark, 1.0, 0.0)
	palette["carpet"] = _carpet(Color(0.36, 0.28, 0.2), 0.55)
	palette["carpet_bedroom"] = _carpet(Color(0.3, 0.32, 0.35), 0.5)
	palette["rug"] = _rug()
	palette["bath_mat"] = _carpet(Color(0.3, 0.42, 0.5), 0.4)
	palette["yard_dirt"] = _textured(YARD_LITTER_FOLDER, Color(0.55, 0.48, 0.4), 3.0)
	palette["gravel"] = _carpet(Color(0.3, 0.29, 0.27), 0.5)


static func _add_wood(palette: Dictionary) -> void:
	var cabinet_light := Color(0.5, 0.33, 0.17)
	var cabinet_dark := Color(0.31, 0.19, 0.09)
	palette["wood_cabinet"] = HouseMaterialKit.wood(cabinet_light, cabinet_dark, 40.0, 0.55)
	var furniture_light := Color(0.34, 0.22, 0.13)
	var furniture_dark := Color(0.19, 0.12, 0.07)
	palette["wood_furniture"] = HouseMaterialKit.wood(furniture_light, furniture_dark, 34.0, 0.5)
	var table_light := Color(0.4, 0.27, 0.16)
	var table_dark := Color(0.24, 0.15, 0.08)
	palette["wood_table"] = HouseMaterialKit.wood(table_light, table_dark, 28.0, 0.6)
	var post_light := Color(0.72, 0.6, 0.42)
	var post_dark := Color(0.55, 0.43, 0.28)
	palette["wood_post"] = HouseMaterialKit.wood(post_light, post_dark, 20.0, 0.7)
	var trim_light := Color(0.55, 0.4, 0.26)
	var trim_dark := Color(0.38, 0.26, 0.15)
	palette["trim_wood"] = HouseMaterialKit.wood(trim_light, trim_dark, 30.0, 0.6)
	palette["wood_deck"] = _textured(OLD_PLANKS_FOLDER, Color(0.8, 0.78, 0.74), 1.6)
	var door_light := Color(0.56, 0.42, 0.28)
	var door_dark := Color(0.44, 0.31, 0.19)
	palette["door_interior"] = HouseMaterialKit.wood(door_light, door_dark, 45.0, 0.55)


static func _add_outside(palette: Dictionary) -> void:
	var siding_cream := Color(0.72, 0.69, 0.6)
	var stripe_brown := Color(0.34, 0.23, 0.15)
	palette["siding"] = HouseMaterialKit.siding(siding_cream, stripe_brown, 0.6)
	palette["skirting"] = _skirting()
	palette["roof"] = _roof()
	palette["underside"] = HouseMaterialKit.grime(Color(0.03, 0.03, 0.03), 0.2, 1.0)
	palette["concrete_block"] = HouseMaterialKit.grime(Color(0.42, 0.41, 0.39), 0.6, 0.95)
	palette["rust_metal"] = HouseMaterialKit.metal(Color(0.3, 0.18, 0.1), 0.6, 0.85, 0.4)
	palette["door_exterior"] = HouseMaterialKit.grime(Color(0.78, 0.76, 0.7), 0.5, 0.5)
	palette["shadow_black"] = HouseMaterialKit.grime(Color(0.02, 0.02, 0.02), 0.0, 1.0)


static func _add_trim_and_glass(palette: Dictionary) -> void:
	var aluminum := Color(0.62, 0.62, 0.6)
	palette["trim_aluminum"] = HouseMaterialKit.metal(aluminum, 0.45, 0.45, 0.7)
	palette["trim_white"] = HouseMaterialKit.grime(Color(0.84, 0.83, 0.78), 0.45, 0.5)
	palette["glass_window"] = HouseMaterialKit.see_through(Color(0.55, 0.62, 0.6, 0.22), 0.08)
	palette["glass_frosted"] = HouseMaterialKit.see_through(Color(0.85, 0.88, 0.86, 0.75), 0.6)
	palette["screen_mesh"] = HouseMaterialKit.see_through(Color(0.08, 0.08, 0.08, 0.55), 0.9)


static func _backsplash() -> ShaderMaterial:
	var material := HouseMaterialKit.wallpaper(Color(0.86, 0.85, 0.8), true, 0.0)
	material.set_shader_parameter("band_bottom", HouseLayout.FLOOR_TOP + 0.9)
	material.set_shader_parameter("band_top", HouseLayout.FLOOR_TOP + 1.2)
	material.set_shader_parameter("band_period", 0.1)
	material.set_shader_parameter("batten_spacing", 0.1)
	material.set_shader_parameter("stain_amount", 0.0)
	return material


static func _carpet(color: Color, dirt: float) -> ShaderMaterial:
	var material := HouseMaterialKit.flooring(color, color, 0.0, 1.0)
	material.set_shader_parameter("dirt_amount", dirt)
	material.set_shader_parameter("roughness_value", 1.0)
	return material


static func _rug() -> ShaderMaterial:
	var material := HouseMaterialKit.flooring(
		Color(0.42, 0.16, 0.12), Color(0.3, 0.2, 0.12), 0.6, 1.0
	)
	material.set_shader_parameter("tile_size", 0.42)
	material.set_shader_parameter("roughness_value", 1.0)
	return material


static func _skirting() -> ShaderMaterial:
	var material := HouseMaterialKit.siding(Color(0.5, 0.48, 0.42), Color(0.5, 0.48, 0.42), 0.2)
	material.set_shader_parameter("rib_spacing", 0.3)
	material.set_shader_parameter("metallic_value", 0.0)
	material.set_shader_parameter("splash_height", 0.6)
	return material


static func _roof() -> ShaderMaterial:
	var material := HouseMaterialKit.siding(Color(0.5, 0.5, 0.48), Color(0.5, 0.5, 0.48), 0.9)
	material.set_shader_parameter("metallic_value", 0.5)
	material.set_shader_parameter("splash_height", 0.0)
	return material


static func _textured(folder: String, tint: Color, meters_per_tile: float) -> StandardMaterial3D:
	var material := PbrTextureSet.triplanar_material(folder, tint, meters_per_tile)
	material.uv1_world_triplanar = true
	return material

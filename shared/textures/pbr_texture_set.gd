class_name PbrTextureSet
extends RefCounted

const COLOR_FILE := "color.jpg"
const NORMAL_FILE := "normal.jpg"
const ROUGHNESS_FILE := "roughness.jpg"
const AMBIENT_OCCLUSION_FILE := "ambient_occlusion.jpg"

var color: Texture2D
var normal: Texture2D
var roughness: Texture2D
var ambient_occlusion: Texture2D


static func load_folder(folder: String) -> PbrTextureSet:
	var textures := PbrTextureSet.new()
	textures.color = load(folder + COLOR_FILE) as Texture2D
	textures.normal = load(folder + NORMAL_FILE) as Texture2D
	textures.roughness = load(folder + ROUGHNESS_FILE) as Texture2D
	textures.ambient_occlusion = load(folder + AMBIENT_OCCLUSION_FILE) as Texture2D
	return textures


static func triplanar_material(
	folder: String, tint: Color, meters_per_tile: float
) -> StandardMaterial3D:
	var textures := PbrTextureSet.load_folder(folder)
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = textures.color
	material.normal_enabled = true
	material.normal_texture = textures.normal
	material.roughness_texture = textures.roughness
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.ao_enabled = true
	material.ao_texture = textures.ambient_occlusion
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.uv1_triplanar = true
	material.uv1_triplanar_sharpness = 4.0
	var tiles_per_meter := 1.0 / meters_per_tile
	material.uv1_scale = Vector3.ONE * tiles_per_meter
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material

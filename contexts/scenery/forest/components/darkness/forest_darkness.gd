class_name ForestDarkness
extends MeshInstance3D

const SHADER_PATH := "res://contexts/scenery/forest/materials/forest_darkness.gdshader"
const ALWAYS_VISIBLE_MARGIN := 16384.0
const DRAWN_BEFORE_EFFECTS := -128

var world_area := Rect2()
var fade_distance := 12.0
var clear_distance := 5.0
var black_distance := 24.0
var _material: ShaderMaterial
var _strength := 0.0


static func strength_at(point: Vector2, area: Rect2, fade_width: float) -> float:
	var outside_x := maxf(area.position.x - point.x, point.x - area.end.x)
	var outside_z := maxf(area.position.y - point.y, point.y - area.end.y)
	var distance_outside := Vector2(maxf(outside_x, 0.0), maxf(outside_z, 0.0)).length()
	if fade_width <= 0.0:
		if distance_outside > 0.0:
			return 0.0
		return 1.0
	var faded := distance_outside / fade_width
	return clampf(1.0 - faded, 0.0, 1.0)


func setup(area_in_world: Rect2) -> void:
	world_area = area_in_world
	var full_screen_quad := QuadMesh.new()
	full_screen_quad.size = Vector2(2.0, 2.0)
	mesh = full_screen_quad
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER_PATH) as Shader
	_material.render_priority = DRAWN_BEFORE_EFFECTS
	_material.set_shader_parameter("clear_distance", clear_distance)
	_material.set_shader_parameter("black_distance", black_distance)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = ALWAYS_VISIBLE_MARGIN
	top_level = true
	visible = false


func strength() -> float:
	return _strength


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _material == null:
		visible = false
		return
	var camera_position := camera.global_position
	global_position = camera_position
	var flat_position := Vector2(camera_position.x, camera_position.z)
	_strength = strength_at(flat_position, world_area, fade_distance)
	visible = _strength > 0.0
	_material.set_shader_parameter("strength", _strength)

class_name HouseAtmosphere
extends MeshInstance3D

const SHADER_PATH := "res://contexts/scenery/house/materials/house_camcorder.gdshader"
const ALWAYS_VISIBLE_MARGIN := 16384.0
const DRAWN_AFTER_FOREST_FILTER := -127

var interior := AABB()
var house_transform := Transform3D.IDENTITY
var fade_distance := 0.35
var yard_reach := 16.0
var yard_fade := 6.0
var _material: ShaderMaterial
var _strength := 0.0


static func strength_inside(local_point: Vector3, box: AABB, fade_width: float) -> float:
	if not box.has_point(local_point):
		return 0.0
	if fade_width <= 0.0:
		return 1.0
	var from_low := local_point - box.position
	var from_high := box.end - local_point
	var nearest_x := minf(from_low.x, from_high.x)
	var nearest_z := minf(from_low.z, from_high.z)
	var nearest_wall := minf(nearest_x, nearest_z)
	return clampf(nearest_wall / fade_width, 0.0, 1.0)


static func strength_around(
	local_point: Vector3, box: AABB, reach: float, fade_width: float
) -> float:
	var outside_x := maxf(box.position.x - local_point.x, local_point.x - box.end.x)
	var outside_z := maxf(box.position.z - local_point.z, local_point.z - box.end.z)
	var flat_outside := Vector2(maxf(outside_x, 0.0), maxf(outside_z, 0.0))
	var distance_outside := flat_outside.length()
	if distance_outside >= reach:
		return 0.0
	if fade_width <= 0.0:
		return 1.0
	var fade_start := reach - fade_width
	var faded := (distance_outside - fade_start) / fade_width
	return clampf(1.0 - faded, 0.0, 1.0)


func setup(interior_box: AABB, placement: Transform3D) -> void:
	interior = interior_box
	house_transform = placement
	var full_screen_quad := QuadMesh.new()
	full_screen_quad.size = Vector2(2.0, 2.0)
	mesh = full_screen_quad
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER_PATH) as Shader
	_material.render_priority = DRAWN_AFTER_FOREST_FILTER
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
	var local_point := house_transform.affine_inverse() * camera_position
	var inside_strength := strength_inside(local_point, interior, fade_distance)
	var yard_strength := strength_around(local_point, interior, yard_reach, yard_fade)
	_strength = maxf(inside_strength, yard_strength)
	visible = _strength > 0.0
	_material.set_shader_parameter("strength", _strength)

class_name OldCarSmoke
extends RefCounted

const PUFF_TEXTURE_SEED := 23
const MIN_AMOUNT_TO_EMIT := 0.02
const PLUME_START_AMOUNT := 0.15
const WISP_ORIGIN := Vector3(0.0, 0.9, -1.75)
const PLUME_ORIGIN := Vector3(0.0, 0.88, -1.65)
const PULL_BACK_PER_SPEED := 0.05
const MAX_PULL_BACK := 0.45
const RISE := 0.35
const CULL_BOX := AABB(Vector3(-5.0, -2.0, -6.0), Vector3(10.0, 12.0, 14.0))
const STEAMY_SMOKE := Color(0.62, 0.61, 0.59)
const LIGHT_FROM_BEHIND := Color(0.5, 0.48, 0.45)
const NIGHT_VISIBILITY := Color(0.02, 0.02, 0.022)
const HIDDEN_NEAR_CAMERA := 0.7
const FULL_AWAY_FROM_CAMERA := 1.3

var _wisps: CPUParticles3D
var _plume: CPUParticles3D


func setup(car_body: Node3D) -> void:
	var material := _create_material()
	_wisps = _create_emitter(material, 0.65, WISP_ORIGIN)
	_wisps.amount = 48
	_wisps.lifetime = 2.4
	_wisps.emission_box_extents = Vector3(0.55, 0.01, 0.3)
	_wisps.color_ramp = _fade_gradient(0.6)
	_plume = _create_emitter(material, 0.95, PLUME_ORIGIN)
	_plume.amount = 130
	_plume.lifetime = 3.6
	_plume.emission_box_extents = Vector3(0.6, 0.02, 0.38)
	_plume.color_ramp = _fade_gradient(0.55)
	car_body.add_child(_wisps)
	car_body.add_child(_plume)
	set_amount(0.0)


func set_amount(amount: float) -> void:
	var limited_amount := clampf(amount, 0.0, 1.0)
	_wisps.emitting = limited_amount > MIN_AMOUNT_TO_EMIT
	_wisps.color = Color(1.0, 1.0, 1.0, lerpf(0.45, 1.0, limited_amount))
	var plume_amount := inverse_lerp(PLUME_START_AMOUNT, 1.0, limited_amount)
	plume_amount = clampf(plume_amount, 0.0, 1.0)
	_plume.emitting = plume_amount > 0.0
	_plume.color = Color(1.0, 1.0, 1.0, lerpf(0.12, 1.0, plume_amount))
	_plume.scale_amount_min = lerpf(0.5, 0.95, plume_amount)
	_plume.scale_amount_max = lerpf(0.8, 1.5, plume_amount)
	_plume.initial_velocity_min = lerpf(0.4, 0.8, plume_amount)
	_plume.initial_velocity_max = lerpf(0.7, 1.4, plume_amount)


func lean_back(speed: float) -> void:
	var pull_back := minf(speed * PULL_BACK_PER_SPEED, MAX_PULL_BACK)
	_wisps.gravity = Vector3(0.0, RISE, pull_back)
	_plume.gravity = Vector3(0.0, RISE, pull_back)


func _create_emitter(
	material: StandardMaterial3D, quad_size: float, origin: Vector3
) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.position = origin
	emitter.local_coords = true
	emitter.custom_aabb = CULL_BOX
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emitter.direction = Vector3.UP
	emitter.spread = 14.0
	emitter.gravity = Vector3(0.0, RISE, 0.0)
	emitter.initial_velocity_min = 0.35
	emitter.initial_velocity_max = 0.8
	emitter.damping_min = 0.05
	emitter.damping_max = 0.2
	emitter.angle_min = -180.0
	emitter.angle_max = 180.0
	emitter.angular_velocity_min = -30.0
	emitter.angular_velocity_max = 30.0
	emitter.scale_amount_min = 0.6
	emitter.scale_amount_max = 1.1
	emitter.scale_amount_curve = _growth_curve()
	emitter.color_initial_ramp = _shade_variation()
	var quad := QuadMesh.new()
	quad.size = Vector2(quad_size, quad_size)
	quad.material = material
	emitter.mesh = quad
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return emitter


func _create_material() -> StandardMaterial3D:
	var puff_texture := SmokePuffTexture.create(PUFF_TEXTURE_SEED)
	var material := SmokeEmitters.create_material(puff_texture)
	material.albedo_color = STEAMY_SMOKE
	material.backlight_enabled = true
	material.backlight = LIGHT_FROM_BEHIND
	material.emission = NIGHT_VISIBILITY
	material.metallic_specular = 0.0
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = HIDDEN_NEAR_CAMERA
	material.distance_fade_max_distance = FULL_AWAY_FROM_CAMERA
	return material


func _growth_curve() -> Curve:
	var growth := Curve.new()
	growth.max_value = 2.0
	growth.add_point(Vector2(0.0, 0.5))
	growth.add_point(Vector2(1.0, 1.9))
	return growth


func _shade_variation() -> Gradient:
	var shades := Gradient.new()
	shades.set_color(0, Color(0.35, 0.35, 0.36))
	shades.set_color(1, Color(1.7, 1.68, 1.64))
	return shades


func _fade_gradient(peak_alpha: float) -> Gradient:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.06, 0.5, 1.0])
	fade.colors = PackedColorArray(
		[
			Color(0.8, 0.8, 0.8, 0.0),
			Color(1.0, 1.0, 1.0, peak_alpha),
			Color(1.2, 1.2, 1.2, peak_alpha * 0.55),
			Color(1.4, 1.4, 1.4, 0.0),
		]
	)
	return fade

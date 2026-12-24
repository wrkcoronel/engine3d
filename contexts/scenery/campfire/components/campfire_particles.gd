class_name CampfireParticles
extends Node3D

const SMOKE_SHEET_PATH := "res://contexts/scenery/campfire/textures/smoke_sheet.png"
const SMOKE_COLOR := Color(0.32, 0.27, 0.24)
const SPARK_COLOR := Color(1.0, 0.42, 0.1)


func build() -> void:
	add_child(_build_sparks())
	add_child(_build_smoke())


func _build_sparks() -> GPUParticles3D:
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = 0.22
	motion.direction = Vector3.UP
	motion.spread = 16.0
	motion.initial_velocity_min = 0.7
	motion.initial_velocity_max = 2.1
	motion.gravity = Vector3(0.12, 0.35, 0.05)
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 1.6
	motion.turbulence_noise_scale = 1.8
	motion.scale_min = 0.4
	motion.scale_max = 1.0
	motion.color_ramp = _fade_ramp([Color(1, 1, 1, 1), Color(1, 0.5, 0.3, 1), Color(1, 0.2, 0, 0)])
	var material := _particle_material()
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.disable_fog = true
	material.albedo_color = SPARK_COLOR
	material.emission_enabled = true
	material.emission = SPARK_COLOR
	material.emission_energy_multiplier = 9.0
	var sparks := _particles("Sparks", motion, material, 46, 2.6)
	(sparks.draw_pass_1 as QuadMesh).size = Vector2(0.012, 0.012)
	sparks.position.y = 0.45
	return sparks


func _build_smoke() -> GPUParticles3D:
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = 0.15
	motion.direction = Vector3.UP
	motion.spread = 7.0
	motion.initial_velocity_min = 0.6
	motion.initial_velocity_max = 0.95
	motion.gravity = Vector3(0.05, 0.05, 0.02)
	motion.angle_min = -180.0
	motion.angle_max = 180.0
	motion.scale_min = 0.8
	motion.scale_max = 1.3
	motion.scale_curve = _growth_curve()
	motion.anim_speed_min = 0.8
	motion.anim_speed_max = 1.1
	motion.anim_offset_max = 1.0
	motion.color_ramp = _fade_ramp(
		[Color(1, 0.7, 0.45, 0), Color(0.8, 0.7, 0.65, 0.16), Color(0.5, 0.5, 0.55, 0)]
	)
	var material := _particle_material()
	material.albedo_texture = load(SMOKE_SHEET_PATH) as Texture2D
	material.albedo_color = SMOKE_COLOR
	material.particles_anim_h_frames = 8
	material.particles_anim_v_frames = 8
	material.particles_anim_loop = true
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.4
	var smoke := _particles("Smoke", motion, material, 16, 6.0)
	smoke.position.y = 1.2
	return smoke


func _particles(
	particles_name: String,
	motion: ParticleProcessMaterial,
	material: Material,
	amount: int,
	lifetime: float
) -> GPUParticles3D:
	var quad := QuadMesh.new()
	quad.material = material
	var particles := GPUParticles3D.new()
	particles.name = particles_name
	particles.process_material = motion
	particles.draw_pass_1 = quad
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 10.0, 6.0))
	particles.layers = CampfireModels.FIRE_LAYER
	return particles


func _particle_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	return material


func _fade_ramp(colors: Array[Color]) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray(colors)
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	return ramp


func _growth_curve() -> CurveTexture:
	var curve := Curve.new()
	curve.max_value = 2.4
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(1.0, 2.4))
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture

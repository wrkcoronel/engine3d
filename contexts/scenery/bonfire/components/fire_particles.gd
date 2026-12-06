class_name FireParticles
extends RefCounted

const CULL_BOX := AABB(Vector3(-6.0, -1.0, -6.0), Vector3(12.0, 18.0, 12.0))


static func flames() -> CPUParticles3D:
	var emitter := _emitter(220, 1.0)
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emitter.emission_sphere_radius = 0.6
	emitter.position = Vector3(0.0, 0.6, 0.0)
	emitter.direction = Vector3.UP
	emitter.spread = 12.0
	emitter.initial_velocity_min = 0.8
	emitter.initial_velocity_max = 2.0
	emitter.gravity = Vector3(0.0, 1.6, 0.0)
	emitter.scale_amount_min = 0.7
	emitter.scale_amount_max = 1.4
	emitter.scale_amount_curve = _curve([Vector2(0.0, 0.6), Vector2(0.25, 1.0), Vector2(1.0, 0.1)])
	emitter.color_ramp = _flame_colors()
	emitter.mesh = _quad(1.3, _additive_material(FireTextures.soft_blob()))
	return emitter


static func embers() -> CPUParticles3D:
	var emitter := _emitter(60, 2.6)
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emitter.emission_sphere_radius = 0.6
	emitter.position = Vector3(0.0, 0.8, 0.0)
	emitter.direction = Vector3.UP
	emitter.spread = 30.0
	emitter.initial_velocity_min = 1.5
	emitter.initial_velocity_max = 3.5
	emitter.gravity = Vector3(0.3, 0.9, 0.1)
	emitter.damping_min = 0.4
	emitter.damping_max = 1.0
	emitter.scale_amount_min = 0.5
	emitter.scale_amount_max = 1.2
	emitter.color_ramp = _ember_colors()
	emitter.mesh = _quad(0.05, _additive_material(FireTextures.soft_blob()))
	return emitter


static func smoke() -> CPUParticles3D:
	var emitter := _emitter(40, 7.0)
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emitter.emission_sphere_radius = 0.5
	emitter.position = Vector3(0.0, 2.0, 0.0)
	emitter.direction = Vector3.UP
	emitter.spread = 15.0
	emitter.initial_velocity_min = 0.6
	emitter.initial_velocity_max = 1.2
	emitter.gravity = Vector3(0.25, 0.5, 0.08)
	emitter.angle_min = -180.0
	emitter.angle_max = 180.0
	emitter.angular_velocity_min = -15.0
	emitter.angular_velocity_max = 15.0
	emitter.scale_amount_curve = _curve([Vector2(0.0, 0.4), Vector2(1.0, 2.6)])
	emitter.color_ramp = _smoke_colors()
	emitter.mesh = _quad(1.6, _smoke_material())
	return emitter


static func _emitter(amount: int, lifetime: float) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.amount = amount
	emitter.lifetime = lifetime
	emitter.preprocess = lifetime
	emitter.local_coords = false
	emitter.custom_aabb = CULL_BOX
	emitter.emitting = true
	return emitter


static func _quad(size: float, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = material
	return quad


static func _additive_material(texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	material.disable_fog = true
	material.disable_receive_shadows = true
	return material


static func _smoke_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = FireTextures.soft_blob()
	material.roughness = 1.0
	material.disable_receive_shadows = true
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.5
	return material


static func _curve(points: Array[Vector2]) -> Curve:
	var curve := Curve.new()
	for point: Vector2 in points:
		curve.add_point(point)
	return curve


static func _gradient(offsets: Array[float], colors: Array[Color]) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colors)
	return gradient


static func _flame_colors() -> Gradient:
	return _gradient(
		[0.0, 0.15, 0.5, 1.0],
		[
			Color(1.0, 0.95, 0.7, 0.0),
			Color(1.0, 0.75, 0.3, 0.9),
			Color(1.0, 0.35, 0.05, 0.6),
			Color(0.6, 0.08, 0.0, 0.0),
		]
	)


static func _ember_colors() -> Gradient:
	return _gradient(
		[0.0, 0.7, 1.0],
		[Color(1.0, 0.8, 0.4, 1.0), Color(1.0, 0.35, 0.05, 0.8), Color(0.5, 0.05, 0.0, 0.0)]
	)


static func _smoke_colors() -> Gradient:
	return _gradient(
		[0.0, 0.2, 1.0],
		[Color(0.2, 0.18, 0.16, 0.0), Color(0.16, 0.15, 0.14, 0.35), Color(0.1, 0.1, 0.1, 0.0)]
	)

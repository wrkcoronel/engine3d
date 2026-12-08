class_name FireParticles
extends RefCounted

const CULL_BOX := AABB(Vector3(-6.0, -1.0, -6.0), Vector3(12.0, 18.0, 12.0))
const FLICKER_SIZE := Vector2(0.16, 0.3)
const SPARK_SIZE := Vector2(0.03, 0.03)
const SMOKE_SIZE := Vector2(2.2, 2.2)
const FLICKER_BRIGHTNESS := 2.0
const SPARK_BRIGHTNESS := 2.0


static func flames() -> CPUParticles3D:
	var emitter := _emitter(50, 0.5)
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emitter.emission_box_extents = Vector3(0.65, 0.3, 0.65)
	emitter.position = Vector3(0.0, 0.55, 0.0)
	emitter.direction = Vector3.UP
	emitter.spread = 12.0
	emitter.initial_velocity_min = 0.6
	emitter.initial_velocity_max = 1.4
	emitter.gravity = Vector3(0.0, 1.5, 0.0)
	emitter.scale_amount_min = 0.6
	emitter.scale_amount_max = 1.2
	emitter.scale_amount_curve = _curve([Vector2(0.0, 0.3), Vector2(0.3, 1.0), Vector2(1.0, 0.1)])
	emitter.color_ramp = _flicker_colors()
	var material := _additive_material(FireTextures.soft_blob(), FLICKER_BRIGHTNESS)
	emitter.mesh = _quad(FLICKER_SIZE, material)
	return emitter


static func embers() -> CPUParticles3D:
	var emitter := _emitter(140, 2.8)
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emitter.emission_sphere_radius = 0.8
	emitter.position = Vector3(0.0, 1.3, 0.0)
	emitter.direction = Vector3.UP
	emitter.spread = 28.0
	emitter.initial_velocity_min = 2.0
	emitter.initial_velocity_max = 5.0
	emitter.gravity = Vector3(0.35, 0.8, 0.12)
	emitter.damping_min = 0.6
	emitter.damping_max = 1.4
	emitter.scale_amount_min = 0.5
	emitter.scale_amount_max = 1.3
	emitter.color_ramp = _spark_colors()
	var material := _additive_material(FireTextures.soft_blob(), SPARK_BRIGHTNESS)
	emitter.mesh = _quad(SPARK_SIZE, material)
	return emitter


static func smoke() -> CPUParticles3D:
	var emitter := _emitter(28, 8.0)
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emitter.emission_sphere_radius = 0.6
	emitter.position = Vector3(0.0, 5.0, 0.0)
	emitter.direction = Vector3.UP
	emitter.spread = 15.0
	emitter.initial_velocity_min = 0.5
	emitter.initial_velocity_max = 1.0
	emitter.gravity = Vector3(0.25, 0.35, 0.08)
	emitter.angle_min = -180.0
	emitter.angle_max = 180.0
	emitter.angular_velocity_min = -15.0
	emitter.angular_velocity_max = 15.0
	emitter.scale_amount_curve = _curve([Vector2(0.0, 0.4), Vector2(1.0, 2.6)])
	emitter.color_ramp = _smoke_colors()
	emitter.mesh = _quad(SMOKE_SIZE, _smoke_material())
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


static func _quad(size: Vector2, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	return quad


static func _additive_material(texture: Texture2D, brightness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(brightness, brightness, brightness)
	material.albedo_texture = texture
	material.disable_fog = true
	material.disable_receive_shadows = true
	return material


static func _smoke_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = FireTextures.soft_blob()
	material.disable_fog = true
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


static func _flicker_colors() -> Gradient:
	return _gradient(
		[0.0, 0.3, 1.0],
		[Color(1.0, 0.7, 0.3, 0.0), Color(1.0, 0.5, 0.12, 0.7), Color(0.8, 0.15, 0.02, 0.0)]
	)


static func _spark_colors() -> Gradient:
	return _gradient(
		[0.0, 0.5, 1.0],
		[Color(1.0, 0.75, 0.4, 1.0), Color(1.0, 0.45, 0.1, 0.9), Color(0.7, 0.12, 0.0, 0.0)]
	)


static func _smoke_colors() -> Gradient:
	return _gradient(
		[0.0, 0.25, 1.0],
		[
			Color(0.06, 0.025, 0.01, 0.0),
			Color(0.02, 0.012, 0.008, 0.3),
			Color(0.005, 0.005, 0.005, 0.0)
		]
	)

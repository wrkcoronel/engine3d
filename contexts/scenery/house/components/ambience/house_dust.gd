class_name HouseDust
extends RefCounted

const SPECK_COUNT := 900
const SPECK_SIZE := 0.009
const LIFETIME := 14.0


static func create(interior: AABB) -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.amount = SPECK_COUNT
	dust.lifetime = LIFETIME
	dust.preprocess = LIFETIME
	dust.local_coords = false
	dust.position = interior.get_center()
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = interior.size * 0.5
	dust.direction = Vector3.UP
	dust.spread = 180.0
	dust.initial_velocity_min = 0.005
	dust.initial_velocity_max = 0.03
	dust.gravity = Vector3(0.0, -0.004, 0.0)
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.3
	dust.mesh = _speck()
	var margin := Vector3.ONE
	dust.custom_aabb = AABB(-interior.size * 0.5 - margin, interior.size + margin * 2.0)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.emitting = true
	return dust


static func _speck() -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.96, 0.88, 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.roughness = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2(SPECK_SIZE, SPECK_SIZE)
	quad.material = material
	return quad

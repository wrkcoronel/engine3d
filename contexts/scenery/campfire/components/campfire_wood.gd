class_name CampfireWood
extends Node3D

const LEANING_LOGS := 8
const LOG_LENGTH_SCALE := 0.27
const LOG_THICKNESS_SCALE := 0.36
const LOG_FOOT_RADIUS := 0.36
const LOG_LEAN := 0.86
const COAL_COUNT := 150
const COAL_BED_RADIUS := 0.4
const COAL_BED_HEIGHT := 0.1
const FIRE_CENTER := Vector3(0.0, 0.14, 0.0)

var _wood_material: ShaderMaterial
var _coal_material: ShaderMaterial


func build(models: CampfireModels, random_seed: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	_wood_material = CampfireModels.burning_material()
	_coal_material = CampfireModels.burning_material()
	for log_index: int in LEANING_LOGS:
		_add_leaning_log(models, _wood_material, log_index, random)
	_add_coals(models, random)
	set_notify_transform(true)
	_follow_fire_center()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_follow_fire_center()


func fire_center() -> Vector3:
	return _coal_material.get_shader_parameter("fire_center") as Vector3


func _follow_fire_center() -> void:
	if _coal_material == null:
		return
	var center := to_global(FIRE_CENTER)
	_wood_material.set_shader_parameter("fire_center", center)
	_coal_material.set_shader_parameter("fire_center", center)


func _add_leaning_log(
	models: CampfireModels, material: Material, log_index: int, random: RandomNumberGenerator
) -> void:
	var angle := TAU * float(log_index) / float(LEANING_LOGS) + random.randf_range(-0.22, 0.22)
	var outward := Vector3(cos(angle), 0.0, sin(angle))
	var lean := LOG_LEAN + random.randf_range(-0.2, 0.16)
	var direction := (Vector3.UP * sin(lean) - outward * cos(lean)).normalized()
	var side := direction.cross(Vector3.UP).normalized()
	var thickness := LOG_THICKNESS_SCALE * random.randf_range(0.75, 1.2)
	var length_scale := LOG_LENGTH_SCALE * random.randf_range(0.85, 1.12)
	var turned := Basis(direction, side.cross(direction), side)
	turned = Basis(direction, random.randf_range(0.0, TAU)) * turned
	var shaped := turned * Basis.from_scale(Vector3(length_scale, thickness, thickness))
	var half_length := direction * 1.5 * length_scale
	var foot := outward * LOG_FOOT_RADIUS + Vector3.UP * 0.06
	var piece := MeshInstance3D.new()
	piece.name = "Log%d" % log_index
	piece.mesh = models.mesh_named("firewood")
	piece.material_override = material
	piece.transform = Transform3D(shaped, foot + half_length)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.layers = CampfireModels.FIRE_LAYER
	add_child(piece)


func _add_coals(models: CampfireModels, random: RandomNumberGenerator) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = models.mesh_named("coal")
	multimesh.instance_count = COAL_COUNT
	for coal_index: int in COAL_COUNT:
		var distance_share := sqrt(random.randf())
		var angle := random.randf_range(0.0, TAU)
		var flat := Vector3(cos(angle), 0.0, sin(angle)) * distance_share * COAL_BED_RADIUS
		var height := COAL_BED_HEIGHT * (1.0 - distance_share * distance_share)
		var size := random.randf_range(0.022, 0.055)
		var turned := Basis.from_euler(
			Vector3(random.randf(), random.randf(), random.randf()) * TAU
		)
		var origin := flat + Vector3.UP * (height + 0.05)
		var placement := Transform3D(turned.scaled(Vector3.ONE * size), origin)
		multimesh.set_instance_transform(coal_index, placement)
	_coal_material.set_shader_parameter("glow_reach", 0.5)
	_coal_material.set_shader_parameter("char_reach", 0.9)
	var coals := MultiMeshInstance3D.new()
	coals.name = "Coals"
	coals.multimesh = multimesh
	coals.material_override = _coal_material
	coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coals.layers = CampfireModels.FIRE_LAYER
	add_child(coals)

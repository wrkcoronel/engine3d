class_name ForestDeadwood
extends Node3D

const LOG_VARIANTS := 5
const LOG_SPACING := 4.0
const LOG_VISIBLE_DISTANCE := 60.0
const LOG_SINK_FRACTION := 0.35
const TRAIL_MARGIN := 1.0
const LOG_CLEARING_MARGIN := 3.0

var log_count := 0
var _log_meshes: Array[ArrayMesh] = []
var _log_sizes: Array[Vector2] = []
var _collision_body: StaticBody3D


static func log_basis(log_start: Vector3, log_end: Vector3, roll: float) -> Basis:
	var along_log := (log_end - log_start).normalized()
	var sideways := along_log.cross(Vector3.UP).normalized()
	var upward := sideways.cross(along_log)
	var lying_basis := Basis(along_log, upward, sideways)
	return lying_basis * Basis(Vector3.RIGHT, roll)


func build(
	terrain: ForestTerrain,
	wanted_logs: int,
	path_points: PackedVector2Array,
	path_half_width: float,
	random_seed: int
) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	for variant_index: int in LOG_VARIANTS:
		var log_seed := random_seed * 10 + variant_index
		_log_meshes.append(DeadwoodMeshes.fallen_log(log_seed))
		_log_sizes.append(DeadwoodMeshes.fallen_log_size(log_seed))
	_collision_body = StaticBody3D.new()
	_collision_body.name = "Logs"
	add_child(_collision_body)
	var area := Rect2(-terrain.area_size * 0.5, terrain.area_size)
	var centers := ForestScatter.scatter_points(
		area, wanted_logs, LOG_SPACING, path_points, path_half_width + TRAIL_MARGIN, random
	)
	centers = ForestScatter.without_clearing(
		centers, terrain.clearing_center, terrain.clearing_radius + LOG_CLEARING_MARGIN
	)
	var groups: Array[Array] = []
	for _variant_index: int in LOG_VARIANTS:
		groups.append([])
	for center: Vector2 in centers:
		var variant_index := random.randi_range(0, LOG_VARIANTS - 1)
		var placement := _place_log(terrain, center, _log_sizes[variant_index], random)
		groups[variant_index].append(placement)
		log_count += 1
	_add_log_meshes(groups)


func _place_log(
	terrain: ForestTerrain, center: Vector2, log_size: Vector2, random: RandomNumberGenerator
) -> Transform3D:
	var log_length := log_size.x
	var log_radius := log_size.y
	var yaw := random.randf_range(0.0, TAU)
	var half_reach := Vector2(cos(yaw), sin(yaw)) * log_length * 0.5
	var start_point := center - half_reach
	var end_point := center + half_reach
	var sink := log_radius * LOG_SINK_FRACTION
	var start_height := terrain.height_at(start_point) + log_radius - sink
	var end_height := terrain.height_at(end_point) + log_radius - sink
	var log_start := Vector3(start_point.x, start_height, start_point.y)
	var log_end := Vector3(end_point.x, end_height, end_point.y)
	var basis := log_basis(log_start, log_end, random.randf_range(0.0, TAU))
	var middle := log_start.lerp(log_end, 0.5)
	_add_log_collision(log_start, log_end, log_radius)
	return Transform3D(basis, middle)


func _add_log_collision(log_start: Vector3, log_end: Vector3, log_radius: float) -> void:
	var along_log := (log_end - log_start).normalized()
	var sideways := along_log.cross(Vector3.UP).normalized()
	var upward := sideways.cross(along_log)
	var shape := CylinderShape3D.new()
	shape.radius = log_radius
	shape.height = log_start.distance_to(log_end)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.basis = Basis(upward, along_log, -sideways)
	collision.position = log_start.lerp(log_end, 0.5)
	_collision_body.add_child(collision)


func _add_log_meshes(groups: Array[Array]) -> void:
	var material := ForestLayers.rotten_wood_material()
	for variant_index: int in groups.size():
		var transforms := groups[variant_index]
		if transforms.is_empty():
			continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = _log_meshes[variant_index]
		multimesh.instance_count = transforms.size()
		for instance_index: int in transforms.size():
			var placement := transforms[instance_index] as Transform3D
			multimesh.set_instance_transform(instance_index, placement)
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		instance.material_override = material
		instance.visibility_range_end = LOG_VISIBLE_DISTANCE
		add_child(instance)

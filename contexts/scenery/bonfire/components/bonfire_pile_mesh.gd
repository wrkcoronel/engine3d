class_name BonfirePileMesh
extends RefCounted

const LOG_SIDES := 6
const STRAW_SIDES := 3
const TEEPEE_LOGS := 10
const BASE_LOGS := 6
const STRAW_STRANDS := 260


static func wood(random_seed: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_teepee(surface, random)
	_append_base_ring(surface, random)
	return surface.commit()


static func straw(random_seed: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for _strand_index: int in STRAW_STRANDS:
		_append_strand(surface, random)
	return surface.commit()


static func hay_bale() -> ArrayMesh:
	var bale := BoxMesh.new()
	bale.size = Vector3(1.0, 0.45, 0.5)
	var arrays := bale.get_mesh_arrays()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _append_teepee(surface: SurfaceTool, random: RandomNumberGenerator) -> void:
	var peak := Vector3(0.0, random.randf_range(1.6, 2.0), 0.0)
	for log_index: int in TEEPEE_LOGS:
		var around := TAU * float(log_index) / float(TEEPEE_LOGS)
		around += random.randf_range(-0.2, 0.2)
		var foot_distance := random.randf_range(0.8, 1.1)
		var foot := Vector3(cos(around) * foot_distance, 0.0, sin(around) * foot_distance)
		var peak_wobble := Vector3(random.randf_range(-0.15, 0.15), 0.0, 0.0)
		var top := peak + peak_wobble + (peak - foot).normalized() * 0.25
		var log_radius := random.randf_range(0.06, 0.11)
		TaperedBranch.append(surface, foot, top, log_radius, log_radius * 0.7, LOG_SIDES)


static func _append_base_ring(surface: SurfaceTool, random: RandomNumberGenerator) -> void:
	for log_index: int in BASE_LOGS:
		var around := TAU * float(log_index) / float(BASE_LOGS)
		var center := Vector3(cos(around), 0.0, sin(around)) * 1.1
		var along := Vector3(-sin(around), 0.0, cos(around))
		var half_length := random.randf_range(0.5, 0.8)
		var log_radius := random.randf_range(0.08, 0.13)
		var lift := Vector3(0.0, log_radius, 0.0)
		var log_start := center - along * half_length + lift
		var log_end := center + along * half_length + lift
		TaperedBranch.append(surface, log_start, log_end, log_radius, log_radius, LOG_SIDES)


static func _append_strand(surface: SurfaceTool, random: RandomNumberGenerator) -> void:
	var around := random.randf_range(0.0, TAU)
	var distance := sqrt(random.randf()) * 1.5
	var root := Vector3(cos(around) * distance, 0.0, sin(around) * distance)
	var strand_yaw := random.randf_range(0.0, TAU)
	var rise := random.randf_range(0.05, 0.5)
	var direction := Vector3(cos(strand_yaw), rise, sin(strand_yaw)).normalized()
	var strand_length := random.randf_range(0.2, 0.5)
	var strand_end := root + direction * strand_length
	TaperedBranch.append(surface, root, strand_end, 0.006, 0.003, STRAW_SIDES)

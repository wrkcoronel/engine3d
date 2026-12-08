class_name DeadwoodMeshes
extends RefCounted

const LOG_SIDES := 8
const STUMP_SIDES := 8
const STICK_SIDES := 3
const STUMP_BOTTOM := -0.4
const STUMP_MAX_TOTAL_HEIGHT := 1.45


static func fallen_log(random_seed: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var log_size := fallen_log_size(random_seed)
	random.randf()
	random.randf()
	var log_length := log_size.x
	var log_radius := log_size.y
	var log_start := Vector3(-log_length * 0.5, 0.0, 0.0)
	var log_end := Vector3(log_length * 0.5, 0.0, 0.0)
	var end_radius := log_radius * 0.75
	TaperedBranch.append(surface, log_start, log_end, log_radius, end_radius, LOG_SIDES)
	TaperedBranch.append_cap(surface, log_start, Vector3.LEFT, log_radius, LOG_SIDES)
	TaperedBranch.append_cap(surface, log_end, Vector3.RIGHT, end_radius, LOG_SIDES)
	_append_broken_stubs(surface, log_start, log_end, log_radius, random)
	return surface.commit()


static func fallen_log_size(random_seed: int) -> Vector2:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var log_length := random.randf_range(3.0, 8.0)
	var log_radius := random.randf_range(0.14, 0.32)
	return Vector2(log_length, log_radius)


static func stump(random_seed: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stump_height := random.randf_range(0.3, 0.9)
	var stump_radius := random.randf_range(0.18, 0.35)
	var bottom := Vector3(0.0, STUMP_BOTTOM, 0.0)
	var top := Vector3(0.0, stump_height, 0.0)
	var top_radius := stump_radius * 0.9
	TaperedBranch.append(surface, bottom, top, stump_radius, top_radius, STUMP_SIDES)
	TaperedBranch.append_cap(surface, top, Vector3.UP, top_radius, STUMP_SIDES)
	_append_roots(surface, stump_radius, random)
	_append_splinters(surface, top, top_radius, random)
	return surface.commit()


static func stick_pile(random_seed: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stick_count := random.randi_range(3, 7)
	for _stick_index: int in stick_count:
		var yaw := random.randf_range(0.0, TAU)
		var stick_length := random.randf_range(0.4, 1.5)
		var center := Vector3(random.randf_range(-0.5, 0.5), 0.02, random.randf_range(-0.5, 0.5))
		var half_reach := Vector3(cos(yaw), 0.0, sin(yaw)) * stick_length * 0.5
		var lift := Vector3(0.0, random.randf_range(0.0, 0.08), 0.0)
		var stick_radius := random.randf_range(0.012, 0.035)
		var stick_start := center - half_reach
		var stick_end := center + half_reach + lift
		TaperedBranch.append(
			surface, stick_start, stick_end, stick_radius, stick_radius * 0.5, STICK_SIDES
		)
	return surface.commit()


static func _append_broken_stubs(
	surface: SurfaceTool,
	log_start: Vector3,
	log_end: Vector3,
	log_radius: float,
	random: RandomNumberGenerator
) -> void:
	var stub_count := random.randi_range(2, 5)
	for _stub_index: int in stub_count:
		var stub_root := log_start.lerp(log_end, random.randf_range(0.15, 0.9))
		var around := random.randf_range(0.0, TAU)
		var outward := Vector3(random.randf_range(-0.3, 0.3), cos(around), sin(around))
		var stub_length := random.randf_range(0.3, 1.1)
		var stub_tip := stub_root + outward.normalized() * stub_length
		var stub_radius := log_radius * 0.3
		TaperedBranch.append(
			surface, stub_root, stub_tip, stub_radius, stub_radius * 0.3, STICK_SIDES
		)


static func _append_roots(
	surface: SurfaceTool, stump_radius: float, random: RandomNumberGenerator
) -> void:
	var root_count := random.randi_range(3, 5)
	for root_index: int in root_count:
		var around := TAU * float(root_index) / float(root_count) + random.randf_range(-0.3, 0.3)
		var outward := Vector3(cos(around), 0.0, sin(around))
		var root_start := outward * stump_radius * 0.6 + Vector3(0.0, 0.15, 0.0)
		var root_length := random.randf_range(0.4, 0.9)
		var root_end := root_start + outward * root_length + Vector3(0.0, -0.3, 0.0)
		var root_radius := stump_radius * 0.35
		TaperedBranch.append(
			surface, root_start, root_end, root_radius, root_radius * 0.3, STICK_SIDES
		)


static func _append_splinters(
	surface: SurfaceTool, top: Vector3, top_radius: float, random: RandomNumberGenerator
) -> void:
	var splinter_count := random.randi_range(7, 11)
	var room_above := STUMP_MAX_TOTAL_HEIGHT - (top.y - STUMP_BOTTOM)
	var tallest_splinter := clampf(room_above, 0.08, 0.45)
	for splinter_index: int in splinter_count:
		var around := TAU * float(splinter_index) / float(splinter_count)
		around += random.randf_range(-0.25, 0.25)
		var outward := Vector3(cos(around), 0.0, sin(around))
		var rim_distance := top_radius * random.randf_range(0.55, 0.9)
		var splinter_base := top + outward * rim_distance + Vector3(0.0, -0.06, 0.0)
		var splinter_height := random.randf_range(0.06, tallest_splinter)
		var lean := outward * random.randf_range(0.0, 0.06)
		var splinter_tip := splinter_base + Vector3(0.0, splinter_height, 0.0) + lean
		var splinter_radius := top_radius * random.randf_range(0.15, 0.28)
		TaperedBranch.append(
			surface, splinter_base, splinter_tip, splinter_radius, 0.008, STICK_SIDES
		)

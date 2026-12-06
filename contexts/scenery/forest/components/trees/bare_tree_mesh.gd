class_name BareTreeMesh
extends RefCounted

const TRUNK_SIDES := 6
const BRANCH_SIDES := 4
const TWIG_SIDES := 3
const TRUNK_SEGMENTS := 4
const TOP_RADIUS_FRACTION := 0.2
const BURIED_DEPTH := 0.2


static func build(random_seed: int, with_branches: bool) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk_points := _trunk_points(random)
	var base_radius := random.randf_range(0.1, 0.2)
	_append_trunk(surface, trunk_points, base_radius)
	if with_branches:
		_append_branches(surface, trunk_points, base_radius, random)
	return surface.commit()


static func radius_at(base_radius: float, height_fraction: float) -> float:
	var shrink := (1.0 - TOP_RADIUS_FRACTION) * height_fraction
	return base_radius * (1.0 - shrink)


static func point_along(points: PackedVector3Array, fraction: float) -> Vector3:
	var last_index := points.size() - 1
	var position_on_line := clampf(fraction, 0.0, 1.0) * float(last_index)
	var lower_index := mini(floori(position_on_line), last_index - 1)
	var blend := position_on_line - float(lower_index)
	return points[lower_index].lerp(points[lower_index + 1], blend)


static func _trunk_points(random: RandomNumberGenerator) -> PackedVector3Array:
	var height := random.randf_range(7.0, 12.0)
	var segment_height := height / float(TRUNK_SEGMENTS)
	var points := PackedVector3Array()
	var lean := Vector3(0.0, -BURIED_DEPTH, 0.0)
	points.append(lean)
	for segment_index: int in TRUNK_SEGMENTS:
		lean.x += random.randf_range(-0.25, 0.25)
		lean.z += random.randf_range(-0.25, 0.25)
		lean.y = segment_height * float(segment_index + 1)
		points.append(lean)
	return points


static func _append_trunk(
	surface: SurfaceTool, trunk_points: PackedVector3Array, base_radius: float
) -> void:
	var last_index := trunk_points.size() - 1
	for point_index: int in last_index:
		var bottom_fraction := float(point_index) / float(last_index)
		var top_fraction := float(point_index + 1) / float(last_index)
		TaperedBranch.append(
			surface,
			trunk_points[point_index],
			trunk_points[point_index + 1],
			radius_at(base_radius, bottom_fraction),
			radius_at(base_radius, top_fraction),
			TRUNK_SIDES
		)


static func _append_branches(
	surface: SurfaceTool,
	trunk_points: PackedVector3Array,
	base_radius: float,
	random: RandomNumberGenerator
) -> void:
	var branch_count := random.randi_range(5, 9)
	for _branch_index: int in branch_count:
		var height_fraction := random.randf_range(0.3, 0.95)
		var branch_start := point_along(trunk_points, height_fraction)
		var direction := _upward_direction(random, 25.0, 65.0)
		var length_scale := 1.2 - height_fraction * 0.6
		var branch_length := random.randf_range(1.0, 3.2) * length_scale
		var branch_end := branch_start + direction * branch_length
		var branch_radius := radius_at(base_radius, height_fraction) * 0.45
		TaperedBranch.append(
			surface, branch_start, branch_end, branch_radius, branch_radius * 0.2, BRANCH_SIDES
		)
		_append_twigs(surface, branch_start, branch_end, random)


static func _append_twigs(
	surface: SurfaceTool, branch_start: Vector3, branch_end: Vector3, random: RandomNumberGenerator
) -> void:
	var twig_count := random.randi_range(2, 3)
	for _twig_index: int in twig_count:
		var along_branch := random.randf_range(0.4, 0.9)
		var twig_start := branch_start.lerp(branch_end, along_branch)
		var direction := _upward_direction(random, 10.0, 75.0)
		var twig_length := random.randf_range(0.4, 1.2)
		var twig_end := twig_start + direction * twig_length
		TaperedBranch.append(surface, twig_start, twig_end, 0.012, 0.004, TWIG_SIDES)


static func _upward_direction(
	random: RandomNumberGenerator, lowest_degrees: float, highest_degrees: float
) -> Vector3:
	var yaw := random.randf_range(0.0, TAU)
	var pitch := deg_to_rad(random.randf_range(lowest_degrees, highest_degrees))
	var horizontal := cos(pitch)
	return Vector3(cos(yaw) * horizontal, sin(pitch), sin(yaw) * horizontal)

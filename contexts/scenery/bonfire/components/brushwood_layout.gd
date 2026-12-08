class_name BrushwoodLayout
extends RefCounted

const HEAP_RADIUS := 1.45
const HEAP_HEIGHT := 1.05
const GROUND_STICK_REACH := 2.7
const GROUND_LIFT := 0.02
const BASE_LOGS := 4
const CORE_STICKS := 14
const HEAP_BRANCHES := 120
const GROUND_STICKS := 14
const LOG_SIDES := 7
const STICK_SIDES := 5
const TWIG_SIDES := 3
const KINK_SIZE := 0.08
const KINK_THINNING := 0.72
const TWIG_TIP_RADIUS := 0.005
const THINNEST_TWIG_ROOT := 0.008


static func sticks(random_seed: int) -> Array[BrushwoodStick]:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var all_sticks: Array[BrushwoodStick] = []
	all_sticks.append_array(_base_logs(random))
	all_sticks.append_array(_core_sticks(random))
	var branch_segments := _heap_branches(random)
	all_sticks.append_array(branch_segments)
	all_sticks.append_array(_side_twigs(branch_segments, random))
	all_sticks.append_array(_ground_sticks(random))
	return all_sticks


static func heap_height_at(distance_from_center: float) -> float:
	var fraction := clampf(distance_from_center / HEAP_RADIUS, 0.0, 1.0)
	var dome := 1.0 - fraction * fraction
	return HEAP_HEIGHT * dome


static func _base_logs(random: RandomNumberGenerator) -> Array[BrushwoodStick]:
	var logs: Array[BrushwoodStick] = []
	for log_index: int in BASE_LOGS:
		var even_angle := TAU * float(log_index) / float(BASE_LOGS)
		var around := even_angle + random.randf_range(-0.3, 0.3)
		logs.append(_base_log(around, random))
	return logs


static func _base_log(around: float, random: RandomNumberGenerator) -> BrushwoodStick:
	var center_distance := random.randf_range(0.3, 0.7)
	var center := _flat_point(around, center_distance)
	var yaw := around + PI * 0.5 + random.randf_range(-0.4, 0.4)
	var along := Vector3(cos(yaw), 0.0, sin(yaw))
	var half_length := random.randf_range(0.6, 0.9)
	var radius := random.randf_range(0.07, 0.1)
	var lift := Vector3.UP * radius
	var log_start := center - along * half_length + lift
	var log_end := center + along * half_length + lift
	return BrushwoodStick.create(log_start, log_end, radius, radius * 0.85, 0.9, LOG_SIDES)


static func _core_sticks(random: RandomNumberGenerator) -> Array[BrushwoodStick]:
	var core: Array[BrushwoodStick] = []
	for stick_index: int in CORE_STICKS:
		var even_angle := TAU * float(stick_index) / float(CORE_STICKS)
		var around := even_angle + random.randf_range(-0.25, 0.25)
		core.append_array(_core_stick(around, random))
	return core


static func _core_stick(around: float, random: RandomNumberGenerator) -> Array[BrushwoodStick]:
	var foot_distance := random.randf_range(0.35, 0.95)
	var foot := _flat_point(around, foot_distance)
	var lean_angle := around + PI + random.randf_range(-0.6, 0.6)
	var top_distance := random.randf_range(0.0, 0.35)
	var top_height := random.randf_range(1.5, 2.0)
	var top := _flat_point(lean_angle, top_distance) + Vector3.UP * top_height
	var radius := random.randf_range(0.018, 0.04)
	return _crooked_stick(foot, top, radius, 1.0, random)


static func _heap_branches(random: RandomNumberGenerator) -> Array[BrushwoodStick]:
	var segments: Array[BrushwoodStick] = []
	for _branch_index: int in HEAP_BRANCHES:
		segments.append_array(_heap_branch(random))
	return segments


static func _heap_branch(random: RandomNumberGenerator) -> Array[BrushwoodStick]:
	var spread := random.randf()
	var distance := sqrt(spread) * HEAP_RADIUS
	var around := random.randf_range(0.0, TAU)
	var resting_fraction := random.randf_range(0.55, 1.0)
	var resting_height := heap_height_at(distance) * resting_fraction
	var center := _flat_point(around, distance) + Vector3.UP * resting_height
	var yaw := random.randf_range(0.0, TAU)
	var pitch := random.randf_range(-0.45, 0.7)
	var direction := _tilted_direction(yaw, pitch)
	var half_length := random.randf_range(0.45, 1.0)
	var branch_start := _above_ground(center - direction * half_length)
	var branch_end := _above_ground(center + direction * half_length)
	var radius := random.randf_range(0.018, 0.045)
	var outward_fraction := distance / HEAP_RADIUS
	var heat := 1.0 - outward_fraction * 0.6
	return _crooked_stick(branch_start, branch_end, radius, heat, random)


static func _side_twigs(
	segments: Array[BrushwoodStick], random: RandomNumberGenerator
) -> Array[BrushwoodStick]:
	var twigs: Array[BrushwoodStick] = []
	for segment: BrushwoodStick in segments:
		twigs.append(_twig_from(segment, random))
	return twigs


static func _twig_from(segment: BrushwoodStick, random: RandomNumberGenerator) -> BrushwoodStick:
	var root_fraction := random.randf_range(0.25, 0.85)
	var twig_root := segment.point_at(root_fraction)
	var segment_direction := segment.direction()
	var bend_axis := _random_perpendicular(segment_direction, random)
	var bend_angle := random.randf_range(0.5, 1.1)
	var twig_direction := segment_direction.rotated(bend_axis, bend_angle)
	var twig_length := random.randf_range(0.2, 0.55)
	var twig_tip := _above_ground(twig_root + twig_direction * twig_length)
	var root_radius := maxf(segment.end_radius * 0.9, THINNEST_TWIG_ROOT)
	var twig_heat := segment.heat * 0.9
	return BrushwoodStick.create(
		twig_root, twig_tip, root_radius, TWIG_TIP_RADIUS, twig_heat, TWIG_SIDES
	)


static func _ground_sticks(random: RandomNumberGenerator) -> Array[BrushwoodStick]:
	var ground_sticks: Array[BrushwoodStick] = []
	for _stick_index: int in GROUND_STICKS:
		ground_sticks.append_array(_ground_stick(random))
	return ground_sticks


static func _ground_stick(random: RandomNumberGenerator) -> Array[BrushwoodStick]:
	var around := random.randf_range(0.0, TAU)
	var inner_distance := random.randf_range(0.6, 1.1)
	var resting_fraction := random.randf_range(0.3, 0.7)
	var inner_height := heap_height_at(inner_distance) * resting_fraction
	var inner_end := _flat_point(around, inner_distance) + Vector3.UP * inner_height
	var drift := random.randf_range(-0.8, 0.8)
	var outer_distance := random.randf_range(1.9, GROUND_STICK_REACH)
	var radius := random.randf_range(0.015, 0.035)
	var outer_end := _flat_point(around + drift, outer_distance) + Vector3.UP * radius
	return _crooked_stick(inner_end, outer_end, radius, 0.45, random)


static func _crooked_stick(
	stick_start: Vector3,
	stick_end: Vector3,
	radius: float,
	heat: float,
	random: RandomNumberGenerator
) -> Array[BrushwoodStick]:
	var stick_length := stick_start.distance_to(stick_end)
	var straight_direction := (stick_end - stick_start).normalized()
	var kink_direction := _random_perpendicular(straight_direction, random)
	var kink_fraction := random.randf_range(0.35, 0.65)
	var kink_offset := kink_direction * stick_length * KINK_SIZE
	var straight_point := stick_start.lerp(stick_end, kink_fraction)
	var kink := _above_ground(straight_point + kink_offset)
	var kink_radius := radius * KINK_THINNING
	var tip_radius := kink_radius * KINK_THINNING
	var first_part := BrushwoodStick.create(
		stick_start, kink, radius, kink_radius, heat, STICK_SIDES
	)
	var second_part := BrushwoodStick.create(
		kink, stick_end, kink_radius, tip_radius, heat, STICK_SIDES
	)
	var parts: Array[BrushwoodStick] = [first_part, second_part]
	return parts


static func _flat_point(around: float, distance: float) -> Vector3:
	return Vector3(cos(around) * distance, 0.0, sin(around) * distance)


static func _tilted_direction(yaw: float, pitch: float) -> Vector3:
	var flat_length := cos(pitch)
	return Vector3(cos(yaw) * flat_length, sin(pitch), sin(yaw) * flat_length)


static func _above_ground(point: Vector3) -> Vector3:
	var lifted := point
	lifted.y = maxf(point.y, GROUND_LIFT)
	return lifted


static func _random_perpendicular(direction: Vector3, random: RandomNumberGenerator) -> Vector3:
	var helper := Vector3.UP
	if absf(direction.dot(Vector3.UP)) > 0.9:
		helper = Vector3.RIGHT
	var perpendicular := direction.cross(helper).normalized()
	var spin := random.randf_range(0.0, TAU)
	return perpendicular.rotated(direction, spin)

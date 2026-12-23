class_name ForestTerrain
extends RefCounted

const EDGE_WIDTH := 14.0
const BORDER_LIFT := 0.03
const NORMAL_STEP := 0.5

var area_size := Vector2(120.0, 120.0)
var plateau_height := 1.2
var hill_height := 2.6
var bump_height := 0.18
var clearing_center := Vector2.ZERO
var clearing_radius := 0.0
var _hill_noise := FastNoiseLite.new()
var _bump_noise := FastNoiseLite.new()
var _pits: Array[Vector4] = []


func _init(size: Vector2, random_seed: int, pit_count: int) -> void:
	area_size = size
	_hill_noise.seed = random_seed
	_hill_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_hill_noise.frequency = 0.02
	_hill_noise.fractal_octaves = 3
	_bump_noise.seed = random_seed + 1
	_bump_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_bump_noise.frequency = 0.3
	_bump_noise.fractal_octaves = 1
	_place_pits(random_seed, pit_count)


func height_at(point: Vector2) -> float:
	var hills := plateau_height + _hill_noise.get_noise_2dv(point) * hill_height
	var bumps := _bump_noise.get_noise_2dv(point) * bump_height
	var ground := hills + bumps - pit_depth_at(point)
	ground = _flatten_clearing(point, ground)
	var lifted_ground := maxf(ground, 0.0)
	return lifted_ground * edge_factor(point) + BORDER_LIFT


func set_clearing(center: Vector2, radius: float) -> void:
	clearing_center = center
	clearing_radius = radius


func clearing_height() -> float:
	return plateau_height + _hill_noise.get_noise_2dv(clearing_center) * hill_height


func normal_at(point: Vector2) -> Vector3:
	var step_x := Vector2(NORMAL_STEP, 0.0)
	var step_z := Vector2(0.0, NORMAL_STEP)
	var slope_x := height_at(point - step_x) - height_at(point + step_x)
	var slope_z := height_at(point - step_z) - height_at(point + step_z)
	return Vector3(slope_x, NORMAL_STEP * 2.0, slope_z).normalized()


func edge_factor(point: Vector2) -> float:
	var half_size := area_size * 0.5
	var distance_x := half_size.x - absf(point.x)
	var distance_z := half_size.y - absf(point.y)
	var distance_to_edge := minf(distance_x, distance_z)
	return smoothstep(0.0, EDGE_WIDTH, distance_to_edge)


func pit_depth_at(point: Vector2) -> float:
	var total_depth := 0.0
	for pit: Vector4 in _pits:
		var pit_center := Vector2(pit.x, pit.y)
		var pit_radius := pit.z
		var pit_depth := pit.w
		var squared_distance := point.distance_squared_to(pit_center)
		var falloff := exp(-squared_distance / (pit_radius * pit_radius))
		total_depth += pit_depth * falloff
	return total_depth


func pit_centers() -> PackedVector2Array:
	var centers := PackedVector2Array()
	for pit: Vector4 in _pits:
		centers.append(Vector2(pit.x, pit.y))
	return centers


func _flatten_clearing(point: Vector2, ground: float) -> float:
	if clearing_radius <= 0.0:
		return ground
	var distance := point.distance_to(clearing_center)
	var flat_amount := 1.0 - smoothstep(clearing_radius * 0.6, clearing_radius, distance)
	return lerpf(ground, clearing_height(), flat_amount)


func _place_pits(random_seed: int, pit_count: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed + 2
	var inner_half_size := area_size * 0.5 - Vector2.ONE * EDGE_WIDTH
	for _pit_index: int in pit_count:
		var pit_x := random.randf_range(-inner_half_size.x, inner_half_size.x)
		var pit_z := random.randf_range(-inner_half_size.y, inner_half_size.y)
		var pit_radius := random.randf_range(3.0, 6.5)
		var pit_depth := random.randf_range(1.4, 2.6)
		_pits.append(Vector4(pit_x, pit_z, pit_radius, pit_depth))

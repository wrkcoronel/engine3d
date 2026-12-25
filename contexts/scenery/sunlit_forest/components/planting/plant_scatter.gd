class_name PlantScatter
extends RefCounted

const ATTEMPTS_PER_PLANT := 5

var _area: Rect2
var _trail: SunlitTrail
var _random := RandomNumberGenerator.new()
var _patch_noise := FastNoiseLite.new()


func _init(area: Rect2, trail: SunlitTrail, random_seed: int) -> void:
	_area = area
	_trail = trail
	_random.seed = random_seed
	_patch_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_patch_noise.frequency = 0.07


func points_for(kind: PlantKind) -> PackedVector2Array:
	_patch_noise.seed = kind.label.hash() % 10000
	var placed := PackedVector2Array()
	var occupied := {}
	for _attempt: int in kind.amount * ATTEMPTS_PER_PLANT:
		if placed.size() >= kind.amount:
			break
		var candidate := _random_point(kind)
		if not _accepts(kind, candidate):
			continue
		if _has_neighbor(candidate, occupied, kind.spacing):
			continue
		var cell := ForestScatter.cell_of(candidate, kind.spacing)
		occupied[cell] = candidate
		placed.append(candidate)
	return placed


func _random_point(kind: PlantKind) -> Vector2:
	if kind.farthest_from_trail < INF:
		return _random_point_beside_trail(kind)
	var point_x := _random.randf_range(_area.position.x, _area.end.x)
	var point_z := _random.randf_range(_area.position.y, _area.end.y)
	return Vector2(point_x, point_z)


func _random_point_beside_trail(kind: PlantKind) -> Vector2:
	var distance_along := _random.randf_range(0.0, _trail.length())
	var side := _trail.direction_at(distance_along).orthogonal()
	if _random.randf() < 0.5:
		side = -side
	var offset := _random.randf_range(kind.closest_to_trail, kind.farthest_from_trail)
	return _trail.point_at(distance_along) + side * offset


func _accepts(kind: PlantKind, candidate: Vector2) -> bool:
	if not _area.has_point(candidate):
		return false
	var trail_distance := _trail.distance_up_to(kind.closest_to_trail, candidate)
	if trail_distance < kind.closest_to_trail:
		return false
	var patch_share := _patch_noise.get_noise_2dv(candidate) * 0.5 + 0.5
	return patch_share >= kind.patchiness


func _has_neighbor(candidate: Vector2, occupied: Dictionary, spacing: float) -> bool:
	var center_cell := ForestScatter.cell_of(candidate, spacing)
	for offset_z: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			var cell := center_cell + Vector2i(offset_x, offset_z)
			if not occupied.has(cell):
				continue
			var neighbor := occupied[cell] as Vector2
			if candidate.distance_to(neighbor) < spacing:
				return true
	return false

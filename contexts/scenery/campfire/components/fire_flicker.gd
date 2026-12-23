class_name FireFlicker
extends RefCounted

var base_energy := 6.0
var flicker_amount := 0.35
var sway_distance := 0.12
var _noise := FastNoiseLite.new()


func _init(random_seed: int) -> void:
	_noise.seed = random_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0


func energy_at(seconds: float) -> float:
	var fast_wave := _noise.get_noise_1d(seconds * 9.0)
	var slow_wave := _noise.get_noise_1d(seconds * 1.7 + 50.0)
	var wave := fast_wave * 0.6 + slow_wave * 0.4
	return base_energy * (1.0 + wave * flicker_amount)


func offset_at(seconds: float) -> Vector3:
	var sway_x := _noise.get_noise_1d(seconds * 4.0 + 100.0)
	var sway_z := _noise.get_noise_1d(seconds * 4.0 + 200.0)
	return Vector3(sway_x, 0.0, sway_z) * sway_distance

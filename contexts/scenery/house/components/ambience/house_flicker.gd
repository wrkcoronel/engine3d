class_name HouseFlicker
extends RefCounted

const ROLL_RANGE := 10007

var steps_per_second := 10.0
var off_chance := 0.15
var dim_chance := 0.1
var dim_level := 0.35
var shimmer := 0.12
var _seed := 0


func _init(flicker_seed: int) -> void:
	_seed = flicker_seed


func level_at(seconds: float) -> float:
	var step := floori(seconds * steps_per_second)
	var roll := _roll(step, 0)
	if roll < off_chance:
		return 0.0
	if roll < off_chance + dim_chance:
		return dim_level
	var wobble := _roll(step, 1) * shimmer
	return 1.0 - wobble


func _roll(step: int, channel: int) -> float:
	var mixed := hash(Vector3i(step, channel, _seed))
	return float(posmod(mixed, ROLL_RANGE)) / float(ROLL_RANGE)

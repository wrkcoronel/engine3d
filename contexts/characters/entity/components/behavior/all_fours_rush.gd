class_name AllFoursRush
extends RefCounted

const LONGEST_SECONDS := 6.0
const NO_CHANCE := 0.0

var chance := NO_CHANCE
var seconds_left := 0.0

var _was_chasing := false
var _walked_last_time := false


func advance(delta: float, brain: EntityBrain, random: RandomNumberGenerator) -> void:
	var is_chasing := brain.mode == EntityState.Mode.ATTACK
	if is_chasing and not _was_chasing:
		_choose_how_to_come(random)
	_was_chasing = is_chasing
	if not is_chasing or brain.rest_time > 0.0:
		seconds_left = 0.0
		return
	seconds_left = maxf(0.0, seconds_left - delta)


func is_on() -> bool:
	return seconds_left > 0.0


func _choose_how_to_come(random: RandomNumberGenerator) -> void:
	if chance <= NO_CHANCE:
		return
	var runs := _walked_last_time or random.randf() < chance
	_walked_last_time = not runs
	if runs:
		seconds_left = LONGEST_SECONDS

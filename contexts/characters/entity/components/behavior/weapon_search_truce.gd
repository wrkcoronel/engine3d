class_name WeaponSearchTruce
extends RefCounted

const SEARCH_SECONDS := 45.0
const SECONDS_AFTER_FINDING := 5.0
const LONGEST_GOODBYE := 1.0

var seconds_left := 0.0

var _missing_weapons := 0
var _seconds_standing := 0.0


func advance(delta: float, missing_weapons: int, is_player_captive: bool) -> void:
	if missing_weapons > _missing_weapons:
		seconds_left = SEARCH_SECONDS
	elif missing_weapons < _missing_weapons:
		seconds_left = minf(seconds_left, SECONDS_AFTER_FINDING)
	_missing_weapons = missing_weapons
	if is_player_captive:
		_seconds_standing = 0.0
		return
	_seconds_standing += delta
	seconds_left = maxf(0.0, seconds_left - delta)


func is_on() -> bool:
	return seconds_left > 0.0


func should_leave(is_seen: bool) -> bool:
	if not is_on():
		return false
	return not is_seen or _seconds_standing >= LONGEST_GOODBYE

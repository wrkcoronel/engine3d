class_name FlashlightFlicker
extends RefCounted

const CALM_BELOW := 0.05
const SHORTEST_DARK := 0.03
const LONGEST_DARK := 0.11
const BRIGHTEST_DARK := 0.12
const SHORTEST_LIT := 0.04
const LONGEST_LIT := 0.15
const DIMMEST_LIT := 0.5
const BRIGHTEST_LIT := 1.05
const SHORTEST_BREATH := 0.35
const LONGEST_BREATH_WHEN_UNEASY := 4.5
const LONGEST_BREATH_WHEN_TERRIFIED := 0.7
const BREATH_CHANCE_WHEN_UNEASY := 0.75
const BREATH_CHANCE_WHEN_TERRIFIED := 0.12
const BLACKOUT_THREAT := 0.6
const BLACKOUT_CHANCE := 0.1
const SHORTEST_BLACKOUT := 0.25
const LONGEST_BLACKOUT := 0.6

var _random := RandomNumberGenerator.new()
var _is_lit := true
var _time_left := 0.0
var _level := 1.0


func _init(random_seed := 0) -> void:
	if random_seed == 0:
		_random.randomize()
		return
	_random.seed = random_seed


func brightness_after(delta: float, threat: float) -> float:
	if threat < CALM_BELOW:
		_is_lit = true
		_time_left = 0.0
		return 1.0
	_time_left -= delta
	if _time_left <= 0.0:
		_is_lit = not _is_lit
		if _is_lit:
			_light_up(threat)
		else:
			_go_dark(threat)
	return _level


func _go_dark(threat: float) -> void:
	_level = _random.randf_range(0.0, BRIGHTEST_DARK)
	_time_left = _random.randf_range(SHORTEST_DARK, LONGEST_DARK)
	if threat > BLACKOUT_THREAT and _random.randf() < BLACKOUT_CHANCE:
		_time_left = _random.randf_range(SHORTEST_BLACKOUT, LONGEST_BLACKOUT)


func _light_up(threat: float) -> void:
	_level = _random.randf_range(DIMMEST_LIT, BRIGHTEST_LIT)
	_time_left = _random.randf_range(SHORTEST_LIT, LONGEST_LIT)
	var breath_chance := lerpf(BREATH_CHANCE_WHEN_UNEASY, BREATH_CHANCE_WHEN_TERRIFIED, threat)
	if _random.randf() < breath_chance:
		var longest_breath := lerpf(
			LONGEST_BREATH_WHEN_UNEASY, LONGEST_BREATH_WHEN_TERRIFIED, threat
		)
		_time_left = _random.randf_range(SHORTEST_BREATH, longest_breath)

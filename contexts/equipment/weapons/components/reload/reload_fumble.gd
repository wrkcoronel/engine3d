class_name ReloadFumble
extends RefCounted

const SLOWS_FROM_FEAR := 0.08
const MISSES_FROM_FEAR := 0.15
const SLOWEST := 1.2
const MOST_MISSES := 3
const FIRST_MISS_CURVE := 1.5
const ANOTHER_MISS_CHANCE := 0.6
const SHELL_MISS_CHANCE := 0.45
const MISS_SECONDS := 0.55
const SHELL_MISS_SECONDS := 0.45
const STRUCK_NUDGE := Vector3(0.0, 0.009, 0.0)
const STRUCK_SECONDS := 0.05
const TOUCHES_AT := 0.35
const SLIDES_UNTIL := 0.58

var slowness := 1.0
var misses := 0
var missed_shells: Array[bool] = []
var slip_side := 1.0
var starts_at := INF


static func with_magazine(fear: float, random: RandomNumberGenerator) -> ReloadFumble:
	var fumble := _slowed_by(fear, random)
	var panic := _panic(fear)
	var chance := pow(panic, FIRST_MISS_CURVE)
	while fumble.misses < MOST_MISSES and random.randf() < chance:
		fumble.misses += 1
		chance = ANOTHER_MISS_CHANCE * panic
	return fumble


static func with_shells(
	fear: float, shell_count: int, random: RandomNumberGenerator
) -> ReloadFumble:
	var fumble := _slowed_by(fear, random)
	var chance := SHELL_MISS_CHANCE * _panic(fear)
	for shell: int in shell_count:
		fumble.missed_shells.append(random.randf() < chance)
	return fumble


func extra_seconds() -> float:
	return misses * MISS_SECONDS + missed_shells.count(true) * SHELL_MISS_SECONDS


func steps_elapsed(elapsed: float) -> float:
	return elapsed - _seconds_missing(elapsed)


func misses_elapsed(elapsed: float) -> float:
	return _seconds_missing(elapsed) / MISS_SECONDS


static func reach(miss_share: float) -> float:
	var pushing := clampf(miss_share / TOUCHES_AT, 0.0, 1.0)
	var striking := pushing * pushing
	var pulling_back := smoothstep(SLIDES_UNTIL, 1.0, miss_share)
	return striking * (1.0 - pulling_back)


static func slip(miss_share: float) -> float:
	var sliding := smoothstep(TOUCHES_AT, SLIDES_UNTIL, miss_share)
	var straightening := smoothstep(SLIDES_UNTIL, 1.0, miss_share)
	return sliding * (1.0 - straightening)


static func back_off(miss_share: float) -> float:
	var pulling_back := clampf(inverse_lerp(SLIDES_UNTIL, 1.0, miss_share), 0.0, 1.0)
	var distance := sin(PI * pulling_back)
	return distance * distance


static func _slowed_by(fear: float, random: RandomNumberGenerator) -> ReloadFumble:
	var fumble := ReloadFumble.new()
	var slowed := clampf(inverse_lerp(SLOWS_FROM_FEAR, 1.0, fear), 0.0, 1.0)
	fumble.slowness = lerpf(1.0, SLOWEST, slowed)
	if random.randf() < 0.5:
		fumble.slip_side = -1.0
	return fumble


static func _panic(fear: float) -> float:
	return clampf(inverse_lerp(MISSES_FROM_FEAR, 1.0, fear), 0.0, 1.0)


func _seconds_missing(elapsed: float) -> float:
	return clampf(elapsed - starts_at, 0.0, misses * MISS_SECONDS)

class_name HunterGait
extends RefCounted

const IDLE := HunterMotionValues.IDLE
const SLOW := HunterMotionValues.SLOW
const WALK := HunterMotionValues.WALK
const RUN := HunterMotionValues.RUN
const WEIGHT := HunterMotionValues.WEIGHT
const QUAD := HunterMotionValues.QUAD
const START_PHASE := TAU * 0.45
const FASTEST_TURN := 3.0
const SLOWEST_STEP := .9
const STOPPING_STEP := 2.0
const RUN_DROPS_FROM := .35
const RUN_IS_DOWN_AT := .8
const RUSH_DROPS_FROM := .05
const RUSH_IS_DOWN_AT := .3

var facing := 0.0
var time := 0.0
var phase := 0.0
var movement := 0.0
var run := 0.0
var quad := 0.0
var speed := 0.0
var flinch := 0.0
var acceleration_lean := 0.0
var cycle_distance := 0.0
var support := 0.0
var smoothing := 0.0
var turn_rate := 0.0
var foot_in_the_air := false
var is_rushing := false

var _previous_speed := 0.0
var _previous_facing := 0.0


func advance(
	delta: float, new_speed: float, walk_speed: float, run_speed: float, staggered: bool
) -> void:
	time += delta
	speed = new_speed
	smoothing = 1.0 - exp(-9.0 * delta)
	var walk_share := clampf(speed / maxf(walk_speed, .01), 0.0, 1.0)
	var run_start := walk_speed * HunterMotionValues.RUN_STARTS_ABOVE_WALK
	var run_share := clampf((speed - run_start) / maxf(run_speed - run_start, .01), 0.0, 1.0)
	movement = lerpf(movement, walk_share, smoothing)
	run = lerpf(run, run_share, smoothing)
	var acceleration := clampf((speed - _previous_speed) / maxf(delta, .001), -8.0, 8.0)
	_previous_speed = speed
	acceleration_lean = lerpf(acceleration_lean, acceleration, 1.0 - exp(-4.0 * delta))
	var turned := angle_difference(_previous_facing, facing) / maxf(delta, .001)
	_previous_facing = facing
	turn_rate = lerpf(turn_rate, clampf(turned, -FASTEST_TURN, FASTEST_TURN), smoothing)
	flinch = lerpf(flinch, 1.0 if staggered else 0.0, 1.0 - exp(-20.0 * delta))


func advance_stride(delta: float, attacking: bool) -> void:
	var quad_target := _wanted_quad()
	var quad_rate: float = QUAD.blend_rate
	if attacking:
		quad_target = 0.0
		quad_rate = 18.0
	quad = lerpf(quad, quad_target, 1.0 - exp(-quad_rate * delta))
	var upright_cycle := lerpf(lerpf(SLOW.cycle, WALK.cycle, movement), RUN.cycle, run)
	cycle_distance = lerpf(upright_cycle, QUAD.cycle, quad)
	var walk_support := lerpf(SLOW.support, WALK.support, movement)
	var upright_support := lerpf(walk_support, RUN.support, smoothstep(0.0, .6, run))
	support = lerpf(upright_support, QUAD.support, quad)
	phase += maxf(speed, _slowest_step()) * delta * TAU / cycle_distance


func _wanted_quad() -> float:
	if is_rushing:
		return smoothstep(RUSH_DROPS_FROM, RUSH_IS_DOWN_AT, run)
	return smoothstep(RUN_DROPS_FROM, RUN_IS_DOWN_AT, run)


func _slowest_step() -> float:
	var stopping := 1.0 - smoothstep(.1, .8, speed)
	if foot_in_the_air:
		return lerpf(SLOWEST_STEP, STOPPING_STEP, stopping)
	return SLOWEST_STEP if movement > .02 else 0.0


func reset() -> void:
	_previous_facing = facing
	turn_rate = 0.0
	_previous_speed = 0.0
	acceleration_lean = 0.0
	flinch = 0.0
	movement = 0.0
	run = 0.0


func value(key: StringName) -> float:
	return lerpf(WALK[key], RUN[key], run)


func moving(key: StringName) -> float:
	return value(key) * movement


func idle() -> float:
	return 1.0 - movement


func yaw_basis() -> Basis:
	return Basis(Vector3.UP, facing)


func striding() -> float:
	return smoothstep(0.0, .3, movement)


func step_wave(lag: float = 0.0) -> float:
	return cos(phase - lag)


func stance_wave(lag: float = 0.0) -> float:
	return sin(phase - lag)


func weight_wave(delay: float = 0.0) -> float:
	var step_share := fposmod(phase / PI - delay - WEIGHT.lowest, 1.0)
	var rising_share: float = WEIGHT.highest - WEIGHT.lowest
	if step_share < rising_share:
		return -cos(step_share / rising_share * PI)
	var falling_share := 1.0 - rising_share
	return cos((step_share - rising_share) / falling_share * PI)


func hip_bob() -> float:
	var walk_bob: float = weight_wave() * WALK.bob
	var run_bob: float = cos(phase * 2.0 - TAU * support) * RUN.bob
	return lerpf(walk_bob, run_bob, run)


func weight_shift() -> float:
	return sin(time * IDLE.shift_rate)


func pelvis_twist() -> float:
	return step_wave() * value(&"pelvis_twist") * movement

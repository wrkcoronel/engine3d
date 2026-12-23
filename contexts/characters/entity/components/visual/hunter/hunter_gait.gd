class_name HunterGait
extends RefCounted

const IDLE := HunterMotionValues.IDLE
const SLOW := HunterMotionValues.SLOW
const WALK := HunterMotionValues.WALK
const RUN := HunterMotionValues.RUN
const QUAD := HunterMotionValues.QUAD
const START_PHASE := TAU * 0.45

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

var _previous_speed := 0.0


func advance(
	delta: float, new_speed: float, walk_speed: float, run_speed: float, staggered: bool
) -> void:
	time += delta
	speed = new_speed
	smoothing = 1.0 - exp(-9.0 * delta)
	var walk_share := clampf(speed / maxf(walk_speed, .01), 0.0, 1.0)
	var run_share := clampf((speed - walk_speed) / maxf(run_speed - walk_speed, .01), 0.0, 1.0)
	movement = lerpf(movement, walk_share, smoothing)
	run = lerpf(run, run_share, smoothing)
	var acceleration := clampf((speed - _previous_speed) / maxf(delta, .001), -8.0, 8.0)
	_previous_speed = speed
	acceleration_lean = lerpf(acceleration_lean, acceleration, 1.0 - exp(-4.0 * delta))
	flinch = lerpf(flinch, 1.0 if staggered else 0.0, 1.0 - exp(-20.0 * delta))


func advance_stride(delta: float, attacking: bool) -> void:
	var quad_target := smoothstep(.35, .8, run)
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
	var slowest_step := .9 if movement > .02 else 0.0
	phase += maxf(speed, slowest_step) * delta * TAU / cycle_distance


func reset() -> void:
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


func step_wave() -> float:
	return cos(phase)


func stance_wave() -> float:
	return sin(phase)


func weight_shift() -> float:
	return sin(time * IDLE.shift_rate)


func pelvis_twist() -> float:
	return step_wave() * value(&"pelvis_twist") * movement

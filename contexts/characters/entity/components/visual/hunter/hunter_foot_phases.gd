class_name HunterFootPhases
extends RefCounted

const QUAD := HunterMotionValues.QUAD
const EDGE_MARGIN := .05
const BODY_CATCH_UP_RATE := 6.0

var _gait: HunterGait
var _feet: Array[HunterFoot]


func _init(gait: HunterGait, feet: Array[HunterFoot]) -> void:
	_gait = gait
	_feet = feet


func phase_of(index: int) -> float:
	return fposmod(base_phase(index) + _feet[index].phase_offset, 1.0)


func base_phase(index: int) -> float:
	return _gait.phase / TAU + index * .5


func lead_over_other(index: int) -> float:
	var hind_lag: float = QUAD.hind_lag
	return lerpf(.5, hind_lag * -HunterRig.side_sign(index), _gait.quad)


func start_step_early(index: int, from_hip: Vector2, legs_crossed: bool) -> float:
	var foot := _feet[index]
	var phase := phase_of(index)
	var walking_upright := _gait.movement > .3 and _gait.quad < .3
	var both_planted := foot.is_planted() and _feet[1 - index].is_planted()
	var too_far := from_hip.length() > HunterMotionValues.MAX_STANCE_REACH
	var is_next_to_step := phase > phase_of(1 - index)
	var must_step := too_far or (legs_crossed and is_next_to_step)
	if walking_upright and both_planted and must_step and phase < _gait.support:
		foot.phase_offset = foot.phase_offset + _gait.support - phase
		return _gait.support
	return phase


func realign(index: int, phase: float, delta: float) -> void:
	var last_phase := _gait.support - EDGE_MARGIN
	if _feet[1 - index].is_replanting() or phase < EDGE_MARGIN or phase > last_phase:
		return
	var wanted_gap := lead_over_other(index)
	var error := fposmod(phase - phase_of(1 - index) - wanted_gap + .5, 1.0) - .5
	var largest_step := HunterMotionValues.REALIGN_RATE * delta
	var step := clampf(-error, -largest_step, largest_step)
	step = clampf(step, EDGE_MARGIN - phase, last_phase - phase)
	_feet[index].phase_offset += step


func bring_body_into_step(delta: float) -> void:
	var left_offset := wrapf(_feet[HunterRig.LEFT].phase_offset, -.5, .5)
	var difference := _feet[HunterRig.RIGHT].phase_offset - left_offset
	var shared_offset := left_offset + wrapf(difference, -.5, .5) * .5
	var share := (1.0 - exp(-BODY_CATCH_UP_RATE * delta)) * (1.0 - _gait.quad)
	var correction := shared_offset * share
	_gait.phase += correction * TAU
	for foot: HunterFoot in _feet:
		foot.phase_offset -= correction


func offset_after_replant(index: int) -> float:
	var alternated := fposmod(phase_of(1 - index) + lead_over_other(index), 1.0)
	if alternated >= _gait.support - EDGE_MARGIN:
		alternated = 0.0
	return alternated - base_phase(index)

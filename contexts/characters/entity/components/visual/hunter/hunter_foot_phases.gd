class_name HunterFootPhases
extends RefCounted

const QUAD := HunterMotionValues.QUAD
const EDGE_MARGIN := .05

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


func start_step_early(index: int, from_hip: Vector2) -> float:
	var foot := _feet[index]
	var phase := phase_of(index)
	var walking_upright := _gait.movement > .3 and _gait.quad < .3
	var both_planted := foot.is_planted() and _feet[1 - index].is_planted()
	var too_far := from_hip.length() > HunterMotionValues.MAX_STANCE_REACH
	if walking_upright and both_planted and too_far and phase < _gait.support:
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


func offset_after_replant(index: int) -> float:
	var alternated := fposmod(phase_of(1 - index) + lead_over_other(index), 1.0)
	if alternated >= _gait.support - EDGE_MARGIN:
		alternated = 0.0
	return alternated - base_phase(index)

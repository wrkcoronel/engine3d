class_name HunterFootReplant
extends RefCounted

const DURATION := .26
const LIFT := .18

var _gait: HunterGait
var _feet: Array[HunterFoot]
var _phases: HunterFootPhases


func _init(gait: HunterGait, feet: Array[HunterFoot], phases: HunterFootPhases) -> void:
	_gait = gait
	_feet = feet
	_phases = phases


func start_if_needed(
	index: int, ankle_position: Vector3, home: Vector3, turn: float, from_hip: Vector2
) -> void:
	var foot := _feet[index]
	if foot.is_replanting() or not _feet[1 - index].is_planted():
		return
	if _gait.speed >= HunterMotionValues.REPLANT_MAX_SPEED:
		return
	var turn_limit := .25 if _gait.speed < .5 else .75
	var stretched := turn > .3 and not foot.swinging and from_hip.length() > .9
	if turn <= turn_limit and not stretched:
		return
	foot.replant = 0.0
	foot.from = ankle_position
	foot.to = home
	foot.swinging = true


func advance(index: int, home: Vector3, delta: float) -> void:
	var foot := _feet[index]
	foot.replant += delta / DURATION
	var progress := minf(foot.replant, 1.0)
	foot.to = foot.to.lerp(home, 1.0 - exp(-12.0 * delta))
	var lift := Vector3.UP * sin(progress * PI) * LIFT
	foot.target = foot.from.lerp(foot.to, smoothstep(0.0, 1.0, progress)) + lift
	foot.turn_toward(_gait.facing, 15.0, delta)
	foot.pitch = 0.0
	if progress < 1.0:
		return
	foot.anchor = foot.to
	foot.swinging = false
	foot.replant = HunterFoot.NOT_REPLANTING
	foot.phase_offset = _phases.offset_after_replant(index)

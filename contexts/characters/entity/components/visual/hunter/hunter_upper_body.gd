class_name HunterUpperBody
extends RefCounted

const IDLE := HunterMotionValues.IDLE
const BODY := HunterMotionValues.BODY
const QUAD := HunterMotionValues.QUAD
const WEIGHT := HunterMotionValues.WEIGHT

var _rig: HunterRig
var _gait: HunterGait


func _init(rig: HunterRig, gait: HunterGait) -> void:
	_rig = rig
	_gait = gait


func update(strike: HunterStrikePose, striking_arm: int) -> void:
	var chest := _chest_basis(strike)
	_rig.place_chest(chest)
	for index: int in _rig.arms.size():
		_swing_arm(index, chest, strike, index == striking_arm)


func _chest_basis(strike: HunterStrikePose) -> Basis:
	var idle := _gait.idle()
	var breath: float = sin(_gait.time * IDLE.breath_rate) * IDLE.breath * idle
	var spine: float = QUAD.pitch + sin(_gait.phase) * QUAD.spine_flex
	var recoil: float = BODY.flinch_pitch * _gait.flinch
	var hunch: float = BODY.hunch + IDLE.hunch * idle + _gait.moving(&"hunch")
	var dip := _gait.weight_wave(WEIGHT.chest_delay) * _gait.moving(&"chest_dip")
	var pitch: float = breath + recoil + strike.pitch + dip - hunch - spine * _gait.quad
	var lag := _gait.value(&"chest_lag")
	var chest_twist := _gait.step_wave(lag) * _gait.moving(&"chest_twist")
	var yaw := _gait.pelvis_twist() + chest_twist + strike.yaw * .75
	var chest_roll := _gait.stance_wave(lag) * _gait.moving(&"chest_roll")
	var roll: float = chest_roll - _gait.weight_shift() * IDLE.shift_roll * idle + strike.roll
	return Basis.from_euler(Vector3(pitch, yaw, roll))


func _swing_arm(index: int, chest: Basis, strike: HunterStrikePose, is_striking: bool) -> void:
	var side := HunterRig.side_sign(index)
	var movement := _gait.movement
	var forward := side * _gait.step_wave(_gait.value(&"arm_lag")) * _arm_share(index)
	var forearm := side * _gait.step_wave(_gait.value(&"forearm_lag")) * _arm_share(index)
	var swing := (_gait.value(&"arm_center") + _gait.value(&"arm_swing") * forward) * movement
	swing += sin(_gait.time * IDLE.breath_rate + side) * IDLE.arm_sway * _gait.idle()
	var elbow_swing := _gait.value(&"elbow_swing") * forearm
	var elbow: float = BODY.elbow_rest + (_gait.value(&"elbow_bend") + elbow_swing) * movement
	var spread: float = side * (BODY.arm_rest_spread - BODY.arm_cross * forward * movement)
	if is_striking:
		swing = lerpf(swing, strike.arm, strike.weight)
		elbow = lerpf(elbow, strike.elbow, strike.weight)
		spread = lerpf(spread, strike.spread * side, strike.weight)
	else:
		swing = lerpf(swing, strike.off_arm, strike.weight)
		elbow = lerpf(elbow, strike.off_elbow, strike.weight)
	_rig.arms[index].basis = chest * Basis.from_euler(Vector3(swing, 0.0, spread))
	_rig.elbows[index].rotation = Vector3(elbow, 0.0, 0.0)


func _arm_share(index: int) -> float:
	if index == HunterRig.RIGHT:
		return _gait.value(&"right_arm_share")
	return 1.0

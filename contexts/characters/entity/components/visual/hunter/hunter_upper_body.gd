class_name HunterUpperBody
extends RefCounted

const IDLE := HunterMotionValues.IDLE
const WALK := HunterMotionValues.WALK
const RUN := HunterMotionValues.RUN
const BODY := HunterMotionValues.BODY
const QUAD := HunterMotionValues.QUAD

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
	var pitch: float = (
		breath + recoil + strike.pitch - BODY.hunch - IDLE.hunch * idle - spine * _gait.quad
	)
	var chest_twist := _gait.step_wave() * _gait.value(&"chest_twist") * _gait.movement
	var yaw := _gait.pelvis_twist() + chest_twist + strike.yaw * .75
	var chest_roll := _gait.stance_wave() * _gait.value(&"chest_roll") * _gait.movement
	var roll: float = chest_roll - _gait.weight_shift() * IDLE.shift_roll * idle + strike.roll
	return Basis.from_euler(Vector3(pitch, yaw, roll))


func _swing_arm(index: int, chest: Basis, strike: HunterStrikePose, is_striking: bool) -> void:
	var side := HunterRig.side_sign(index)
	var movement := _gait.movement
	var forward := side * cos(_gait.phase - .35)
	var forearm := side * cos(_gait.phase - .9)
	var swing := (_gait.value(&"arm_center") + _gait.value(&"arm_swing") * forward) * movement
	swing += sin(_gait.time * IDLE.breath_rate + side) * IDLE.arm_sway * _gait.idle()
	var walk_elbow: float = WALK.elbow_swing * maxf(forearm, -.2)
	var elbow_swing := lerpf(walk_elbow, RUN.elbow_swing * forearm, _gait.run)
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
	_rig.elbows[index].rotation.x = elbow

class_name HunterStrikePose
extends RefCounted

const ATTACK := HunterMotionValues.ATTACK
const OVERHEAD := HunterMotionValues.OVERHEAD
const SHORTEST_WINDUP := .12
const FOLLOW_THROUGH := .14

var weight := 0.0
var arm := 0.0
var elbow := 0.0
var spread := 0.0
var off_arm := 0.0
var off_elbow := 0.0
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var drop := 0.0

var _moment := 0.0
var _cocked := 0.0
var _contact := 0.0
var _through := 0.0
var _finish := 0.0


static func at_rest() -> HunterStrikePose:
	return HunterStrikePose.new()


static func leaning(
	chest_pitch: float, chest_yaw: float, chest_roll: float, hip_drop: float
) -> HunterStrikePose:
	var pose := HunterStrikePose.new()
	pose.pitch = chest_pitch
	pose.yaw = chest_yaw
	pose.roll = chest_roll
	pose.drop = hip_drop
	return pose


static func sweep(attack_time: float, windup: float, mirrored: bool) -> HunterStrikePose:
	var pose := HunterStrikePose.new()
	pose._read(attack_time, windup, ATTACK)
	if mirrored:
		pose.yaw = -pose.yaw
		pose.roll = -pose.roll
	return pose


static func overhead(attack_time: float, windup: float) -> HunterStrikePose:
	var pose := HunterStrikePose.new()
	pose._read(attack_time, windup, OVERHEAD)
	return pose


func _read(attack_time: float, windup: float, channels: Dictionary) -> void:
	_moment = attack_time
	_cocked = maxf(windup, SHORTEST_WINDUP) - ATTACK.cocked_lead
	_contact = windup
	_through = windup + FOLLOW_THROUGH
	_finish = _through + ATTACK.recover_time
	weight = _keyed([0.0, 0.0, _cocked * .5, 1.0, _through + .15, 1.0, _finish, 0.0])
	arm = _channel(channels["arm"])
	elbow = _channel(channels["elbow"])
	spread = _channel(channels["spread"])
	off_arm = _channel(channels["off_arm"])
	off_elbow = _channel(channels["off_elbow"])
	yaw = _channel(channels["yaw"])
	pitch = _channel(channels["pitch"])
	roll = _channel(channels["roll"])
	drop = _channel(channels["drop"])


func _channel(values: Array) -> float:
	var start: float = values[0]
	var cocked: float = values[1]
	var strike: float = values[2]
	var recovered: float = values[3]
	return _keyed(
		[
			0.0,
			start,
			_cocked,
			cocked,
			_contact,
			strike,
			_through,
			strike,
			_finish,
			recovered,
		]
	)


func _keyed(keys: Array[float]) -> float:
	for index: int in range(2, keys.size(), 2):
		if _moment < keys[index]:
			var share := smoothstep(keys[index - 2], keys[index], _moment)
			return lerpf(keys[index - 1], keys[index + 1], share)
	return keys[-1]

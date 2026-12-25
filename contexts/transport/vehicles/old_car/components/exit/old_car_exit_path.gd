class_name OldCarExitPath
extends RefCounted

const LOOK_AT_DOOR_SECONDS := 0.55
const DOOR_START := 0.5
const DOOR_END := 1.6
const LEAVE_SEAT_START := 1.25
const DOORWAY_MOMENT := 2.25
const STANDING_MOMENT := 3.7
const WATCH_START := 3.2
const EYES_ON_ENGINE_MOMENT := 4.9
const WATCH_END := 8.2
const DOORWAY := Vector3(-0.84, 1.1, 0.24)
const YAW_TO_DOOR := deg_to_rad(50.0)
const PITCH_TO_DOOR := deg_to_rad(-24.0)
const YAW_IN_DOORWAY := deg_to_rad(58.0)
const PITCH_IN_DOORWAY := deg_to_rad(-16.0)
const ENGINE := Vector3(0.0, 0.95, -1.6)
const SMOKE_ABOVE := Vector3(0.0, 1.9, -1.7)

var watches_engine := false

var _seat := Transform3D.IDENTITY
var _standing := Transform3D.IDENTITY


func _init(seat: Transform3D, standing: Transform3D, is_watching: bool) -> void:
	_seat = seat
	_standing = standing
	watches_engine = is_watching


func seconds() -> float:
	if watches_engine:
		return WATCH_END
	return STANDING_MOMENT


func door_share_at(moment: float) -> float:
	return smoothstep(DOOR_START, DOOR_END, moment)


func head_at(moment: float) -> Transform3D:
	var turn := _turn_at(moment)
	return Transform3D(Basis(turn), _place_at(moment))


func _place_at(moment: float) -> Vector3:
	if moment < DOORWAY_MOMENT:
		var leaving := smoothstep(LEAVE_SEAT_START, DOORWAY_MOMENT, moment)
		return _seat.origin.lerp(DOORWAY, leaving)
	var rising := smoothstep(DOORWAY_MOMENT, STANDING_MOMENT, moment)
	return DOORWAY.lerp(_standing.origin, rising)


func _turn_at(moment: float) -> Quaternion:
	var seated := _seat.basis.get_rotation_quaternion()
	var to_door := _looking(YAW_TO_DOOR, PITCH_TO_DOOR)
	var in_doorway := _looking(YAW_IN_DOORWAY, PITCH_IN_DOORWAY)
	var standing := _standing.basis.get_rotation_quaternion()
	var turn := seated.slerp(to_door, smoothstep(0.0, LOOK_AT_DOOR_SECONDS, moment))
	turn = turn.slerp(in_doorway, smoothstep(LEAVE_SEAT_START, DOORWAY_MOMENT, moment))
	turn = turn.slerp(standing, smoothstep(DOORWAY_MOMENT, STANDING_MOMENT, moment))
	if not watches_engine:
		return turn
	var to_engine := _looking_at_engine(moment)
	return turn.slerp(to_engine, smoothstep(WATCH_START, EYES_ON_ENGINE_MOMENT, moment))


func _looking_at_engine(moment: float) -> Quaternion:
	var rising := smoothstep(EYES_ON_ENGINE_MOMENT, WATCH_END, moment)
	var target := ENGINE.lerp(SMOKE_ABOVE, rising)
	var direction := target - _standing.origin
	return Basis.looking_at(direction).get_rotation_quaternion()


func _looking(yaw: float, pitch: float) -> Quaternion:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0)).get_rotation_quaternion()

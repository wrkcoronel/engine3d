class_name PlayerCaptivity
extends RefCounted

signal thrown(velocity: Vector3)
signal landed

enum State { FREE, HELD, FLYING, DOWN, RISING }
enum Throw { FORWARD, BACKWARD, LEFT, RIGHT }
enum Landing { FACE_DOWN, FACE_UP, LEFT_SIDE, RIGHT_SIDE }

const FALL_GRAVITY := 12.5
const GROUND_FRICTION := 11.0
const NO_THROW := -1
const LANDING_OF_THROW := {
	Throw.FORWARD: Landing.FACE_DOWN,
	Throw.BACKWARD: Landing.FACE_UP,
	Throw.LEFT: Landing.LEFT_SIDE,
	Throw.RIGHT: Landing.RIGHT_SIDE,
}
const LANDING_AFTER_OBSTACLE := {
	Landing.FACE_DOWN: Landing.FACE_UP,
	Landing.FACE_UP: Landing.FACE_DOWN,
	Landing.LEFT_SIDE: Landing.FACE_DOWN,
	Landing.RIGHT_SIDE: Landing.FACE_UP,
}
const ROLL_SHARE_OF_LANDING := {
	Landing.FACE_DOWN: 0.0,
	Landing.FACE_UP: 0.5,
	Landing.LEFT_SIDE: 0.4,
	Landing.RIGHT_SIDE: 0.4,
}

var state := State.FREE
var progress := 0.0
var grip_point := Vector3.ZERO
var grip_wrist := Vector3.ZERO
var grip_elbow := Vector3.ZERO
var eyes_point := Vector3.ZERO
var look_point := Vector3.ZERO
var struggle := 0.0
var tilt := 0.0
var throw_velocity := Vector3.ZERO
var throw_style := Throw.BACKWARD
var landing := Landing.FACE_UP
var roll_share := 0.5
var forced_throw := NO_THROW

var _last_throw := NO_THROW


func is_active() -> bool:
	return state != State.FREE


func is_held() -> bool:
	return state == State.HELD


func possible_throws() -> Array[Throw]:
	var possible: Array[Throw] = []
	if forced_throw != NO_THROW:
		possible.append(forced_throw as Throw)
		return possible
	for candidate: Throw in Throw.values():
		if candidate != _last_throw:
			possible.append(candidate)
	possible.shuffle()
	return possible


func plan_throw(style: Throw) -> void:
	throw_style = style
	_last_throw = style
	_fall_as(LANDING_OF_THROW[style] as Landing)


func hold(eyes: Vector3, look_at_point: Vector3, struggle_amount: float) -> void:
	if not is_held():
		_enter(State.HELD)
	eyes_point = eyes
	look_point = look_at_point
	struggle = struggle_amount


func throw_away(velocity: Vector3) -> void:
	_enter(State.FLYING)
	throw_velocity = velocity
	thrown.emit(velocity)


func hit_an_obstacle() -> void:
	_fall_as(LANDING_AFTER_OBSTACLE[landing] as Landing)


func hit_the_ground() -> void:
	_enter(State.DOWN)
	landed.emit()


func start_rising() -> void:
	_enter(State.RISING)


func release() -> void:
	_enter(State.FREE)


func _fall_as(chosen: Landing) -> void:
	landing = chosen
	roll_share = ROLL_SHARE_OF_LANDING[chosen]


func _enter(next_state: State) -> void:
	state = next_state
	progress = 0.0
	tilt = 0.0
	grip_wrist = Vector3.ZERO
	grip_elbow = Vector3.ZERO

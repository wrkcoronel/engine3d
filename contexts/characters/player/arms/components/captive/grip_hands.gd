class_name GripHands
extends RefCounted

const ALONG_FOREARM: Array[float] = [0.255, 0.135]
const FOREARM_RADIUS: Array[float] = [0.034, 0.031]
const OUTWARD_FROM_ARM: Array[Vector3] = [Vector3(-0.65, 0.75, 0.3), Vector3(0.45, 0.85, 0.35)]
const ELBOW: Array[Vector3] = [Vector3(-0.9, -0.45, 0.0), Vector3(0.6, -0.9, 0.0)]
const SEARCH_PLACE := Vector3(0.17, -0.17, -0.34)
const SEARCH_FINGERS := Vector3(-0.45, 0.25, -0.8)
const SEARCH_BACK := Vector3(0.75, 0.5, 0.35)
const GRIP_FINGER_BEND := Vector3(46.0, 62.0, 40.0)
const GRIP_THUMB_BEND := Vector3(4.0, 26.0, 34.0)
const GRIP_THUMB_ACROSS := 38.0
const SQUEEZE := 0.12
const DIAGONAL_GRIP := 0.42
const HANDS_UP_SECONDS := 0.26
const SLIP_AROUND_ARM_SPEED := 1.2
const CLOSE_SECONDS := 0.24
const LOSE_STRAIN := 1.0
const RETRY_STRAIN := 0.93
const CLOSEST_WRIST := 0.17
const TREMBLE_DISTANCE := 0.0035
const PULL_DISTANCE := 0.012

var _closed: Array[float] = [0.0, 0.0]
var _is_holding: Array[bool] = [false, false]
var _held_back: Array[Vector3] = [Vector3.UP, Vector3.UP]
var _finger_side: Array[float] = [1.0, 1.0]
var _last_held: Array[HandPose] = [HandPose.new(), HandPose.new()]


func let_go() -> void:
	_closed.fill(0.0)
	_is_holding.fill(false)


func closed_share(side: int) -> float:
	return _closed[side]


func pose(side: int, context: HandPoseContext, clock: float) -> HandPose:
	var searching := _searching(side, clock).moved_by(context.view)
	var captivity := context.rig.captivity
	if captivity.grip_wrist == Vector3.ZERO or captivity.grip_elbow == Vector3.ZERO:
		_close(side, false, context.delta)
		return _holding_or_searching(side, searching, context)
	var wrist := captivity.grip_wrist
	var elbow := captivity.grip_elbow
	var gripping := _gripping(side, wrist, elbow, context, clock)
	_close(side, _can_hold(side, gripping, context, clock), context.delta)
	if _is_holding[side]:
		_last_held[side] = gripping.moved_by(context.view.affine_inverse())
	return _holding_or_searching(side, searching, context)


func _holding_or_searching(side: int, searching: HandPose, context: HandPoseContext) -> HandPose:
	var held := _last_held[side].moved_by(context.view)
	return searching.blended_with(held, smoothstep(0.0, 1.0, _closed[side]))


func _close(side: int, can_hold: bool, delta: float) -> void:
	_is_holding[side] = can_hold
	var wanted := 0.0
	if can_hold:
		wanted = 1.0
	_closed[side] = move_toward(_closed[side], wanted, delta / CLOSE_SECONDS)


func _can_hold(side: int, gripping: HandPose, context: HandPoseContext, clock: float) -> bool:
	var is_still_letting_go := not _is_holding[side] and _closed[side] > 0.0
	if is_still_letting_go or clock < HANDS_UP_SECONDS:
		return false
	var shoulder := context.shoulder(side)
	if shoulder.distance_to(ArmReach.wrist_of(gripping.palm)) < CLOSEST_WRIST:
		return false
	var limit := RETRY_STRAIN
	if _is_holding[side]:
		limit = LOSE_STRAIN
	return ArmReach.strain(shoulder, gripping.palm) < limit


func _gripping(
	side: int, wrist: Vector3, elbow: Vector3, context: HandPoseContext, clock: float
) -> HandPose:
	var along := wrist.direction_to(elbow)
	var struggle := context.rig.captivity.struggle
	var middle := wrist + along * (ALONG_FOREARM[side] + _pull(side, clock) * struggle)
	var back := _back_stuck_to_arm(side, along, context)
	if not _is_holding[side]:
		var away_from_shoulder := middle - context.shoulder(side)
		_finger_side[side] = 1.0
		if back.cross(along).dot(away_from_shoulder) < 0.0:
			_finger_side[side] = -1.0
	var toward_fingers := back.cross(along) * _finger_side[side]
	toward_fingers += along * DIAGONAL_GRIP
	var place := middle + back * FOREARM_RADIUS[side]
	place += context.view.basis * _tremble(side, clock) * struggle
	var orientation := HandPose.palm_facing(toward_fingers, back)
	var elbow_direction := context.view.basis * _straining_elbow(side, clock, struggle)
	return HandPose.create(place, orientation, elbow_direction, _squeezing(clock, struggle))


func _back_stuck_to_arm(side: int, along: Vector3, context: HandPoseContext) -> Vector3:
	var wanted := (context.view.basis * OUTWARD_FROM_ARM[side]).slide(along).normalized()
	if not _is_holding[side]:
		_held_back[side] = wanted
		return wanted
	var stuck := _held_back[side].slide(along).normalized()
	var missing_turn := stuck.signed_angle_to(wanted, along)
	var widest_turn := SLIP_AROUND_ARM_SPEED * context.delta
	var turn := clampf(missing_turn, -widest_turn, widest_turn)
	_held_back[side] = stuck.rotated(along, turn)
	return _held_back[side]


func _squeezing(clock: float, struggle: float) -> FingerPose:
	var tightness := 1.0 + SQUEEZE * struggle * sin(clock * 9.0)
	var fingers := FingerPose.new()
	fingers.with_all_fingers(GRIP_FINGER_BEND * tightness)
	fingers.with_finger(FingerPose.Finger.PINKY, GRIP_FINGER_BEND * tightness * 1.12)
	fingers.with_finger(FingerPose.Finger.THUMB, GRIP_THUMB_BEND * tightness)
	fingers.thumb_across = GRIP_THUMB_ACROSS
	return fingers


func _pull(side: int, clock: float) -> float:
	return sin(clock * 5.3 + side * 2.1) * PULL_DISTANCE


func _tremble(side: int, clock: float) -> Vector3:
	var fast := Vector3(sin(clock * 47.0 + side), sin(clock * 61.0), sin(clock * 39.0 + side * 2.0))
	return fast * TREMBLE_DISTANCE


func _straining_elbow(side: int, clock: float, struggle: float) -> Vector3:
	var swing := sin(clock * 4.1 + side * 1.7) * 0.25 * struggle
	return ELBOW[side] + Vector3(0.0, swing, swing * 0.6)


func _searching(side: int, clock: float) -> HandPose:
	var place := ArmSide.mirrored(SEARCH_PLACE, side)
	place += Vector3(sin(clock * 7.0 + side), sin(clock * 9.0), sin(clock * 6.0)) * 0.018
	var toward_fingers := ArmSide.mirrored(SEARCH_FINGERS, side)
	var back := ArmSide.mirrored(SEARCH_BACK, side)
	var orientation := HandPose.palm_facing(toward_fingers, back)
	return HandPose.create(place, orientation, ELBOW[side], FingerPose.curled(0.22, 9.0))

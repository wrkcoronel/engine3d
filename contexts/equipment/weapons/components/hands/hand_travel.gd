class_name HandTravel
extends RefCounted

const ARRIVED := 1.0

var contact := ""
var turn_through := ""

var _departure := HeldHand.new()
var _last := HeldHand.new()
var _clock := 0.0
var _seconds := 0.0
var _detour := Vector3.ZERO


func jump_to(next_contact: String) -> void:
	contact = next_contact
	_seconds = 0.0
	_clock = 0.0


func go_to(choice: HandChoice) -> void:
	if contact == choice.contact:
		return
	contact = choice.contact
	turn_through = choice.turn_through
	_departure = _last
	_seconds = choice.seconds
	_detour = choice.detour
	_clock = 0.0


func has_arrived() -> bool:
	return _clock >= _seconds


func is_turning_through() -> bool:
	return turn_through != "" and not has_arrived()


func follow(
	target: HeldHand, frame: Transform3D, delta: float, middle_turn := Basis.IDENTITY
) -> HeldHand:
	_clock += delta
	var hand := target
	if not has_arrived():
		var share := smoothstep(0.0, _seconds, _clock)
		var departure := _departure.moved_by(frame)
		hand = departure.blended_with(target, share)
		if turn_through != "":
			hand.palm.basis = _turned(departure.palm.basis, middle_turn, target.palm.basis, share)
		hand.palm.origin += frame.basis * _detour * sin(PI * share)
	_last = hand.moved_by(frame.affine_inverse())
	return hand


static func _turned(first: Basis, middle: Basis, last: Basis, share: float) -> Basis:
	var middle_turn := middle.get_rotation_quaternion()
	var leaving := first.get_rotation_quaternion().slerp(middle_turn, share)
	var arriving := middle_turn.slerp(last.get_rotation_quaternion(), share)
	return Basis(leaving.slerp(arriving, share))

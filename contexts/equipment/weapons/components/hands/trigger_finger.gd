class_name TriggerFinger
extends RefCounted

const INDEX := 1
const SPEED := 14.0
const AIMING_FROM := 0.4
const STAYS_AFTER_SHOT := 0.35

var amount := 0.0

var _known_shots := 0
var _stay_left := 0.0


func update(delta: float, shots_fired: int, is_pressing: bool, aim_amount: float) -> void:
	_stay_left = maxf(0.0, _stay_left - delta)
	if shots_fired != _known_shots:
		_known_shots = shots_fired
		_stay_left = STAYS_AFTER_SHOT
		amount = 1.0
	var target := 0.0
	if is_pressing or _stay_left > 0.0 or aim_amount > AIMING_FROM:
		target = 1.0
	amount = move_toward(amount, target, delta * SPEED)


func bend(hand: HeldHand, grips: WeaponGrips) -> void:
	var on_trigger := grips.grip(WeaponGrips.TRIGGER).finger_bends[INDEX]
	var bends := hand.finger_bends.duplicate()
	bends[INDEX] = bends[INDEX].lerp(on_trigger, smoothstep(0.0, 1.0, amount))
	hand.finger_bends = bends

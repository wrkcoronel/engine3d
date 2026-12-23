class_name FlashlightBattery
extends RefCounted

const FULL_CHARGE := 100.0
const RESERVE_CHARGE := 5.0
const LOW_CHARGE := 25.0
const DRAIN_PER_SECOND := 0.25
const DIP_CHANCE := 0.12
const DIP_BRIGHTNESS := 0.25
const DIP_STEPS_PER_SECOND := 10.0
const ROLL_RANGE := 10007

var charge := FULL_CHARGE

var _elapsed := 0.0


func drain(seconds: float) -> void:
	_elapsed += seconds
	charge = maxf(RESERVE_CHARGE, charge - DRAIN_PER_SECOND * seconds)


func is_low() -> bool:
	return charge < LOW_CHARGE


func brightness() -> float:
	if not is_low():
		return 1.0
	var step := floori(_elapsed * DIP_STEPS_PER_SECOND)
	var roll := posmod(hash(step), ROLL_RANGE)
	if float(roll) / float(ROLL_RANGE) < DIP_CHANCE:
		return DIP_BRIGHTNESS
	return 1.0

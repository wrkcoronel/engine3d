class_name RightHandChoice
extends RefCounted

const AROUND_THE_RIGHT := Vector3(0.02, 0.0, 0.0)
const TO_BOLT_SECONDS := 0.13
const BACK_SECONDS := 0.2
const BOLT_CLOSED_AT := 0.2
const LEAVES_HANDLE_AT := 0.7
const RACK_DONE_AT := 0.97


static func of(
	grips: WeaponGrips,
	check: AmmoCheck,
	reloader: GunReloader,
	state: GunActionState,
	by_hand: bool
) -> HandChoice:
	if grips.has(WeaponGrips.BOLT) and _works_bolt(check, reloader, state, by_hand):
		return HandChoice.create(WeaponGrips.BOLT, TO_BOLT_SECONDS, AROUND_THE_RIGHT)
	return HandChoice.create(WeaponGrips.HANDLE, BACK_SECONDS, AROUND_THE_RIGHT)


static func _works_bolt(
	check: AmmoCheck, reloader: GunReloader, state: GunActionState, by_hand: bool
) -> bool:
	if reloader.reloading:
		if not reloader.started_empty or reloader.steps_progress() < LEAVES_HANDLE_AT:
			return false
		return reloader.rack_share() < RACK_DONE_AT
	if by_hand and state.is_cycling():
		return true
	var opens_bolt := by_hand or check.checking_chamber
	return opens_bolt and (check.active or check.amount > BOLT_CLOSED_AT)

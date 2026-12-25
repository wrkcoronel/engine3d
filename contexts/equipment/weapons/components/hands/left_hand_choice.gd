class_name LeftHandChoice
extends RefCounted

const AROUND_THE_LEFT := Vector3(-0.045, 0.0, 0.0)
const BELOW := Vector3(-0.015, -0.03, 0.0)
const BACK_SECONDS := 0.24
const CHECK_MAGAZINE_SECONDS := 0.09
const CHECK_SLIDE_SECONDS := 0.17
const SHELL_SECONDS := 0.26
const TURNED_GUN_SECONDS := 0.2
const PUMP_SECONDS := 0.26
const RACK_SLIDE_SECONDS := 0.12
const MAGAZINE_RETURNED_AT := 0.03
const SLIDE_CLOSED_AT := 0.8
const SLIDE_LET_GO_SHARE := 0.55


static func of(
	grips: WeaponGrips, check: AmmoCheck, check_marker: Marker3D, reloader: GunReloader
) -> HandChoice:
	if reloader.reloading:
		return _reloading(grips, reloader)
	if reloader.is_busy() and reloader.swap().has_thrown_the_old_one():
		return HandChoice.create(WeaponGrips.MAGAZINE, CHECK_MAGAZINE_SECONDS)
	if AmmoCheckPose.holds_magazine(check_marker) and _checks(check, MAGAZINE_RETURNED_AT):
		return HandChoice.create(WeaponGrips.MAGAZINE, CHECK_MAGAZINE_SECONDS, BELOW)
	var works_slide := check.checking_chamber and grips.has(WeaponGrips.SLIDE)
	if works_slide and _checks(check, SLIDE_CLOSED_AT):
		return HandChoice.create(WeaponGrips.SLIDE, CHECK_SLIDE_SECONDS, AROUND_THE_LEFT)
	var sees_gun_turned := not check.checking_chamber and grips.has(WeaponGrips.SUPPORT_GUN_TURNED)
	if sees_gun_turned and check.active:
		return HandChoice.create(WeaponGrips.SUPPORT_GUN_TURNED, TURNED_GUN_SECONDS, BELOW)
	return HandChoice.create(WeaponGrips.SUPPORT, BACK_SECONDS, AROUND_THE_LEFT)


static func _checks(check: AmmoCheck, finished_at: float) -> bool:
	return check.active or check.amount > finished_at


static func _reloading(grips: WeaponGrips, reloader: GunReloader) -> HandChoice:
	if not reloader.is_closing():
		if reloader.loads_shells:
			return HandChoice.create(WeaponGrips.SHELL, SHELL_SECONDS, BELOW)
		var handling := reloader.swap().handling
		if reloader.steps_progress() < handling.hand_leaves_at:
			return HandChoice.create(WeaponGrips.SUPPORT, BACK_SECONDS)
		var seconds := reloader.steps_duration() * handling.hand_travel_share
		return HandChoice.create(WeaponGrips.MAGAZINE, seconds, BELOW)
	if reloader.loads_shells:
		return HandChoice.create(WeaponGrips.SUPPORT, PUMP_SECONDS, BELOW)
	var share := reloader.rack_share()
	var releases_slide := share > 0.0 and share < SLIDE_LET_GO_SHARE
	if releases_slide and grips.has(WeaponGrips.SLIDE):
		return _from_magazine_to_slide()
	return HandChoice.create(WeaponGrips.SUPPORT, BACK_SECONDS, AROUND_THE_LEFT)


static func _from_magazine_to_slide() -> HandChoice:
	var choice := HandChoice.create(WeaponGrips.SLIDE, RACK_SLIDE_SECONDS, AROUND_THE_LEFT)
	choice.turn_through = WeaponGrips.SUPPORT
	return choice

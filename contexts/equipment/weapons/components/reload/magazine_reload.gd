class_name MagazineReload
extends RefCounted

const MAGAZINE_DROP := Vector3(0.0, -0.15, 0.0)
const CLEAR_OF_WELL := 0.03
const HAND_ON_MAGAZINE_SHARE := 0.2
const RAISE_SHARE := 0.2
const PULL_SHARE := 0.2
const WAIT_SHARE := 0.15
const PUSH_SHARE := 0.25
const LOWER_SHARE := 0.2
const EMPTY_WAIT_SHARE := 0.12
const EMPTY_PUSH_SHARE := 0.22
const TURN_TO_RACK_SHARE := 0.08
const RACK_SHARE := 0.1
const EMPTY_LOWER_SHARE := 0.08


static func closing_share(racks_at_the_end: bool) -> float:
	if racks_at_the_end:
		return TURN_TO_RACK_SHARE + RACK_SHARE + EMPTY_LOWER_SHARE
	return LOWER_SHARE


static func add_steps(
	tween: Tween, pose: GunReloadPose, duration: float, racks_at_the_end: bool
) -> void:
	tween.tween_property(pose, "raised", 1.0, duration * RAISE_SHARE)
	if racks_at_the_end:
		_add_empty_ending(tween, pose, duration)
		return
	_add_swap(tween, pose, duration * WAIT_SHARE, duration * PUSH_SHARE, duration * PULL_SHARE)
	tween.tween_property(pose, "raised", 0.0, duration * LOWER_SHARE)


static func _add_empty_ending(tween: Tween, pose: GunReloadPose, duration: float) -> void:
	var wait_time := duration * EMPTY_WAIT_SHARE
	var push_time := duration * EMPTY_PUSH_SHARE
	_add_swap(tween, pose, wait_time, push_time, duration * PULL_SHARE)
	tween.tween_property(pose, "racking", 1.0, duration * TURN_TO_RACK_SHARE)
	tween.tween_interval(duration * RACK_SHARE)
	tween.tween_property(pose, "racking", 0.0, duration * EMPTY_LOWER_SHARE)
	tween.parallel().tween_property(pose, "raised", 0.0, duration * EMPTY_LOWER_SHARE)


static func _add_swap(
	tween: Tween, pose: GunReloadPose, wait_time: float, push_time: float, pull_time: float
) -> void:
	var half_wait := wait_time * 0.5
	tween.tween_property(pose, "magazine_drop", MAGAZINE_DROP, pull_time)
	tween.tween_interval(half_wait)
	tween.tween_callback(pose.swap_magazine)
	tween.tween_interval(half_wait)
	tween.tween_property(pose, "magazine_drop", Vector3.ZERO, push_time)

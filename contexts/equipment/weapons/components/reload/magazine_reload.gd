class_name MagazineReload
extends RefCounted

const RAISE_SHARE := 0.2
const SEATED_SHARE := MagazineHandling.SEATED_AT
const SEATING_NUDGE_SHARE := 0.03
const SEATING_NUDGE := Vector3(0.0, 0.012, 0.0)
const SETTLE_SHARE := 0.045
const TURN_TO_RACK_SHARE := 0.075
const RACK_SHARE := 0.1
const EMPTY_LOWER_SHARE := 0.07

var _tween: Tween
var _pose: GunReloadPose
var _duration := 0.0


func _init(tween: Tween, pose: GunReloadPose, duration: float) -> void:
	_tween = tween
	_pose = pose
	_duration = duration


static func closing_share(racks_at_the_end: bool) -> float:
	if racks_at_the_end:
		return 1.0 - SEATED_SHARE
	return 1.0 - SEATED_SHARE - SETTLE_SHARE


func add_swap(well_reached_at: float, add_misses: Callable) -> void:
	var waiting_share := SEATED_SHARE - SEATING_NUDGE_SHARE - well_reached_at
	_tween.tween_property(_pose, "raised", 1.0, _duration * RAISE_SHARE)
	_tween.tween_interval(_duration * (well_reached_at - RAISE_SHARE))
	add_misses.call(_tween)
	_tween.tween_interval(_duration * waiting_share)
	_tween.tween_property(_pose, "offset", SEATING_NUDGE, _duration * SEATING_NUDGE_SHARE)


func add_lowering(on_seated: Callable, on_settled: Callable) -> void:
	_tween.tween_callback(on_seated)
	_tween.tween_property(_pose, "offset", Vector3.ZERO, _duration * SETTLE_SHARE)
	_tween.tween_callback(on_settled)
	_tween.tween_property(_pose, "raised", 0.0, _duration * closing_share(false))


func add_rack() -> void:
	var turn_time := _duration * TURN_TO_RACK_SHARE
	var lower_time := _duration * EMPTY_LOWER_SHARE
	_tween.tween_property(_pose, "racking", 1.0, turn_time)
	_tween.parallel().tween_property(_pose, "offset", Vector3.ZERO, turn_time)
	_tween.tween_interval(_duration * RACK_SHARE)
	_tween.tween_property(_pose, "racking", 0.0, lower_time)
	_tween.parallel().tween_property(_pose, "raised", 0.0, lower_time)

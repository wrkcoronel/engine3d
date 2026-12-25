class_name GunReloader
extends RefCounted

const INTERRUPT_RETURN_TIME := 0.1
const HURRIED_SPEED := 3.0

var reloading := false
var started_empty := false
var loads_shells := false
var pose := GunReloadPose.new()
var random := RandomNumberGenerator.new()

var _tween: Tween
var _model: Node3D
var _swap := MagazineSwap.new()
var _ammo: WeaponAmmo
var _rig: PlayerRig
var _fumble := ReloadFumble.new()
var _sounds: GunSounds
var _duration := 0.0
var _steps_duration := 0.0
var _closing_time := 0.0
var _rack_time := 0.0
var _lower_time := 0.0
var _racks_at_the_end := false
var _returning := false


func bind(shooter: GunShooter, rig: PlayerRig) -> void:
	_rig = rig
	_swap.thrower.bind(shooter, rig)


func attach(model: Node3D, magazine: Node3D, magazine_rest: Vector3) -> void:
	_model = model
	_swap.attach(model, magazine, magazine_rest)


func start(
	tween: Tween, stats: WeaponStats, ammo: WeaponAmmo, sounds: GunSounds, on_finished: Callable
) -> void:
	_kill_tween()
	_ammo = ammo
	_sounds = sounds
	reloading = true
	started_empty = ammo.is_empty()
	loads_shells = stats.loads_shell_by_shell()
	_racks_at_the_end = started_empty or loads_shells
	_tween = tween
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if loads_shells:
		_start_shells(tween, stats)
	else:
		_start_magazine(tween, stats)
	tween.tween_callback(_finish.bind(on_finished))


func interrupt(tween: Tween) -> float:
	var swap_ends_at := swap().handling.pull_starts_at
	var return_time := INTERRUPT_RETURN_TIME
	if swap().has_thrown_the_old_one():
		swap_ends_at = MagazineHandling.SEATED_AT
		var time_left := (swap_ends_at - swap().progress) * _steps_duration
		return_time = maxf(return_time, time_left / HURRIED_SPEED)
	_return_gun(tween, return_time)
	if _swap.is_out_of_the_well():
		_returning = true
		var moving := tween.tween_property(_swap, "progress", swap_ends_at, return_time)
		moving.set_trans(Tween.TRANS_LINEAR)
		var misses_end := ceilf(_swap.misses_elapsed)
		tween.tween_property(_swap, "misses_elapsed", misses_end, INTERRUPT_RETURN_TIME)
	tween.chain().tween_callback(_finish_return)
	return return_time


func put_aside() -> void:
	swap().let_go_of_the_new_one()
	var tween := _model.create_tween()
	if _swap.has_thrown_the_old_one():
		_return_gun(tween, INTERRUPT_RETURN_TIME)
		_swap.seat()
		return
	interrupt(tween)


func cancel() -> void:
	_kill_tween()
	reloading = false
	pose.clear()
	_returning = false
	if _model == null:
		return
	_swap.seat()
	_swap.show()
	ShellReload.stop(_model)


func swap() -> MagazineSwap:
	if reloading and not loads_shells:
		_swap.progress = steps_progress()
		_swap.misses_elapsed = _fumble.misses_elapsed(_elapsed())
	return _swap


func is_busy() -> bool:
	return reloading or _returning


func has_busy_hands() -> bool:
	return reloading or _swap.has_thrown_the_old_one()


func place_parts(camera: Camera3D, hand_shake := Vector3.ZERO) -> void:
	if pose.has_shell():
		ShellReload.place(_model, camera, pose)
	elif not loads_shells:
		swap().place(camera, _ammo.magazine_rounds(), hand_shake)


func magazine_is_out() -> bool:
	return is_busy() and swap().is_out_of_the_well()


func magazine_rounds(ammo: WeaponAmmo) -> int:
	if reloading and swap().has_thrown_the_old_one():
		return ammo.magazine_rounds_after_reload()
	return ammo.magazine_rounds()


func duration() -> float:
	return _duration


func progress() -> float:
	if not reloading:
		return 0.0
	return _elapsed() / _duration


func steps_duration() -> float:
	return _steps_duration


func steps_progress() -> float:
	if not reloading:
		return 0.0
	return _fumble.steps_elapsed(_elapsed()) / _steps_duration


func rack_share() -> float:
	if not reloading or not _racks_at_the_end:
		return 0.0
	var rack_time_left := _duration - _lower_time - _elapsed()
	return clampf(1.0 - rack_time_left / _rack_time, 0.0, 1.0)


func is_closing() -> bool:
	return reloading and _duration - _elapsed() <= _closing_time


func _start_magazine(tween: Tween, stats: WeaponStats) -> void:
	_fumble = ReloadFumble.with_magazine(_fear(), random)
	_swap.start(stats.action)
	_swap.slip_side = _fumble.slip_side
	_steps_duration = stats.reload_time * _fumble.slowness
	_duration = _steps_duration + _fumble.extra_seconds()
	_sounds.play_reload(stats.action, _fumble.slowness)
	var well_reached_at := _swap.handling.reaches_well_at
	_fumble.starts_at = _steps_duration * well_reached_at
	_closing_time = _steps_duration * MagazineReload.closing_share(started_empty)
	_rack_time = _closing_time
	_lower_time = 0.0
	var steps := MagazineReload.new(tween, pose, _steps_duration)
	steps.add_swap(well_reached_at, _add_misses)
	if started_empty:
		steps.add_rack()
		return
	steps.add_lowering(_ammo.reload_all, _sounds.reload.stop)


func _add_misses(tween: Tween) -> void:
	if _fumble.misses == 0:
		return
	tween.tween_callback(_sounds.reload.set_stream_paused.bind(true))
	var strike_time := ReloadFumble.MISS_SECONDS * ReloadFumble.TOUCHES_AT
	var settle_time := ReloadFumble.MISS_SECONDS - strike_time - ReloadFumble.STRUCK_SECONDS
	for miss: int in _fumble.misses:
		tween.tween_interval(strike_time)
		tween.tween_callback(_sounds.play_tap)
		tween.tween_property(pose, "offset", ReloadFumble.STRUCK_NUDGE, ReloadFumble.STRUCK_SECONDS)
		tween.tween_property(pose, "offset", Vector3.ZERO, settle_time)
	tween.tween_callback(_sounds.reload.set_stream_paused.bind(false))


func _fear() -> float:
	if _rig == null:
		return 0.0
	return _rig.fear


func _start_shells(tween: Tween, stats: WeaponStats) -> void:
	var shell_count := maxi(1, _ammo.missing_rounds())
	_fumble = ReloadFumble.with_shells(_fear(), shell_count, random)
	pose.slip_side = _fumble.slip_side
	var reload_time := stats.reload_time * _fumble.slowness
	var time_per_shell := stats.shell_reload_time * _fumble.slowness
	var turn_time := reload_time * ShellReload.TURN_SHARE
	_rack_time = reload_time * ShellReload.PUMP_SHARE
	_lower_time = reload_time * ShellReload.LOWER_SHARE
	_closing_time = turn_time + _rack_time + _lower_time
	_steps_duration = reload_time + time_per_shell * shell_count
	_duration = _steps_duration + _fumble.extra_seconds()
	var shells := ShellReload.new(_model, pose)
	shells.add_steps(
		tween,
		reload_time,
		time_per_shell,
		_fumble.missed_shells,
		_sounds.play_tap,
		_sounds.shell_in.play,
		_ammo.load_one,
		_sounds.pump.play
	)


func _elapsed() -> float:
	if not is_instance_valid(_tween):
		return 0.0
	return minf(_tween.get_total_elapsed_time(), _duration)


func _finish(on_finished: Callable) -> void:
	_ammo.reload_all()
	reloading = false
	_swap.seat()
	on_finished.call()


func _return_gun(tween: Tween, return_time: float) -> void:
	_kill_tween()
	reloading = false
	_returning = false
	_tween = tween
	_sounds.reload.stop()
	_sounds.pump.stop()
	pose.clear_shell()
	ShellReload.stop(_model)
	tween.set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(pose, "offset", Vector3.ZERO, return_time)
	tween.tween_property(pose, "raised", 0.0, return_time)
	tween.tween_property(pose, "racking", 0.0, return_time)
	tween.tween_property(pose, "turn", 0.0, return_time)


func _finish_return() -> void:
	_returning = false
	_swap.seat()


func _kill_tween() -> void:
	if is_instance_valid(_tween):
		_tween.kill()

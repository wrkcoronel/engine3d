class_name GunReloader
extends RefCounted

const INTERRUPT_RETURN_TIME := 0.1

var reloading := false
var started_empty := false
var loads_shells := false
var pose := GunReloadPose.new()

var _tween: Tween
var _model: Node3D
var _magazine: Node3D
var _magazine_rest := Vector3.ZERO
var _duration := 0.0
var _closing_time := 0.0
var _rack_time := 0.0
var _lower_time := 0.0
var _racks_at_the_end := false


func attach(model: Node3D, magazine: Node3D, magazine_rest: Vector3) -> void:
	_model = model
	_magazine = magazine
	_magazine_rest = magazine_rest


func start(
	tween: Tween, stats: WeaponStats, ammo: WeaponAmmo, sounds: GunSounds, on_finished: Callable
) -> void:
	_kill_tween()
	reloading = true
	started_empty = ammo.is_empty()
	pose.magazine_swapped = false
	loads_shells = stats.loads_shell_by_shell()
	_racks_at_the_end = started_empty or loads_shells
	_tween = tween
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if loads_shells:
		_start_shells(tween, stats, ammo, sounds)
	else:
		sounds.play_reload(stats.action)
		_duration = stats.reload_time
		_closing_time = _duration * MagazineReload.closing_share(started_empty)
		_rack_time = _closing_time
		_lower_time = 0.0
		MagazineReload.add_steps(tween, pose, stats.reload_time, started_empty)
	tween.tween_callback(_finish.bind(ammo, on_finished))


func interrupt(tween: Tween) -> void:
	_kill_tween()
	reloading = false
	_tween = tween
	pose.clear_shell()
	tween.set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(pose, "offset", Vector3.ZERO, INTERRUPT_RETURN_TIME)
	tween.tween_property(pose, "raised", 0.0, INTERRUPT_RETURN_TIME)
	tween.tween_property(pose, "racking", 0.0, INTERRUPT_RETURN_TIME)
	tween.tween_property(pose, "turn", 0.0, INTERRUPT_RETURN_TIME)
	tween.tween_property(pose, "magazine_drop", Vector3.ZERO, INTERRUPT_RETURN_TIME)
	ShellReload.stop(_model)


func cancel() -> void:
	_kill_tween()
	reloading = false
	pose.clear()
	if _model == null:
		return
	_magazine.position = _magazine_rest
	ShellReload.stop(_model)


func place_parts(camera: Camera3D) -> void:
	if pose.has_shell():
		ShellReload.place(_model, camera, pose)
	elif not loads_shells:
		_magazine.position = _magazine_rest + pose.magazine_drop


func magazine_is_out() -> bool:
	return reloading and pose.magazine_drop.length() > MagazineReload.CLEAR_OF_WELL


func magazine_rounds(ammo: WeaponAmmo) -> int:
	if reloading and pose.magazine_swapped:
		return ammo.magazine_rounds_after_reload()
	return ammo.magazine_rounds()


func duration() -> float:
	return _duration


func progress() -> float:
	if not reloading:
		return 0.0
	return _elapsed() / _duration


func rack_share() -> float:
	if not reloading or not _racks_at_the_end:
		return 0.0
	var rack_time_left := _duration - _lower_time - _elapsed()
	return clampf(1.0 - rack_time_left / _rack_time, 0.0, 1.0)


func is_closing() -> bool:
	return reloading and _duration - _elapsed() <= _closing_time


func _start_shells(tween: Tween, stats: WeaponStats, ammo: WeaponAmmo, sounds: GunSounds) -> void:
	var shell_count := maxi(1, ammo.missing_rounds())
	var turn_time := stats.reload_time * ShellReload.TURN_SHARE
	_rack_time = stats.reload_time * ShellReload.PUMP_SHARE
	_lower_time = stats.reload_time * ShellReload.LOWER_SHARE
	_closing_time = turn_time + _rack_time + _lower_time
	_duration = stats.reload_time + stats.shell_reload_time * shell_count
	var shells := ShellReload.new(_model, pose)
	shells.add_steps(
		tween,
		stats.reload_time,
		stats.shell_reload_time,
		shell_count,
		sounds.shell_in.play,
		ammo.load_one,
		sounds.pump.play
	)


func _elapsed() -> float:
	if not is_instance_valid(_tween):
		return 0.0
	return minf(_tween.get_total_elapsed_time(), _duration)


func _finish(ammo: WeaponAmmo, on_finished: Callable) -> void:
	ammo.reload_all()
	reloading = false
	on_finished.call()


func _kill_tween() -> void:
	if is_instance_valid(_tween):
		_tween.kill()

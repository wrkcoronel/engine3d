class_name MagazineSwap
extends RefCounted

const SPEED_LEAVING_WELL := 1.0
const DROPPED_IN_VIEW := Vector3(-0.3, 0.0, 0.0)

var progress := 0.0
var misses_elapsed := 0.0
var slip_side := 1.0
var handling := MagazineHandling.new()
var thrower := MagazineThrower.new()

var _model: Node3D
var _magazine: Node3D
var _magazine_rest := Vector3.ZERO
var _old_is_gone := false


func attach(model: Node3D, magazine: Node3D, magazine_rest: Vector3) -> void:
	_model = model
	_magazine = magazine
	_magazine_rest = magazine_rest


func start(action: WeaponStats.Action) -> void:
	handling = MagazineHandling.of(action)
	progress = 0.0
	misses_elapsed = 0.0
	_old_is_gone = false
	_magazine.visible = true


func seat() -> void:
	progress = 0.0
	misses_elapsed = 0.0
	_old_is_gone = false
	if _magazine != null:
		_magazine.position = _magazine_rest


func show() -> void:
	_magazine.visible = true


func has_thrown_the_old_one() -> bool:
	return progress >= handling.thrown_at


func holds_the_new_one() -> bool:
	return progress >= handling.leaves_pocket_at


func is_seated() -> bool:
	return progress >= MagazineHandling.SEATED_AT


func is_out_of_the_well() -> bool:
	return progress > handling.pull_starts_at and not is_seated()


func open_hand_share() -> float:
	var opening := smoothstep(0.0, 0.04, progress - handling.thrown_at)
	var closing := smoothstep(handling.reaches_pocket_at, handling.leaves_pocket_at, progress)
	return opening * (1.0 - closing)


func place(camera: Camera3D, old_rounds: int, hand_shake: Vector3) -> void:
	if has_thrown_the_old_one() and not _old_is_gone:
		_throw_the_old_one(camera, old_rounds)
	var parent := _magazine.get_parent() as Node3D
	var well := parent.global_transform * Transform3D(Basis.IDENTITY, _magazine_rest)
	var view := camera.global_transform
	var path := MagazinePath.place(view, camera.fov, well, handling, progress)
	var miss_share := fposmod(misses_elapsed, 1.0)
	path = MagazinePath.missing_the_well(path, handling, miss_share, _side_of_this_miss())
	if holds_the_new_one():
		var free_share := 1.0 - MagazinePath.entering_share(handling, progress)
		free_share *= 1.0 - ReloadFumble.reach(miss_share)
		path.origin += view.basis * hand_shake * free_share
	_magazine.global_transform = path
	_magazine.visible = not _old_is_gone or holds_the_new_one()


func let_go_of_the_new_one() -> void:
	if not _old_is_gone or is_seated():
		return
	if holds_the_new_one():
		var view := _model.get_viewport().get_camera_3d().global_basis
		thrower.throw_copy(_magazine, view * DROPPED_IN_VIEW)
	_magazine.visible = false


func _side_of_this_miss() -> float:
	if int(misses_elapsed) % 2 == 1:
		return -slip_side
	return slip_side


func _throw_the_old_one(camera: Camera3D, old_rounds: int) -> void:
	_old_is_gone = true
	MagazineRoundsView.update(_model, old_rounds, true)
	var parent := _magazine.get_parent() as Node3D
	var out_of_well := (parent.global_basis * handling.well_axis).normalized()
	var push := camera.global_basis * handling.throw_in_view
	thrower.throw_copy(_magazine, out_of_well * SPEED_LEAVING_WELL + push)

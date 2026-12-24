class_name GunModelPlacer
extends RefCounted

var _switch: GunWeaponSwitch
var _check: AmmoCheck
var _reloader: GunReloader
var _moves: Array[GunModelMove] = []


func bind(weapon_switch: GunWeaponSwitch, check: AmmoCheck, reloader: GunReloader) -> void:
	_switch = weapon_switch
	_check = check
	_reloader = reloader


func add_move(position: Vector3, rotation: Vector3) -> void:
	_moves.append(GunModelMove.create(position, rotation))


func place(aim_amount: float, check_marker: Marker3D, let_go_amount: float) -> void:
	var hand := _switch.hand
	var stats := _switch.current_weapon()
	var pose := GunModelPose.new(hand.rest_position, hand.rest_rotation)
	GunPoseBuilder.add_sight(pose, hand.model, aim_amount)
	var is_pistol := stats.action == WeaponStats.Action.PISTOL_SLIDE
	var turns_pistol_first := is_pistol and _check.checking_chamber
	GunPoseBuilder.add_ammo_check(
		pose, hand.model, check_marker, _check.amount, _reloader.pose.turn, turns_pistol_first
	)
	var held_share := 1.0 - let_go_amount
	MagazineWellView.raise(pose, hand.model, _raised_share(check_marker) * held_share)
	MagazineWellView.show_rack(pose, hand.model, _reloader.pose.racking * held_share)
	var holster := _switch.holster
	pose.add(holster.position_offset(stats.long_gun), holster.rotation_offset(stats.long_gun))
	pose.add(_reloader.pose.offset, Vector3.ZERO)
	for move: GunModelMove in _moves:
		pose.add(move.position, move.rotation)
	_moves.clear()
	hand.model.position = pose.position
	hand.model.rotation = pose.rotation


func _raised_share(check_marker: Marker3D) -> float:
	if not AmmoCheckPose.holds_magazine(check_marker):
		return _reloader.pose.raised
	return maxf(_reloader.pose.raised, smoothstep(0.0, 1.0, _check.raised))

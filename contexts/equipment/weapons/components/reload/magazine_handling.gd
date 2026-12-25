class_name MagazineHandling
extends RefCounted

const SEATED_AT := 0.755
const STRAIGHT_WELL := Vector3(0.0, -1.0, 0.0)
const PISTOL_WELL := Vector3(0.0, -0.956, 0.293)

var well_axis := STRAIGHT_WELL
var hand_leaves_at := 0.0
var hand_travel_share := 0.2
var pull_starts_at := 0.2
var thrown_at := 0.3
var reaches_pocket_at := 0.46
var leaves_pocket_at := 0.5
var reaches_well_at := 0.66
var lip_from_seat := 0.021
var throw_in_view := Vector3.ZERO


static func of(action: WeaponStats.Action) -> MagazineHandling:
	if action == WeaponStats.Action.PISTOL_SLIDE:
		return _pistol()
	if action == WeaponStats.Action.RIFLE_BOLT:
		return _hunting_rifle()
	return _carbine()


static func _pistol() -> MagazineHandling:
	var handling := MagazineHandling.new()
	handling.well_axis = PISTOL_WELL
	handling.hand_leaves_at = 0.13
	handling.hand_travel_share = 0.24
	handling.pull_starts_at = 0.2
	handling.thrown_at = 0.26
	handling.reaches_pocket_at = 0.4
	handling.leaves_pocket_at = 0.44
	handling.reaches_well_at = 0.65
	handling.lip_from_seat = 0.084
	handling.throw_in_view = Vector3(-0.7, 0.7, -0.3)
	return handling


static func _carbine() -> MagazineHandling:
	var handling := MagazineHandling.new()
	handling.pull_starts_at = 0.21
	handling.thrown_at = 0.31
	handling.throw_in_view = Vector3(-1.5, 0.35, -0.7)
	return handling


static func _hunting_rifle() -> MagazineHandling:
	var handling := MagazineHandling.new()
	handling.hand_travel_share = 0.15
	handling.pull_starts_at = 0.2
	handling.thrown_at = 0.29
	handling.lip_from_seat = 0.013
	handling.reaches_pocket_at = 0.43
	handling.leaves_pocket_at = 0.49
	handling.throw_in_view = Vector3(-1.5, 0.35, -0.7)
	return handling

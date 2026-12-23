class_name GunArsenal
extends RefCounted

var weapons: Array[WeaponStats] = WeaponCatalog.all()
var ammo: Array[WeaponAmmo] = []
var current_index := 0


func _init() -> void:
	_fill_ammo()


static func with_weapons(chosen: Array[WeaponStats]) -> GunArsenal:
	var arsenal := GunArsenal.new()
	arsenal.weapons = chosen
	arsenal._fill_ammo()
	return arsenal


func has_weapon(index: int) -> bool:
	return index >= 0 and index < weapons.size()


func _fill_ammo() -> void:
	ammo.clear()
	for stats: WeaponStats in weapons:
		ammo.append(WeaponAmmo.full(stats.magazine_capacity, stats.starting_reserve))


func current_stats() -> WeaponStats:
	return weapons[current_index]


func current_ammo() -> WeaponAmmo:
	return ammo[current_index]


func neighbor_index(from_index: int, step: int) -> int:
	return posmod(from_index + step, weapons.size())

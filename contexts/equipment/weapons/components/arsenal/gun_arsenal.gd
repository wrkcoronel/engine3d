class_name GunArsenal
extends RefCounted

var weapons: Array[WeaponStats] = WeaponCatalog.all()
var ammo: Array[WeaponAmmo] = []
var current_index := 0

var _lost: Array[int] = []


func _init() -> void:
	_fill_ammo()


static func with_weapons(chosen: Array[WeaponStats]) -> GunArsenal:
	var arsenal := GunArsenal.new()
	arsenal.weapons = chosen
	arsenal._fill_ammo()
	return arsenal


func has_weapon(index: int) -> bool:
	var exists := index >= 0 and index < weapons.size()
	return exists and not _lost.has(index)


func lose(index: int) -> void:
	if not _lost.has(index):
		_lost.append(index)


func recover(index: int) -> void:
	_lost.erase(index)


func _fill_ammo() -> void:
	ammo.clear()
	for stats: WeaponStats in weapons:
		ammo.append(WeaponAmmo.full(stats.magazine_capacity, stats.starting_reserve))


func current_stats() -> WeaponStats:
	return weapons[current_index]


func current_ammo() -> WeaponAmmo:
	return ammo[current_index]


func neighbor_index(from_index: int, step: int) -> int:
	var index := from_index
	for _weapon: WeaponStats in weapons:
		index = posmod(index + step, weapons.size())
		if has_weapon(index):
			return index
	return from_index

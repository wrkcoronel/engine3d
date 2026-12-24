class_name WeaponGrips
extends RefCounted

const HANDLE := "PegaCabo"
const TRIGGER := "PegaGatilho"
const SUPPORT := "PegaApoio"
const SUPPORT_GUN_TURNED := "PegaApoioVirado"
const SLIDE := "PegaCorredica"
const BOLT := "PegaFerrolho"
const MAGAZINE := "PegaPente"
const MAGAZINE_BASE := "PegaBase"
const SHELL := "PegaCartucho"

var model: Node3D

var _grips: Dictionary[String, HandGrip] = {}


func _init(weapon_model: Node3D) -> void:
	model = weapon_model
	for node: Node in weapon_model.find_children("*", "Marker3D", true, false):
		var hand_grip := node as HandGrip
		if hand_grip == null:
			continue
		hand_grip.remember_rest(weapon_model)
		_grips[String(hand_grip.name)] = hand_grip


func has(grip_name: String) -> bool:
	return _grips.has(grip_name)


func grip(grip_name: String) -> HandGrip:
	return _grips[grip_name]


func held(grip_name: String) -> HeldHand:
	return _grips[grip_name].held(model)

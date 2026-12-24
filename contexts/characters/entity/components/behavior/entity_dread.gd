class_name EntityDread
extends RefCounted

const FEAR_RISE_SPEED := 3.0
const FEAR_CALM_SPEED := 0.4
const FEAR_STARTS_AT := 28.0
const THREAT_STARTS_AT := 30.0
const STRONG_THREAT_AT := 15.0
const FULL_THREAT_AT := 3.0
const STRONG_THREAT := 0.6
const FEAR_BEING_CHASED := 0.75
const FEAR_SEEING_IT_CLOSE := 0.8
const FEAR_SEEING_IT_FAR := 0.5
const LIGHTS_GROUP := "held_flashlights"

var felt := 0.0


func advance(tree: SceneTree, wanted_fear: float, threat: float, delta: float) -> void:
	var speed := FEAR_CALM_SPEED
	if wanted_fear > felt:
		speed = FEAR_RISE_SPEED
	felt = move_toward(felt, wanted_fear, speed * delta)
	_publish(tree)
	if threat > 0.0:
		tree.call_group(LIGHTS_GROUP, "sense_threat", threat)


func calm_at_once(tree: SceneTree) -> void:
	felt = 0.0
	_publish(tree)


static func is_player_captive(tree: SceneTree) -> bool:
	var rig := PlayerRig.find(tree)
	return rig != null and rig.captivity.is_active()


static func fear_at(distance: float, is_looking: bool, is_chasing: bool) -> float:
	var closeness := clampf((FEAR_STARTS_AT - distance) / 25.0, 0.0, 1.0)
	var fear := closeness * 0.55
	if is_looking and distance < STRONG_THREAT_AT:
		fear = maxf(fear, FEAR_SEEING_IT_CLOSE)
	elif is_looking:
		fear = maxf(fear, FEAR_SEEING_IT_FAR)
	if is_chasing:
		fear = maxf(fear, FEAR_BEING_CHASED)
	return fear


static func threat_at(distance: float, is_striking: bool) -> float:
	if is_striking:
		return 1.0
	if distance >= STRONG_THREAT_AT:
		var approach := inverse_lerp(THREAT_STARTS_AT, STRONG_THREAT_AT, distance)
		return clampf(approach, 0.0, 1.0) * STRONG_THREAT
	var closing := clampf(inverse_lerp(STRONG_THREAT_AT, FULL_THREAT_AT, distance), 0.0, 1.0)
	return lerpf(STRONG_THREAT, 1.0, closing)


func _publish(tree: SceneTree) -> void:
	var rig := PlayerRig.find(tree)
	if rig != null:
		rig.fear = felt

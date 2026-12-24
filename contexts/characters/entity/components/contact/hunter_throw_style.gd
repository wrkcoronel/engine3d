class_name HunterThrowStyle
extends RefCounted

var wind_bend := Vector3(1.65, 3.65, 0.55)
var loaded := Vector3(1.0, 2.95, -0.6)
var whip_bend := Vector3(1.2, 3.9, -0.1)
var release := Vector3(0.5, 3.5, 1.65)
var hand_fall_bend := Vector3(0.45, 2.4, 2.2)
var hand_fall_end := Vector3(-0.35, 1.2, 1.15)
var loaded_look := Vector2(-85.0, -2.0)
var release_look := Vector2.ZERO
var keeps_facing_hunter := true
var loaded_tilt := 0.2
var release_tilt := -0.08
var chest_yaws: Array[float] = [EntityContact.REACH_YAW, 0.1, 0.1, -1.15, -1.2, 0.4, 0.6, 0.0]
var chest_pitches: Array[float] = [
	EntityContact.REACH_PITCH, 0.12, 0.12, 0.2, 0.22, -0.12, -0.6, 0.0
]
var chest_rolls: Array[float] = [0.0, 0.06, 0.06, -0.18, -0.2, 0.05, -0.1, 0.0]
var hip_drops: Array[float] = [EntityContact.REACH_DROP, 0.0, 0.0, -0.1, -0.13, -0.05, -0.28, 0.0]
var elbow_directions: Array[Vector3] = [
	EntityContact.REACH_ELBOW,
	Vector3(0.6, -1.0, 0.0),
	Vector3(0.6, -1.0, 0.0),
	Vector3(0.4, -1.0, -0.2),
	Vector3(0.4, -1.0, -0.2),
	Vector3(0.8, -0.8, 0.0),
	Vector3(1.0, 0.0, 0.1),
	Vector3(0.5, -0.3, -1.0),
]
var other_hand_places: Array[Vector3] = [
	Vector3(-0.6, 1.3, 0.3),
	Vector3(-0.6, 2.2, 1.2),
	Vector3(-0.25, 3.2, 1.45),
	Vector3(-0.25, 3.2, 1.45),
	Vector3(-1.1, 2.6, 1.0),
	Vector3(-1.2, 1.75, 0.0),
	Vector3(-1.0, 1.15, -0.1),
	Vector3(-0.65, 1.25, 0.1),
]
var other_elbow_directions: Array[Vector3] = [
	Vector3(-0.5, -0.3, -1.0),
	Vector3(-0.6, -1.0, -0.3),
	Vector3(-0.5, -1.0, 0.0),
	Vector3(-0.5, -1.0, 0.0),
	Vector3(-1.0, -0.8, -0.3),
	Vector3(-0.8, -0.3, -0.8),
	Vector3(-0.6, -0.2, -1.0),
	Vector3(-0.5, -0.3, -1.0),
]


static func of(throw: PlayerCaptivity.Throw) -> HunterThrowStyle:
	match throw:
		PlayerCaptivity.Throw.FORWARD:
			return _forward()
		PlayerCaptivity.Throw.LEFT:
			return _backhand()
		PlayerCaptivity.Throw.RIGHT:
			return _forehand()
	return HunterThrowStyle.new()


static func _forward() -> HunterThrowStyle:
	var style := HunterThrowStyle.new()
	style.wind_bend = Vector3(1.6, 4.1, 0.3)
	style.loaded = Vector3(0.9, 3.15, -0.75)
	style.whip_bend = Vector3(0.95, 4.1, -0.1)
	style.release = Vector3(0.45, 3.25, 1.75)
	style.loaded_look = Vector2(-20.0, -7.0)
	style.release_look = Vector2(0.0, -20.0)
	style.keeps_facing_hunter = false
	style.loaded_tilt = 0.1
	style.release_tilt = 0.0
	style.chest_yaws = [EntityContact.REACH_YAW, 0.1, 0.1, -0.7, -0.75, 0.25, 0.35, 0.0]
	style.chest_pitches = [EntityContact.REACH_PITCH, 0.12, 0.12, 0.36, 0.4, -0.3, -0.75, 0.0]
	style.chest_rolls = [0.0, 0.06, 0.06, -0.08, -0.1, 0.0, 0.0, 0.0]
	style.hand_fall_end = Vector3(0.1, 1.05, 1.3)
	style.other_hand_places = [
		Vector3(-0.6, 1.3, 0.3),
		Vector3(-0.7, 2.2, 1.2),
		Vector3(-0.55, 3.45, 0.95),
		Vector3(-0.55, 3.45, 0.95),
		Vector3(-0.85, 2.5, 1.2),
		Vector3(-1.0, 1.6, 0.5),
		Vector3(-0.95, 1.05, 0.1),
		Vector3(-0.65, 1.25, 0.1),
	]
	return style


static func _forehand() -> HunterThrowStyle:
	var style := HunterThrowStyle.new()
	style.wind_bend = Vector3(1.8, 3.5, 0.6)
	style.loaded = Vector3(1.35, 2.75, -0.55)
	style.whip_bend = Vector3(2.0, 2.7, 1.2)
	style.release = Vector3(0.45, 2.95, 1.65)
	style.hand_fall_bend = Vector3(-0.5, 2.6, 2.1)
	style.hand_fall_end = Vector3(-0.75, 1.6, 1.05)
	style.loaded_look = Vector2(-80.0, 10.0)
	style.release_look = Vector2(-90.0, -5.0)
	style.keeps_facing_hunter = false
	style.loaded_tilt = -0.12
	style.release_tilt = -0.3
	style.chest_yaws = [EntityContact.REACH_YAW, 0.1, 0.1, -1.2, -1.25, 0.65, 0.95, 0.0]
	style.chest_pitches = [EntityContact.REACH_PITCH, 0.12, 0.12, 0.0, 0.0, -0.1, -0.35, 0.0]
	style.chest_rolls = [0.0, 0.06, 0.06, -0.12, -0.12, 0.12, 0.05, 0.0]
	style.other_hand_places = [
		Vector3(-0.6, 1.3, 0.3),
		Vector3(-0.9, 2.0, 0.9),
		Vector3(-0.7, 2.6, 1.3),
		Vector3(-0.7, 2.6, 1.3),
		Vector3(-1.35, 2.5, 0.4),
		Vector3(-1.25, 2.1, -0.6),
		Vector3(-1.0, 1.4, -0.6),
		Vector3(-0.65, 1.25, 0.1),
	]
	return style


static func _backhand() -> HunterThrowStyle:
	var style := HunterThrowStyle.new()
	style.wind_bend = Vector3(0.1, 3.5, 1.85)
	style.loaded = Vector3(-0.75, 2.8, 1.15)
	style.whip_bend = Vector3(0.1, 2.75, 2.15)
	style.release = Vector3(0.9, 2.95, 1.5)
	style.hand_fall_bend = Vector3(1.8, 2.6, 0.9)
	style.hand_fall_end = Vector3(1.25, 1.5, 0.3)
	style.loaded_look = Vector2(125.0, 0.0)
	style.release_look = Vector2(90.0, -5.0)
	style.keeps_facing_hunter = false
	style.loaded_tilt = 0.12
	style.release_tilt = 0.3
	style.chest_yaws = [EntityContact.REACH_YAW, 0.1, 0.1, 1.05, 1.15, -0.45, -0.75, 0.0]
	style.chest_pitches = [EntityContact.REACH_PITCH, 0.12, 0.12, -0.1, -0.12, -0.05, -0.3, 0.0]
	style.chest_rolls = [0.0, 0.06, 0.06, 0.1, 0.1, -0.1, -0.05, 0.0]
	style.elbow_directions = [
		EntityContact.REACH_ELBOW,
		Vector3(0.6, -1.0, 0.0),
		Vector3(0.6, -1.0, 0.0),
		Vector3(0.6, -0.8, 0.6),
		Vector3(0.6, -0.8, 0.6),
		Vector3(0.5, -1.0, 0.0),
		Vector3(0.6, -0.6, -0.6),
		Vector3(0.5, -0.3, -1.0),
	]
	style.other_elbow_directions = [
		Vector3(-0.5, -0.3, -1.0),
		Vector3(-0.5, -0.3, -1.0),
		Vector3(-0.5, -0.3, -1.0),
		Vector3(-0.5, -0.3, -1.0),
		Vector3(-0.8, -0.6, -0.6),
		Vector3(-0.8, -0.6, -0.6),
		Vector3(-0.6, -0.2, -1.0),
		Vector3(-0.5, -0.3, -1.0),
	]
	style.other_hand_places = [
		Vector3(-0.6, 1.3, 0.3),
		Vector3(-0.95, 1.6, 0.0),
		Vector3(-1.15, 1.9, -0.55),
		Vector3(-1.15, 1.9, -0.6),
		Vector3(-1.2, 2.0, 0.2),
		Vector3(-1.0, 2.0, 0.8),
		Vector3(-0.8, 1.5, 0.7),
		Vector3(-0.65, 1.25, 0.1),
	]
	return style

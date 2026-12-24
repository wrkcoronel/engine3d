class_name HunterGrabMoves

const CLAMP_END := 0.32
const LIFT_END := 1.25
const HOLD_END := 2.2
const WIND_END := 2.95
const LOAD_END := 3.2
const LOOK_AWAY_END := 3.45
const WHIP_END := 3.62
const EXTEND_END := 3.82
const COLLAPSE_END := 4.35
const RECOVER_END := 5.3

const CLAMP_PLACE := Vector3(0.3, 0.0, 1.85)
const HIGH_PLACE := Vector3(0.6, 3.55, 1.4)
const WHIP_ACCELERATION := 1.6

const FACE_PLACE := Vector3(0.0, 3.15, 0.1)
const FAR_AWAY := 40.0
const LOOK_BELOW_FACE_MOMENTS: Array[float] = [
	0.0,
	0.15,
	0.3,
	0.42,
	0.6,
	0.8,
	0.95,
	1.1,
	LIFT_END,
	1.6,
	HOLD_END,
	2.5,
	2.7,
	WIND_END,
	LOAD_END,
	LOOK_AWAY_END
]
const LOOK_BELOW_FACE: Array[float] = [
	0.0,
	0.35,
	0.42,
	0.6,
	0.62,
	0.74,
	0.72,
	0.5,
	0.32,
	0.25,
	0.25,
	0.46,
	0.64,
	0.68,
	0.64,
	0.0,
]

const SWAY_WIDTH := 0.025
const SWAY_HEIGHT := 0.015


static func neck_place(style: HunterThrowStyle, time: float, start: Vector3) -> Vector3:
	var clamped := Vector3(CLAMP_PLACE.x, start.y, CLAMP_PLACE.z)
	if time < CLAMP_END:
		return start.lerp(clamped, smoothstep(0.0, CLAMP_END, time))
	if time < LIFT_END:
		return clamped.lerp(HIGH_PLACE, smoothstep(CLAMP_END, LIFT_END, time))
	if time < WIND_END:
		var wind_share := smoothstep(HOLD_END, WIND_END, time)
		return KeyedTrack.arc(HIGH_PLACE, style.wind_bend, style.loaded, wind_share)
	var whip_time := clampf(inverse_lerp(LOAD_END, WHIP_END, time), 0.0, 1.0)
	var whip_share := pow(whip_time, WHIP_ACCELERATION)
	return KeyedTrack.arc(style.loaded, style.whip_bend, style.release, whip_share)


static func hanging_sway(time: float) -> Vector3:
	var lifted := smoothstep(CLAMP_END, LIFT_END, time)
	var not_winding := 1.0 - smoothstep(HOLD_END, WIND_END, time)
	var sway := Vector3(sin(time * 3.1) * SWAY_WIDTH, sin(time * 4.3) * SWAY_HEIGHT, 0.0)
	return sway * lifted * not_winding


static func look_place(style: HunterThrowStyle, time: float, eyes: Vector3) -> Vector3:
	var toward_face := FACE_PLACE - eyes
	var face_look := _angles_of(toward_face)
	var loaded_look := _in_radians(style.loaded_look)
	var release_look := face_look
	var release_distance := toward_face.length()
	if not style.keeps_facing_hunter:
		release_look = _in_radians(style.release_look)
		release_distance = FAR_AWAY
	var wound := smoothstep(HOLD_END, WIND_END, time)
	var whipped := smoothstep(LOAD_END, LOOK_AWAY_END, time)
	var look := _blended(_blended(face_look, loaded_look, wound), release_look, whipped)
	look.y -= look_below_face(time)
	var distance := lerpf(toward_face.length(), release_distance, whipped)
	return eyes + _direction_of(look) * distance


static func look_below_face(time: float) -> float:
	return KeyedTrack.value_at(LOOK_BELOW_FACE_MOMENTS, LOOK_BELOW_FACE, time)


static func camera_tilt(style: HunterThrowStyle, time: float) -> float:
	var moments: Array[float] = [HOLD_END, WIND_END, LOAD_END, WHIP_END]
	var tilts: Array[float] = [0.0, style.loaded_tilt, style.loaded_tilt, style.release_tilt]
	return KeyedTrack.value_at(moments, tilts, time)


static func struggle(time: float) -> float:
	return lerpf(0.5, 1.0, smoothstep(CLAMP_END, LIFT_END, time))


static func _angles_of(direction: Vector3) -> Vector2:
	var level := Vector2(direction.x, direction.z).length()
	return Vector2(atan2(direction.x, direction.z), atan2(direction.y, level))


static func _direction_of(angles: Vector2) -> Vector3:
	var level := cos(angles.y)
	return Vector3(sin(angles.x) * level, sin(angles.y), cos(angles.x) * level)


static func _in_radians(degrees: Vector2) -> Vector2:
	return Vector2(deg_to_rad(degrees.x), deg_to_rad(degrees.y))


static func _blended(from: Vector2, to: Vector2, share: float) -> Vector2:
	return Vector2(lerp_angle(from.x, to.x, share), lerpf(from.y, to.y, share))

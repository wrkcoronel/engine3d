class_name HunterGrabBody

const TORSO_LEAD := 0.1
const PALM_OPENS := 0.14
const HAND_RETURNS := 5.05
const HAND_LETS_GO := 4.75
const FALLING_HAND := 4.1
const COUNTERWEIGHT_STARTS := 1.8
const COUNTERWEIGHT_TAKES_ARM := 2.6
const ELBOW_OPENS_IN_LIFT := Vector3(1.2, 0.6, 0.0)
const HAND_BESIDE_HIP := Vector3(0.5, 1.15, 0.45)

const TORSO_MOMENTS: Array[float] = [
	HunterGrabMoves.CLAMP_END,
	HunterGrabMoves.LIFT_END,
	HunterGrabMoves.HOLD_END,
	HunterGrabMoves.WIND_END,
	HunterGrabMoves.LOAD_END,
	HunterGrabMoves.WHIP_END,
	HunterGrabMoves.COLLAPSE_END,
	HunterGrabMoves.RECOVER_END,
]
const OTHER_HAND_MOMENTS: Array[float] = [
	COUNTERWEIGHT_STARTS,
	2.45,
	HunterGrabMoves.WIND_END,
	HunterGrabMoves.LOAD_END,
	3.5,
	HunterGrabMoves.EXTEND_END,
	HunterGrabMoves.COLLAPSE_END,
	HunterGrabMoves.RECOVER_END,
]


static func torso_time(time: float) -> float:
	var whip_start := HunterGrabMoves.LOAD_END
	var whipping := smoothstep(whip_start, whip_start + TORSO_LEAD, time)
	var finished := smoothstep(HunterGrabMoves.WHIP_END, HunterGrabMoves.COLLAPSE_END, time)
	return time + TORSO_LEAD * whipping * (1.0 - finished)


static func torso_value(values: Array[float], time: float) -> float:
	return KeyedTrack.value_at(TORSO_MOMENTS, values, time)


static func elbow_direction(style: HunterThrowStyle, time: float) -> Vector3:
	var lift := inverse_lerp(HunterGrabMoves.CLAMP_END, HunterGrabMoves.LIFT_END, time)
	var opening := sin(clampf(lift, 0.0, 1.0) * PI)
	var direction := KeyedTrack.place_at(TORSO_MOMENTS, style.elbow_directions, time)
	return direction + ELBOW_OPENS_IN_LIFT * opening


static func empty_hand_place(style: HunterThrowStyle, time: float) -> Vector3:
	var fall := smoothstep(HunterGrabMoves.EXTEND_END, HunterGrabMoves.COLLAPSE_END, time)
	var falling := KeyedTrack.arc(style.release, style.hand_fall_bend, style.hand_fall_end, fall)
	var returning := smoothstep(HunterGrabMoves.COLLAPSE_END, HAND_RETURNS, time)
	return falling.lerp(HAND_BESIDE_HIP, returning)


static func empty_hand_weight(time: float) -> float:
	return 1.0 - smoothstep(HAND_LETS_GO, HunterGrabMoves.RECOVER_END, time)


static func empty_hand_turn(time: float) -> float:
	return 1.0 - smoothstep(HunterGrabMoves.WHIP_END, FALLING_HAND, time)


static func finger_curl(time: float) -> float:
	var release := HunterGrabMoves.WHIP_END
	var moments: Array[float] = [0.0, 0.18, release - 0.04, release + PALM_OPENS]
	return KeyedTrack.value_at(moments, [0.0, 1.0, 1.0, 0.0], time)


static func other_hand_place(style: HunterThrowStyle, time: float) -> Vector3:
	return KeyedTrack.flowing_place_at(OTHER_HAND_MOMENTS, style.other_hand_places, time)


static func other_elbow_direction(style: HunterThrowStyle, time: float) -> Vector3:
	return KeyedTrack.place_at(OTHER_HAND_MOMENTS, style.other_elbow_directions, time)


static func other_hand_weight(time: float) -> float:
	var moments: Array[float] = [
		COUNTERWEIGHT_STARTS,
		COUNTERWEIGHT_TAKES_ARM,
		HunterGrabMoves.COLLAPSE_END,
		HunterGrabMoves.RECOVER_END,
	]
	return KeyedTrack.value_at(moments, [0.0, 1.0, 1.0, 0.0], time)

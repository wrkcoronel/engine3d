class_name HunterThrowPath
extends RefCounted

const THROW_SPEED := 8.0
const THROW_LIFT := 3.2
const SLOWEST_SHARE := 0.35
const LONGEST_REACH := 10.0
const ENOUGH_REACH := 7.0
const SWING_SAMPLES := 6
const BODY_BELOW_NECK := 0.43
const ANGLES: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.2, -2.2, PI]

var facing := 0.0
var reach := 0.0
var throw_style := PlayerCaptivity.Throw.BACKWARD


static func choose(
	body: CharacterBody3D,
	hunter_place: Vector3,
	first_facing: float,
	possible_throws: Array[PlayerCaptivity.Throw]
) -> HunterThrowPath:
	var best := HunterThrowPath.new()
	best.facing = first_facing
	best.throw_style = possible_throws[0]
	for angle: float in ANGLES:
		for throw_style_candidate: PlayerCaptivity.Throw in possible_throws:
			var candidate := HunterThrowPath.new()
			candidate.facing = first_facing + angle
			candidate.throw_style = throw_style_candidate
			candidate.reach = candidate._measure_reach(body, hunter_place)
			if candidate.reach > best.reach:
				best = candidate
			if best.reach >= ENOUGH_REACH:
				return best
	return best


static func speed_for(free_reach: float) -> float:
	var share := clampf(free_reach / ENOUGH_REACH, SLOWEST_SHARE, 1.0)
	return THROW_SPEED * share


func velocity() -> Vector3:
	return direction_of(facing) * speed_for(reach) + Vector3.UP * THROW_LIFT


static func direction_of(angle: float) -> Vector3:
	return -Basis(Vector3.UP, angle).z


func _measure_reach(body: CharacterBody3D, hunter_place: Vector3) -> float:
	var style := HunterThrowStyle.of(throw_style)
	var swing_end := _body_place(style, hunter_place, HunterGrabMoves.HOLD_END)
	for sample: int in range(1, SWING_SAMPLES + 1):
		var share := float(sample) / SWING_SAMPLES
		var time := lerpf(HunterGrabMoves.HOLD_END, HunterGrabMoves.WHIP_END, share)
		var swing_start := Transform3D(body.global_basis, swing_end)
		swing_end = _body_place(style, hunter_place, time)
		if body.test_move(swing_start, swing_end - swing_start.origin):
			return 0.0
	var release := Transform3D(body.global_basis, swing_end)
	var collision := KinematicCollision3D.new()
	var flight := direction_of(facing) * LONGEST_REACH
	if not body.test_move(release, flight, collision):
		return LONGEST_REACH
	return collision.get_travel().length()


func _body_place(style: HunterThrowStyle, hunter_place: Vector3, time: float) -> Vector3:
	var neck := HunterGrabMoves.neck_place(style, time, Vector3.ZERO)
	return EntityContact.to_world(hunter_place, facing, neck) + Vector3.DOWN * BODY_BELOW_NECK

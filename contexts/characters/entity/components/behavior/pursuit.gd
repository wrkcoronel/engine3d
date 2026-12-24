extends RefCounted

const WALK := 3.0
const CATCH_UP := 0.22
const TURN_LIMIT := 1.75

var chase_speed := 7.4

var _detour_time := 0.0
var _detour := Vector3.ZERO
var _stuck := 0.0
var _swing_direction := Vector3.FORWARD


func unobstructed(body: CharacterBody3D, target: Vector3) -> bool:
	var origin := body.global_position + Vector3.UP * 1.35
	var ray := PhysicsRayQueryParameters3D.create(origin, target, 1, [body.get_rid()])
	return body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func step(
	body: CharacterBody3D, brain: EntityBrain, offset: Vector3, drift: Vector3, delta: float
) -> void:
	var distance := offset.length()
	var direction := offset.normalized()
	var speed := 0.0
	var charging := brain.mode == EntityState.Mode.ATTACK
	if charging:
		if distance > 3.0:
			var lead := offset + drift * clampf(distance / chase_speed, 0.0, 1.0)
			if lead.length() > 0.5:
				direction = lead.normalized()
		speed = chase_speed * (1.0 + CATCH_UP * clampf((distance - 6.0) / 12.0, 0.0, 1.0))
		speed *= clampf((distance - 1.1) / 1.65, 0.0, 1.0)
	elif brain.mode == EntityState.Mode.STALK:
		speed = WALK
	if brain.rest_time > 0.0:
		speed = 0.0
	var horizontal := Vector3(body.velocity.x, 0, body.velocity.z)
	var desired := Vector3.ZERO
	var turn := 5.0
	var lunging := false
	if brain.attack_time >= 0.0:
		if brain.attack_time == 0.0:
			_swing_direction = direction
		direction = _swing_direction
		turn = 18.0
		var phase := (brain.attack_time - EntityBrain.WINDUP + 0.22) / 0.28
		lunging = phase > 0.0 and phase < 1.0 and distance > 1.1
		if lunging:
			desired = direction * 3.85 * sin(phase * PI)
	elif speed > 0.1:
		var intended := direction
		direction = _avoid(body, direction, delta)
		var moving := horizontal.length()
		if moving > 1.2:
			var heading := horizontal / moving
			if absf(heading.signed_angle_to(intended, Vector3.UP)) > TURN_LIMIT:
				speed = 0.0
				direction = heading
			else:
				var limit := (
					lerpf(6.0, 4.0, clampf((moving - WALK) / (chase_speed - WALK), 0.0, 1.0))
					* delta
				)
				var angle := heading.signed_angle_to(direction, Vector3.UP)
				direction = heading.rotated(Vector3.UP, clampf(angle, -limit, limit))
				horizontal = direction * moving
				turn = 12.0
		desired = direction * speed
	if not direction.is_zero_approx():
		body.rotation.y = lerp_angle(
			body.rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-turn * delta)
		)
	var acceleration := 7.0 if desired.length() > horizontal.length() else 14.0
	horizontal = horizontal.move_toward(desired, (30.0 if lunging else acceleration) * delta)
	var vertical := -0.1 if body.is_on_floor() else body.velocity.y - 18.0 * delta
	body.velocity = Vector3(horizontal.x, vertical, horizontal.z)
	body.move_and_slide()


func in_arc(offset: Vector3, kind: int) -> bool:
	return (
		offset.is_zero_approx()
		or _swing_direction.dot(offset.normalized()) >= (0.82 if kind == 2 else 0.45)
	)


func _avoid(body: CharacterBody3D, forward: Vector3, delta: float) -> Vector3:
	if _detour_time > 0.0:
		_detour_time -= delta
		return _detour
	var best := forward
	var score := -100.0
	for angle: float in [0.0, -0.55, 0.55, -1.1, 1.1, -1.65, 1.65]:
		var candidate := forward.rotated(Vector3.UP, angle)
		var free := _clearance(body, candidate)
		var value := free * 2.0 + candidate.dot(forward)
		if value > score:
			best = candidate
			score = value
		if angle == 0.0 and free >= 2.7:
			break
	var real := body.get_real_velocity()
	_stuck = (
		_stuck + delta
		if Vector2(real.x, real.z).length() < 0.6
		else maxf(0.0, _stuck - delta * 2.0)
	)
	if _stuck >= 0.45:
		_stuck = 0.0
		var left := best.rotated(Vector3.UP, 1.9)
		var right := best.rotated(Vector3.UP, -1.9)
		_detour = left if _clearance(body, left) >= _clearance(body, right) else right
		_detour_time = 0.8
		return _detour
	return best


func _clearance(body: CharacterBody3D, heading: Vector3) -> float:
	var space := body.get_world_3d().direct_space_state
	var free := 2.7
	for height: float in [0.4, 0.75, 1.65]:
		var origin := body.global_position + Vector3.UP * height
		var query := PhysicsRayQueryParameters3D.create(
			origin, origin + heading * 2.7, 1, [body.get_rid()]
		)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var normal: Vector3 = hit.normal
			if normal.y < 0.7:
				free = minf(free, origin.distance_to(hit.position))
	return free

class_name TumblingBody
extends RefCounted

const GRAVITY := Vector3(0.0, -9.8, 0.0)
const CASING_BOUNCE := 0.3
const FRICTION := 0.55
const SLOWEST_BOUNCE := 0.45
const CORNER_CONTACT_SLACK := 0.0008
const ROLLING_LOSS := 7.0
const RESTS_BELOW_SPEED := 0.22
const RESTS_BELOW_EDGE_SPEED := 0.3
const CALM_SECONDS := 0.06
const LONGEST_ROLL := 1.6

var center := Vector3.ZERO
var turn := Basis.IDENTITY
var velocity := Vector3.ZERO
var spin := Vector3.ZERO
var bounciness := CASING_BOUNCE
var half_size := Vector3.ONE * 0.01
var ground_normal := Vector3.UP
var ground_point := Vector3.ZERO

var _calm_seconds := 0.0
var _seconds_since_touch := 0.0
var _has_touched := false


func advance(delta: float) -> void:
	velocity += GRAVITY * delta
	center += velocity * delta
	if spin.length() > 0.0001:
		turn = Basis(spin.normalized(), spin.length() * delta) * turn
		turn = turn.orthonormalized()
	if _has_touched:
		_seconds_since_touch += delta
	_calm_seconds = maxf(_calm_seconds - delta * 0.5, 0.0)


func touch(point: Vector3, normal: Vector3, delta: float) -> void:
	var lowest := _lowest_height(point, normal)
	if lowest > 0.0:
		return
	center -= normal * lowest
	if normal.y > 0.5:
		_remember_ground(point, normal, delta)
	var arm := _contact_arm(point, normal)
	var contact_speed := velocity + spin.cross(arm)
	var closing := contact_speed.dot(normal)
	if closing < 0.0:
		_push_away(arm, normal, contact_speed, closing)
	spin *= exp(-ROLLING_LOSS * delta)


func reach() -> float:
	return half_size.length()


func is_round() -> bool:
	return is_equal_approx(half_size.x, half_size.y) and half_size.z > half_size.x


func height_along(normal: Vector3) -> float:
	var local := normal * turn
	if is_round():
		var across := Vector2(local.x, local.y).length()
		return across * half_size.x + absf(local.z) * half_size.z
	return local.abs().dot(half_size)


func can_rest() -> bool:
	if _seconds_since_touch > LONGEST_ROLL and _calm_seconds > 0.0:
		return true
	return _calm_seconds >= CALM_SECONDS


func resting_turn() -> Basis:
	var thinnest := half_size.min_axis_index()
	var up_side := turn[thinnest]
	if is_round():
		up_side = _side_facing(ground_normal)
	if up_side.dot(ground_normal) < 0.0:
		up_side = -up_side
	var axis := up_side.cross(ground_normal)
	if axis.length() < 0.0001:
		return turn
	var angle := up_side.angle_to(ground_normal)
	return Basis(axis.normalized(), angle) * turn


func resting_center() -> Vector3:
	var above := (center - ground_point).dot(ground_normal)
	return center + ground_normal * (half_size[half_size.min_axis_index()] - above)


func _side_facing(normal: Vector3) -> Vector3:
	var flat_up := normal - turn.z * normal.dot(turn.z)
	if flat_up.length() < 0.0001:
		return turn.x
	return flat_up.normalized()


func _remember_ground(point: Vector3, normal: Vector3, delta: float) -> void:
	_has_touched = true
	ground_normal = normal
	ground_point = point
	var edge_speed := spin.length() * reach()
	if velocity.length() < RESTS_BELOW_SPEED and edge_speed < RESTS_BELOW_EDGE_SPEED:
		_calm_seconds += delta * 1.5
	elif _seconds_since_touch > LONGEST_ROLL:
		_calm_seconds += delta


func _push_away(arm: Vector3, normal: Vector3, contact_speed: Vector3, closing: float) -> void:
	var bounce := bounciness
	if closing > -SLOWEST_BOUNCE:
		bounce = 0.0
	var push := -(1.0 + bounce) * closing / _resistance(arm, normal)
	_apply(normal * push, arm)
	var sliding := contact_speed - normal * closing
	if sliding.length() < 0.0001:
		return
	var direction := sliding.normalized()
	var full_stop := sliding.length() / _resistance(arm, direction)
	_apply(-direction * minf(full_stop, FRICTION * push), arm)


func _apply(impulse: Vector3, arm: Vector3) -> void:
	velocity += impulse
	spin += _turning(arm.cross(impulse))


func _resistance(arm: Vector3, direction: Vector3) -> float:
	var turning := _turning(arm.cross(direction))
	return 1.0 + turning.cross(arm).dot(direction)


func _turning(torque: Vector3) -> Vector3:
	var squares := half_size * half_size
	var inertia := (
		Vector3(squares.y + squares.z, squares.x + squares.z, squares.x + squares.y) / 3.0
	)
	return turn * ((torque * turn) / inertia)


func _lowest_height(point: Vector3, normal: Vector3) -> float:
	return (center - point).dot(normal) - height_along(normal)


func _contact_arm(point: Vector3, normal: Vector3) -> Vector3:
	var total := Vector3.ZERO
	var touching := 0
	for arm: Vector3 in _lowest_arms(normal):
		var height := (center + arm - point).dot(normal)
		if height <= CORNER_CONTACT_SLACK:
			total += arm
			touching += 1
	if touching == 0:
		return -normal * height_along(normal)
	return total / touching


func _lowest_arms(normal: Vector3) -> PackedVector3Array:
	var arms := PackedVector3Array()
	if is_round():
		var rim := -_side_facing(normal) * half_size.x
		arms.append(rim + turn.z * half_size.z)
		arms.append(rim - turn.z * half_size.z)
		return arms
	for corner: int in 8:
		arms.append(turn * (half_size * _corner_signs(corner)))
	return arms


static func _corner_signs(corner: int) -> Vector3:
	var signs := Vector3(-1.0, -1.0, -1.0)
	if corner & 1:
		signs.x = 1.0
	if corner & 2:
		signs.y = 1.0
	if corner & 4:
		signs.z = 1.0
	return signs

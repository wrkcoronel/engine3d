class_name GunFearTremble
extends RefCounted

const FEAR_STARTS_AT := 0.08
const FAST_HERTZ := Vector3(7.1, 7.6, 8.3)
const SLOW_HERTZ := Vector3(1.15, 1.6, 0.9)
const FAST_POSITION := Vector3(0.007, 0.0085, 0.003)
const SLOW_POSITION := Vector3(0.014, 0.014, 0.006)
const FAST_TURN := Vector3(0.075, 0.062, 0.05)
const SLOW_TURN := Vector3(0.055, 0.085, 0.035)
const DROOP_POSITION := Vector3(0.0, -0.022, 0.006)
const DROOP_TURN := Vector3(-0.07, 0.0, 0.03)
const DROOP_SECONDS := 1.5
const SHORTEST_CALM := 2.5
const LONGEST_CALM := 6.0
const DROOP_FEAR := 0.45
const SURGE_PER_FEAR_RISE := 2.2
const SURGE_FADE_SPEED := 0.8
const SURGE_GAIN := 0.6
const FOLLOW_SPEED := 4.0
const AIMED_SHARE := 0.36
const SMALL_PARTS_SHARE := 0.38
const LARGEST_SHIFT := 0.045
const LARGEST_TURN := 0.185
const LARGEST_SPEED := 0.225
const LARGEST_TURN_SPEED := 1.74
const SCOPE_TURN := Vector2(0.011, 0.014)
const SCOPE_FAST_SHARE := 0.3
const FINGER_DEGREES := 7.0

var strength := 0.0
var position := Vector3.ZERO
var rotation := Vector3.ZERO

var _time := 0.0
var _surge := 0.0
var _last_fear := 0.0
var _droop_clock := DROOP_SECONDS
var _next_droop := SHORTEST_CALM
var _noise := FastNoiseLite.new()
var _random := RandomNumberGenerator.new()
var _is_swaying_scope := false


func _init() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0


func update(delta: float, fear: float, aim_amount: float, small_parts_amount: float) -> void:
	_time += delta
	_follow_fear(delta, fear)
	_follow_droop(delta, fear)
	var share := lerpf(1.0, AIMED_SHARE, aim_amount)
	share *= lerpf(1.0, SMALL_PARTS_SHARE, small_parts_amount)
	var power := strength * share
	var fast := _fast_wave() * (1.0 + _surge * SURGE_GAIN)
	var slow := _slow_wave()
	var droop := sin(PI * clampf(_droop_clock / DROOP_SECONDS, 0.0, 1.0))
	droop = droop * droop
	var shift := (fast * FAST_POSITION + slow * SLOW_POSITION + DROOP_POSITION * droop) * power
	var turn := (fast * FAST_TURN + slow * SLOW_TURN + DROOP_TURN * droop) * power
	var wanted_position := shift.limit_length(LARGEST_SHIFT)
	var wanted_rotation := turn.limit_length(LARGEST_TURN)
	position = position.move_toward(wanted_position, LARGEST_SPEED * delta)
	rotation = rotation.move_toward(wanted_rotation, LARGEST_TURN_SPEED * delta)


func sights_shift(scoped: bool) -> Transform3D:
	if scoped:
		return Transform3D.IDENTITY
	return Transform3D(Basis.from_euler(rotation), position)


func sway_scope(camera: Camera3D, scoped: bool) -> void:
	if not scoped:
		if _is_swaying_scope:
			camera.rotation = Vector3.ZERO
		_is_swaying_scope = false
		return
	_is_swaying_scope = true
	var fast := _fast_wave() * SCOPE_FAST_SHARE
	var slow := _slow_wave()
	camera.rotation.x = (slow.x + fast.x) * SCOPE_TURN.x * strength
	camera.rotation.y = (slow.y + fast.y) * SCOPE_TURN.y * strength


func shiver(hands: Array[HeldHand]) -> void:
	if strength <= 0.0:
		return
	for side: int in hands.size():
		var bends := hands[side].finger_bends.duplicate()
		for finger: int in bends.size():
			var twitch := _noise.get_noise_2d(_time * 5.0, 20.0 + side * 7.0 + finger)
			bends[finger] += Vector3(0.2, 1.0, 0.6) * twitch * FINGER_DEGREES * strength
		hands[side].finger_bends = bends


func _follow_fear(delta: float, fear: float) -> void:
	var rise := maxf(fear - _last_fear, 0.0)
	_last_fear = fear
	_surge = minf(_surge + rise * SURGE_PER_FEAR_RISE, 1.0)
	_surge = move_toward(_surge, 0.0, delta * SURGE_FADE_SPEED)
	var wanted := clampf(inverse_lerp(FEAR_STARTS_AT, 1.0, fear), 0.0, 1.0)
	strength = move_toward(strength, wanted, delta * FOLLOW_SPEED)


func _follow_droop(delta: float, fear: float) -> void:
	_droop_clock = minf(_droop_clock + delta, DROOP_SECONDS)
	if fear < DROOP_FEAR:
		return
	_next_droop -= delta
	if _next_droop > 0.0:
		return
	_droop_clock = 0.0
	_next_droop = DROOP_SECONDS + _random.randf_range(SHORTEST_CALM, LONGEST_CALM)


func _fast_wave() -> Vector3:
	return Vector3(
		_uneven_sine(FAST_HERTZ.x, 1.0),
		_uneven_sine(FAST_HERTZ.y, 2.0),
		_uneven_sine(FAST_HERTZ.z, 3.0)
	)


func _slow_wave() -> Vector3:
	return Vector3(
		_uneven_sine(SLOW_HERTZ.x, 4.0),
		_uneven_sine(SLOW_HERTZ.y, 5.0),
		_uneven_sine(SLOW_HERTZ.z, 6.0)
	)


func _uneven_sine(hertz: float, channel: float) -> float:
	var wander := _noise.get_noise_2d(_time * 1.3, channel * 11.0) * 2.5
	var swell := 0.65 + 0.35 * _noise.get_noise_2d(_time * 1.9, channel * 17.0)
	return sin(TAU * hertz * _time + wander) * swell

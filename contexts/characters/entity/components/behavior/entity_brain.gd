class_name EntityBrain
extends RefCounted

const CHASE_LOST := 28.0
const CHASE_MAX := 35.0
const WINDUP := 0.4
const RECOVERY := 0.85
const STRIKE_RANGE := 2.3
const REACH := 2.8

var mode: EntityState.Mode = EntityState.Mode.VANISHED
var mode_timer := 3.0
var watched_seconds := 0.0
var wants_relocate := false
var triggered_glitch_flash := false
var triggered_attack_strike := false
var attack_time := -1.0
var attack_kind := 0
var behind := false
var ambush := false
var relentless := false
var rest_time := 0.0
var _cooldown := 0.0
var _sequence := 0
var _lost_time := 0.0


func advance(
	delta: float, distance: float, seen: bool, random: RandomNumberGenerator, clear := true
) -> void:
	wants_relocate = false
	triggered_glitch_flash = false
	triggered_attack_strike = false
	mode_timer = maxf(0.0, mode_timer - delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	if mode == EntityState.Mode.VANISHED:
		if mode_timer <= 0.0:
			wants_relocate = true
			behind = ambush or random.randf() < 0.45
			mode = EntityState.Mode.STALK if behind else EntityState.Mode.STARE
			mode_timer = random.randf_range(0.55, 1.2) if ambush else random.randf_range(2.0, 4.0)
			ambush = false
		return
	if distance < 4.0 and clear:
		relentless = true
	if mode == EntityState.Mode.STALK:
		if seen and distance > 6.0:
			mode = EntityState.Mode.STARE
			mode_timer = random.randf_range(0.5, 0.9)
			watched_seconds = 0.0
		elif mode_timer <= 0.0 or distance < 8.0:
			_charge()
	elif mode == EntityState.Mode.STARE:
		watched_seconds = watched_seconds + delta if seen else 0.0
		if distance < 7.0 or watched_seconds >= 2.2 or (seen and mode_timer <= 0.0):
			_charge()
		elif mode_timer <= 0.0:
			mode = EntityState.Mode.STALK
			mode_timer = 2.0
	if mode != EntityState.Mode.ATTACK:
		return
	if rest_time > 0.0:
		rest_time -= delta
		return
	_lost_time = _lost_time + delta if distance > CHASE_LOST else 0.0
	if attack_time < 0.0:
		if _lost_time >= 2.0 or (mode_timer <= 0.0 and not relentless and distance > 3.5):
			disappear(
				random.randf_range(1.5, 3.0) if _lost_time > 0 else random.randf_range(6.0, 9.0)
			)
			ambush = random.randf() < 0.6
			return
		if distance <= STRIKE_RANGE and clear and _cooldown <= 0.0:
			attack_kind = _sequence % 3
			_sequence += 1
			attack_time = 0.0
			_cooldown = 1.4
		return
	var previous := attack_time
	attack_time += delta
	if previous < WINDUP and attack_time >= WINDUP and distance <= REACH and clear:
		triggered_attack_strike = true
		triggered_glitch_flash = true
	if attack_time >= WINDUP + RECOVERY:
		attack_time = -1.0


func _charge() -> void:
	mode = EntityState.Mode.ATTACK
	mode_timer = CHASE_MAX
	triggered_glitch_flash = true


func rest(seconds: float) -> void:
	if mode != EntityState.Mode.ATTACK:
		return
	triggered_attack_strike = false
	attack_time = -1.0
	rest_time = seconds


func provoke() -> void:
	if mode == EntityState.Mode.STARE or mode == EntityState.Mode.STALK:
		_charge()


func react_to_hit(random: RandomNumberGenerator) -> void:
	if mode != EntityState.Mode.VANISHED:
		disappear(
			random.randf_range(EntityState.MIN_VANISH_SECONDS, EntityState.MAX_VANISH_SECONDS)
		)
		triggered_glitch_flash = true


func disappear(seconds: float) -> void:
	mode = EntityState.Mode.VANISHED
	mode_timer = seconds
	attack_time = -1.0
	_cooldown = 0.0
	rest_time = 0.0
	_lost_time = 0.0
	relentless = false
	watched_seconds = 0.0
	ambush = false
	wants_relocate = false
	triggered_glitch_flash = false
	triggered_attack_strike = false

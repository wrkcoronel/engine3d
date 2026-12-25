class_name EngineTrouble
extends RefCounted

const SMOKE_STARTS_AT := 0.45
const SMOKE_IS_THICK_AT := 0.95
const WEAKENS_AT := 0.55
const DIES_AT := 1.12
const WEAKEST_POWER := 0.3
const COUGH_FREQUENCY := 5.5
const COUGH_STRENGTH := 0.75
const PATIENCE_SECONDS := 150.0
const STOPPED_SPEED := 0.4
const OFF_THE_ROAD := 4.2

var share := 0.0
var is_dead := false

var _start_along := 0.0
var _drive_length := 1.0
var _clock := 0.0


func _init(start_along: float, mouth_along: float) -> void:
	_start_along = start_along
	_drive_length = mouth_along - start_along


func advance(along: float, road_distance: float, speed: float, delta: float) -> void:
	_clock += delta
	var driven_share := (along - _start_along) / _drive_length
	var waited_share := _clock / PATIENCE_SECONDS
	share = maxf(share, maxf(driven_share, waited_share))
	if share >= DIES_AT:
		is_dead = true
	if has_started() and road_distance > OFF_THE_ROAD and speed < STOPPED_SPEED:
		is_dead = true


func has_started() -> bool:
	return share >= WEAKENS_AT


func smoke() -> float:
	return smoothstep(SMOKE_STARTS_AT, SMOKE_IS_THICK_AT, share)


func cough() -> float:
	if is_dead or not has_started():
		return 0.0
	var beat := sin(_clock * COUGH_FREQUENCY) * sin(_clock * COUGH_FREQUENCY * 0.37)
	return maxf(beat, 0.0)


func power() -> float:
	if is_dead:
		return 0.0
	var weakness := smoothstep(WEAKENS_AT, SMOKE_IS_THICK_AT, share)
	var strength := lerpf(1.0, WEAKEST_POWER, weakness)
	return strength * (1.0 - cough() * COUGH_STRENGTH)

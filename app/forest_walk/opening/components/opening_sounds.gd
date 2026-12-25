class_name OpeningSounds
extends Node

const ENGINE := preload("res://app/forest_walk/opening/sounds/old_engine_loop.wav")
const STEAM := preload("res://app/forest_walk/opening/sounds/steam_loop.wav")
const DOOR := preload("res://app/forest_walk/opening/sounds/car_door.wav")
const SILENCE := -60.0
const ENGINE_VOLUME := -9.0
const STEAM_VOLUME := -17.0
const IDLE_PITCH := 0.55
const CRUISE_PITCH := 1.25
const COUGH_PITCH_DROP := 0.3
const DYING_PITCH := 0.2
const DYING_SECONDS := 1.3
const STEAM_FADE_SECONDS := 2.0
const LATCH_SECONDS := 0.6
const SLAM_STARTS_AT := 0.93

var _engine: AudioStreamPlayer
var _steam: AudioStreamPlayer
var _door := AudioStreamPlayer.new()


func _ready() -> void:
	_engine = _add_loop(ENGINE)
	_steam = _add_loop(STEAM)
	_door.stream = DOOR
	add_child(_door)


func follow(speed_share: float, cough: float, smoke: float) -> void:
	var healthy_pitch := lerpf(IDLE_PITCH, CRUISE_PITCH, clampf(speed_share, 0.0, 1.0))
	_engine.pitch_scale = healthy_pitch * (1.0 - cough * COUGH_PITCH_DROP)
	_engine.volume_db = ENGINE_VOLUME - cough * 5.0
	_steam.volume_db = linear_to_db(maxf(smoke, 0.001)) + STEAM_VOLUME


func let_engine_die() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_engine, "pitch_scale", DYING_PITCH, DYING_SECONDS)
	tween.tween_property(_engine, "volume_db", SILENCE, DYING_SECONDS)


func unlatch_the_door() -> void:
	_door.play()
	await get_tree().create_timer(LATCH_SECONDS).timeout
	_door.stop()


func shut_the_door() -> void:
	_door.play(SLAM_STARTS_AT)


func fade_steam() -> void:
	_engine.stop()
	var tween := create_tween()
	tween.tween_property(_steam, "volume_db", SILENCE, STEAM_FADE_SECONDS)


func _add_loop(recording: AudioStreamWAV) -> AudioStreamPlayer:
	recording.loop_mode = AudioStreamWAV.LOOP_FORWARD
	recording.loop_end = roundi(recording.get_length() * recording.mix_rate)
	var player := AudioStreamPlayer.new()
	player.stream = recording
	player.volume_db = SILENCE
	add_child(player)
	player.play()
	return player

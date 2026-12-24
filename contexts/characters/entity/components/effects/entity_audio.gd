class_name EntityAudio
extends Node3D

const STEPS: Array[AudioStream] = [
	preload("res://contexts/characters/entity/sounds/hunter_step_1.wav"),
	preload("res://contexts/characters/entity/sounds/hunter_step_2.wav"),
	preload("res://contexts/characters/entity/sounds/hunter_step_3.wav"),
]
const GROWL := preload("hunter_growl.wav")
const SCARE := preload("hunter_susto.wav")
const VOICE_HEARD_FROM := 38.0
const LOUDEST_VOICE := -5.0
const STEPS_HEARD_FROM := 32.0
const STEPS_LOUDNESS := 7.0
const STEP_PITCH_VARIATION := 1.1
const CHASE_PITCH := 0.68
const HURT_PITCH := 0.95
const DEATH_PITCH := 0.5
const PITCH_VARIATION := 0.05
const SCARE_VOLUME := -5.0

var _voice := AudioStreamPlayer3D.new()
var _feet := AudioStreamPlayer3D.new()
var _scare := AudioStreamPlayer.new()


func _ready() -> void:
	_voice.max_distance = VOICE_HEARD_FROM
	_voice.max_db = LOUDEST_VOICE
	_feet.stream = _step_variations()
	_feet.max_distance = STEPS_HEARD_FROM
	_feet.unit_size = STEPS_LOUDNESS
	_feet.max_polyphony = STEPS.size()
	_scare.stream = SCARE
	_scare.volume_db = SCARE_VOLUME
	add_child(_voice)
	add_child(_feet)
	add_child(_scare)


func step() -> void:
	_feet.play()


func start_chase() -> void:
	_say(GROWL, CHASE_PITCH)
	_scare.play()


func stop_growling() -> void:
	_voice.stop()


func attack() -> void:
	_say(GROWL, CHASE_PITCH)


func hurt() -> void:
	_say(GROWL, HURT_PITCH)


func die() -> void:
	_say(GROWL, DEATH_PITCH)


func silence() -> void:
	_voice.stop()
	_feet.stop()
	_scare.stop()


func _say(recording: AudioStream, pitch: float) -> void:
	var lowest := pitch - PITCH_VARIATION
	var highest := pitch + PITCH_VARIATION
	_voice.stream = recording
	_voice.pitch_scale = randf_range(lowest, highest)
	_voice.play()


static func _step_variations() -> AudioStreamRandomizer:
	var variations := AudioStreamRandomizer.new()
	variations.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	variations.random_pitch = STEP_PITCH_VARIATION
	for recording: AudioStream in STEPS:
		variations.add_stream(-1, recording)
	return variations

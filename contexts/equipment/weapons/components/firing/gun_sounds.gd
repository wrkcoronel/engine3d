class_name GunSounds
extends Node

const PITCH_VARIATION := 0.04
const LOWEST_TAP_PITCH := 0.7
const HIGHEST_TAP_PITCH := 0.85
const RELOAD_SOUNDS := {
	WeaponStats.Action.PISTOL_SLIDE:
	preload("res://contexts/equipment/weapons/models/pistol_1911/sounds/pistol_reload.wav"),
	WeaponStats.Action.CARBINE_BOLT:
	preload("res://contexts/equipment/weapons/models/carbine_22/sounds/carbine_reload.wav"),
	WeaponStats.Action.RIFLE_BOLT:
	preload("res://contexts/equipment/weapons/models/hunting_rifle/sounds/rifle_reload.wav"),
}

@onready var reload: AudioStreamPlayer = $Reload
@onready var empty_click: AudioStreamPlayer = $EmptyClick
@onready var switch: AudioStreamPlayer = $Switch
@onready var shell_in: AudioStreamPlayer = $ShellIn
@onready var pump: AudioStreamPlayer = $Pump
@onready var tap: AudioStreamPlayer = $Tap


static func play_shot(shot_sound: AudioStreamPlayer) -> void:
	var lowest_pitch := 1.0 - PITCH_VARIATION
	var highest_pitch := 1.0 + PITCH_VARIATION
	shot_sound.pitch_scale = randf_range(lowest_pitch, highest_pitch)
	shot_sound.play()


func play_tap() -> void:
	tap.pitch_scale = randf_range(LOWEST_TAP_PITCH, HIGHEST_TAP_PITCH)
	tap.play()


func play_reload(action: WeaponStats.Action, slowness := 1.0) -> void:
	reload.stream_paused = false
	reload.pitch_scale = 1.0 / slowness
	reload.stream = RELOAD_SOUNDS[action] as AudioStream
	reload.play()

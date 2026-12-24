class_name ForestAmbience
extends Node

const CRICKETS := preload("res://contexts/scenery/sunlit_forest/sounds/crickets.ogg")
const WIND := preload("res://contexts/scenery/sunlit_forest/sounds/wind.ogg")
const CRICKETS_VOLUME := -14.0
const WIND_VOLUME := -22.0
const SILENCED_CRICKETS := -60.0
const CALM_FEAR := 0.25
const SECONDS_TO_HUSH := 0.8
const SECONDS_TO_SING_AGAIN := 6.0

var _crickets: AudioStreamPlayer
var _hush := 0.0


func _ready() -> void:
	_crickets = _add_loop(CRICKETS, CRICKETS_VOLUME)
	_add_loop(WIND, WIND_VOLUME)


func _process(delta: float) -> void:
	var rig := PlayerRig.find(get_tree())
	if rig == null:
		return
	_hush = hush_after(_hush, rig.fear, delta)
	_crickets.volume_db = lerpf(CRICKETS_VOLUME, SILENCED_CRICKETS, _hush)


static func hush_after(hush: float, fear: float, delta: float) -> float:
	if fear > CALM_FEAR:
		return move_toward(hush, 1.0, delta / SECONDS_TO_HUSH)
	return move_toward(hush, 0.0, delta / SECONDS_TO_SING_AGAIN)


func _add_loop(recording: AudioStreamOggVorbis, volume: float) -> AudioStreamPlayer:
	recording.loop = true
	var player := AudioStreamPlayer.new()
	player.stream = recording
	player.volume_db = volume
	add_child(player)
	player.play()
	return player

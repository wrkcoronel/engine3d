class_name BodyFallSound
extends AudioStreamPlayer

const BODY_FALL := preload("res://contexts/characters/player/sounds/body_fall.wav")
const FALL_VOLUME := -3.0


func bind(captivity: PlayerCaptivity) -> void:
	stream = BODY_FALL
	volume_db = FALL_VOLUME
	captivity.landed.connect(play)

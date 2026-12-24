class_name CampfireSound
extends AudioStreamPlayer3D

const CRACKLE := preload("res://contexts/scenery/campfire/sounds/fire.ogg")
const HEARD_FROM := 24.0
const FULL_VOLUME_WITHIN := 3.0


func _ready() -> void:
	var crackle: AudioStreamOggVorbis = CRACKLE
	crackle.loop = true
	stream = crackle
	max_distance = HEARD_FROM
	unit_size = FULL_VOLUME_WITHIN
	play()

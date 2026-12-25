class_name BodyFallSound
extends AudioStreamPlayer

const FOREST_FALL := preload("res://contexts/characters/player/sounds/body_fall_forest.wav")
const ROAD_FALL := preload("res://contexts/characters/player/sounds/body_fall_road.wav")
const FALL_VOLUME := -3.0


func bind(body: CharacterBody3D, captivity: PlayerCaptivity) -> void:
	volume_db = FALL_VOLUME
	captivity.landed.connect(_hit_the_ground.bind(body))


func _hit_the_ground(body: CharacterBody3D) -> void:
	stream = FOREST_FALL
	if PlayerFootsteps.is_hard_ground(body):
		stream = ROAD_FALL
	play()

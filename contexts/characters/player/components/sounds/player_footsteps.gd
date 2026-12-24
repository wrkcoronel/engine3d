class_name PlayerFootsteps
extends AudioStreamPlayer

const FOREST_STEPS: Array[AudioStream] = [
	preload("res://contexts/characters/player/sounds/step_forest_1.wav"),
	preload("res://contexts/characters/player/sounds/step_forest_2.wav"),
	preload("res://contexts/characters/player/sounds/step_forest_3.wav"),
	preload("res://contexts/characters/player/sounds/step_forest_4.wav"),
	preload("res://contexts/characters/player/sounds/step_forest_5.wav"),
	preload("res://contexts/characters/player/sounds/step_forest_6.wav"),
]
const ROAD_STEPS: Array[AudioStream] = [
	preload("res://contexts/characters/player/sounds/step_road_1.wav"),
	preload("res://contexts/characters/player/sounds/step_road_2.wav"),
	preload("res://contexts/characters/player/sounds/step_road_3.wav"),
	preload("res://contexts/characters/player/sounds/step_road_4.wav"),
	preload("res://contexts/characters/player/sounds/step_road_5.wav"),
	preload("res://contexts/characters/player/sounds/step_road_6.wav"),
]
const HARD_GROUND := "chao_duro"
const PITCH_VARIATION := 1.08
const VOLUME_VARIATION := 2.0
const SLOWEST_STEP := 0.5
const SHORTEST_STRIDE := 0.55
const STRIDE_PER_SPEED := 0.2
const QUIETEST_SPEED := 1.7
const LOUDEST_SPEED := 6.0
const QUIETEST_VOLUME := -27.0
const LOUDEST_VOLUME := -10.0
const LANDING_VOLUME := -8.0

var _forest_steps := _variations_of(FOREST_STEPS)
var _road_steps := _variations_of(ROAD_STEPS)
var _travelled := 0.0
var _was_on_floor := true


func advance(body: CharacterBody3D, is_quiet: bool, delta: float) -> void:
	var is_on_floor := body.is_on_floor()
	var has_landed := is_on_floor and not _was_on_floor
	_was_on_floor = is_on_floor
	if is_quiet or not is_on_floor:
		return
	if has_landed:
		_step(body, LANDING_VOLUME)
		return
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	if speed < SLOWEST_STEP:
		_travelled = 0.0
		return
	_travelled += speed * delta
	if _travelled >= stride_at(speed):
		_step(body, volume_at(speed))


static func stride_at(speed: float) -> float:
	return SHORTEST_STRIDE + speed * STRIDE_PER_SPEED


static func volume_at(speed: float) -> float:
	return clampf(
		remap(speed, QUIETEST_SPEED, LOUDEST_SPEED, QUIETEST_VOLUME, LOUDEST_VOLUME),
		QUIETEST_VOLUME,
		LOUDEST_VOLUME
	)


static func is_hard_ground(body: CharacterBody3D) -> bool:
	var feet := body.global_position
	var below := feet + Vector3.DOWN * 1.5
	var ray := PhysicsRayQueryParameters3D.create(feet, below, body.collision_mask)
	ray.exclude = [body.get_rid()]
	var ground := body.get_world_3d().direct_space_state.intersect_ray(ray)
	if ground.is_empty():
		return false
	var surface := ground.collider as Node
	return surface != null and surface.is_in_group(HARD_GROUND)


func _step(body: CharacterBody3D, volume: float) -> void:
	_travelled = 0.0
	stream = _forest_steps
	if is_hard_ground(body):
		stream = _road_steps
	volume_db = volume
	play()


static func _variations_of(recordings: Array[AudioStream]) -> AudioStreamRandomizer:
	var variations := AudioStreamRandomizer.new()
	variations.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	variations.random_pitch = PITCH_VARIATION
	variations.random_volume_offset_db = VOLUME_VARIATION
	for recording: AudioStream in recordings:
		variations.add_stream(-1, recording)
	return variations

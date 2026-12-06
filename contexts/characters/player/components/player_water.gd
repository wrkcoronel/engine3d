class_name PlayerWater
extends RefCounted

const WADE_MIN_DEPTH := 0.1
const SWIM_MIN_DEPTH := 0.85
const MIN_SPEED_MULTIPLIER := 0.52
const SWIM_UP_SPEED := 3.2
const DIVE_SPEED := -2.2
const BUOYANCY_ACCEL := 7.5
const WATER_VERTICAL_DRAG := 4.0
const TARGET_FLOAT_DEPTH := 1.05
const RIPPLE_INTERVAL := 0.14
const STEP_SOUND_INTERVAL := 0.42
const LENS_DRY_SECONDS := 3.2
const UNDERWATER_CUTOFF_HZ := 550.0
const WET_LENS_SHADER_PATH := "res://contexts/characters/player/materials/wet_lens.gdshader"
const UNDERWATER_TINT := Color(0.06, 0.36, 0.48, 0.38)

var _overlay_layer: CanvasLayer
var _tint_rect: ColorRect
var _wet_lens_material: ShaderMaterial
var _was_in_water := false
var _was_underwater := false
var _ripple_timer := 0.0
var _step_sound_timer := 0.0
var _lens_wetness := 0.0
var _lens_time := 0.0
var _lowpass_effect_index := -1


static func submersion_depth(feet_y: float, water_surface_y: float) -> float:
	if is_nan(water_surface_y):
		return 0.0
	return maxf(water_surface_y - feet_y, 0.0)


static func is_wading(depth: float) -> bool:
	return depth > WADE_MIN_DEPTH


static func is_swimming(depth: float) -> bool:
	return depth >= SWIM_MIN_DEPTH


static func speed_multiplier(depth: float) -> float:
	if not is_wading(depth):
		return 1.0
	var ratio := clampf(depth / SWIM_MIN_DEPTH, 0.0, 1.0)
	return lerpf(1.0, MIN_SPEED_MULTIPLIER, ratio)


static func vertical_velocity(
	current_y: float, depth: float, swim_up: bool, dive: bool, delta: float
) -> float:
	if swim_up:
		return lerpf(current_y, SWIM_UP_SPEED, clampf(6.0 * delta, 0.0, 1.0))
	if dive:
		return lerpf(current_y, DIVE_SPEED, clampf(6.0 * delta, 0.0, 1.0))
	var depth_error := depth - TARGET_FLOAT_DEPTH
	var next_y := current_y + depth_error * BUOYANCY_ACCEL * delta
	var drag := exp(-WATER_VERTICAL_DRAG * delta)
	return next_y * drag


static func update_wetness(
	current_wetness: float, camera_underwater: bool, was_underwater: bool, delta: float
) -> float:
	if camera_underwater:
		return 0.0
	if was_underwater:
		return 1.0
	return maxf(current_wetness - delta / LENS_DRY_SECONDS, 0.0)


static func find_volume_at(tree: SceneTree, world_point: Vector3) -> PoolWaterVolume:
	if tree == null:
		return null
	for node: Node in tree.get_nodes_in_group(PoolWaterVolume.GROUP_NAME):
		var volume := node as PoolWaterVolume
		if volume != null and volume.contains_point(world_point):
			return volume
	return null


func setup_overlay(parent: Node) -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "UnderwaterOverlay"
	_overlay_layer.layer = 5
	_tint_rect = ColorRect.new()
	_tint_rect.color = UNDERWATER_TINT
	_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint_rect.visible = false
	_overlay_layer.add_child(_tint_rect)
	var wet_rect := ColorRect.new()
	wet_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wet_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shader := load(WET_LENS_SHADER_PATH) as Shader
	_wet_lens_material = ShaderMaterial.new()
	_wet_lens_material.shader = shader
	wet_rect.material = _wet_lens_material
	_overlay_layer.add_child(wet_rect)
	parent.add_child(_overlay_layer)
	parent.tree_exiting.connect(_restore_audio_bus)


func update_interaction(
	volume: PoolWaterVolume,
	world_position: Vector3,
	horizontal_speed: float,
	camera_y: float,
	delta: float
) -> void:
	var in_water := volume != null
	_update_wake_and_steps(volume, in_water, world_position, horizontal_speed, delta)
	var camera_underwater := in_water and camera_y < volume.surface_y()
	_lens_wetness = update_wetness(_lens_wetness, camera_underwater, _was_underwater, delta)
	_lens_time += delta
	_was_underwater = camera_underwater
	_was_in_water = in_water
	_apply_screen_and_audio(camera_underwater)


func _update_wake_and_steps(
	volume: PoolWaterVolume,
	in_water: bool,
	world_position: Vector3,
	horizontal_speed: float,
	delta: float
) -> void:
	if in_water and not _was_in_water:
		volume.splash_at(world_position, 1.35)
		_ripple_timer = 0.0
		_step_sound_timer = 0.0
		return
	if not in_water or horizontal_speed <= 0.35:
		return
	_ripple_timer += delta
	if _ripple_timer >= RIPPLE_INTERVAL:
		_ripple_timer = 0.0
		volume.add_ripple(world_position, clampf(horizontal_speed * 0.25, 0.35, 0.9))
	_step_sound_timer += delta
	if _step_sound_timer >= STEP_SOUND_INTERVAL:
		_step_sound_timer = 0.0
		var surface_pos := Vector3(world_position.x, volume.surface_y(), world_position.z)
		WaterSplash.play_step_at(volume, surface_pos, clampf(horizontal_speed * 0.28, 0.3, 1.0))


func _apply_screen_and_audio(camera_underwater: bool) -> void:
	if _tint_rect != null:
		_tint_rect.visible = camera_underwater
	if _wet_lens_material != null:
		_wet_lens_material.set_shader_parameter("wetness", _lens_wetness)
		_wet_lens_material.set_shader_parameter("droplet_time", _lens_time)
	_set_underwater_audio(camera_underwater)


func _set_underwater_audio(enabled: bool) -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus < 0:
		return
	if enabled and _lowpass_effect_index < 0:
		var effect := AudioEffectLowPassFilter.new()
		effect.cutoff_hz = UNDERWATER_CUTOFF_HZ
		AudioServer.add_bus_effect(master_bus, effect)
		_lowpass_effect_index = AudioServer.get_bus_effect_count(master_bus) - 1
	elif not enabled and _lowpass_effect_index >= 0:
		_restore_audio_bus()


func _restore_audio_bus() -> void:
	if _lowpass_effect_index < 0:
		return
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0 and _lowpass_effect_index < AudioServer.get_bus_effect_count(master_bus):
		AudioServer.remove_bus_effect(master_bus, _lowpass_effect_index)
	_lowpass_effect_index = -1

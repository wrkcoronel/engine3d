extends Node3D

const START_DISTANCE := 40.0
const SHADOW_ATLAS_SIZE := 4096
const RENDER_SCALE := 0.77
const UPSCALE_SHARPNESS := 0.4
const CAMERA_FIELD_OF_VIEW := 65.0

@onready var _forest: SunlitForest = $SunlitForest
@onready var _campfire: Node3D = $Campfire
@onready var _player: CharacterBody3D = $Player
@onready var _camera: Camera3D = $Player/Head/Camera


func _ready() -> void:
	_campfire.global_position = _forest.clearing_position()
	_player.global_transform = _forest.standing_transform(START_DISTANCE)
	_player.reset_physics_interpolation()
	_camera.fov = CAMERA_FIELD_OF_VIEW
	_raise_image_quality()
	MuzzleSmoke.set_glow_strength(0.0)


func _exit_tree() -> void:
	MuzzleSmoke.set_glow_strength(1.0)


func _raise_image_quality() -> void:
	var viewport := get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	viewport.scaling_3d_scale = RENDER_SCALE
	viewport.fsr_sharpness = UPSCALE_SHARPNESS
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_ATLAS_SIZE, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	)

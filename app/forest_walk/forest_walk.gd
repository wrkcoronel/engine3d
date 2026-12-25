extends Node3D

const START_DISTANCE := 288.5
const SHADOW_ATLAS_SIZE := 4096
const RENDER_SCALE := 0.77
const UPSCALE_SHARPNESS := 0.4
const CAMERA_FIELD_OF_VIEW := 65.0
const QUIET_START_SECONDS := 12.0
const TRAIL_LAMP_DISTANCES: Array[float] = [314.5, 337.5, 360.5]
const TRAIL_LAMP_SIDE := 2.1
const DUSK_SCENE := preload("res://contexts/scenery/sunlit_forest/dusk_atmosphere.tscn")

static var _opening_was_seen := false

var _dusk: Node3D
var _night_environment: Environment

@onready var _forest: SunlitForest = $SunlitForest
@onready var _campfire: Node3D = $Campfire
@onready var _street: Street = $Street
@onready var _player: CharacterBody3D = $Player
@onready var _entity: SpectralEntity = $Entity
@onready var _camera: Camera3D = $Player/Head/Camera
@onready var _opening: OpeningDrive = $Opening
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _night: WorldEnvironment = $Atmosphere/WorldEnvironment


func _ready() -> void:
	_campfire.global_position = _forest.clearing_position()
	_open_the_street()
	_player.global_transform = _forest.standing_transform(START_DISTANCE)
	_player.reset_physics_interpolation()
	_wake_the_hunter()
	_camera.fov = CAMERA_FIELD_OF_VIEW
	_raise_image_quality()
	MuzzleSmoke.set_glow_strength(0.0)
	var road := _forest.road()
	_opening.park(road, OpeningRoute.new(road, _forest.trail(), _forest.ground_height_at))
	_pause_menu.restart_requested.connect(_forget_the_opening)
	if _is_the_game_itself() and not _opening_was_seen:
		play_opening()


func play_opening() -> void:
	_opening_was_seen = true
	_entity.set_entity_enabled(false)
	_night_environment = _night.environment
	_night.environment = null
	_dusk = DUSK_SCENE.instantiate() as Node3D
	add_child(_dusk)
	_opening.left_the_car.connect(_start_the_night, CONNECT_ONE_SHOT)
	_opening.start(PlayerRig.find(get_tree()))


func _forget_the_opening() -> void:
	_opening_was_seen = false


func _is_the_game_itself() -> bool:
	return get_tree().current_scene == self


func _start_the_night() -> void:
	_dusk.free()
	_night.environment = _night_environment
	_entity.set_entity_enabled(true)
	_wake_the_hunter()


func _wake_the_hunter() -> void:
	_entity.change_region(_forest.walkable_area(), _forest.ground_height_at, QUIET_START_SECONDS)


func _open_the_street() -> void:
	var road := _forest.road()
	var trail := _forest.trail()
	var trail_end := trail.point_at(trail.length())
	_street.build(
		road.path.curve(),
		road.height_at,
		_forest.ground_height_at,
		ForestRoad.HALF_WIDTH,
		trail_end
	)
	_street.light_the_way(_places_beside_the_trail())


func _places_beside_the_trail() -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	var side := TRAIL_LAMP_SIDE
	for distance_along: float in TRAIL_LAMP_DISTANCES:
		places.append(_forest.place_beside_trail(distance_along, side))
		side = -side
	return places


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

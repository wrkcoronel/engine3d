class_name OpeningDrive
extends Node3D

signal left_the_car

enum Stage { WAITING, DRIVING, BROKEN_DOWN, LEAVING }

const CAR_SCENE := preload("res://contexts/transport/vehicles/old_car/old_car.tscn")
const OPEN_EYES_SECONDS := 2.5
const CLOSE_EYES_SECONDS := 1.4
const SECONDS_IN_THE_DARK := 1.6
const SMOKE_LEFT_AFTERWARDS := 0.3
const CRUISE_SPEED := 16.0
const THROTTLE_IN_SOUND := 0.25
const SECONDS_PER_HINT := 5.0
const SKIP_KEY := KEY_ENTER
const SKIP_HINTS: Array[String] = ["Enter pula a cena"]
const SECONDS_BEFORE_LEAVING := 1.4
const SECONDS_LOOKING_AT_THE_PANEL := 1.8
const PANEL_PITCH := deg_to_rad(-16.0)

var stage := Stage.WAITING

var _road: ForestRoad
var _route: OpeningRoute
var _trouble: EngineTrouble
var _autopilot: OpeningAutopilot
var _parks_in_the_dark := false
var _seconds_in_trouble := 0.0
var _car: OldCar
var _curtain := OpeningCurtain.new()
var _sounds := OpeningSounds.new()


func park(road: ForestRoad, route: OpeningRoute) -> void:
	_road = road
	_route = route
	_car = CAR_SCENE.instantiate() as OldCar
	add_child(_car)
	_leave_car_broken_at(route.pose_at(route.length()))


func start(rig: PlayerRig) -> void:
	add_child(_curtain)
	add_child(_sounds)
	_autopilot = OpeningAutopilot.new(_route)
	_trouble = EngineTrouble.new(OpeningRoute.START_ALONG_ROAD, _route.mouth_along)
	_car.teleport_to(_route.pose_at(0.0))
	_car.engine_power = 1.0
	_car.driver_has_control = false
	_car.set_smoke(0.0)
	_car.driver_watches_engine = true
	_car.door_opened.connect(_hear_the_door, CONNECT_ONE_SHOT)
	_car.driver_watched_engine.connect(_leave_the_car, CONNECT_ONE_SHOT)
	_car.seat_driver(rig)
	_curtain.open(OPEN_EYES_SECONDS)
	_curtain.show_hints(SKIP_HINTS, SECONDS_PER_HINT)
	stage = Stage.DRIVING


func skip() -> void:
	if stage != Stage.DRIVING and stage != Stage.BROKEN_DOWN:
		return
	_parks_in_the_dark = stage == Stage.DRIVING
	_leave_the_car()


func car() -> OldCar:
	return _car


func progress() -> float:
	return _trouble.share


func _physics_process(delta: float) -> void:
	if stage == Stage.DRIVING or _parks_in_the_dark:
		_autopilot.drive(_car)
	if stage == Stage.DRIVING:
		_watch_the_drive(delta)
		_turn_the_head(delta)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == SKIP_KEY:
		skip()


func _turn_the_head(delta: float) -> void:
	if _trouble.has_started():
		_seconds_in_trouble += delta
	var is_worried := _seconds_in_trouble > 0.0
	if is_worried and _seconds_in_trouble < SECONDS_LOOKING_AT_THE_PANEL:
		_car.turn_driver_head(0.0, PANEL_PITCH, delta)
		return
	_car.turn_driver_head(_autopilot.gaze_yaw(_car), 0.0, delta)


func _watch_the_drive(delta: float) -> void:
	var place := Vector2(_car.global_position.x, _car.global_position.z)
	var along := _road.path.distance_along_at(place)
	var speed := _car.linear_velocity.length()
	_trouble.advance(along, _road.path.distance_to(place), speed, delta)
	_car.engine_power = _trouble.power()
	_car.set_smoke(_trouble.smoke())
	_sounds.follow(_engine_effort(speed), _trouble.cough(), _trouble.smoke())
	if _trouble.is_dead:
		_break_down()


func _engine_effort(speed: float) -> float:
	var throttle := maxf(_car.input.throttle, 0.0)
	return lerpf(speed / CRUISE_SPEED, throttle, THROTTLE_IN_SOUND)


func _break_down() -> void:
	stage = Stage.BROKEN_DOWN
	_car.engine_power = 0.0
	_car.input.release()
	_car.input.handbraking = true
	_sounds.let_engine_die()
	await get_tree().create_timer(SECONDS_BEFORE_LEAVING, false).timeout
	if stage == Stage.BROKEN_DOWN:
		_car.step_out()


func _hear_the_door() -> void:
	_sounds.unlatch_the_door()


func _leave_the_car() -> void:
	if stage == Stage.LEAVING:
		return
	stage = Stage.LEAVING
	_sounds.fade_steam()
	await _curtain.close(CLOSE_EYES_SECONDS)
	if _parks_in_the_dark:
		_parks_in_the_dark = false
		_leave_car_broken_at(_route.pose_at(_route.length()))
	_give_the_car_back()
	_sounds.shut_the_door()
	_car.set_smoke(SMOKE_LEFT_AFTERWARDS)
	await get_tree().create_timer(SECONDS_IN_THE_DARK, false).timeout
	stage = Stage.WAITING
	left_the_car.emit()
	_curtain.open(OPEN_EYES_SECONDS)


func _leave_car_broken_at(place: Transform3D) -> void:
	_car.teleport_to(place)
	_car.engine_power = 0.0
	_car.set_headlights(true)
	_car.set_smoke(SMOKE_LEFT_AFTERWARDS)


func _give_the_car_back() -> void:
	_car.let_driver_out()
	_car.driver_watches_engine = false
	_car.driver_has_control = true
	_car.input.clear()
	_car.input.from_keyboard = true

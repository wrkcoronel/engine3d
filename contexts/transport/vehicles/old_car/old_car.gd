class_name OldCar
extends Car

signal driver_left
signal door_opened
signal driver_watched_engine

const DOOR_SIDE_POSITION := Vector3(-1.6, 0.0, 0.35)
const PLAYER_BODY_ABOVE_GROUND := 0.95
const GROUND_SEARCH_UP := 1.5
const GROUND_SEARCH_DOWN := 4.0

var driver_has_control := true
var driver_watches_engine := false
var engine_power := 1.0:
	set(value):
		engine_power = clampf(value, 0.0, 1.0)
		_send_engine_power()

var _smoke := OldCarSmoke.new()
var _hood := OldCarHood.new()
var _controls := OldCarControls.new()
var _door := OldCarDoor.new()
var _exit_walk := OldCarExit.new()
var _had_keyboard := true

@onready var _model := $Visual/Model as Node3D
@onready var _cabin: OldCarCabin = $Cabin
@onready var _old_lights: OldCarLights = $Lights


func _ready() -> void:
	super()
	_smoke.setup(self)
	_hood.setup(_model)
	_door.setup(_model)
	OldCarShadow.simplify(_model)
	_cabin.setup(_model, $Visual/DriverArms as OldCarDriverArms, $Visual/PanelLight as OmniLight3D)
	_old_lights.switched.connect(_cabin.light_up)
	_send_engine_power()
	_prepare_exit()


func _process(delta: float) -> void:
	super(delta)
	_cabin.update(_controls, delta)


func _unhandled_input(event: InputEvent) -> void:
	if _driver != null and not driver_has_control:
		return
	if _driver != null and _is_door_key(event):
		step_out()
		return
	super(event)


func seat_driver(rig: PlayerRig) -> void:
	super(rig)
	_controls.has_driver = true
	_hood.close()
	_cabin.set_driver_present(true)


func step_out() -> void:
	if _driver == null or _exit_walk.is_playing:
		return
	_controls.has_driver = false
	parking_brake_engaged = true
	_had_keyboard = input.from_keyboard
	input.release()
	_exit_walk.play(_standing_eyes(), driver_watches_engine)


func is_stepping_out() -> bool:
	return _exit_walk.is_playing


func turn_driver_head(yaw: float, pitch_offset: float, delta: float) -> void:
	(_cam as OldCarCamera).turn_head_toward(yaw, pitch_offset, delta)


func current_gear() -> int:
	return _engine.gear


func let_driver_out() -> void:
	if _driver == null:
		return
	_exit()


func set_smoke(amount: float) -> void:
	_smoke.set_amount(amount)
	_cabin.show_engine_heat(amount)


func set_headlights(on: bool) -> void:
	_old_lights.turn(on)


func open_hood() -> void:
	_hood.open()


func door_side_place() -> Transform3D:
	var standing := CarUpright.flat_transform(global_transform)
	var beside := standing * DOOR_SIDE_POSITION
	return Transform3D(standing.basis, _ground_under(beside))


func _prepare_exit() -> void:
	add_child(_exit_walk)
	_exit_walk.setup(_cam as OldCarCamera, _cabin, _door)
	_exit_walk.door_opened.connect(door_opened.emit)
	_exit_walk.finished.connect(_finish_stepping_out)


func _finish_stepping_out() -> void:
	if driver_watches_engine:
		driver_watched_engine.emit()
		return
	let_driver_out()


func _standing_eyes() -> Transform3D:
	var body_place := door_side_place()
	body_place.origin += Vector3.UP * PLAYER_BODY_ABOVE_GROUND
	var eyes_in_body := (
		_driver.body.global_transform.affine_inverse() * _driver.camera.global_transform
	)
	return global_transform.affine_inverse() * body_place * eyes_in_body


func _place_outside(player: PlayerRig) -> void:
	if _exit_walk.is_playing:
		input.from_keyboard = _had_keyboard
	_exit_walk.stop()
	_controls.has_driver = false
	_cabin.set_driver_present(false)
	var place := door_side_place()
	place.origin += Vector3.UP * PLAYER_BODY_ABOVE_GROUND
	CarSeat.stand_player_at(player, place)
	driver_left.emit()


func _update_visuals(delta: float, steer_angle: float, forward_speed: float) -> void:
	super(delta, steer_angle, forward_speed)
	_controls.steer_angle = steer_angle
	_controls.speed = forward_speed
	_controls.engine_rpm = _engine.rpm
	_controls.gear = _engine.gear
	_controls.is_braking = _engine.wants_brake()
	_controls.throttle = input.throttle
	_controls.is_handbrake_pulled = input.handbraking or parking_brake_engaged
	_smoke.lean_back(maxf(forward_speed, 0.0))


func _send_engine_power() -> void:
	if is_node_ready():
		_engine.power = engine_power


func _is_door_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.keycode == KEY_E


func _ground_under(point: Vector3) -> Vector3:
	var ray_start := point + Vector3.UP * GROUND_SEARCH_UP
	var ray_end := point + Vector3.DOWN * GROUND_SEARCH_DOWN
	var excluded: Array[RID] = [get_rid()]
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, collision_mask, excluded)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return point
	return hit["position"] as Vector3

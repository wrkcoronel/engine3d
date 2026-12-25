class_name OpeningAutopilot
extends RefCounted

const CRUISE_SPEED := 12.0
const COMFORTABLE_BRAKING := 2.0
const HARDEST_BRAKING := -0.6
const LOOK_AHEAD := 7.0
const STEERING_GAIN := 2.5
const STOPS_STEERING_WITHIN := 1.0
const PULLS_HANDBRAKE_WITHIN := 0.8
const SECOND_GEAR_SPEED := 5.0
const THIRD_GEAR_SPEED := 9.5
const GAZE_AHEAD := 16.0
const GAZE_SHARE := 0.6

var _route: OpeningRoute


func _init(route: OpeningRoute) -> void:
	_route = route


func drive(car: OldCar) -> void:
	var along := _route.distance_at(_flat(car.global_position))
	var distance_left := _route.length() - along
	var speed := car.linear_velocity.length()
	car.input.from_keyboard = false
	if distance_left > STOPS_STEERING_WITHIN:
		car.input.steering = steering_toward(_point_in_car(car, along + LOOK_AHEAD))
	car.input.throttle = throttle_for(speed, distance_left)
	car.input.handbraking = distance_left < PULLS_HANDBRAKE_WITHIN
	var gear := car.current_gear()
	var wanted_gear := gear_for(speed)
	car.input.shift_up_pressed = gear < wanted_gear
	car.input.shift_down_pressed = gear > wanted_gear


func gaze_yaw(car: OldCar) -> float:
	var along := _route.distance_at(_flat(car.global_position))
	var place := _point_in_car(car, along + GAZE_AHEAD)
	if place.z >= 0.0:
		return 0.0
	return atan2(-place.x, -place.z) * GAZE_SHARE


static func steering_toward(target_in_car: Vector3) -> float:
	return clampf(-target_in_car.x / LOOK_AHEAD * STEERING_GAIN, -1.0, 1.0)


static func throttle_for(speed: float, distance_left: float) -> float:
	var stopping_speed := sqrt(2.0 * COMFORTABLE_BRAKING * maxf(distance_left, 0.0))
	var wanted_speed := minf(CRUISE_SPEED, stopping_speed)
	return clampf(wanted_speed - speed, HARDEST_BRAKING, 1.0)


static func gear_for(speed: float) -> int:
	if speed > THIRD_GEAR_SPEED:
		return 3
	if speed > SECOND_GEAR_SPEED:
		return 2
	return 1


func _point_in_car(car: OldCar, along: float) -> Vector3:
	var point := _route.point_at(minf(along, _route.length()))
	return car.to_local(Vector3(point.x, car.global_position.y, point.y))


func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)

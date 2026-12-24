class_name DropLanding
extends RefCounted

const WORLD_MASK := 1
const TRIES := 60
const NEAREST_DISTANCE := 2.1
const FARTHEST_DISTANCE := 4.8
const FLIGHT_SPEED := 9.0
const SHORTEST_FLIGHT := 0.8
const LONGEST_FLIGHT := 1.6
const PATH_STEPS := 8
const GROUND_SEARCH_UP := 3.0
const GROUND_SEARCH_DOWN := 12.0
const ABOVE_GROUND := 0.3
const FLATTEST_NORMAL := 0.8
const STEP_AROUND := 1.0
const TALLEST_LEDGE := 0.7
const NOWHERE := Vector3.INF

var _space: PhysicsDirectSpaceState3D
var _random: RandomNumberGenerator
var _gravity: float
var _ignored: Array[RID]
var _is_hidden: Callable


func _init(
	space: PhysicsDirectSpaceState3D,
	random: RandomNumberGenerator,
	gravity: float,
	ignored: Array[RID],
	is_hidden: Callable
) -> void:
	_space = space
	_random = random
	_gravity = gravity
	_ignored = ignored
	_is_hidden = is_hidden


func choose(hand: Vector3, body: PhysicsBody3D, throw_velocity: Vector3) -> Vector3:
	var stop := PlayerThrowForecast.new(body, throw_velocity).stopping_point()
	var hidden_ground := NOWHERE
	for attempt: int in TRIES:
		var ground := walkable_ground_at(spot_around(stop, _random))
		if ground == NOWHERE:
			continue
		if not _path_is_clear(hand, ground):
			continue
		if not _is_hidden.call(ground):
			return ground
		hidden_ground = ground
	if hidden_ground != NOWHERE:
		return hidden_ground
	return _ground_or_same_place(stop)


static func spot_around(stop: Vector3, random: RandomNumberGenerator) -> Vector3:
	var direction := Vector3.FORWARD.rotated(Vector3.UP, random.randf() * TAU)
	return stop + direction * random.randf_range(NEAREST_DISTANCE, FARTHEST_DISTANCE)


static func flight_seconds(from: Vector3, to: Vector3) -> float:
	var seconds := from.distance_to(to) / FLIGHT_SPEED
	return clampf(seconds, SHORTEST_FLIGHT, LONGEST_FLIGHT)


static func launch_velocity(from: Vector3, to: Vector3, gravity: float) -> Vector3:
	var seconds := flight_seconds(from, to)
	var lift_against_gravity := Vector3.UP * gravity * seconds * 0.5
	return (to - from) / seconds + lift_against_gravity


func walkable_ground_at(point: Vector3) -> Vector3:
	var hit := _ground_hit(point)
	if hit.is_empty():
		return NOWHERE
	var normal: Vector3 = hit["normal"]
	if normal.y < FLATTEST_NORMAL:
		return NOWHERE
	var ground: Vector3 = hit["position"]
	if _is_on_a_ledge(ground):
		return NOWHERE
	return ground


func _is_on_a_ledge(ground: Vector3) -> bool:
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var hit := _ground_hit(ground + side * STEP_AROUND)
		if hit.is_empty():
			return true
		var neighbor: Vector3 = hit["position"]
		if ground.y - neighbor.y > TALLEST_LEDGE:
			return true
	return false


func _path_is_clear(from: Vector3, ground: Vector3) -> bool:
	var target := ground + Vector3.UP * ABOVE_GROUND
	var velocity := launch_velocity(from, target, _gravity)
	var step_seconds := flight_seconds(from, target) / PATH_STEPS
	var previous := from
	for step: int in range(1, PATH_STEPS + 1):
		var time := step_seconds * step
		var fall := Vector3.DOWN * _gravity * time * time * 0.5
		var next := from + velocity * time + fall
		if not _first_hit(previous, next).is_empty():
			return false
		previous = next
	return true


func _ground_or_same_place(point: Vector3) -> Vector3:
	var hit := _ground_hit(point)
	if hit.is_empty():
		return point
	return hit["position"]


func _ground_hit(point: Vector3) -> Dictionary:
	var top := point + Vector3.UP * GROUND_SEARCH_UP
	var bottom := point + Vector3.DOWN * GROUND_SEARCH_DOWN
	return _first_hit(top, bottom)


func _first_hit(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK, _ignored)
	return _space.intersect_ray(query)

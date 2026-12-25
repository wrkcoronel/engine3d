class_name FallingProp
extends Node3D

const WORLD_LAYER := 1
const STEPS_PER_TICK := 6
const GROUND_SEARCH := 0.15
const SHORTEST_SETTLE := 0.08
const SETTLE_SECONDS_PER_RADIAN := 0.16
const LONGEST_FALL := 8.0
const SECONDS_BETWEEN_LOOKS := 1.0

var seconds_on_the_ground := 40.0
var body := TumblingBody.new()
var is_resting := false

var _visual_offset := Vector3.ZERO
var _seconds := 0.0
var _settle_clock := 0.0
var _settle_seconds := 0.0
var _settle_from := Transform3D.IDENTITY
var _settle_to := Transform3D.IDENTITY


static func copy_of(original: Node3D, world_scale: Vector3) -> FallingProp:
	var prop := FallingProp.new()
	var visual := original.duplicate(Node.DUPLICATE_USE_INSTANTIATION) as Node3D
	prop._take(visual, world_scale)
	return prop


func launch(from: Transform3D, velocity: Vector3, spin: Vector3) -> void:
	var turned := from.orthonormalized()
	body.turn = turned.basis
	body.center = turned * _visual_offset
	body.velocity = velocity
	body.spin = spin
	global_transform = Transform3D(body.turn, body.center)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_seconds += delta
	if _settle_seconds > 0.0:
		_settle(delta)
		return
	var step := delta / STEPS_PER_TICK
	for index: int in STEPS_PER_TICK:
		_move(step)
	global_transform = Transform3D(body.turn, body.center)
	if body.can_rest():
		_start_settling()
	elif _seconds > LONGEST_FALL:
		queue_free()


func _move(step: float) -> void:
	var before := body.center
	body.advance(step)
	var travel := body.center - before
	var ahead := body.center
	if travel.length() > 0.00001:
		ahead += travel.normalized() * body.reach()
	_touch_between(before, ahead, step)
	var below := body.center + Vector3.DOWN * (body.reach() + GROUND_SEARCH)
	_touch_between(body.center + Vector3.UP * body.reach(), below, step)


func _touch_between(from: Vector3, to: Vector3, step: float) -> void:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	if normal.length() > 0.5:
		body.touch(point, normal, step)


func _start_settling() -> void:
	_settle_from = Transform3D(body.turn, body.center)
	_settle_to = Transform3D(body.resting_turn(), body.resting_center())
	var from_turn := _settle_from.basis.get_rotation_quaternion()
	var angle := from_turn.angle_to(_settle_to.basis.get_rotation_quaternion())
	_settle_seconds = SHORTEST_SETTLE + angle * SETTLE_SECONDS_PER_RADIAN


func _settle(delta: float) -> void:
	_settle_clock += delta
	var share := minf(_settle_clock / _settle_seconds, 1.0)
	var falling_over := share * share
	body.turn = _settle_from.interpolate_with(_settle_to, falling_over).basis
	var height := body.height_along(body.ground_normal)
	var center := _settle_from.origin.lerp(_settle_to.origin, falling_over)
	var above := (center - body.ground_point).dot(body.ground_normal)
	body.center = center + body.ground_normal * (height - above)
	global_transform = Transform3D(body.turn, body.center)
	if share >= 1.0:
		_rest()


func _rest() -> void:
	is_resting = true
	set_physics_process(false)
	var lifetime := create_tween()
	lifetime.tween_interval(seconds_on_the_ground)
	lifetime.tween_callback(_leave_when_unseen)


func _leave_when_unseen() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(global_position):
		queue_free()
		return
	var next_look := create_tween()
	next_look.tween_interval(SECONDS_BETWEEN_LOOKS)
	next_look.tween_callback(_leave_when_unseen)


func _take(visual: Node3D, world_scale: Vector3) -> void:
	for marker: Node in visual.find_children("*", "Marker3D", true, false):
		marker.get_parent().remove_child(marker)
		marker.free()
	_show_in_the_world(visual)
	for part: Node in visual.find_children("*", "GeometryInstance3D", true, false):
		_show_in_the_world(part)
	visual.visible = true
	visual.transform = Transform3D(Basis.from_scale(world_scale))
	var bounds := DroppedWeaponModel.bounds_of(visual, visual.transform)
	_visual_offset = bounds.get_center()
	visual.position -= _visual_offset
	body.half_size = bounds.size * 0.5
	add_child(visual)


func _show_in_the_world(node: Node) -> void:
	var part := node as GeometryInstance3D
	if part == null:
		return
	part.layers = WORLD_LAYER
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

class_name DroppedWeapon
extends RigidBody3D

const WEAPON_MASS := 2.0
const SMALLEST_SIDE := 0.03
const FLYING_DAMP := 0.1
const TOUCHING_LINEAR_DAMP := 2.5
const TOUCHING_ANGULAR_DAMP := 5.0
const SLOW_SPEED := 0.5
const SLOW_SPIN := 1.5
const SECONDS_SLOW_TO_REST := 0.1
const LONGEST_TUMBLE := 4.0
const LAY_DOWN_SECONDS := 0.18
const FALLEN_OUT_DEPTH := 6.0

var weapon_index := 0
var safe_place := Vector3.ZERO

var _size := Vector3.ZERO
var _center_from_hand := Vector3.ZERO
var _tumble_time := 0.0
var _slow_time := 0.0
var _ignored: Array[RID] = []


static func from_model(model: Node3D, index: int) -> DroppedWeapon:
	var dropped := DroppedWeapon.new()
	dropped.weapon_index = index
	dropped._add_visual(DroppedWeaponModel.copy_of(model))
	return dropped


func _init() -> void:
	mass = WEAPON_MASS
	collision_layer = 0
	collision_mask = 1
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = FLYING_DAMP
	physics_material_override = _rough_surface()


func _physics_process(delta: float) -> void:
	if freeze:
		return
	if global_position.y < safe_place.y - FALLEN_OUT_DEPTH:
		return_to_safe_place()
		return
	_tumble_time += delta
	_brake_when_touching()
	_count_slow_time(delta)
	if _slow_time >= SECONDS_SLOW_TO_REST or _tumble_time >= LONGEST_TUMBLE:
		_lie_down()


func launch(hand: Transform3D, landing: Vector3, velocity: Vector3, spin: Vector3) -> void:
	safe_place = landing
	var center := hand.orthonormalized() * _center_from_hand
	global_transform = Transform3D(hand.basis.orthonormalized(), center)
	reset_physics_interpolation()
	linear_velocity = velocity
	angular_velocity = spin


func pass_through(bodies: Array[PhysicsBody3D]) -> void:
	for body: PhysicsBody3D in bodies:
		add_collision_exception_with(body)
		_ignored.append(body.get_rid())


func ignored_bodies() -> Array[RID]:
	return _ignored


func is_resting() -> bool:
	return freeze


func size() -> Vector3:
	return _size


func return_to_safe_place() -> void:
	freeze = true
	global_position = safe_place
	global_transform = _resting_place()
	reset_physics_interpolation()


func _add_visual(visual: Node3D) -> void:
	var bounds := DroppedWeaponModel.bounds_of(visual, visual.transform)
	_center_from_hand = bounds.get_center()
	_size = bounds.size.max(Vector3.ONE * SMALLEST_SIDE)
	visual.position -= _center_from_hand
	add_child(visual)
	var box := BoxShape3D.new()
	box.size = _size
	var collision := CollisionShape3D.new()
	collision.shape = box
	add_child(collision)


func _rough_surface() -> PhysicsMaterial:
	var surface := PhysicsMaterial.new()
	surface.friction = 1.0
	surface.bounce = 0.12
	return surface


func _brake_when_touching() -> void:
	if get_contact_count() == 0:
		return
	linear_damp = TOUCHING_LINEAR_DAMP
	angular_damp = TOUCHING_ANGULAR_DAMP


func _count_slow_time(delta: float) -> void:
	var is_slow := linear_velocity.length() < SLOW_SPEED and angular_velocity.length() < SLOW_SPIN
	if is_slow and get_contact_count() > 0:
		_slow_time += delta
		return
	_slow_time = 0.0


func _lie_down() -> void:
	var ground := WeaponRestingPlace.new(get_world_3d().direct_space_state, _ignored)
	if not ground.has_ground_below(global_position):
		return_to_safe_place()
		return
	var start := global_transform.orthonormalized()
	var finish := ground.below(start, _size)
	if not ground.has_room(finish, _size):
		return_to_safe_place()
		return
	freeze = true
	var turn := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	turn.tween_method(_turn_to_rest.bind(start, finish), 0.0, 1.0, LAY_DOWN_SECONDS)


func _turn_to_rest(share: float, start: Transform3D, finish: Transform3D) -> void:
	global_transform = start.interpolate_with(finish, share)


func _resting_place() -> Transform3D:
	var ground := WeaponRestingPlace.new(get_world_3d().direct_space_state, _ignored)
	return ground.below(global_transform.orthonormalized(), _size)

class_name GunDrop
extends Node

const PICK_UP_DISTANCE := 1.7
const FEET_BELOW_BODY := 0.9
const ENTITY_GROUP := "entities"
const PLANT_COVER_GROUP := "plant_cover"
const GRAVITY_SETTING := "physics/3d/default_gravity"
const SLOWEST_SPIN := 4.0
const FASTEST_SPIN := 8.0

var _rig: PlayerRig
var _arsenal: GunArsenal
var _switch: GunWeaponSwitch
var _shooter: GunShooter
var _lying: Array[DroppedWeapon] = []
var _random := RandomNumberGenerator.new()
var _stopped := false


func _exit_tree() -> void:
	for weapon: DroppedWeapon in _lying:
		weapon.queue_free()
	_lying.clear()


func bind(
	rig: PlayerRig, arsenal: GunArsenal, switch: GunWeaponSwitch, shooter: GunShooter
) -> void:
	_rig = rig
	_arsenal = arsenal
	_switch = switch
	_shooter = shooter
	rig.captivity.thrown.connect(_lose_weapon_in_hand)


func stop() -> void:
	_stopped = true


func lying_weapons() -> Array[DroppedWeapon]:
	return _lying


func nearest_weapon() -> DroppedWeapon:
	if not _can_pick_up():
		return null
	var feet := _rig.body.global_position + Vector3.DOWN * FEET_BELOW_BODY
	var nearest: DroppedWeapon = null
	var nearest_distance := PICK_UP_DISTANCE
	for weapon: DroppedWeapon in _lying:
		var distance := weapon.global_position.distance_to(feet)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = weapon
	return nearest


func pick_up_nearest() -> bool:
	var weapon := nearest_weapon()
	if weapon == null:
		return false
	_lying.erase(weapon)
	_rig.missing_weapons = _lying.size()
	_arsenal.recover(weapon.weapon_index)
	_switch.take_from_ground(weapon.weapon_index)
	weapon.queue_free()
	return true


func _can_pick_up() -> bool:
	if _stopped or _rig.body == null:
		return false
	return _rig.body.visible and not _rig.captivity.is_active()


func _lose_weapon_in_hand(throw_velocity: Vector3) -> void:
	if _switch.holster.holstered or _rig.body == null:
		return
	var index := _arsenal.current_index
	var hand := _switch.hand.model.global_transform
	_switch.let_go()
	_arsenal.lose(index)
	var weapon := DroppedWeapon.from_model(_switch.hand.model, index)
	_shooter.effects_parent().add_child(weapon)
	_lying.append(weapon)
	_rig.missing_weapons = _lying.size()
	weapon.pass_through(_entities())
	_throw_from_hand(weapon, hand, throw_velocity)


func _entities() -> Array[PhysicsBody3D]:
	var bodies: Array[PhysicsBody3D] = []
	for entity: Node in get_tree().get_nodes_in_group(ENTITY_GROUP):
		var body := entity as PhysicsBody3D
		if body != null:
			bodies.append(body)
	return bodies


func _throw_from_hand(weapon: DroppedWeapon, hand: Transform3D, throw_velocity: Vector3) -> void:
	var space := _rig.body.get_world_3d().direct_space_state
	var gravity: float = ProjectSettings.get_setting(GRAVITY_SETTING)
	hand.origin = _free_hand_place(space, hand.origin, weapon.ignored_bodies())
	var ignored := weapon.ignored_bodies()
	var landing := DropLanding.new(space, _random, gravity, ignored, _is_under_plants)
	var place := landing.choose(hand.origin, _rig.body, throw_velocity)
	var velocity := DropLanding.launch_velocity(hand.origin, place, gravity)
	weapon.launch(hand, place, velocity, _random_spin())


func _is_under_plants(place: Vector3) -> bool:
	for cover: Node in get_tree().get_nodes_in_group(PLANT_COVER_GROUP):
		if cover.call(&"hides", place):
			return true
	return false


func _free_hand_place(
	space: PhysicsDirectSpaceState3D, hand_place: Vector3, ignored: Array[RID]
) -> Vector3:
	var body_place := _rig.body.global_position
	var mask := DropLanding.WORLD_MASK
	var query := PhysicsRayQueryParameters3D.create(body_place, hand_place, mask, ignored)
	if space.intersect_ray(query).is_empty():
		return hand_place
	return body_place


func _random_spin() -> Vector3:
	var axis := Vector3(_random.randfn(), _random.randfn(), _random.randfn()).normalized()
	return axis * _random.randf_range(SLOWEST_SPIN, FASTEST_SPIN)

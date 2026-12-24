class_name EntityContactRunner
extends RefCounted

signal player_landed

const REST_AFTER_PLAYER_IS_FREE := 1.4
const GRAB_REACH := 2.4

var current: EntityContact

var _rig: PlayerRig
var _is_running := false
var _kinds: Array[GDScript] = [HunterGrab]


func is_running() -> bool:
	return _is_running


func prepare(entity: CharacterBody3D, brain: EntityBrain, random: RandomNumberGenerator) -> bool:
	var rig := PlayerRig.find(entity.get_tree())
	if rig != null and rig.captivity.is_active():
		brain.rest(REST_AFTER_PLAYER_IS_FREE)
	if brain.attack_time < 0.0 or not can_touch(rig):
		forget_reach()
		return false
	_reach(entity, rig, reach_share(brain.attack_time), random)
	if not brain.triggered_attack_strike:
		return false
	if not is_within_grab(entity.global_position, rig.body.global_position):
		brain.triggered_attack_strike = false
		brain.triggered_glitch_flash = false
		return false
	brain.rest(REST_AFTER_PLAYER_IS_FREE)
	_begin(entity, rig)
	return true


static func can_touch(rig: PlayerRig) -> bool:
	if rig == null or rig.captivity.is_active():
		return false
	return _is_present(rig)


static func is_within_grab(hunter_place: Vector3, player_place: Vector3) -> bool:
	var offset := player_place - hunter_place
	return Vector2(offset.x, offset.z).length() <= GRAB_REACH


static func reach_share(attack_time: float) -> float:
	var windup_share := minf(attack_time / EntityBrain.WINDUP, 1.0)
	var missed_time := maxf(attack_time - EntityBrain.WINDUP, 0.0)
	var withdraw_share := missed_time / EntityBrain.RECOVERY
	return windup_share - withdraw_share


func forget_reach() -> void:
	if not _is_running:
		current = null


func advance(delta: float) -> bool:
	if not is_instance_valid(_rig) or not _is_present(_rig):
		cancel()
		return true
	if not current.advance(delta):
		return false
	_stop()
	return true


func cancel() -> void:
	if not _is_running:
		current = null
		return
	if is_instance_valid(_rig) and _rig.captivity.is_held():
		_drop_player_unharmed()
	_stop()


func _reach(
	entity: CharacterBody3D, rig: PlayerRig, share: float, random: RandomNumberGenerator
) -> void:
	if current == null:
		var kind := _kinds[random.randi_range(0, _kinds.size() - 1)]
		current = kind.new() as EntityContact
	current.reach_for(entity, rig, share)


func _begin(entity: CharacterBody3D, rig: PlayerRig) -> void:
	_rig = rig
	_is_running = true
	rig.captivity.landed.connect(player_landed.emit, CONNECT_ONE_SHOT)
	current.begin(entity, rig)


func _stop() -> void:
	current.finish()
	_is_running = false
	current = null


func _drop_player_unharmed() -> void:
	_rig.captivity.landed.disconnect(player_landed.emit)
	_rig.captivity.throw_away(Vector3.ZERO)


static func _is_present(rig: PlayerRig) -> bool:
	if not is_instance_valid(rig.body) or not is_instance_valid(rig.camera):
		return false
	return rig.body.visible

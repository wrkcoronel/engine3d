class_name SpectralEntity
extends CharacterBody3D

signal struck(amount: int)

const ATTACK_DAMAGE := 38
const STAGGER_SECONDS := 0.3
const Pursuit := preload("components/behavior/pursuit.gd")

@export var roam_bounds := Rect2(-38.0, -26.0, 80.0, 58.0)
@export var random_seed := 0
@export var chase_speed := 7.4
@export var rush_speed := 7.4
@export_range(0.0, 1.0) var rush_chance := 0.0
@export var starts_as_hunter := false

var fear := 0.0

var _pursuit := Pursuit.new()
var _previous_target := Vector3.ZERO
var _lead := Vector3.ZERO
var _brain := EntityBrain.new()
var _rush := AllFoursRush.new()
var _health := EntityHealth.new()
var _contacts := EntityContactRunner.new()
var _search_truce := WeaponSearchTruce.new()
var _stagger_time := 0.0
var _returns_restored := false
var _random := RandomNumberGenerator.new()
var _enabled := true
var _ground_height: Callable
var _body: EntityBody
var _dread := EntityDread.new()
var _audio: EntityAudio
var _hit_collision: CollisionShape3D


func _ready() -> void:
	if random_seed != 0:
		_random.seed = random_seed
	else:
		_random.randomize()
	_body = $Body as EntityBody
	_audio = $Audio as EntityAudio
	_hit_collision = $HitCollision as CollisionShape3D
	_contacts.player_landed.connect(_hurt_player)
	_body.footstep.connect(_audio.step)
	_rush.chance = rush_chance
	_brain.mode = EntityState.Mode.STARE
	_brain.mode_timer = 6.5
	if starts_as_hunter:
		set_hunter(true)


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _contacts.is_running():
		_continue_contact(delta)
		return
	var target := camera.global_position
	var drift := (target - _previous_target) / maxf(delta, 0.001)
	_previous_target = target
	drift.y = 0.0
	if drift.length() > 24.0:
		drift = Vector3.ZERO
	_lead = _lead.lerp(drift, 1.0 - exp(-9.0 * delta))
	var offset := target - global_position
	var height := offset.y
	offset.y = 0.0
	var distance := offset.length()
	var clear := _pursuit.unobstructed(self, target)
	var seen := clear and _is_camera_looking_at_entity(camera)
	_leave_while_player_searches(delta, seen)
	_brain.advance(delta, distance, seen, _random, clear and absf(height - 1.6) <= 1.5)
	if _brain.wants_relocate:
		_return_restored_after_death()
		_relocate_around(camera)
		offset = target - global_position
		offset.y = 0.0
		distance = offset.length()
		rotation.y = atan2(-offset.x, -offset.z)
	if _brain.triggered_attack_strike and not _pursuit.in_arc(offset, _brain.attack_kind):
		_brain.triggered_attack_strike = false
		_brain.triggered_glitch_flash = false
	_prepare_contact()
	if _brain.triggered_glitch_flash:
		if _brain.triggered_attack_strike:
			_audio.attack()
		else:
			_audio.start_chase()
	if _brain.mode != EntityState.Mode.VANISHED:
		_hit_collision.disabled = false
		_stagger_time = maxf(_stagger_time - delta, 0.0)
		_choose_speed(delta)
		_pursuit.step(self, _brain, offset, _lead, delta)
		if distance < 40.0 or _ground_height.is_valid():
			get_tree().call_group("postes", "sentir_presenca", global_position)
		if global_position.y < -12.0:
			_brain.disappear(1.0)
	else:
		velocity = Vector3.ZERO
	_update_presentation(delta, distance, seen)
	if _brain.triggered_attack_strike:
		_hurt_player()


func _choose_speed(delta: float) -> void:
	_rush.advance(delta, _brain, _random)
	var is_rushing := is_hunter() and _rush.is_on()
	_body.is_rushing = is_rushing
	_pursuit.chase_speed = rush_speed if is_rushing else chase_speed


func _leave_while_player_searches(delta: float, seen: bool) -> void:
	var rig := PlayerRig.find(get_tree())
	if rig == null:
		return
	_search_truce.advance(delta, rig.missing_weapons, rig.captivity.is_active())
	if not _search_truce.is_on():
		return
	if _brain.mode == EntityState.Mode.VANISHED:
		_brain.mode_timer = _search_truce.seconds_left
	elif _search_truce.should_leave(seen):
		_brain.disappear(_search_truce.seconds_left)


func _prepare_contact() -> void:
	if not is_hunter():
		_contacts.forget_reach()
		return
	if not _contacts.prepare(self, _brain, _random):
		return
	_brain.triggered_glitch_flash = false
	_audio.stop_growling()


func _continue_contact(delta: float) -> void:
	fear = 1.0
	_contacts.advance(delta)
	_body.contact = _contacts.current
	_body.update_visual(delta, _brain, Vector2(velocity.x, velocity.z).length())
	_dread.advance(get_tree(), fear, 1.0, delta)


func _hurt_player() -> void:
	struck.emit(ATTACK_DAMAGE)


func is_hunter() -> bool:
	return _body.is_hunter()


func finish_strike(delta: float) -> void:
	if _brain.attack_time < 0.0:
		return
	_brain.attack_time = minf(_brain.attack_time + delta, EntityBrain.WINDUP + EntityBrain.RECOVERY)
	_body.update_visual(delta, _brain, 0.0)


func change_region(bounds: Rect2, height_at: Callable, wait_seconds := 1.0) -> void:
	_contacts.cancel()
	roam_bounds = bounds
	_ground_height = height_at
	_brain.disappear(wait_seconds)
	velocity = Vector3.ZERO
	_body.hide_immediately()
	_hit_collision.disabled = true


func take_hit(_hit: Dictionary, _direction: Vector3, damage: float) -> void:
	var is_present := _brain.mode != EntityState.Mode.VANISHED
	if not _enabled or not is_present:
		return
	_health.lose(damage)
	if _health.is_gone():
		_die()
		return
	_stagger_time = STAGGER_SECONDS
	_brain.provoke()
	if _brain.triggered_glitch_flash:
		_audio.start_chase()
	else:
		_audio.hurt()


func remaining_health() -> float:
	return _health.remaining


func set_entity_enabled(enabled: bool) -> void:
	_enabled = enabled
	if not enabled:
		_contacts.cancel()
	visible = enabled
	set_physics_process(enabled)
	if _hit_collision != null:
		_hit_collision.disabled = not enabled
	if enabled:
		return
	if _body != null:
		_body.hide_immediately()
	_calm_player()
	if _audio != null:
		_audio.silence()


func set_hunter(enabled: bool) -> void:
	_body.use_hunter(enabled)
	_health.restore(enabled)


func is_entity_enabled() -> bool:
	return _enabled


func current_mode() -> EntityState.Mode:
	return _brain.mode


func _die() -> void:
	_contacts.cancel()
	_brain.react_to_hit(_random)
	_returns_restored = true
	_stagger_time = 0.0
	_body.sink_into_the_ground()
	_dread.advance(get_tree(), 1.0, 1.0, 0.0)
	_audio.die()


func _return_restored_after_death() -> void:
	if not _returns_restored:
		return
	_returns_restored = false
	_health.restore(is_hunter())


func _is_camera_looking_at_entity(camera: Camera3D) -> bool:
	var entity_eye := global_position + Vector3(0.0, 1.8, 0.0)
	var to_entity := (entity_eye - camera.global_position).normalized()
	var camera_forward := -camera.global_basis.z.normalized()
	return camera_forward.dot(to_entity) >= EntityState.LOOK_DOT_THRESHOLD


func _relocate_around(camera: Camera3D) -> void:
	var target := camera.global_position
	var bounds := roam_bounds
	if not bounds.has_point(Vector2(target.x, target.z)):
		bounds = Rect2()
	var space := get_world_3d().direct_space_state
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = _hit_collision.shape
	check.collision_mask = 1
	check.exclude = [get_rid()]
	for attempt: int in range(16):
		var spot := EntityRelocator.pick_spot(
			target, -camera.global_basis.z, _brain.behind, bounds, _random
		)
		spot.y = float(_ground_height.call(spot)) if _ground_height.is_valid() else 0.0
		var ray := PhysicsRayQueryParameters3D.create(
			spot + Vector3.UP * 1.0, spot - Vector3.UP * 2.0, 1, [get_rid()]
		)
		var floor_hit := space.intersect_ray(ray)
		if floor_hit.is_empty():
			continue
		var floor_point: Vector3 = floor_hit.position
		spot.y = floor_point.y + 0.08
		check.transform = Transform3D(Basis.IDENTITY, spot + _hit_collision.position)
		if not space.intersect_shape(check, 1).is_empty():
			continue
		global_position = spot
		velocity = Vector3.ZERO
		_pursuit = Pursuit.new()
		reset_physics_interpolation()
		return
	_brain.disappear(0.5)


func _update_presentation(delta: float, distance: float, is_looking: bool) -> void:
	var is_present := _brain.mode != EntityState.Mode.VANISHED
	var running := _brain.mode == EntityState.Mode.ATTACK
	_hit_collision.disabled = not is_present
	_body.contact = _contacts.current
	_body.set_staggered(_stagger_time > 0.0)
	_body.update_visual(delta, _brain, Vector2(velocity.x, velocity.z).length())
	fear = 0.0
	var threat := 0.0
	if is_present:
		fear = EntityDread.fear_at(distance, is_looking, running)
		threat = EntityDread.threat_at(distance, _brain.attack_time >= 0.0)
	if EntityDread.is_player_captive(get_tree()):
		fear = 1.0
	_dread.advance(get_tree(), fear, threat, delta)


func _calm_player() -> void:
	fear = 0.0
	if is_inside_tree():
		_dread.calm_at_once(get_tree())

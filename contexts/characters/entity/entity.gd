class_name SpectralEntity
extends CharacterBody3D

signal struck(amount: int)

const ATTACK_DAMAGE := 38
const Pursuit := preload("components/behavior/pursuit.gd")

@export var roam_bounds := Rect2(-38.0, -26.0, 80.0, 58.0)
@export var random_seed := 0

var fear := 0.0

var _pursuit := Pursuit.new()
var _previous_target := Vector3.ZERO
var _lead := Vector3.ZERO
var _brain := EntityBrain.new()
var _random := RandomNumberGenerator.new()
var _enabled := true
var _ground_height: Callable
var _body: EntityBody
var _screen_fx: EntityScreenFx
var _audio: EntityAudio
var _hit_collision: CollisionShape3D


func _ready() -> void:
	if random_seed != 0:
		_random.seed = random_seed
	else:
		_random.randomize()
	_body = $Body as EntityBody
	_screen_fx = $ScreenFx as EntityScreenFx
	_audio = $Audio as EntityAudio
	_hit_collision = $HitCollision as CollisionShape3D
	_brain.mode = EntityState.Mode.STARE
	_brain.mode_timer = 6.5


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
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
	_brain.advance(delta, distance, seen, _random, clear and absf(height - 1.6) <= 1.5)
	if _brain.wants_relocate:
		_relocate_around(camera)
		offset = target - global_position
		offset.y = 0.0
		distance = offset.length()
		rotation.y = atan2(-offset.x, -offset.z)
	if _brain.triggered_attack_strike and not _pursuit.in_arc(offset, _brain.attack_kind):
		_brain.triggered_attack_strike = false
		_brain.triggered_glitch_flash = false
	if _brain.triggered_glitch_flash:
		var strength := 1.0 if _brain.triggered_attack_strike else 0.55
		_screen_fx.trigger_flash(strength)
		_audio.trigger_burst(strength)
		if not _brain.triggered_attack_strike:
			_audio.start_chase()
	if _brain.mode != EntityState.Mode.VANISHED:
		_hit_collision.disabled = false
		_pursuit.step(self, _brain, offset, _lead, delta)
		if distance < 40.0 or _ground_height.is_valid():
			get_tree().call_group("postes", "sentir_presenca", global_position)
		if global_position.y < -12.0:
			_brain.disappear(1.0)
	else:
		velocity = Vector3.ZERO
	_update_presentation(delta, distance, seen)
	if _brain.triggered_attack_strike:
		struck.emit(ATTACK_DAMAGE)


func is_hunter() -> bool:
	return _body.is_hunter()


func finish_strike(delta: float) -> void:
	_screen_fx.update_effect(delta, 0.0)
	if _brain.attack_time < 0.0:
		return
	_brain.attack_time = minf(_brain.attack_time + delta, EntityBrain.WINDUP + EntityBrain.RECOVERY)
	_body.update_visual(delta, _brain, 1.0, 0.0)


func change_region(bounds: Rect2, height_at: Callable) -> void:
	roam_bounds = bounds
	_ground_height = height_at
	_brain.disappear(1.0)
	velocity = Vector3.ZERO
	_body.hide_immediately()
	_hit_collision.disabled = true


func take_hit(_hit: Dictionary, _direction: Vector3, _damage: float) -> void:
	if not _enabled:
		return
	_brain.react_to_hit(_random)
	if _brain.triggered_glitch_flash:
		_screen_fx.trigger_flash(0.75)
		_audio.trigger_burst(0.9)


func set_entity_enabled(enabled: bool) -> void:
	_enabled = enabled
	visible = enabled
	set_physics_process(enabled)
	if _hit_collision != null:
		_hit_collision.disabled = not enabled
	if enabled:
		if _audio != null:
			_audio.resume()
		return
	if _body != null:
		_body.hide_immediately()
	if _screen_fx != null:
		_screen_fx.clear_effect()
	if _audio != null:
		_audio.silence()


func set_hunter(enabled: bool) -> void:
	_body.use_hunter(enabled)


func is_entity_enabled() -> bool:
	return _enabled


func current_mode() -> EntityState.Mode:
	return _brain.mode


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
	_body.update_visual(delta, _brain, distance, Vector2(velocity.x, velocity.z).length())
	fear = 0.0
	var distortion := 0.0
	if is_present:
		fear = clampf((28.0 - distance) / 25.0, 0.0, 1.0) * 0.55
		distortion = clampf((16.0 - distance) / 13.0, 0.0, 1.0) * 0.45
		if is_looking:
			fear = maxf(fear, 0.8 if distance < 15.0 else 0.5)
			if distance < 20.0:
				distortion = maxf(distortion, 0.15)
		if running:
			fear = maxf(fear, 0.75)
	if is_present and distance < 34.0:
		var flicker := clampf((16.0 - distance) / 12.0, 0.0, 1.0)
		if is_looking:
			flicker = maxf(flicker, 0.6)
		get_tree().call_group("held_flashlights", "sense_threat", flicker)
	_screen_fx.update_effect(delta, distortion)
	_audio.update_sound(delta, fear)

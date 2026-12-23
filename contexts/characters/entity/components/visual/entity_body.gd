class_name EntityBody
extends Node3D

const VULTO := preload("vulto.glb")
const HUNTER := preload("hunter_sombra.glb")
const HunterMotion := preload("hunter_animation.gd")
const VULTO_SCALE := 0.94404
const CLAW_START := [0.0, 22.0, 43.0]
const CLAW_CONTACT := [13.0, 31.0, 57.0]
const CLAW_END := [22.0, 43.0, 70.0]

var _vulto: Node3D
var _player: AnimationPlayer
var _hunter: CharacterBody3D
var _motion: HunterMotion
var _using_hunter := false


func _ready() -> void:
	_vulto = VULTO.instantiate() as Node3D
	_vulto.rotation.y = PI
	_vulto.scale = Vector3.ONE * VULTO_SCALE
	add_child(_vulto)
	_player = _vulto.get_node("AnimationPlayer") as AnimationPlayer
	for clip: StringName in [&"walk", &"run", &"sprint"]:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_player.play(&"stare")
	_player.advance(0.0)


func _make_hunter() -> void:
	_hunter = CharacterBody3D.new()
	_hunter.name = "Hunter"
	_hunter.collision_layer = 0
	_hunter.collision_mask = 0
	var model := HUNTER.instantiate() as Node3D
	model.name = "Visual"
	_hunter.add_child(model)
	add_child(_hunter)
	var ignored: Array[RID] = [(get_parent() as CollisionObject3D).get_rid()]
	_motion = HunterMotion.new(_hunter, get_viewport().get_camera_3d(), ignored)
	_motion.walk_speed = 3.0
	_motion.run_speed = 7.4
	_motion.attack_windup = EntityBrain.WINDUP


func is_hunter() -> bool:
	return _using_hunter


func use_hunter(enabled: bool) -> void:
	if enabled == _using_hunter:
		return
	_using_hunter = enabled
	if _hunter == null:
		_make_hunter()
	_hunter.visible = enabled
	_vulto.visible = not enabled
	_player.active = not enabled
	if enabled:
		_motion.reset_pose()


func update_visual(delta: float, brain: EntityBrain, distance: float, speed: float) -> void:
	var was_visible := visible
	visible = brain.mode != EntityState.Mode.VANISHED
	if not visible:
		return
	if _using_hunter:
		_hunter.global_basis = Basis.IDENTITY
		_hunter.velocity = -global_basis.z * speed
		_motion.look_target = get_viewport().get_camera_3d()
		_motion.facing = global_rotation.y
		if not was_visible:
			_motion.reset_pose()
		_motion.attack_kind = brain.attack_kind as HunterMotion.Attack
		_motion.attack_time = brain.attack_time
		_motion.update(delta, speed)
		return
	if brain.attack_time >= 0.0:
		if _player.assigned_animation != &"claws":
			_player.play(&"claws", 0.07)
		var kind := brain.attack_kind
		var frame: float
		if brain.attack_time <= EntityBrain.WINDUP:
			var windup := brain.attack_time / EntityBrain.WINDUP
			frame = lerpf(CLAW_START[kind], CLAW_CONTACT[kind], windup)
		else:
			var recovery := (brain.attack_time - EntityBrain.WINDUP) / EntityBrain.RECOVERY
			frame = lerpf(CLAW_CONTACT[kind], CLAW_END[kind], recovery)
		_player.speed_scale = 0.0
		_player.seek(frame / 30.0, true)
		if get_tree().paused:
			_player.advance(delta)
		return
	var clip := &"stare"
	var rate := 1.0
	if speed > 0.35:
		if brain.mode == EntityState.Mode.ATTACK and speed > 5.0:
			clip = &"sprint"
			rate = clampf(speed / 7.4, 0.85, 1.4)
		elif distance < EntityState.ATTACK_TRIGGER_DISTANCE or speed > 3.5:
			clip = &"run"
			rate = clampf(speed / 4.0, 0.8, 1.3)
		else:
			clip = &"walk"
			rate = clampf(speed / 1.9, 0.75, 1.6)
	if _player.assigned_animation != clip:
		_player.play(clip, 0.1)
	_player.speed_scale = rate


func hide_immediately() -> void:
	visible = false

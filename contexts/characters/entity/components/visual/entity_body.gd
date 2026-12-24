class_name EntityBody
extends Node3D

signal footstep

const VULTO := preload("vulto.glb")
const HUNTER := preload("res://contexts/characters/entity/models/hunter/hunter.glb")
const HunterMotion := preload("hunter_animation.gd")
const VULTO_SCALE := 0.94404
const SLOWEST_RUN := 3.9
const RUNS_BEFORE_THE_PLAYER := -10
const SINK_SECONDS := 0.5
const SINK_DEPTH := 4.2
const SINK_LEAN := 0.7
const CLAW_START := [0.0, 22.0, 43.0]
const CLAW_CONTACT := [13.0, 31.0, 57.0]
const CLAW_END := [22.0, 43.0, 70.0]

var contact: EntityContact
var is_rushing := false

var _vulto: Node3D
var _player: AnimationPlayer
var _hunter: CharacterBody3D
var _motion: HunterMotion
var _hide: HunterHide
var _using_hunter := false
var _grip_light := HunterGripLight.new()
var _sinking_time := -1.0


func _ready() -> void:
	add_child(_grip_light)
	process_priority = RUNS_BEFORE_THE_PLAYER
	_vulto = VULTO.instantiate() as Node3D
	_vulto.rotation.y = PI
	_vulto.scale = Vector3.ONE * VULTO_SCALE
	add_child(_vulto)
	var skeleton := _vulto.get_node("Rig/Skeleton3D") as Skeleton3D
	skeleton.add_child(EntityGaze.new())
	EntitySkin.dress(_vulto)
	EntityEyeGlow.add_to_vulto(skeleton)
	_player = _vulto.get_node("AnimationPlayer") as AnimationPlayer
	for clip: StringName in [&"walk", &"run", &"sprint"]:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_player.play(&"stare")
	_player.advance(0.0)


func _process(_delta: float) -> void:
	if _using_hunter and visible:
		_motion.show_gripping_arm()
		_grip_light.follow(PlayerRig.find(get_tree()))


func _make_hunter() -> void:
	_hunter = CharacterBody3D.new()
	_hunter.name = "Hunter"
	_hunter.collision_layer = 0
	_hunter.collision_mask = 0
	var model := HUNTER.instantiate() as Node3D
	model.name = "Visual"
	_hunter.add_child(model)
	EntityEyeGlow.add_to_hunter(model)
	add_child(_hunter)
	HunterGripLight.let_hunter_receive_it(model)
	_hide = HunterHide.new(model)
	var ignored: Array[RID] = [(get_parent() as CollisionObject3D).get_rid()]
	_motion = HunterMotion.new(_hunter, get_viewport().get_camera_3d(), ignored)
	_motion.footstep.connect(footstep.emit)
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


func set_staggered(staggered: bool) -> void:
	if _motion != null:
		_motion.staggered = staggered


func update_visual(delta: float, brain: EntityBrain, speed: float) -> void:
	var is_present := brain.mode != EntityState.Mode.VANISHED
	if not is_present:
		_keep_sinking(delta)
		return
	var was_visible := visible and _sinking_time < 0.0
	_stop_sinking()
	visible = true
	if _using_hunter:
		_hunter.global_basis = Basis.IDENTITY
		_hunter.velocity = -global_basis.z * speed
		_motion.look_target = get_viewport().get_camera_3d()
		_motion.facing = global_rotation.y
		if not was_visible:
			_motion.reset_pose()
		_motion.attack_kind = brain.attack_kind as HunterMotion.Attack
		_motion.contact = contact
		_motion.is_rushing = is_rushing
		_motion.attack_time = brain.attack_time if contact == null else -1.0
		_motion.update(delta, speed)
		_hide.follow_pivots()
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
		elif speed > SLOWEST_RUN:
			clip = &"run"
			rate = clampf(speed / 4.0, 0.8, 1.3)
		else:
			clip = &"walk"
			rate = clampf(speed / 1.9, 0.75, 1.6)
	if _player.assigned_animation != clip:
		_player.play(clip, 0.1)
	_player.speed_scale = rate


func hide_immediately() -> void:
	_grip_light.visible = false
	_stop_sinking()
	visible = false


func sink_into_the_ground() -> void:
	_sinking_time = 0.0


func _keep_sinking(delta: float) -> void:
	if _sinking_time < 0.0:
		visible = false
		return
	_sinking_time += delta
	var sunk := clampf(_sinking_time / SINK_SECONDS, 0.0, 1.0)
	position.y = -SINK_DEPTH * sunk * sunk
	rotation.x = -SINK_LEAN * sunk
	if sunk >= 1.0:
		hide_immediately()


func _stop_sinking() -> void:
	_sinking_time = -1.0
	position.y = 0.0
	rotation.x = 0.0

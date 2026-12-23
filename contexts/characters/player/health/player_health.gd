class_name PlayerHealth
extends CanvasLayer

const MAX_HEALTH := 100
const KIT_HEAL := 30
const KIT_RANGE := 1.8
const HIT_SECONDS := 0.6
const FADE_END := 1.65

var health := MAX_HEALTH
var dead := false
var _fear := 0.0
var _flash := 0.0
var _elapsed := 0.0
var _restarting := false
var _target: SpectralEntity
var _camera: Camera3D
var _start := Transform3D.IDENTITY
var _finish := Transform3D.IDENTITY
var _floor_y := 0.0
var _player: CharacterBody3D
var _damage := ShaderMaterial.new()

@onready var _heart: AudioStreamPlayer = $Heartbeat
@onready var _wound: AudioStreamPlayer = $Wound
@onready var _prompt: Label = $Prompt
@onready var _black: ColorRect = $Black
@onready var _message: VBoxContainer = $Message


func _ready() -> void:
	_damage.shader = preload("damage.gdshader")
	($Injury as ColorRect).material = _damage
	_player = get_parent().get_node_or_null("Player") as CharacterBody3D
	_target = get_parent().get_node_or_null("Entity") as SpectralEntity
	if _target != null:
		_target.struck.connect(hurt_player)
	_heart.finished.connect(_heart.play)
	_heart.play()


func hurt_player(amount: int) -> void:
	if dead or amount <= 0 or not is_instance_valid(_player) or not _player.visible:
		return
	health = maxi(0, health - amount)
	_flash = HIT_SECONDS
	_wound.play()
	if health == 0:
		_die()


func _nearby_kit() -> Node3D:
	if dead or health >= MAX_HEALTH or not is_instance_valid(_player) or not _player.visible:
		return null
	for kit: Node3D in get_tree().get_nodes_in_group("kits_medicos"):
		if (
			not kit.is_queued_for_deletion()
			and _player.global_position.distance_to(kit.global_position) < KIT_RANGE
		):
			return kit
	return null


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if dead:
		get_viewport().set_input_as_handled()
		if key and key.pressed and not key.echo and key.keycode == KEY_F2 and not _restarting:
			_restarting = true
			_restart.call_deferred()
		return
	if key == null or not key.pressed or key.echo or key.keycode != KEY_E:
		return
	var kit := _nearby_kit()
	if kit != null:
		health = mini(MAX_HEALTH, health + KIT_HEAL)
		kit.queue_free()
		_prompt.hide()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	if dead:
		_fall(delta)
	else:
		_prompt.visible = _nearby_kit() != null
		_update_heartbeat(delta)
	var fraction := float(health) / MAX_HEALTH
	_damage.set_shader_parameter(
		"health_fraction", maxf(fraction, 0.5) if dead and _elapsed < FADE_END else fraction
	)
	_damage.set_shader_parameter("hit_strength", _flash / HIT_SECONDS)
	_damage.set_shader_parameter("dead", dead and _elapsed >= FADE_END)


func _update_heartbeat(delta: float) -> void:
	var threat := 0.0
	if is_instance_valid(_target) and _target.is_entity_enabled():
		threat = _target.fear
	_fear = lerpf(_fear, threat, 1.0 - exp(-(3.0 if threat > _fear else 0.5) * delta))
	var db := lerpf(-34.0, -12.0, _fear) if _fear > 0.2 else -80.0
	_heart.volume_db = lerpf(
		_heart.volume_db, -14.0 if health <= 35 else db, minf(delta * 5.0, 1.0)
	)
	_heart.pitch_scale = 1.25 if health <= 15 else lerpf(1.0, 1.3, smoothstep(0.4, 1.0, _fear))


func _die() -> void:
	dead = true
	_heart.stop()
	_prompt.hide()
	($Death as AudioStreamPlayer).play()
	var gun := _player.get_node_or_null("Head/Camera/Gun") as Gun
	if gun != null:
		gun.stop_on_death()
	var game := get_parent()
	var menu := game.get_node_or_null("PauseMenu")
	if menu != null:
		menu.process_mode = Node.PROCESS_MODE_DISABLED
	var torch := game.get_node_or_null("Flashlight") as Node3D
	if torch != null:
		torch.hide()
	_player.velocity = Vector3.ZERO
	var hunter := is_instance_valid(_target) and _target.is_hunter()
	($Message/Cause as Label).text = "O Hunter te alcançou." if hunter else "O Vulto te alcançou."
	_camera = get_viewport().get_camera_3d()
	if _camera != null:
		_start = _camera.global_transform.orthonormalized()
		_floor_y = _player.global_position.y - 0.75
		_finish = _start
		if is_instance_valid(_target):
			var aim := _target.global_position + Vector3.UP * 2.65
			if Vector2(aim.x - _start.origin.x, aim.z - _start.origin.z).length() > 0.05:
				_finish = _start.looking_at(aim)
		_finish = _finish.rotated_local(Vector3.BACK, -1.24 if hunter else 1.23)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true


func _fall(delta: float) -> void:
	if _elapsed >= FADE_END:
		return
	_elapsed += delta
	if is_instance_valid(_target):
		_target.finish_strike(delta)
	if is_instance_valid(_camera):
		var pose := _start.interpolate_with(_finish, smoothstep(0.0, 0.94, _elapsed))
		pose.origin.y = lerpf(_start.origin.y, _floor_y, smoothstep(0.18, 0.95, _elapsed))
		_camera.global_transform = pose
		_camera.fov = lerpf(_camera.fov, 76.0, minf(1.0, 12.0 * delta))
	_black.color.a = smoothstep(0.72, FADE_END, _elapsed)
	_message.visible = _elapsed >= FADE_END


func _restart() -> void:
	get_tree().paused = false
	var result := get_tree().reload_current_scene()
	if result != OK:
		_restarting = false
		get_tree().paused = true
		push_error(error_string(result))


func _exit_tree() -> void:
	if dead and not _restarting and get_tree() != null:
		get_tree().paused = false

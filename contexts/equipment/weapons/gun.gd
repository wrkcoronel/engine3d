class_name Gun
extends Node3D

const SCOPE_FOV := 20.0
const SCOPE_REACHES_EYE_AT := 0.9
const AFTER_RELOAD_COOLDOWN := 0.12
const AIM_BLOCKED_BY_WALL := 0.3
const SCOPED_LOOK_SCALE := 0.26
const AIMED_LOOK_SCALE := 0.6

@export var pistol_only := false
@export var starts_holstered := false
@export_range(0.0, 1.5) var hand_inertia := 0.0
@export var parts_cast_shadow := false

var _arsenal := GunArsenal.new()
var _input_reader := GunInput.new()
var _trigger := GunTrigger.new()
var _flash := GunMuzzleFlash.new()
var _check := AmmoCheck.new()
var _reloader := GunReloader.new()
var _action_state := GunActionState.new()
var _actions: Array[GunAction] = [
	PistolSlideAction.new(), PumpAction.new(), CarbineBoltAction.new(), RifleBoltAction.new()
]
var _switch: GunWeaponSwitch
var _firing: GunFiring
var _aiming := false
var _scoped := false
var _wall_amount := 0.0
var _rig: PlayerRig
var _hand_inertia := GunHandInertia.new()
var _drop := GunDrop.new()
var _hands := GunHands.new()
var _placer := GunModelPlacer.new()
var _captive_drop := GunCaptiveDrop.new()
var _tremble := GunFearTremble.new()

@onready var wall: GunWallAvoid = $WallAvoid
@onready var cover: GunCoverPeek = $CoverPeek
@onready var aim: GunAim = $Aim
@onready var sway: GunSway = $Sway
@onready var recoil: GunRecoil = $Recoil
@onready var sprint: GunSprint = $Sprint
@onready var shooter: GunShooter = $Shooter
@onready var sounds: GunSounds = $Sounds
@onready var scope_overlay: CanvasItem = $ScopeOverlay/Lens
@onready var _held_item: HeldItemAnchor = $HeldItemAnchor


func _ready() -> void:
	_rig = PlayerRig.find_or_create(get_tree(), self)
	if pistol_only:
		_keep_only_the_pistol()
	_action_state.casing_parent = shooter.effects_parent()
	_switch = GunWeaponSwitch.new(
		_arsenal, _trigger, _check, _reloader, _flash, _action_state, _actions, sounds
	)
	_switch.on_equipped = _on_equipped
	_firing = GunFiring.new(
		_arsenal, _trigger, _check, _reloader, _flash, _action_state, _actions, _switch
	)
	_firing.bind_effects(recoil, sounds, shooter, self, _start_reload)
	for stats: WeaponStats in _arsenal.weapons:
		var model := get_node(stats.model_name) as Node3D
		WeaponModelSetup.prepare(model, _actions[stats.action], parts_cast_shadow)
		_switch.models.append(model)
	add_child(_drop)
	_drop.bind(_rig, _arsenal, _switch, shooter)
	_hands.bind(_switch, _check, _reloader, _action_state)
	_placer.bind(_switch, _check, _reloader)
	_switch.equip(0)
	if starts_holstered:
		_switch.holster.start_away()


func stop_on_death() -> void:
	_reloader.cancel()
	_drop.stop()
	_scoped = false
	_aiming = false
	scope_overlay.hide()
	_flash.hide()
	hide()


func shots_fired() -> int:
	return _firing.shots_fired


func _keep_only_the_pistol() -> void:
	for stats: WeaponStats in WeaponCatalog.all():
		var model := get_node(stats.model_name) as Node3D
		model.visible = false
	var pistol: Array[WeaponStats] = [WeaponCatalog.pistol_1911()]
	_arsenal = GunArsenal.with_weapons(pistol)


func _unhandled_input(event: InputEvent) -> void:
	if not _controls_enabled():
		return
	_input_reader.read(event)
	match _input_reader.command:
		GunInput.Command.HOLSTER:
			_switch.put_away_weapon()
		GunInput.Command.RELOAD:
			_request_reload()
		GunInput.Command.SELECT:
			if _arsenal.has_weapon(_input_reader.selected_index):
				_switch.select(_input_reader.selected_index)
		GunInput.Command.NEXT:
			_switch.cycle(1)
		GunInput.Command.PREVIOUS:
			_switch.cycle(-1)
		GunInput.Command.PICK_UP:
			if _drop.pick_up_nearest():
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_trigger.tick(delta)
	_switch.finish_pending()
	var cam := get_viewport().get_camera_3d()
	var captured := _controls_enabled()
	_update_pose_components(delta, cam, captured)
	_update_ammo_check(delta, captured)
	_update_action(delta)
	_flash.update(delta)
	_captive_drop.update(delta, _rig.captivity.is_active())
	if _captive_drop.hides_model() and _reloader.reloading:
		_reloader.cancel()
	_update_tremble(delta, cam)
	_place_model()
	_place_magazine(cam)
	_publish_held_item()
	_publish_hands(delta, cam, captured)
	_firing.update(cam, captured, _aiming, _wall_amount, sprint.amount)


func _controls_enabled() -> bool:
	if _rig.captivity.is_active():
		return false
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _update_pose_components(delta: float, cam: Camera3D, captured: bool) -> void:
	var wants_aim := captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var stats := _arsenal.current_stats()
	wall.update(delta, cam)
	cover.update(delta, _rig, wants_aim, wall.check_distance)
	sprint.update(delta, _rig.is_sprinting)
	_wall_amount = wall.amount * (1.0 - absf(cover.amount)) * (1.0 - sprint.amount)
	var wall_lets_aim := _wall_amount < AIM_BLOCKED_BY_WALL
	_aiming = wants_aim and wall_lets_aim and _hands_ready()
	aim.update(delta, cam, _aiming)
	_scoped = _aiming and stats.has_scope and aim.amount >= SCOPE_REACHES_EYE_AT
	if _scoped:
		cam.fov = SCOPE_FOV
	sway.update(delta, _rig.body, aim.steady())
	recoil.update(delta)
	_update_hand_inertia(delta, cam)
	_switch.holster.update(delta, stats.long_gun)
	var put_away := _switch.holster.hides_model() or _captive_drop.hides_model()
	_switch.hand.model.visible = not _scoped and not put_away
	scope_overlay.visible = _scoped
	_update_look_speed()


func _update_tremble(delta: float, cam: Camera3D) -> void:
	var small_parts := _check.amount
	if _reloader.reloading:
		small_parts = 1.0
	_tremble.update(delta, _rig.fear, aim.amount, small_parts)
	_tremble.sway_scope(cam, _scoped)


func _update_hand_inertia(delta: float, cam: Camera3D) -> void:
	var body_velocity := Vector3.ZERO
	if _rig.body != null:
		body_velocity = _rig.body.velocity
	var view := cam.global_basis.orthonormalized()
	_hand_inertia.update(delta, view, body_velocity, hand_inertia * aim.steady())


func _hands_ready() -> bool:
	if _reloader.reloading:
		return false
	if _switch.holster.holstered:
		return false
	return sprint.amount < GunFiring.SPRINT_BLOCKS


func _update_look_speed() -> void:
	_rig.look_sensitivity_scale = 1.0
	if _aiming:
		_rig.look_sensitivity_scale = AIMED_LOOK_SCALE
	if _scoped:
		_rig.look_sensitivity_scale = SCOPED_LOOK_SCALE


func _update_ammo_check(delta: float, captured: bool) -> void:
	var reload_key_down := captured and Input.is_physical_key_pressed(GunInput.RELOAD_KEY)
	var check_key_down := captured and Input.is_physical_key_pressed(GunInput.CHECK_KEY)
	var allowed := _hands_ready() and not _aiming
	_check.update(delta, reload_key_down, check_key_down, allowed, _trigger.queued_shot)


func _update_action(delta: float) -> void:
	var ammo := _arsenal.current_ammo()
	_action_state.tick(delta)
	_action_state.inspect_amount = _check.amount
	_action_state.checking_chamber = _check.checking_chamber
	_action_state.loaded_rounds = ammo.loaded
	_action_state.rack_share = _reloader.rack_share()
	_current_action().update(_switch.hand.model, _action_state)
	var out_for_check := MagazineRoundsView.is_out_for_check(_current_check_marker(), _check.amount)
	var magazine_out := out_for_check or _reloader.magazine_is_out()
	var rounds := _reloader.magazine_rounds(ammo)
	MagazineRoundsView.update(_switch.hand.model, rounds, magazine_out)


func _place_model() -> void:
	var steady := aim.steady()
	_placer.add_move(wall.pos(_wall_amount), wall.rot(_wall_amount))
	_placer.add_move(sprint.pos(sprint.amount), sprint.rot(sprint.amount))
	_placer.add_move(sway.pos, sway.rot)
	_placer.add_move(_hand_inertia.position, _hand_inertia.rotation)
	_placer.add_move(recoil.pos(steady), recoil.rot(steady))
	_placer.add_move(_tremble.position, _tremble.rotation)
	_placer.add_move(_captive_drop.position(), _captive_drop.rotation())
	_placer.place(aim.amount, _current_check_marker(), _captive_drop.amount)


func _publish_held_item() -> void:
	_held_item.has_item = true
	_held_item.aim_amount = aim.amount
	_held_item.scoped = _scoped
	_held_item.item_transform = _switch.hand.model.global_transform
	_held_item.muzzle_position = _switch.hand.muzzle().global_position
	_held_item.sprint_amount = sprint.amount


func _publish_hands(delta: float, cam: Camera3D, captured: bool) -> void:
	var pressing := captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_hands.update_finger(delta, _firing.shots_fired, pressing, aim.amount)
	var hidden := _captive_drop.amount
	if _scoped:
		hidden = 1.0
	_hands.publish(_held_item, cam, _current_check_marker(), hidden, delta)
	_tremble.shiver(_held_item.hands)


func _place_magazine(cam: Camera3D) -> void:
	if _reloader.reloading:
		_reloader.place_parts(cam)
		return
	var hand := _switch.hand
	var check_marker := _current_check_marker()
	var camera_transform := cam.global_transform
	MagazineInHand.place(
		hand.model, hand.magazine, hand.magazine_rest, check_marker, camera_transform, _check.amount
	)


func _current_check_marker() -> Marker3D:
	var checking_chamber := _check.checking_chamber and not _reloader.reloading
	return AmmoCheckPose.marker(_switch.hand.model, checking_chamber)


func _current_action() -> GunAction:
	return _actions[_arsenal.current_stats().action]


func _request_reload() -> void:
	if not _hands_ready():
		return
	if _arsenal.current_ammo().can_reload():
		_start_reload()
		return
	var is_pistol := _arsenal.current_stats().action == WeaponStats.Action.PISTOL_SLIDE
	_check.start_chamber_check(is_pistol)


func _start_reload() -> void:
	_flash.hide()
	recoil.reset()
	var stats := _arsenal.current_stats()
	var ammo := _arsenal.current_ammo()
	_reloader.start(create_tween(), stats, ammo, sounds, _on_reload_finished)


func _on_reload_finished() -> void:
	_action_state.hammer_down = false
	_trigger.cooldown = AFTER_RELOAD_COOLDOWN


func _on_equipped() -> void:
	recoil.reset()
	aim.reset()

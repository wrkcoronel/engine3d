class_name Flashlight
extends Node3D

enum BeamStyle { WARM, LED, CHEAP }
enum Mount { HAND, CHEST }

const VISUAL_SCENE := preload("res://contexts/equipment/flashlight/models/flashlight_visual.tscn")
const LENS_PATH := "Lens"
const LENS_OFF_META := "lens_off"
const TOGGLE_KEY := KEY_F
const LIGHT_ENERGY := 6.0
const LIGHT_RANGE := 45.0
const BEAM_ANGLE_DEGREES := 26.0
const ANGLE_ATTENUATION := 1.2
const DRAW_SPEED := 3.5
const BEAM_ON_AT := 0.85
const WARM_COLOR := Color(1.0, 0.95, 0.85)
const LED_ANGLE_ATTENUATION := 0.05
const LED_DISTANCE_ATTENUATION := 1.5
const LAYER_TOO_CLOSE_TO_LIGHT := 16
const BEAM_IN_THE_AIR := 0.1
const CHEAP_FLUTTER := 0.025
const CHEAP_DISTANCE_ATTENUATION := 0.8

@export var uses_battery := false
@export var beam_strength := 1.0
@export var beam_style := BeamStyle.WARM
@export var mount := Mount.HAND
@export var beam_angle_degrees := BEAM_ANGLE_DEGREES
@export var starts_on := false

var draw_amount := 0.0
var battery := FlashlightBattery.new()

var _on := false
var _interference := 0.0
var _flicker := FlashlightFlicker.new()
var _glare_guard := BeamGlareGuard.new()
var _phase := 0.0
var _holder_active := true
var _sway := FlashlightSway.new()
var _chest := ChestMount.new()
var _beam: SpotLight3D
var _glow: ChestGlow
var _spill: BeamSpill
var _visual: Node3D
var _lens: MeshInstance3D
var _lens_off_material: Material
var _rig: PlayerRig
var _anchor: HeldItemAnchor


func _ready() -> void:
	add_to_group("held_flashlights")
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_beam = _create_beam()
	add_child(_beam)
	if mount == Mount.CHEST:
		_glow = ChestGlow.new()
		add_child(_glow)
		_spill = BeamSpill.new()
		_spill.light_cull_mask = ~(LAYER_TOO_CLOSE_TO_LIGHT | ChestGlow.HELD_ITEM_LAYER)
		add_child(_spill)
		if beam_style == BeamStyle.CHEAP:
			_glow.set_tint(CheapBeamTexture.LIGHT_COLOR)
			_spill.light_color = CheapBeamTexture.LIGHT_COLOR
	_visual = VISUAL_SCENE.instantiate() as Node3D
	add_child(_visual)
	_lens = _visual.get_node_or_null(LENS_PATH) as MeshInstance3D
	if _lens != null:
		_lens_off_material = _lens.get_meta(LENS_OFF_META, null) as Material
	_apply_state(starts_on)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_find_neighbors()
	_holder_active = _is_holder_active()
	if not _holder_active:
		_hide_while_holder_is_away()
		return
	var aim_amount := 0.0
	var scoped := false
	var view := camera.get_global_transform_interpolated()
	if mount == Mount.CHEST:
		_update_on_chest(delta, view)
		return
	var item_transform := view
	var muzzle_position := view.origin
	var sprint_amount := 0.0
	if _anchor != null and _anchor.has_item:
		aim_amount = _anchor.aim_amount
		scoped = _anchor.scoped
		var smoothing_shift := view * camera.global_transform.affine_inverse()
		item_transform = smoothing_shift * _anchor.item_transform
		muzzle_position = smoothing_shift * _anchor.muzzle_position
		sprint_amount = _anchor.sprint_amount
	_update_battery(delta)
	_update_motion(delta, sprint_amount)
	update(delta, aim_amount, scoped, view, item_transform, muzzle_position)


func _update_on_chest(delta: float, view: Transform3D) -> void:
	_update_battery(delta)
	global_transform = _chest.update(delta, view, _ground_speed())
	_soften_glare(delta)
	_visual.visible = false
	_beam.visible = _on
	_glow.visible = _on
	_spill.visible = _on
	var strength := _beam.light_energy / (LIGHT_ENERGY * beam_strength)
	_glow.set_strength(strength)
	_spill.set_strength(strength)


func _soften_glare(delta: float) -> void:
	var holder: CharacterBody3D = null
	if _rig != null:
		holder = _rig.body
	var distance := BeamGlareGuard.distance_ahead(self, holder)
	_beam.light_energy *= _glare_guard.share_after(delta, distance)


func is_on() -> bool:
	return _on


func beam() -> SpotLight3D:
	return _beam


func visual() -> Node3D:
	return _visual


func update(
	delta: float,
	aim_amount: float,
	scoped: bool,
	camera_transform: Transform3D,
	weapon_transform: Transform3D,
	muzzle_position: Vector3
) -> void:
	var draw_target := 0.0
	if _on:
		draw_target = 1.0
	draw_amount = move_toward(draw_amount, draw_target, delta * DRAW_SPEED)
	var hand_in_camera := (
		camera_transform.affine_inverse() * FlashlightPose.hand_pose(camera_transform)
	)
	var swayed_hand := _sway.apply(hand_in_camera, 1.0)
	var resting_pose := camera_transform * swayed_hand
	var blend := smoothstep(0.0, 1.0, aim_amount)
	if scoped:
		resting_pose = FlashlightPose.scope_pose(camera_transform)
		blend = 0.0
	var aimed_pose := FlashlightPose.under_barrel_pose(weapon_transform, muzzle_position)
	var raised_pose := resting_pose.interpolate_with(aimed_pose, blend)
	var pose_in_camera := camera_transform.affine_inverse() * raised_pose
	var lowered_amount := 1.0 - smoothstep(0.0, 1.0, draw_amount)
	global_transform = (
		camera_transform * FlashlightPose.lowered_pose(pose_in_camera, lowered_amount)
	)
	_visual.visible = draw_amount > 0.0 and not scoped
	_beam.visible = _on and draw_amount >= BEAM_ON_AT


func handle_key(key: InputEventKey) -> void:
	if not _holder_active:
		return
	if not key.pressed:
		return
	if key.echo:
		return
	if key.keycode != TOGGLE_KEY:
		return
	_apply_state(not _on)


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var key := event as InputEventKey
	if key == null:
		return
	handle_key(key)


func sense_threat(strength: float) -> void:
	_interference = maxf(_interference, strength)


func _update_battery(delta: float) -> void:
	_interference = move_toward(_interference, 0.0, delta * 1.8)
	if not _on:
		return
	if uses_battery:
		battery.drain(delta)
	_phase += delta
	var noise := sin(_phase * 31.0) + sin(_phase * 17.0) + sin(_phase * 53.0)
	var energy := LIGHT_ENERGY * beam_strength * (battery.brightness() if uses_battery else 1.0)
	if beam_style == BeamStyle.CHEAP:
		energy *= 1.0 + noise * CHEAP_FLUTTER
	_beam.light_energy = energy * _flicker.brightness_after(delta, _interference)


func _find_neighbors() -> void:
	if _rig == null:
		_rig = PlayerRig.find(get_tree())
	if _anchor == null:
		_anchor = HeldItemAnchor.find(get_tree())


func _update_motion(delta: float, sprint_target: float) -> void:
	_sway.update(delta, _ground_speed(), sprint_target)


func _ground_speed() -> float:
	if _rig == null or _rig.body == null:
		return 0.0
	if not _rig.body.is_on_floor():
		return 0.0
	return Vector2(_rig.body.velocity.x, _rig.body.velocity.z).length()


func _is_holder_active() -> bool:
	if _rig == null:
		return true
	if _rig.body == null:
		return true
	return _rig.body.visible


func _hide_while_holder_is_away() -> void:
	_visual.visible = false
	_beam.visible = false
	if _glow != null:
		_glow.visible = false
		_spill.visible = false


func _apply_state(turned_on: bool) -> void:
	_on = turned_on
	if not turned_on:
		_beam.visible = false
	if not is_instance_valid(_lens):
		return
	if turned_on:
		_lens.material_override = null
	else:
		_lens.material_override = _lens_off_material


func _create_beam() -> SpotLight3D:
	var spot := SpotLight3D.new()
	spot.light_color = WARM_COLOR
	spot.light_energy = LIGHT_ENERGY
	spot.spot_range = LIGHT_RANGE
	spot.spot_angle = beam_angle_degrees
	spot.spot_angle_attenuation = ANGLE_ATTENUATION
	spot.shadow_enabled = true
	spot.visible = false
	match beam_style:
		BeamStyle.LED:
			_make_led(spot)
		BeamStyle.CHEAP:
			_make_cheap(spot)
		_:
			spot.light_projector = FlashlightBeamTexture.create()
	return spot


func _make_cheap(spot: SpotLight3D) -> void:
	_make_sharp_beam(spot)
	spot.light_color = CheapBeamTexture.LIGHT_COLOR
	spot.light_projector = CheapBeamTexture.create()
	spot.spot_attenuation = CHEAP_DISTANCE_ATTENUATION


func _make_led(spot: SpotLight3D) -> void:
	_make_sharp_beam(spot)
	spot.light_color = Color.WHITE
	spot.light_projector = LedBeamTexture.create()


func _make_sharp_beam(spot: SpotLight3D) -> void:
	spot.spot_angle_attenuation = LED_ANGLE_ATTENUATION
	spot.spot_attenuation = LED_DISTANCE_ATTENUATION
	spot.light_specular = 1.6
	spot.light_volumetric_fog_energy = BEAM_IN_THE_AIR
	spot.light_cull_mask = ~LAYER_TOO_CLOSE_TO_LIGHT
	spot.shadow_caster_mask = ~ChestGlow.HELD_ITEM_LAYER

class_name OldCarCabin
extends Node

var _steering_wheel := OldCarSteeringWheel.new()
var _gear_lever := OldCarGearLever.new()
var _handbrake := OldCarHandbrake.new()
var _pedals := OldCarPedals.new()
var _gauges := OldCarGauges.new()
var _arms: OldCarDriverArms
var _panel_light: OmniLight3D


func setup(model: Node3D, arms: OldCarDriverArms, panel_light: OmniLight3D) -> void:
	_arms = arms
	_panel_light = panel_light
	_steering_wheel.setup(model)
	_gear_lever.setup(model)
	_handbrake.setup(model)
	_pedals.setup(model)
	_gauges.setup(model)
	set_driver_present(false)


func set_driver_present(is_present: bool) -> void:
	_arms.visible = is_present
	_panel_light.visible = is_present
	_gauges.set_ignition(is_present)


func light_up(is_on: bool) -> void:
	_gauges.light_up(is_on)


func show_engine_heat(smoke_amount: float) -> void:
	_gauges.show_engine_heat(smoke_amount)


func update(controls: OldCarControls, delta: float) -> void:
	_steering_wheel.update(controls.steer_angle, delta)
	_gear_lever.update(controls.gear, _is_hand_ready(controls, _gear_place()), delta)
	_handbrake.update(
		controls.is_handbrake_pulled, _is_hand_ready(controls, _handbrake_place()), delta
	)
	_pedals.update(controls, _gear_lever.wants_hand(), delta)
	_gauges.update(controls.speed, controls.engine_rpm, delta)
	if controls.has_driver:
		_move_hands(delta)


func lead_exit_hands(moment: float, door_pull: Transform3D, delta: float) -> void:
	if OldCarExitHand.is_done_at(moment):
		_arms.visible = false
		return
	var on_wheel := OldCarDriverHands.on_steering_wheel(ArmSide.LEFT, _steering_wheel)
	var left_pose := OldCarExitHand.left_pose_at(moment, on_wheel, door_pull)
	_arms.update(left_pose, _right_pose(), delta)


func _gear_place() -> OldCarDriverArms.Place:
	return OldCarDriverArms.Place.GEAR_KNOB


func _handbrake_place() -> OldCarDriverArms.Place:
	return OldCarDriverArms.Place.HANDBRAKE


func _is_hand_ready(controls: OldCarControls, place: OldCarDriverArms.Place) -> bool:
	if not controls.has_driver:
		return true
	return _arms.is_right_hand_on(place)


func _move_hands(delta: float) -> void:
	_arms.send_right_hand_to(_wanted_place())
	var left_pose := OldCarDriverHands.on_steering_wheel(ArmSide.LEFT, _steering_wheel)
	_arms.update(left_pose, _right_pose(), delta)


func _wanted_place() -> OldCarDriverArms.Place:
	if _handbrake.wants_hand():
		return OldCarDriverArms.Place.HANDBRAKE
	if _gear_lever.wants_hand():
		return OldCarDriverArms.Place.GEAR_KNOB
	return OldCarDriverArms.Place.STEERING_WHEEL


func _right_pose() -> HandPose:
	match _arms.right_hand_place:
		OldCarDriverArms.Place.HANDBRAKE:
			return OldCarDriverHands.on_handbrake(_handbrake.grip_place())
		OldCarDriverArms.Place.GEAR_KNOB:
			return OldCarDriverHands.on_gear_knob(_gear_lever.knob_position())
	return OldCarDriverHands.on_steering_wheel(ArmSide.RIGHT, _steering_wheel)

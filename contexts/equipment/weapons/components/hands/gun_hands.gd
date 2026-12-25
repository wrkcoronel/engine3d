class_name GunHands
extends RefCounted

const LEFT_LEAVES_AT := 0.05
const LEFT_GONE_AT := 0.45
const RIGHT_LEAVES_AT := 0.6
const RIGHT_GONE_AT := 0.96
const MAGAZINE_FREE_AT := 0.05
const RIGHT_ELBOW_WITH_GUN_TURNED := Vector3(0.79, 0.42, 0.44)
const LEFT_ELBOW_WITH_GUN_TURNED := Vector3(-0.22, -0.34, 0.92)

var _switch: GunWeaponSwitch
var _check: AmmoCheck
var _reloader: GunReloader
var _action_state: GunActionState
var _grips: Dictionary[Node3D, WeaponGrips] = {}
var _model: Node3D
var _left := HandTravel.new()
var _right := HandTravel.new()
var _finger := TriggerFinger.new()


func bind(
	weapon_switch: GunWeaponSwitch,
	check: AmmoCheck,
	reloader: GunReloader,
	action_state: GunActionState
) -> void:
	_switch = weapon_switch
	_check = check
	_reloader = reloader
	_action_state = action_state
	for model: Node3D in weapon_switch.models:
		_grips[model] = WeaponGrips.new(model)


func update_finger(delta: float, shots_fired: int, is_pressing: bool, aim_amount: float) -> void:
	_finger.update(delta, shots_fired, is_pressing, aim_amount)


func publish(
	anchor: HeldItemAnchor, camera: Camera3D, check_marker: Marker3D, hidden: float, delta: float
) -> void:
	var grips := _grips[_switch.hand.model]
	if not grips.has(WeaponGrips.HANDLE):
		return
	_start_over_with(grips.model)
	var frame := grips.model.get_global_transform_interpolated()
	var bolt_by_hand := _switch.current_weapon().action == WeaponStats.Action.RIFLE_BOLT
	var left_choice := LeftHandChoice.of(grips, _check, check_marker, _reloader)
	var right_choice := RightHandChoice.of(grips, _check, _reloader, _action_state, bolt_by_hand)
	_left.go_to(left_choice)
	_right.go_to(right_choice)
	var left := _follow_left(grips, camera, frame, delta)
	var right := _right.follow(grips.held(_right.contact), frame, delta)
	if _right.contact == WeaponGrips.HANDLE:
		_finger.bend(right, grips)
		right.elbow_in_view = _turned_elbow(right, RIGHT_ELBOW_WITH_GUN_TURNED)
	if _left.contact == WeaponGrips.SUPPORT:
		left.elbow_in_view = _turned_elbow(left, LEFT_ELBOW_WITH_GUN_TURNED)
	var away := _switch.holster.amount
	left.weight = (1.0 - smoothstep(LEFT_LEAVES_AT, LEFT_GONE_AT, away)) * (1.0 - hidden)
	right.weight = (1.0 - smoothstep(RIGHT_LEAVES_AT, RIGHT_GONE_AT, away)) * (1.0 - hidden)
	anchor.hands[HeldItemAnchor.LEFT_HAND] = left
	anchor.hands[HeldItemAnchor.RIGHT_HAND] = right


func _turned_elbow(hand: HeldHand, elbow_with_gun_turned: Vector3) -> Vector3:
	return hand.elbow_in_view.lerp(elbow_with_gun_turned, _turned_share())


func _turned_share() -> float:
	if _check.checking_chamber or not _switch.current_weapon().loads_shell_by_shell():
		return 0.0
	return maxf(_reloader.pose.turn, _check.amount)


func _start_over_with(model: Node3D) -> void:
	if model == _model:
		return
	_model = model
	_left.jump_to(WeaponGrips.SUPPORT)
	_right.jump_to(WeaponGrips.HANDLE)


func _follow_left(
	grips: WeaponGrips, camera: Camera3D, frame: Transform3D, delta: float
) -> HeldHand:
	var target := _left_target(grips, camera)
	if not _left.is_turning_through():
		return _left.follow(target, frame, delta)
	var middle_turn := grips.held(_left.turn_through).palm.basis
	return _left.follow(target, frame, delta, middle_turn)


func _left_target(grips: WeaponGrips, camera: Camera3D) -> HeldHand:
	if _left.contact == WeaponGrips.SHELL:
		return ShellHand.held(grips, camera, _reloader.pose)
	if _left.contact == WeaponGrips.MAGAZINE:
		return _around_magazine(grips).opened(_open_hand_share())
	return grips.held(_left.contact)


func _open_hand_share() -> float:
	if not _reloader.is_busy():
		return 0.0
	return _reloader.swap().open_hand_share()


func _around_magazine(grips: WeaponGrips) -> HeldHand:
	if not grips.has(WeaponGrips.MAGAZINE_BASE):
		return grips.held(WeaponGrips.MAGAZINE)
	var hand := _switch.hand
	var pulled := hand.magazine.position.distance_to(hand.magazine_rest)
	var free_share := smoothstep(0.0, MAGAZINE_FREE_AT, pulled)
	var at_base := grips.held(WeaponGrips.MAGAZINE_BASE)
	return at_base.blended_with(grips.held(WeaponGrips.MAGAZINE), free_share)

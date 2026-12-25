extends TestCase

const GAME := preload("res://tests/support/small_game.tscn")
const SECONDS_TO_SETTLE := 20.0 / 60.0
const RELOAD_SLACK := 0.3
const LONGEST_MAGAZINE_RETURN := 400.0 / 60.0
const LARGEST_STEP := 0.09
const MAGAZINE_SEATED := 0.04
const LEFT := HeldItemAnchor.LEFT_HAND
const RIGHT := HeldItemAnchor.RIGHT_HAND

var _gun: Gun
var _switch: GunWeaponSwitch
var _anchor: HeldItemAnchor
var _rig: PlayerRig


func test_both_hands_are_glued_to_the_grips_of_every_weapon() -> void:
	await _start()
	for index: int in _switch.models.size():
		await _hold(index)
		var grips := WeaponGrips.new(_switch.hand.model)
		_assert_on_grip(grips, LEFT, WeaponGrips.SUPPORT)
		_assert_on_grip(grips, RIGHT, WeaponGrips.HANDLE)
		assert_true(grips.has(WeaponGrips.TRIGGER), "arma %d tem pega no gatilho" % index)


func test_hands_never_jump_while_an_empty_gun_is_reloaded() -> void:
	await _start()
	for index: int in _switch.models.size():
		await _hold(index)
		_ammo().loaded = 0
		await _wait(1.0 / 60.0)
		_gun.call("_start_reload")
		var largest := await _largest_step_while_reloading()
		assert_true(largest < LARGEST_STEP, "arma %d: maior passo %.3f m" % [index, largest])
		assert_true(_ammo().is_full(), "arma %d terminou carregada" % index)


func test_left_hand_only_leaves_the_magazine_when_it_is_seated() -> void:
	await _start()
	for index: int in [0, 2]:
		await _hold(index)
		var check: AmmoCheck = _gun.get("_check")
		check.amount = 1.0
		await _wait(1.0 / 60.0)
		assert_eq(_left_contact(), WeaponGrips.MAGAZINE, "arma %d: segura o pente" % index)
		var amount_when_released := await _check_amount_when_released(check)
		assert_true(amount_when_released < MAGAZINE_SEATED, "arma %d: pente encaixado" % index)


func test_left_hand_holds_the_turned_shotgun_from_below() -> void:
	await _start()
	await _hold(1)
	var check: AmmoCheck = _gun.get("_check")
	var reloader: GunReloader = _gun.get("_reloader")
	var grips := WeaponGrips.new(_switch.hand.model)
	var marker := AmmoCheckPose.marker(_switch.hand.model, false)
	check.active = true
	var turned := LeftHandChoice.of(grips, check, marker, reloader)
	assert_eq(turned.contact, WeaponGrips.SUPPORT_GUN_TURNED, "arma virada tem pega propria")
	check.checking_chamber = true
	var tilted := LeftHandChoice.of(grips, check, marker, reloader)
	assert_eq(tilted.contact, WeaponGrips.SUPPORT, "olhando a camara fica na telha")
	check.checking_chamber = false
	check.active = false
	var back := LeftHandChoice.of(grips, check, marker, reloader)
	assert_eq(back.contact, WeaponGrips.SUPPORT, "solta assim que a arma comeca a voltar")


func test_weapons_work_without_arms_in_the_scene() -> void:
	await _start()
	PlayerArms.find(tree).free()
	for index: int in _switch.models.size():
		await _hold(index)
		_ammo().loaded = 0
		_gun.call("_start_reload")
		await _largest_step_while_reloading()
		assert_true(_ammo().is_full(), "arma %d recarrega sem bracos" % index)


func test_left_hand_goes_back_when_the_shot_interrupts_the_shells() -> void:
	await _start()
	await _hold(1)
	_ammo().loaded = 2
	_gun.call("_start_reload")
	await _wait(1.0)
	assert_eq(_left_contact(), WeaponGrips.SHELL, "a mao esta com o cartucho")
	var reloader: GunReloader = _gun.get("_reloader")
	reloader.interrupt(_gun.create_tween())
	await _wait(1.0)
	assert_eq(_left_contact(), WeaponGrips.SUPPORT, "a mao voltou para a telha")


func test_hands_leave_the_gun_when_the_player_is_grabbed_in_the_middle_of_a_reload() -> void:
	await _start()
	await _hold(0)
	_ammo().loaded = 0
	_gun.call("_start_reload")
	await _wait(0.5)
	var eyes := _rig.camera.global_position
	_rig.captivity.hold(eyes, eyes + Vector3.FORWARD, 0.0)
	await _wait(1.0)
	for hand: HeldHand in _anchor.hands:
		assert_eq(hand.weight, 0.0, "preso, a mao larga a arma")
	var height := _rig.camera.to_local(_switch.hand.model.global_position).y
	assert_true(height < -0.5, "a arma saiu do quadro (%.2f)" % height)
	assert_true(not _switch.hand.model.visible, "a arma nao fica pendurada no ar")
	_rig.captivity.throw_away(Vector3.UP)
	await _wait(5.0 / 60.0)
	assert_true(_switch.holster.holstered, "jogado, a arma ficou para tras")


func test_grab_lowers_the_gun_while_the_magazine_is_still_out() -> void:
	await _start()
	await _hold(3)
	_ammo().loaded = 0
	_gun.call("_start_reload")
	await _wait(1.0)
	var eyes := _rig.camera.global_position
	_rig.captivity.hold(eyes, eyes + Vector3.FORWARD, 0.0)
	await _wait(0.5)
	var height := _rig.camera.to_local(_switch.hand.model.global_position).y
	assert_true(height < -0.5, "a arma desce mesmo no meio da troca (%.2f)" % height)
	assert_true(not _switch.hand.model.visible, "e some")


func test_gun_is_not_reloaded_while_the_player_is_held_by_the_neck() -> void:
	await _start()
	for index: int in _switch.models.size():
		await _hold(index)
		_ammo().loaded = 0
		_gun.call("_start_reload")
		await _wait(0.3)
		var eyes := _rig.camera.global_position
		_rig.captivity.hold(eyes, eyes + Vector3.FORWARD, 0.0)
		await _wait(3.5)
		assert_true(not _ammo().is_full(), "arma %d nao carrega sozinha" % index)
		_rig.captivity.release()
		await _wait(1.0)
		assert_true(_switch.hand.model.visible, "arma %d volta para a mao" % index)


func test_gun_comes_back_when_the_player_is_released_without_a_throw() -> void:
	await _start()
	await _hold(0)
	var eyes := _rig.camera.global_position
	_rig.captivity.hold(eyes, eyes + Vector3.FORWARD, 0.0)
	await _wait(1.0)
	_rig.captivity.release()
	await _wait(1.0)
	assert_true(_switch.hand.model.visible, "solto, a arma volta para a mao")
	assert_eq(_anchor.hands[RIGHT].weight, 1.0, "a mao direita volta ao cabo")


func _start() -> void:
	var game := GAME.instantiate()
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	_gun = game.get_node("Player/Head/Camera/Gun") as Gun
	_switch = _gun.get("_switch")
	_anchor = _gun.get("_held_item")
	_rig = _gun.get("_rig")
	await _wait(SECONDS_TO_SETTLE)


func _hold(index: int) -> void:
	_switch.equip(index)
	_switch.holster.holstered = false
	_switch.holster.amount = 0.0
	await _wait(SECONDS_TO_SETTLE)


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func _seconds_of_one_frame() -> float:
	await tree.process_frame
	return tree.root.get_process_delta_time()


func _seconds_to_reload() -> float:
	var stats := _switch.current_weapon()
	if not stats.loads_shell_by_shell():
		return stats.reload_time
	var rounds_when_full := stats.magazine_capacity + 1
	var missing_rounds := rounds_when_full - _ammo().loaded
	return stats.reload_time + stats.shell_reload_time * missing_rounds


func _ammo() -> WeaponAmmo:
	var arsenal: GunArsenal = _gun.get("_arsenal")
	return arsenal.current_ammo()


func _left_contact() -> String:
	var hands: GunHands = _gun.get("_hands")
	var travel: HandTravel = hands.get("_left")
	return travel.contact


func _assert_on_grip(grips: WeaponGrips, side: int, grip_name: String) -> void:
	var hand := _anchor.hands[side]
	var distance := hand.palm.origin.distance_to(grips.held(grip_name).palm.origin)
	var label := "%s na pega %s" % [grips.model.name, grip_name]
	assert_near(distance, 0.0, 0.002, label)
	assert_eq(hand.weight, 1.0, label + " com peso cheio")


func _check_amount_when_released(check: AmmoCheck) -> float:
	var elapsed := 0.0
	while elapsed < LONGEST_MAGAZINE_RETURN:
		if _left_contact() != WeaponGrips.MAGAZINE:
			break
		elapsed += await _seconds_of_one_frame()
	return check.amount


func _largest_step_while_reloading() -> float:
	var reloader: GunReloader = _gun.get("_reloader")
	var longest_wait := _seconds_to_reload() + RELOAD_SLACK
	var last := _palms_in_view()
	var largest := 0.0
	var elapsed := 0.0
	while elapsed < longest_wait:
		if not reloader.reloading:
			break
		elapsed += await _seconds_of_one_frame()
		var now := _palms_in_view()
		for side: int in now.size():
			largest = maxf(largest, now[side].distance_to(last[side]))
		last = now
	assert_true(
		not reloader.reloading, "%s recarrega no tempo do catalogo" % _switch.hand.model.name
	)
	return largest


func _palms_in_view() -> PackedVector3Array:
	var to_view := _rig.camera.get_global_transform_interpolated().affine_inverse()
	var palms := PackedVector3Array()
	for hand: HeldHand in _anchor.hands:
		palms.append(to_view * hand.palm.origin)
	return palms

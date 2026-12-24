extends TestCase

const PLAYER := preload("res://contexts/characters/player/player.tscn")
const ENTITY := preload("res://contexts/characters/entity/entity.tscn")
const LONGEST_SCENE := 700
const SECONDS_TO_SETTLE := 0.8
const FIELD_OF_VIEW := 65.0
const SECONDS_UNTIL_HAND_IS_SEEN := {"Medio1_E": 0.55, "Medio1_D": 0.85}
const EYES_ABOVE_HEAD_JOINT := 0.05
const SLEEVE_AND_CLAW_THICKNESS := 0.055
const FINGERTIP := 0.09
const FINGERTIP_CURVE := 0.07
const FINGER_SPREAD: Array[float] = [-0.045, 0.0, 0.045]
const SLEEVE_BONES: Array[String] = ["Braco_D", "Antebraco_D", "Mao_D"]
const FINGER_BONE_COUNT := 3
const LAMP_BELOW_EYES := 0.3
const LAMP_ABOVE_GROUND := 0.1
const COLLAPSED := 0.4

var _entity: SpectralEntity
var _player: CharacterBody3D
var _camera: Camera3D
var _captivity: PlayerCaptivity
var _hunter: HunterRig
var _frames := 0
var _was_grabbed := false


func test_his_eyes_and_the_hands_share_the_frame() -> void:
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		_build_stage(throw)
		var half_frame := FIELD_OF_VIEW / 2.0
		var highest_eyes := -INF
		var lowest_hand := INF
		while await _advance_until(PlayerCaptivity.State.FLYING):
			var held_seconds := _captivity.progress * HunterGrabMoves.WHIP_END
			if held_seconds < HunterGrabMoves.CLAMP_END or held_seconds > HunterGrabMoves.HOLD_END:
				continue
			var eyes := _hunter.head.global_position + Vector3.UP * EYES_ABOVE_HEAD_JOINT
			highest_eyes = maxf(highest_eyes, _degrees_above_center(eyes))
			for bone_name: String in SECONDS_UNTIL_HAND_IS_SEEN:
				var seconds: float = SECONDS_UNTIL_HAND_IS_SEEN[bone_name]
				if held_seconds < seconds:
					continue
				var knuckles := _bone_place(_player_skeleton(), bone_name).origin
				lowest_hand = minf(lowest_hand, _degrees_above_center(knuckles))
		assert_true(highest_eyes < half_frame, "olhos no quadro, %.0f graus" % highest_eyes)
		assert_true(lowest_hand > -half_frame, "maos no quadro, %.0f graus" % lowest_hand)
		cleanup()


func test_his_claws_stay_out_of_the_sleeve() -> void:
	_build_stage(PlayerCaptivity.Throw.BACKWARD)
	var nearest := INF
	while await _advance_until(PlayerCaptivity.State.FLYING):
		var held_seconds := _captivity.progress * HunterGrabMoves.WHIP_END
		if held_seconds > 0.0 and held_seconds < HunterGrabMoves.LOAD_END:
			nearest = minf(nearest, _claw_to_sleeve())
	assert_true(nearest > SLEEVE_AND_CLAW_THICKNESS, "garra a %.3f m da manga" % nearest)


func test_the_chest_lamp_stays_above_the_ground() -> void:
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		_build_stage(throw)
		var lowest_lamp := INF
		while await _advance_until(PlayerCaptivity.State.FREE):
			var is_down := _captivity.state == PlayerCaptivity.State.DOWN
			var is_rising := _captivity.state == PlayerCaptivity.State.RISING
			if is_rising or (is_down and _captivity.progress > COLLAPSED):
				var lamp_height := _camera.global_position.y - LAMP_BELOW_EYES
				lowest_lamp = minf(lowest_lamp, lamp_height)
		assert_true(lowest_lamp > LAMP_ABOVE_GROUND, "lanterna a %.2f m do chao" % lowest_lamp)
		cleanup()


func _advance_until(last_state: PlayerCaptivity.State) -> bool:
	await tree.physics_frame
	await tree.process_frame
	_frames += 1
	_was_grabbed = _was_grabbed or _captivity.is_held()
	if _frames > LONGEST_SCENE:
		assert_true(false, "a cena terminou no tempo")
		return false
	return not _was_grabbed or _captivity.state != last_state


func _degrees_above_center(point: Vector3) -> float:
	var in_view := _camera.global_transform.affine_inverse() * point
	return rad_to_deg(atan2(in_view.y, -in_view.z))


func _claw_to_sleeve() -> float:
	var sleeve := _sleeve_line()
	var nearest := INF
	for spread: float in FINGER_SPREAD:
		var finger := _finger_line(spread)
		for phalanx: int in finger.size() - 1:
			for part: int in sleeve.size() - 1:
				var closest := Geometry3D.get_closest_points_between_segments(
					finger[phalanx], finger[phalanx + 1], sleeve[part], sleeve[part + 1]
				)
				nearest = minf(nearest, closest[0].distance_to(closest[1]))
	return nearest


func _sleeve_line() -> Array[Vector3]:
	var skeleton := _player_skeleton()
	var line: Array[Vector3] = []
	for bone_name: String in SLEEVE_BONES:
		line.append(_bone_place(skeleton, bone_name).origin)
	return line


func _player_skeleton() -> Skeleton3D:
	return _player.find_child("Skeleton3D", true, false) as Skeleton3D


func _finger_line(spread: float) -> Array[Vector3]:
	var skeleton := _hunter.model.get_node(HunterFingers.SKELETON_PATH) as Skeleton3D
	var beside := HunterGrip.THUMB * spread
	var line: Array[Vector3] = []
	var joint := Transform3D.IDENTITY
	for index: int in FINGER_BONE_COUNT:
		joint = _bone_place(skeleton, HunterFingers.FINGER_BONE % index)
		line.append(joint * beside)
	var tip := HunterGrip.FINGERS * FINGERTIP + HunterGrip.PALM * FINGERTIP_CURVE
	line.append(joint * (beside + tip))
	return line


func _bone_place(skeleton: Skeleton3D, bone_name: String) -> Transform3D:
	var bone := skeleton.find_bone(bone_name)
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone)


func _build_stage(throw: PlayerCaptivity.Throw) -> void:
	_frames = 0
	_was_grabbed = false
	_spawn_ground()
	_player = PLAYER.instantiate() as CharacterBody3D
	_player.position = Vector3(0.0, 0.95, 0.0)
	spawn(_player)
	_camera = _player.get_node("Head/Camera") as Camera3D
	_captivity = (_player.get_node("Rig") as PlayerRig).captivity
	_captivity.forced_throw = throw
	_entity = ENTITY.instantiate() as SpectralEntity
	_entity.starts_as_hunter = true
	_entity.random_seed = 5
	_entity.position = Vector3(0.0, 0.05, -2.0)
	_entity.rotation.y = PI
	spawn(_entity)
	var brain := _entity.get("_brain") as EntityBrain
	brain.mode = EntityState.Mode.ATTACK
	brain.mode_timer = EntityBrain.CHASE_MAX
	brain.relentless = true
	brain.rest_time = SECONDS_TO_SETTLE
	var motion: Object = (_entity.get_node("Body") as EntityBody).get("_motion")
	_hunter = motion.get("_rig")


func _spawn_ground() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 80.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	spawn(ground)

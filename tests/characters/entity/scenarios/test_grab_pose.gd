extends TestCase

enum Phase { CALM, REACHING, WHIPPING, ARM_FALLING }

const PLAYER := preload("res://contexts/characters/player/player.tscn")
const ENTITY := preload("res://contexts/characters/entity/entity.tscn")
const LONGEST_SCENE := 900
const ESCAPE_STEP := 0.1
const FRAMES_AFTER_SCENE := 30
const LIMITS := {
	"passo na chicotada": 0.27,
	"passo no bote": 0.11,
	"passo na queda do braco": 0.16,
	"tranco": 0.05,
	"passo": 0.075,
	"pulso, angulo": 80.0,
	"cotovelo, angulo": 136.0,
	"ombro, torcao": 78.0,
	"torax, invasao": 0.0,
}
const PHASE_NAMES: Array[String] = [
	"passo", "passo no bote", "passo na chicotada", "passo na queda do braco"
]
const SECONDS_TO_SETTLE := 0.8
const CHEST_CENTER := Vector3(0.0, 2.37, 0.0)
const CHEST_RADII := Vector3(0.24, 0.37, 0.175)
const FOREARM_SAMPLES := 6
const ARM_NAMES: Array[String] = ["esquerdo", "direito"]

var _entity: SpectralEntity
var _player: CharacterBody3D
var _captivity: PlayerCaptivity
var _hunter: HunterRig
var _worst := {}
var _last_steps: Array[float] = [0.0, 0.0, 0.0, 0.0]


func test_joints_stay_human_in_every_throw() -> void:
	await _check_every_throw(Vector3(0.0, 0.05, -2.0), PI, "de frente")


func test_joints_stay_human_when_the_player_is_too_close() -> void:
	await _check_every_throw(Vector3(0.0, 0.05, -1.3), PI, "perto demais")


func test_joints_stay_human_when_he_arrives_from_a_curve() -> void:
	await _check_every_throw(Vector3(5.0, 0.05, -4.0), 0.0, "vindo de uma curva")


func test_joints_stay_human_when_the_reach_misses() -> void:
	_build_stage(Vector3(0.0, 0.05, -2.0), PI)
	await _play_scene(false)
	_check_joints("errando o bote")


func _check_every_throw(hunter_place: Vector3, facing: float, label: String) -> void:
	for throw: PlayerCaptivity.Throw in PlayerCaptivity.Throw.values():
		_build_stage(hunter_place, facing)
		_captivity.forced_throw = throw
		await _play_scene(true)
		var throw_name: String = PlayerCaptivity.Throw.find_key(throw)
		_check_joints("%s, %s" % [label, throw_name])
		cleanup()


func _play_scene(expects_grab: bool) -> void:
	_worst = {}
	_last_steps = [0.0, 0.0, 0.0, 0.0]
	var joints := _joint_places()
	var frames_after := 0
	var was_grabbed := false
	var has_reached := false
	for frame: int in LONGEST_SCENE:
		await tree.physics_frame
		await tree.process_frame
		was_grabbed = was_grabbed or _captivity.is_held()
		has_reached = has_reached or _contact() != null
		if not expects_grab and _brain().attack_time >= 0.0:
			_player.global_position.z += ESCAPE_STEP
		var next_joints := _joint_places()
		if frame > 2:
			_measure(joints, next_joints)
		joints = next_joints
		if has_reached and _contact() == null:
			frames_after += 1
		if frames_after > FRAMES_AFTER_SCENE:
			break
	assert_true(has_reached, "ele tentou agarrar")
	assert_eq(was_grabbed, expects_grab, "agarrou so quando devia")


func _measure(joints: Array[Vector3], next_joints: Array[Vector3]) -> void:
	var phase := _phase()
	for arm: int in 2:
		var arm_name := ARM_NAMES[arm]
		var hand_step := joints[arm].distance_to(next_joints[arm])
		var elbow_step := joints[arm + 2].distance_to(next_joints[arm + 2])
		var step_name := PHASE_NAMES[phase]
		_note("mao, %s, %s" % [step_name, arm_name], hand_step)
		_note("cotovelo, %s, %s" % [step_name, arm_name], elbow_step)
		if phase != Phase.WHIPPING:
			var hand_jolt := absf(hand_step - _last_steps[arm])
			var elbow_jolt := absf(elbow_step - _last_steps[arm + 2])
			_note("mao, tranco, %s" % arm_name, hand_jolt)
			_note("cotovelo, tranco, %s" % arm_name, elbow_jolt)
		_last_steps[arm] = hand_step
		_last_steps[arm + 2] = elbow_step
		_note("pulso, angulo, %s" % arm_name, _degrees_from_rest(_hunter.wrists[arm]))
		_note("cotovelo, angulo, %s" % arm_name, _degrees_from_rest(_hunter.elbows[arm]))
		_note("ombro, torcao, %s" % arm_name, _shoulder_twist(arm))
		_note("torax, invasao, %s" % arm_name, 1.0 - _chest_clearance(arm))


func _note(measure: String, value: float) -> void:
	var known: Array = _worst.get(measure, [-INF, ""])
	if value > (known[0] as float):
		var moment := (
			"%s %.2f" % [PlayerCaptivity.State.find_key(_captivity.state), _captivity.progress]
		)
		_worst[measure] = [value, moment]


func _check_joints(label: String) -> void:
	for measure: String in _worst:
		var value: float = _worst[measure][0]
		var limit := _limit_of(measure)
		var message := "%s: %s %.3f em %s" % [label, measure, value, _worst[measure][1]]
		assert_true(value <= limit, message)


func _limit_of(measure: String) -> float:
	for kind: String in LIMITS:
		if measure.contains(kind):
			return LIMITS[kind]
	return 0.0


func _degrees_from_rest(joint: Node3D) -> float:
	var turn := joint.quaternion.normalized()
	return rad_to_deg(Quaternion.IDENTITY.angle_to(turn))


func _shoulder_twist(arm: int) -> float:
	var arm_in_chest := _hunter.torso.basis.inverse() * _hunter.arms[arm].basis
	var twist := HunterJointLimits.shoulder_twist(arm_in_chest, _hunter.elbows[arm].position)
	return rad_to_deg(absf(twist))


func _chest_clearance(arm: int) -> float:
	var to_chest := _hunter.torso.global_transform.affine_inverse()
	var elbow := to_chest * _hunter.elbows[arm].global_position
	var wrist := to_chest * _hunter.wrists[arm].global_position
	var clearance := INF
	for sample: int in FOREARM_SAMPLES + 1:
		var point := elbow.lerp(wrist, float(sample) / FOREARM_SAMPLES)
		clearance = minf(clearance, ((point - CHEST_CENTER) / CHEST_RADII).length())
	return clearance


func _joint_places() -> Array[Vector3]:
	var to_body := _entity.global_transform.affine_inverse()
	var places: Array[Vector3] = []
	for joint: Node3D in _hunter.wrists + _hunter.elbows:
		places.append(to_body * joint.global_position)
	return places


func _phase() -> Phase:
	if _brain().attack_time >= 0.0:
		return Phase.REACHING
	if _captivity.state == PlayerCaptivity.State.FLYING:
		return _phase_after_release()
	var whip_start := HunterGrabMoves.LOAD_END / HunterGrabMoves.WHIP_END
	if _captivity.is_held() and _captivity.progress > whip_start:
		return Phase.WHIPPING
	return Phase.CALM


func _phase_after_release() -> Phase:
	var flight_seconds := _captivity.progress * PlayerCaptive.LONGEST_FLIGHT
	if flight_seconds < HunterGrabMoves.EXTEND_END - HunterGrabMoves.WHIP_END:
		return Phase.WHIPPING
	return Phase.ARM_FALLING


func _brain() -> EntityBrain:
	return _entity.get("_brain") as EntityBrain


func _contact() -> EntityContact:
	var runner: EntityContactRunner = _entity.get("_contacts")
	return runner.current


func _build_stage(hunter_place: Vector3, facing: float) -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 80.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	spawn(ground)
	_player = PLAYER.instantiate() as CharacterBody3D
	_player.position = Vector3(0.0, 0.95, 0.0)
	spawn(_player)
	_captivity = (_player.get_node("Rig") as PlayerRig).captivity
	_entity = ENTITY.instantiate() as SpectralEntity
	_entity.chase_speed = 3.2
	_entity.starts_as_hunter = true
	_entity.random_seed = 5
	_entity.position = hunter_place
	_entity.rotation.y = facing
	spawn(_entity)
	var brain := _brain()
	brain.mode = EntityState.Mode.ATTACK
	brain.mode_timer = EntityBrain.CHASE_MAX
	brain.relentless = true
	brain.rest_time = SECONDS_TO_SETTLE
	var body := _entity.get_node("Body") as EntityBody
	var motion: Object = body.get("_motion")
	_hunter = motion.get("_rig")

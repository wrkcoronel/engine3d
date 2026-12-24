extends TestCase

const HunterMotion := preload(
	"res://contexts/characters/entity/components/visual/hunter_animation.gd"
)
const HUNTER := preload("res://contexts/characters/entity/models/hunter/hunter.glb")
const FRAME := 1.0 / 60.0
const CHASE_SPEED := 3.2
const FRAMES_TO_SETTLE := 180
const FRAMES_MEASURED := 180

var _body: CharacterBody3D
var _motion: HunterMotion
var _rig: HunterRig
var _gait: HunterGait
var _feet: HunterFeet


func test_torso_moves_in_every_frame_of_the_walk() -> void:
	await _walk_until_settled(CHASE_SPEED)
	var turns: Array[float] = []
	for _frame: int in FRAMES_MEASURED:
		var before := _rig.torso.basis.get_rotation_quaternion()
		_advance(CHASE_SPEED)
		turns.append(before.angle_to(_rig.torso.basis.get_rotation_quaternion()))
	turns.sort()
	var usual_turn := turns[floori(turns.size() * .5)]
	assert_true(usual_turn > .003, "o tronco nao fica preso em poses")
	assert_true(turns[-1] < usual_turn * 3.0, "o tronco nao anda aos trancos")


func test_planted_foot_does_not_slide() -> void:
	await _walk_until_settled(CHASE_SPEED)
	assert_true(_longest_slide(0.0) < .02, "o pe de apoio fica plantado em linha reta")


func test_planted_foot_does_not_slide_in_a_curve() -> void:
	await _walk_until_settled(CHASE_SPEED)
	assert_true(_longest_slide(1.2) < .05, "o pe de apoio fica plantado na curva")


func test_swinging_foot_stays_low_and_lands_with_a_soft_knee() -> void:
	await _walk_until_settled(CHASE_SPEED)
	var highest_ankle := 0.0
	var straightest_knee := INF
	for _frame: int in FRAMES_MEASURED:
		_advance(CHASE_SPEED)
		for index: int in _feet.feet.size():
			if not _feet.feet[index].swinging:
				continue
			highest_ankle = maxf(highest_ankle, _rig.ankles[index].global_position.y)
			var knee_bend := _rig.knees[index].quaternion.get_angle()
			straightest_knee = minf(straightest_knee, knee_bend)
	assert_true(highest_ankle < .40, "o pe passa rente ao chao")
	assert_true(straightest_knee > deg_to_rad(8.0), "a perna nao estica como em marcha")


func test_hips_sink_smoothly_onto_the_landing_foot() -> void:
	await _walk_until_settled(CHASE_SPEED)
	var heights: Array[float] = []
	var lowest_after_contact: Array[float] = []
	var fastest_change := 0.0
	var landing_height := INF
	var lowest_height := INF
	for _frame: int in FRAMES_MEASURED:
		var was_swinging := _feet.feet[HunterRig.LEFT].swinging
		var height_before := _rig.model.position.y
		_advance(CHASE_SPEED)
		var height := _rig.model.position.y
		heights.append(height)
		fastest_change = maxf(fastest_change, absf(height - height_before))
		lowest_height = minf(lowest_height, height)
		if was_swinging and not _feet.feet[HunterRig.LEFT].swinging:
			if landing_height < INF:
				lowest_after_contact.append(landing_height - lowest_height)
			landing_height = height
			lowest_height = height
	assert_true(lowest_after_contact.size() >= 2, "deu passos suficientes para medir")
	for sinking: float in lowest_after_contact:
		assert_true(sinking > .015, "o quadril ainda desce depois do contato")
	var travel: float = heights.max() - heights.min()
	assert_true(travel > .07, "o peso aparece no sobe e desce do quadril")
	assert_true(fastest_change < .02, "o quadril nao cai de uma vez")


func test_steps_are_slow_for_its_size() -> void:
	await _walk_until_settled(CHASE_SPEED)
	var steps_per_second := 2.0 * CHASE_SPEED / _gait.cycle_distance
	assert_true(steps_per_second < 2.2, "a cadencia e pesada, nao de marcha")


func test_idle_keeps_the_held_poses() -> void:
	await _walk_until_settled(0.0)
	var held_frames := 0
	for _frame: int in FRAMES_MEASURED:
		var before := _rig.torso.transform
		_advance(0.0)
		if _rig.torso.transform.is_equal_approx(before):
			held_frames += 1
	assert_true(held_frames > FRAMES_MEASURED * .5, "parado ele continua travando em poses")


func _longest_slide(turn_speed: float) -> float:
	var longest := 0.0
	var slid: Array[float] = [0.0, 0.0]
	for _frame: int in FRAMES_MEASURED:
		var anchors: Array[Vector3] = []
		var planted: Array[bool] = []
		for foot: HunterFoot in _feet.feet:
			anchors.append(foot.anchor)
			planted.append(foot.is_planted())
		_advance(CHASE_SPEED, turn_speed)
		for index: int in _feet.feet.size():
			var foot := _feet.feet[index]
			if not planted[index] or not foot.is_planted():
				slid[index] = 0.0
				continue
			slid[index] += foot.anchor.distance_to(anchors[index])
			longest = maxf(longest, slid[index])
	return longest


func _walk_until_settled(speed: float) -> void:
	_spawn_ground()
	_body = CharacterBody3D.new()
	var model := HUNTER.instantiate() as Node3D
	model.name = "Visual"
	_body.add_child(model)
	spawn(_body)
	await tree.physics_frame
	await tree.physics_frame
	_motion = HunterMotion.new(_body, null, [_body.get_rid()] as Array[RID])
	_rig = _motion.get("_rig") as HunterRig
	_gait = _motion.get("_gait") as HunterGait
	_feet = _motion.get("_feet") as HunterFeet
	for _frame: int in FRAMES_TO_SETTLE:
		_advance(speed)


func _spawn_ground() -> void:
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(200.0, 1.0, 200.0)
	collision.shape = slab
	collision.position.y = -.5
	ground.add_child(collision)
	spawn(ground)


func _advance(speed: float, turn_speed: float = 0.0) -> void:
	_motion.facing += turn_speed * FRAME
	var forward := -Basis(Vector3.UP, _motion.facing).z
	_body.velocity = forward * speed
	_body.global_position += _body.velocity * FRAME
	_motion.update(FRAME, speed)

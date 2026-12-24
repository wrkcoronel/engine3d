extends TestCase

const STEP := 1.0 / 60.0
const EYE_HEIGHT := 1.6
const EFFORT_EYE_HEIGHT := 0.6
const HEIGHT_OF_IMPACT := 0.85
const LARGEST_JOLT := 0.06
const SHARPEST_TURN := 0.5
const ALL_LANDINGS: Array[PlayerCaptivity.Landing] = [
	PlayerCaptivity.Landing.FACE_DOWN,
	PlayerCaptivity.Landing.FACE_UP,
	PlayerCaptivity.Landing.LEFT_SIDE,
	PlayerCaptivity.Landing.RIGHT_SIDE,
]

const THROW_OF_LANDING := {
	PlayerCaptivity.Landing.FACE_DOWN: PlayerCaptivity.Throw.FORWARD,
	PlayerCaptivity.Landing.FACE_UP: PlayerCaptivity.Throw.BACKWARD,
	PlayerCaptivity.Landing.LEFT_SIDE: PlayerCaptivity.Throw.LEFT,
	PlayerCaptivity.Landing.RIGHT_SIDE: PlayerCaptivity.Throw.RIGHT,
}

var _context: HandPoseContext
var _hands: CaptiveHands
var _previous_steps := PackedVector3Array()


func test_hands_that_push_match_the_side_of_the_fall() -> void:
	var left := ArmSide.LEFT
	var right := ArmSide.RIGHT
	var expected: Array[Array] = [[true, true], [false, true], [false, true], [true, false]]
	for landing: PlayerCaptivity.Landing in ALL_LANDINGS:
		var pushing := [RisingHands.pushes(left, landing), RisingHands.pushes(right, landing)]
		assert_eq(pushing, expected[landing], "maos que empurram na queda %d" % landing)


func test_turning_from_the_back_goes_over_the_left_shoulder() -> void:
	var on_the_back := CaptivePose.lying(PlayerCaptivity.Landing.FACE_UP)
	assert_true(on_the_back.roll > 0.0, "a camera vira para o lado que deixa a direita livre")


func test_palm_stays_still_on_the_ground_while_the_camera_rises() -> void:
	for landing: PlayerCaptivity.Landing in ALL_LANDINGS:
		_start(landing)
		_fall_and_lie(landing)
		var side := ArmSide.RIGHT
		if landing == PlayerCaptivity.Landing.RIGHT_SIDE:
			side = ArmSide.LEFT
		var places := _rise(landing, side)
		assert_true(places.size() > 12, "queda %d: a palma fica apoiada" % landing)
		var drift := 0.0
		for place: Vector3 in places:
			drift = maxf(drift, place.distance_to(places[0]))
			assert_near(place.y, 0.0, 0.02, "queda %d: a palma esta no chao" % landing)
		assert_near(drift, 0.0, 0.001, "queda %d: a palma nao escorrega" % landing)


func test_hands_never_jump_in_any_fall() -> void:
	for landing: PlayerCaptivity.Landing in ALL_LANDINGS:
		_start(landing)
		var largest := _fall_and_lie(landing)
		_context.rig.captivity.start_rising()
		for step: int in range(1, 101):
			var progress := step / 100.0
			_look_while_rising(landing, progress)
			largest = maxf(largest, _advance(progress))
		assert_true(largest < LARGEST_JOLT, "queda %d: maior tranco %.3f" % [landing, largest])


func test_changing_the_fall_in_flight_blends_the_pose() -> void:
	_start(PlayerCaptivity.Landing.FACE_UP)
	var captivity := _context.rig.captivity
	captivity.throw_away(Vector3.FORWARD)
	for step: int in 40:
		_advance(0.0)
	captivity.landing = PlayerCaptivity.Landing.LEFT_SIDE
	assert_true(_advance(0.0) < 0.03, "a troca de queda nao da salto")


func test_hands_grab_the_forearm_and_let_go_when_it_is_out_of_reach() -> void:
	_start(PlayerCaptivity.Landing.FACE_UP)
	var captivity := _context.rig.captivity
	var eye := _context.view.origin
	captivity.hold(eye, eye + Vector3.FORWARD, 1.0)
	captivity.grip_wrist = eye + Vector3(-0.1, -0.2, -0.24)
	captivity.grip_elbow = eye + Vector3(-0.4, -0.6, -0.8)
	for step: int in 60:
		_advance(0.0)
	for side: int in ArmSide.BOTH:
		var place := _hands.hands[side].palm.origin
		var on_arm := Geometry3D.get_closest_point_to_segment(
			place, captivity.grip_wrist, captivity.grip_elbow
		)
		assert_near(place.distance_to(on_arm), 0.034, 0.02, "mao %d encosta no braco" % side)
	captivity.grip_wrist += Vector3.FORWARD * 3.0
	captivity.grip_elbow += Vector3.FORWARD * 3.0
	for step: int in 60:
		assert_true(_advance(0.0) < LARGEST_JOLT, "soltar nao da salto")
	for side: int in ArmSide.BOTH:
		var strain := ArmReach.strain(_context.shoulder(side), _hands.hands[side].palm)
		assert_true(strain < 1.0, "mao %d volta para o alcance" % side)


func test_grip_never_flips_when_the_body_swings_around_the_arm() -> void:
	_start(PlayerCaptivity.Landing.FACE_UP)
	var captivity := _context.rig.captivity
	var eye := _context.view.origin
	captivity.hold(eye, eye + Vector3.FORWARD, 1.0)
	captivity.grip_wrist = eye + Vector3(-0.1, -0.2, -0.24)
	captivity.grip_elbow = eye + Vector3(-0.4, -0.6, -0.8)
	for step: int in 60:
		_advance(0.0)
	var start := _context.view
	var sharpest := 0.0
	for step: int in 90:
		var before := [_hands.hands[0].palm.basis, _hands.hands[1].palm.basis]
		var swing := Basis(Vector3.UP, step * TAU / 180.0)
		_context.view.basis = swing * start.basis
		_advance(0.0)
		for side: int in ArmSide.BOTH:
			var turn := before[side] as Basis
			var palm := _hands.hands[side].palm.basis.get_rotation_quaternion()
			sharpest = maxf(sharpest, turn.get_rotation_quaternion().angle_to(palm))
	assert_true(sharpest < SHARPEST_TURN, "maior giro num quadro %.2f rad" % sharpest)


func test_hands_rise_in_front_of_the_eyes_before_grabbing() -> void:
	_start(PlayerCaptivity.Landing.FACE_UP)
	var captivity := _context.rig.captivity
	var eye := _context.view.origin
	captivity.hold(eye, eye + Vector3.FORWARD, 1.0)
	captivity.grip_wrist = eye + Vector3(-0.1, -0.3, -0.1)
	captivity.grip_elbow = eye + Vector3(-0.4, -0.8, -0.6)
	for step: int in 14:
		_advance(0.0)
	for side: int in ArmSide.BOTH:
		var place := _context.view.affine_inverse() * _hands.hands[side].palm.origin
		var angle_below := rad_to_deg(atan2(-place.y, -place.z))
		assert_true(angle_below < 32.5, "mao %d aparece antes de agarrar" % side)


func test_free_hands_leave_the_screen() -> void:
	_start(PlayerCaptivity.Landing.FACE_UP)
	_context.rig.captivity.throw_away(Vector3.FORWARD)
	for step: int in 30:
		_advance(0.0)
	_context.rig.captivity.release()
	for step: int in 30:
		_advance(0.0)
	for side: int in ArmSide.BOTH:
		assert_near(_hands.hands[side].weight, 0.0, 0.001, "mao %d some quando esta livre" % side)


func _start(landing: PlayerCaptivity.Landing) -> void:
	var body := CharacterBody3D.new()
	spawn(body)
	body.global_position = Vector3(0.0, CaptiveFrame.BODY_CENTER_HEIGHT, 0.0)
	var rig := PlayerRig.new()
	body.add_child(rig)
	rig.body = body
	rig.captivity.plan_throw(THROW_OF_LANDING[landing] as PlayerCaptivity.Throw)
	_context = HandPoseContext.new()
	_context.rig = rig
	_context.delta = STEP
	_context.world = body.get_world_3d()
	_hands = CaptiveHands.new()
	_previous_steps = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	_look(EYE_HEIGHT, 0.0, 0.0)
	_hands.update(_context)


func _fall_and_lie(landing: PlayerCaptivity.Landing) -> float:
	var captivity := _context.rig.captivity
	var lying := CaptivePose.lying(landing)
	captivity.throw_away(Vector3.FORWARD)
	var largest := 0.0
	for step: int in 45:
		var height_lost := (EYE_HEIGHT - HEIGHT_OF_IMPACT) * pow(step / 44.0, 2.0)
		_look(EYE_HEIGHT - height_lost, 0.0, 0.0)
		var advanced := _advance(0.0)
		if step > 1:
			largest = maxf(largest, advanced)
	captivity.hit_the_ground()
	for step: int in range(1, 61):
		var share := smoothstep(0.0, 0.4, step / 60.0)
		var eye_height := lerpf(HEIGHT_OF_IMPACT, EYE_HEIGHT - lying.drop, share)
		_look(eye_height, lying.pitch * share, lying.roll * share)
		largest = maxf(largest, _advance(step / 60.0))
	return largest


func _rise(landing: PlayerCaptivity.Landing, side: int) -> PackedVector3Array:
	var captivity := _context.rig.captivity
	captivity.start_rising()
	var places := PackedVector3Array()
	for step: int in range(1, 101):
		var progress := step / 100.0
		_look_while_rising(landing, progress)
		_advance(progress)
		var push := RisingHands.push_share(progress, captivity.roll_share)
		if push > 0.2 and push < 0.5:
			places.append(_hands.hands[side].palm.origin)
	return places


func _look_while_rising(landing: PlayerCaptivity.Landing, progress: float) -> void:
	var start := CaptivePose.lying(landing)
	var roll_share := _context.rig.captivity.roll_share
	var turned := smoothstep(0.0, maxf(roll_share, 0.15), progress)
	var pose := start.blended_with(CaptivePose.prone(), turned)
	var push := RisingHands.push_share(progress, roll_share)
	var eye_height := EYE_HEIGHT - pose.drop
	eye_height = lerpf(eye_height, EFFORT_EYE_HEIGHT, smoothstep(0.0, 0.5, push))
	eye_height = lerpf(eye_height, EYE_HEIGHT, smoothstep(0.5, 1.0, push))
	var pitch := lerpf(pose.pitch, 0.0, smoothstep(0.5, 1.0, push))
	_look(eye_height, pitch, pose.roll)


func _look(eye_height: float, pitch: float, roll: float) -> void:
	var turn := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	_context.view = Transform3D(turn, Vector3(0.0, eye_height, 0.0))


func _advance(progress: float) -> float:
	var before := [_hands.hands[0].palm.origin, _hands.hands[1].palm.origin]
	_context.rig.captivity.progress = progress
	_hands.update(_context)
	var largest := 0.0
	for side: int in ArmSide.BOTH:
		var place: Vector3 = before[side]
		var moved := _hands.hands[side].palm.origin - place
		largest = maxf(largest, moved.distance_to(_previous_steps[side]))
		_previous_steps[side] = moved
	return largest

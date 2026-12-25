extends TestCase

const SEAT := Transform3D(Basis.IDENTITY, Vector3(-0.36, 1.14, 0.3))
const STANDING := Transform3D(Basis.IDENTITY, Vector3(-1.6, 1.6, 0.35))
const STEP := 1.0 / 60.0
const LARGEST_MOVE_PER_STEP := 0.05
const LARGEST_TURN_PER_STEP := deg_to_rad(4.0)
const ROOF_EDGE_HEIGHT := 1.3
const BODY_SIDE := -0.86


func test_comeca_no_banco_e_termina_em_pe() -> void:
	var path := OldCarExitPath.new(SEAT, STANDING, false)
	var first := path.head_at(0.0)
	var last := path.head_at(path.seconds())
	assert_near(first.origin.distance_to(SEAT.origin), 0.0, 0.001, "comeca nos olhos do banco")
	assert_near(last.origin.distance_to(STANDING.origin), 0.0, 0.001, "termina nos olhos em pe")
	assert_near((-last.basis.z).angle_to(Vector3.FORWARD), 0.0, 0.01, "olhando para a frente")


func test_a_cabeca_nao_da_pulos() -> void:
	var path := OldCarExitPath.new(SEAT, STANDING, true)
	var before := path.head_at(0.0)
	var moment := STEP
	while moment < path.seconds():
		var now := path.head_at(moment)
		var turn := (-before.basis.z).angle_to(-now.basis.z)
		var move := before.origin.distance_to(now.origin)
		assert_true(move < LARGEST_MOVE_PER_STEP, "anda suave em %.2f s" % moment)
		assert_true(turn < LARGEST_TURN_PER_STEP, "vira suave em %.2f s" % moment)
		before = now
		moment += STEP


func test_so_passa_pelo_vao_com_a_porta_aberta_e_abaixado() -> void:
	var path := OldCarExitPath.new(SEAT, STANDING, true)
	var moment := 0.0
	while moment < path.seconds():
		var head := path.head_at(moment).origin
		var is_inside := head.x > BODY_SIDE
		if is_inside:
			assert_true(head.y < ROOF_EDGE_HEIGHT, "abaixa a cabeca em %.2f s" % moment)
		else:
			assert_near(path.door_share_at(moment), 1.0, 0.001, "porta aberta em %.2f s" % moment)
		moment += STEP


func test_olha_para_a_fumaca_no_capo() -> void:
	var path := OldCarExitPath.new(SEAT, STANDING, true)
	_check_eyes_on(path, OldCarExitPath.EYES_ON_ENGINE_MOMENT, OldCarExitPath.ENGINE)
	_check_eyes_on(path, OldCarExitPath.WATCH_END, OldCarExitPath.SMOKE_ABOVE)


func _check_eyes_on(path: OldCarExitPath, moment: float, target: Vector3) -> void:
	var head := path.head_at(moment)
	var gaze := -head.basis.z
	assert_near(gaze.angle_to(target - head.origin), 0.0, 0.02, "olha para %s" % target)

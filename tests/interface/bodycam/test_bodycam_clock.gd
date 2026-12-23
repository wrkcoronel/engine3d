extends TestCase


func test_clock_texts() -> void:
	assert_eq(BodycamClock.elapsed_text(3725.4), "01:02:05", "tempo gravando")
	assert_eq(BodycamClock.wall_clock_text(65.0), "15/12/2026  03:13:05", "relogio")
	assert_true(BodycamClock.rec_dot_visible(0.5), "REC aceso")
	assert_true(not BodycamClock.rec_dot_visible(1.5), "REC pisca")

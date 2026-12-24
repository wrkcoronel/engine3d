extends TestCase

const STEP := 0.5


func test_losing_the_weapon_gives_time_to_search() -> void:
	var truce := WeaponSearchTruce.new()
	truce.advance(STEP, 0, false)
	assert_true(not truce.is_on(), "sem arma perdida ele caca normalmente")
	truce.advance(STEP, 1, true)
	assert_true(truce.is_on(), "perdeu a arma, comeca o sossego")
	truce.advance(20.0, 1, true)
	assert_near(truce.seconds_left, WeaponSearchTruce.SEARCH_SECONDS, 0.01, "no chao nao conta")


func test_search_time_runs_out_even_without_the_weapon() -> void:
	var truce := WeaponSearchTruce.new()
	truce.advance(STEP, 1, true)
	truce.advance(WeaponSearchTruce.SEARCH_SECONDS - 1.0, 1, false)
	assert_true(truce.is_on(), "ainda procurando")
	truce.advance(1.5, 1, false)
	assert_true(not truce.is_on(), "acabou o tempo, ele volta mesmo assim")


func test_finding_the_weapon_brings_him_back_soon() -> void:
	var truce := WeaponSearchTruce.new()
	truce.advance(STEP, 1, true)
	truce.advance(STEP, 1, false)
	truce.advance(STEP, 0, false)
	assert_true(truce.is_on(), "da um respiro com a arma na mao")
	assert_true(truce.seconds_left <= WeaponSearchTruce.SECONDS_AFTER_FINDING, "volta logo")


func test_a_second_loss_starts_the_time_again() -> void:
	var truce := WeaponSearchTruce.new()
	truce.advance(STEP, 1, false)
	truce.advance(WeaponSearchTruce.SEARCH_SECONDS, 1, false)
	truce.advance(STEP, 2, true)
	assert_near(truce.seconds_left, WeaponSearchTruce.SEARCH_SECONDS, 0.01, "tempo inteiro de novo")


func test_he_leaves_out_of_sight_or_right_after_the_player_stands() -> void:
	var truce := WeaponSearchTruce.new()
	truce.advance(STEP, 1, true)
	assert_true(truce.should_leave(false), "some quando ninguem olha")
	assert_true(not truce.should_leave(true), "nao some na cara do jogador no chao")
	truce.advance(WeaponSearchTruce.LONGEST_GOODBYE, 1, false)
	assert_true(truce.should_leave(true), "de pe, nao da mais para esperar")

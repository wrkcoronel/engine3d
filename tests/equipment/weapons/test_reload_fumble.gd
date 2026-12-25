extends TestCase

const DRAWS := 300
const SEED := 7


func test_without_fear_nothing_goes_wrong() -> void:
	var random := _random()
	for draw: int in DRAWS:
		var magazine := ReloadFumble.with_magazine(0.0, random)
		var shells := ReloadFumble.with_shells(0.0, 6, random)
		assert_eq(magazine.misses, 0, "sem medo o pente entra de primeira")
		assert_eq(magazine.slowness, 1.0, "sem medo nao demora mais")
		assert_eq(magazine.extra_seconds(), 0.0, "sem medo nao tem tempo extra")
		assert_true(not shells.missed_shells.has(true), "sem medo todo cartucho entra")


func test_panic_misses_one_to_three_times_and_varies() -> void:
	var random := _random()
	var seen: Array[int] = []
	for draw: int in DRAWS:
		var misses := ReloadFumble.with_magazine(1.0, random).misses
		if not seen.has(misses):
			seen.append(misses)
	seen.sort()
	assert_eq(seen, [1, 2, 3] as Array[int], "em panico erra de uma a tres vezes")


func test_low_fear_usually_does_not_miss() -> void:
	var random := _random()
	var missed := 0
	for draw: int in DRAWS:
		if ReloadFumble.with_magazine(0.3, random).misses > 0:
			missed += 1
	assert_true(missed < DRAWS * 0.2, "com pouco medo errou %d de %d" % [missed, DRAWS])


func test_the_same_seed_gives_the_same_fumble() -> void:
	var first := ReloadFumble.with_shells(1.0, 6, _random())
	var second := ReloadFumble.with_shells(1.0, 6, _random())
	assert_eq(first.missed_shells, second.missed_shells, "a semente repete os erros")
	assert_eq(first.missed_shells.size(), 6, "um sorteio por cartucho")


func test_steps_wait_while_the_magazine_misses() -> void:
	var fumble := ReloadFumble.new()
	fumble.misses = 2
	fumble.starts_at = 1.0
	var missing := 2.0 * ReloadFumble.MISS_SECONDS
	assert_near(fumble.steps_elapsed(0.8), 0.8, 0.0001, "antes do erro anda normal")
	assert_near(fumble.steps_elapsed(1.0 + missing * 0.5), 1.0, 0.0001, "errando nao avanca")
	assert_near(fumble.misses_elapsed(1.0 + missing * 0.5), 1.0, 0.0001, "ja errou uma vez")
	assert_near(fumble.steps_elapsed(1.5 + missing), 1.5, 0.0001, "depois segue de onde parou")


func test_each_miss_starts_and_ends_at_the_mouth_of_the_well() -> void:
	for share: float in [0.0, 1.0]:
		assert_near(ReloadFumble.reach(share), 0.0, 0.0001, "nao comeca encostado")
		assert_near(ReloadFumble.slip(share), 0.0, 0.0001, "nao comeca torto")
		assert_near(ReloadFumble.back_off(share), 0.0, 0.0001, "nao comeca recuado")
	assert_near(ReloadFumble.reach(ReloadFumble.TOUCHES_AT), 1.0, 0.0001, "bate na borda")


func _random() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	return random

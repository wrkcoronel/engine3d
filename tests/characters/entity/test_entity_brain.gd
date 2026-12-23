extends TestCase


func test_vanished_entity_reappears_and_requests_relocate() -> void:
	var brain := EntityBrain.new()
	brain.mode = EntityState.Mode.VANISHED
	brain.mode_timer = 1.0
	var random := _seeded_random(10)

	brain.advance(1.5, 20.0, false, random)
	assert_true(brain.wants_relocate, "pede nova posicao ao reaparecer")
	var is_visible_mode := (
		brain.mode == EntityState.Mode.STARE or brain.mode == EntityState.Mode.STALK
	)
	assert_true(is_visible_mode, "reaparece observando ou perseguindo")


func test_staring_long_enough_triggers_vanish_or_attack() -> void:
	var brain := EntityBrain.new()
	brain.mode = EntityState.Mode.STARE
	brain.mode_timer = 10.0
	var random := _seeded_random(7)

	brain.advance(EntityState.LOOKED_AT_TRIGGER_SECONDS + 0.1, 12.0, true, random)
	assert_true(brain.triggered_glitch_flash, "dispara glitch ao reagir ao olhar")
	var reacted := brain.mode == EntityState.Mode.VANISHED or brain.mode == EntityState.Mode.ATTACK
	assert_true(reacted, "ou some ou avanca para atacar")


func test_chase_strikes_after_windup_and_keeps_pursuing() -> void:
	var brain := EntityBrain.new()
	brain.mode = EntityState.Mode.ATTACK
	brain.mode_timer = 4.0
	var random := _seeded_random(3)
	brain.advance(0.1, 2.0, true, random)
	assert_true(not brain.triggered_attack_strike, "arma antes de atingir")
	brain.advance(EntityBrain.WINDUP, 2.0, true, random)
	assert_true(brain.triggered_attack_strike, "registra impacto junto da garra")
	assert_true(brain.triggered_glitch_flash, "dispara efeito no impacto")
	assert_eq(brain.mode, EntityState.Mode.ATTACK, "continua perseguindo")
	brain.advance(0.1, 2.0, true, random)
	assert_true(not brain.triggered_attack_strike, "um impacto por golpe")


func test_hunt_respects_walls_and_dodges() -> void:
	var brain := EntityBrain.new()
	var random := _seeded_random(4)
	brain.mode = EntityState.Mode.STARE
	brain.advance(0.1, 3.0, false, random)
	assert_eq(brain.mode, EntityState.Mode.ATTACK, "aproximar dispara a caçada")
	brain.advance(0.1, 2.0, false, random, false)
	assert_true(brain.attack_time < 0.0, "parede impede o golpe")
	brain.advance(0.1, 2.0, false, random)
	brain.advance(EntityBrain.WINDUP, 4.0, false, random)
	assert_true(not brain.triggered_attack_strike, "sair do alcance evita o golpe")


func test_taking_a_hit_makes_the_entity_vanish_in_a_glitch() -> void:
	var brain := EntityBrain.new()
	brain.mode = EntityState.Mode.STARE
	var random := _seeded_random(9)

	brain.react_to_hit(random)
	assert_true(brain.triggered_glitch_flash, "dispara glitch ao levar tiro")
	assert_eq(brain.mode, EntityState.Mode.VANISHED, "some ao ser atingida")


func _seeded_random(seed_value: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	return random


func test_attack_sequence_and_escape() -> void:
	var brain := EntityBrain.new()
	var random := _seeded_random(7)
	brain.mode = EntityState.Mode.ATTACK
	brain.mode_timer = 35.0
	for kind: int in [0, 1, 2, 0]:
		brain.advance(0.2, 2.0, true, random)
		assert_eq(brain.attack_kind, kind, "alterna os três golpes em ordem")
		brain.advance(0.4, 2.0, true, random)
		assert_true(brain.triggered_attack_strike, "golpe no contato")
		brain.advance(0.86, 2.0, true, random)
	brain.advance(2.1, 30.0, false, random)
	assert_eq(brain.mode, EntityState.Mode.VANISHED, "perde o alvo distante")
	brain.advance(3.1, 30.0, false, random)
	assert_true(brain.wants_relocate, "retorna perto do jogador")

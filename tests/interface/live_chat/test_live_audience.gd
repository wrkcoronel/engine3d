extends TestCase


func test_standing_still_loses_viewers() -> void:
	var audience := LiveAudience.new()
	var start := audience.viewers
	for second: int in 120:
		audience.advance(1.0, true, 0.0)
	assert_true(audience.viewers < start * 0.5, "parado perde publico")
	assert_true(audience.viewers >= LiveAudience.MIN_VIEWERS, "nunca fica abaixo do minimo")


func test_bizarre_events_bring_viewers() -> void:
	var audience := LiveAudience.new()
	var start := audience.viewers
	audience.react(1.0)
	for second: int in 10:
		audience.advance(1.0, false, 0.0)
	assert_true(audience.viewers > start * 1.4, "coisa bizarra traz gente")


func test_walking_gets_boring_slower_than_standing() -> void:
	var walking := LiveAudience.new()
	var standing := LiveAudience.new()
	for second: int in 40:
		walking.advance(1.0, false, 0.0)
		standing.advance(1.0, true, 0.0)
	assert_true(walking.boredom() < standing.boredom(), "parado entedia mais rapido")
	assert_true(walking.viewers > standing.viewers, "andando perde menos gente")


func test_excitement_fades_and_chat_speeds_up() -> void:
	var audience := LiveAudience.new()
	var calm_rate := audience.messages_per_second()
	audience.react(0.8)
	assert_true(audience.messages_per_second() > calm_rate, "chat acelera no susto")
	for second: int in 60:
		audience.advance(1.0, false, 0.0)
	assert_true(audience.excitement < 0.05, "a empolgacao passa")


func test_mood_follows_audience() -> void:
	assert_eq(ChatMood.ambient_event(0.9, 0.0, 0.5), ChatMood.SCARED, "susto da medo")
	assert_eq(ChatMood.ambient_event(0.0, 0.9, 0.1), ChatMood.LEAVING, "tedio faz gente sair")
	assert_eq(ChatMood.ambient_event(0.0, 0.3, 0.9), ChatMood.BORED, "tedio")
	assert_eq(ChatMood.ambient_event(0.0, 0.0, 0.5), ChatMood.IDLE, "conversa solta")

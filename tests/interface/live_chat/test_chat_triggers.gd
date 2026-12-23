extends TestCase


func _moment(place: String, outside: bool, speed: float, light: bool) -> StreamMoment:
	var moment := StreamMoment.new()
	moment.place_name = place
	moment.is_outside = outside
	moment.walking_speed = speed
	moment.light_on = light
	return moment


func test_walking_in_reports_entrance_and_room() -> void:
	var triggers := ChatTriggers.new()
	triggers.update(_moment("Estacionamento", true, 3.0, true), 0.1)
	var events := triggers.update(_moment("Recepção", false, 3.0, true), 0.1)
	assert_true(events.has(ChatTriggers.ENTERED_EVENT), "entrou no local")
	assert_true(events.has("Recepção"), "nome da sala")


func test_darkness_reports_once() -> void:
	var triggers := ChatTriggers.new()
	var dark_reports := 0
	for step: int in 40:
		var events := triggers.update(_moment("Corredor", false, 3.0, false), 0.1)
		if events.has(ChatTriggers.DARK_EVENT):
			dark_reports += 1
	assert_eq(dark_reports, 1, "avisa do escuro uma vez")


func test_standing_still_reports() -> void:
	var triggers := ChatTriggers.new()
	var still_reports := 0
	for step: int in 100:
		var events := triggers.update(_moment("Corredor", false, 0.0, true), 0.1)
		if events.has(ChatTriggers.STILL_EVENT):
			still_reports += 1
	assert_eq(still_reports, 1, "parado por 10 s avisa uma vez")


func test_queue_respects_cooldown_and_once() -> void:
	var queue := ChatQueue.new()
	assert_true(queue.first_time("vulto"), "primeira vez")
	assert_true(not queue.first_time("vulto"), "so uma vez")
	assert_true(queue.cooldown_over("correndo", 0.0, 18.0), "primeira corrida")
	assert_true(not queue.cooldown_over("correndo", 5.0, 18.0), "espera o intervalo")
	assert_true(queue.cooldown_over("correndo", 19.0, 18.0), "depois do intervalo volta")


func test_queue_releases_lines_in_order() -> void:
	var queue := ChatQueue.new()
	var random := RandomNumberGenerator.new()
	random.seed = 1
	var lines: Array[String] = ["um", "dois", "tres"]
	queue.schedule(lines, 0.0, random)
	assert_eq(queue.due(0.1).size(), 0, "nada sai na hora")
	var later := queue.due(10.0)
	assert_eq(later, lines, "sai tudo na ordem")
	assert_eq(queue.pending_count(), 0, "fila vazia")

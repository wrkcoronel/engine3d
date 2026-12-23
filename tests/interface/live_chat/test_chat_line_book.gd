extends TestCase

const REQUIRED_EVENTS: Array[String] = [
	"inicio",
	"solto",
	"tedio",
	"saindo",
	"medo",
	"parado",
	"correndo",
	"escuro",
	"bateria",
	"trancado",
	"chave",
	"vulto",
	"entrou",
	"tiro",
	"bicho",
]


func _book() -> ChatLineBook:
	return ChatLineBook.load_from(LiveChat.LINES_PATH)


func test_every_required_event_has_lines() -> void:
	var book := _book()
	for event_name: String in REQUIRED_EVENTS:
		assert_true(not book.lines_for(event_name).is_empty(), "sem falas para " + event_name)


func test_hype_stays_between_zero_and_one() -> void:
	var book := _book()
	for event_name: String in book.event_names():
		var hype := book.hype_for(event_name)
		assert_true(hype >= 0.0 and hype <= 1.0, "hype fora do intervalo em " + event_name)


func test_pick_lines_never_repeats_in_one_burst() -> void:
	var book := _book()
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var picked := book.pick_lines("vulto", 5, random)
	assert_eq(picked.size(), 5, "cinco falas")
	for line: String in picked:
		assert_eq(picked.count(line), 1, "fala repetida: " + line)
	assert_true(book.nicks.size() >= 10, "tem nomes no chat")

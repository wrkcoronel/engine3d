class_name ChatLineBook
extends RefCounted

const NICK_COLORS: Array[Color] = [
	Color("7fc8ff"),
	Color("ffb46b"),
	Color("c59bff"),
	Color("8ee08a"),
	Color("ff8fb1"),
	Color("f2dc6b"),
]

var nicks: Array[String] = []

var _events := {}


static func load_from(path: String) -> ChatLineBook:
	var book := ChatLineBook.new()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return book
	var data := parsed as Dictionary
	for nick: Variant in data.get("nicks", []) as Array:
		book.nicks.append(str(nick))
	book._events = data.get("events", {}) as Dictionary
	return book


func has_event(event_name: String) -> bool:
	return _events.has(event_name)


func event_names() -> Array[String]:
	var names: Array[String] = []
	for event_name: Variant in _events.keys():
		names.append(str(event_name))
	return names


func hype_for(event_name: String) -> float:
	return float(_entry(event_name).get("hype", 0.0))


func cooldown_for(event_name: String) -> float:
	return float(_entry(event_name).get("cooldown", 0.0))


func count_for(event_name: String) -> int:
	return int(_entry(event_name).get("count", 1))


func lines_for(event_name: String) -> Array[String]:
	var lines: Array[String] = []
	for line: Variant in _entry(event_name).get("lines", []) as Array:
		lines.append(str(line))
	return lines


func pick_lines(event_name: String, count: int, random: RandomNumberGenerator) -> Array[String]:
	var shuffled := lines_for(event_name)
	for index: int in range(shuffled.size() - 1, 0, -1):
		var swap_index := random.randi_range(0, index)
		var kept := shuffled[index]
		shuffled[index] = shuffled[swap_index]
		shuffled[swap_index] = kept
	return shuffled.slice(0, count)


func color_for(nick_index: int) -> Color:
	return NICK_COLORS[posmod(nick_index, NICK_COLORS.size())]


func _entry(event_name: String) -> Dictionary:
	return _events.get(event_name, {}) as Dictionary

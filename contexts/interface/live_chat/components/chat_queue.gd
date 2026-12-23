class_name ChatQueue
extends RefCounted

const FIRST_DELAY := 0.6
const DELAY_BETWEEN := 0.7
const DELAY_JITTER := 0.5

var _texts: Array[String] = []
var _due_times: Array[float] = []
var _seen := {}
var _ready_times := {}


func schedule(lines: Array[String], now: float, random: RandomNumberGenerator) -> void:
	for line_index: int in lines.size():
		var spacing := DELAY_BETWEEN * float(line_index)
		var delay := FIRST_DELAY + spacing + random.randf() * DELAY_JITTER
		_texts.append(lines[line_index])
		_due_times.append(now + delay)


func due(now: float) -> Array[String]:
	var ready: Array[String] = []
	var waiting_texts: Array[String] = []
	var waiting_times: Array[float] = []
	for line_index: int in _texts.size():
		if _due_times[line_index] <= now:
			ready.append(_texts[line_index])
			continue
		waiting_texts.append(_texts[line_index])
		waiting_times.append(_due_times[line_index])
	_texts = waiting_texts
	_due_times = waiting_times
	return ready


func pending_count() -> int:
	return _texts.size()


func first_time(event_name: String) -> bool:
	if _seen.has(event_name):
		return false
	_seen[event_name] = true
	return true


func cooldown_over(event_name: String, now: float, cooldown: float) -> bool:
	if _ready_times.has(event_name):
		var ready_time := _ready_times[event_name] as float
		if now < ready_time:
			return false
	_ready_times[event_name] = now + cooldown
	return true

class_name LiveChat
extends CanvasLayer

const CHAT_LAYER := 6
const LINES_PATH := "res://contexts/interface/live_chat/data/chat_lines.json"
const OPENING_EVENT := "inicio"
const VIEWER_REFRESH_SECONDS := 1.0
const VIEWER_NOISE := 0.012

var _book: ChatLineBook
var _audience := LiveAudience.new()
var _triggers := ChatTriggers.new()
var _queue := ChatQueue.new()
var _panel: LiveChatPanel
var _random := RandomNumberGenerator.new()
var _clock := 0.0
var _ambient_budget := 0.0
var _seconds_until_viewer_refresh := 0.0
var _standing_still := false


func _ready() -> void:
	layer = CHAT_LAYER
	_random.randomize()
	_book = ChatLineBook.load_from(LINES_PATH)
	_panel = LiveChatPanel.new()
	_panel.name = "Panel"
	add_child(_panel)
	_panel.set_viewers(_audience.shown_viewers())
	report(OPENING_EVENT)


func observe(moment: StreamMoment, seconds: float) -> void:
	_standing_still = not moment.is_moving()
	for event_name: String in _triggers.update(moment, seconds):
		report(event_name)


func report(event_name: String) -> void:
	if not _book.has_event(event_name):
		return
	if not _may_fire(event_name):
		return
	_audience.react(_book.hype_for(event_name))
	var lines := _book.pick_lines(event_name, _book.count_for(event_name), _random)
	_queue.schedule(lines, _clock, _random)


func audience() -> LiveAudience:
	return _audience


func panel() -> LiveChatPanel:
	return _panel


func _process(delta: float) -> void:
	_clock += delta
	var noise := _random.randf_range(-VIEWER_NOISE, VIEWER_NOISE)
	_audience.advance(delta, _standing_still, noise)
	_post_ambient(delta)
	for line: String in _queue.due(_clock):
		_post(line)
	_refresh_viewers(delta)


func _may_fire(event_name: String) -> bool:
	var cooldown := _book.cooldown_for(event_name)
	if cooldown <= 0.0:
		return _queue.first_time(event_name)
	return _queue.cooldown_over(event_name, _clock, cooldown)


func _post_ambient(delta: float) -> void:
	_ambient_budget += delta * _audience.messages_per_second()
	while _ambient_budget >= 1.0:
		_ambient_budget -= 1.0
		var roll := _random.randf()
		var mood := ChatMood.ambient_event(_audience.excitement, _audience.boredom(), roll)
		for line: String in _book.pick_lines(mood, 1, _random):
			_post(line)


func _post(text: String) -> void:
	if _book.nicks.is_empty():
		return
	var nick_index := _random.randi_range(0, _book.nicks.size() - 1)
	_panel.add_message(_book.nicks[nick_index], _book.color_for(nick_index), text)


func _refresh_viewers(delta: float) -> void:
	_seconds_until_viewer_refresh -= delta
	if _seconds_until_viewer_refresh > 0.0:
		return
	_seconds_until_viewer_refresh = VIEWER_REFRESH_SECONDS
	_panel.set_viewers(_audience.shown_viewers())

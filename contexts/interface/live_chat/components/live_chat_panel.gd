class_name LiveChatPanel
extends PanelContainer

const PANEL_SIZE := Vector2(290.0, 150.0)
const SIDE_MARGIN := 28.0
const BOTTOM_MARGIN := 28.0
const MAX_MESSAGES := 8
const FONT_SIZE := 13
const LIVE_RED := Color(0.89, 0.27, 0.23)
const BACKGROUND := Color(0.02, 0.03, 0.025, 0.42)

var _viewers_label: Label
var _messages: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor_to_right_side()
	add_theme_stylebox_override("panel", _background())
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.add_child(_header())
	column.add_child(_message_area())


func set_viewers(count: int) -> void:
	_viewers_label.text = "%d assistindo" % count


func viewers_text() -> String:
	return _viewers_label.text


func add_message(nick: String, nick_color: Color, text: String) -> void:
	var line := RichTextLabel.new()
	line.bbcode_enabled = true
	line.fit_content = true
	line.scroll_active = false
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("normal_font_size", FONT_SIZE)
	line.add_theme_font_size_override("bold_font_size", FONT_SIZE)
	line.add_theme_constant_override("outline_size", 3)
	var safe_text := text.replace("[", "[lb]")
	var colored_nick := "[b][color=#%s]%s[/color][/b]" % [nick_color.to_html(false), nick]
	line.text = colored_nick + "  " + safe_text
	_messages.add_child(line)
	while _messages.get_child_count() > MAX_MESSAGES:
		var oldest := _messages.get_child(0)
		_messages.remove_child(oldest)
		oldest.queue_free()


func message_count() -> int:
	return _messages.get_child_count()


func _anchor_to_right_side() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -PANEL_SIZE.x - SIDE_MARGIN
	offset_right = -SIDE_MARGIN
	offset_top = -PANEL_SIZE.y - BOTTOM_MARGIN
	offset_bottom = -BOTTOM_MARGIN


func _background() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8.0)
	return style


func _header() -> HBoxContainer:
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var live := Label.new()
	live.text = "● AO VIVO"
	live.add_theme_color_override("font_color", LIVE_RED)
	live.add_theme_font_size_override("font_size", FONT_SIZE)
	live.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(live)
	_viewers_label = Label.new()
	_viewers_label.add_theme_font_size_override("font_size", FONT_SIZE)
	header.add_child(_viewers_label)
	return header


func _message_area() -> Control:
	var area := Control.new()
	area.clip_contents = true
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_messages = VBoxContainer.new()
	_messages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_messages.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_messages.grow_vertical = Control.GROW_DIRECTION_BEGIN
	area.add_child(_messages)
	return area

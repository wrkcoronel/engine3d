class_name BodycamHud
extends Control

const MARGIN := Vector2(40.0, 30.0)
const LINE_HEIGHT := 30.0
const FONT_SIZE := 22
const TEXT_COLOR := Color(0.93, 0.93, 0.9)
const REC_COLOR := Color(0.92, 0.16, 0.14)
const LOW_BATTERY_COLOR := Color(1.0, 0.45, 0.3)
const CAMERA_NAME := "CAM 01  BODYCAM"

var _settings := LabelSettings.new()
var _rec_dot: Label
var _rec: Label
var _elapsed: Label
var _clock: Label
var _battery: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings.font = _monospace_font()
	_settings.font_size = FONT_SIZE
	_settings.font_color = TEXT_COLOR
	_settings.outline_size = 4
	_settings.outline_color = Color(0.0, 0.0, 0.0, 0.7)
	_build_top_left()
	_build_top_right()
	_build_bottom()


func show_moment(moment: StreamMoment, elapsed_seconds: float) -> void:
	_rec_dot.visible = BodycamClock.rec_dot_visible(elapsed_seconds)
	_elapsed.text = BodycamClock.elapsed_text(elapsed_seconds)
	_clock.text = BodycamClock.wall_clock_text(elapsed_seconds)
	_battery.text = "BAT %d%%" % ceili(moment.battery_charge)
	_battery.modulate = Color.WHITE
	if moment.battery_low:
		_battery.modulate = LOW_BATTERY_COLOR


func _build_top_left() -> void:
	_rec_dot = _add_label("●", Vector2.ZERO, Vector2(MARGIN.x, MARGIN.y))
	_rec_dot.modulate = REC_COLOR
	_rec = _add_label("REC", Vector2.ZERO, Vector2(MARGIN.x + 26.0, MARGIN.y))
	_elapsed = _add_label("", Vector2.ZERO, Vector2(MARGIN.x, MARGIN.y + LINE_HEIGHT))


func _build_top_right() -> void:
	_clock = _add_label("", Vector2(1.0, 0.0), Vector2(-MARGIN.x, MARGIN.y))
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_battery = _add_label("", Vector2(1.0, 0.0), Vector2(-MARGIN.x, MARGIN.y + LINE_HEIGHT))
	_battery.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _build_bottom() -> void:
	var bottom_line := Vector2(MARGIN.x, -MARGIN.y - LINE_HEIGHT)
	_add_label(CAMERA_NAME, Vector2(0.0, 1.0), bottom_line)


func _add_label(text: String, anchor: Vector2, offset: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.label_settings = _settings
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.anchor_left = anchor.x
	label.anchor_right = anchor.x
	label.anchor_top = anchor.y
	label.anchor_bottom = anchor.y
	label.offset_left = offset.x
	label.offset_right = offset.x
	label.offset_top = offset.y
	label.offset_bottom = offset.y
	add_child(label)
	return label


func _monospace_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "monospace"])
	return font

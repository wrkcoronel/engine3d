class_name OpeningCurtain
extends CanvasLayer

const CURTAIN_LAYER := 5
const HINT_FADE_SECONDS := 0.8
const HINT_SIZE := 20
const HINT_MARGIN := 40
const HINT_COLOR := Color(1.0, 1.0, 1.0, 0.7)
const HINT_SHADOW := Color(0.0, 0.0, 0.0, 0.8)

var _black := ColorRect.new()
var _hint := Label.new()
var _hint_tween: Tween


func _ready() -> void:
	layer = CURTAIN_LAYER
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	_hint.modulate = Color.TRANSPARENT
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", HINT_SIZE)
	_hint.add_theme_color_override("font_shadow_color", HINT_SHADOW)
	add_child(_hint)
	_hint.set_anchors_and_offsets_preset(
		Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, HINT_MARGIN
	)


func open(seconds: float) -> void:
	_fade_to(0.0, seconds)


func close(seconds: float) -> void:
	hide_hint()
	await _fade_to(1.0, seconds).finished


func show_hints(texts: Array[String], seconds_each: float) -> void:
	_restart_hint_tween()
	for text: String in texts:
		_hint_tween.tween_property(_hint, "modulate", Color.TRANSPARENT, HINT_FADE_SECONDS)
		_hint_tween.tween_callback(_hint.set_text.bind(text))
		_hint_tween.tween_property(_hint, "modulate", HINT_COLOR, HINT_FADE_SECONDS)
		_hint_tween.tween_interval(seconds_each)
	_hint_tween.tween_property(_hint, "modulate", Color.TRANSPARENT, HINT_FADE_SECONDS)


func hide_hint() -> void:
	_restart_hint_tween()
	_hint_tween.tween_property(_hint, "modulate", Color.TRANSPARENT, HINT_FADE_SECONDS)


func hint_text() -> String:
	return _hint.text


func _restart_hint_tween() -> void:
	if _hint_tween != null:
		_hint_tween.kill()
	_hint_tween = create_tween()


func _fade_to(darkness: float, seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(_black, "color:a", darkness, seconds)
	return tween

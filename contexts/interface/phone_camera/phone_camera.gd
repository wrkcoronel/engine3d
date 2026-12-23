class_name PhoneCamera
extends CanvasLayer

const SHADER := preload("res://contexts/interface/phone_camera/materials/phone_camera.gdshader")
const CAMERA_LAYER := 1
const SHUTTER_SECONDS := 1.0 / 45.0
const LONGEST_BLUR := 0.055

var _material := ShaderMaterial.new()
var _previous_basis := Basis.IDENTITY
var _has_previous := false


func _ready() -> void:
	layer = CAMERA_LAYER
	_material.shader = SHADER
	var screen := ColorRect.new()
	screen.name = "Screen"
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.material = _material
	add_child(screen)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var current_basis := camera.global_basis.orthonormalized()
	if _has_previous:
		var aspect := get_viewport().get_visible_rect().size.aspect()
		var blur := blur_between(_previous_basis, current_basis, delta, camera.fov, aspect)
		_material.set_shader_parameter("blur_step", blur)
	_previous_basis = current_basis
	_has_previous = true


static func blur_between(
	before: Basis, after: Basis, delta: float, field_of_view: float, aspect: float
) -> Vector2:
	var old_forward := after.inverse() * -before.z
	var turned := Vector2(atan2(old_forward.x, -old_forward.z), asin(clampf(old_forward.y, -1, 1)))
	var shutter_share := SHUTTER_SECONDS / maxf(delta, 0.001)
	var vertical_view := deg_to_rad(field_of_view)
	var horizontal_view := 2.0 * atan(tan(vertical_view * 0.5) * aspect)
	var blur := Vector2(turned.x / horizontal_view, -turned.y / vertical_view) * shutter_share
	return blur.limit_length(LONGEST_BLUR)

class_name StreetLamp
extends StaticBody3D

const THREATENED_GROUP := "postes"
const SIZE := 1.2
const POST_RADIUS := 0.13
const POST_HEIGHT := 4.6
const LANTERN_HEIGHT := 3.95
const LIGHT_COLOR := Color(1.0, 0.74, 0.24)
const STREET_ENERGY := 9.0
const STREET_REACH := 16.0
const STREET_ANGLE := 72.0
const LANTERN_ENERGY := 1.6
const LANTERN_REACH := 9.0
const SHADOW_DISTANCE := 26.0
const LIGHT_DISTANCE := 75.0
const FADE_LENGTH := 10.0

var _flicker := LampFlicker.new(randf() * 100.0)
var _street_light := SpotLight3D.new()
var _lantern_light := OmniLight3D.new()
var _model := MeshInstance3D.new()


func _ready() -> void:
	add_to_group(THREATENED_GROUP)
	_model.mesh = StreetProps.mesh_named("lamp")
	_model.scale = Vector3.ONE * SIZE
	_model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_model)
	_add_post_collision()
	_add_street_light()
	_add_lantern_light()


func sentir_presenca(place: Vector3) -> void:
	var offset := place - global_position
	_flicker.sense(Vector2(offset.x, offset.z).length())


func current_brightness() -> float:
	return _street_light.light_energy / STREET_ENERGY


func _process(delta: float) -> void:
	var brightness := _flicker.brightness_after(delta)
	_street_light.light_energy = STREET_ENERGY * brightness
	_lantern_light.light_energy = LANTERN_ENERGY * brightness
	_model.set_instance_shader_parameter("brightness", brightness)


func _add_post_collision() -> void:
	var post := CylinderShape3D.new()
	post.radius = POST_RADIUS
	post.height = POST_HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = post
	collision.position.y = POST_HEIGHT * 0.5
	add_child(collision)


func _add_street_light() -> void:
	_street_light.position.y = LANTERN_HEIGHT - 0.25
	_street_light.rotation.x = -PI * 0.5
	_street_light.spot_range = STREET_REACH
	_street_light.spot_angle = STREET_ANGLE
	_street_light.spot_angle_attenuation = 0.6
	_street_light.shadow_enabled = true
	_street_light.shadow_blur = 1.5
	_fade_far_away(_street_light)
	_street_light.distance_fade_shadow = SHADOW_DISTANCE
	add_child(_street_light)


func _add_lantern_light() -> void:
	_lantern_light.position.y = LANTERN_HEIGHT
	_lantern_light.omni_range = LANTERN_REACH
	_fade_far_away(_lantern_light)
	add_child(_lantern_light)


func _fade_far_away(light: Light3D) -> void:
	light.light_color = LIGHT_COLOR
	light.distance_fade_enabled = true
	light.distance_fade_begin = LIGHT_DISTANCE
	light.distance_fade_length = FADE_LENGTH

class_name ChestGlow
extends Node3D

const HELD_ITEM_LAYER := 2
const LENS_ENERGY := 1.6
const LENS_RANGE := 2.0
const LENS_SIZE := 0.05
const LENS_SPECULAR := 0.3
const LENS_POSITION := Vector3(0.0, 0.02, 0.06)
const LENS_SHADOW_BIAS := 0.02
const BOUNCE_COLOR := Color(1.0, 0.95, 0.86)
const BOUNCE_ENERGY := 0.6
const BOUNCE_RANGE := 3.0
const BOUNCE_SIZE := 0.35
const BOUNCE_SPECULAR := 0.25
const BOUNCE_POSITION := Vector3(-0.35, 0.75, -1.5)
const FILL_COLOR := Color(0.9, 0.95, 1.0)
const FILL_ENERGY := 0.45
const FILL_RANGE := 2.5
const FILL_SIZE := 0.4
const FILL_SPECULAR := 0.15
const FILL_POSITION := Vector3(0.75, 0.85, 0.1)

var _lens := OmniLight3D.new()
var _bounce := OmniLight3D.new()
var _fill := OmniLight3D.new()


func _init() -> void:
	_set_up_lens()
	_set_up_bounce()
	_set_up_fill()
	for light: OmniLight3D in lights():
		light.light_cull_mask = HELD_ITEM_LAYER
		light.light_volumetric_fog_energy = 0.0
		add_child(light)
	set_strength(1.0)
	visible = false


func set_strength(strength: float) -> void:
	_lens.light_energy = LENS_ENERGY * strength
	_bounce.light_energy = BOUNCE_ENERGY * strength
	_fill.light_energy = FILL_ENERGY * strength


func set_tint(tint: Color) -> void:
	_lens.light_color = tint
	_bounce.light_color = BOUNCE_COLOR * tint
	_fill.light_color = FILL_COLOR.lerp(tint, 0.6)


func lights() -> Array[OmniLight3D]:
	return [_lens, _bounce, _fill]


func _set_up_lens() -> void:
	_lens.position = LENS_POSITION
	_lens.omni_range = LENS_RANGE
	_lens.light_size = LENS_SIZE
	_lens.light_specular = LENS_SPECULAR
	_lens.shadow_enabled = true
	_lens.shadow_bias = LENS_SHADOW_BIAS
	_lens.shadow_caster_mask = HELD_ITEM_LAYER


func _set_up_bounce() -> void:
	_bounce.position = BOUNCE_POSITION
	_bounce.light_color = BOUNCE_COLOR
	_bounce.omni_range = BOUNCE_RANGE
	_bounce.light_size = BOUNCE_SIZE
	_bounce.light_specular = BOUNCE_SPECULAR


func _set_up_fill() -> void:
	_fill.position = FILL_POSITION
	_fill.light_color = FILL_COLOR
	_fill.omni_range = FILL_RANGE
	_fill.light_size = FILL_SIZE
	_fill.light_specular = FILL_SPECULAR

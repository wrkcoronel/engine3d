class_name BodycamLens
extends RefCounted

const SHADER_PATH := "res://contexts/interface/bodycam/materials/bodycam_lens.gdshader"
const HIGHLIGHT_GAIN := 1.6
const SHADOW_CRUSH := 1.5


static func create() -> ColorRect:
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH) as Shader
	material.set_shader_parameter("highlight_gain", HIGHLIGHT_GAIN)
	material.set_shader_parameter("shadow_crush", SHADOW_CRUSH)
	var lens := ColorRect.new()
	lens.name = "Lens"
	lens.material = material
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	return lens

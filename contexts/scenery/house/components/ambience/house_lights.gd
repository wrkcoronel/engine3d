class_name HouseLights
extends Node3D

const PORCH_COLOR := Color(1.0, 0.78, 0.45)
const TV_COLOR := Color(0.62, 0.74, 1.0)
const CLOCK_COLOR := Color(0.3, 1.0, 0.45)
const ALARM_COLOR := Color(1.0, 0.14, 0.08)
const LED_COLOR := Color(1.0, 0.1, 0.05)
const CLOCK_BLINK_SECONDS := 0.6
const LED_PERIOD_SECONDS := 3.5
const LED_ON_SECONDS := 0.12
const BULB_GLOW := 3.0

var porch_energy := 1.6
var tv_energy := 0.45
var _porch_light: OmniLight3D
var _porch_bulb_material: StandardMaterial3D
var _tv_light: OmniLight3D
var _microwave_clock: Label3D
var _alarm_clock: Label3D
var _smoke_led: MeshInstance3D
var _porch_flicker := HouseFlicker.new(31)
var _tv_flicker := HouseFlicker.new(47)
var _seconds := 0.0


func setup(spots: HouseLightSpots) -> void:
	_porch_flicker.steps_per_second = 9.0
	_porch_flicker.off_chance = 0.16
	_tv_flicker.steps_per_second = 18.0
	_tv_flicker.off_chance = 0.0
	_tv_flicker.dim_chance = 0.4
	_tv_flicker.dim_level = 0.55
	var porch_glow_spot := spots.porch_bulb + Vector3(0.0, -0.02, 0.1)
	_porch_light = _omni("PorchLight", porch_glow_spot, PORCH_COLOR, porch_energy, 8.0)
	_porch_bulb_material = _glow_material(PORCH_COLOR)
	_add_bulb(spots.porch_bulb)
	_tv_light = _omni("TvGlow", spots.tv_glow, TV_COLOR, tv_energy, 4.5)
	_microwave_clock = _label("MicrowaveClock", "12:00", spots.microwave_clock, CLOCK_COLOR)
	_alarm_clock = _label("AlarmClock", "3:33", spots.alarm_clock, ALARM_COLOR)
	_smoke_led = _led(spots.smoke_led)
	update_at(0.0)


func _process(delta: float) -> void:
	_seconds += delta
	update_at(_seconds)


func update_at(seconds: float) -> void:
	if _porch_light == null:
		return
	var porch_level := _porch_flicker.level_at(seconds)
	_porch_light.light_energy = porch_energy * porch_level
	_porch_bulb_material.emission_energy_multiplier = BULB_GLOW * porch_level
	_tv_light.light_energy = tv_energy * _tv_flicker.level_at(seconds)
	var blink_cycle := fmod(seconds, CLOCK_BLINK_SECONDS * 2.0)
	_microwave_clock.visible = blink_cycle < CLOCK_BLINK_SECONDS
	_smoke_led.visible = fmod(seconds, LED_PERIOD_SECONDS) < LED_ON_SECONDS


func porch_light() -> OmniLight3D:
	return _porch_light


func tv_light() -> OmniLight3D:
	return _tv_light


func microwave_clock() -> Label3D:
	return _microwave_clock


func alarm_clock() -> Label3D:
	return _alarm_clock


func _omni(
	light_name: String, spot: Vector3, color: Color, energy: float, reach: float
) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = light_name
	light.position = spot
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.6
	light.shadow_enabled = true
	add_child(light)
	return light


func _glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = BULB_GLOW
	return material


func _add_bulb(spot: Vector3) -> void:
	var bulb := MeshInstance3D.new()
	bulb.name = "PorchBulb"
	var sphere := SphereMesh.new()
	sphere.radius = 0.035
	sphere.height = 0.08
	bulb.mesh = sphere
	bulb.material_override = _porch_bulb_material
	bulb.position = spot
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulb)


func _label(label_name: String, text: String, placement: Transform3D, color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = label_name
	label.text = text
	label.transform = placement
	label.font_size = 48
	label.pixel_size = 0.0006
	label.modulate = color
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	add_child(label)
	return label


func _led(spot: Vector3) -> MeshInstance3D:
	var led := MeshInstance3D.new()
	led.name = "SmokeLed"
	var sphere := SphereMesh.new()
	sphere.radius = 0.004
	sphere.height = 0.008
	led.mesh = sphere
	led.material_override = _glow_material(LED_COLOR)
	led.position = spot
	add_child(led)
	return led

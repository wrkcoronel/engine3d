class_name OldCarLamps
extends RefCounted

const HEADLIGHT_POSITIONS: Array[Vector3] = [Vector3(-0.6, 0.665, -2.2), Vector3(0.6, 0.665, -2.2)]
const TAILLIGHT_POSITIONS: Array[Vector3] = [
	Vector3(-0.49, 0.685, 2.62), Vector3(0.49, 0.685, 2.62)
]
const HEADLIGHT_LENS_NAMES: Array[String] = ["FarolLenteEsquerda", "FarolLenteDireita"]
const TAILLIGHT_LENS_NAMES: Array[String] = ["LanternaEsquerda", "LanternaDireita"]
const HEADLIGHT_COLOR := Color(1.0, 0.76, 0.45)
const HEADLIGHT_ENERGY := 14.0
const HEADLIGHT_RANGE := 30.0
const HEADLIGHT_ANGLE := 33.0
const HEADLIGHT_PITCH := -4.0
const HEADLIGHT_FOG_ENERGY := 1.2
const HEADLIGHT_LENS_GLOW := 2.6
const TAILLIGHT_COLOR := Color(1.0, 0.05, 0.03)
const TAILLIGHT_ENERGY := 0.6
const TAILLIGHT_ANGLE := 70.0
const TAILLIGHT_RANGE := 3.5
const TAILLIGHT_LENS_GLOW := 1.1
const BRAKING_ENERGY := 1.8
const BRAKING_LENS_GLOW := 3.0

var _headlights: Array[SpotLight3D] = []
var _taillights: Array[SpotLight3D] = []
var _headlight_materials: Array[StandardMaterial3D] = []
var _taillight_materials: Array[StandardMaterial3D] = []
var _is_on := false
var _is_braking := false


func setup(car_body: Node3D, model: Node3D) -> void:
	for light_position: Vector3 in HEADLIGHT_POSITIONS:
		_headlights.append(_add_light(car_body, _create_headlight(), light_position))
	_headlights[0].shadow_enabled = true
	for light_position: Vector3 in TAILLIGHT_POSITIONS:
		_taillights.append(_add_light(car_body, _create_taillight(), light_position))
	var headlight_lenses := CarLightMeshes.find_by_names(model, HEADLIGHT_LENS_NAMES)
	_headlight_materials = CarLightMeshes.own_materials(headlight_lenses)
	var taillight_lenses := CarLightMeshes.find_by_names(model, TAILLIGHT_LENS_NAMES)
	_taillight_materials = CarLightMeshes.own_materials(taillight_lenses)
	turn(false)


func turn(on: bool) -> void:
	_is_on = on
	for headlight: SpotLight3D in _headlights:
		headlight.visible = on
	_set_glow(_headlight_materials, on, HEADLIGHT_COLOR * HEADLIGHT_LENS_GLOW)
	_apply_taillights()


func show_braking(is_braking: bool) -> void:
	if is_braking == _is_braking:
		return
	_is_braking = is_braking
	_apply_taillights()


func _apply_taillights() -> void:
	var is_glowing := _is_on or _is_braking
	var energy := TAILLIGHT_ENERGY
	var lens_glow := TAILLIGHT_LENS_GLOW
	if _is_braking:
		energy = BRAKING_ENERGY
		lens_glow = BRAKING_LENS_GLOW
	for taillight: SpotLight3D in _taillights:
		taillight.visible = is_glowing
		taillight.light_energy = energy
	_set_glow(_taillight_materials, is_glowing, TAILLIGHT_COLOR * lens_glow)


func _add_light(car_body: Node3D, light: SpotLight3D, light_position: Vector3) -> SpotLight3D:
	light.position = light_position
	car_body.add_child(light)
	return light


func _create_headlight() -> SpotLight3D:
	var spot := SpotLight3D.new()
	spot.light_color = HEADLIGHT_COLOR
	spot.light_energy = HEADLIGHT_ENERGY
	spot.light_volumetric_fog_energy = HEADLIGHT_FOG_ENERGY
	spot.spot_range = HEADLIGHT_RANGE
	spot.spot_angle = HEADLIGHT_ANGLE
	spot.spot_angle_attenuation = 1.4
	spot.rotation_degrees.x = HEADLIGHT_PITCH
	return spot


func _create_taillight() -> SpotLight3D:
	var light := SpotLight3D.new()
	light.light_color = TAILLIGHT_COLOR
	light.light_energy = TAILLIGHT_ENERGY
	light.spot_range = TAILLIGHT_RANGE
	light.spot_angle = TAILLIGHT_ANGLE
	light.rotation_degrees.y = 180.0
	return light


func _set_glow(materials: Array[StandardMaterial3D], on: bool, glow: Color) -> void:
	for material: StandardMaterial3D in materials:
		material.emission_enabled = on
		material.emission = glow
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission_texture = material.albedo_texture

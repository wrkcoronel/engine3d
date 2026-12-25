class_name OldCarGauges
extends RefCounted

const DIAL_MESH_NAMES: Array[String] = ["Mostradores"]
const SPEED_NEEDLE_NAME := "PonteiroVelocidade"
const RPM_NEEDLE_NAME := "PonteiroRotacao"
const HEAT_NEEDLE_NAME := "PonteiroTemperatura"
const FUEL_NEEDLE_NAME := "PonteiroCombustivel"
const NEEDLE_NAMES: Array[String] = [
	SPEED_NEEDLE_NAME, RPM_NEEDLE_NAME, HEAT_NEEDLE_NAME, FUEL_NEEDLE_NAME
]
const NEEDLE_REST_ANGLE := deg_to_rad(135.0)
const TOP_SPEED_ON_DIAL := 160.0
const TOP_RPM_ON_DIAL := 6000.0
const SPEED_RESPONSE := 8.0
const RPM_RESPONSE := 6.0
const HEAT_RESPONSE := 0.7
const NORMAL_HEAT := 0.45
const BOILING_HEAT := 0.97
const FUEL_LEVEL := 0.3
const DIAL_GLOW_BY_DAY := 0.3
const DIAL_GLOW_BY_NIGHT := 0.6

var _needles: Dictionary[String, Node3D] = {}
var _rest_bases: Dictionary[String, Basis] = {}
var _fractions: Dictionary[String, float] = {}
var _dial_materials: Array[StandardMaterial3D] = []
var _wanted_heat := NORMAL_HEAT
var _is_ignition_on := false
var _are_lights_on := false


static func needle_angle(fraction: float) -> float:
	var limited_fraction := clampf(fraction, 0.0, 1.0)
	return lerpf(NEEDLE_REST_ANGLE, -NEEDLE_REST_ANGLE, limited_fraction)


func setup(model: Node3D) -> void:
	for needle_name: String in NEEDLE_NAMES:
		var needle := model.get_node(needle_name) as Node3D
		needle.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_needles[needle_name] = needle
		_rest_bases[needle_name] = needle.basis
		_fractions[needle_name] = 0.0
		_point_needle(needle_name, 0.0)
	var dials := CarLightMeshes.find_by_names(model, DIAL_MESH_NAMES)
	_dial_materials = CarLightMeshes.own_materials(dials)
	_apply_glow()


func update(speed: float, engine_rpm: float, delta: float) -> void:
	var kmh := absf(speed) * CarTelemetryFrame.KMH_PER_METER_PER_SECOND
	_follow(SPEED_NEEDLE_NAME, kmh / TOP_SPEED_ON_DIAL, SPEED_RESPONSE, delta)
	var shown_rpm := 0.0
	var heat := 0.0
	var fuel := 0.0
	if _is_ignition_on:
		shown_rpm = engine_rpm
		heat = _wanted_heat
		fuel = FUEL_LEVEL
	_follow(RPM_NEEDLE_NAME, shown_rpm / TOP_RPM_ON_DIAL, RPM_RESPONSE, delta)
	_follow(HEAT_NEEDLE_NAME, heat, HEAT_RESPONSE, delta)
	_follow(FUEL_NEEDLE_NAME, fuel, HEAT_RESPONSE, delta)


func show_engine_heat(smoke_amount: float) -> void:
	var overheating := clampf(smoke_amount * 2.0, 0.0, 1.0)
	_wanted_heat = lerpf(NORMAL_HEAT, BOILING_HEAT, overheating)


func set_ignition(is_on: bool) -> void:
	_is_ignition_on = is_on
	_apply_glow()


func light_up(is_on: bool) -> void:
	_are_lights_on = is_on
	_apply_glow()


func _apply_glow() -> void:
	var glow := DIAL_GLOW_BY_DAY
	if _are_lights_on:
		glow = DIAL_GLOW_BY_NIGHT
	for material: StandardMaterial3D in _dial_materials:
		material.emission_enabled = _is_ignition_on or _are_lights_on
		material.emission_energy_multiplier = glow


func _follow(needle_name: String, wanted: float, response: float, delta: float) -> void:
	var share := 1.0 - exp(-response * delta)
	_point_needle(needle_name, lerpf(_fractions[needle_name], wanted, share))


func _point_needle(needle_name: String, fraction: float) -> void:
	_fractions[needle_name] = fraction
	var turn := Basis(Vector3.BACK, needle_angle(fraction))
	_needles[needle_name].basis = _rest_bases[needle_name] * turn

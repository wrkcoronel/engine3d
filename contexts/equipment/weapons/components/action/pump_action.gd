class_name PumpAction
extends GunAction

const PUMP_PATH := "Visual/Bomba"
const BOLT_PATH := "Visual/Corpo/Ferrolho"
const CHAMBER_MARKER := "ConferenciaCamara"
const CHAMBER_TRAVEL_META := "recuo_ferrolho"
const TUBE_CHECK_TRAVEL := 0.025
const CYCLE_TIME := 0.62
const CYCLE_TRAVEL := 0.05
const CYCLE_START := 0.2
const CYCLE_FULLY_BACK := 0.5
const CYCLE_END := 0.95
const RACK_START := 0.1
const RACK_END := 0.95
const CASING := preload("res://contexts/equipment/weapons/models/ammo/cartridge_12.tscn")
const EJECT_POINT := Vector3(0.024, 0.008, -0.1)
const EJECT_SPEED := Vector3(1.9, 1.2, 0.35)


func cycle_time() -> float:
	return CYCLE_TIME


func update(model: Node3D, state: GunActionState) -> void:
	var chamber_travel := _chamber_travel(model, state)
	var tube_travel := 0.0
	if not state.checking_chamber:
		tube_travel = TUBE_CHECK_TRAVEL * smoothstep(0.3, 0.9, state.inspect_amount)
	var hand_travel := CYCLE_TRAVEL * rack_pull(state.rack_share, RACK_START, RACK_END)
	if state.is_cycling():
		hand_travel = maxf(hand_travel, CYCLE_TRAVEL * cycle_pull(state.cycle_progress()))
	_eject_spent_shell(model, state)
	var bolt_travel := maxf(chamber_travel, hand_travel)
	_place(model, maxf(tube_travel, bolt_travel), bolt_travel)
	show_chamber_round(model, chamber_travel, state.loaded_rounds)


func reset(model: Node3D) -> void:
	_place(model, 0.0, 0.0)
	show_chamber_round(model, 0.0, 0)


static func cycle_pull(progress: float) -> float:
	var pulling := smoothstep(CYCLE_START, CYCLE_FULLY_BACK, progress)
	var pushing := smoothstep(CYCLE_FULLY_BACK, CYCLE_END, progress)
	return pulling * (1.0 - pushing)


func _eject_spent_shell(model: Node3D, state: GunActionState) -> void:
	if not should_eject(state, state.cycle_progress()):
		return
	state.casing_ejected = true
	CasingEjector.eject(CASING, state.casing_parent, model, EJECT_POINT, EJECT_SPEED)


func _chamber_travel(model: Node3D, state: GunActionState) -> float:
	var marker := model.get_node(CHAMBER_MARKER)
	var full_travel: float = marker.get_meta(CHAMBER_TRAVEL_META)
	return full_travel * chamber_open(state)


func _place(model: Node3D, pump_travel: float, bolt_travel: float) -> void:
	var pump := model.get_node(PUMP_PATH) as Node3D
	pump.position = Vector3(0.0, 0.0, pump_travel)
	var bolt := model.get_node(BOLT_PATH) as Node3D
	bolt.position = Vector3(0.0, 0.0, bolt_travel)

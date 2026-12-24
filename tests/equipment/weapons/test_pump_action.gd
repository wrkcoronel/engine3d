extends TestCase

const GUN := preload("res://contexts/equipment/weapons/gun.tscn")
const PUMP_MODEL := "Escopeta"
const STEPS := 40


func test_pump_cycle_fits_between_two_shots() -> void:
	var action := PumpAction.new()
	assert_true(action.cycle_time() < _pump_stats().fire_interval, "bombeia antes do proximo tiro")


func test_pump_goes_back_ejects_one_shell_and_closes() -> void:
	var gun := GUN.instantiate()
	var model := gun.get_node(PUMP_MODEL) as Node3D
	var effects := Node3D.new()
	spawn(model.duplicate() as Node3D)
	spawn(effects)
	var live_model := _spawned[0] as Node3D
	gun.free()
	var action := PumpAction.new()
	var state := GunActionState.new()
	state.casing_parent = effects
	state.loaded_rounds = 3
	state.start_cycle(action.cycle_time())
	var pump := live_model.get_node(PumpAction.PUMP_PATH) as Node3D
	var farthest := 0.0
	var pump_when_ejected := -1.0
	for step: int in STEPS:
		state.tick(action.cycle_time() / STEPS)
		action.update(live_model, state)
		farthest = maxf(farthest, pump.position.z)
		if state.casing_ejected and pump_when_ejected < 0.0:
			pump_when_ejected = pump.position.z
	assert_near(farthest, PumpAction.CYCLE_TRAVEL, 0.002, "a telha recua o curso inteiro")
	assert_true(pump_when_ejected > farthest * 0.9, "o cartucho sai com a telha atras")
	assert_eq(effects.get_child_count(), 1, "sai um cartucho so")
	assert_near(pump.position.z, 0.0, 0.0001, "a telha termina fechada")


func _pump_stats() -> WeaponStats:
	for stats: WeaponStats in WeaponCatalog.all():
		if stats.action == WeaponStats.Action.PUMP:
			return stats
	return null

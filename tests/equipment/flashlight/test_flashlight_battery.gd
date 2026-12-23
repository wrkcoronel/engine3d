extends TestCase


func test_charge_drains_while_in_use() -> void:
	var battery := FlashlightBattery.new()
	battery.drain(100.0)
	assert_near(battery.charge, 75.0, 0.01, "carga depois de 100 s")


func test_charge_never_drops_below_reserve() -> void:
	var battery := FlashlightBattery.new()
	battery.drain(10000.0)
	assert_near(battery.charge, FlashlightBattery.RESERVE_CHARGE, 0.01, "reserva")


func test_full_battery_does_not_flicker() -> void:
	var battery := FlashlightBattery.new()
	for step: int in 200:
		battery.drain(0.1)
		assert_eq(battery.brightness(), 1.0, "piscou com carga alta")


func test_low_battery_flickers() -> void:
	var battery := FlashlightBattery.new()
	battery.drain(320.0)
	var dips := 0
	for step: int in 200:
		battery.drain(0.1)
		if battery.brightness() < 1.0:
			dips += 1
	assert_true(dips > 0, "nao piscou com carga baixa")

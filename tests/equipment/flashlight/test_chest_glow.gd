extends TestCase

const SHORT_TIME := 0.05


func test_only_the_held_item_receives_the_glow() -> void:
	var glow := ChestGlow.new()
	spawn(glow)
	for light: OmniLight3D in glow.lights():
		assert_eq(light.light_cull_mask, ChestGlow.HELD_ITEM_LAYER, "nao clareia o chao")


func test_strength_scales_every_light() -> void:
	var glow := ChestGlow.new()
	spawn(glow)
	var full_energies: Array[float] = []
	for light: OmniLight3D in glow.lights():
		full_energies.append(light.light_energy)
	glow.set_strength(0.5)
	for index: int in full_energies.size():
		var energy := glow.lights()[index].light_energy
		assert_near(energy, full_energies[index] * 0.5, 0.0001, "acompanha o feixe")


func test_glow_follows_the_switch_of_the_chest_flashlight() -> void:
	var flashlight := Flashlight.new()
	flashlight.mount = Flashlight.Mount.CHEST
	flashlight.starts_on = true
	spawn(flashlight)
	var glow := _glow_of(flashlight)
	flashlight._update_on_chest(SHORT_TIME, Transform3D.IDENTITY)
	assert_true(glow.visible, "acesa, clareia a arma")
	flashlight._apply_state(false)
	flashlight._update_on_chest(SHORT_TIME, Transform3D.IDENTITY)
	assert_true(not glow.visible, "apagada, nao clareia")


func test_hand_flashlight_has_no_glow() -> void:
	var flashlight := Flashlight.new()
	spawn(flashlight)
	assert_true(_glow_of(flashlight) == null, "so a do peito tem")


func _glow_of(flashlight: Flashlight) -> ChestGlow:
	for child: Node in flashlight.get_children():
		if child is ChestGlow:
			return child as ChestGlow
	return null

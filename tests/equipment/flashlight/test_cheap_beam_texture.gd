extends TestCase


func test_beam_is_bluish() -> void:
	var light := CheapBeamTexture.LIGHT_COLOR
	assert_true(light.b > light.g and light.g > light.r, "luz azulada")
	var rim := CheapBeamTexture.color_at(Vector2(0.6, 0.0), _clean_lens())
	assert_true(rim.b > rim.r, "borda ainda mais azulada")


func test_circle_is_dark_outside() -> void:
	var outside := CheapBeamTexture.color_at(Vector2(1.0, 0.0), _clean_lens())
	assert_near(outside.r, 0.0, 0.001, "preto fora do circulo")


func test_bright_spot_is_off_center() -> void:
	var spot := CheapBeamTexture.HOTSPOT_OFFSET
	var beside := spot + Vector2(0.3, 0.0)
	var opposite := -Vector2(0.3, 0.0) - spot
	var bright := CheapBeamTexture.color_at(beside, _clean_lens()).r
	var dim := CheapBeamTexture.color_at(opposite, _clean_lens()).r
	assert_true(bright > dim, "refletor torto joga a luz para um lado")


func test_weapon_glow_takes_the_color_of_the_beam() -> void:
	var flashlight := Flashlight.new()
	flashlight.mount = Flashlight.Mount.CHEST
	flashlight.beam_style = Flashlight.BeamStyle.CHEAP
	spawn(flashlight)
	var checked_lights := 0
	for child: Node in flashlight.get_children():
		if not child is ChestGlow:
			continue
		for light: OmniLight3D in (child as ChestGlow).lights():
			assert_true(light.light_color.b > light.light_color.r, "luz na arma e azulada")
			checked_lights += 1
	assert_eq(checked_lights, 3, "as tres luzes da arma")


func _clean_lens() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_VALUE
	noise.frequency = 0.0
	return noise

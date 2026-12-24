extends TestCase

const FLASHLIGHT := preload("res://contexts/equipment/flashlight/flashlight.tscn")


func test_chest_beam_shows_in_the_air_and_spills_around_the_circle() -> void:
	var flashlight := FLASHLIGHT.instantiate() as Flashlight
	flashlight.mount = Flashlight.Mount.CHEST
	flashlight.beam_style = Flashlight.BeamStyle.LED
	spawn(flashlight)
	var spill := flashlight.find_children("*", "SpotLight3D", true, false)
	assert_eq(spill.size(), 2, "feixe principal e luz em volta")
	var air_glow := flashlight.beam().light_volumetric_fog_energy
	assert_near(air_glow, Flashlight.BEAM_IN_THE_AIR, 0.001, "o feixe aparece no ar")


func test_spill_is_wider_than_the_beam_and_follows_its_strength() -> void:
	var spill := BeamSpill.new()
	spawn(spill)
	assert_true(spill.spot_angle > Flashlight.BEAM_ANGLE_DEGREES, "mais larga que o circulo")
	spill.set_strength(0.5)
	assert_near(spill.light_energy, BeamSpill.SPILL_ENERGY * 0.5, 0.001, "enfraquece junto")

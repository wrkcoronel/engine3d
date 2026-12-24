class_name PlantCatalog
extends RefCounted


static func trees() -> Array[PlantKind]:
	return [_pines(), _broadleaf_trees(), _thicket_trees(), _young_trees()]


static func _pines() -> PlantKind:
	var pines := PlantKind.new(
		"pine",
		["pine_a_near", "pine_b_near", "pine_c_near"],
		["pine_a_mid", "pine_b_mid", "pine_c_mid"]
	)
	pines.with_amount(640, 3.6).with_trail_band(2.3, INF).with_scale(0.85, 1.25)
	pines.with_view(17.0, 105.0).as_tree(0.24, 4.0)
	return pines.with_far_meshes(["pine_a_far", "pine_b_far", "pine_c_far"], 36.0)


static func _broadleaf_trees() -> PlantKind:
	var broadleaf := PlantKind.new("broadleaf", ["broadleaf_near"], ["broadleaf_mid"])
	broadleaf.with_amount(70, 12.0).with_trail_band(3.4, INF).with_scale(0.6, 0.95)
	broadleaf.with_view(15.0, 105.0).as_tree(0.5, 9.0)
	return broadleaf.with_far_meshes(["broadleaf_far"], 38.0)


static func _thicket_trees() -> PlantKind:
	var thicket := PlantKind.new("thicket", ["young_near"], ["young_mid"])
	thicket.with_amount(190, 2.6).with_trail_band(2.5, 12.0).with_scale(0.5, 0.95)
	thicket.with_view(7.0, 70.0).as_tree(0.09, 10.0)
	return thicket.with_far_meshes(["young_far"], 22.0)


static func _young_trees() -> PlantKind:
	var young := PlantKind.new("young", ["young_near"], ["young_mid"])
	young.with_amount(900, 2.4).with_trail_band(5.0, INF).with_scale(0.6, 1.45)
	young.with_view(7.0, 70.0).with_patchiness(0.4).as_tree(0.09, 8.0)
	return young.with_far_meshes(["young_far"], 22.0)


static func undergrowth() -> Array[PlantKind]:
	var plants: Array[PlantKind] = []
	plants.append_array(_bushes())
	plants.append_array(_low_plants())
	plants.append_array(_grasses())
	plants.append_array(_dead_wood_and_rocks())
	return plants


static func _bushes() -> Array[PlantKind]:
	var bushes := PlantKind.new(
		"bush",
		["bush_a_near", "bush_b_near", "bush_c_near", "bush_d_near"],
		["bush_a_mid", "bush_b_mid", "bush_c_mid", "bush_d_mid"]
	)
	bushes.with_amount(3000, 1.2).with_trail_band(1.8, INF).with_scale(0.7, 1.7)
	bushes.with_view(9.0, 50.0).with_patchiness(0.35).as_hiding_place()
	return [bushes]


static func _low_plants() -> Array[PlantKind]:
	var leafy := PlantKind.new(
		"leafy", ["leafy_a_near", "leafy_b_near"], ["leafy_a_mid", "leafy_b_mid"]
	)
	leafy.with_amount(5200, 0.7).with_trail_band(1.35, INF).with_scale(0.65, 1.2)
	leafy.with_view(7.0, 36.0).with_patchiness(0.45).as_ground_cover()
	leafy.casts_shadow = true
	leafy.as_hiding_place()
	var nettle := PlantKind.new("nettle", ["nettle_near"], ["nettle_mid"])
	nettle.with_amount(1500, 0.8).with_trail_band(1.4, INF).with_scale(0.6, 1.1)
	nettle.with_view(6.0, 28.0).with_patchiness(0.55).as_ground_cover()
	nettle.as_hiding_place()
	var fern := PlantKind.new("fern", ["fern_b_near", "fern_c_near"], ["fern_a_mid", "fern_d_mid"])
	fern.with_amount(3600, 0.8).with_trail_band(1.3, INF).with_scale(0.9, 1.9)
	fern.with_view(12.0, 45.0).with_patchiness(0.4).as_ground_cover()
	fern.casts_shadow = true
	fern.as_hiding_place()
	return [leafy, nettle, fern]


static func _grasses() -> Array[PlantKind]:
	var verge := PlantKind.new("verge", ["grass_a_near", "grass_b_near"], ["grass_a_mid"])
	verge.with_amount(5200, 0.4).with_trail_band(1.0, 4.5).with_scale(0.7, 1.35)
	verge.with_view(6.0, 30.0).as_ground_cover()
	var grass := PlantKind.new("grass", ["grass_a_near", "grass_b_near"], ["grass_a_mid"])
	grass.with_amount(9000, 0.6).with_trail_band(4.5, INF).with_scale(0.6, 1.3)
	grass.with_view(5.0, 25.0).with_patchiness(0.35).as_ground_cover()
	var blade := PlantKind.new("blade", ["blade_near"], ["blade_mid"])
	blade.with_amount(1800, 0.8).with_trail_band(1.2, 9.0).with_scale(0.7, 1.2)
	blade.with_view(6.0, 22.0).with_patchiness(0.4).as_ground_cover()
	return [verge, grass, blade]


static func _dead_wood_and_rocks() -> Array[PlantKind]:
	var log_kind := PlantKind.new("log", ["log"], [])
	log_kind.with_amount(38, 9.0).with_trail_band(3.0, INF).with_scale(0.8, 1.3)
	log_kind.with_view(60.0, 60.0).as_ground_cover()
	var stump := PlantKind.new("stump", ["stump"], [])
	stump.with_amount(45, 8.0).with_trail_band(2.4, INF).with_scale(0.6, 1.0)
	stump.with_view(45.0, 45.0).as_ground_cover()
	var roots := PlantKind.new("roots", ["roots"], [])
	roots.with_amount(30, 10.0).with_trail_band(3.2, INF).with_scale(0.5, 0.8)
	roots.with_view(45.0, 45.0).as_ground_cover()
	var sticks := PlantKind.new("stick", ["stick_a", "stick_b"], [])
	sticks.with_amount(2200, 0.8).with_trail_band(0.5, INF).with_scale(0.4, 1.1)
	sticks.with_view(22.0, 22.0).as_ground_cover()
	var rocks := PlantKind.new("rock", ["rock_a", "rock_b"], [])
	rocks.with_amount(90, 5.0).with_trail_band(2.6, INF).with_scale(0.2, 0.7)
	rocks.with_view(55.0, 55.0).as_ground_cover()
	var solids: Array[PlantKind] = [log_kind, stump, roots, sticks, rocks]
	for solid: PlantKind in solids:
		solid.casts_shadow = true
		solid.is_solid = solid != sticks
	return solids

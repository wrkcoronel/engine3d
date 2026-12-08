class_name HousePropMaterials
extends RefCounted


static func build() -> Dictionary:
	var palette: Dictionary = {}
	_add_kitchen(palette)
	_add_containers(palette)
	_add_see_through(palette)
	_add_fabrics(palette)
	_add_people(palette)
	_add_small_things(palette)
	return palette


static func _add_kitchen(palette: Dictionary) -> void:
	palette["counter"] = HouseMaterialKit.speckled(Color(0.7, 0.64, 0.52), 0.5, 0.45, 0.6)
	palette["steel"] = HouseMaterialKit.metal(Color(0.7, 0.7, 0.68), 0.5, 0.35, 0.85)
	palette["chrome"] = HouseMaterialKit.metal(Color(0.82, 0.82, 0.82), 0.25, 0.12, 1.0)
	palette["brass"] = HouseMaterialKit.metal(Color(0.62, 0.48, 0.24), 0.4, 0.35, 0.9)
	palette["copper"] = HouseMaterialKit.metal(Color(0.5, 0.26, 0.17), 0.45, 0.45, 0.6)
	palette["appliance_white"] = HouseMaterialKit.grime(Color(0.82, 0.8, 0.72), 0.55, 0.3)
	palette["appliance_beige"] = HouseMaterialKit.grime(Color(0.66, 0.62, 0.52), 0.6, 0.5)
	palette["burner"] = HouseMaterialKit.metal(Color(0.12, 0.12, 0.12), 0.4, 0.6, 0.5)
	palette["black_plastic"] = HouseMaterialKit.grime(Color(0.05, 0.05, 0.05), 0.25, 0.5)
	palette["screen_dark"] = HouseMaterialKit.grime(Color(0.02, 0.025, 0.03), 0.15, 0.12)
	palette["grille_dark"] = HouseMaterialKit.grime(Color(0.18, 0.18, 0.17), 0.5, 0.8)
	palette["tv_static"] = HouseMaterialKit.shader_material(HouseMaterialKit.TV_STATIC_SHADER)
	palette["porcelain"] = HouseMaterialKit.grime(Color(0.88, 0.88, 0.85), 0.45, 0.15)
	palette["fiberglass"] = HouseMaterialKit.grime(Color(0.8, 0.78, 0.7), 0.6, 0.25)
	palette["ceramic_plate"] = HouseMaterialKit.speckled(Color(0.86, 0.85, 0.8), 0.6, 0.2, 0.5)
	palette["pan_black"] = HouseMaterialKit.grime(Color(0.06, 0.06, 0.06), 0.3, 0.4)


static func _add_containers(palette: Dictionary) -> void:
	palette["mug_red"] = HouseMaterialKit.grime(Color(0.55, 0.06, 0.05), 0.35, 0.3)
	palette["mug_white"] = HouseMaterialKit.grime(Color(0.86, 0.85, 0.82), 0.5, 0.25)
	palette["can_red"] = HouseMaterialKit.metal(Color(0.62, 0.05, 0.05), 0.3, 0.3, 0.5)
	palette["can_silver"] = HouseMaterialKit.metal(Color(0.6, 0.62, 0.66), 0.35, 0.3, 0.8)
	palette["can_blue"] = HouseMaterialKit.metal(Color(0.1, 0.2, 0.5), 0.35, 0.3, 0.6)
	palette["noodle_cup"] = HouseMaterialKit.grime(Color(0.62, 0.12, 0.08), 0.3, 0.6)
	palette["noodle_lid"] = HouseMaterialKit.metal(Color(0.75, 0.72, 0.66), 0.3, 0.4, 0.4)
	palette["paper_towel"] = HouseMaterialKit.grime(Color(0.9, 0.9, 0.87), 0.3, 1.0)
	palette["cardboard"] = HouseMaterialKit.grime(Color(0.45, 0.33, 0.2), 0.5, 0.95)
	palette["plastic_blue"] = HouseMaterialKit.grime(Color(0.12, 0.3, 0.7), 0.3, 0.35)
	palette["plastic_orange"] = HouseMaterialKit.grime(Color(0.85, 0.32, 0.06), 0.3, 0.4)
	palette["plastic_red"] = HouseMaterialKit.grime(Color(0.7, 0.07, 0.07), 0.3, 0.35)
	palette["plastic_white"] = HouseMaterialKit.grime(Color(0.85, 0.85, 0.82), 0.45, 0.45)
	palette["plastic_green"] = HouseMaterialKit.grime(Color(0.2, 0.55, 0.25), 0.3, 0.3)
	palette["plastic_yellow"] = HouseMaterialKit.grime(Color(0.75, 0.68, 0.2), 0.5, 0.9)
	palette["plastic_grey"] = HouseMaterialKit.grime(Color(0.4, 0.4, 0.38), 0.55, 0.6)
	palette["trash_bag"] = HouseMaterialKit.grime(Color(0.03, 0.03, 0.035), 0.15, 0.25)
	palette["label_red"] = HouseMaterialKit.grime(Color(0.6, 0.08, 0.06), 0.3, 0.5)
	palette["label_white"] = HouseMaterialKit.grime(Color(0.85, 0.83, 0.76), 0.4, 0.7)


static func _add_see_through(palette: Dictionary) -> void:
	palette["glass_clear"] = HouseMaterialKit.see_through(Color(0.8, 0.86, 0.85, 0.3), 0.05)
	palette["glass_green"] = HouseMaterialKit.see_through(Color(0.12, 0.35, 0.15, 0.75), 0.08)
	palette["glass_brown"] = HouseMaterialKit.see_through(Color(0.3, 0.16, 0.05, 0.8), 0.08)
	palette["pill_orange"] = HouseMaterialKit.see_through(Color(0.85, 0.42, 0.08, 0.8), 0.2)
	palette["liquid_amber"] = HouseMaterialKit.see_through(Color(0.6, 0.32, 0.06, 0.75), 0.05)
	palette["soda_dark"] = HouseMaterialKit.see_through(Color(0.12, 0.05, 0.02, 0.9), 0.1)
	palette["plastic_bag"] = HouseMaterialKit.see_through(Color(0.85, 0.85, 0.82, 0.7), 0.5)
	palette["dome_glass"] = HouseMaterialKit.see_through(Color(0.86, 0.84, 0.78, 0.85), 0.4)
	palette["bulb_glass"] = HouseMaterialKit.see_through(Color(0.9, 0.9, 0.86, 0.6), 0.1)
	palette["mirror"] = HouseMaterialKit.mirror(Color(0.62, 0.64, 0.62), 0.12)


static func _add_fabrics(palette: Dictionary) -> void:
	palette["fabric_couch"] = HouseMaterialKit.grime(Color(0.32, 0.3, 0.2), 0.55, 1.0)
	palette["fabric_cushion"] = HouseMaterialKit.grime(Color(0.36, 0.33, 0.22), 0.6, 1.0)
	palette["blanket"] = HouseMaterialKit.grime(Color(0.4, 0.12, 0.1), 0.45, 1.0)
	palette["curtain"] = HouseMaterialKit.grime(Color(0.26, 0.22, 0.15), 0.4, 1.0)
	palette["blinds"] = HouseMaterialKit.grime(Color(0.82, 0.8, 0.72), 0.5, 0.6)
	palette["vertical_blind"] = HouseMaterialKit.grime(Color(0.86, 0.84, 0.78), 0.4, 0.7)
	palette["shower_curtain"] = HouseMaterialKit.grime(Color(0.78, 0.8, 0.76), 0.7, 0.6)
	palette["vinyl_brown"] = HouseMaterialKit.grime(Color(0.26, 0.15, 0.09), 0.5, 0.45)
	palette["vinyl_black"] = HouseMaterialKit.grime(Color(0.04, 0.04, 0.04), 0.3, 0.4)
	palette["bedsheet"] = HouseMaterialKit.grime(Color(0.7, 0.72, 0.76), 0.6, 1.0)
	palette["pillow"] = HouseMaterialKit.grime(Color(0.8, 0.78, 0.72), 0.6, 1.0)
	palette["mattress"] = HouseMaterialKit.speckled(Color(0.75, 0.7, 0.58), 0.8, 1.0, 0.2)
	palette["towel"] = HouseMaterialKit.grime(Color(0.25, 0.38, 0.5), 0.5, 1.0)
	palette["lamp_shade"] = HouseMaterialKit.grime(Color(0.72, 0.64, 0.46), 0.55, 1.0)
	palette["cloth_dark"] = HouseMaterialKit.grime(Color(0.1, 0.1, 0.11), 0.4, 1.0)
	palette["cloth_red"] = HouseMaterialKit.grime(Color(0.45, 0.1, 0.1), 0.4, 1.0)
	palette["cloth_blue"] = HouseMaterialKit.grime(Color(0.16, 0.22, 0.38), 0.4, 1.0)
	palette["cloth_grey"] = HouseMaterialKit.grime(Color(0.42, 0.42, 0.4), 0.4, 1.0)


static func _add_people(palette: Dictionary) -> void:
	palette["shirt_plaid"] = HouseMaterialKit.speckled(Color(0.14, 0.17, 0.15), 0.4, 1.0, 0.4)
	palette["pants_dark"] = HouseMaterialKit.grime(Color(0.08, 0.08, 0.09), 0.3, 1.0)
	palette["skin"] = HouseMaterialKit.grime(Color(0.74, 0.62, 0.56), 0.3, 0.55)
	palette["shoe_black"] = HouseMaterialKit.grime(Color(0.03, 0.03, 0.03), 0.3, 0.5)


static func _add_small_things(palette: Dictionary) -> void:
	palette["paper"] = HouseMaterialKit.grime(Color(0.82, 0.8, 0.72), 0.5, 0.95)
	palette["magazine"] = HouseMaterialKit.speckled(Color(0.5, 0.3, 0.32), 0.3, 0.4, 0.8)
	palette["photo"] = HouseMaterialKit.speckled(Color(0.25, 0.22, 0.2), 0.6, 0.2, 0.7)
	palette["frame_gold"] = HouseMaterialKit.metal(Color(0.5, 0.4, 0.2), 0.5, 0.4, 0.7)
	palette["wax"] = HouseMaterialKit.grime(Color(0.82, 0.78, 0.66), 0.4, 0.6)
	palette["cigarette"] = HouseMaterialKit.grime(Color(0.85, 0.82, 0.74), 0.4, 0.9)
	palette["ash"] = HouseMaterialKit.grime(Color(0.2, 0.2, 0.19), 0.3, 1.0)
	palette["food"] = HouseMaterialKit.speckled(Color(0.4, 0.26, 0.12), 0.5, 0.8, 0.6)
	palette["pizza"] = HouseMaterialKit.speckled(Color(0.62, 0.38, 0.14), 0.4, 0.8, 0.7)
	palette["rubber"] = HouseMaterialKit.grime(Color(0.04, 0.04, 0.04), 0.4, 0.95)
	palette["propane_white"] = HouseMaterialKit.grime(Color(0.78, 0.78, 0.74), 0.75, 0.5)
	palette["plastic_chair"] = HouseMaterialKit.grime(Color(0.74, 0.74, 0.7), 0.8, 0.6)
	palette["toy_black"] = HouseMaterialKit.grime(Color(0.04, 0.04, 0.05), 0.2, 0.25)

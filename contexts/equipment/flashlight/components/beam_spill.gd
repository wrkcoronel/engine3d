class_name BeamSpill
extends SpotLight3D

const SPILL_COLOR := Color(0.82, 0.9, 1.0)
const SPILL_ENERGY := 0.9
const SPILL_RANGE := 11.0
const SPILL_ANGLE := 58.0
const SPILL_EDGE_SOFTNESS := 1.6


func _init() -> void:
	light_color = SPILL_COLOR
	spot_range = SPILL_RANGE
	spot_angle = SPILL_ANGLE
	spot_angle_attenuation = SPILL_EDGE_SOFTNESS
	light_specular = 0.2
	light_volumetric_fog_energy = 0.0
	set_strength(1.0)
	visible = false


func set_strength(strength: float) -> void:
	light_energy = SPILL_ENERGY * strength

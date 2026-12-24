class_name HunterGripLight
extends OmniLight3D

const HUNTER_LAYER := 1 << 7
const PLACE_FROM_EYES := Vector3(0.05, 0.15, 0.1)
const FULL_ENERGY := 0.9
const SPARE_ENERGY := 0.08
const REACH := 0.9
const SOFTNESS := 0.15
const LIGHTS_GROUP := "held_flashlights"


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	light_cull_mask = HUNTER_LAYER
	light_specular = 0.2
	light_size = SOFTNESS
	light_volumetric_fog_energy = 0.0
	omni_range = REACH
	visible = false


static func let_hunter_receive_it(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.layers |= HUNTER_LAYER


func follow(rig: PlayerRig) -> void:
	visible = rig != null and rig.captivity.is_held() and rig.camera != null
	if not visible:
		return
	var eyes := rig.camera.get_global_transform_interpolated()
	global_position = eyes * PLACE_FROM_EYES
	var flashlight := get_tree().get_first_node_in_group(LIGHTS_GROUP) as Flashlight
	light_energy = SPARE_ENERGY
	if flashlight == null or not flashlight.is_on():
		return
	var beam := flashlight.beam()
	var full_beam := Flashlight.LIGHT_ENERGY * flashlight.beam_strength
	light_color = beam.light_color
	light_energy += FULL_ENERGY * clampf(beam.light_energy / full_beam, 0.0, 1.0)

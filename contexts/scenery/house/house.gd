class_name House
extends Node3D

const GROUP := "houses"
const MESH_PREFIX := "Mesh_"

@export var porch_light_energy := 1.6
@export var tv_light_energy := 0.45
@export var with_dust := true
@export var with_sounds := true

var _parts: HouseParts
var _materials: Dictionary = {}
var _lights: HouseLights
var _atmosphere: HouseAtmosphere


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_materials = materials()
	_parts = build_parts()
	_attach_meshes(_parts, self)
	_attach_collision(_parts)
	_add_swaying_parts()
	_add_lights()
	_add_ambience()
	_add_atmosphere()


static func build_parts() -> HouseParts:
	var parts := HouseParts.new()
	HouseShell.build(parts)
	HousePartitions.build(parts)
	HouseWindows.build(parts)
	HouseDoors.build(parts)
	HousePorches.build(parts)
	HouseYard.build(parts)
	HouseKitchen.build(parts)
	HouseAppliances.build(parts)
	HouseSinkClutter.build(parts)
	HousePeninsulaClutter.build(parts)
	HouseDining.build(parts)
	HouseSlumpedFigure.build(parts)
	HouseLivingRoom.build(parts)
	HouseLivingClutter.build(parts)
	HouseBathroom.build(parts)
	HouseBedroom.build(parts)
	HouseDecor.build(parts)
	return parts


static func materials() -> Dictionary:
	var palette := HouseSurfaceMaterials.build()
	palette.merge(HousePropMaterials.build())
	return palette


static func light_spots() -> HouseLightSpots:
	var spots := HouseLightSpots.new()
	spots.porch_bulb = HouseYard.porch_bulb_position()
	spots.tv_glow = HouseLivingRoom.tv_glow_position()
	spots.microwave_clock = HouseAppliances.microwave_clock_transform()
	spots.alarm_clock = HouseBedroom.alarm_clock_transform()
	spots.smoke_led = HouseDecor.smoke_led_position()
	return spots


func house_parts() -> HouseParts:
	return _parts


func lights() -> HouseLights:
	return _lights


func atmosphere() -> HouseAtmosphere:
	return _atmosphere


func interior_world_box() -> AABB:
	return global_transform * HouseLayout.interior_box()


func yard_world_rect() -> Rect2:
	var yard := HouseLayout.YARD
	var corners: Array[Vector3] = [
		Vector3(yard.position.x, 0.0, yard.position.y),
		Vector3(yard.end.x, 0.0, yard.position.y),
		Vector3(yard.position.x, 0.0, yard.end.y),
		Vector3(yard.end.x, 0.0, yard.end.y),
	]
	var first_corner := global_transform * corners[0]
	var bounds := Rect2(Vector2(first_corner.x, first_corner.z), Vector2.ZERO)
	for corner: Vector3 in corners:
		var world_corner := global_transform * corner
		bounds = bounds.expand(Vector2(world_corner.x, world_corner.z))
	return bounds


func _attach_meshes(source: HouseParts, holder: Node3D) -> void:
	var meshes := HouseMeshMerger.merge_by_material(source.parts)
	for material_name: String in meshes.keys():
		var instance := MeshInstance3D.new()
		instance.name = MESH_PREFIX + material_name
		instance.mesh = meshes[material_name] as ArrayMesh
		instance.material_override = _materials.get(material_name) as Material
		holder.add_child(instance)


func _attach_collision(source: HouseParts) -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	for shape: CollisionShape3D in HouseMeshMerger.collision_shapes(source.colliders):
		body.add_child(shape)
	add_child(body)


func _add_swaying_parts() -> void:
	var slider := HouseLayout.opening("back_slider")
	var blind_parts := HouseParts.new()
	HouseBlinds.add_vertical_blinds(blind_parts, slider)
	var blinds_pivot := HouseBlinds.vertical_blind_pivot(slider)
	_add_sway("SliderBlinds", blinds_pivot, blind_parts, 1.4)
	var curtain_parts := HouseParts.new()
	HouseBathroom.add_shower_curtain(curtain_parts)
	_add_sway("ShowerCurtain", HouseBathroom.shower_curtain_pivot(), curtain_parts, 0.8)


func _add_sway(
	node_name: String, pivot: Vector3, swaying_parts: HouseParts, swing_degrees: float
) -> void:
	var sway := HouseSway.new()
	sway.name = node_name
	sway.position = pivot
	sway.swing_degrees = swing_degrees
	sway.phase = pivot.x
	add_child(sway)
	_attach_meshes(swaying_parts, sway)


func _add_lights() -> void:
	_lights = HouseLights.new()
	_lights.name = "Lights"
	_lights.porch_energy = porch_light_energy
	_lights.tv_energy = tv_light_energy
	add_child(_lights)
	_lights.setup(light_spots())


func _add_ambience() -> void:
	if with_dust:
		var dust := HouseDust.create(HouseLayout.interior_box())
		dust.name = "Dust"
		add_child(dust)
	if not with_sounds:
		return
	var hum := HouseSounds.hum()
	add_child(
		HouseSounds.player("FridgeHum", hum, HouseAppliances.fridge_hum_position(), -16.0, 9.0)
	)
	var ticking := HouseSounds.ticking()
	add_child(HouseSounds.player("ClockTick", ticking, HouseDecor.clock_position(), -12.0, 8.0))
	var tv_noise := HouseSounds.static_noise()
	add_child(HouseSounds.player("TvStatic", tv_noise, HouseLivingRoom.screen_center(), -24.0, 9.0))


func _add_atmosphere() -> void:
	_atmosphere = HouseAtmosphere.new()
	_atmosphere.name = "Atmosphere"
	add_child(_atmosphere)
	_atmosphere.setup(HouseLayout.interior_box(), global_transform)

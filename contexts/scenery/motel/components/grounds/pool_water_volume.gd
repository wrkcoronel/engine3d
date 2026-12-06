class_name PoolWaterVolume
extends Area3D

const GROUP_NAME := "water_volumes"
const WATER_SHADER_PATH := "res://contexts/scenery/motel/materials/pool_water.gdshader"
const SURFACE_SUBDIVISIONS := 28
const POOL_MARGIN := 1.35
const BASIN_FLOOR_Y := -1.25
const WATER_SURFACE_Y := -0.04
const RIPPLE_SLOT_COUNT := 16
const UNDERWATER_LIGHT_COLOR := Color(0.32, 0.84, 0.96)
const UNDERWATER_LIGHT_ENERGY := 1.4
const UNDERWATER_LIGHT_RANGE := 8.5

var _local_bounds := AABB()
var _material: ShaderMaterial
var _ripples: Array[Vector4] = []
var _next_ripple_slot := 0
var _elapsed := 0.0


static func basin_rect() -> Rect2:
	var min_x := MotelConstants.POOL_MIN_X + POOL_MARGIN
	var min_z := MotelConstants.POOL_MIN_Z + POOL_MARGIN
	var width := (MotelConstants.POOL_MAX_X - MotelConstants.POOL_MIN_X) - POOL_MARGIN * 2.0
	var length := (MotelConstants.POOL_MAX_Z - MotelConstants.POOL_MIN_Z) - POOL_MARGIN * 2.0
	return Rect2(Vector2(min_x, min_z), Vector2(width, length))


static func surface_center() -> Vector3:
	var rect := basin_rect()
	var center := rect.get_center()
	return Vector3(center.x, WATER_SURFACE_Y, center.y)


static func surface_size() -> Vector2:
	return basin_rect().size


func setup() -> void:
	add_to_group(GROUP_NAME)
	collision_layer = 1
	collision_mask = 0
	monitoring = true
	monitorable = true
	_ripples.resize(RIPPLE_SLOT_COUNT)
	_ripples.fill(Vector4.ZERO)
	var rect := basin_rect()
	var depth := WATER_SURFACE_Y - BASIN_FLOOR_Y
	var box_size := Vector3(rect.size.x, depth, rect.size.y)
	var center_2d := rect.get_center()
	var box_center := Vector3(center_2d.x, (BASIN_FLOOR_Y + WATER_SURFACE_Y) * 0.5, center_2d.y)
	_local_bounds = AABB(box_center - box_size * 0.5, box_size)
	_add_collision(box_center, box_size)
	_add_surface_mesh(box_center, rect.size)
	_add_underwater_lights(rect)


func _process(delta: float) -> void:
	_elapsed += delta
	if _material != null:
		_material.set_shader_parameter("shader_time", _elapsed)


func surface_y() -> float:
	var local_point := Vector3(0.0, WATER_SURFACE_Y, 0.0)
	return to_global(local_point).y


func contains_point(world_point: Vector3) -> bool:
	var local_point := to_local(world_point)
	return _local_bounds.has_point(local_point)


func add_ripple(world_position: Vector3, strength: float = 1.0) -> void:
	var entry := Vector4(world_position.x, world_position.z, _elapsed, strength)
	_ripples[_next_ripple_slot] = entry
	_next_ripple_slot = (_next_ripple_slot + 1) % RIPPLE_SLOT_COUNT
	if _material != null:
		_material.set_shader_parameter("ripples", _ripples)


func splash_at(
	world_position: Vector3, strength: float = 1.0, impact_direction: Vector3 = Vector3.DOWN
) -> void:
	var on_surface := Vector3(world_position.x, surface_y(), world_position.z)
	add_ripple(on_surface, strength)
	WaterSplash.spawn(_effects_parent(), on_surface, strength, impact_direction)
	if WaterSplash.is_shallow_skip(impact_direction):
		var next_hit := WaterSplash.skip_point(on_surface, impact_direction)
		if contains_point(next_hit - Vector3(0.0, 0.2, 0.0)):
			_schedule_skip_splash(next_hit, strength * 0.55)


func _effects_parent() -> Node:
	var scene := get_tree().current_scene
	if scene != null:
		return scene
	return get_tree().root


func take_hit(hit: Dictionary, direction: Vector3, damage: float) -> void:
	var hit_position := hit["position"] as Vector3
	var strength := clampf(damage / 35.0, 0.65, 1.45)
	splash_at(hit_position, strength, direction)


func _schedule_skip_splash(skip_position: Vector3, strength: float) -> void:
	var timer := get_tree().create_timer(0.09)
	timer.timeout.connect(
		func() -> void:
			add_ripple(skip_position, strength)
			WaterSplash.spawn(_effects_parent(), skip_position, strength, Vector3.DOWN)
	)


func _add_collision(box_center: Vector3, box_size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = box_size
	var collision := CollisionShape3D.new()
	collision.name = "WaterCollision"
	collision.shape = shape
	collision.position = box_center
	add_child(collision)


func _add_surface_mesh(box_center: Vector3, size_2d: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size_2d
	plane.subdivide_width = SURFACE_SUBDIVISIONS
	plane.subdivide_depth = SURFACE_SUBDIVISIONS
	var shader := load(WATER_SHADER_PATH) as Shader
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter("ripples", _ripples)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "WaterSurface"
	mesh_instance.mesh = plane
	mesh_instance.material_override = _material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.position = Vector3(box_center.x, WATER_SURFACE_Y, box_center.z)
	add_child(mesh_instance)


func _add_underwater_lights(rect: Rect2) -> void:
	var center_x := rect.get_center().x
	var light_y := BASIN_FLOOR_Y + 0.55
	var positions: Array[Vector3] = [
		Vector3(center_x, light_y, rect.position.y + 2.0),
		Vector3(center_x, light_y, rect.end.y - 2.0),
	]
	for light_position: Vector3 in positions:
		var light := OmniLight3D.new()
		light.position = light_position
		light.light_color = UNDERWATER_LIGHT_COLOR
		light.light_energy = UNDERWATER_LIGHT_ENERGY
		light.omni_range = UNDERWATER_LIGHT_RANGE
		light.shadow_enabled = false
		add_child(light)

extends TestCase

const SCENE_PATH := "res://app/forest_walk/forest_walk.tscn"
const ACROSS: Array[float] = [-2.8, -1.4, 0.0, 1.4, 2.8]
const SHOULDER_OFFSET := 3.8
const BLOCK_REACH := 5.0
const CLEAR_WIDTH := 6.4
const CAR_HEIGHT := 1.2
const SKY := 30.0
const LEAST_COVER := 0.03
const MOST_SHOULDER_DROP := 0.2
const MOST_STEP_PER_METER := 0.16

var _scene: Node3D
var _road: ForestRoad
var _space: PhysicsDirectSpaceState3D
var _asphalt: RID
var _ground: RID
var _ends := Vector2.ZERO


func test_car_can_drive_the_whole_road() -> void:
	_open_scene()
	await tree.physics_frame
	await tree.physics_frame
	_space = _scene.get_world_3d().direct_space_state
	_check_surface()
	_check_nothing_stands_on_the_road()
	_check_ends_are_blocked()


func _open_scene() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	_scene = packed.instantiate() as Node3D
	spawn(_scene)
	var forest := _scene.get_node("SunlitForest") as SunlitForest
	_road = forest.road()
	_ends = RoadBlocks.distances_along(_road.path, forest.walkable_area())
	_asphalt = (_scene.get_node("Street/Road") as StaticBody3D).get_rid()
	_ground = (_scene.get_node("SunlitForest/Ground") as StaticBody3D).get_rid()


func _check_surface() -> void:
	var previous_height := _road.height_at(_ends.x)
	for along: int in range(ceili(_ends.x), floori(_ends.y)):
		for side: float in ACROSS:
			var place := _place(float(along), side)
			var cover := _height_of(_asphalt, place) - _height_of(_ground, place)
			assert_true(cover > LEAST_COVER, "a terra nao fura o asfalto aos %d m" % along)
		var middle_height := _height_of(_asphalt, _place(float(along), 0.0))
		var climb := absf(middle_height - previous_height)
		assert_true(climb < MOST_STEP_PER_METER, "asfalto sem degrau aos %d m" % along)
		previous_height = middle_height
		for side: float in [-SHOULDER_OFFSET, SHOULDER_OFFSET]:
			var drop := _road.height_at(float(along)) - _height_of(_ground, _place(along, side))
			assert_near(drop, 0.0, MOST_SHOULDER_DROP, "acostamento baixo aos %d m" % along)


func _check_nothing_stands_on_the_road() -> void:
	for along: int in range(ceili(_ends.x + BLOCK_REACH), floori(_ends.y - BLOCK_REACH)):
		assert_eq(_obstacles_at(along).size(), 0, "rua livre aos %d m" % along)


func _check_ends_are_blocked() -> void:
	for along: float in [_ends.x, _ends.y]:
		assert_true(_obstacles_at(along).size() > 0, "arvore caida fecha a rua")


func _obstacles_at(along: float) -> Array[Dictionary]:
	var slab := BoxShape3D.new()
	slab.size = Vector3(CLEAR_WIDTH, CAR_HEIGHT, 1.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = slab
	query.exclude = [_asphalt, _ground]
	var direction := _road.path.direction_at(along)
	var facing := Basis.looking_at(Vector3(direction.x, 0.0, direction.y))
	var center := _place(along, 0.0)
	center.y = _road.height_at(along) + CAR_HEIGHT * 0.5 + 0.2
	query.transform = Transform3D(facing, center)
	return _space.intersect_shape(query)


func _place(along: float, side: float) -> Vector3:
	var outward := _road.path.direction_at(along).orthogonal()
	var point := _road.path.point_at(along) + outward * side
	return Vector3(point.x, 0.0, point.y)


func _height_of(body: RID, place: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(
		place + Vector3.UP * SKY, place - Vector3.UP * SKY
	)
	ray.hit_from_inside = false
	var skipped: Array[RID] = []
	for _attempt: int in 12:
		ray.exclude = skipped
		var hit := _space.intersect_ray(ray)
		if hit.is_empty():
			return INF
		var found: RID = hit["rid"]
		if found == body:
			return (hit["position"] as Vector3).y
		skipped.append(found)
	return INF

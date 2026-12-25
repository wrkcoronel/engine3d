extends TestCase

const SCENE_PATH := "res://app/forest_walk/forest_walk.tscn"
const CAR_SIZE := Vector3(1.9, 1.3, 4.5)
const CAR_CLEARANCE := 0.4
const LANE_OFFSET := 1.7
const PARKED_OFFSET := 5.0
const PARKED_BEFORE_THE_TRAIL := 4.0
const PULL_OVER_LENGTH := 15.0
const SWEEP_STEP := 0.5
const WHEEL_SIDE := 0.8
const WHEEL_AHEAD := 1.3
const MOST_SIDE_TILT := 0.08
const MOST_FORWARD_TILT := 0.25

var _forest: SunlitForest
var _scene: Node3D


func test_car_pulls_over_beside_the_trail() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	_scene = packed.instantiate() as Node3D
	spawn(_scene)
	_forest = _scene.get_node("SunlitForest") as SunlitForest
	await tree.physics_frame
	await tree.physics_frame
	_check_nothing_solid_in_the_way()
	_check_ground_is_level_where_it_stops()


func _check_nothing_solid_in_the_way() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := BoxShape3D.new()
	body.size = CAR_SIZE
	query.shape = body
	var floor_bodies: Array[RID] = []
	for path: String in ["SunlitForest/Ground", "Street/Road"]:
		floor_bodies.append((_scene.get_node(path) as StaticBody3D).get_rid())
	var opening := _scene.get_node("Opening") as OpeningDrive
	var parked_car := opening.car()
	var ignored_bodies := floor_bodies.duplicate()
	ignored_bodies.append(parked_car.get_rid())
	query.exclude = ignored_bodies
	var space := _scene.get_world_3d().direct_space_state
	var travelled := 0.0
	while travelled <= PULL_OVER_LENGTH:
		query.transform = _car_transform(travelled)
		for hit: Dictionary in space.intersect_shape(query):
			failures.append("obstaculo no acostamento: %s" % hit["collider"])
		checks += 1
		travelled += SWEEP_STEP


func _check_ground_is_level_where_it_stops() -> void:
	var parked := _car_transform(PULL_OVER_LENGTH)
	var front_left := _ground_at(parked, Vector3(-WHEEL_SIDE, 0.0, -WHEEL_AHEAD))
	var front_right := _ground_at(parked, Vector3(WHEEL_SIDE, 0.0, -WHEEL_AHEAD))
	var back_left := _ground_at(parked, Vector3(-WHEEL_SIDE, 0.0, WHEEL_AHEAD))
	var back_right := _ground_at(parked, Vector3(WHEEL_SIDE, 0.0, WHEEL_AHEAD))
	assert_near(front_left, front_right, MOST_SIDE_TILT, "frente sem tombar para o lado")
	assert_near(back_left, back_right, MOST_SIDE_TILT, "traseira sem tombar para o lado")
	assert_near(front_left, back_left, MOST_FORWARD_TILT, "vaga quase plana")


func _ground_at(car: Transform3D, wheel: Vector3) -> float:
	return _forest.ground_height_at(car * wheel)


func _car_transform(travelled: float) -> Transform3D:
	var road := _forest.road().path
	var trail := _forest.trail()
	var mouth_along := road.distance_along_at(trail.point_at(trail.length()))
	var remaining := PULL_OVER_LENGTH - travelled
	var along := mouth_along - PARKED_BEFORE_THE_TRAIL - remaining
	var share := smoothstep(0.0, PULL_OVER_LENGTH, travelled)
	var side_offset := lerpf(LANE_OFFSET, PARKED_OFFSET, share)
	var direction := road.direction_at(along)
	var toward_trail := -direction.orthogonal()
	var point := road.point_at(along) + toward_trail * side_offset
	var height := _forest.road().height_at(along) + CAR_CLEARANCE + CAR_SIZE.y * 0.5
	var facing := Basis.looking_at(Vector3(direction.x, 0.0, direction.y))
	return Transform3D(facing, Vector3(point.x, height, point.y))

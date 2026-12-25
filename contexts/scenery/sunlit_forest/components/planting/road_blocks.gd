class_name RoadBlocks
extends StaticBody3D

const GAP_TO_THE_WALL := 6.0
const FALLEN_TREE := "pine_b_mid"
const FALLEN_TREE_ROOT := -7.5
const FALLEN_TREE_LIFT := 0.45
const FALLEN_TREE_AHEAD := 2.5
const TRUNK_RADIUS := 0.35
const TRUNK_LENGTH := 13.0
const LOG := "log"
const LOG_SIDES: Array[float] = [-1.9, 2.2, -6.2, 6.4]
const LOG_TURNS: Array[float] = [0.2, -0.3, 0.7, -0.6]
const LOG_SCALES: Array[float] = [1.5, 1.35, 1.2, 1.25]

var _library: PlantLibrary
var _road: ForestRoad


static func distances_along(road: SunlitTrail, walkable: Rect2) -> Vector2:
	var open_area := walkable.grow(-GAP_TO_THE_WALL)
	var first := road.length()
	var last := 0.0
	for sample: int in floori(road.length()) + 1:
		if not open_area.has_point(road.point_at(float(sample))):
			continue
		first = minf(first, float(sample))
		last = float(sample)
	return Vector2(first, last)


func build(library: PlantLibrary, road: ForestRoad, walkable: Rect2) -> void:
	_library = library
	_road = road
	var ends := distances_along(road.path, walkable)
	_block(ends.x, -1.0)
	_block(ends.y, 1.0)


func _block(distance_along: float, away: float) -> void:
	var direction := _road.path.direction_at(distance_along) * away
	var facing := Basis.looking_at(Vector3(direction.x, 0.0, direction.y))
	var center := _road.path.point_at(distance_along)
	var height := _road.height_at(distance_along)
	var place := Transform3D(facing, Vector3(center.x, height, center.y))
	_lay_fallen_tree(place)
	for index: int in LOG_SIDES.size():
		var turned := Basis(Vector3.UP, LOG_TURNS[index]).scaled(Vector3.ONE * LOG_SCALES[index])
		_lay_log(place * Transform3D(turned, Vector3(LOG_SIDES[index], 0.0, 0.0)))


func _lay_log(placement: Transform3D) -> void:
	var mesh := _library.mesh_named(LOG)
	_show(mesh, placement)
	_add_collision(mesh.create_convex_shape(), placement)


func _lay_fallen_tree(place: Transform3D) -> void:
	var lying := Basis(Vector3.BACK, -PI * 0.5)
	var root := Vector3(FALLEN_TREE_ROOT, FALLEN_TREE_LIFT, -FALLEN_TREE_AHEAD)
	var placement := place * Transform3D(lying, root)
	_show(_library.mesh_named(FALLEN_TREE), placement)
	var trunk := CylinderShape3D.new()
	trunk.radius = TRUNK_RADIUS
	trunk.height = TRUNK_LENGTH
	_add_collision(trunk, placement.translated_local(Vector3.UP * TRUNK_LENGTH * 0.5))


func _show(mesh: Mesh, placement: Transform3D) -> void:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.transform = placement
	add_child(model)


func _add_collision(shape: Shape3D, placement: Transform3D) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = placement
	add_child(collision)

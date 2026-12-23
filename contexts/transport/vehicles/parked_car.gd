class_name ParkedCar
extends StaticBody3D

const MODEL_SCENE := preload("res://contexts/transport/vehicles/models/gol_gti.glb")
const MODEL_OFFSET := Vector3(0.0, 0.0, -0.035)
const BODY_BOXES: Array[AABB] = [
	AABB(Vector3(-0.83, 0.3, -0.9), Vector3(1.66, 0.65, 2.9)),
	AABB(Vector3(-0.83, 0.3, -2.0), Vector3(1.66, 0.52, 1.1)),
	AABB(Vector3(-0.75, 0.95, -0.7), Vector3(1.5, 0.4, 2.3)),
]

@export var high_beams := true

var _headlights := CarHeadlights.new()
var _taillights := CarTaillights.new()


func _ready() -> void:
	var model := MODEL_SCENE.instantiate() as Node3D
	model.position = MODEL_OFFSET
	add_child(model)
	_add_collision()
	_headlights.setup(self, model)
	_turn_on_headlights()
	_taillights.setup(self, model)
	_taillights.update(_headlights.is_on(), false)
	_keep_one_shadow()


func beam_mode() -> CarBeamMode.Mode:
	return _headlights.mode


func _turn_on_headlights() -> void:
	var wanted := CarBeamMode.Mode.LOW
	if high_beams:
		wanted = CarBeamMode.Mode.HIGH
	while _headlights.mode != wanted:
		_headlights.cycle()


func _add_collision() -> void:
	for box: AABB in BODY_BOXES:
		var shape := BoxShape3D.new()
		shape.size = box.size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = box.get_center()
		add_child(collision)


func _keep_one_shadow() -> void:
	var shadows_left := 1
	for child: Node in get_children():
		var spot := child as SpotLight3D
		if spot == null:
			continue
		spot.shadow_enabled = shadows_left > 0
		shadows_left -= 1

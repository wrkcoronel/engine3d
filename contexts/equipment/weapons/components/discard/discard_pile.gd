class_name DiscardPile
extends RefCounted

var rig: PlayerRig

var _most := 1
var _props: Array[FallingProp] = []


func _init(most_on_the_ground: int) -> void:
	_most = most_on_the_ground


func drop(
	prop: FallingProp, parent: Node, from: Transform3D, velocity: Vector3, spin: Vector3
) -> void:
	parent.add_child(prop)
	prop.launch(from, velocity + _body_velocity(), spin)
	on_the_ground().append(prop)
	if _props.size() <= _most:
		return
	var oldest: FallingProp = _props.pop_front()
	oldest.queue_free()


func on_the_ground() -> Array[FallingProp]:
	var remaining: Array[FallingProp] = []
	for index: int in _props.size():
		if is_instance_valid(_props[index]):
			remaining.append(_props[index])
	_props = remaining
	return _props


func _body_velocity() -> Vector3:
	if rig == null or rig.body == null:
		return Vector3.ZERO
	return rig.body.velocity

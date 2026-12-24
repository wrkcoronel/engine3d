class_name HunterStutter
extends RefCounted

const STUTTER := HunterMotionValues.STUTTER
const FLUID_ABOVE := .2

var _nodes: Array[Node3D] = []
var _live := {}
var _shown := {}
var _clock := 0.0


func _init(nodes: Array[Node3D]) -> void:
	_nodes = nodes


func restore_live_pose() -> void:
	for node: Node3D in _live:
		node.transform = _live[node]


func reset() -> void:
	_clock = 0.0
	_live.clear()
	_shown.clear()


func update(delta: float, attacking: bool, movement: float) -> void:
	for node: Node3D in _nodes:
		_live[node] = node.transform
	_clock += delta
	var step: float = STUTTER.attack_step if attacking else STUTTER.step
	if _clock >= step or _shown.is_empty():
		_clock = fmod(_clock, step)
		_shown = _live.duplicate()
	var continuous := 1.0 if attacking else smoothstep(0.0, FLUID_ABOVE, movement)
	for node: Node3D in _shown:
		var held := _shown[node] as Transform3D
		node.transform = held.interpolate_with(_live[node], continuous)

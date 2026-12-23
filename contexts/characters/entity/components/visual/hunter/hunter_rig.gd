class_name HunterRig
extends RefCounted

const LEFT := 0
const RIGHT := 1

var body: CharacterBody3D
var model: Node3D
var head: Node3D
var torso: Node3D
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var ankles: Array[Node3D] = []
var chest_nodes: Array[Node3D] = []

var _chest_rest: Array[Transform3D] = []
var _head_rest := Vector3.ZERO
var _arm_rests: Array[Vector3] = []


func _init(hunter: CharacterBody3D) -> void:
	body = hunter
	model = hunter.get_node("Visual") as Node3D
	head = _part(model, "Cabeca")
	torso = _part(model, "Torso")
	arms = [_part(model, "BracoEsquerdo"), _part(model, "BracoDireito")]
	elbows = [_part(arms[LEFT], "CotoveloEsquerdo"), _part(arms[RIGHT], "CotoveloDireito")]
	wrists = [_part(elbows[LEFT], "PulsoEsquerdo"), _part(elbows[RIGHT], "PulsoDireito")]
	legs = [_part(model, "PernaEsquerda"), _part(model, "PernaDireita")]
	knees = [_part(legs[LEFT], "JoelhoEsquerdo"), _part(legs[RIGHT], "JoelhoDireito")]
	ankles = [_part(knees[LEFT], "TornozeloEsquerdo"), _part(knees[RIGHT], "TornozeloDireito")]
	for part_name: String in ["Torso", "Pescoco", "Mandibula"]:
		var node := _part(model, part_name)
		if node != null:
			chest_nodes.append(node)
			_chest_rest.append(node.transform)
	_head_rest = head.position
	_arm_rests = [arms[LEFT].position, arms[RIGHT].position]


static func side_sign(index: int) -> float:
	return -1.0 if index == LEFT else 1.0


func relax_wrists() -> void:
	for wrist: Node3D in wrists:
		if wrist != null:
			wrist.rotation = Vector3.ZERO


func reset(facing: float) -> void:
	model.position = Vector3.ZERO
	model.rotation = Vector3(0.0, facing, 0.0)
	for pivot: Node3D in arms + elbows + legs + knees + ankles + [head]:
		pivot.rotation = Vector3.ZERO
	relax_wrists()
	place_chest(Basis.IDENTITY)


func place_chest(chest: Basis) -> void:
	var pivot := HunterMotionValues.CHEST_PIVOT
	var pose := Transform3D(chest, pivot - chest * pivot)
	for index: int in chest_nodes.size():
		chest_nodes[index].transform = pose * _chest_rest[index]
	head.position = pose * _head_rest
	for index: int in arms.size():
		arms[index].position = pose * _arm_rests[index]


func upper_nodes() -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	nodes.append_array(chest_nodes)
	nodes.append_array(arms)
	nodes.append_array(elbows)
	nodes.append(head)
	return nodes


func _part(parent: Node3D, part_name: String) -> Node3D:
	return parent.get_node_or_null(part_name) as Node3D

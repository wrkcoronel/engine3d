class_name GunModelMove
extends RefCounted

var position := Vector3.ZERO
var rotation := Vector3.ZERO


static func create(offset: Vector3, turn: Vector3) -> GunModelMove:
	var move := GunModelMove.new()
	move.position = offset
	move.rotation = turn
	return move

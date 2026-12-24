class_name CaptiveFrame
extends RefCounted

const BODY_CENTER_HEIGHT := 0.9

var eye := Vector3.ZERO
var heading := Basis.IDENTITY
var ground_height := 0.0
var world: World3D


static func from_context(context: HandPoseContext) -> CaptiveFrame:
	var frame := CaptiveFrame.new()
	var body := context.rig.body
	frame.eye = context.view.origin
	frame.heading = Basis(Vector3.UP, body.global_rotation.y)
	frame.ground_height = body.global_position.y - BODY_CENTER_HEIGHT
	frame.world = context.world
	return frame


func direction(local: Vector3) -> Vector3:
	return heading * local


func spot_at(sideways: float, forward: float) -> GroundSpot:
	var point := eye + heading * Vector3(sideways, 0.0, -forward)
	return GroundSpot.below(point, ground_height, world)

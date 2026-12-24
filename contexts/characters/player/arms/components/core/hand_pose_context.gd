class_name HandPoseContext
extends RefCounted

var view := Transform3D.IDENTITY
var smoothing_shift := Transform3D.IDENTITY
var delta := 0.0
var rig: PlayerRig
var tree: SceneTree
var world: World3D


func shoulder(side: int) -> Vector3:
	return view * ArmReach.shoulder_in_view(side)

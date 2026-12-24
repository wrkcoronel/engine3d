class_name HandPoseSource
extends RefCounted

var hands: Array[HandPose] = [HandPose.new(), HandPose.new()]


func _init() -> void:
	for pose: HandPose in hands:
		pose.weight = 0.0


func update(_context: HandPoseContext) -> void:
	pass

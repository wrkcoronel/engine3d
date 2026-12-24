extends TestCase

const HUNTER := preload("res://contexts/characters/entity/models/hunter/hunter.glb")


func test_skin_follows_the_animated_joints() -> void:
	var model := HUNTER.instantiate() as Node3D
	spawn(model)
	var hide := HunterHide.new(model)
	var skeleton := model.get_node(HunterHide.SKELETON_PATH) as Skeleton3D
	var elbow := skeleton.find_bone(HunterHide.BONE_PREFIX + "CotoveloDireito")
	hide.follow_pivots()
	var resting := skeleton.get_bone_global_pose(elbow).origin
	var rest := skeleton.get_bone_global_rest(elbow).origin
	assert_near(resting.distance_to(rest), 0.0, 0.001, "em repouso a pele nao deforma")
	var arm := model.find_child("BracoDireito") as Node3D
	arm.rotation.x = 1.0
	hide.follow_pivots()
	var moved := skeleton.get_bone_global_pose(elbow).origin
	assert_true(moved.distance_to(rest) > 0.4, "o cotovelo acompanha o braco")


func test_every_joint_of_the_animation_exists_in_the_model() -> void:
	var body := CharacterBody3D.new()
	var model := HUNTER.instantiate() as Node3D
	model.name = "Visual"
	body.add_child(model)
	spawn(body)
	var rig := HunterRig.new(body)
	var joints := rig.arms + rig.elbows + rig.wrists + rig.legs + rig.knees + rig.ankles
	joints.append_array([rig.head, rig.torso])
	for joint: Node3D in joints:
		assert_true(joint != null, "junta usada pela animacao")

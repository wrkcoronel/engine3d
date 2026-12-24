extends TestCase

const FRAME := 1.0 / 60.0
const TRAVEL_SECONDS := 0.2


func test_hand_leaves_from_where_it_was_and_arrives_at_the_target() -> void:
	var travel := HandTravel.new()
	var start := _hand_at(Vector3.ZERO)
	var target := _hand_at(Vector3(0.1, 0.0, 0.0))
	travel.jump_to("cabo")
	travel.follow(start, Transform3D.IDENTITY, FRAME)
	travel.go_to(HandChoice.create("pente", TRAVEL_SECONDS))
	var last := start.palm.origin
	var largest_step := 0.0
	for frame: int in 13:
		var hand := travel.follow(target, Transform3D.IDENTITY, FRAME)
		largest_step = maxf(largest_step, hand.palm.origin.distance_to(last))
		last = hand.palm.origin
	assert_true(largest_step < 0.02, "maior passo da mao %.3f m" % largest_step)
	assert_near(last.distance_to(target.palm.origin), 0.0, 0.0001, "a mao chega ao alvo")


func test_departure_follows_the_gun_while_the_hand_travels() -> void:
	var travel := HandTravel.new()
	travel.jump_to("cabo")
	travel.follow(_hand_at(Vector3.ZERO), Transform3D.IDENTITY, FRAME)
	travel.go_to(HandChoice.create("pente", TRAVEL_SECONDS))
	var gun_moved := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0))
	var hand := travel.follow(_hand_at(Vector3(0.1, 1.0, 0.0)), gun_moved, 0.001)
	assert_near(hand.palm.origin.y, 1.0, 0.001, "a mao sobe junto com a arma")


func test_same_contact_does_not_restart_the_travel() -> void:
	var travel := HandTravel.new()
	travel.jump_to("cabo")
	travel.go_to(HandChoice.create("cabo", TRAVEL_SECONDS))
	assert_true(travel.has_arrived(), "ficar no mesmo lugar nao e viagem")


func test_hand_turns_through_the_middle_pose() -> void:
	var travel := HandTravel.new()
	var palm_up := _turned_hand(0.0)
	var palm_down := _turned_hand(179.0)
	var thumb_up := Basis(Vector3.BACK, deg_to_rad(-90.0))
	var choice := HandChoice.create("corredica", TRAVEL_SECONDS)
	choice.turn_through = "apoio"
	travel.jump_to("pente")
	travel.follow(palm_up, Transform3D.IDENTITY, FRAME)
	travel.go_to(choice)
	assert_true(travel.is_turning_through(), "a viagem passa pela pose do meio")
	var hand := travel.follow(palm_down, Transform3D.IDENTITY, TRAVEL_SECONDS * 0.5, thumb_up)
	var turn := hand.palm.basis.get_rotation_quaternion()
	var away := rad_to_deg(turn.angle_to(thumb_up.get_rotation_quaternion()))
	assert_true(away < 50.0, "no meio da viagem a mao esta a %.0f graus da pose do meio" % away)


func _hand_at(place: Vector3) -> HeldHand:
	var hand := HeldHand.new()
	hand.palm.origin = place
	return hand


func _turned_hand(degrees: float) -> HeldHand:
	var hand := HeldHand.new()
	hand.palm.basis = Basis(Vector3.BACK, deg_to_rad(degrees))
	return hand

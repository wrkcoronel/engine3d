extends TestCase


func test_blend_goes_from_one_hand_to_the_other() -> void:
	var first := HeldHand.new()
	var second := HeldHand.new()
	second.palm.origin = Vector3(0.2, 0.0, 0.0)
	second.finger_bends[1] = Vector3(40.0, 20.0, 10.0)
	second.weight = 1.0
	var middle := first.blended_with(second, 0.5)
	assert_near(middle.palm.origin.x, 0.1, 0.0001, "a palma fica no meio do caminho")
	assert_near(middle.finger_bends[1].x, 20.0, 0.0001, "o dedo fecha pela metade")
	assert_near(middle.weight, 0.5, 0.0001, "o peso tambem mistura")


func test_moving_a_hand_keeps_the_original() -> void:
	var hand := HeldHand.new()
	var moved := hand.moved_by(Transform3D(Basis.IDENTITY, Vector3.UP))
	assert_eq(moved.palm.origin, Vector3.UP, "a copia anda")
	assert_eq(hand.palm.origin, Vector3.ZERO, "a original fica")


func test_anchor_starts_with_two_empty_hands() -> void:
	var anchor := HeldItemAnchor.new()
	assert_eq(anchor.hands.size(), 2, "uma mao de cada lado")
	for hand: HeldHand in anchor.hands:
		assert_eq(hand.weight, 0.0, "sem item as maos nao pegam em nada")
	anchor.free()

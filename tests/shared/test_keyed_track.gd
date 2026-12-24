extends TestCase


func test_value_stays_at_the_ends_and_blends_in_the_middle() -> void:
	var moments: Array[float] = [1.0, 2.0, 3.0]
	var values: Array[float] = [10.0, 20.0, 0.0]
	assert_near(KeyedTrack.value_at(moments, values, 0.0), 10.0, 0.001, "antes do inicio")
	assert_near(KeyedTrack.value_at(moments, values, 1.5), 15.0, 0.001, "meio do trecho")
	assert_near(KeyedTrack.value_at(moments, values, 2.0), 20.0, 0.001, "marco exato")
	assert_near(KeyedTrack.value_at(moments, values, 9.0), 0.0, 0.001, "depois do fim")


func test_arc_touches_both_ends_and_leans_toward_the_bend() -> void:
	var bend := Vector3(0.0, 4.0, 0.0)
	var start := KeyedTrack.arc(Vector3.LEFT, bend, Vector3.RIGHT, 0.0)
	var middle := KeyedTrack.arc(Vector3.LEFT, bend, Vector3.RIGHT, 0.5)
	var end := KeyedTrack.arc(Vector3.LEFT, bend, Vector3.RIGHT, 1.0)
	assert_true(start.is_equal_approx(Vector3.LEFT), "sai do inicio")
	assert_true(end.is_equal_approx(Vector3.RIGHT), "chega no fim")
	assert_true(middle.is_equal_approx(Vector3(0.0, 2.0, 0.0)), "passa perto da dobra")

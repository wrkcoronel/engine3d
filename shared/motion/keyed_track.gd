class_name KeyedTrack


static func value_at(moments: Array[float], values: Array[float], time: float) -> float:
	var next := _next_index(moments, time)
	if next == 0:
		return values[0]
	if next == moments.size():
		return values[-1]
	var share := smoothstep(moments[next - 1], moments[next], time)
	return lerpf(values[next - 1], values[next], share)


static func place_at(moments: Array[float], places: Array[Vector3], time: float) -> Vector3:
	var next := _next_index(moments, time)
	if next == 0:
		return places[0]
	if next == moments.size():
		return places[-1]
	var share := smoothstep(moments[next - 1], moments[next], time)
	return places[next - 1].lerp(places[next], share)


static func flowing_place_at(moments: Array[float], places: Array[Vector3], time: float) -> Vector3:
	var next := _next_index(moments, time)
	if next == 0:
		return places[0]
	if next == moments.size():
		return places[-1]
	var from := next - 1
	var before := maxi(from - 1, 0)
	var after := mini(next + 1, places.size() - 1)
	var seconds := moments[next] - moments[from]
	var share := (time - moments[from]) / seconds
	var arriving := (places[next] - places[before]) / (moments[next] - moments[before])
	var leaving := (places[after] - places[from]) / (moments[after] - moments[from])
	if from == 0:
		arriving = Vector3.ZERO
	if next == places.size() - 1:
		leaving = Vector3.ZERO
	return _hermite(places[from], arriving * seconds, places[next], leaving * seconds, share)


static func _hermite(
	from: Vector3, from_speed: Vector3, to: Vector3, to_speed: Vector3, share: float
) -> Vector3:
	var squared := share * share
	var cubed := squared * share
	var blended := from * (2.0 * cubed - 3.0 * squared + 1.0)
	blended += from_speed * (cubed - 2.0 * squared + share)
	blended += to * (3.0 * squared - 2.0 * cubed)
	return blended + to_speed * (cubed - squared)


static func arc(from: Vector3, bend: Vector3, to: Vector3, share: float) -> Vector3:
	var toward_bend := from.lerp(bend, share)
	var away_from_bend := bend.lerp(to, share)
	return toward_bend.lerp(away_from_bend, share)


static func _next_index(moments: Array[float], time: float) -> int:
	for index: int in moments.size():
		if time < moments[index]:
			return index
	return moments.size()

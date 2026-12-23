class_name ChatTriggers
extends RefCounted

const DARK_SECONDS := 1.5
const STILL_SECONDS := 9.0
const ENTERED_EVENT := "entrou"
const DARK_EVENT := "escuro"
const STILL_EVENT := "parado"
const RUNNING_EVENT := "correndo"
const BATTERY_EVENT := "bateria"

var still_seconds := 0.0

var _place := ""
var _was_outside := true
var _dark_seconds := 0.0


func update(moment: StreamMoment, seconds: float) -> Array[String]:
	var events: Array[String] = []
	_check_place(moment, events)
	_check_darkness(moment, seconds, events)
	_check_still(moment, seconds, events)
	if moment.is_running:
		events.append(RUNNING_EVENT)
	if moment.battery_low:
		events.append(BATTERY_EVENT)
	return events


func _check_place(moment: StreamMoment, events: Array[String]) -> void:
	if moment.place_name.is_empty():
		return
	if moment.place_name == _place:
		return
	var walked_in := _was_outside and not moment.is_outside and not _place.is_empty()
	if walked_in:
		events.append(ENTERED_EVENT)
	_place = moment.place_name
	_was_outside = moment.is_outside
	events.append(_place)


func _check_darkness(moment: StreamMoment, seconds: float, events: Array[String]) -> void:
	if moment.light_on:
		_dark_seconds = 0.0
		return
	var before := _dark_seconds
	_dark_seconds += seconds
	if before < DARK_SECONDS and _dark_seconds >= DARK_SECONDS:
		events.append(DARK_EVENT)


func _check_still(moment: StreamMoment, seconds: float, events: Array[String]) -> void:
	if moment.is_moving():
		still_seconds = 0.0
		return
	still_seconds += seconds
	if still_seconds >= STILL_SECONDS:
		events.append(STILL_EVENT)
		still_seconds = 0.0

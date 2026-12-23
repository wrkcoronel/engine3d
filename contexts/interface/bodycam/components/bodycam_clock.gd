class_name BodycamClock
extends RefCounted

const RECORDING_DATE := "15/12/2026"
const START_SECONDS_OF_DAY := 3 * 3600 + 12 * 60
const SECONDS_PER_DAY := 86400


static func elapsed_text(seconds: float) -> String:
	var whole := maxi(floori(seconds), 0)
	var hours := floori(whole / 3600.0)
	var minutes := floori(posmod(whole, 3600) / 60.0)
	var leftover_seconds := posmod(whole, 60)
	return "%02d:%02d:%02d" % [hours, minutes, leftover_seconds]


static func wall_clock_text(seconds: float) -> String:
	var time_of_day := posmod(START_SECONDS_OF_DAY + floori(seconds), SECONDS_PER_DAY)
	return RECORDING_DATE + "  " + elapsed_text(time_of_day)


static func rec_dot_visible(seconds: float) -> bool:
	return posmod(floori(seconds), 2) == 0

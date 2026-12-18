class_name ValClock3D
extends Node

signal day_changed(day: int)
signal time_changed(day: int, minutes: int)

@export var day_length_seconds := 1200.0
var elapsed_days := 0.25
var day: int:
	get: return int(floor(elapsed_days)) + 1
var minutes: int:
	get: return floori(fposmod(elapsed_days, 1.0) * 1440.0)

func _process(delta: float) -> void:
	var previous_day := day
	var previous_minute := minutes
	elapsed_days += delta / maxf(1.0, day_length_seconds)
	if previous_day != day:
		day_changed.emit(day)
	if previous_day != day or previous_minute != minutes:
		time_changed.emit(day, minutes)

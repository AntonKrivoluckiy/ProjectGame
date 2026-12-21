extends Node

## 1 игровой час = 60 секунд реального времени при speed = 1
const SECONDS_PER_GAME_HOUR := 60.0
const HOURS_PER_DAY := 24

var day: int = 1
var hour: int = 6          # старт, например, утром
var minute: float = 0.0    # 0…60 внутри часа

## 0 = пауза, 1 / 2 / 4 / 10
var speed: float = 1.0

signal time_changed(day: int, hour: int, minute: int)
signal hour_changed(day: int, hour: int)
signal day_changed(day: int)
signal speed_changed(speed: float)

func _process(delta: float) -> void:
	if speed <= 0.0:
		return
	
	var game_delta := delta * speed
	# сколько игровых минут прошло: 60 реальных сек = 60 игровых минут = 1 час
	# 1 реальная сек при x1 → 1 игровая минута
	minute += game_delta
	
	var hours_advanced := 0
	while minute >= 60.0:
		minute -= 60.0
		hour += 1
		hours_advanced += 1
		if hour >= HOURS_PER_DAY:
			hour = 0
			day += 1
			day_changed.emit(day)
		hour_changed.emit(day, hour)
	
	if hours_advanced > 0 or game_delta > 0.0:
		time_changed.emit(day, hour, int(minute))

func set_speed(new_speed: float) -> void:
	speed = maxf(new_speed, 0.0)
	speed_changed.emit(speed)

func toggle_pause() -> void:
	if speed > 0.0:
		set_speed(0.0)
	else:
		set_speed(1.0)

func get_time_string() -> String:
	var datetime = get_phase()
	return "Day %d  %02d:%02d datetime %s" % [day, hour, int(minute), datetime]

## для фермы/голода позже: утро / день / вечер / ночь
func get_phase() -> String:
	if hour >= 5 and hour < 11:
		return "morning"
	if hour >= 11 and hour < 17:
		return "day"
	if hour >= 17 and hour < 22:
		return "evening"
	return "night"

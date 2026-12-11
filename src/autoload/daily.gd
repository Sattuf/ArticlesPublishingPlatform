extends Node
## Daily reward: a 7-day calendar of free rescue charges.
## المكافأة اليومية: تقويم 7 أيام. إذا فات يوم ترجع السلسلة لليوم الأول.

signal claimed(day: int, charges: int)

const REWARDS := [1, 1, 2, 1, 2, 2, 4]


## Today's local date as "YYYY-MM-DD". Tests can override it.
var today_override := ""


func today() -> String:
	return today_override if today_override != "" else Time.get_date_string_from_system()


static func _days(date: String) -> int:
	var unix := Time.get_unix_time_from_datetime_string(date + "T12:00:00")
	return int(floor(unix / 86400.0))


func can_claim() -> bool:
	return str(SaveData.data.daily.last_claim) != today()


## Which day (1..7) the next claim would be.
func next_day() -> int:
	var last := str(SaveData.data.daily.last_claim)
	var streak := int(SaveData.data.daily.streak)
	if last != "" and _days(today()) - _days(last) == 1:
		return streak % 7 + 1
	if last == today():
		return streak
	return 1


func claim() -> int:
	if not can_claim():
		return 0
	var day := next_day()
	var reward: int = REWARDS[day - 1]
	SaveData.data.daily.streak = day
	SaveData.data.daily.last_claim = today()
	SaveData.charges += reward
	SaveData.save_game()
	claimed.emit(day, reward)
	return reward

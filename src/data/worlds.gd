class_name Worlds
extends RefCounted
## قائمة العوالم بالترتيب. العالم التالي يُفتح عند الحصول على نجمة في المرحلة العاشرة من العالم الذي قبله.

static var _list: Array[WorldDef] = []

## عوالم قادمة: تظهر في الخريطة مقفلة بعنوان "قريباً" حتى نضيفها.
const COMING_SOON := [
	{"title": "الجبال الثلجية", "subtitle": "رياح تدفعك جانباً", "color": "#9fc4e0"},
	{"title": "وديان الصحراء", "subtitle": "خفافيش تطير بين القمم", "color": "#e0a96d"},
]


static func all() -> Array[WorldDef]:
	if _list.is_empty():
		_list.append(ForestWorld.new())
	return _list


static func get_world(i: int) -> WorldDef:
	return all()[clampi(i, 0, all().size() - 1)]


static func is_unlocked(i: int) -> bool:
	if i <= 0:
		return true
	return SaveData.star(get_world(i - 1).id, 9) > 0


static func level_unlocked(world: WorldDef, level: int) -> bool:
	return level == 0 or SaveData.star(world.id, level - 1) > 0


static func max_stars() -> int:
	return all().size() * 30

class_name Skins
extends RefCounted
## ألوان الجناحين والخوذة. كل لون يُفتح عند جمع عدد من النجوم. name = مفتاح الترجمة.


static func list() -> Array[Dictionary]:
	return [
		{"name": "SKIN_1", "body": Color("#e8693a"), "wing": Color("#ffc078"), "need": 0},
		{"name": "SKIN_2", "body": Color("#2f8fe0"), "wing": Color("#a5dcff"), "need": 3},
		{"name": "SKIN_3", "body": Color("#1fa868"), "wing": Color("#a8f0c6"), "need": 7},
		{"name": "SKIN_4", "body": Color("#e2507f"), "wing": Color("#ffc2d6"), "need": 12},
		{"name": "SKIN_5", "body": Color("#e0a400"), "wing": Color("#fff1a8"), "need": 19},
		{"name": "SKIN_6", "body": Color("#cc3326"), "wing": Color("#ffd166"), "need": 26},
		{"name": "SKIN_7", "body": Color("#5fb8d8"), "wing": Color("#e6f8ff"), "need": 38},
		{"name": "SKIN_8", "body": Color("#e08a2e"), "wing": Color("#ffe3a3"), "need": 55},
		{"name": "SKIN_9", "body": Color("#3a3f8f"), "wing": Color("#b9a8ff"), "need": 75},
	]


static func get_skin(i: int) -> Dictionary:
	var l := list()
	return l[clampi(i, 0, l.size() - 1)]


## الألوان التي فُتحت للتو بين عددين من النجوم.
static func newly_unlocked(before: int, after: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in list():
		if s.need > before and s.need <= after:
			out.append(s)
	return out

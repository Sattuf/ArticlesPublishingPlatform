class_name Skins
extends RefCounted
## ألوان الجناحين والخوذة. كل لون يُفتح عند جمع عدد من النجوم (مثل النموذج).


static func list() -> Array[Dictionary]:
	return [
		{"name": "ريش الغابة", "body": Color("#e8693a"), "wing": Color("#ffc078"), "need": 0},
		{"name": "الأزرق", "body": Color("#2f8fe0"), "wing": Color("#a5dcff"), "need": 3},
		{"name": "الزمرّدي", "body": Color("#1fa868"), "wing": Color("#a8f0c6"), "need": 7},
		{"name": "الوردي", "body": Color("#e2507f"), "wing": Color("#ffc2d6"), "need": 12},
		{"name": "العنقاء الذهبية", "body": Color("#e0a400"), "wing": Color("#fff1a8"), "need": 19},
		{"name": "جناح النار", "body": Color("#cc3326"), "wing": Color("#ffd166"), "need": 26},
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

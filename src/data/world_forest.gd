class_name ForestWorld
extends WorldDef
## العالم الأول: الغابة، من الصباح إلى الليل (كما في النموذج تماماً).


func _init() -> void:
	id = "forest"
	title = "الغابة"
	subtitle = "من الصباح إلى الليل"
	accent = Color("#3d7a46")
	level_names = PackedStringArray([
		"قرية النهر", "قرية الطاحونة", "قرية الصنوبر", "قرية اليراعات", "قرية الضباب",
		"قرية الشلال", "قرية القمم", "القرية المسحورة", "قرية العاصفة", "قرية القمر",
	])
	for c in ["#9fd8ef", "#8bcfe9", "#7cc3e2", "#e9d6ab", "#f0bd8f",
			"#e7a07e", "#c97d76", "#6e5a80", "#33406a", "#141d3d"]:
		sky_colors.append(Color(c))

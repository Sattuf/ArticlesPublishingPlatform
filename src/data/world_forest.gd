class_name ForestWorld
extends WorldDef
## العالم الأول: الغابة، من الصباح إلى الليل (كما في النموذج).


func _init() -> void:
	id = "forest"
	key = "FOREST"
	order = 0
	accent = Color("#3d7a46")
	hazard_key = "HAZARD_FOREST"
	for c in ["#9fd8ef", "#8bcfe9", "#7cc3e2", "#e9d6ab", "#f0bd8f",
			"#e7a07e", "#c97d76", "#6e5a80", "#33406a", "#141d3d"]:
		sky_colors.append(Color(c))


func terrain() -> Dictionary:
	return {
		"tall": [
			Terrain.spec(Terrain.pine(trunk), 0.65, Vector2(14, 30), Vector2(2.6, 5.0), Terrain.Hit.CONE),
			Terrain.spec(Terrain.round_tree(trunk), 0.35, Vector2(11, 19), Vector2(3.4, 5.4), Terrain.Hit.ROUND),
		],
		"decor": [
			Terrain.spec(Terrain.bush(), 0.67, Vector2(0.9, 2.0), Vector2(0.9, 1.4), Terrain.Hit.NONE, "foliage", false),
			Terrain.spec(Terrain.rock(rock), 0.33, Vector2(0.6, 1.8), Vector2(1.0, 1.6), Terrain.Hit.NONE, "none", false),
		],
	}

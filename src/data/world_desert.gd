class_name DesertWorld
extends WorldDef
## العالم الثالث: وديان الصحراء. هضاب وأعمدة صخرية، وخفافيش تنقضّ عليك في المنطقة الوسطى.


func _init() -> void:
	id = "desert"
	key = "DESERT"
	order = 2
	accent = Color("#c9783a")
	hazard_key = "HAZARD_DESERT"
	hit_key = "POP_ROCK"
	for c in ["#f6e3b4", "#f3d9a0", "#f0cd8c", "#f2bf7c", "#f0a46c",
			"#e2845e", "#b9636a", "#6d4a74", "#352f5c", "#16173a"]:
		sky_colors.append(Color(c))
	ground_day = Color("#e0b57a")
	ground_day_b = Color("#d3a066")
	ground_night = Color("#6e5470")
	ground_night_b = Color("#5d4762")
	clearing = Color("#c99a62")
	trunk = Color("#6b4a2f")
	foliage_hsl_min = Vector3(0.12, 0.35, 0.55)
	foliage_hsl_max = Vector3(0.15, 0.5, 0.68)
	rock_hsl_min = Vector3(0.03, 0.45, 0.48)
	rock_hsl_max = Vector3(0.07, 0.6, 0.6)
	rock = Color("#b0714a")
	sway = 0.3
	village_style = "adobe"
	monster_body = Color("#8a5a32")
	monster_belly = Color("#c99a62")
	monster_eye = Color("#ff5a3c")
	dust = Color("#d8b07a")


func configure_level(L: LevelDef) -> void:
	L.bats = 3 + L.index / 2 + (3 if L.is_gate else 0)


func terrain() -> Dictionary:
	return {
		"tall": [
			Terrain.spec(Terrain.mesa(), 0.45, Vector2(10, 26), Vector2(4.0, 7.0), Terrain.Hit.COLUMN, "rock"),
			Terrain.spec(Terrain.spire(), 0.55, Vector2(14, 29), Vector2(1.6, 2.6), Terrain.Hit.COLUMN, "rock"),
		],
		"decor": [
			Terrain.spec(Terrain.cactus(), 0.5, Vector2(1.6, 3.4), Vector2(0.6, 0.8), Terrain.Hit.NONE, "none", false),
			Terrain.spec(Terrain.dry_grass(), 0.5, Vector2(0.6, 1.1), Vector2(0.8, 1.2), Terrain.Hit.NONE, "foliage", false),
		],
	}


func make_hazard(L: LevelDef) -> Node3D:
	return BatSwarm.new(L)

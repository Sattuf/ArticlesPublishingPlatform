class_name SnowWorld
extends WorldDef
## العالم الثاني: الجبال الثلجية. صنوبر مكسوّ بالثلج، وهبّات رياح تدفعك جانباً.


func _init() -> void:
	id = "snow"
	key = "SNOW"
	order = 1
	accent = Color("#4f8fc0")
	hazard_key = "HAZARD_SNOW"
	for c in ["#cfe8f7", "#bfe0f5", "#b3d6f0", "#d7dcef", "#e8d4e0",
			"#d9b9cf", "#a99ac4", "#5d6a9c", "#2c3f6e", "#0f1a38"]:
		sky_colors.append(Color(c))
	ground_day = Color("#e9f1f7")
	ground_day_b = Color("#d4e2ee")
	ground_night = Color("#8a9cc0")
	ground_night_b = Color("#7486ad")
	clearing = Color("#c9b99a")
	trunk = Color("#4a3426")
	foliage_hsl_min = Vector3(0.38, 0.28, 0.16)
	foliage_hsl_max = Vector3(0.46, 0.42, 0.26)
	rock_hsl_min = Vector3(0.58, 0.06, 0.42)
	rock_hsl_max = Vector3(0.62, 0.12, 0.55)
	rock = Color("#7d8794")
	snow = 0.85
	sway = 0.5
	village_style = "snow"
	monster_body = Color("#dfe8f0")
	monster_belly = Color("#a9bfd4")
	monster_eye = Color("#5fe3ff")
	dust = Color("#ffffff")


func configure_level(L: LevelDef) -> void:
	L.wind = 6.0 + L.index * 0.8 + (3.0 if L.is_gate else 0.0)


func terrain() -> Dictionary:
	return {
		"tall": [
			Terrain.spec(Terrain.pine(trunk, 4), 0.8, Vector2(16, 32), Vector2(2.4, 4.6), Terrain.Hit.CONE),
			Terrain.spec(Terrain.birch(), 0.2, Vector2(10, 16), Vector2(2.4, 3.6), Terrain.Hit.ROUND),
		],
		"decor": [
			Terrain.spec(Terrain.boulder(rock), 0.55, Vector2(1.0, 3.2), Vector2(0.9, 1.4), Terrain.Hit.NONE, "rock", false),
			Terrain.spec(Terrain.bush(), 0.45, Vector2(0.7, 1.4), Vector2(0.9, 1.3), Terrain.Hit.NONE, "foliage", false),
		],
	}


func make_hazard(L: LevelDef) -> Node3D:
	return WindHazard.new(L)

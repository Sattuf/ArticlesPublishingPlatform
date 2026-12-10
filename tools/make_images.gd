extends SceneTree
## أداة صغيرة: تحوّل الأيقونة (SVG) إلى صور PNG بالمقاسات التي يحتاجها أندرويد وشاشة البداية.
## التشغيل: godot --headless -s tools/make_images.gd

func _init() -> void:
	var svg := FileAccess.get_file_as_string("res://icon.svg")
	_png(svg, 1.0, "res://assets/icon_512.png")
	_png(svg, 192.0 / 512.0, "res://assets/icon_192.png")
	# شاشة البداية: الأيقونة في الوسط على خلفية خضراء داكنة (لون الخلفية من project.godot)
	var img := Image.new()
	img.load_svg_from_string(svg, 0.7)
	img.save_png(ProjectSettings.globalize_path("res://assets/splash.png"))
	print("done")
	quit()

func _png(svg: String, scale: float, path: String) -> void:
	var img := Image.new()
	img.load_svg_from_string(svg, scale)
	img.save_png(ProjectSettings.globalize_path(path))

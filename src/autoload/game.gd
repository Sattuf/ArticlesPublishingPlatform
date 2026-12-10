extends Node
## إعدادات عامة يحتاجها كل جزء: الخط العربي، الثيم (شكل الأزرار واللوحات)، الجودة، والاهتزاز.

signal settings_changed

## مستويات جودة الرسوم. "متوسطة" هي الافتراضية وتناسب أغلب الجوالات المتوسطة.
const QUALITY := [
	{"name": "منخفضة", "scale": 0.7, "msaa": Viewport.MSAA_DISABLED, "shadows": false, "glow": false,
		"trees": 300, "bushes": 80, "halos": false, "particles": 0.4},
	{"name": "متوسطة", "scale": 0.85, "msaa": Viewport.MSAA_DISABLED, "shadows": true, "glow": true,
		"trees": 440, "bushes": 150, "halos": true, "particles": 0.7},
	{"name": "عالية", "scale": 1.0, "msaa": Viewport.MSAA_2X, "shadows": true, "glow": true,
		"trees": 560, "bushes": 220, "halos": true, "particles": 1.0},
]

var font: FontVariation
var font_bold: FontVariation
var theme: Theme


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var base: FontFile = load("res://assets/fonts/BalooBhaijaan2.ttf")
	font = _weight(base, 600)
	font_bold = _weight(base, 800)
	theme = _make_theme()
	get_tree().root.theme = theme
	apply_settings()


func _weight(base: FontFile, w: int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return fv


func quality() -> Dictionary:
	return QUALITY[clampi(int(SaveData.setting("quality")), 0, QUALITY.size() - 1)]


func apply_settings() -> void:
	var q := quality()
	var vp := get_viewport()
	vp.scaling_3d_scale = q.scale
	vp.msaa_3d = q.msaa
	Sfx.set_enabled(bool(SaveData.setting("sound")), bool(SaveData.setting("music")))
	settings_changed.emit()


## اهتزاز قصير (على الجوال فقط، وإذا كان مفعّلاً في الإعدادات).
func vibrate(ms: int, amplitude := 0.6) -> void:
	if bool(SaveData.setting("vibration")) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amplitude)


# ---------- الثيم: ألوان وأشكال واجهة اللعبة (مأخوذة من النموذج) ----------

func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 28
	t.set_color("font_color", "Label", UiKit.INK)

	t.set_type_variation("BoldLabel", "Label")
	t.set_font("font", "BoldLabel", font_bold)

	# الزر الذهبي الأساسي
	t.set_font("font", "Button", font_bold)
	t.set_font_size("font_size", "Button", 32)
	t.set_stylebox("normal", "Button", UiKit.box(UiKit.GOLD, 30, 0, UiKit.LINE, 18))
	t.set_stylebox("hover", "Button", UiKit.box(UiKit.GOLD.lightened(0.1), 30, 0, UiKit.LINE, 18))
	t.set_stylebox("pressed", "Button", UiKit.box(UiKit.GOLD.darkened(0.15), 30, 0, UiKit.LINE, 18))
	t.set_stylebox("disabled", "Button", UiKit.box(UiKit.GOLD.darkened(0.5), 30, 0, UiKit.LINE, 18))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", UiKit.DARK)

	# الزر الشفاف ذو الإطار
	t.set_type_variation("GhostButton", "Button")
	t.set_stylebox("normal", "GhostButton", UiKit.box(Color(0, 0, 0, 0), 30, 3, UiKit.LINE, 18))
	t.set_stylebox("hover", "GhostButton", UiKit.box(Color(1, 1, 1, 0.06), 30, 3, UiKit.LINE, 18))
	t.set_stylebox("pressed", "GhostButton", UiKit.box(Color(1, 1, 1, 0.12), 30, 3, UiKit.LINE, 18))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "GhostButton", UiKit.INK)

	# زر داخل لوحة صغيرة في الشريط العلوي
	t.set_type_variation("PillButton", "Button")
	for s in ["normal", "hover", "pressed"]:
		t.set_stylebox(s, "PillButton", UiKit.box(UiKit.PANEL if s == "normal" else UiKit.PANEL.lightened(0.1), 24, 2, UiKit.LINE, 6))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "PillButton", UiKit.INK)

	t.set_stylebox("panel", "PanelContainer", UiKit.box(UiKit.PANEL, 44, 2, UiKit.LINE, 32))

	t.set_stylebox("background", "ProgressBar", UiKit.box(Color(1, 1, 1, 0.12), 10))
	t.set_stylebox("fill", "ProgressBar", UiKit.box(UiKit.GOLD, 10))

	t.set_color("font_color", "CheckButton", UiKit.INK)
	t.set_color("font_hover_color", "CheckButton", UiKit.INK)
	t.set_color("font_pressed_color", "CheckButton", UiKit.INK)
	t.set_color("font_hover_pressed_color", "CheckButton", UiKit.INK)
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())

	var bar := UiKit.box(Color(1, 1, 1, 0.25), 6)
	t.set_stylebox("grabber", "VScrollBar", bar)
	t.set_stylebox("grabber_highlight", "VScrollBar", bar)
	t.set_stylebox("grabber_pressed", "VScrollBar", bar)
	t.set_stylebox("scroll", "VScrollBar", UiKit.box(Color(0, 0, 0, 0), 6))
	return t

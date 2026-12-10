class_name Mats
extends RefCounted
## المواد المشتركة. نصنع كل مادة مرة واحدة ونعيد استعمالها (أسرع وأقل ذاكرة).

static var _cache := {}


static func _shader(path: String) -> Shader:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


## مادة الألوان من الرؤوس (الطائر، الوحوش، القرية).
static func vc(double_sided := false) -> ShaderMaterial:
	var key := "vc2" if double_sided else "vc"
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		if double_sided:
			var s := Shader.new()
			s.code = _shader("res://shaders/vc.gdshader").code.replace("cull_back", "cull_disabled")
			m.shader = s
		else:
			m.shader = _shader("res://shaders/vc.gdshader")
		_cache[key] = m
	return _cache[key]


## نسخة مستقلة من مادة الألوان (لما نريد تغيير توهّجها وحدها، مثل نوافذ القرية ليلاً).
static func vc_unique() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("res://shaders/vc.gdshader")
	return m


static func forest() -> ShaderMaterial:
	if not _cache.has("forest"):
		var m := ShaderMaterial.new()
		m.shader = _shader("res://shaders/forest.gdshader")
		_cache["forest"] = m
	return _cache["forest"]


static func shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(path)
	return m


## صورة توهّج دائرية (أبيض في الوسط يتلاشى للأطراف).
static func glow_texture() -> Texture2D:
	if not _cache.has("glow_tex"):
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.3, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_cache["glow_tex"] = t
	return _cache["glow_tex"]


## مادة توهّج تواجه الكاميرا دائماً (هالة الكرات، الشرارات).
static func glow(color: Color, fog := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = glow_texture()
	m.albedo_color = color
	m.disable_fog = not fog
	m.disable_receive_shadows = true
	return m


## مادة جسيمات (Particles): مثل glow لكن تأخذ لونها من الجسيم نفسه.
static func particle() -> StandardMaterial3D:
	if not _cache.has("particle"):
		var m := glow(Color.WHITE)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		_cache["particle"] = m
	return _cache["particle"]


## نظام جسيمات بسيط (شرارات) يمكن تشغيله دفعة واحدة.
static func burst(amount: int, color: Color, size := 0.5, speed := 6.0, life := 0.6) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = maxi(4, amount)
	p.lifetime = life
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -3, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = particle()
	p.mesh = q
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p

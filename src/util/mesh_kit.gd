class_name MeshKit
extends RefCounted
## يجمع أشكالاً بسيطة (كرات، أسطوانات، صناديق) في مجسّم واحد ملوّن.
## لماذا؟ كل مجسّم منفصل = أمر رسم منفصل لكرت الشاشة. دمجها يجعل اللعبة أسرع بكثير على الجوال.
## flat = true يعطي الشكل "متعدد الأوجه" (Low-poly) لأن كل وجه يأخذ لوناً واحداً للإضاءة.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()


## يضيف شكلاً جاهزاً (SphereMesh, BoxMesh...) بموضع ودوران وتكبير ولون.
func add(mesh: Mesh, xf: Transform3D, color: Color, flat := true) -> MeshKit:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(v.size())
		for i in v.size():
			idx[i] = i
	var nb := xf.basis.inverse().transposed()
	var mirror := xf.basis.determinant() < 0.0
	for t in range(0, idx.size(), 3):
		var i0 := idx[t]
		var i1 := idx[t + 2] if mirror else idx[t + 1]
		var i2 := idx[t + 1] if mirror else idx[t + 2]
		var a := xf * v[i0]
		var b := xf * v[i1]
		var c := xf * v[i2]
		var na := (nb * nn[i0]).normalized()
		var nb1 := (nb * nn[i1]).normalized()
		var nc := (nb * nn[i2]).normalized()
		if flat:
			var fn := (b - a).cross(c - a)
			if fn.length_squared() < 1e-12:
				continue
			fn = fn.normalized()
			if fn.dot(na + nb1 + nc) < 0.0:
				fn = -fn
			na = fn
			nb1 = fn
			nc = fn
		_v.append_array([a, b, c])
		_n.append_array([na, nb1, nc])
		_c.append_array([color, color, color])
	return self


## يضيف مثلثاً واحداً. ترتيب Godot للوجه الأمامي: باتجاه عقارب الساعة.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> MeshKit:
	var fn := (c - a).cross(b - a).normalized()
	_v.append_array([a, b, c])
	_n.append_array([fn, fn, fn])
	_c.append_array([color, color, color])
	return self


## يضيف مضلّعاً مسطّحاً (مثل شكل الجناح) في المستوى الأفقي XZ على ارتفاع y.
func polygon(points: PackedVector2Array, y: float, color: Color) -> MeshKit:
	var ids := Geometry2D.triangulate_polygon(points)
	for t in range(0, ids.size(), 3):
		var a := points[ids[t]]
		var b := points[ids[t + 1]]
		var c := points[ids[t + 2]]
		tri(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), color)
	return self


func is_empty() -> bool:
	return _v.is_empty()


func commit(material: Material = null) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if material:
		m.surface_set_material(0, material)
	return m


# ---------- اختصارات لصنع الأشكال ----------

static func sphere(r: float, seg := 8, rings := 5) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = rings
	return s


static func cyl(top: float, bottom: float, h: float, seg := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func prism(size: Vector3) -> PrismMesh:
	var p := PrismMesh.new()
	p.size = size
	return p


static func xf(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), pos)

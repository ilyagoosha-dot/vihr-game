extends Node3D
## Лесная трасса: кольцевая деревянная дорога, декор, предметы.

const HW := 7.5
const STEP := 2.0
const THEMES := [
	{"ground": Color("5ac83a"), "fog": Color("cfe8ff"), "sky_top": Color("3a8ae8"), "sky_hor": Color("bfe6ff"), "sun": Color("fff4e0"), "energy": 1.25, "night": false},
	{"ground": Color("7ab83a"), "fog": Color("ffd8b0"), "sky_top": Color("ff7a4a"), "sky_hor": Color("ffd8a0"), "sun": Color("ffd0a0"), "energy": 1.15, "night": false},
	{"ground": Color("2ab86a"), "fog": Color("c8f8ee"), "sky_top": Color("1aa8a0"), "sky_hor": Color("c8fff0"), "sun": Color("f0fff8"), "energy": 1.2, "night": false},
	{"ground": Color("1a5a3a"), "fog": Color("2a2050"), "sky_top": Color("0a0a2a"), "sky_hor": Color("3a2a6a"), "sun": Color("a0a8ff"), "energy": 0.55, "night": true},
]

var pts: PackedVector3Array = PackedVector3Array()
var tans: PackedVector3Array = PackedVector3Array()
var rights: PackedVector3Array = PackedVector3Array()
var curv: PackedFloat32Array = PackedFloat32Array()
var count: int = 0
var length: float = 0.0
var theme: Dictionary = {}
var items: Array = []     # {type, s, lane, h, node, got}
var ramps: Array = []     # s
var pads: Array = []      # {s, lane, len}
var rng := RandomNumberGenerator.new()
var _mm: Dictionary = {}

func build(seed: int, theme_i: int) -> void:
	for c in get_children():
		c.queue_free()
	items.clear(); ramps.clear(); pads.clear(); _mm.clear()
	theme = THEMES[theme_i]
	rng.seed = seed
	_make_path()
	_make_road()
	_make_items()
	_make_decor()
	_flush_multimesh()

func _make_path() -> void:
	var a0 := rng.randf() * TAU
	var a1 := rng.randf() * TAU
	var a2 := rng.randf() * TAU
	var raw: Array = []
	for i in 1600:
		var a := float(i) / 1600.0 * TAU
		var r := 230.0 + 50.0 * sin(2.0 * a + a0) + 28.0 * sin(3.0 * a + a1) + 12.0 * sin(5.0 * a + a2)
		raw.append(Vector3(cos(a) * r, 0, sin(a) * r * 0.72))
	var cum: Array = [0.0]
	for i in range(1, raw.size() + 1):
		cum.append(cum[i - 1] + (raw[i % raw.size()] - raw[i - 1]).length())
	var L: float = cum[cum.size() - 1]
	count = int(round(L / STEP))
	length = count * STEP
	pts.resize(count); tans.resize(count); rights.resize(count); curv.resize(count)
	var j := 0
	for k in count:
		var s := k * L / count
		while cum[j + 1] < s:
			j += 1
		var f: float = (s - cum[j]) / (cum[j + 1] - cum[j])
		pts[k] = (raw[j] as Vector3).lerp(raw[(j + 1) % raw.size()], f)
	for k in count:
		var t := (pts[(k + 1) % count] - pts[(k - 1 + count) % count]).normalized()
		tans[k] = t
		rights[k] = t.cross(Vector3.UP).normalized()
	for k in count:
		var t1 := tans[k]
		var t2 := tans[(k + 4) % count]
		curv[k] = (t1.x * t2.z - t1.z * t2.x) / (4.0 * STEP)

func sample(s: float) -> Dictionary:
	s = fposmod(s, length)
	var f := s / STEP
	var i := int(f) % count
	var k := f - floor(f)
	var i2 := (i + 1) % count
	return {"pos": pts[i].lerp(pts[i2], k), "tan": tans[i].lerp(tans[i2], k).normalized(), "right": rights[i].lerp(rights[i2], k).normalized(), "curv": curv[i]}

func world_pos(s: float, lane: float, alt: float) -> Vector3:
	var d := sample(s)
	return d["pos"] + d["right"] * lane * HW + Vector3(0, 0.08 + alt, 0)

func basis_at(s: float) -> Basis:
	var d := sample(s)
	var fwd: Vector3 = d["tan"]
	return Basis.looking_at(fwd, Vector3.UP)

func ramp_height(s: float) -> float:
	s = fposmod(s, length)
	for r in ramps:
		var d: float = s - r
		if d >= 0.0 and d < 7.0:
			return d / 7.0 * 1.3
	return 0.0

func in_range(s: float, a: float, l: float) -> bool:
	return fposmod(s - a, length) < l

# ---------- геометрия ----------
func _vmat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n := (b - a).cross(d - a).normalized()
	if n.y < 0:
		n = -n
	for v in [a, c, b, a, d, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)

func _make_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := [Color("d8955a"), Color("c4824a"), Color("b87842")]
	var y := 0.06
	for i in count:
		var i2 := (i + 1) % count
		var a := pts[i]; var b := pts[i2]; var na := rights[i]; var nb := rights[i2]
		var col: Color = (wood[i % 3] as Color).darkened(0.06 * (sin(i * 12.9) * 0.5 + 0.5))
		var P := func(p: Vector3, n: Vector3, w: float, h: float) -> Vector3: return Vector3(p.x + n.x * w, h, p.z + n.z * w)
		if i < 2:
			for q in 8:
				var w0 := -HW + q * HW / 4.0
				var w1 := w0 + HW / 4.0
				_quad(st, P.call(a, na, w0, y), P.call(a, na, w1, y), P.call(b, nb, w1, y), P.call(b, nb, w0, y), Color.WHITE if (q + i) % 2 == 0 else Color("1a1a1a"))
		else:
			_quad(st, P.call(a, na, -HW, y), P.call(a, na, HW, y), P.call(b, nb, HW, y), P.call(b, nb, -HW, y), col)
			# щель между досками
			var gap := col.darkened(0.35)
			var a2: Vector3 = a.lerp(b, 0.08)
			_quad(st, P.call(a, na, -HW, y + 0.004), P.call(a, na, HW, y + 0.004), P.call(a2, na, HW, y + 0.004), P.call(a2, na, -HW, y + 0.004), gap)
		var rc := Color.WHITE if (i / 2) % 2 == 0 else Color("e8282e")
		for sd in [-1.0, 1.0]:
			_quad(st, P.call(a, na, sd * HW, y + 0.01), P.call(a, na, sd * (HW + 1.1), y + 0.01), P.call(b, nb, sd * (HW + 1.1), y + 0.01), P.call(b, nb, sd * HW, y + 0.01), rc)
	# трамплины и ускорители добавятся позже в тот же меш
	_road_st = st

var _road_st: SurfaceTool

func _finish_road() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _road_st.commit()
	mi.material_override = _vmat()
	add_child(mi)
	# земля
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2400, 2400)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = theme["ground"]
	gm.roughness = 1.0
	g.material_override = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)

func _make_items() -> void:
	var st := _road_st
	var lanes := [-0.55, 0.0, 0.55]
	var k := 60
	while k < count - 40:
		var r := rng.randf()
		var lane: float = lanes[rng.randi() % 3]
		var s := k * STEP
		var straight: bool = absf(curv[k]) < 0.009
		if r < 0.16 and straight:
			ramps.append(s)
			for q in 7:
				var a := sample(s + q); var b := sample(s + q + 1)
				var ha := q / 7.0 * 1.3 + 0.07; var hb := (q + 1) / 7.0 * 1.3 + 0.07
				var P := func(o: Dictionary, w: float, h: float) -> Vector3: return Vector3(o["pos"].x + o["right"].x * w, h, o["pos"].z + o["right"].z * w)
				_quad(st, P.call(a, -HW * 0.95, ha), P.call(a, HW * 0.95, ha), P.call(b, HW * 0.95, hb), P.call(b, -HW * 0.95, hb), Color("ffcf4a") if q % 2 else Color("e89a2a"))
			for q in 5:
				items.append({"type": "coin", "s": s + 11 + q * 3, "lane": 0.0, "h": 2.4 + sin(q / 4.0 * PI) * 2.0})
			k += 20
		elif r < 0.34:
			pads.append({"s": s, "lane": lane, "len": 10.0})
			for q in 10:
				var a := sample(s + q); var b := sample(s + q + 1)
				var w := lane * HW; var hw := HW * 0.24
				var P := func(o: Dictionary, dw: float) -> Vector3: return Vector3(o["pos"].x + o["right"].x * (w + dw), 0.1, o["pos"].z + o["right"].z * (w + dw))
				_quad(st, P.call(a, -hw), P.call(a, hw), P.call(b, hw), P.call(b, -hw), Color("ffe14a") if q % 2 else Color("ff9a1a"))
		elif r < 0.6:
			for q in 6:
				items.append({"type": "coin", "s": s + q * 4, "lane": lane, "h": 0.0})
		elif r < 0.75:
			items.append({"type": "bolt", "s": s, "lane": lane, "h": 0.0})
		else:
			items.append({"type": "rock", "s": s, "lane": lane, "h": 0.0})
		k += 30 + rng.randi() % 40
	_finish_road()
	# узлы предметов
	var coin_mesh := CylinderMesh.new()
	coin_mesh.top_radius = 0.9; coin_mesh.bottom_radius = 0.9; coin_mesh.height = 0.25; coin_mesh.radial_segments = 20
	var coin_mat := StandardMaterial3D.new()
	coin_mat.albedo_color = Color("ffc820"); coin_mat.metallic = 0.85; coin_mat.roughness = 0.25
	coin_mat.emission_enabled = true; coin_mat.emission = Color("ff9a00"); coin_mat.emission_energy_multiplier = 0.35
	var bolt_mesh := SphereMesh.new()
	bolt_mesh.radius = 0.8; bolt_mesh.height = 1.6
	var bolt_mat := StandardMaterial3D.new()
	bolt_mat.albedo_color = Color("b06aff"); bolt_mat.emission_enabled = true; bolt_mat.emission = Color("8a3aff"); bolt_mat.emission_energy_multiplier = 1.2
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0; rock_mesh.height = 1.4
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("a8a098"); rock_mat.roughness = 0.9
	for it in items:
		var mi := MeshInstance3D.new()
		match it["type"]:
			"coin":
				mi.mesh = coin_mesh; mi.material_override = coin_mat
			"bolt":
				mi.mesh = bolt_mesh; mi.material_override = bolt_mat
			_:
				mi.mesh = rock_mesh; mi.material_override = rock_mat; mi.scale = Vector3(1.3, 1.0, 1.1)
		var base := world_pos(it["s"], it["lane"], it["h"])
		if it["type"] != "rock":
			base.y += 1.2
		mi.position = base
		if it["type"] == "coin":
			mi.rotation = Vector3(PI / 2, 0, 0)
		add_child(mi)
		it["node"] = mi
		it["got"] = false
		it["base_y"] = base.y

# ---------- декор (MultiMesh) ----------
func _mm_add(key: String, mesh: Mesh, color: Color, xf: Transform3D, emit: float = 0.0) -> void:
	if not _mm.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.55
		if emit > 0.0:
			m.emission_enabled = true; m.emission = color; m.emission_energy_multiplier = emit
		_mm[key] = {"mesh": mesh, "mat": m, "xf": []}
	_mm[key]["xf"].append(xf)

func _flush_multimesh() -> void:
	for key in _mm.keys():
		var e: Dictionary = _mm[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = e["mesh"]
		mm.instance_count = e["xf"].size()
		for i in e["xf"].size():
			mm.set_instance_transform(i, e["xf"][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = e["mat"]
		add_child(mmi)

func _sph(r: float, h: float = -1.0) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0 if h < 0 else h; s.radial_segments = 16; s.rings = 8
	return s

func _cyl(r0: float, r1: float, h: float, seg: int = 10) -> CylinderMesh:
	var c := CylinderMesh.new(); c.bottom_radius = r0; c.top_radius = r1; c.height = h; c.radial_segments = seg; c.rings = 1
	return c

func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = sz
	return b

func _far_from_road(p: Vector3, d: float) -> bool:
	for k in range(0, count, 6):
		if Vector2(p.x - pts[k].x, p.z - pts[k].z).length() < d:
			return false
	return true

func _make_decor() -> void:
	var M_TRUNK := _cyl(0.45, 0.3, 3.2); var M_CROWN := _sph(1.0); var M_STEM := _cyl(0.35, 0.28, 1.6)
	var M_CAP := _sph(1.0, 1.2); var M_DOT := _sph(0.2); var M_BUSH := _sph(1.0); var M_FLOWER := _sph(0.2)
	var M_POST := _box(Vector3(0.32, 1.1, 0.32)); var M_RAIL := _box(Vector3(1, 0.26, 0.3))
	var M_SIGN := _box(Vector3(3.8, 1.3, 0.15)); var M_STRIPE := _box(Vector3(0.3, 1.1, 0.06)); var M_SPOST := _box(Vector3(0.2, 1.6, 0.2))
	var M_CLIFF := _cyl(1.0, 0.85, 1.0, 14); var M_TOP := _sph(1.0, 0.5); var M_TOWER := _cyl(1.0, 1.0, 1.0, 10); var M_ROOF := _cyl(1.25, 0.0, 1.0, 10)
	var M_WATER := _box(Vector3(2.4, 1, 0.5)); var M_ROCK := _sph(1.0, 1.3)
	var night: bool = theme["night"]
	var leaf := [Color("5ad83a"), Color("3ab82a"), Color("7ae84a")]
	var fl := [Color("ff5ab0"), Color("ffd21a"), Color("b05cf0"), Color("ff7a3a")]
	# перила
	for i in range(0, count, 4):
		var i2 := (i + 4) % count
		for sd in [-1.0, 1.0]:
			var a := pts[i] + rights[i] * sd * (HW + 1.8)
			var b := pts[i2] + rights[i2] * sd * (HW + 1.8)
			_mm_add("post", M_POST, Color("8a5a2a"), Transform3D(Basis(), a + Vector3(0, 0.55, 0)))
			var d := b - a
			var bs := Basis(Vector3.UP, atan2(-d.z, d.x)) * Basis.from_scale(Vector3(d.length() + 0.1, 1, 1))
			_mm_add("rail", M_RAIL, Color("c8863f"), Transform3D(bs, (a + b) * 0.5 + Vector3(0, 1.0, 0)))
	# стартовая арка
	var p0 := pts[0]; var n0 := rights[0]
	var yaw0 := atan2(-n0.z, n0.x)
	for sd in [-1.0, 1.0]:
		_mm_add("arch_post", _box(Vector3(0.8, 7, 0.8)), Color("3a3a4a"), Transform3D(Basis(), p0 + n0 * sd * (HW + 2) + Vector3(0, 3.5, 0)))
	for q in 10:
		var w := -HW - 2 + (q + 0.5) * (2 * HW + 4) / 10.0
		_mm_add("arch_w" if q % 2 == 0 else "arch_b", _box(Vector3((2 * HW + 4) / 10.0, 1.2, 0.6)), Color.WHITE if q % 2 == 0 else Color("1a1a1a"), Transform3D(Basis(Vector3.UP, yaw0), p0 + n0 * w + Vector3(0, 7.2, 0)))
	# деревья, грибы, кусты
	for i in range(0, count, 3):
		for sd in [-1.0, 1.0]:
			if rng.randf() < 0.45:
				continue
			var r := rng.randf()
			var dist := HW + 3.0 + rng.randf() * (6.0 if r < 0.3 else 26.0)
			var p := pts[i] + rights[i] * sd * dist
			if not _far_from_road(p, HW + 2.5):
				continue
			var s := 0.8 + rng.randf() * 0.7
			if r < 0.25:
				_mm_add("bush", M_BUSH, Color("3aa82a"), Transform3D(Basis().scaled(Vector3(s, s * 0.6, s)), p + Vector3(0, 0.4 * s, 0)))
				for f in 5:
					var a := f * 1.25
					_mm_add("fl%d" % (f % 4), M_FLOWER, fl[f % 4], Transform3D(Basis().scaled(Vector3(s, s, s)), p + Vector3(cos(a) * 0.7 * s, 0.85 * s, sin(a) * 0.7 * s)), 0.3 if night else 0.0)
			elif r < 0.5:
				s = 0.8 + rng.randf() * 1.4
				_mm_add("stem", M_STEM, Color("f4ead8"), Transform3D(Basis().scaled(Vector3(s, s, s)), p + Vector3(0, 0.8 * s, 0)))
				var capc := Color("3ad8d0") if night else Color("e8282e")
				_mm_add("cap", M_CAP, capc, Transform3D(Basis().scaled(Vector3(1.25 * s, s, 1.25 * s)), p + Vector3(0, 1.7 * s, 0)), 0.8 if night else 0.0)
				for f in 6:
					var a := f * 1.05 + 0.3
					_mm_add("dot", M_DOT, Color.WHITE, Transform3D(Basis().scaled(Vector3(s, s * 0.6, s)), p + Vector3(cos(a) * 0.95 * s, 1.95 * s, sin(a) * 0.95 * s)))
			elif r < 0.82:
				_mm_add("trunk", M_TRUNK, Color("7a4a24"), Transform3D(Basis().scaled(Vector3(s, s, s)), p + Vector3(0, 1.6 * s, 0)))
				for c in [[0, 4.2, 0, 1.7], [1.1, 3.6, 0.3, 1.2], [-1.0, 3.7, -0.4, 1.25], [0.2, 5.1, 0.2, 1.15]]:
					var key := "crown%d" % (rng.randi() % 3)
					_mm_add(key, M_CROWN, leaf[int(key.right(1))], Transform3D(Basis().scaled(Vector3.ONE * c[3] * s), p + Vector3(c[0], c[1], c[2]) * s))
			else:
				_mm_add("rock", M_ROCK, Color("a8a098"), Transform3D(Basis().scaled(Vector3(1.0, 0.7, 0.8) * (1.0 + rng.randf())), p + Vector3(0, 0.3, 0)))
	# указатели на поворотах
	for i in range(0, count, 14):
		var c := curv[i]
		if absf(c) < 0.006:
			continue
		var sd := -1.0 if c > 0 else 1.0
		var p := pts[i] + rights[i] * sd * (HW + 4.0)
		var bs := Basis.looking_at(rights[i] * -sd, Vector3.UP)
		for x in [-1.6, 1.6]:
			_mm_add("spost", M_SPOST, Color("6a3c16"), Transform3D(bs, p + bs.x * x + Vector3(0, 0.8, 0)))
		_mm_add("sign", M_SIGN, Color.WHITE, Transform3D(bs, p + Vector3(0, 2.0, 0)))
		var dir := -1.0 if c > 0 else 1.0
		for q in range(-2, 3):
			var lean := Basis(bs.z, 0.6 * dir) * bs
			_mm_add("stripe", M_STRIPE, Color("e8282e"), Transform3D(lean, p + bs.x * (q * 0.72) + Vector3(0, 2.0, 0) - bs.z * 0.09))
	# скалы, замки, водопады на горизонте
	for k in 16:
		var a := k / 16.0 * TAU + rng.randf() * 0.2
		var r := 430.0 + rng.randf() * 160.0
		var cp := Vector3(cos(a) * r, -2, sin(a) * r * 0.85)
		var cr := 16.0 + rng.randf() * 14.0
		var ch := 26.0 + rng.randf() * 40.0
		_mm_add("cliff", M_CLIFF, Color("b88a6a"), Transform3D(Basis().scaled(Vector3(cr, ch, cr)), cp + Vector3(0, ch / 2.0, 0)))
		_mm_add("ctop", M_TOP, Color("5ac83a"), Transform3D(Basis().scaled(Vector3(cr * 0.95, cr * 0.3, cr * 0.95)), cp + Vector3(0, ch, 0)))
		if k % 2 == 1:
			var wa := a + PI
			_mm_add("water", M_WATER, Color("9ae8ff"), Transform3D(Basis(Vector3.UP, -wa + PI / 2).scaled(Vector3(1, ch, 1)), cp + Vector3(cos(wa) * cr * 0.98, ch / 2.0, sin(wa) * cr * 0.98)), 0.4)
		if k % 3 == 0:
			for tw in [[0, 0, 2.2, 9], [3.2, 1, 1.4, 6], [-3.0, -1.4, 1.3, 7]]:
				var b := cp + Vector3(tw[0], ch, tw[1])
				_mm_add("tower", M_TOWER, Color("f0dcc0"), Transform3D(Basis().scaled(Vector3(tw[2], tw[3], tw[2])), b + Vector3(0, tw[3] / 2.0, 0)))
				_mm_add("roof", M_ROOF, Color("9a4ad8"), Transform3D(Basis().scaled(Vector3(tw[2], tw[2] * 2.2, tw[2])), b + Vector3(0, tw[3] + tw[2] * 1.1, 0)))

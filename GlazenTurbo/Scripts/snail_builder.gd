extends RefCounted
## Строит 3D-модель улитки из примитивов. Смотрит вперёд по -Z.

const PALS := [
	{"body": Color("8a52e0"), "belly": Color("f8ecd8"), "in": Color("ffe14a"), "mid": Color("ff8a1a"), "out": Color("d8287a"), "spike": Color("ff7a1a")},
	{"body": Color("3a7ae8"), "belly": Color("e8f4ff"), "in": Color("9af0ff"), "mid": Color("2ab0e8"), "out": Color("1a4ab8"), "spike": Color("5ad0ff")},
	{"body": Color("3ab85a"), "belly": Color("f0ffe0"), "in": Color("e8ff7a"), "mid": Color("7ad83a"), "out": Color("1a8a3a"), "spike": Color("c8f05a")},
	{"body": Color("5a4ad8"), "belly": Color("ece8ff"), "in": Color("ffd0f0"), "mid": Color("a05ae8"), "out": Color("3a1aa8"), "spike": Color("c88aff")},
	{"body": Color("e85aa8"), "belly": Color("fff0f6"), "in": Color("fff0a0"), "mid": Color("ff7ab8"), "out": Color("c01a6a"), "spike": Color("ffb0d8")},
	{"body": Color("8a8a9a"), "belly": Color("f0ece4"), "in": Color("e8d8a0"), "mid": Color("c8783a"), "out": Color("7a4a2a"), "spike": Color("d8a060")},
]
const GOLD := {"body": Color("8a52e0"), "belly": Color("f8ecd8"), "in": Color("fff6a0"), "mid": Color("ffc020"), "out": Color("ff7a10"), "spike": Color("ffd84a")}

static func mat(c: Color, rough: float = 0.4, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = 0.6
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

static func sphere(parent: Node3D, pos: Vector3, scl: Vector3, c: Color, rough: float = 0.4, emit: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = mat(c, rough, emit)
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func cone(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	var l := a.distance_to(b)
	cm.height = l
	cm.bottom_radius = r0
	cm.top_radius = r1
	cm.radial_segments = 10
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(c, 0.35)
	parent.add_child(mi)
	var dir := (b - a).normalized()
	var up := Vector3.UP
	var axis := up.cross(dir)
	var basis := Basis()
	if axis.length() > 0.0001:
		basis = Basis(axis.normalized(), up.angle_to(dir))
	elif dir.y < 0:
		basis = Basis(Vector3.RIGHT, PI)
	mi.transform = Transform3D(basis, (a + b) * 0.5)
	return mi

static func build(pal_i: int, skin_i: int = 0) -> Node3D:
	var P: Dictionary = GOLD if skin_i == 2 else PALS[pal_i]
	var root := Node3D.new()
	root.name = "SnailModel"
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	# подошва и тело
	sphere(body, Vector3(0, 0.22, 0.15), Vector3(0.55, 0.22, 1.8), P["belly"], 0.6)
	sphere(body, Vector3(0, 0.38, 0.1), Vector3(0.48, 0.3, 1.6), P["body"], 0.35)
	# шея и голова
	sphere(body, Vector3(0, 0.85, -1.1), Vector3(0.42, 0.62, 0.42), P["body"], 0.35)
	sphere(body, Vector3(0, 0.75, -1.25), Vector3(0.34, 0.5, 0.3), P["belly"], 0.5)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.5, -1.25)
	body.add_child(head)
	sphere(head, Vector3.ZERO, Vector3(0.56, 0.52, 0.56), P["body"], 0.35)
	sphere(head, Vector3(0, -0.12, -0.3), Vector3(0.45, 0.36, 0.34), P["belly"], 0.5)
	# рот-улыбка
	sphere(head, Vector3(0, -0.2, -0.56), Vector3(0.32, 0.15, 0.1), Color("7a1020"), 0.5)
	sphere(head, Vector3(0, -0.25, -0.6), Vector3(0.18, 0.07, 0.06), Color("ff7a8a"), 0.5)
	sphere(head, Vector3(0, -0.12, -0.6), Vector3(0.3, 0.04, 0.06), Color("fff8f0"), 0.3)
	for sx in [-1.0, 1.0]:
		sphere(head, Vector3(sx * 0.36, -0.1, -0.42), Vector3(0.1, 0.07, 0.05), Color("ff9aa8"), 0.6)
	# глаза на стебельках
	for sx in [-1.0, 1.0]:
		var base := Vector3(sx * 0.18, 0.35, -0.05)
		var top := Vector3(sx * 0.42, 1.25, -0.15)
		cone(head, base, top, 0.09, 0.075, P["body"])
		var eye := Node3D.new()
		eye.position = top + Vector3(0, 0.2, 0)
		head.add_child(eye)
		sphere(eye, Vector3.ZERO, Vector3(0.34, 0.36, 0.34), Color.WHITE, 0.2)
		sphere(eye, Vector3(0, 0, -0.22), Vector3(0.21, 0.21, 0.13), Color("8a4a1a"), 0.3)
		sphere(eye, Vector3(0, 0, -0.32), Vector3(0.12, 0.12, 0.06), Color("0a0a0a"), 0.2)
		sphere(eye, Vector3(sx * -0.05, 0.08, -0.37), Vector3(0.05, 0.05, 0.03), Color.WHITE, 0.1, 0.6)
		sphere(eye, Vector3(0, 0.25, -0.02), Vector3(0.3, 0.09, 0.28), P["body"], 0.35)
	# панцирь-спираль
	var shell := Node3D.new()
	shell.name = "Shell"
	shell.position = Vector3(0, 1.35, 0.45)
	body.add_child(shell)
	var n := 46
	var turns := 2.5
	var pts: Array = []
	for i in n:
		var t := float(i) / float(n - 1)
		var th := -PI * 0.55 + t * turns * TAU
		var rho := 0.06 + 1.0 * pow(t, 1.15)
		var r := 0.08 + 0.5 * pow(t, 1.05)
		var p := Vector3(0, -sin(th) * rho, cos(th) * rho * 0.95)
		pts.append([p, r, t])
		var c: Color
		if t < 0.35:
			c = P["in"].lerp(P["mid"], t / 0.35)
		elif t < 0.75:
			c = P["mid"].lerp(P["out"], (t - 0.35) / 0.4 * 0.7)
		else:
			c = P["mid"].lerp(P["out"], 0.7 + (t - 0.75))
		if i % 3 == 0:
			c = c.darkened(0.12)
		sphere(shell, p, Vector3(r * 1.45, r, r), c, 0.32, 0.25 if skin_i == 2 else 0.0)
	# шипы
	var spike_len := 1.0 if skin_i == 0 else (1.35 if skin_i == 1 else 1.55)
	var cnt := 16 if skin_i == 0 else 24
	for k in cnt:
		var idx: int = int(n * 0.45 + (n * 0.55 - 1) * float(k) / float(cnt))
		var e: Array = pts[idx]
		var p: Vector3 = e[0]
		var r: float = e[1]
		var outd := Vector3(0, p.y, p.z).normalized()
		for sx in [-0.8, 0.0, 0.8]:
			if sx != 0.0 and k % 2 == 1:
				continue
			var d := (outd + Vector3(sx, 0, 0)).normalized()
			var b := p + Vector3(d.x * r * 1.3, d.y * r * 0.85, d.z * r * 0.85)
			cone(shell, b, b + d * (0.22 + 0.2 * e[2]) * spike_len, 0.09 * spike_len, 0.0, P["spike"])
	return root

extends Node3D
## Управление Глазнем: руль, турбо, трамплины, ускорители.

const SB := preload("res://Scripts/snail_builder.gd")

var track
var s: float = 0.0
var lane: float = 0.0
var speed: float = 0.0
var max_speed: float = 30.0
var turbo: float = 0.34
var turbo_t: float = 0.0
var boost_t: float = 0.0
var air: bool = false
var alt: float = 0.0
var vy: float = 0.0
var coins: int = 0
var lap: int = 0
var steer: float = 0.0
var shake: float = 0.0
var running: bool = false
var finished: bool = false
var model: Node3D
var trail: CPUParticles3D

signal picked(kind: String)

func _ready() -> void:
	model = SB.build(0, GameState.skin)
	add_child(model)
	trail = CPUParticles3D.new()
	trail.amount = 80
	trail.lifetime = 0.7
	trail.emitting = false
	trail.local_coords = false
	trail.direction = Vector3(0, 0.3, 1)
	trail.spread = 25.0
	trail.initial_velocity_min = 2.0
	trail.initial_velocity_max = 5.0
	trail.gravity = Vector3(0, 1.0, 0)
	trail.scale_amount_min = 0.25
	trail.scale_amount_max = 0.55
	var pm := SphereMesh.new()
	pm.radius = 0.5; pm.height = 1.0; pm.radial_segments = 8; pm.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.vertex_color_use_as_albedo = true
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.material = pmat
	trail.mesh = pm
	var grad := Gradient.new()
	grad.set_color(0, Color(0.8, 0.4, 1.0, 0.9))
	grad.set_color(1, Color(0.4, 1.0, 0.3, 0.0))
	trail.color_ramp = grad
	trail.position = Vector3(0, 0.6, 1.4)
	add_child(trail)

func turbo_press() -> void:
	if running and turbo >= 0.33 and turbo_t <= 0.0:
		turbo -= 0.33
		turbo_t = 2.2 * (1.0 + 0.15 * GameState.up["tur"])
		Sfx.play(220.0, 0.5, 500.0)

func step(dt: float) -> void:
	var d: Dictionary = track.sample(s)
	var mx := max_speed
	if turbo_t > 0.0:
		mx *= 1.4; turbo_t -= dt
	if boost_t > 0.0:
		mx *= 1.28; boost_t -= dt
	var input := 0.0
	if running:
		input = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	steer = lerp(steer, input, 0.18)
	var grip: float = GameState.up["grip"]
	var spd_k := clampf(speed / max_speed + 0.2, 0.0, 1.0)
	lane += steer * dt * (1.35 + 0.1 * grip) * spd_k
	lane += float(d["curv"]) * speed * dt * 1.6 * (1.0 - 0.1 * grip) * (0.3 if air else 1.0)
	var target := mx
	if finished:
		target = max_speed * 0.3
	elif not running:
		target = 0.0
	if speed < target:
		speed = min(target, speed + 12.0 * dt * (0.5 if speed > max_speed else 1.0))
	else:
		speed = max(target, speed - max_speed * 0.9 * dt)
	if not air and absf(lane) > 1.08 and speed > max_speed * 0.35:
		speed -= max_speed * (1.1 - 0.1 * grip) * dt
		shake = max(shake, 0.25)
	lane = clampf(lane, -1.9, 1.9)
	if running and not air:
		for pd in track.pads:
			if track.in_range(s, pd["s"], pd["len"]) and absf(lane - pd["lane"]) < 0.3:
				if boost_t <= 0.0:
					Sfx.play(520.0, 0.3, 500.0)
				boost_t = 1.2
				speed = max(speed, max_speed * 1.2)
		for r in track.ramps:
			if track.in_range(s, r + 6.0, 1.5) and absf(lane) < 0.96 and speed > max_speed * 0.3:
				air = true; alt = 1.3; vy = 7.0 + speed / max_speed * 5.0
				Sfx.play(330.0, 0.4, 600.0)
	if not air:
		alt = track.ramp_height(s)
	else:
		alt += vy * dt; vy -= 22.0 * dt
		if alt <= 0.0:
			alt = 0.0; air = false; shake = 0.5
			Sfx.play(140.0, 0.15, 0.0)
	for it in track.items:
		if it["got"]:
			continue
		if not track.in_range(s, it["s"] - 1.4, 2.8) or absf(lane - it["lane"]) > 0.26:
			continue
		if it["type"] == "rock":
			if air:
				continue
			if not it.get("hit", false):
				it["hit"] = true
				speed *= 0.45; shake = 1.0
				Sfx.play(120.0, 0.25, -40.0)
				get_tree().create_timer(0.8).timeout.connect(_unhit.bind(it))
			continue
		if absf(alt - float(it["h"])) > 1.6:
			continue
		it["got"] = true
		it["node"].visible = false
		if it["type"] == "coin":
			coins += 1
			Sfx.play(1200.0, 0.08, 400.0)
		else:
			turbo = min(1.0, turbo + 0.34)
			Sfx.play(700.0, 0.2, 500.0)
		picked.emit(it["type"])
	s += speed * dt
	shake *= 0.85
	trail.emitting = turbo_t > 0.0 or boost_t > 0.0
	_place()

func _place() -> void:
	var b: Basis = track.basis_at(s)
	global_transform = Transform3D(b, track.world_pos(s, lane, alt))
	model.rotation = Vector3(0, -steer * 0.3, steer * 0.08)
	var t := Time.get_ticks_msec() / 1000.0
	var k := 1.0 + sin(t * 20.0) * 0.035 * clampf(speed / max_speed, 0.0, 1.0)
	model.scale = Vector3(1.25, 1.25 * k, 1.25 / k)

func _unhit(it: Dictionary) -> void:
	it["hit"] = false

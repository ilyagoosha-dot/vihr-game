extends Node3D
## Управляет заездом: трасса, участники, отсчёт, круги, финиш.

const LAPS := 3
const TRACK_SCENE := preload("res://Tracks/ForestTrack.tscn")
const PLAYER_SCENE := preload("res://Scenes/SnailPlayer.tscn")
const AI_SCENE := preload("res://Scenes/SnailAI.tscn")
const HUD_SCENE := preload("res://UI/RaceHUD.tscn")
const COLORS := [Color("ff7a1a"), Color("2a8ae8"), Color("3ac85a"), Color("7a5ae8"), Color("ff5ab0"), Color("c8783a")]

var track
var player
var cars: Array = []
var hud
var controls
var cam
var state: String = "count"
var state_t: float = 0.0
var tick: int = 0
var paused: bool = false
var pause_menu: Control
var last_beep: int = -1

func _ready() -> void:
	var cup: Dictionary = GameState.CUPS[GameState.cup]
	var th: int = cup["theme"]
	track = TRACK_SCENE.instantiate()
	add_child(track)
	track.build(1000 + GameState.cup * 97 + GameState.track_i * 31, th)
	_setup_env(track.theme)
	player = PLAYER_SCENE.instantiate()
	player.track = track
	player.max_speed = GameState.max_speed()
	player.s = -6.0 - 5.0 * 5.0 - 4.0
	add_child(player)
	var sk: Array = cup["skill"]
	for k in 5:
		var a = AI_SCENE.instantiate()
		a.track = track
		a.pal = k + 1
		a.id = k + 1
		a.s = -6.0 - k * 5.0
		a.lane = 0.45 if k % 2 else -0.45
		a.target_lane = a.lane
		a.skill = float(sk[0]) + (float(sk[1]) - float(sk[0])) * (4 - k) / 4.0 + randf_range(-0.015, 0.015)
		add_child(a)
		cars.append(a)
	cam = $Camera3D
	cam.target = player
	cam.track = track
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	controls = preload("res://Scripts/mobile_controls.gd").new()
	add_child(controls)
	controls.turbo_pressed.connect(func(): player.turbo_press())
	controls.pause_pressed.connect(_toggle_pause)
	player.step(0.0)
	for c in cars:
		c.step(0.0, player.s, player.max_speed, false, LAPS, 0)
	cam.follow(0.0)

func _setup_env(t: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = t["sky_top"]
	sm.sky_horizon_color = t["sky_hor"]
	sm.ground_horizon_color = t["sky_hor"]
	sm.ground_bottom_color = t["ground"]
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9 if not t["night"] else 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = t["fog"]
	env.fog_density = 0.0022
	env.glow_enabled = true
	var we := $WorldEnvironment as WorldEnvironment
	we.environment = env
	var sun := $Sun as DirectionalLight3D
	sun.light_color = t["sun"]
	sun.light_energy = t["energy"]
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.directional_shadow_max_distance = 80.0

func _toggle_pause() -> void:
	if state != "run":
		return
	paused = not paused
	if paused:
		_show_pause()
	elif pause_menu:
		pause_menu.queue_free()
		pause_menu = null

func _show_pause() -> void:
	pause_menu = Control.new()
	pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.05, 0.15, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_menu.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-160, -120)
	box.custom_minimum_size = Vector2(320, 240)
	box.add_theme_constant_override("separation", 20)
	pause_menu.add_child(box)
	var b1 := UIKit.big_button("▶ ДАЛЬШЕ", Color("8ef05a"), Color("2a9a22"))
	b1.pressed.connect(_toggle_pause)
	box.add_child(b1)
	var b2 := UIKit.big_button("ВЫЙТИ", Color("ffb070"), Color("d8661a"))
	b2.pressed.connect(_quit)
	box.add_child(b2)
	hud.add_child(pause_menu)

func _quit() -> void:
	Sfx.engine(false, 0)
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("turbo"):
		player.turbo_press()
	elif e.is_action_pressed("pause"):
		_toggle_pause()

func _place() -> int:
	var n := 1
	for c in cars:
		if c.s > player.s:
			n += 1
	return n

func _physics_process(dt: float) -> void:
	if paused:
		return
	tick += 1
	state_t += dt
	if state == "count":
		var n := 3 - int(state_t)
		if n != last_beep and n > 0:
			last_beep = n
			Sfx.play(440.0, 0.15)
		hud.big(str(n) if n > 0 else "")
		if state_t >= 3.0:
			state = "run"; state_t = 0.0
			player.running = true
			Sfx.play(880.0, 0.35)
	elif state == "run":
		hud.big("ПОЕХАЛИ!" if state_t < 0.8 else "", Color("7aff5a"))
	player.step(dt)
	for c in cars:
		c.step(dt, player.s, player.max_speed, state != "count", LAPS, tick)
		if state == "run" and not player.air and absf(c.s - player.s) < 3.2 and absf(c.lane - player.lane) < 0.34:
			if c.s > player.s:
				player.speed = min(player.speed, c.speed * 0.85)
			else:
				c.speed *= 0.9
			player.lane += 0.05 if player.lane > c.lane else -0.05
	var lap := int(floor(player.s / track.length))
	if state == "run" and lap > player.lap and lap < LAPS:
		player.lap = lap
		Sfx.play(660.0, 0.15); Sfx.play(990.0, 0.2)
		for it in track.items:
			it["got"] = false
			it["node"].visible = true
	if state == "run" and player.s >= LAPS * track.length:
		state = "finish"; state_t = 0.0
		player.finished = true; player.running = false
		var pl := _place()
		hud.big("ФИНИШ! %d место" % pl, Color("ffd21a") if pl == 1 else Color.WHITE)
		Sfx.play(660.0, 0.2); Sfx.play(1320.0, 0.4)
	if state == "finish" and state_t > 2.5:
		_end()
		return
	# вращение предметов
	var tt := Time.get_ticks_msec() / 1000.0
	for it in track.items:
		if it["type"] != "rock" and not it["got"]:
			var nd: Node3D = it["node"]
			nd.rotation.y = tt * 3.0
			nd.position.y = it["base_y"] + sin(tt * 3.0 + it["s"]) * 0.15
	cam.follow(dt)
	var prog: Array = []
	for c in cars:
		prog.append([fposmod(c.s, track.length) / track.length, COLORS[c.pal], false])
	prog.append([fposmod(player.s, track.length) / track.length, COLORS[0], true])
	hud.update_hud(_place(), player.lap, LAPS, GameState.hearts, player.coins, player.speed, player.max_speed, player.turbo, prog)
	Sfx.engine(true, player.speed / player.max_speed)

func _end() -> void:
	Sfx.engine(false, 0)
	var order: Array = [{"id": 0, "d": player.s}]
	for c in cars:
		order.append({"id": c.id, "d": c.s + (1e7 - c.fin_time if c.fin_time > 0 else 0.0)})
	order.sort_custom(func(a, b): return a["d"] > b["d"])
	var ids: Array = []
	for o in order:
		ids.append(o["id"])
	set_physics_process(false)
	GameState.finish_race(ids, player.coins)

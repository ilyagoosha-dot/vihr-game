extends Node3D
## Главное меню: 3D-сцена с улитками, кнопки, выбор кубка, гараж.

const SB := preload("res://Scripts/snail_builder.gd")
const TRACK_SCENE := preload("res://Tracks/ForestTrack.tscn")

var track
var hero: Node3D
var ui: CanvasLayer
var page: Control
var coins_lbl: Label
var ang: float = 0.0
var center: Vector3
var garage_mode: bool = false

func _ready() -> void:
	track = TRACK_SCENE.instantiate()
	add_child(track)
	track.build(1000, 0)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("3a8ae8"); sm.sky_horizon_color = Color("bfe6ff"); sm.ground_horizon_color = Color("bfe6ff"); sm.ground_bottom_color = Color("5ac83a")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true; env.fog_light_color = Color("cfe8ff"); env.fog_density = 0.0022
	env.glow_enabled = true
	$WorldEnvironment.environment = env
	$Sun.shadow_enabled = true
	$Sun.rotation_degrees = Vector3(-52, 35, 0)
	center = track.world_pos(14.0, 0.0, 0.0)
	_spawn_snails()
	ui = CanvasLayer.new()
	add_child(ui)
	_show_title()

func _spawn_snails() -> void:
	if hero:
		hero.queue_free()
	var b: Basis = track.basis_at(14.0)
	hero = SB.build(0, GameState.skin)
	add_child(hero)
	hero.global_transform = Transform3D(b.scaled(Vector3.ONE * 1.4), center)
	if get_node_or_null("Rivals") == null:
		var rv := Node3D.new(); rv.name = "Rivals"; add_child(rv)
		for k in range(1, 4):
			var m := SB.build(k, 0)
			rv.add_child(m)
			m.global_transform = Transform3D(track.basis_at(14.0 - k * 6.0), track.world_pos(14.0 - k * 6.0, 0.5 if k % 2 else -0.5, 0.0))

func _process(dt: float) -> void:
	ang += dt * (0.15 if not garage_mode else 0.35)
	var r := 11.0 if not garage_mode else 8.0
	var eye := center + Vector3(cos(ang) * r, 4.2 if not garage_mode else 3.0, sin(ang) * r)
	$Camera3D.look_at_from_position(eye, center + Vector3(0, 1.8, 0), Vector3.UP)
	if hero:
		var k := 1.0 + sin(Time.get_ticks_msec() / 160.0) * 0.03
		hero.get_child(0).scale = Vector3(1, k, 1.0 / k)
	if coins_lbl:
		coins_lbl.text = "● %d" % GameState.coins

func _clear() -> void:
	if page:
		page.queue_free()
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(page)

func _coins_pill(parent: Control) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.dark_panel())
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.offset_left = -240; p.offset_top = 20; p.offset_right = -20; p.offset_bottom = 84
	coins_lbl = UIKit.label("● 0", 34, Color("ffd21a"), Color(0.2, 0.1, 0))
	p.add_child(coins_lbl)
	parent.add_child(p)

func _show_title() -> void:
	garage_mode = false
	_clear()
	var t1 := UIKit.label("ГЛАЗЕНЬ", 96, Color("ffd21a"), Color("7a2a00"))
	t1.position = Vector2(40, 20); t1.rotation = -0.04
	page.add_child(t1)
	var t2 := UIKit.wood_panel("ТУРБО-ГОНКИ", 40)
	t2.position = Vector2(90, 150)
	page.add_child(t2)
	var hearts := UIKit.label("♥♥♥", 44, Color("ff3a4a"), Color(0.3, 0, 0))
	hearts.set_anchors_preset(Control.PRESET_TOP_RIGHT); hearts.position = Vector2(-420, 24)
	page.add_child(hearts)
	_coins_pill(page)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	box.offset_left = -440; box.offset_top = -260; box.offset_right = -30; box.offset_bottom = -30
	box.add_theme_constant_override("separation", 18)
	page.add_child(box)
	var g := UIKit.big_button("🔧 ГАРАЖ", Color("ffb070"), Color("d8661a"), 34, 76)
	g.pressed.connect(_show_garage)
	box.add_child(g)
	var p := UIKit.big_button("▶ ИГРАТЬ", Color("6ad83a"), Color("2a8a1a"), 56, 120)
	p.pressed.connect(_show_cups)
	box.add_child(p)

func _back_btn() -> void:
	var b := UIKit.big_button("◀", Color("9aa8ff"), Color("4a5ad8"), 36, 76)
	b.position = Vector2(20, 20); b.size = Vector2(90, 76)
	b.pressed.connect(_show_title)
	page.add_child(b)

func _show_cups() -> void:
	garage_mode = false
	_clear()
	var dim := ColorRect.new(); dim.color = Color(0.08, 0.04, 0.2, 0.45); dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(dim)
	_back_btn(); _coins_pill(page)
	var title := UIKit.wood_panel("ЧЕМПИОНАТЫ", 44)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP); title.position = Vector2(-190, 18)
	page.add_child(title)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.offset_left = -560; row.offset_top = -190; row.offset_right = 560; row.offset_bottom = 270
	row.add_theme_constant_override("separation", 20)
	page.add_child(row)
	var cols := [[Color("5ac83a"), Color("2a8a1a")], [Color("ff8a4a"), Color("c84a1a")], [Color("2ac8a0"), Color("1a8a6a")], [Color("6a5ad8"), Color("2a1a8a")]]
	for i in 4:
		var c: Dictionary = GameState.CUPS[i]
		var open := i < GameState.open_cups
		var txt: String = String(c["name"]).replace(" кубок", "") + "\nкубок\n\n"
		if not open:
			txt += "🔒"
		elif GameState.cups[i] > 0:
			txt += "🏆 %d место" % GameState.cups[i]
		else:
			txt += "3 трассы"
		var b := UIKit.big_button(txt, cols[i][0] if open else Color(0.4, 0.4, 0.5), cols[i][1], 30, 440)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ci := i
		b.pressed.connect(func(): _pick_cup(ci))
		row.add_child(b)

func _pick_cup(i: int) -> void:
	if i >= GameState.open_cups:
		Sfx.play(200.0, 0.2, -50.0)
		return
	GameState.start_cup(i)

func _show_garage() -> void:
	garage_mode = true
	_clear()
	_back_btn(); _coins_pill(page)
	var title := UIKit.wood_panel("Гараж", 48)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP); title.position = Vector2(-110, 18)
	page.add_child(title)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.dark_panel())
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -500; panel.offset_top = 110; panel.offset_right = -20; panel.offset_bottom = -20
	page.add_child(panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var names := {"spd": "🏁 СКОРОСТЬ", "grip": "🕹 УПРАВЛЕНИЕ", "tur": "⚡ ТУРБО"}
	for key in ["spd", "grip", "tur"]:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12)
		var col := VBoxContainer.new(); col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UIKit.label(names[key], 26))
		var lv: int = GameState.up[key]
		col.add_child(UIKit.label("■".repeat(lv) + "□".repeat(7 - lv), 28, Color("ffc020"), Color(0.2, 0.1, 0)))
		h.add_child(col)
		var cost: String = "МАКС" if lv >= 7 else "⬆ %d" % GameState.UP_COST[lv]
		var b := UIKit.big_button(cost, Color("6ad83a") if lv < 7 and GameState.coins >= GameState.UP_COST[min(lv, 6)] else Color(0.55, 0.55, 0.6), Color("2a8a1a"), 26, 70)
		b.custom_minimum_size.x = 150
		var k: String = key
		b.pressed.connect(_buy_up.bind(k))
		h.add_child(b)
		v.add_child(h)
	v.add_child(UIKit.label("ПАНЦИРЬ", 26, Color("ffd21a")))
	var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 10)
	v.add_child(sh)
	for i in 3:
		var s: Array = GameState.SKINS[i]
		var own: bool = GameState.owned.has(i)
		var lab: String = s[0] + "\n" + ("✓ надет" if GameState.skin == i else ("надеть" if own else "● %d" % s[1]))
		var b := UIKit.big_button(lab, Color("ffb020") if GameState.skin == i else (Color("8a5ae8") if own else Color(0.45, 0.45, 0.55)), Color("5a2aa8"), 20, 90)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var si := i
		b.pressed.connect(_buy_skin.bind(si))
		sh.add_child(b)

func _buy_up(k: String) -> void:
	if GameState.buy_upgrade(k):
		Sfx.play(1320.0, 0.2)
	else:
		Sfx.play(200.0, 0.2, -50.0)
	_show_garage()

func _buy_skin(i: int) -> void:
	if GameState.buy_skin(i):
		_spawn_snails()
	else:
		Sfx.play(200.0, 0.2, -50.0)
	_show_garage()

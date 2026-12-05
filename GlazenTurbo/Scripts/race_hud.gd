extends CanvasLayer
## Интерфейс гонки: место, круг, сердца, монеты, спидометр, турбо, отсчёт.

var lbl_place: Label
var lbl_lap: Label
var lbl_coins: Label
var lbl_speed: Label
var lbl_big: Label
var lbl_hearts: Label
var turbo_bar: Array = []
var speed_arc: Control
var speed_k: float = 0.0
var progress: Control
var prog_vals: Array = []

func _label(size: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = col
	ls.outline_size = max(6, size / 5)
	ls.outline_color = Color(0.1, 0.08, 0.25)
	ls.shadow_size = 4
	ls.shadow_color = Color(0, 0, 0, 0.35)
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _panel(rect: Rect2) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.16, 0.6)
	sb.set_corner_radius_all(int(rect.size.y / 2))
	sb.border_color = Color(1, 1, 1, 0.3)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(_panel(Rect2(112, 20, 170, 80)))
	lbl_place = _label(56); lbl_place.position = Vector2(130, 18); root.add_child(lbl_place)
	root.add_child(_panel(Rect2(112, 108, 170, 46)))
	lbl_lap = _label(24); lbl_lap.position = Vector2(132, 114); root.add_child(lbl_lap)
	lbl_hearts = _label(34, Color("ff3a4a")); lbl_hearts.position = Vector2(118, 160); root.add_child(lbl_hearts)
	# справа: спидометр и монеты
	var right := Control.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)
	speed_arc = Control.new()
	speed_arc.position = Vector2(-250, 10); speed_arc.size = Vector2(240, 140)
	speed_arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_arc.draw.connect(_draw_speed)
	right.add_child(speed_arc)
	lbl_speed = _label(46); lbl_speed.position = Vector2(-182, 62); right.add_child(lbl_speed)
	var kmh := _label(16, Color("cfd8ff")); kmh.text = "КМ/Ч"; kmh.position = Vector2(-152, 118); right.add_child(kmh)
	right.add_child(_panel(Rect2(-450, 22, 170, 58)))
	var coin := Label.new(); coin.text = "🪙"
	lbl_coins = _label(32, Color("ffd21a")); lbl_coins.position = Vector2(-430, 28); right.add_child(lbl_coins)
	# турбо-заряды
	for i in 3:
		var tb := ColorRect.new()
		tb.size = Vector2(36, 36)
		tb.position = Vector2(-80 - i * 48, 270)
		tb.color = Color(0.3, 0.3, 0.4, 0.6)
		tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right.add_child(tb)
		turbo_bar.append(tb)
	# прогресс
	progress = Control.new()
	progress.set_anchors_preset(Control.PRESET_CENTER_TOP)
	progress.position = Vector2(-170, 26); progress.size = Vector2(340, 30)
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.draw.connect(_draw_progress)
	root.add_child(progress)
	lbl_big = _label(110, Color("ffd21a"))
	lbl_big.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(lbl_big)

func _draw_speed() -> void:
	var c := Vector2(120, 112)
	speed_arc.draw_circle(c, 112, Color(0.08, 0.08, 0.16, 0.6))
	for i in 12:
		var a0 := PI + i / 12.0 * PI
		var a1 := a0 + PI / 12.0 - 0.05
		var col := Color(1, 1, 1, 0.18)
		if i / 12.0 < speed_k:
			col = Color("3ad84a") if i < 5 else (Color("ffd21a") if i < 9 else Color("ff3a2a"))
		speed_arc.draw_arc(c, 92, a0, a1, 6, col, 18.0)

func _draw_progress() -> void:
	progress.draw_rect(Rect2(0, 10, 340, 10), Color(0.08, 0.08, 0.16, 0.6))
	for v in prog_vals:
		progress.draw_circle(Vector2(v[0] * 340, 15), 11 if v[2] else 7, v[1])
		if v[2]:
			progress.draw_arc(Vector2(v[0] * 340, 15), 11, 0, TAU, 20, Color.WHITE, 3)

func update_hud(place: int, lap: int, laps: int, hearts: int, coins: int, speed: float, max_speed: float, turbo: float, prog: Array) -> void:
	lbl_place.text = "%d/6" % place
	lbl_place.label_settings.font_color = Color("ffd21a") if place == 1 else Color.WHITE
	lbl_lap.text = "КРУГ %d/%d" % [clampi(lap + 1, 1, laps), laps]
	lbl_hearts.text = "♥".repeat(hearts) + "♡".repeat(3 - hearts)
	lbl_coins.text = "● %d" % coins
	lbl_speed.text = "%3d" % int(speed * 7.0)
	speed_k = clampf(speed / (max_speed * 1.4), 0.0, 1.0)
	speed_arc.queue_redraw()
	for i in 3:
		var f := clampf(turbo * 3.0 - i, 0.0, 1.0)
		turbo_bar[i].color = Color(0.7, 0.4, 1.0, 0.4 + 0.6 * f) if f > 0.0 else Color(0.3, 0.3, 0.4, 0.6)
	prog_vals = prog
	progress.queue_redraw()

func big(text: String, col: Color = Color("ffd21a")) -> void:
	lbl_big.text = text
	lbl_big.label_settings.font_color = col

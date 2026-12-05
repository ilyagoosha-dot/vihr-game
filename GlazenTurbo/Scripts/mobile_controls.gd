extends CanvasLayer
## Сенсорные кнопки: влево, вправо, турбо, пауза.

signal turbo_pressed
signal pause_pressed

func _make_round(text: String, size: float, col_a: Color, col_b: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", int(size * 0.42))
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col_b if st == "pressed" else col_a
		sb.set_corner_radius_all(int(size / 2))
		sb.border_color = Color(1, 1, 1, 0.9)
		sb.set_border_width_all(4)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 5)
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color("ffd21a"))
	return b

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var gray := Color(0.3, 0.3, 0.45, 0.6)
	var gray2 := Color(0.5, 0.5, 0.7, 0.8)
	var l := _make_round("◀", 120, gray, gray2)
	var r := _make_round("▶", 120, gray, gray2)
	var t := _make_round("⚡", 150, Color(0.5, 0.2, 0.9, 0.85), Color(0.75, 0.45, 1.0, 0.95))
	l.add_theme_color_override("font_color", Color.WHITE)
	t.add_theme_color_override("font_color", Color("ffd21a"))
	root.add_child(l); root.add_child(r); root.add_child(t)
	l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	r.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	t.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l.position = Vector2(28, -150); r.position = Vector2(170, -150); t.position = Vector2(-180, -180)
	l.offset_left = 28; l.offset_top = -150; l.offset_right = 148; l.offset_bottom = -30
	r.offset_left = 170; r.offset_top = -150; r.offset_right = 290; r.offset_bottom = -30
	t.offset_left = -180; t.offset_top = -180; t.offset_right = -30; t.offset_bottom = -30
	l.button_down.connect(func(): Input.action_press("steer_left"))
	l.button_up.connect(func(): Input.action_release("steer_left"))
	r.button_down.connect(func(): Input.action_press("steer_right"))
	r.button_up.connect(func(): Input.action_release("steer_right"))
	t.button_down.connect(func(): turbo_pressed.emit())
	var p := _make_round("❚❚", 80, Color(0.2, 0.5, 1.0, 0.9), Color(0.4, 0.7, 1.0, 1.0))
	root.add_child(p)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.offset_left = 20; p.offset_top = 20; p.offset_right = 100; p.offset_bottom = 100
	p.pressed.connect(func(): pause_pressed.emit())

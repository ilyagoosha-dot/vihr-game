extends Node
## Общие элементы интерфейса.

func style(c1: Color, c2: Color, radius: int = 28) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c1
	sb.set_corner_radius_all(radius)
	sb.border_color = Color.WHITE
	sb.set_border_width_all(4)
	sb.border_width_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 24; sb.content_margin_right = 24
	return sb

func big_button(text: String, c1: Color, c2: Color, fs: int = 40, h: float = 90.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_stylebox_override("normal", style(c1, c2))
	b.add_theme_stylebox_override("hover", style(c1.lightened(0.1), c2))
	b.add_theme_stylebox_override("pressed", style(c2, c2))
	b.add_theme_stylebox_override("focus", style(c1, c2))
	b.add_theme_stylebox_override("disabled", style(Color(0.55, 0.55, 0.6), c2))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
	b.add_theme_constant_override("outline_size", 8)
	b.pressed.connect(func(): Sfx.play(660.0, 0.08))
	return b

func label(text: String, size: int, col: Color = Color.WHITE, outline: Color = Color(0.25, 0.12, 0.03)) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = col
	ls.outline_size = max(6, size / 5)
	ls.outline_color = outline
	ls.shadow_size = 5
	ls.shadow_color = Color(0, 0, 0, 0.3)
	ls.shadow_offset = Vector2(0, 4)
	l.label_settings = ls
	return l

func wood_panel(text: String, size: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("c8863f")
	sb.set_corner_radius_all(16)
	sb.border_color = Color("5a3010")
	sb.set_border_width_all(5)
	sb.content_margin_left = 30; sb.content_margin_right = 30; sb.content_margin_top = 6; sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.35); sb.shadow_size = 6; sb.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", sb)
	var l := label(text, size, Color.WHITE, Color("4a2408"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

func dark_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.09, 0.2, 0.82)
	sb.set_corner_radius_all(22)
	sb.border_color = Color(1, 1, 1, 0.3)
	sb.set_border_width_all(2)
	sb.content_margin_left = 20; sb.content_margin_right = 20; sb.content_margin_top = 14; sb.content_margin_bottom = 14
	return sb

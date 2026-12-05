extends Control
## Итоги заезда и кубка.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new(); bg.color = Color("1a1440"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var r: Dictionary = GameState.last_result
	var cup: Dictionary = GameState.CUPS[GameState.cup]
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.offset_left = -420; v.offset_top = -330; v.offset_right = 420; v.offset_bottom = 330
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := UIKit.wood_panel(String(cup["tracks"][GameState.track_i]) + " · %d/3" % (GameState.track_i + 1), 34)
	v.add_child(head)
	var panel := PanelContainer.new(); panel.add_theme_stylebox_override("panel", UIKit.dark_panel()); v.add_child(panel)
	var list := VBoxContainer.new(); panel.add_child(list)
	var order: Array = r.get("order", [])
	for i in order.size():
		var id: int = order[i]
		var row := HBoxContainer.new()
		var me := id == 0
		var a := UIKit.label("%d. %s" % [i + 1, GameState.RACERS[id]["name"]], 30, Color("ffd21a") if me else Color.WHITE, Color(0.1, 0.05, 0.2))
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(a)
		row.add_child(UIKit.label("+%d   %d очк." % [GameState.POINTS[i], GameState.cup_points[id]], 26, Color("8ef05a"), Color(0.1, 0.05, 0.2)))
		list.add_child(row)
	var info := "● +%d монет" % int(r.get("coins", 0))
	if r.get("lost", false):
		info += "     −1 ♥" if GameState.hearts > 0 else "     Сердца кончились!"
	v.add_child(UIKit.label(info, 30, Color("ffd21a"), Color(0.2, 0.1, 0)))
	if r.get("cup_done", false):
		var pl: int = r.get("cup_place", 6)
		var t := ("🏆 ПОБЕДА! Ты чемпион!" if pl == 1 else ("🏆 Ты на подиуме: %d место!" % pl)) if pl <= 3 else "Ты %d-й в кубке. Улучши панцирь!" % pl
		if int(r.get("bonus", 0)) > 0:
			t += "  +%d" % int(r.get("bonus", 0))
		v.add_child(UIKit.label(t, 34, Color.WHITE, Color(0.3, 0.1, 0.4)))
	var btn: Button
	if GameState.hearts <= 0:
		btn = UIKit.big_button("ЗАНОВО ↻", Color("ffb070"), Color("d8661a"))
		btn.pressed.connect(func(): GameState.start_cup(GameState.cup))
	elif r.get("cup_done", false):
		btn = UIKit.big_button("МЕНЮ ▶", Color("6ad83a"), Color("2a8a1a"))
		btn.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn"))
	else:
		btn = UIKit.big_button("ДАЛЕЕ ▶", Color("6ad83a"), Color("2a8a1a"))
		btn.pressed.connect(_next)
	v.add_child(btn)

func _next() -> void:
	GameState.track_i += 1
	get_tree().change_scene_to_file("res://Scenes/ForestRace.tscn")

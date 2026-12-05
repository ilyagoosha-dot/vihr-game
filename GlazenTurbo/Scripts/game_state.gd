extends Node
## Глобальное состояние: монеты, улучшения, кубки, сохранение.

const SAVE_PATH := "user://glazen_save.json"
const UP_COST := [60, 120, 200, 300, 450, 650, 900]
const SKINS := [["Обычный", 0, 1.0], ["Шипастый", 500, 1.05], ["Огненный", 1500, 1.1]]
const CUPS := [
	{"name": "Грибной кубок", "tracks": ["Грибная тропа", "Мост у водопада", "Замковый разгон"], "skill": [0.80, 0.88], "theme": 0},
	{"name": "Закатный кубок", "tracks": ["Оранжевая петля", "Тёплый ветер", "Солнечный спуск"], "skill": [0.85, 0.93], "theme": 1},
	{"name": "Изумрудный кубок", "tracks": ["Джунгли", "Лиановый вираж", "Изумрудный мост"], "skill": [0.89, 0.97], "theme": 2},
	{"name": "Ночной кубок", "tracks": ["Светлячки", "Фонарики", "Лунный чемпионат"], "skill": [0.93, 1.0], "theme": 3},
]
const RACERS := [
	{"name": "Глазень", "pal": 0},
	{"name": "Шипучка", "pal": 1},
	{"name": "Ракушкин", "pal": 2},
	{"name": "Боб Слизень", "pal": 3},
	{"name": "Колючка", "pal": 4},
	{"name": "Ржавчик", "pal": 5},
]
const POINTS := [10, 8, 6, 4, 2, 1]
const PRIZE := [120, 90, 70, 50, 30, 20]

var coins: int = 0
var up: Dictionary = {"spd": 0, "grip": 0, "tur": 0}
var cups: Array = [0, 0, 0, 0]
var open_cups: int = 1
var skin: int = 0
var owned: Array = [0]

# текущий чемпионат
var cup: int = 0
var track_i: int = 0
var hearts: int = 3
var cup_points: Array = [0, 0, 0, 0, 0, 0]
var last_result: Dictionary = {}

func _ready() -> void:
	_setup_input()
	load_game()

func _setup_input() -> void:
	var map := {
		"steer_left": [KEY_LEFT, KEY_A],
		"steer_right": [KEY_RIGHT, KEY_D],
		"turbo": [KEY_SPACE, KEY_UP, KEY_W],
		"pause": [KEY_ESCAPE, KEY_P],
	}
	for action in map.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)

func start_cup(c: int) -> void:
	cup = c
	track_i = 0
	hearts = 3
	cup_points = [0, 0, 0, 0, 0, 0]
	get_tree().change_scene_to_file("res://Scenes/ForestRace.tscn")

func max_speed() -> float:
	return 30.0 * (1.0 + 0.06 * up["spd"]) * SKINS[skin][2]

func finish_race(order: Array, player_coins: int) -> void:
	var pl: int = order.find(0)
	for i in order.size():
		cup_points[order[i]] += POINTS[i]
	var earned: int = player_coins * 2 + int(PRIZE[pl] * (1.0 + cup * 0.5))
	coins += earned
	if pl > 2:
		hearts -= 1
	last_result = {"order": order, "place": pl, "coins": earned, "lost": pl > 2, "cup_done": false}
	if track_i >= 2 and hearts > 0:
		_finish_cup()
	save_game()
	get_tree().change_scene_to_file("res://Scenes/RaceResult.tscn")

func _finish_cup() -> void:
	var ord: Array = [0, 1, 2, 3, 4, 5]
	ord.sort_custom(func(a, b): return cup_points[a] > cup_points[b])
	var pl: int = ord.find(0) + 1
	var bonus := 0
	if pl <= 3:
		if cups[cup] == 0 or pl < cups[cup]:
			cups[cup] = pl
		if cup + 1 >= open_cups and cup < 3:
			open_cups = cup + 2
		bonus = [0, 300, 200, 120][pl]
	coins += bonus
	last_result["cup_done"] = true
	last_result["cup_place"] = pl
	last_result["cup_order"] = ord
	last_result["bonus"] = bonus

func buy_upgrade(key: String) -> bool:
	var lv: int = up[key]
	if lv >= 7 or coins < UP_COST[lv]:
		return false
	coins -= UP_COST[lv]
	up[key] = lv + 1
	save_game()
	return true

func buy_skin(i: int) -> bool:
	if owned.has(i):
		skin = i
		save_game()
		return true
	if coins < SKINS[i][1]:
		return false
	coins -= SKINS[i][1]
	owned.append(i)
	skin = i
	save_game()
	return true

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"coins": coins, "up": up, "cups": cups, "open": open_cups, "skin": skin, "owned": owned}))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	coins = int(d.get("coins", 0))
	var u = d.get("up", {})
	for k in ["spd", "grip", "tur"]:
		up[k] = int(u.get(k, 0))
	var c = d.get("cups", [0, 0, 0, 0])
	for i in 4:
		cups[i] = int(c[i]) if i < c.size() else 0
	open_cups = int(d.get("open", 1))
	skin = int(d.get("skin", 0))
	owned = []
	for o in d.get("owned", [0]):
		owned.append(int(o))

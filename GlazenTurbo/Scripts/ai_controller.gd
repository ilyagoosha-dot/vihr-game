extends Node3D
## Соперник: держит скорость по навыку, меняет ряды, подтягивается.

const SB := preload("res://Scripts/snail_builder.gd")

var track
var pal: int = 1
var id: int = 1
var s: float = 0.0
var lane: float = 0.0
var target_lane: float = 0.0
var speed: float = 0.0
var skill: float = 0.85
var fin_time: int = 0
var model: Node3D

func _ready() -> void:
	model = SB.build(pal, 0)
	add_child(model)

func step(dt: float, player_s: float, max_speed: float, running: bool, laps: int, tick: int) -> void:
	var tg := skill * max_speed
	if fin_time > 0:
		tg *= 0.4
	elif running:
		var d := s - player_s
		if d > 45.0:
			tg *= 0.9
		elif d < -60.0:
			tg *= 1.1
	else:
		tg = 0.0
	speed += (tg - speed) * 0.02
	s += speed * dt
	if randf() < 0.004:
		target_lane = [-0.55, 0.0, 0.55][randi() % 3]
	lane += (target_lane - lane) * 0.02
	if s >= laps * track.length and fin_time == 0:
		fin_time = tick
	var b: Basis = track.basis_at(s)
	global_transform = Transform3D(b, track.world_pos(s, lane, track.ramp_height(s)))
	var t := Time.get_ticks_msec() / 1000.0 + id
	var k := 1.0 + sin(t * 20.0) * 0.035
	model.scale = Vector3(1.0, k, 1.0 / k)

extends Camera3D
## Камера за улиткой: сзади-сбоку, расширяет обзор на турбо.

var target
var track
var smooth_y: float = 0.0

func follow(dt: float) -> void:
	if target == null:
		return
	var s: float = target.s
	var d: Dictionary = track.sample(s)
	var tan: Vector3 = d["tan"]
	var right: Vector3 = d["right"]
	var p: Vector3 = track.world_pos(s, target.lane, target.alt * (0.5 if target.air else 1.0))
	var eye := p - tan * 9.5 + right * 3.2
	var y := p.y + 5.0 - (0.5 if target.turbo_t > 0.0 else 0.0)
	smooth_y = lerp(smooth_y if smooth_y != 0.0 else y, y, 0.15)
	eye.y = smooth_y
	var at := p + tan * 8.0 - right * 0.8 + Vector3(0, 1.5, 0)
	var sh: float = target.shake
	if sh > 0.02:
		eye += Vector3(randf_range(-sh, sh), randf_range(-sh, sh), 0)
	look_at_from_position(eye, at, Vector3.UP)
	fov = lerp(fov, 72.0 if target.turbo_t > 0.0 else 62.0, 0.08)

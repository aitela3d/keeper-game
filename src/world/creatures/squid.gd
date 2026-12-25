extends Creature
## Глубинный кальмар: идёт рывками вперёд плавниками, руки сходятся на толчке и раскрываются. Иногда тянет щупальца к лампе.

var _jet: float = 0.0
var _push: float = 0.0
var _reach: float = 0.0
var _next: float = 9.0


func _live(delta: float) -> void:
	surface(delta, 0.4, 0.9, 9.0)
	_jet -= delta * (1.0 + flinch * 2.0)
	if _jet < 0.0:
		_jet = randf_range(2.6, 3.8)
		_push = 1.0
		if rise > -1.0 and not leaving:
			voiced.emit("d3_call", position, 0.8)
			fx.splash(Vector3(position.x, sea(position), position.z) - way * 1.8, 0.45, 0.3)
	_push = move_toward(_push, 0.0, delta * (0.35 + _push * 0.9))
	_next -= delta
	if _next < 0.0 and not leaving:
		_next = randf_range(13.0, 19.0)
		_reach = 1.0
	_reach = maxf(_reach - delta * 0.16, 0.0)
	var up: float = smoothstep(0.0, 0.35, _reach) * (1.0 - smoothstep(0.7, 1.0, _reach))
	cruise(delta, float(data["speed"]) * (0.25 + 2.1 * _push * (1.0 - 0.8 * up) + 1.6 * flinch), 0.35)
	var front: Vector3 = position + Vector3.UP * (rise + sea(position) * 0.85 + 0.02 + 0.16 * _push)
	snake(0, front, 0.10, 1.3, 2.0, true, 0.02)
	var n: int = body.count(0)
	var end: Vector3 = body.point(0, n - 1)
	var back: Vector3 = (end - body.point(0, n - 2)).normalized()
	var side: Vector3 = back.cross(Vector3.UP).normalized()
	var top: Vector3 = side.cross(back).normalized()
	# Краска кожи пробегает от плавников к глазам.
	body.paint("skin", Color(0.115, 0.034, 0.030).lerp(Color(0.21, 0.115, 0.095), clampf(0.5 + 0.5 * sin(age * 1.7) - _push * 0.6 + flinch, 0.0, 1.0)))
	for k: int in 8:
		var a: float = TAU * (k + 0.5) / 8.0
		var r: Vector3 = side * cos(a) + top * sin(a)
		strand(1 + k, end - back * 0.12 + r * 0.17, (back + r * (0.62 - 0.55 * _push)).normalized(), r.cross(back).normalized(), 0.34, 1.6, k * 1.3, -0.35 * (1.0 - _push))
	for k: int in 2:
		var s: float = -1.0 if k == 0 else 1.0
		var dir: Vector3 = (back + side * s * 0.12).normalized().slerp((Vector3.UP * 1.6 + to_lamp() * 0.5 + side * s * 0.45).normalized(), up)
		strand(9 + k, end - back * 0.1 + side * s * 0.10, dir, side, 0.22, 1.1, k * 2.1, 0.5 * up * -1.0)


func wound(damage: float, at: Vector3, dir: Vector3) -> bool:
	_push = 1.0
	_reach = 0.0
	fx.ink(position - way * 1.5, 2.2)
	return super.wound(damage, at, dir)


func focus() -> Vector3:
	var p: Vector3 = body.along(0, 0.9)
	return Vector3(p.x, 0.5, p.z)

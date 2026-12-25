extends Creature
## Чёрный скат: скользит под самой поверхностью, края крыльев режут воду. Иногда выпрыгивает целиком.

var _flap: float = 0.0
var _air: float = -1.0
var _next: float = 8.0
var _y: float = 0.0
var _v: float = 0.0


func _live(delta: float) -> void:
	surface(delta, 0.5, 1.0, 9.0)
	_next -= delta
	if _next < 0.0 and _air < 0.0 and not leaving and rise > -0.5 and distance() > 21.0:
		_next = randf_range(13.0, 21.0)
		_air = 0.0
	if _air >= 0.0:
		# Сначала уходит вглубь для разгона, потом вылетает.
		var was: float = _y
		_air += delta
		if _air < 1.3:
			_v = lerpf(_v, -2.4 if _air < 0.9 else 9.4, 1.0 - exp(-delta * 9.0))
		else:
			_v -= 9.4 * delta
		_y += _v * delta
		if was <= 0.2 and _y > 0.2:
			fx.splash(Vector3(position.x, sea(position), position.z), 2.0)
			voiced.emit("d5_call", position + Vector3.UP * 2.0, 1.0)
		if was > 0.0 and _y <= 0.0 and _v < 0.0:
			fx.splash(Vector3(position.x, sea(position), position.z), 3.4)
			voiced.emit("d5_clap", position + Vector3.UP, 1.0)
			_v *= 0.35
		if _air > 1.4 and _v < 0.0 and _y < -1.4:
			_air = -1.0
	else:
		_v = 0.0
		_y = lerpf(_y, 0.0, 1.0 - exp(-delta * 0.9))
	var fly: float = clampf(_y / 2.0, 0.0, 1.0)
	_flap += delta * (2.0 + 1.6 * flinch + (2.4 if _air >= 0.0 and fly < 0.1 else 0.0)) * (1.0 - 0.75 * fly)
	cruise(delta, float(data["speed"]) * (1.0 + 0.5 * flinch + (0.35 if _air >= 0.0 else 0.0)), 0.75 * (1.0 - fly))
	var head: Vector3 = position + Vector3.UP * (rise + sea(position) * 0.8 * (1.0 - fly) - 0.02 + 0.10 * sin(_flap) + _y)
	snake(0, head, 0.28, 1.6, 4.0)
	var n: int = body.count(0)
	var dir: Vector3 = (body.along(0, 0.95) - body.along(0, 0.6)).normalized()
	var side: Vector3 = way.cross(Vector3.UP)
	var up: Vector3 = side.cross(dir).normalized()
	var bank: float = 0.12 * sin(age * 0.5) + flinch * 0.4
	for k: int in 2:
		var s: float = -1.0 if k == 0 else 1.0
		var root: Vector3 = body.along(0, 0.785)
		var m: int = body.count(1 + k)
		var step: float = body.length(1 + k) / (m - 1)
		var p: PackedVector3Array = PackedVector3Array([root])
		for i: int in m - 1:
			var f: float = (i + 0.5) / (m - 1)
			var a: float = 0.10 + 0.62 * sin(_flap - f * 1.5) * (0.25 + f) + 0.30 * fly + bank * s
			a = lerpf(a, -1.1 * f + 0.2, fold)
			p.append(p[i] + (side * s * cos(a) + up * sin(a)).normalized() * step)
		body.bend(1 + k, p, -dir * s)
		strand(3 + k, body.along(0, 0.965) + side * s * 0.36, (dir - side * s * 0.12 - up * 0.10).normalized(), side, 0.10, 1.4, k * 2.0)


func focus() -> Vector3:
	var p: Vector3 = body.along(0, 0.75)
	return Vector3(p.x, maxf(p.y, 0.3), p.z)

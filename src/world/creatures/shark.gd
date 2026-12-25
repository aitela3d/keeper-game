extends Creature
## Плащеносная акула: извивается у самой поверхности, иногда поднимает из воды голову с воротником жабр.

var _rear: float = 0.0
var _next: float = 6.0


func _live(delta: float) -> void:
	surface(delta, 0.45, 0.9, 9.0)
	_next -= delta
	if _next < 0.0 and not leaving and rise > -0.6:
		_next = randf_range(11.0, 17.0)
		_rear = 1.0
		voiced.emit("d2_call", position + Vector3.UP, 1.0)
		fx.splash(Vector3(position.x, sea(position), position.z), 0.9, 0.6)
	_rear = maxf(_rear - delta * 0.24, 0.0)
	var up: float = sin(PI * clampf(_rear, 0.0, 1.0))
	cruise(delta, float(data["speed"]) * (1.0 - 0.72 * up + flinch * 0.7), 0.55)
	var head: Vector3 = position + Vector3.UP * (rise + sea(position) * 0.85 - 0.06 + 0.10 * sin(age * 0.8) + 1.75 * up * up + 0.35 * flinch)
	head += way.cross(Vector3.UP) * sin(age * 2.4 + 6.4) * 0.10
	snake(0, head, 0.62, 2.4 + flinch * 3.0, 6.4, false, -0.14)


func focus() -> Vector3:
	var p: Vector3 = body.along(0, 0.65)
	return Vector3(p.x, maxf(p.y, 0.3), p.z)

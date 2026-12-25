extends EventAct
## Под водой проходит что-то больше платформы. Наверх оно не поднимается.

const WAY: float = 330.0
const SPEED: float = 3.0
var _from: Vector3 = Vector3.ZERO
var _dir: Vector3 = Vector3.ZERO
var _called: int = 0


func begin() -> void:
	# Проходит перед гарпуном, задевая опоры краем.
	_dir = Vector3(1.0, 0.0, randf_range(-0.22, 0.22)).normalized() * (1.0 if randf() < 0.5 else -1.0)
	_from = Vector3(0, 0, -30.0) - _dir * WAY * 0.5


func tick(delta: float, k: float) -> void:
	var p: Vector3 = _from + _dir * SPEED * age
	var sway: float = sin(age * 0.33) * 3.0
	main.ocean.shadow(Vector2(p.x, p.z + sway), Vector2(_dir.x, _dir.z).rotated(0.05 * cos(age * 0.33)), Vector2(46.0, 9.5), 0.85 * k * smoothstep(0.0, 25.0, age))
	var near: float = p.distance_to(Vector3(0, 0, -30.0))
	if _called == 0 and near < 75.0:
		_called = 1
		voice("n9_call", p, 0.0, 60.0)
	if _called == 1 and near < 14.0:
		_called = 2
		voice("groan", Vector3(0, 2, -6), 2.0, 30.0)
		voice("n9_turn", Vector3(0, 0, -17), -2.0, 40.0)
	if near < 26.0 and randf() < delta * 0.7:
		main.player.jolt(0.22)


func end() -> void:
	main.ocean.shadow(Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, 0.0)

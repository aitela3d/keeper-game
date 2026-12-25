class_name Visitor
extends Creature
## Чудище, которое умеет подойти к причалу, взять улов из ящика и уйти. Ничего не ломает.

signal took

enum {ROAM, COME, CLIMB, TAKE, BACK}

const DECK: float = 1.56
const BOX: Vector3 = Vector3(-11.85, 2.25, 1.55)

var phase: int = ROAM
## В ящике есть что взять, и он внизу. Задаёт игра.
var invited: bool = false
## Унесённое: вернётся в ящик, если чудище прогнать.
var loot: Array = []
var hold: float = 0.0
var _wait: float = 20.0
var _took: bool = false


func setup(d: Dictionary, sea_: Ocean, effects: Fx) -> void:
	super.setup(d, sea_, effects)
	_wait = randf_range(15.0, 24.0)


## Где подойти к причалу и где встать у ящика.
func route() -> Array[Vector3]:
	return [Vector3(-18.6, 0, 1.3), Vector3(-14.1, 0, 1.3)]


## Откуда чудище теснит смотрителя.
func presence() -> Vector3:
	return position


func on_deck() -> bool:
	return phase >= CLIMB


func over_deck(p: Vector3) -> bool:
	return p.x > -16.95 and p.x < -9.5 and absf(p.z) < 2.3


func ground(p: Vector3) -> float:
	return DECK if over_deck(p) else sea(p) + rise


func visit(delta: float, speed: float, turn: float) -> void:
	if dying and over_deck(position):
		# С причала сползает в воду, а не проваливается сквозь него.
		fade = 0.0
		position.x -= delta * 4.5
	else:
		surface(delta)
	var path: Array[Vector3] = route()
	match phase:
		ROAM:
			cruise(delta, speed, turn)
			_wait -= delta
			if _wait < 0.0 and invited and not leaving and not _took:
				phase = COME
		COME:
			stay += delta
			if leaving:
				phase = ROAM
			elif not invited:
				_wait = 12.0
				phase = ROAM
				_home = atan2(position.x, -position.z)
			elif _toward(_around(path[0]), speed, turn * 2.0, delta) and _flat(position, path[0]) < 1.2:
				phase = CLIMB
		CLIMB:
			stay += delta
			if _toward(path[1], speed * 0.55, turn * 3.0, delta):
				phase = TAKE
				hold = 4.0
		TAKE:
			stay += delta
			var was: float = hold
			hold -= delta
			if was > 1.6 and hold <= 1.6:
				_took = true
				took.emit()
			if hold <= 0.0:
				phase = BACK
		BACK:
			stay += delta
			if _toward(path[0], speed * 0.7, 0.0, delta):
				phase = ROAM
				leaving = true


## Насколько рука протянута к ящику, 0..1.
func reach() -> float:
	return smoothstep(4.0, 2.4, hold) * smoothstep(0.2, 1.4, hold) if phase == TAKE else 0.0


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _toward(to: Vector3, speed: float, turn: float, delta: float) -> bool:
	var d: Vector3 = Vector3(to.x - position.x, 0, to.z - position.z)
	if d.length() < 0.25:
		return true
	var v: Vector3 = d.normalized()
	if turn > 0.0 and way != Vector3.ZERO:
		way = way.slerp(v, 1.0 - exp(-delta * turn * 2.0)).normalized() if way.dot(v) > -0.95 else way.rotated(Vector3.UP, turn * delta)
	position += v * minf(speed * delta, d.length())
	return false


## Обходит платформу по кругу, а не сквозь неё.
func _around(to: Vector3) -> Vector3:
	var a: float = atan2(position.x, -position.z)
	var b: float = atan2(to.x, -to.z)
	var off: float = wrapf(b - a, -PI, PI)
	if absf(off) < 0.25:
		return to
	var r: float = maxf(lerpf(distance(), 24.0, 0.2), 23.0)
	var n: float = a + signf(off) * minf(absf(off), 0.25)
	return Vector3(sin(n) * r, 0, -cos(n) * r)

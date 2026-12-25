class_name EventAct
extends RefCounted
## Поведение одного редкого события. Наследники живут рядом со своими данными.

var main: Node
## Сколько секунд идёт и доля пройденного, если известна.
var age: float = 0.0


func begin() -> void:
	pass


func tick(_delta: float, _k: float) -> void:
	pass


func end() -> void:
	pass


## Случайная точка вокруг маяка.
func around(lo: float, hi: float) -> Vector3:
	var a: float = randf() * TAU
	return Vector3(sin(a), 0.0, -cos(a)) * randf_range(lo, hi)


func voice(id: String, at: Vector3, db: float, unit: float = 34.0) -> void:
	main.sound.play(id, at, db, 0.03, unit, null, &"Creatures")

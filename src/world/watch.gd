class_name Watch
extends Node3D
## Старый прибор у витрины. На закате оживает: лампочка, стрелка, тихий звонок. Кнопка засчитывает вахту.

signal rang(at: Vector3)
signal clicked(at: Vector3)

const AT: Vector3 = Vector3(1.25, 0.0, 0.45)
const TURN: float = -0.35
const SLOPE: float = 48.0

## Вторая лампочка: 0 не горит, 1 горит.
var second: float = 0.0
var due: bool = false
var count: int = 0

var _button: Node3D
var _needle: Node3D
var _bulbs: Array[StandardMaterial3D] = []
var _digits: Array[Label3D] = []
var _up: Vector3
var _normal: Vector3
var _button_at: Vector3
var _press: float = 0.0
var _swing: float = -1.0
var _swing_v: float = 0.0
var _ring: float = 0.0
var _glow: float = 0.0
var _time: float = 0.0
var _shown: int = -1
var _roll: float = 0.0


func _ready() -> void:
	position = AT
	rotation.y = TURN
	var m: Node3D = (load("res://assets/models/watch.glb") as PackedScene).instantiate()
	Rooms._own(m)
	add_child(m)
	Materials.dress(m, true)
	_button = m.find_child("button", true, false)
	_button_at = _button.position
	_needle = m.find_child("needle", true, false)
	var a: float = deg_to_rad(SLOPE)
	_up = Vector3(0, sin(a), -cos(a))
	_normal = Vector3(0, cos(a), sin(a))
	for id: String in ["bulb_a", "bulb_b"]:
		var mi: MeshInstance3D = m.find_child(id, true, false)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.34, 0.24)
		mat.roughness = 0.2
		mat.emission_enabled = true
		mat.emission = Color("#ffb45e")
		mat.emission_energy_multiplier = 0.0
		mi.material_override = mat
		_bulbs.append(mat)
	var row: Node3D = m.find_child("digits", true, false)
	for i: int in 5:
		var l: Label3D = Label3D.new()
		l.font = Style.font()
		l.font_size = 64
		l.pixel_size = 0.00068
		l.outline_size = 0
		l.modulate = Color(0.08, 0.07, 0.06)
		l.shaded = true
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		l.layers = 4
		l.position = row.position + Vector3(-0.088 + i * 0.044, 0, 0) + _normal * 0.0008
		l.rotation.x = -(PI * 0.5 - a)
		m.add_child(l)
		_digits.append(l)


## Место кнопки в мире: на него смотрит игрок.
func spot() -> Vector3:
	return to_global(_button_at)


func press() -> void:
	_press = 1.0
	_swing_v += 9.0
	_roll = 0.55
	clicked.emit(spot())


## Прибор зовёт: пара тихих ударов в звонок.
func call_out() -> void:
	_ring = 0.0
	rang.emit(spot())


func tick(delta: float) -> void:
	_time += delta
	_press = move_toward(_press, 0.0, delta * 2.6)
	_button.position = _button_at - _normal * 0.016 * smoothstep(0.0, 0.7, _press)
	# Стрелка дышит, пока прибор ждёт, и подскакивает от кнопки.
	var want: float = 0.45 + 0.12 * sin(_time * 1.7) + 0.05 * sin(_time * 5.3) if due else -0.95
	_swing_v += ((want - _swing) * 46.0 - _swing_v * 5.0) * delta
	_swing = clampf(_swing + _swing_v * delta, -1.25, 1.25)
	_needle.basis = Basis(_normal, -_swing * 1.75)
	_glow = move_toward(_glow, 1.0 if due else 0.0, delta * 1.2)
	_bulbs[0].emission_energy_multiplier = _glow * (3.4 + 0.5 * sin(_time * 2.1))
	_bulbs[1].emission_energy_multiplier = second * (3.0 + 0.4 * sin(_time * 1.6 + 2.0))
	if due:
		_ring += delta
		if _ring > 34.0:
			call_out()
	_roll = maxf(_roll - delta, 0.0)
	if _shown != count and _roll <= 0.25:
		_shown = count
		var s: String = "%05d" % (count % 100000)
		for i: int in 5:
			_digits[i].text = s[i]

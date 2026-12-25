class_name Dock
extends Node3D
## Причал в работе: подъёмник с ящиком, сети, кран, держатель удочки. Всё движется само.

signal sent
signal arrived(up: bool)
signal landed(roll: Dictionary)
signal thumped(at: Vector3)

## Середина клети, пол внизу и насколько она поднимается.
const LIFT: Vector3 = Vector3(-11.85, 1.56, 1.40)
const RISE: float = 6.44
const PANEL: Vector3 = Vector3(-12.69, 2.62, 1.95)
const PANEL_UP: Vector3 = Vector3(-11.01, 9.12, 1.95)
const NETS_AT: Vector3 = Vector3(-14.95, 2.3, 2.05)
const CRANE: Vector3 = Vector3(-9.39, 11.1, -2.0)
const ARM: float = 4.56
const TO_WATER: float = 2.035
const TO_BOX: float = 4.088
const HOOK_UP: float = 0.45

var gear: Gear
var ocean: Ocean
var fx: Fx
var player: Player
## Чем кончится следующий подъём крана.
var roll_crane: Callable
var fixed: bool = false
## Высота клети над причалом, 0 внизу.
var height: float = 0.0
var moving: float = 0.0
var crane_busy: float = 0.0

var _want: float = 0.0
var _hold: float = 0.0
var _auto_back: bool = false
var _seconds: float = 3.4
var _cage: Node3D
var _arm: Node3D
var _hook: Node3D
var _body: AnimatableBody3D
var _side: CollisionShape3D
var _exit: CollisionShape3D
var _gate: CollisionShape3D
var _ropes: Array[MeshInstance3D] = []
var _bulbs: Array[MeshInstance3D] = []
var _cargo: Node3D
var _load: Dictionary = {}
var _net_level: int = 0
var _crane_hour: float = 0.0
var _crane_t: float = 0.0
var _crane_wait: float = 20.0
var _spot: Vector3
var _age: float = 0.0
var _lift_v: float = 0.0
var _heap: Array[Node3D] = []
## Верх ящика над полом клети.
var _rim: float = 0.34


func _ready() -> void:
	var model: Node3D = (load("res://assets/models/dock_gear.glb") as PackedScene).instantiate()
	add_child(model)
	Materials.dress(model)
	_cage = model.find_child("lift_platform", true, false)
	_arm = model.find_child("crane_arm", true, false)
	_hook = model.find_child("crane_hook", true, false)
	for root: Node3D in [_cage, _arm, _hook]:
		Materials.dress(root, true)
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var id: String = n.name
		var kind: String = id.get_slice("_", 0)
		var lv: String = id.get_slice("_", 1)
		if lv.is_valid_int() and kind in ["nets", "bait", "crane", "dock"]:
			gear.note(("light." if kind == "dock" else "fishing.") + kind, int(lv), n)
	var up: Node3D = model.find_child("lift_panel", true, false).duplicate()
	model.add_child(up)
	up.position += PANEL_UP - PANEL
	for n: Node in [model.find_child("lift_panel", true, false), up]:
		_bulbs.append(_own_bulb(n as MeshInstance3D))
	for i: int in 2:
		_ropes.append(_rope())
	_cage.position.y = LIFT.y
	_make_bodies()
	_place_arm(TO_WATER, HOOK_UP)


## Лампочка пульта горит зелёным светом готовности, если подъёмник починен.
func _own_bulb(m: MeshInstance3D) -> MeshInstance3D:
	var b: StandardMaterial3D = (Materials.get_mat("nightbulb") as StandardMaterial3D).duplicate()
	for i: int in m.mesh.get_surface_count():
		if m.mesh.surface_get_material(i).resource_name == "nightbulb":
			m.set_surface_override_material(i, b)
			m.set_meta("bulb", b)
	return m


func _rope() -> MeshInstance3D:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = 0.009
	c.bottom_radius = 0.009
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 0
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = c
	m.material_override = Materials.get_mat("ropewire", true)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _stretch(m: MeshInstance3D, top: Vector3, bottom: Vector3) -> void:
	m.global_position = (top + bottom) * 0.5
	m.scale = Vector3(1, maxf(top.y - bottom.y, 0.01), 1)


func _make_bodies() -> void:
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	add_child(_body)
	_body.position = LIFT
	_shape(_body, Vector3(0, -0.10, 0), Vector3(1.54, 0.20, 1.36))
	_shape(_body, Vector3(0, 0.55, 0.34), Vector3(1.20, 1.10, 0.58))
	_shape(_body, Vector3(-0.78, 1.0, 0), Vector3(0.05, 2.0, 1.36))
	_side = _shape(_body, Vector3(0, 1.0, -0.70), Vector3(1.6, 2.0, 0.05))
	_exit = _shape(_body, Vector3(0.78, 1.0, 0), Vector3(0.05, 2.0, 1.36))
	var still: StaticBody3D = StaticBody3D.new()
	add_child(still)
	_shape(still, Vector3(-10.80, 7.95, 1.40), Vector3(0.66, 0.10, 1.36))
	for z: float in [0.70, 2.10]:
		_shape(still, Vector3(-10.72, 9.0, z), Vector3(0.80, 2.0, 0.04))
	_gate = _shape(still, Vector3(-10.46, 9.0, 1.40), Vector3(0.05, 2.0, 1.36))
	_shape(still, Vector3(-9.39, 9.5, -2.0), Vector3(0.34, 3.0, 0.34))
	_shape(still, Vector3(-12.9, 1.55, -1.60), Vector3(1.0, 0.30, 0.65))


func _shape(to: Node3D, at: Vector3, size: Vector3) -> CollisionShape3D:
	var b: BoxShape3D = BoxShape3D.new()
	b.size = size
	var s: CollisionShape3D = CollisionShape3D.new()
	s.shape = b
	s.position = at
	to.add_child(s)
	return s


func apply(st: Dictionary, state: GameState) -> void:
	fixed = float(state.stats.get("hoist", 0.0)) > 0.0
	_seconds = float(Data.balance["hoist"]["seconds"])
	_rim = [0.34, 0.515, 0.69, 0.865, 1.06][Upgrades.level(state, "light.dock")]
	_net_level = int(Upgrades.level(state, "fishing.nets"))
	_crane_hour = float(st["crane_hour"]) * float(Data.balance["economy"]["crane_k"])
	_arm.visible = _crane_hour > 0.0
	_hook.visible = _crane_hour > 0.0
	_ropes[1].visible = _crane_hour > 0.0


func lift_at() -> Vector3:
	return _cage.global_position


func on_board() -> bool:
	var p: Vector3 = player.global_position - _cage.global_position
	return absf(p.x) < 0.72 and p.z > -0.66 and p.z < 0.10 and p.y > -0.3 and p.y < 1.2


func at_bottom() -> bool:
	return height < 0.01 and _want == 0.0


func at_top() -> bool:
	return height > 0.99 and _want == 1.0


## Кнопка: вверх с уловом или со смотрителем, вниз по вызову.
func press() -> void:
	if not fixed or moving > 0.02:
		return
	_want = 1.0 if height < 0.5 else 0.0
	# Пустая клеть, отправленная с причала, сама вернётся за следующим уловом.
	_auto_back = _want == 1.0 and not on_board()
	sent.emit()


## Клеть нужна на том этаже, где стоит смотритель.
func call_to(up: bool) -> void:
	if fixed and moving <= 0.02 and (height > 0.5) != up:
		_want = 1.0 if up else 0.0
		_auto_back = false
		sent.emit()


func _physics_process(delta: float) -> void:
	var was: float = height
	if height != _want:
		_lift_v = minf(_lift_v + delta * 1.6, 1.0)
		var left: float = absf(_want - height) * RISE
		var v: float = RISE / _seconds * 1.22 * _lift_v * clampf(left / 0.55, 0.12, 1.0)
		height = move_toward(height, _want, v * delta / RISE)
	moving = absf(height - was) * RISE / maxf(delta, 0.0001)
	if height != was:
		var ride: bool = on_board()
		_cage.position.y = LIFT.y + height * RISE
		_body.position.y = _cage.position.y
		if ride:
			player.global_position.y += (height - was) * RISE
		if height == _want:
			_lift_v = 0.0
			moving = 0.0
			_hold = 2.2
			arrived.emit(_want == 1.0)
			thumped.emit(_cage.global_position)
	elif _auto_back and at_top():
		_hold -= delta
		if _hold <= 0.0:
			_auto_back = false
			if not on_board():
				_want = 0.0
	var still: bool = height == _want
	_side.disabled = still and height < 0.5
	_exit.disabled = still
	_gate.disabled = still and height > 0.5


## night зажигает лампочки, away: на причал никто не смотрит, кран не поднимает брызг.
func tick(delta: float, night: float, seen: bool) -> void:
	_age += delta
	var top: Vector3 = Vector3(LIFT.x, 10.72, 1.34)
	_stretch(_ropes[0], top, _cage.global_position + Vector3(0, 2.14, -0.06))
	for b: MeshInstance3D in _bulbs:
		var m: StandardMaterial3D = b.get_meta("bulb")
		m.emission = Color("#ffb45e") if moving > 0.02 else Color("#9fd9a0")
		m.emission_energy_multiplier = 0.0 if not fixed else lerpf(1.6, 5.0, night)
	if _crane_hour > 0.0:
		_crane(delta, seen)


## Улов виден в ящике: последние находки лежат горкой.
func fill(box: Array) -> void:
	for n: Node3D in _heap:
		n.queue_free()
	_heap.clear()
	var from: int = maxi(box.size() - 9, 0)
	for i: int in range(from, box.size()):
		var f: Dictionary = Data.finds_by_id.get(box[i]["id"], {})
		if f.is_empty() or Data.model_path(f) == "":
			continue
		var h: Node3D = Node3D.new()
		var m: Node3D = Props.make_find(f, 0.35)
		h.add_child(m)
		var b: AABB = Props.bounds(h)
		var fish: bool = f["group"] == "fish"
		m.position = -b.get_center()
		h.scale = Vector3.ONE * minf(Props.size_of(f, box[i]["kg"]), (0.62 if fish else 0.40) / maxf(b.size.x, maxf(b.size.y, b.size.z)))
		_cage.add_child(h)
		var k: int = i - from
		# Рыба лежит на боку, остальное стоит.
		h.position = Vector3(-0.32 + 0.32 * (k % 3) + 0.05 * sin(i * 2.7), _rim - 0.20 + 0.075 * (k / 3), 0.31 + 0.05 * sin(i * 4.1))
		h.rotation = Vector3(PI * 0.5 if fish and not f.has("tilt") else 0.0, 0.5 * sin(i * 3.3) + (PI if i % 2 else 0.0), 0.12 * sin(i * 5.0))
		for v: Node in h.find_children("*", "GeometryInstance3D", true, false):
			(v as GeometryInstance3D).layers = 2
			(v as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_heap.append(h)


# --- Кран

## Свой круг: повернуться к воде, опустить крюк, поднять находку, положить в ящик.
func _crane(delta: float, seen: bool) -> void:
	crane_busy = move_toward(crane_busy, 0.0, delta * 2.0)
	if _load.is_empty():
		_crane_wait -= delta
		_place_arm(TO_WATER + 0.02 * sin(_age * 0.4), HOOK_UP + 0.04 * sin(_age * 0.7))
		# Клеть должна ждать внизу, иначе класть некуда.
		if _crane_wait > 0.0 or not at_bottom():
			return
		_load = roll_crane.call()
		if _load.is_empty():
			_crane_wait = 30.0
			return
		_crane_t = 0.0
		_make_cargo()
		_spot = _end(TO_WATER)
	_crane_t += delta
	crane_busy = move_toward(crane_busy, 1.0, delta * 3.0)
	var t: float = _crane_t
	var water: float = CRANE.y - (ocean.height(_spot.x, _spot.z) + 0.35)
	var box: float = CRANE.y - (LIFT.y + height * RISE + 1.15)
	var size: float = float(_cargo.get_meta("tall"))
	if t < 6.0:
		_place_arm(TO_WATER, lerpf(HOOK_UP, water, smoothstep(0.0, 5.6, t)))
	elif t < 7.5:
		if not _cargo.visible:
			_cargo.visible = true
			if seen:
				fx.splash(Vector3(_spot.x, ocean.height(_spot.x, _spot.z), _spot.z), 0.7)
		_place_arm(TO_WATER, water)
	elif t < 13.5:
		_place_arm(TO_WATER, lerpf(water, HOOK_UP, smoothstep(7.5, 13.2, t)))
		if seen and fmod(t, 0.16) < delta and t < 12.0:
			fx.drip(_hook.global_position - Vector3.UP * (0.3 + size))
	elif t < 18.5:
		_place_arm(lerpf(TO_WATER, TO_BOX, smoothstep(13.5, 18.3, t)), HOOK_UP)
	elif t < 23.0:
		_place_arm(TO_BOX, lerpf(HOOK_UP, box - size * 0.5, smoothstep(18.5, 22.8, t)))
	elif t < 24.0:
		if _cargo.visible:
			_cargo.visible = false
			landed.emit(_load)
			thumped.emit(_cage.global_position + Vector3(0, 0.4, 0.3))
		_place_arm(TO_BOX, box - size * 0.5)
	elif t < 27.0:
		_place_arm(TO_BOX, lerpf(box - size * 0.5, HOOK_UP, smoothstep(24.0, 26.8, t)))
	elif t < 32.0:
		_place_arm(lerpf(TO_BOX, TO_WATER, smoothstep(27.0, 31.8, t)), HOOK_UP)
	else:
		_cargo.queue_free()
		_cargo = null
		_load = {}
		_crane_wait = maxf(3600.0 / _crane_hour * randf_range(0.85, 1.15) - 32.0, 4.0)


func _end(turn: float) -> Vector3:
	return CRANE + Vector3(cos(turn), 0, -sin(turn)) * ARM


func _place_arm(turn: float, drop: float) -> void:
	_arm.rotation.y = turn
	var top: Vector3 = _end(turn)
	var sway: float = 0.02 * drop * crane_busy
	_hook.global_position = top + Vector3(sin(_age * 1.3) * sway, -drop, cos(_age * 1.1) * sway)
	_hook.rotation.y = turn
	_stretch(_ropes[1], top + Vector3.DOWN * 0.02, _hook.global_position + Vector3.UP * 0.08)
	if _cargo:
		_cargo.global_position = _hook.global_position + Vector3.DOWN * float(_cargo.get_meta("hang"))
		_cargo.rotation.y = turn + _age * 0.15


func _make_cargo() -> void:
	var f: Dictionary = Data.finds_by_id[_load["id"]]
	_cargo = Node3D.new()
	var model: Node3D = Props.make_find(f, [1.0, 0.7, 0.35, 0.0][int(_load["condition"])])
	_cargo.add_child(model)
	model.scale = Vector3.ONE * Props.size_of(f, _load["kg"])
	var b: AABB = Props.bounds(_cargo)
	var k: float = minf(1.0, 0.95 / maxf(b.size.x, maxf(b.size.y, b.size.z)))
	model.scale *= k
	model.position = -b.get_center() * k
	_cargo.set_meta("tall", b.size.y * k)
	_cargo.set_meta("hang", 0.27 + b.size.y * k * 0.5)
	add_child(_cargo)
	_cargo.visible = false

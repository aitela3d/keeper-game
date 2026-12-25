class_name Rifle
extends Node3D
## Старая винтовка: висит на стойке, в деле парит у плеча. Пуля летит точно в точку прицела.

signal fired(at: Vector3)
signal cycled(at: Vector3)
signal rang(at: Vector3)
signal clicked(at: Vector3)
signal loaded(at: Vector3)

const RACK_DEG: float = 74.0
const HIP: Vector3 = Vector3(0.165, -0.175, -0.40)
const SIGHTS: Array[float] = [0.0885, 0.099, 0.105, 0.113]

var ocean: Ocean
var fx: Fx
var gear: Gear
var st: Dictionary = {}
## Винтовка в деле, а не на стойке.
var out: bool = false
var rounds: int = 5
## 0 от бедра, 1 у глаза.
var aim: float = 0.0
var reloading: float = 0.0
var sight: int = 0
## Эти три задаёт игра перед каждым кадром.
var usable: bool = false
var want_aim: bool = false
var dev_aim: bool = false
var player: Player

var _root: Node3D
var _parts: Dictionary = {}
var _bolts: Array[Node3D] = []
var _mags: Array[Node3D] = []
var _rack: Node3D
var _at_rack: Transform3D
var _shell: Node3D
var _shells: Array[Dictionary] = []
var _raise: float = 0.0
var _wait: float = 0.0
var _kick: float = 0.0
var _kick_v: float = 0.0
var _lag: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _threw: bool = true
var _look: Vector2 = Vector2.ZERO


func _ready() -> void:
	# После ходьбы: винтовка держится за камерой этого же кадра.
	process_priority = 20
	_rack = (load("res://assets/models/rack.glb") as PackedScene).instantiate()
	Materials.dress(_rack, true)
	# Стойка темнее ложа, иначе винтовка на ней не видна.
	for m: Node in _rack.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		for i: int in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name == "planks":
				mi.set_surface_override_material(i, Materials.get_mat("panel_black", true))
	add_child(_rack)
	var a: Vector3 = Colliders.at(2.47, RACK_DEG, 24.02)
	_rack.position = a
	_rack.rotation.y = atan2(a.x, a.z)
	_shell = _rack.find_child("shell", true, false)
	_rack.remove_child(_shell)
	_shell.owner = null
	_at_rack = _rack.transform * Transform3D(Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), Vector3(0, 0.455, 0.15))
	_root = (load("res://assets/models/rifle.glb") as PackedScene).instantiate()
	Materials.dress(_root, true)
	add_child(_root)
	_root.top_level = true
	for n: Node in _root.get_children():
		var id: String = n.name
		var kind: String = id.get_slice("_", 0)
		if kind == "receiver":
			continue
		gear.note("rifle." + kind, int(id.get_slice("_", 1)), n)
		if kind == "bolt":
			_bolts.append(n)
		elif kind == "magazine":
			_mags.append(n)
	for m: Node in find_children("*", "VisualInstance3D", true, false):
		(m as VisualInstance3D).layers = 2
	_root.global_transform = _at_rack


func _exit_tree() -> void:
	if _shell and not _shell.is_inside_tree():
		_shell.free()


func apply(s: Dictionary, state: GameState) -> void:
	var was: int = int(st.get("r_rounds", 0))
	st = s
	sight = Upgrades.level(state, "rifle.sight")
	_rack.visible = have()
	_root.visible = have()
	if int(st["r_rounds"]) != was:
		rounds = int(st["r_rounds"])


## Место стойки: отсюда верстак показывает винтовку.
func rack() -> Transform3D:
	return _rack.global_transform


func have() -> bool:
	return float(st.get("rifle", 0.0)) > 0.0


## В деле и не опущена.
func active() -> bool:
	return out and usable and have()


func ready_to_fire() -> bool:
	return out and _raise > 0.85 and _wait <= 0.0 and reloading <= 0.0


## Под заставкой винтовка на мгновение встаёт перед камерой, чтобы первый раз в руках прошёл без заминки.
func warm(cam: Camera3D) -> void:
	set_process(cam == null)
	_root.visible = cam != null or have()
	_root.global_transform = cam.global_transform * Transform3D(Basis.IDENTITY, HIP) if cam else _at_rack


func take() -> void:
	out = have()


func put() -> void:
	out = false
	reloading = 0.0


func zoom_times() -> float:
	return lerpf(1.0, float(st["r_zoom"]), smoothstep(0.0, 1.0, aim))


## Через трубку: край прицела вместо самой винтовки.
func scoped() -> float:
	return smoothstep(0.62, 0.92, aim) if sight > 0 and out else 0.0


## Медленное покачивание взгляда, в радианах.
func sway(scale: float) -> Basis:
	if not out:
		return Basis.IDENTITY
	var a: float = deg_to_rad(float(st["r_sway"])) * lerpf(1.45, 1.0, aim) * scale
	return Basis.from_euler(Vector3((sin(_t * 0.83) + 0.45 * sin(_t * 1.91 + 1.0)) * a * 0.75, (sin(_t * 0.61 + 2.0) + 0.4 * sin(_t * 1.53)) * a * 0.75, 0))


func look(rel: Vector2) -> void:
	_look += rel


## true, если выстрел состоялся.
func trigger() -> bool:
	if not ready_to_fire():
		return false
	if rounds <= 0:
		clicked.emit(_root.global_position)
		reload()
		return false
	rounds -= 1
	_wait = st["r_cycle"]
	_threw = false
	_kick_v = 3.4 * float(st["r_kick"])
	fired.emit(muzzle())
	return true


func reload() -> void:
	if out and reloading <= 0.0 and rounds < int(st["r_rounds"]):
		reloading = st["r_reload"]
		loaded.emit(_root.global_position)


func muzzle() -> Vector3:
	return _root.global_transform * Vector3(0, 0.055, -0.86)


func _process(delta: float) -> void:
	_t += delta
	if not have() or player == null:
		return
	var cam: Camera3D = player.cam
	var base_fov: float = Settings.num("fov")
	var up: bool = active()
	_raise = move_toward(_raise, 1.0 if up else 0.0, delta * (2.6 if up else 3.4))
	aim = move_toward(aim, 1.0 if (want_aim or dev_aim) and up and reloading <= 0.0 else 0.0, delta * 3.8)
	_wait = maxf(_wait - delta, 0.0)
	_kick_v += (-_kick * 150.0 - _kick_v * 15.0) * delta
	_kick += _kick_v * delta
	_lag = _lag.lerp(_look * 0.0009, 1.0 - exp(-delta * 14.0))
	_look = Vector2.ZERO
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			rounds = int(st["r_rounds"])
	if not gear.busy():
		_move_bolt()
	_fly_shells(delta)
	if _raise <= 0.001:
		_root.global_transform = _at_rack
		_root.visible = visible
		return
	var s: float = smoothstep(0.0, 1.0, _raise)
	var e: float = smoothstep(0.0, 1.0, aim)
	var dip: float = sin(clampf(reloading / float(st["r_reload"]), 0.0, 1.0) * PI)
	var at: Vector3 = HIP.lerp(Vector3(0, -SIGHTS[sight], -0.36), e)
	at += Vector3(-_lag.x * 0.6, _lag.y * 0.5, _kick * 0.55)
	at.y += 0.004 * sin(_t * 1.4) - 0.07 * dip - (1.0 - s) * 0.55
	var turn: Basis = Basis.from_euler(Vector3(_kick * 0.7 - _lag.y * 0.5 - 0.30 * dip - (1.0 - s) * 0.9, -_lag.x * 0.7 + 0.035 * (1.0 - e), 0.22 * dip - _lag.x * 0.3))
	# При приближении винтовка на экране остаётся прежнего размера, растёт только даль.
	var k: float = tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(base_fov) * 0.5)
	_root.global_transform = cam.global_transform * Transform3D(Basis.from_scale(Vector3(k, k, 1.0)), Vector3.ZERO) * Transform3D(turn, at)
	_root.visible = scoped() < 0.6


## Рукоять вверх, назад, вперёд, вниз. Гильза вылетает на середине.
func _move_bolt() -> void:
	var t: float = 1.0 - _wait / maxf(float(st["r_cycle"]), 0.01) if _wait > 0.0 else 1.0
	var lift: float = smoothstep(0.20, 0.32, t) - smoothstep(0.80, 0.94, t)
	var back: float = smoothstep(0.32, 0.50, t) - smoothstep(0.58, 0.80, t)
	for b: Node3D in _bolts:
		b.rotation.z = lift * 1.05
		b.position.z = 0.02 + back * 0.085
	if t > 0.30 and not _threw:
		_threw = true
		cycled.emit(_root.global_position)
		_throw_shell()
	var m: float = clampf(reloading / maxf(float(st["r_reload"]), 0.01), 0.0, 1.0)
	var drop: float = smoothstep(1.0, 0.75, m) - smoothstep(0.45, 0.15, m) if reloading > 0.0 else 0.0
	for g: Node3D in _mags:
		g.position.y = -0.30 * drop


func _throw_shell() -> void:
	var n: Node3D = _shell.duplicate()
	add_child(n)
	n.top_level = true
	var b: Basis = _root.global_basis.orthonormalized()
	n.global_transform = Transform3D(b, _root.global_transform * Vector3(0.02, 0.06, -0.05))
	_shells.append({"node": n, "v": b * Vector3(randf_range(1.3, 1.9), randf_range(1.6, 2.2), randf_range(0.2, 0.6)), "t": 0.0, "hits": 0})


func _fly_shells(delta: float) -> void:
	for i: int in range(_shells.size() - 1, -1, -1):
		var s: Dictionary = _shells[i]
		var n: Node3D = s["node"]
		s["t"] = float(s["t"]) + delta
		if int(s["hits"]) < 3:
			var v: Vector3 = (s["v"] as Vector3) + Vector3.DOWN * 9.8 * delta
			var next: Vector3 = n.global_position + v * delta
			var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(n.global_position, next + v.normalized() * 0.01))
			if not hit.is_empty():
				v = v.bounce(hit["normal"]) * 0.42
				next = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.012
				s["hits"] = int(s["hits"]) + 1
				rang.emit(next)
			s["v"] = v
			n.global_position = next
			n.rotate_object_local(Vector3.RIGHT, delta * 17.0 / (1.0 + float(s["hits"])))
		if float(s["t"]) > 9.0 or n.global_position.y < 0.0:
			n.queue_free()
			_shells.remove_at(i)


## Во что попадёт пуля: {kind, point, creature, item, head}.
func trace(cam: Transform3D, items: Array[DriftItem], creatures: Array[Creature], far: float) -> Dictionary:
	var o: Vector3 = cam.origin
	var d: Vector3 = -cam.basis.z
	var out_hit: Dictionary = {"kind": "far", "point": o + d * far, "dist": far}
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * far))
	if not wall.is_empty() and o.distance_to(wall["position"]) > 1.2:
		out_hit = {"kind": "wall", "point": wall["position"], "dist": o.distance_to(wall["position"])}
	if d.y < -0.002:
		var t: float = -o.y / d.y
		for i: int in 3:
			var p: Vector3 = o + d * t
			t = (ocean.height(p.x, p.z) - o.y) / d.y
		if t > 0.0 and t < float(out_hit["dist"]):
			out_hit = {"kind": "water", "point": o + d * t, "dist": t}
	for it: DriftItem in items:
		if it.hooked:
			continue
		var t: float = Harpoon._ray_sphere(o, d, it.global_position + Vector3.UP * it.radius * 0.3, it.radius * 0.8)
		if t > 0.0 and t < float(out_hit["dist"]):
			out_hit = {"kind": "item", "point": o + d * t, "dist": t, "item": it}
	for c: Creature in creatures:
		var h: Dictionary = c.hit_test(o, o + d * float(out_hit["dist"]))
		if h["hit"]:
			out_hit = {"kind": "creature", "point": h["point"], "dist": float(h["t"]) * float(out_hit["dist"]), "creature": c, "head": h["head"]}
	return out_hit

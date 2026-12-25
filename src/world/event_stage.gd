class_name EventStage
extends Node3D
## Показывает редкие события: подменяет погоду и небо, поднимает косяк рыбы, запускает поведение из данных.

const JUMPERS: int = 9

var main: Node
var model: EventsModel
var _act: EventAct
var _fish: Array[Dictionary] = []
var _patch: float = 0.0
var _side: float = 0.0
var _drop: float = 0.0


func _ready() -> void:
	model.began.connect(_begin)
	model.ended.connect(_end)


func _begin(e: Dictionary) -> void:
	if e in model.all():
		main.state.events[e["id"]] = int(main.state.events.get(e["id"], 0)) + 1
	main.state.event_wait = 0.0
	_side = randf_range(-0.7, 0.7) - (PI * 0.5 if main.on_dock() else 0.0)
	if e.has("act"):
		_act = (load(e["act"]) as GDScript).new()
		_act.main = main
		_act.begin()


func _end(_e: Dictionary) -> void:
	main.atmosphere.mood = {}
	if _act:
		_act.end()
		_act = null
	for f: Dictionary in _fish:
		(f["node"] as Node3D).queue_free()
	_fish.clear()
	main.save()


func tick(delta: float) -> void:
	model.advance(delta, main.clock.phase(), main.weather, main.state.events, main.state.played_seconds / 3600.0, main.clock.phase_left())
	main.state.event_wait = model.wait
	if model.active.is_empty():
		return
	var e: Dictionary = model.active
	main.atmosphere.mood = {"k": model.k, "set": e.get("set", {}), "meteors": e.get("meteors", 0.0), "aurora": e.get("aurora", 0.0), "plankton": e.get("plankton", 0.0)}
	if e.get("shoal", 0.0) > 0.0:
		_shoal(delta, model.k)
	if _act:
		_act.age += delta
		_act.tick(delta, model.k)


## Косяк у поверхности: вода кипит, рыба выпрыгивает.
func _shoal(delta: float, k: float) -> void:
	if _fish.is_empty():
		for i: int in JUMPERS:
			var f: Dictionary = Data.finds_by_id[["herring", "herring", "mackerel"][i % 3]]
			var n: Node3D = Props.make_find(f, 0.0)
			n.scale = Vector3.ONE * Props.size_of(f, float(f["kg"][1])) * 1.5
			n.visible = false
			add_child(n)
			_fish.append({"node": n, "t": -randf_range(0.0, 3.0), "from": Vector3.ZERO, "dir": Vector3.FORWARD, "size": n.scale.x})
	_patch += delta
	var a: float = _side + 0.35 * sin(_patch * 0.045)
	var r: float = 34.0 + 9.0 * sin(_patch * 0.031 + 1.0)
	var mid: Vector3 = Vector3(sin(a) * r, 0.0, -cos(a) * r)
	for i: int in 5:
		var b: float = i * TAU / 5.0 + _patch * 0.25
		main.ocean.touch(mid + Vector3(cos(b), 0, sin(b)) * (3.6 + sin(_patch * 0.7 + i)), 0.5, 0.42 * k)
	_drop -= delta
	if _drop < 0.0 and k > 0.2:
		_drop = randf_range(0.10, 0.34) / k
		var p: Vector3 = mid + Vector3(randfn(0.0, 2.8), 0.0, randfn(0.0, 2.8))
		p.y = main.ocean.height(p.x, p.z)
		main.fx.splash(p, randf_range(0.22, 0.5), 0.0)
		if randf() < 0.45:
			main.sound.play("plop", p, -7.0, 0.25, 16.0)
	for f: Dictionary in _fish:
		var n: Node3D = f["node"]
		f["t"] += delta
		if f["t"] > 0.85:
			f["t"] = -randf_range(0.3, 3.2) / maxf(k, 0.15)
			var at: Vector3 = mid + Vector3(randfn(0.0, 3.0), 0.0, randfn(0.0, 3.0))
			at.y = main.ocean.height(at.x, at.z)
			f["from"] = at
			f["dir"] = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var t: float = f["t"]
		n.visible = t >= 0.0 and f["from"] != Vector3.ZERO
		if n.visible:
			var d: Vector3 = f["dir"]
			var vy: float = 4.1 - 9.8 * t
			n.position = (f["from"] as Vector3) + d * t * 2.4 + Vector3.UP * (4.1 * t - 4.9 * t * t)
			n.basis = Basis.looking_at((d * 2.4 + Vector3.UP * vy).normalized(), Vector3.UP).rotated((d * 2.4 + Vector3.UP * vy).normalized(), t * 5.0) * Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3.ONE * float(f["size"]))

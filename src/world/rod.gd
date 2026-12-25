class_name Rod
extends Node3D
## Удочка в держателе: ждёт поклёвку, звенит, гнётся под рыбой. Рыба не срывается, а сама удочка заново не забрасывается.

signal rung(at: Vector3)
signal cast(at: Vector3)
signal plopped(at: Vector3)
signal shown(roll: Dictionary)
signal caught(roll: Dictionary)

enum { IDLE, CAST, WAIT, BITE, FIGHT, LAND, SHOW, WIND }

const BUTT: Vector3 = Vector3(-16.74, 1.60, 1.352)
const AXIS: Vector3 = Vector3(-0.60, 0.80, 0.08)
const EYE: Vector3 = Vector3(-15.55, 3.22, 0.28)
const SEG: float = 0.27
const BONES: int = 10
const THICK: float = 1.65
## Паузы между звонками. Потом колокольчик молчит, а рыба ждёт дальше.
const RINGS: Array[float] = [0.0, 2.7, 2.7, 25.0, 60.0]

var ocean: Ocean
var fx: Fx
var gear: Gear
## Чем кончился бросок костей: какая рыба на крючке.
var roll_fish: Callable
var phase: int = IDLE
var fight: FishFight
var st: Dictionary = {}
## Погода меняет ожидание: в дождь и шторм клюёт лучше.
var mood: float = 1.0
var hold: bool = false

var _bones: Array[Node3D] = []
var _reels: Array[Node3D] = []
var _bell: Node3D
var _float: Node3D
var _line: MeshInstance3D
var _line_mat: ShaderMaterial
var _fish: Node3D
var _model: Node3D
var _skin: Array[Node] = []
var _roll: Dictionary = {}
var _t: float = 0.0
var _wait: float = 60.0
var _ring: float = 0.0
var _rang: int = 0
var _swing: float = 0.0
var _swing_v: float = 0.0
var _bend: float = 0.05
var _side: float = 0.0
var _hook: Vector3
var _from: Vector3
var _spot: Vector3 = Vector3(-30.5, 0, 2.6)
var _crank: float = 0.0
var _wave: float = 0.0


func _ready() -> void:
	var up: Vector3 = AXIS.normalized()
	var z: Vector3 = Vector3(0.8, 0.6, 0.0)
	z = (z - up * z.dot(up)).normalized()
	global_transform = Transform3D(Basis(up.cross(z).normalized(), up, z), BUTT)
	var model: Node3D = (load("res://assets/models/rod.glb") as PackedScene).instantiate()
	Materials.dress(model, true)
	var parent: Node3D = self
	for i: int in BONES:
		var b: Node3D = Node3D.new()
		parent.add_child(b)
		b.position = Vector3(0, SEG if i > 0 else 0.0, 0)
		_bones.append(b)
		parent = b
	for n: Node in model.get_children():
		var id: String = n.name
		var k: int = int(id.get_slice("_", 1))
		n.owner = null
		model.remove_child(n)
		if id == "float":
			_float = n
			add_child(n)
			_float.top_level = true
		elif id == "rod_bell":
			_bell = n
			_bones[BONES - 1].add_child(n)
			n.position = Vector3(0, SEG * 0.96, -0.045)
			n.scale = Vector3.ONE * 1.9
		elif id.begins_with("rod_"):
			_bones[int(id.get_slice("_", 2))].add_child(n)
			n.scale = Vector3(THICK, 1.0, THICK)
			gear.note("fishing.rod", k, n)
		elif id.begins_with("reel_"):
			_bones[0].add_child(n)
			n.position = Vector3(0, 0.44, 0.108 + 0.009 * k)
			n.scale = Vector3.ONE * THICK
			gear.note("fishing.reel", k, n)
			if id.ends_with("crank"):
				_reels.append(n)
	model.free()
	_line = MeshInstance3D.new()
	_line.mesh = Harpoon.rope_mesh()
	_line.top_level = true
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.custom_aabb = AABB(Vector3(-60, -8, -30), Vector3(60, 30, 60))
	_line_mat = ShaderMaterial.new()
	_line_mat.shader = load("res://shaders/rope.gdshader")
	_line_mat.set_shader_parameter("width", 0.0035)
	_line_mat.set_shader_parameter("tone", Vector3(3.0, 3.1, 3.2))
	_line.material_override = _line_mat
	add_child(_line)
	_line.global_transform = Transform3D.IDENTITY
	_hook = tip()
	_show_line(false)


func tip() -> Vector3:
	return _bones[BONES - 1].global_transform * Vector3(0, SEG * 0.93, -0.02)


func _show_line(on: bool) -> void:
	_line.visible = on
	_float.visible = on


func hook() -> Vector3:
	return _hook


## Рыба, которую уже вытащили: отдаёт её при выходе из игры.
func take_roll() -> Dictionary:
	phase = IDLE
	return _roll


func active() -> bool:
	return phase == FIGHT or phase == LAND or phase == SHOW


## Что можно сделать с удочкой прямо сейчас.
func prompt() -> String:
	match phase:
		IDLE: return "забросить удочку"
		WAIT: return "смотать удочку"
		BITE: return "вытащить рыбу"
	return ""


func throw() -> void:
	phase = CAST
	_t = 0.0
	_swing_v = -9.0
	_spot = Vector3(randf_range(-32.0, -27.0), 0, randf_range(-1.5, 6.0))
	cast.emit(tip())


## Убрать леску: рыбалка закончена, пока смотритель сам не забросит снова.
func wind() -> void:
	if phase != WAIT and phase != BITE:
		return
	phase = WIND
	_t = 0.0
	_from = _hook


func strike() -> void:
	if phase != BITE:
		return
	fight = FishFight.new(_roll["kg"], st["zone"], st["fish_speed"], Data.balance["fishing"], randf() * TAU)
	phase = FIGHT
	_t = 0.0
	var f: Dictionary = Data.finds_by_id[_roll["id"]]
	_fish = Node3D.new()
	add_child(_fish)
	_model = Props.make_find(f, 0.0)
	_fish.add_child(_model)
	_model.scale = Vector3.ONE * Props.size_of(f, _roll["kg"])
	_fish.set_meta("long", Props.size_of(f, _roll["kg"]))
	_fish.set_meta("tilt", Props.tilt(f))
	_skin = _model.find_children("*", "MeshInstance3D", true, false)
	_fish.top_level = true
	_fish.visible = false
	_from = _spot


## Смотритель отошёл посреди вываживания: рыба остаётся на крючке и ждёт.
func let_go() -> void:
	if phase == FIGHT:
		phase = BITE
		_t = 0.0
		_bite(1)
		_fish.queue_free()


func tick(delta: float, cam: Transform3D) -> void:
	_t += delta
	_wave += delta
	var pull: float = 0.20
	var want: Vector3 = tip() + Vector3.DOWN * 0.6
	match phase:
		CAST:
			_show_line(_t > 0.18)
			var k: float = clampf((_t - 0.18) / 1.15, 0.0, 1.0)
			want = tip().lerp(_spot, k) + Vector3.UP * sin(k * PI) * 3.2
			if k >= 1.0:
				phase = WAIT
				_t = 0.0
				_wait = _next_wait()
				plopped.emit(Vector3(_spot.x, ocean.height(_spot.x, _spot.z), _spot.z))
		WAIT:
			want = _on_water(0.02)
			pull = 0.27 + 0.02 * sin(_wave * 1.1)
			if _t > _wait:
				_roll = roll_fish.call()
				phase = BITE if not _roll.is_empty() else WAIT
				_t = 0.0
				_bite(0)
		BITE:
			var tug: float = maxf(0.0, sin(_t * 2.4)) * maxf(0.0, sin(_t * 9.0))
			want = _on_water(-0.10 - 0.25 * tug)
			pull = 0.30 + 0.34 * tug
			_ring -= delta
			if _ring <= 0.0:
				_bite(_rang + 1)
				_swing_v += 5.0
				rung.emit(tip())
		FIGHT:
			want = _fighting(delta)
			pull = 0.30 + 0.95 * fight.tension
		LAND:
			var k: float = clampf(_t / 0.9, 0.0, 1.0)
			var e: float = k * k * (3.0 - 2.0 * k)
			var hold_at: Vector3 = cam * Vector3(-0.02, 0.02, -0.58 - _long() * 1.0)
			want = _from.lerp(hold_at, e) + Vector3.UP * sin(e * PI) * 0.9
			_pose_fish(want, delta, 1.0)
			if fmod(_t, 0.07) < delta:
				fx.drip(want - Vector3.UP * 0.2)
			pull = 0.65 * (1.0 - k) + 0.20
			if k >= 1.0:
				phase = SHOW
				_t = 0.0
				_show_line(false)
				shown.emit(_roll)
		SHOW:
			want = tip()
			var hold_at: Vector3 = cam * Vector3(-0.02, 0.02, -0.58 - _long() * 1.0)
			var t: float = maxf(0.0, _t - 1.7) / 0.45
			_pose_fish(hold_at + cam.basis * Vector3(0.5 * t, -2.2 * t * t, 0.4 * t), delta, 1.0)
			if t >= 1.0:
				_fish.queue_free()
				phase = IDLE
				_t = 0.0
				caught.emit(_roll)
		WIND:
			var k: float = clampf(_t / 1.5, 0.0, 1.0)
			want = _from.lerp(tip() + Vector3.DOWN * 0.35, k * k * (3.0 - 2.0 * k))
			want.y = maxf(want.y, ocean.height(want.x, want.z) + 0.02) if k < 0.8 else want.y
			pull = 0.34 * (1.0 - k) + 0.20
			_crank += delta * 11.0
			for r: Node3D in _reels:
				r.rotation.x = _crank
			if k >= 1.0:
				phase = IDLE
				_t = 0.0
				_show_line(false)
	_hook = want
	_float.global_position = _hook if phase != LAND else Vector3(0, -50, 0)
	_float.global_basis = Basis(Vector3.RIGHT, 0.25 * sin(_wave * 1.7)) * Basis(Vector3.BACK, 0.2 * sin(_wave * 1.3))
	_bend_rod(delta, pull)
	if _line.visible:
		_line_mat.set_shader_parameter("p0", tip())
		_line_mat.set_shader_parameter("p1", _hook + Vector3.UP * 0.05)
		var slack: float = 1.0 - clampf(pull * 1.6, 0.0, 1.0)
		_line_mat.set_shader_parameter("sag", tip().distance_to(_hook) * 0.10 * slack)
		_line_mat.set_shader_parameter("wob", 0.004 if phase == FIGHT else 0.0)
	_bell.rotation = Vector3(0.5 * sin(_wave * 21.0) * clampf(absf(_swing_v) * 0.2, 0.0, 1.0), 0, 0)


## Сколько раз уже прозвенело и когда следующий.
func _bite(rang: int) -> void:
	_rang = rang
	_ring = RINGS[rang] if rang < RINGS.size() else INF


func _next_wait() -> float:
	var f: Dictionary = Data.balance["fishing"]
	return (float(f["bite_min"]) + (randf() + randf() + randf()) / 3.0 * (float(f["bite_max"]) - float(f["bite_min"])) * 0.8) * float(st["bite"]) * mood


func _on_water(dy: float) -> Vector3:
	return Vector3(_spot.x, ocean.height(_spot.x, _spot.z) + dy, _spot.z)


func _long() -> float:
	return clampf(float(_fish.get_meta("long", 0.5)), 0.3, 1.5)


## Рыба ходит из стороны в сторону, у причала поднимается к поверхности.
func _fighting(delta: float) -> Vector3:
	var done: bool = fight.step(delta, hold)
	_side = lerpf(_side, sin(fight.seconds * 0.7) * (1.0 + 3.5 * fight.surge) * fight.left, 1.0 - exp(-delta * 1.6))
	var near: Vector3 = Vector3(-18.6, 0, 1.3)
	var p: Vector3 = near.lerp(_from, fight.left) + Vector3(0, 0, _side)
	var deep: float = lerpf(0.10, 1.1, smoothstep(0.05, 0.5, fight.left)) * (1.0 - 0.75 * fight.surge)
	var y: float = ocean.height(p.x, p.z)
	p.y = y - deep
	_fish.visible = fight.left < 0.75
	_pose_fish(p, delta, 0.0)
	ocean.touch(Vector3(p.x, y, p.z), 0.25 + 0.35 * fight.surge, 0.5 + 0.5 * fight.surge)
	if fight.surge > 0.7 and randf() < delta * 2.2:
		fx.splash(Vector3(p.x, y, p.z), 0.35 + 0.3 * clampf(float(_roll["kg"]) / 40.0, 0.0, 1.0), 0.5)
	_crank += delta * (11.0 if hold and not fight.slipping else (-4.0 if fight.slipping else 0.0))
	for r: Node3D in _reels:
		r.rotation.x = _crank
	if done:
		phase = LAND
		_t = 0.0
		_from = p
		fx.splash(Vector3(p.x, y, p.z), 0.8)
	return p


func _pose_fish(p: Vector3, delta: float, up: float) -> void:
	var was: Vector3 = _fish.global_position
	_model.rotation.x = float(_fish.get_meta("tilt")) * up
	for m: Node in _skin:
		(m as GeometryInstance3D).set_instance_shader_parameter("swim", lerpf(0.055, 0.018 + 0.03 * maxf(0.0, sin(_wave * 1.9)), up))
	_fish.global_position = p
	var v: Vector3 = p - was
	var yaw: float = atan2(v.z, -v.x) if v.length() > 0.004 and up < 0.5 else _fish.rotation.y + delta * 0.8
	var pitch: float = -0.9 * up if phase == LAND else 0.0
	_fish.rotation = Vector3(0.10 * sin(_wave * 7.0) * (1.0 - up), lerp_angle(_fish.rotation.y, yaw, 1.0 - exp(-delta * 4.0)) if up < 0.5 else yaw, pitch)


func _bend_rod(delta: float, pull: float) -> void:
	_bend = lerpf(_bend, pull, 1.0 - exp(-delta * 9.0))
	_swing_v += (-_swing * 90.0 - _swing_v * 3.2) * delta
	_swing += _swing_v * delta
	var local: Vector3 = (global_transform.affine_inverse() * _hook).normalized() if _line.visible else Vector3.ZERO
	for i: int in range(1, BONES):
		# Кончик гнётся сильнее рукояти.
		var k: float = pow(float(i) / (BONES - 1), 0.85)
		_bones[i].rotation = Vector3(-(_bend * 0.175 + 0.010 + _swing * 0.12) * k, 0, -clampf(local.x, -0.5, 0.5) * _bend * 0.12 * k)

class_name ChainBody
extends MeshInstance3D
## Подробное тело, которое шейдер сгибает вдоль цепочек точек. Точки каждый кадр задаёт само существо.

const MAX_POINTS: int = 144
const MAX_CHAINS: int = 24
const SUBS: int = 4

var chains: Array = []
var mat: ShaderMaterial
var _mats: Array[ShaderMaterial] = []
var _pts: PackedVector4Array = PackedVector4Array()
var _sides: PackedVector4Array = PackedVector4Array()
var _info: PackedVector4Array = PackedVector4Array()
var _first: PackedInt32Array = PackedInt32Array()

## Прочитанные тела и шейдеры. Без этой ссылки движок забывал их с уходом последнего чудища
## и собирал заново при следующем появлении: игра замирала на два кадра.
static var _read: Dictionary = {}
static var _skins: Array[Shader] = []


static func prepare(path: String) -> void:
	if _skins.is_empty():
		_skins = [load("res://shaders/chain.gdshader"), load("res://shaders/chain_clear.gdshader")]
	if _read.has(path):
		return
	var scene: Node = (load(path + ".glb") as PackedScene).instantiate()
	_read[path] = [(scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, Data.read_json(path + ".json")]
	scene.free()


static func load_from(path: String, look: Dictionary) -> ChainBody:
	var b: ChainBody = ChainBody.new()
	prepare(path)
	b.mesh = _read[path][0]
	var plan: Dictionary = (_read[path][1] as Dictionary).duplicate(true)
	b.chains = plan["chains"]
	b._pts.resize(MAX_POINTS)
	b._sides.resize(MAX_CHAINS)
	b._info.resize(MAX_CHAINS)
	var at: int = 0
	for i: int in b.chains.size():
		var c: Dictionary = b.chains[i]
		b._first.append(at)
		b._info[i] = Vector4(at, int(c["n"]), float(c["len"]), 0.0)
		at += int(c["n"])
	assert(at <= MAX_POINTS and b.chains.size() <= MAX_CHAINS)
	var clear: bool = float(look.get("clear", 0.0)) > 0.0
	for i: int in b.mesh.get_surface_count() if clear else 1:
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = _skins[int(clear)]
		m.render_priority = i
		b._mats.append(m)
		if clear:
			b.set_surface_override_material(i, m)
	b.mat = b._mats[0]
	b.paint("gap", float(plan.get("gap", 8.0)))
	b.paint("noise", load("res://assets/textures/gen/noise.png"))
	for key: String in look:
		var v: Variant = look[key]
		b.paint(key, Color(v[0], v[1], v[2]) if v is Array else v)
	if not clear:
		b.material_override = b.mat
	b.top_level = true
	return b


func paint(key: String, value: Variant) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter(key, value)


## Толщина в одной точке цепочки: купол сжимается, горло раздувается.
func swell(c: int, i: int, width: float) -> void:
	_pts[_first[c] + i].w = width


func count(c: int) -> int:
	return int(chains[c]["n"])


func length(c: int) -> float:
	return float(chains[c]["len"])


func radius(c: int, i: int) -> float:
	var r: Array = chains[c]["r"]
	return float(r[i]) if i < r.size() else 0.0


## side: куда смотрит правый бок. Перед тела тогда смотрит в dir x side.
func bend(c: int, points: PackedVector3Array, side: Vector3, width: float = 1.0, twist: float = 0.0) -> void:
	var at: int = _first[c]
	for i: int in points.size():
		var p: Vector3 = points[i]
		_pts[at + i] = Vector4(p.x, p.y, p.z, width)
	_sides[c] = Vector4(side.x, side.y, side.z, 0.0)
	_info[c].w = twist


func point(c: int, i: int) -> Vector3:
	var p: Vector4 = _pts[_first[c] + i]
	return Vector3(p.x, p.y, p.z)


## Место на цепочке, f от 0 до 1.
func along(c: int, f: float) -> Vector3:
	var s: float = clampf(f, 0.0, 1.0) * (count(c) - 1)
	var i: int = mini(int(s), count(c) - 2)
	return point(c, i).lerp(point(c, i + 1), s - i)


func push(fade: float) -> void:
	paint("pts", _pts)
	paint("sides", _sides)
	paint("info", _info)
	paint("fade", fade)
	var lo: Vector3 = point(0, 0)
	var hi: Vector3 = lo
	for c: int in chains.size():
		for i: int in count(c):
			var p: Vector3 = point(c, i)
			lo = lo.min(p)
			hi = hi.max(p)
	global_transform = Transform3D.IDENTITY
	custom_aabb = AABB(lo - Vector3.ONE * 2.0, hi - lo + Vector3.ONE * 4.0)


## Ближайшее попадание отрезка в тело: {hit, t, point, chain, f}. pad: небольшой запас в пользу стрелка.
func hit(a: Vector3, b: Vector3, pad: float) -> Dictionary:
	var best: float = 2.0
	var out: Dictionary = {"hit": false}
	for c: int in chains.size():
		if (chains[c]["r"] as Array).is_empty():
			continue
		var n: int = count(c)
		for i: int in n - 1:
			for k: int in SUBS:
				var f: float = float(k) / SUBS
				var t: float = Creature.sphere_hit(a, b, point(c, i).lerp(point(c, i + 1), f), lerpf(radius(c, i), radius(c, i + 1), f) + pad)
				if t >= 0.0 and t < best:
					best = t
					out = {"hit": true, "t": t, "point": a.lerp(b, t), "chain": c, "f": (i + f) / (n - 1)}
	return out

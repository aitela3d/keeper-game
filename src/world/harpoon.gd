class_name Harpoon
extends Node3D
## Гарпунная пушка: прицел, выстрел, трос, лебёдка, показ добычи, перезарядка.

signal fired
signal hit_item(item: DriftItem)
signal hit_creature(creature: Creature, head: bool, killed: bool)
signal splashed(at: Vector3, size: float)
signal shown(item: DriftItem)
signal delivered(item: DriftItem)
signal reloaded
signal clicked
## Гарпун стукнулся о причал или опору.
signal knocked(at: Vector3)

enum { READY, FLY, REEL, STUCK, RETRACT, SHOW, RELOAD }

## Обе пушки стоят на кронштейнах за краем: ствол и трос проходят мимо камня, перил и борта до самого упора.
const MOUNT: Vector3 = Vector3(0.0, 25.02, -4.95)
const EYE_OFFSET: Vector3 = Vector3(-0.64, 0.62, 0.70)
const MUZZLE: Vector3 = Vector3(0, 0, -1.36)
const YAW_LIMIT: float = 1.90
const PITCH_MIN: float = -1.02
const PITCH_MAX: float = 0.22

## Чем лёгкий гарпун на причале отличается от большой пушки: место, куда смотрит, размеры, доли чисел.
const BIG: Dictionary = {
	"model": "res://assets/models/harpoon.glb", "mount": MOUNT, "face": 0.0, "eye": EYE_OFFSET, "muzzle": MUZZLE,
	"yaw": YAW_LIMIT, "low": PITCH_MIN, "high": PITCH_MAX, "near": 13.0, "mid": 15.0, "lift": 27.0, "kick": 5.6, "solid": false, "k": {},
}
const LIGHT: Dictionary = {
	"model": "res://assets/models/lightgun.glb", "mount": Vector3(-17.45, 2.55, -1.20), "face": PI * 0.5, "eye": Vector3(0.0, 0.222, 0.86), "muzzle": Vector3(0, 0.018, -0.93),
	"yaw": 2.53, "low": -0.75, "high": 0.35, "near": 2.6, "mid": 3.6, "lift": 5.0, "kick": 2.6, "solid": true, "k": {"range": 0.62, "damage": 0.8, "back": 0.8, "reload": 0.85, "reel_kg_scale": 0.7},
}

## Нижняя пушка поворачивается почти назад, поэтому причал и опоры маяка для её гарпуна твёрдые.
const DECK: Array[AABB] = [
	AABB(Vector3(-16.9, 1.2, -2.3), Vector3(7.4, 0.32, 4.6)), AABB(Vector3(-16.96, 1.2, -2.35), Vector3(0.08, 0.72, 4.7)), AABB(Vector3(-16.9, 1.2, 2.28), Vector3(7.4, 0.72, 0.09)),
]
const DECK_WIDE: AABB = AABB(Vector3(-17.0, 1.2, -5.7), Vector3(4.0, 0.32, 3.4))
const LEGS: Array[Vector2] = [Vector2(-7.19, 1.30), Vector2(-1.30, -7.19), Vector2(7.19, -1.30), Vector2(1.30, 7.19)]

var spec: Dictionary = BIG
## Причал достроен на вторую половину.
var wide: bool = false
var mount: Vector3 = MOUNT
var ocean: Ocean
var items: Array[DriftItem] = []
var creatures: Array[Creature] = []

var phase: int = READY
var look_yaw: float = 0.0
var look_pitch: float = -0.42
var yaw: float = 0.0
var pitch: float = -0.42
var parts: Dictionary = {}
## Натяжение троса 0..1 и скорость лебёдки 0..1: ими питаются звук и дрожь.
var tension: float = 0.0
var winch: float = 0.0
var caught: DriftItem = null
var reel_total: float = 6.0
var reel_factor: float = 1.0
var reel_t: float = 0.0
var shot_m: float = 0.0
var in_reach: bool = false

var _cfg: Dictionary
var _rest: Dictionary = {}
var _shot: Node3D
var _rope: MeshInstance3D
var _rope_mat: ShaderMaterial
var _target: Vector3
var _velocity: Vector3
var _flown: float = 0.0
var _range: float = 60.0
var _timer: float = 0.0
var _recoil: float = 0.0
var _recoil_v: float = 0.0
var _heave: float = 0.0
var _wob: float = 0.0
var _hook_from: Vector3
var _water_point: Vector3
var _drag_part: float = 0.6
var _snag: Creature = null
var _snag_local: Vector3
var _yaw_v: float = 0.0
var _pitch_v: float = 0.0
var _drum_angle: float = 0.0
var _last_len: float = 0.0
var _back_from: Vector3
var _lost: Vector3
var _surge: float = 0.0


func _ready() -> void:
	_cfg = (Data.balance["harpoon"] as Dictionary).duplicate()
	_range = _cfg["range"]
	mount = spec["mount"]
	position = mount
	rotation.y = spec["face"]
	var model: Node3D = (load(spec["model"]) as PackedScene).instantiate()
	add_child(model)
	Materials.dress(model, true)
	for n: Node in model.find_children("*", "Node3D", true, false):
		parts[String(n.name)] = n
	for id: String in ["barrel", "drum", "spear", "breech"]:
		_rest[id] = part(id).position
	renew_shot()
	_rope = MeshInstance3D.new()
	_rope.mesh = rope_mesh()
	_rope.top_level = true
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rope.custom_aabb = AABB(Vector3(-200, -60, -200), Vector3(400, 160, 400))
	_rope_mat = ShaderMaterial.new()
	_rope_mat.shader = load("res://shaders/rope.gdshader")
	_rope.material_override = _rope_mat
	_rope.visible = false
	add_child(_rope)
	_rope.global_transform = Transform3D.IDENTITY


## Летящий гарпун: точная копия того, что в стволе, вместе с наконечником.
func renew_shot() -> void:
	var was: bool = _shot != null and _shot.visible
	var at: Transform3D = _shot.global_transform if _shot else Transform3D.IDENTITY
	if _shot:
		_shot.free()
	_shot = part("spear").duplicate()
	add_child(_shot)
	_shot.top_level = true
	_shot.global_transform = at
	_shot.visible = was


## Где часть орудия стоит в покое, относительно люльки.
func rest(id: String) -> Vector3:
	return _rest[id]


## Числа с учётом купленного и сменных деталей.
func apply(st: Dictionary) -> void:
	for pair: Array in [["range", "range"], ["speed", "speed"], ["damage", "damage"], ["item_radius", "item_radius"], ["reel_kg_scale", "reel_kg_scale"], ["zoom", "zoom"], ["back", "miss_return_seconds"], ["reload", "reload_seconds"]]:
		_cfg[pair[1]] = float(st[pair[0]]) * float((spec["k"] as Dictionary).get(pair[0], 1.0))
	_range = _cfg["range"]
	reel_factor = float(st["reel_factor"])


func zoom_times() -> float:
	return _cfg["zoom"]


## Показывает трос и летящий гарпун до первого выстрела, чтобы всё подготовилось заранее.
func warm(on: bool) -> void:
	_shot.visible = on
	_rope.visible = on
	if on:
		_place_shot(Vector3(2, 8, -20), Vector3(0, -0.4, -1))
		_draw_rope()


func part(id: String) -> Node3D:
	return parts[id]


## Лента для тросов и лесок, форму ей задаёт шейдер.
static func rope_mesh() -> ArrayMesh:
	var v: PackedVector3Array = PackedVector3Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var idx: PackedInt32Array = PackedInt32Array()
	var n: int = 72
	for i: int in n + 1:
		for s: int in 2:
			v.append(Vector3.ZERO)
			uv.append(Vector2(float(i) / n, s))
		if i < n:
			var k: int = i * 2
			idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func pose(yaw_rad: float, pitch_rad: float) -> void:
	yaw = yaw_rad
	pitch = pitch_rad
	look_yaw = yaw
	look_pitch = pitch
	_apply_pose()


func _apply_pose() -> void:
	part("yaw").rotation.y = yaw
	part("pitch").rotation.x = pitch + _heave
	part("barrel").position.z = _recoil
	part("breech").position.z = (_rest["breech"] as Vector3).z + _recoil
	if phase == READY or phase == RELOAD:
		part("spear").position.z = (_rest["spear"] as Vector3).z + _recoil + (0.55 * _seat() if phase == RELOAD else 0.0)


## 1 в начале заряжания, 0 когда гарпун сел в ствол.
func _seat() -> float:
	return 1.0 - smoothstep(0.15, 0.75, _timer / float(_cfg["reload_seconds"]))


func look(rel: Vector2, sens: float, fov: float) -> void:
	var k: float = 0.0019 * sens * fov / 75.0
	look_yaw = clampf(look_yaw - rel.x * k, -float(spec["yaw"]), float(spec["yaw"]))
	look_pitch = clampf(look_pitch - rel.y * k, spec["low"], spec["high"])


func eye() -> Transform3D:
	var b: Basis = Basis(Vector3.UP, heading()) * Basis(Vector3.RIGHT, look_pitch)
	var pivot: Basis = Basis(Vector3.UP, heading()) * Basis(Vector3.RIGHT, look_pitch * 0.55)
	var from: Vector3 = spec["eye"]
	# При повороте вправо место за пушкой переходит на другую сторону ствола, иначе взгляд повис бы за перилами.
	if from.x < 0.0:
		from.x = lerpf(from.x, -from.x, smoothstep(0.85, 1.75, -look_yaw))
	return Transform3D(b, mount + pivot * from)


## Куда смотрит прицел по сторонам света.
func heading() -> float:
	return look_yaw + float(spec["face"])


func muzzle() -> Vector3:
	return part("pitch").global_transform * ((spec["muzzle"] as Vector3) + Vector3(0, 0, _recoil))


## Куда смотрит прицел: предмет, вода или предел дальности.
func aim_point(cam: Transform3D) -> Dictionary:
	var o: Vector3 = cam.origin
	var d: Vector3 = -cam.basis.z
	var best: float = _range
	var kind: String = "far"
	for it: DriftItem in items:
		if it.hooked:
			continue
		var t: float = _ray_sphere(o, d, it.global_position + Vector3.UP * it.radius * 0.3, it.radius)
		if t > 0.0 and t < best:
			best = t
			kind = "item"
	for c: Creature in creatures:
		var h: Dictionary = c.hit_test(o, o + d * _range)
		if h["hit"] and float(h["t"]) * _range < best:
			best = float(h["t"]) * _range
			kind = "creature"
	if d.y < -0.01:
		var t: float = -o.y / d.y
		if t < best * 1.2:
			for i: int in 3:
				var p: Vector3 = o + d * t
				t = (ocean.height(p.x, p.z) - o.y) / d.y
			if t < best:
				best = t
				kind = "water"
	return {"point": o + d * best, "kind": kind, "dist": best}


static func _ray_sphere(o: Vector3, d: Vector3, c: Vector3, r: float) -> float:
	var m: Vector3 = o - c
	var b: float = m.dot(d)
	var disc: float = b * b - m.length_squared() + r * r
	if disc < 0.0:
		return -1.0
	return -b - sqrt(disc)


func trigger(cam: Transform3D) -> bool:
	if phase != READY:
		clicked.emit()
		return false
	_aim_gun(cam, 1.0)
	_apply_pose()
	var aim: Dictionary = aim_point(cam)
	_target = aim["point"]
	var from: Vector3 = muzzle()
	_velocity = (_target - from).normalized() * float(_cfg["speed"])
	_flown = 0.0
	phase = FLY
	_shot.visible = true
	part("spear").visible = false
	_place_shot(from, _velocity)
	_rope.visible = true
	_recoil_v = spec["kick"]
	_wob = 1.0
	fired.emit()
	return true


func _place_shot(p: Vector3, dir: Vector3) -> void:
	_shot.global_position = p
	var up: Vector3 = Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.FORWARD
	_shot.look_at_from_position(p, p + dir, up)


func _aim_gun(cam: Transform3D, k: float) -> void:
	var p: Vector3 = cam.origin - cam.basis.z * 45.0
	var to: Vector3 = p - mount
	var ty: float = clampf(wrapf(atan2(-to.x, -to.z) - float(spec["face"]), -PI, PI), -float(spec["yaw"]), float(spec["yaw"]))
	var tp: float = atan2(to.y, Vector2(to.x, to.z).length())
	yaw = lerp_angle(yaw, ty, k)
	pitch = lerpf(pitch, tp, k)


func tick(delta: float, cam: Transform3D, manned: bool) -> void:
	var before: Vector2 = Vector2(yaw, pitch)
	if manned:
		# Тяжёлое орудие чуть отстаёт от взгляда.
		_aim_gun(cam, 1.0 - exp(-delta * 15.0))
	_yaw_v = lerpf(_yaw_v, (yaw - before.x) / maxf(delta, 0.001), 0.2)
	_pitch_v = lerpf(_pitch_v, (pitch - before.y) / maxf(delta, 0.001), 0.2)
	# Откат и накат ствола.
	_recoil_v += (-_recoil * 210.0 - _recoil_v * 15.0) * delta
	_recoil = clampf(_recoil + _recoil_v * delta, -0.01, 0.24)
	_heave = lerpf(_heave, _recoil * 0.10, 1.0 - exp(-delta * 18.0))
	_wob = maxf(_wob - delta * 0.9, 0.0)
	var want_winch: float = 0.0
	tension = move_toward(tension, 0.0, delta * 2.5)
	match phase:
		FLY:
			_fly(delta)
		REEL:
			want_winch = 1.0
			_reel(delta)
		STUCK:
			_stuck(delta)
		RETRACT:
			want_winch = 1.4
			_retract(delta)
		SHOW:
			_show(delta, cam)
		RELOAD:
			_timer += delta
			if _timer >= float(_cfg["reload_seconds"]):
				phase = READY
				reloaded.emit()
	winch = move_toward(winch, want_winch, delta * (3.2 if want_winch > winch else 4.5))
	_apply_pose()
	_machinery(delta)
	_draw_rope()
	if manned and phase == READY:
		var a: Dictionary = aim_point(cam)
		in_reach = a["kind"] != "far"


func _fly(delta: float) -> void:
	var a: Vector3 = _shot.global_position
	var b: Vector3 = a + _velocity * delta
	_flown += _velocity.length() * delta
	var got: DriftItem = null
	var wall: float = _blocked(a, b)
	var best: float = wall
	var pad: float = _cfg["item_radius"]
	for it: DriftItem in items:
		if it.hooked:
			continue
		var c: Vector3 = it.global_position + Vector3.UP * it.radius * 0.3
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(c, a, b)
		if near.distance_to(c) < it.radius + pad:
			var t: float = a.distance_to(near) / maxf(a.distance_to(b), 0.001)
			if t < best:
				best = t
				got = it
	for cr: Creature in creatures:
		var h: Dictionary = cr.hit_test(a, b)
		if h["hit"] and float(h["t"]) < best:
			_strike(cr, h)
			return
	if got != null:
		_attach(got)
		return
	if wall <= 1.0:
		_place_shot(a.lerp(b, wall), _velocity)
		knocked.emit(_shot.global_position)
		_go_back()
		return
	_place_shot(b, _velocity)
	var w: float = ocean.height(b.x, b.z)
	if b.y < w:
		splashed.emit(Vector3(b.x, w, b.z), 1.0)
		_go_back()
	elif _flown >= _range:
		_go_back()


## На какой доле отрезка гарпун встретит причал, опору или плиту маяка. Больше единицы: путь свободен.
func _blocked(a: Vector3, b: Vector3) -> float:
	if not spec["solid"]:
		return 2.0
	var best: float = 2.0
	var whole: float = maxf(a.distance_to(b), 0.001)
	for i: int in DECK.size() + int(wide):
		var at: Variant = (DECK[i] if i < DECK.size() else DECK_WIDE).intersects_segment(a, b)
		if at != null:
			best = minf(best, a.distance_to(at) / whole)
	var from: Vector2 = Vector2(a.x, a.z)
	var to: Vector2 = Vector2(b.x, b.z)
	for leg: Vector2 in LEGS:
		var t: float = Geometry2D.segment_intersects_circle(from, to, leg, 2.0)
		if t >= 0.0 and lerpf(a.y, b.y, t) < 6.4:
			best = minf(best, t)
	if (a.y < 6.35) != (b.y < 6.35):
		var k: float = (6.35 - a.y) / (b.y - a.y)
		if from.lerp(to, k).length() < 10.6:
			best = minf(best, k)
	return best


## Видно ли точку от пушки, не мешает ли причал.
func sees(p: Vector3) -> bool:
	return _blocked(mount + Vector3.UP * 0.1, p) > 1.0


## Где поднимать улов из воды: поближе, но так, чтобы трос не резал причал.
func _lift_spot(dir: Vector3, dist: float) -> float:
	var near: float = minf(float(spec["near"]), dist)
	while near < dist and not sees(Vector3(mount.x + dir.x * near, 0.2, mount.z + dir.z * near)):
		near += 0.25
	return minf(near, dist)


func _attach(it: DriftItem) -> void:
	caught = it
	it.hook()
	shot_m = muzzle().distance_to(it.global_position)
	_hook_from = it.global_position
	splashed.emit(_hook_from, 0.8)
	var dir: Vector3 = Vector3(_hook_from.x - mount.x, 0, _hook_from.z - mount.z)
	var dist: float = dir.length()
	dir /= maxf(dist, 0.01)
	var near: float = _lift_spot(dir, dist)
	_water_point = Vector3(mount.x + dir.x * near, 0, mount.z + dir.z * near)
	var kg: float = it.roll["kg"]
	reel_total = reel_seconds(kg)
	var drag: float = dist - near
	_drag_part = clampf(drag / (drag + float(spec["lift"])), 0.0, 0.7)
	reel_t = 0.0
	phase = REEL
	tension = 1.0
	_wob = 1.0
	hit_item.emit(it)


## Лёгкое поднимается за 3-4 секунды, тяжёлое за 4-6. Улучшения лебёдки сокращают время.
func reel_seconds(kg: float) -> float:
	return lerpf(float(_cfg["reel_min_seconds"]), float(_cfg["reel_max_seconds"]), 1.0 - exp(-kg / float(_cfg["reel_kg_scale"]))) * reel_factor


func _reel(delta: float) -> void:
	_surge += delta
	var heavy: float = clampf(float(caught.roll["kg"]) / 200.0, 0.0, 1.0)
	var pulse: float = 1.0 + 0.22 * sin(_surge * 5.1) + 0.12 * sin(_surge * 8.7 + 1.0)
	reel_t += delta / reel_total * winch * pulse
	tension = maxf(tension, winch * (0.55 + 0.35 * heavy + 0.14 * sin(_surge * 5.1)))
	var p: Vector3
	if reel_t < _drag_part and _drag_part > 0.0:
		var k: float = reel_t / _drag_part
		p = _hook_from.lerp(_water_point, k)
		p.y = ocean.height(p.x, p.z) + caught.float_y
		caught.drag(p, delta, winch, _water_point - _hook_from)
	else:
		var k: float = clampf((reel_t - _drag_part) / (1.0 - _drag_part), 0.0, 1.0)
		var from: Vector3 = Vector3(_water_point.x, ocean.height(_water_point.x, _water_point.z), _water_point.z)
		var end: Vector3 = muzzle() - part("pitch").global_basis.z * 0.75 - Vector3.UP * 0.25
		var mid: Vector3 = Vector3(lerpf(from.x, end.x, 0.12), float(spec["mid"]) + 0.07 * maxf(Vector2(from.x - mount.x, from.z - mount.z).length() - float(spec["near"]), 0.0) * float(spec["solid"]), lerpf(from.z, end.z, 0.12))
		var e: float = k * k * (3.0 - 2.0 * k) * 0.35 + k * 0.65
		p = from.lerp(mid, e).lerp(mid.lerp(end, e), e)
		caught.lift(p, delta, winch, k)
	_shot.global_position = caught.global_position + (muzzle() - caught.global_position).normalized() * caught.radius * 0.55
	_place_shot(_shot.global_position, _shot.global_position - muzzle())
	if reel_t >= 1.0:
		phase = SHOW
		_timer = 0.0
		_rope.visible = false
		_shot.visible = false
		shown.emit(caught)


func _show(delta: float, cam: Transform3D) -> void:
	_timer += delta
	var hold: float = _cfg["show_seconds"]
	var size: float = maxf(caught.radius, 0.3)
	var spot: Vector3 = cam * Vector3(-0.34 * size - 0.12, -0.10 * size, -1.05 - size * 1.55)
	if _timer < 0.4 + hold:
		var k: float = 1.0 - exp(-delta * 9.0)
		caught.present(caught.global_position.lerp(spot, k), delta)
	else:
		# Уходит вниз, в жёлоб.
		var t: float = (_timer - 0.4 - hold) / 0.55
		caught.present(spot + cam.basis * Vector3(0.10 * t, -2.9 * t * t, 0.25 * t), delta)
		if t >= 1.0:
			delivered.emit(caught)
			caught = null
			_begin_reload()


func _strike(cr: Creature, h: Dictionary) -> void:
	var p: Vector3 = h["point"]
	_place_shot(p, _velocity)
	shot_m = muzzle().distance_to(p)
	var dmg: float = float(_cfg["damage"]) * (float(_cfg["head_multiplier"]) if h["head"] else 1.0)
	var dead: bool = cr.wound(dmg, p, _velocity.normalized())
	_snag = cr
	_snag_local = cr.global_transform.affine_inverse() * p
	phase = STUCK
	_timer = 0.0
	tension = 1.0
	_wob = 1.0
	hit_creature.emit(cr, h["head"], dead)


func _stuck(delta: float) -> void:
	_timer += delta
	if is_instance_valid(_snag):
		_shot.global_position = _snag.global_transform * _snag_local
	tension = 0.8 + 0.2 * sin(_timer * 40.0)
	if _timer > 0.75 or not is_instance_valid(_snag):
		_snag = null
		_go_back()


func _go_back() -> void:
	phase = RETRACT
	_timer = 0.0
	_back_from = _shot.global_position
	_lost = _back_from


func _retract(delta: float) -> void:
	_timer += delta
	var k: float = clampf(_timer / float(_cfg["miss_return_seconds"]), 0.0, 1.0)
	var e: float = k * k * (3.0 - 2.0 * k)
	var m: Vector3 = muzzle()
	var p: Vector3 = _back_from.lerp(m, e)
	p.y += sin(e * PI) * 1.4
	_place_shot(p, p - m if p.distance_to(m) > 0.1 else -part("pitch").global_basis.z)
	tension = 0.25
	if k >= 1.0:
		_begin_reload()


func _begin_reload() -> void:
	phase = RELOAD
	_timer = 0.0
	_shot.visible = false
	_rope.visible = false
	part("spear").visible = true


func _machinery(delta: float) -> void:
	var length: float = muzzle().distance_to(_shot.global_position) if _shot.visible else 0.0
	_drum_angle += (length - _last_len) / 0.15
	_last_len = length
	part("drum").rotation.x = _drum_angle
	part("gear_b").rotation.x = -_drum_angle * 1.6
	part("gear_a").rotation.x = _drum_angle * 1.35 + pitch * 3.0
	part("wheel").rotation.x = pitch * 5.0 + yaw * 2.4 + _drum_angle * 0.12
	part("needle").rotation.z = lerpf(part("needle").rotation.z, 1.9 - 3.8 * clampf(tension, 0.0, 1.0), 1.0 - exp(-delta * 9.0))
	var turn: float = 0.0
	if phase == RELOAD:
		turn = sin(clampf(_timer / float(_cfg["reload_seconds"]), 0.0, 1.0) * PI) * 1.2
	part("breech").rotation.z = turn


func _draw_rope() -> void:
	if not _rope.visible:
		return
	var a: Vector3 = muzzle()
	var b: Vector3 = _shot.global_position
	var length: float = a.distance_to(b)
	var slack: float = 1.0 - clampf(tension * 1.3, 0.0, 1.0)
	_rope_mat.set_shader_parameter("p0", a)
	_rope_mat.set_shader_parameter("p1", b)
	_rope_mat.set_shader_parameter("sag", slack * length * (0.075 if phase != FLY else 0.02))
	_rope_mat.set_shader_parameter("wob", (_wob * _wob * 0.55 if phase == FLY else _wob * 0.10 + tension * 0.012) * minf(length * 0.08, 1.0))
	_rope_mat.set_shader_parameter("waves", 5.0 if phase == FLY else 3.0)


## Скорость поворота орудия: для скрипа и гула.
func turning() -> float:
	return clampf(absf(_yaw_v) + absf(_pitch_v), 0.0, 3.0)

class_name Rooms
extends Node3D
## Комнаты внутри маяка. Изнутри они просторнее башни, поэтому видны только из лестничного колодца и самих комнат.

const CARD_AT: Vector3 = Vector3(-5.72, 20.6, 0.0)
const SHOP_AT: Vector3 = Vector3(0.0, 8.055, -5.05)

var card: Node3D
var shop: Node3D
var fan: Node3D
## Стеллажи и улучшения верстака.
var kit: Node3D
## Обороты вентилятора: 1 обычные.
var fan_k: float = 1.0
var _fan_v: float = 1.0
var _coal: OmniLight3D
var _windows: Array[SpotLight3D] = []
var _window_k: Array[float] = []


func _ready() -> void:
	card = _room("res://assets/models/card_room.glb", CARD_AT, PI * 0.5)
	shop = _room("res://assets/models/workshop.glb", SHOP_AT, 0.0)
	fan = card.find_child("fan", true, false)
	_probe(card, Vector3(0, 2.1, 0), Vector3(7.4, 4.8, 7.4))
	_probe(shop, Vector3(0, 1.5, 0), Vector3(6.2, 3.4, 6.0))
	for a: float in [-47.0, 47.0]:
		var dir: Vector3 = Vector3(sin(deg_to_rad(a)), 0, -cos(deg_to_rad(a)))
		_window(card, dir * 3.42 + Vector3.UP * 1.85, dir, Vector2(1.1, 1.4), 0.9)
	_window(shop, Vector3(1.35, 1.80, -2.72), Vector3.FORWARD, Vector2(1.2, 1.2), 0.62)
	_window(shop, Vector3(2.82, 1.74, 0.45), Vector3.RIGHT, Vector2(1.2, 1.2), 0.5)
	_spot(card, Vector3(-0.30, 2.66, 0.02), Vector3(0.10, 1.35, -0.42), "#ffcf9a", 2.8, 3.4, 58.0, true)
	_omni(card, Vector3(0, 2.3, 2.3), "#c9c4b6", 4.6, 6.5)
	# Отсвет от пола в дверях: проём на краю комнатного полумрака, и низ притолоки был чёрным.
	_omni(card, Vector3(0, 0.45, 3.45), "#a8a296", 3.0, 3.0).light_specular = 0.0
	_spot(shop, Vector3(0.12, 1.88, -1.30), Vector3(0.05, 0.0, -1.2), "#ffbe78", 5.5, 5.0, 66.0, true)
	_dress_shop()
	kit = (load("res://assets/models/upg_shop.glb") as PackedScene).instantiate()
	shop.add_child(_own(kit))
	Materials.dress(kit, true)
	_coal = _omni(kit.find_child("bench_3", true, false), Vector3(1.62, 1.05, -2.20), "#ff8a3c", 1.1, 2.6)


## Табличка у видеокарты написана на языке игры.
func words() -> void:
	for n: Node in card.find_children("t_*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = n.name.begins_with("t_en" if T.english else "t_ru")


## Комнаты на своём слое: солнце и лампа маяка их не трогают, тени от них считать не нужно.
## Слой назначается до появления в сцене: иначе движок теряет счёт связям света и поверхностей.
static func _own(root: Node) -> Node:
	for n: Node in [root] + root.find_children("*", "VisualInstance3D", true, false):
		if n is Light3D:
			(n as Light3D).light_cull_mask = 4 | 2
		elif n is VisualInstance3D:
			(n as VisualInstance3D).layers = 4
	return root


func _room(path: String, at: Vector3, turn: float) -> Node3D:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = at
	n.rotation.y = turn
	add_child(_own(n))
	Materials.dress(n, true)
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		for i: int in mi.mesh.get_surface_count():
			if mi.get_surface_override_material(i) == Materials.get_mat("mortar", true):
				mi.set_surface_override_material(i, Materials.get_mat("roommortar", true))
	return n


## Внутри вместо неба светит слабый холодный полумрак.
func _probe(room: Node3D, c: Vector3, size: Vector3) -> void:
	var p: ReflectionProbe = ReflectionProbe.new()
	p.position = c
	p.size = size
	p.interior = true
	p.box_projection = true
	p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	p.ambient_color = Color("#94918a")
	p.ambient_color_energy = 0.62 if room == card else 0.15
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	p.max_distance = 12.0
	p.name = "probe"
	room.add_child(_own(p))


func _window(room: Node3D, at: Vector3, outward: Vector3, size: Vector2, k: float) -> void:
	# Прожектор без теней вместо света от площади: тот стоил треть кадра.
	var l: SpotLight3D = SpotLight3D.new()
	l.spot_range = 7.5
	l.spot_angle = 78.0
	l.spot_attenuation = 0.9
	l.spot_angle_attenuation = 0.55
	l.light_color = Color("#b4c3d6")
	l.light_specular = 0.35
	room.add_child(_own(l))
	l.look_at_from_position(room.to_global(at + outward * 0.35), room.to_global(at - outward - Vector3.UP * 0.35), Vector3.UP)
	_windows.append(l)
	_window_k.append(k)


func _spot(room: Node3D, at: Vector3, to: Vector3, color: String, energy: float, range_m: float, angle: float, shadow: bool) -> void:
	var l: SpotLight3D = SpotLight3D.new()
	l.light_color = Color(color)
	l.light_energy = energy
	l.spot_range = range_m
	l.spot_angle = angle
	l.spot_attenuation = 1.2
	l.spot_angle_attenuation = 0.8
	l.shadow_enabled = shadow
	l.shadow_blur = 1.5
	room.add_child(_own(l))
	var up: Vector3 = Vector3.FORWARD if absf((to - at).normalized().y) > 0.98 else Vector3.UP
	l.look_at_from_position(room.to_global(at), room.to_global(to), up)


func _omni(room: Node3D, at: Vector3, color: String, energy: float, range_m: float) -> OmniLight3D:
	var l: OmniLight3D = OmniLight3D.new()
	l.position = at
	l.light_color = Color(color)
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.3
	room.add_child(_own(l))
	return l


func _dress_shop() -> void:
	var put: Array = [
		["Lantern_01", Vector3(-2.45, 2.30, -2.52), 0.4, 1.0], ["wooden_lantern_01", Vector3(-2.02, 2.005, -2.52), 0.2, 0.95], ["Lantern_01", Vector3(-1.62, 2.26, -2.50), 1.4, 0.85],
		["mantel_clock_01", Vector3(-1.35, 1.54, -2.52), 0.1, 1.6], ["metal_toolbox", Vector3(-2.25, 1.425, -2.52), 0.05, 0.95], ["rubber_duck_toy", Vector3(-0.62, 2.09, -2.50), -0.5, 0.36],
		["bench_vice_01", Vector3(-1.34, 0.905, -0.92), 1.75, 1.35], ["wine_barrel_01", Vector3(2.42, 0.44, -2.30), 0.6, 0.95],
		["wooden_stool_01", Vector3(1.62, 0.0, 0.62), 0.5, 1.18], ["Lantern_01", Vector3(1.53, 0.80, 0.66), 1.9, 0.95],
		["old_bed_frame", Vector3(2.20, 0.0, 1.62), 0.0, 1.0], ["wooden_bucket_01", Vector3(0.45, 0.29, -1.10), 0.3, 0.9],
		["old_military_crate", Vector3(-0.75, 0.29, -1.12), 0.05, 0.62],
	]
	for p: Array in put:
		var n: Node3D = Props.make(p[0], 0.25, 0.10 if p[0] == "old_bed_frame" else 1.0)
		shop.add_child(_own(n))
		n.position = p[1]
		n.rotation.y = p[2]
		n.scale = Vector3.ONE * float(p[3])
	_omni(shop, Vector3(1.53, 1.0, 0.66), "#ffa552", 1.7, 3.8)
	for z: float in [1.20, -1.24]:
		_omni(shop, Vector3(-1.75, 1.75, z), "#ffbb78", 1.15, 2.9)


## Свет из окон следует за небом; вентилятор медленно крутится.
func tick(delta: float, sky: Vector3) -> void:
	if card.visible and fan:
		_fan_v = lerpf(_fan_v, fan_k, 1.0 - exp(-delta * 2.0))
		fan.rotate_object_local(Vector3(0, 0, 1), delta * 2.4 * _fan_v)
	if shop.visible:
		_coal.light_energy = 1.0 + 0.25 * sin(Time.get_ticks_msec() * 0.0031) + 0.12 * sin(Time.get_ticks_msec() * 0.011)
	var lum: float = sky.dot(Vector3(0.3, 0.55, 0.15))
	for i: int in _windows.size():
		# Ночью за окном темно: свет окна плавно сходит на нет и не считается.
		var e: float = lum * 7.0 * _window_k[i] * smoothstep(0.012, 0.045, lum)
		_windows[i].light_energy = e
		_windows[i].visible = e > 0.0
		var c: Color = Color(sky.x, sky.y, sky.z) / maxf(maxf(sky.x, sky.y), maxf(sky.z, 0.001))
		_windows[i].light_color = c.linear_to_srgb().lerp(Color.WHITE, 0.45)

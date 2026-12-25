class_name Station
extends Node3D
## Маяк и платформа: модель, материалы, опоры для ходьбы.

const LEGS: PackedVector4Array = [Vector4(-7.19, 1.30, 2.0, 0), Vector4(-1.30, -7.19, 2.0, 0), Vector4(7.19, -1.30, 2.0, 0), Vector4(1.30, 7.19, 2.0, 0)]
const SLAB_REFLECT: Vector3 = Vector3(10.6, 6.35, 8.0)
const TOWER_REFLECT: Vector3 = Vector3(2.9, 8.0, 30.0)
const STAIR_FROM: float = 196.0
## Подъём по винтовой лестнице: поворот в градусах и высота. У средней комнаты ровная площадка. Те же точки в tools/blender/station.py.
const STAIR: PackedVector2Array = [Vector2(0, 8.08), Vector2(460, 16.24), Vector2(676, 20.6), Vector2(732, 20.6), Vector2(900, 24.0)]
const EXIT_DEG: float = 38.0
const HOLE: Vector2 = Vector2(978.0, 1096.0)
## Круг висит на крюке, фонари прикручены к основаниям: крюк и основания стоят в tools/blender/station.py (wall_irons). Радиус, угол, высота.
const BUOY: Array = [3.150, 278.0, 1.672]
const WALL_LAMPS: Array = [[3.113, 200.0, 10.35], [3.123, 72.0, 10.4]]

signal door_moved(id: String, opening: bool)

var model: Node3D
var doors: Dictionary = {}
var _shell: Array[GeometryInstance3D] = []
var _shell_props: Array[Node3D] = []
var _skins: Dictionary = {}
var _hidden_inside: Array[Node3D] = []
var _shown: int = -1
var _soft: StandardMaterial3D
var card_body: StaticBody3D
var shop_body: StaticBody3D
var outer_body: StaticBody3D
var gear_body: StaticBody3D
var dock_body: StaticBody3D
var _built: Array = []


func _ready() -> void:
	model = (load("res://assets/models/station.glb") as PackedScene).instantiate()
	add_child(model)
	Materials.dress(model)
	_build_walls()
	_dress_deck()
	for id: String in ["tower_out", "gallery", "wall_irons"]:
		_shell.append(model.find_child(id, true, false))
	for n: Node in model.get_children():
		if n is Node3D and not n.name in ["portals", "door_shop", "door_card", "slab", "deck_rail", "dock", "legs"]:
			_hidden_inside.append(n)
	_door_lamps()
	doors = {
		"shop": {"node": model.find_child("door_shop", true, false), "at": Vector3(0, 8.0, -2.2), "turn": deg_to_rad(-86.0), "open": 0.0, "want": false},
		"card": {"node": model.find_child("door_card", true, false), "at": Vector3(-2.2, 20.6, 0), "turn": deg_to_rad(-86.0), "open": 0.0, "want": false},
	}
	show_rooms(false, false, false)


func _build_walls() -> void:
	var c: Colliders = Colliders.new(self, "walk")
	c.cylinder(Vector3(0, 7.175, 0), 10.7, 1.65)
	c.arc_wall(Vector3.ZERO, 10.2, 8.0, 9.6, [[180.0, 0.62, 7.0, 12.0], [187.6, 0.80, 7.0, 12.0]], 3.0)
	# Наружная стена башни отдельно: мастерская внутри просторнее и выходит за неё.
	var w: Colliders = Colliders.new(self, "outer_walls")
	w.arc_wall(Vector3.ZERO, 3.3, 8.0, 11.5, [[180.0, 0.66, 7.0, 10.3]])
	outer_body = w.done()
	for s: float in [-1.0, 1.0]:
		c.wall(Vector3(-3.35, 8, 0.60 * s), Vector3(-2.05, 8, 0.60 * s), 2.3)
	var doors: Array = [[180.0, 0.62, 7.0, 10.25], [90.0, 0.52, 7.0, 10.1], [180.0, 0.50, 20.55, 22.7]]
	c.arc_wall(Vector3.ZERO, 2.13, 8.0, 24.0, doors, 4.0)
	c.sector(0.0, 2.6, 0.0, 360.0, 8.0)
	c.spiral(0.15, 2.2, STAIR_FROM, STAIR)
	c.cylinder(Vector3(0, 16.0, 0), 0.24, 17.0)
	c.sector(0.15, 2.45, HOLE.y, HOLE.x + 360.0, 24.0)
	c.wall(Colliders.at(0.25, HOLE.x, 24.0), Colliders.at(2.2, HOLE.x, 24.0), 1.1)
	var exit: Array = [[EXIT_DEG, 0.47, 23.0, 25.9]]
	c.arc_wall(Vector3.ZERO, 2.18, 24.0, 26.2, exit, 4.0)
	c.arc_wall(Vector3.ZERO, 2.42, 24.0, 26.2, exit, 4.0)
	c.sector(2.2, 4.7, 0.0, 360.0, 24.0)
	c.arc_wall(Vector3.ZERO, 4.34, 24.0, 26.0, [], 4.0)
	c.cylinder(Harpoon.MOUNT - Vector3.UP * 0.5, 0.56, 1.1)
	# Причал и трап
	c.box(Vector3(-13.2, 1.25, 0), Vector3(7.5, 0.5, 4.7))
	c.wall(Vector3(-16.9, 1.4, 2.15), Vector3(-9.5, 1.4, 2.15), 1.8)
	for s: float in [-1.0, 1.0]:
		c.wall(Vector3(-13.9, 1.4, 0.52 * s), Vector3(-10.2, 8.3, 0.52 * s), 1.6)
	c.wall(Vector3(-16.75, 1.4, -2.3), Vector3(-16.75, 1.4, 2.3), 1.8)
	c.wall(Vector3(-9.6, 1.4, -2.3), Vector3(-9.6, 1.4, 2.3), 1.8)
	c.quad(Vector3(-14.0, 1.42, -0.55), Vector3(-10.78, 8.02, -0.55), Vector3(-10.78, 8.02, 0.55), Vector3(-14.0, 1.42, 0.55))
	c.done()

	var k: Colliders = Colliders.new(self, "card_walls")
	k.arc_wall(Rooms.CARD_AT, 3.28, 0.0, 3.4, [[0.0, 0.52, -1.0, 2.14]], 5.0)
	k.box(Rooms.CARD_AT + Vector3(0, -0.25, 0), Vector3(7.4, 0.5, 7.4))
	for s: float in [-1.0, 1.0]:
		k.wall(Vector3(-2.55, 20.6, 0.5 * s), Vector3(-2.05, 20.6, 0.5 * s), 2.1)
	k.cylinder(Rooms.CARD_AT + Vector3(-0.35, 1.5, 0), 0.98, 3.0)
	k.cylinder(Rooms.CARD_AT + Vector3(Watch.AT.z, 0.55, -Watch.AT.x), 0.27, 1.2)
	card_body = k.done()

	var s2: Colliders = Colliders.new(self, "shop_walls")
	var o: Vector3 = Rooms.SHOP_AT
	s2.box(o + Vector3(0, -0.25, 0), Vector3(6.0, 0.5, 5.6))
	s2.wall(o + Vector3(-2.72, 0, -2.6), o + Vector3(2.72, 0, -2.6), 3.0)
	s2.wall(o + Vector3(-2.72, 0, -2.6), o + Vector3(-2.72, 0, 2.7), 3.0)
	s2.wall(o + Vector3(2.72, 0, -2.6), o + Vector3(2.72, 0, 2.7), 3.0)
	for s: float in [-1.0, 1.0]:
		s2.wall(o + Vector3(0.5 * s, 0, 2.62), o + Vector3(2.75 * s, 0, 2.62), 3.0)
		s2.wall(o + Vector3(0.5 * s, 0, 2.62), o + Vector3(0.5 * s, 0, 3.0), 2.2)
	s2.box(o + Vector3(-0.25, 0.45, -1.10), Vector3(2.6, 0.9, 1.05))
	s2.box(o + Vector3(2.2, 0.5, 1.6), Vector3(1.0, 1.0, 2.1))
	s2.box(o + Vector3(1.6, 0.3, 0.62), Vector3(0.45, 0.6, 0.45))
	s2.box(o + Vector3(-2.60, 1.15, 0.0), Vector3(0.36, 2.3, 4.9))
	s2.box(o + Vector3(-1.42, 1.15, 2.50), Vector3(1.6, 2.3, 0.36))
	s2.box(o + Vector3(2.30, 0.5, -1.95), Vector3(0.9, 1.0, 1.5))
	s2.box(o + Vector3(1.55, 0.5, -2.30), Vector3(0.9, 1.0, 0.7))
	shop_body = s2.done()


## Вещи на плите: приглушённые, ржавые, немного.
func _dress_deck() -> void:
	var put: Array = [
		["barrel_03", 8.6, 215.0, 0.465, 0.3, 0.9], ["barrel_03", 8.9, 208.5, 0.465, 1.4, 0.75], ["barrel_03", 8.0, 209.0, 0.465, 2.2, 1.0],
		["wooden_crate_01", 8.7, 150.0, 0.175, 0.5, 0.6], ["old_military_crate", 8.4, 141.0, 0.0, 0.9, 0.7], ["utility_box_01", 3.95, 235.0, 0.0, 2.35, 0.8],
		["old_tyre", 9.4, 262.0, 0.083, 0.3, 0.6], ["small_lpg_tank", 4.05, 222.0, 0.0, 0.3, 0.8], ["wooden_bucket_01", 4.2, 160.0, 0.0, 1.0, 0.6],
		["lifebuoy", BUOY[0], BUOY[1], BUOY[2], 0.0, 0.5],
	]
	for p: Array in put:
		var n: Node3D = Props.make(p[0], p[5])
		add_child(n)
		n.position = Colliders.at(p[1], p[2], 8.0 + float(p[3]))
		n.rotation.y = p[4]
		if p[0] == "old_tyre":
			n.rotation = Vector3(PI * 0.5, 0, 0)
		if p[0] == "lifebuoy":
			n.basis = Basis(Vector3.UP, deg_to_rad(float(p[2]) - 270.0)) * Basis(Vector3.RIGHT, PI * 0.5)
			_shell_props.append(n)
		else:
			_ground(n)
	for l: Array in WALL_LAMPS:
		var w: Node3D = Props.make("industrial_wall_lamp", 0.6)
		add_child(w)
		w.position = Colliders.at(l[0], l[1], l[2])
		w.rotation.y = deg_to_rad(float(l[1]) + 90.0)
		_shell_props.append(w)


## Мягкая тень там, где вещь касается плиты. Без неё в пасмурную погоду ящики будто парят.
func _ground(n: Node3D) -> void:
	var box: AABB = AABB()
	var first: bool = true
	for m: Node in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var mi: MeshInstance3D = m
		var b: AABB = global_transform.affine_inverse() * mi.global_transform * mi.get_aabb() if n.rotation.x != 0.0 else n.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	if _soft == null:
		_soft = StandardMaterial3D.new()
		_soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soft.albedo_color = Color(0.012, 0.014, 0.016, 0.62)
		_soft.roughness = 1.0
		_soft.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		var img: Image = Image.create_empty(64, 64, true, Image.FORMAT_LA8)
		for y: int in 64:
			for x: int in 64:
				var d: Vector2 = Vector2(maxf(absf(x - 31.5) / 32.0 - 0.62, 0.0), maxf(absf(y - 31.5) / 32.0 - 0.62, 0.0)) / 0.36
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(clampf(1.0 - d.length(), 0.0, 1.0), 1.7)))
		img.generate_mipmaps()
		_soft.albedo_texture = ImageTexture.create_from_image(img)
	var q: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(box.size.x + 0.22, box.size.z + 0.22) / 0.86
	plane.material = _soft
	q.mesh = plane
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	var c: Vector3 = box.get_center()
	q.position = Vector3(c.x, 8.006, c.z) if n.rotation.x != 0.0 else n.transform * Vector3(c.x, 0.0, c.z)
	q.position.y = 8.006
	if n.rotation.x == 0.0:
		q.rotation.y = n.rotation.y


## Тёплые лампы над дверями комнат: ведут внутрь и показывают, где вход.
func _door_lamps() -> void:
	for l: Array in [[90.0, 10.52, 1.0], [180.0, 23.02, 1.25]]:
		var w: Node3D = Props.make("industrial_wall_lamp", 0.6)
		add_child(w)
		w.position = Colliders.at(2.08, l[0], l[1])
		w.rotation.y = deg_to_rad(float(l[0]) - 90.0)
		_hidden_inside.append(w)
		var o: OmniLight3D = OmniLight3D.new()
		o.light_color = Color("#ffbd7c")
		o.light_energy = l[2]
		o.omni_range = 4.2
		o.omni_attenuation = 1.2
		o.light_cull_mask = 2
		o.position = Colliders.at(1.78, l[0], float(l[1]) - 0.12)
		add_child(o)
		_hidden_inside.append(o)


## Ремонт: целые стёкла фонаря, ровные перила, препятствия вокруг новых механизмов.
func improve(state: GameState) -> void:
	var key: Array = [Upgrades.level(state, "light.generator"), Upgrades.level(state, "light.searchlights"), Upgrades.level(state, "light.radar"), Upgrades.level(state, "light.dock")]
	if key == _built:
		return
	_built = key
	if gear_body:
		gear_body.queue_free()
	var c: Colliders = Colliders.new(self, "gear_walls")
	c.cylinder(Colliders.at(6.9, 133.0, 8.6), 0.95, 1.3)
	if key[0] >= 3:
		c.cylinder(Colliders.at(6.7, 108.0, 8.6), 0.95, 1.3)
	for i: int in key[1]:
		c.cylinder(Colliders.at(4.12, [128.0, 52.0, 162.0, 18.0][i], 24.7), 0.16, 1.5)
	if key[2] >= 1:
		c.cylinder(Vector3(-1.22, 24.6, -4.02), 0.20, 1.3)
	if key[3] >= 4:
		c.box(Vector3(-15.0, 1.27, -4.02), Vector3(3.8, 0.5, 3.2))
		c.wall(Vector3(-16.85, 1.4, -5.55), Vector3(-13.15, 1.4, -5.55), 1.8)
		for x: float in [-16.85, -13.15]:
			c.wall(Vector3(x, 1.4, -5.55), Vector3(x, 1.4, -2.3), 1.8)
	gear_body = c.done()
	_dock_side(key[3] >= 4)


## Дальний бортик причала: у большого причала в нём проход на новую половину.
func _dock_side(open: bool) -> void:
	if dock_body:
		dock_body.queue_free()
	var c: Colliders = Colliders.new(self, "dock_side")
	if open:
		c.wall(Vector3(-13.1, 1.4, -2.15), Vector3(-9.5, 1.4, -2.15), 1.8)
	else:
		c.wall(Vector3(-16.9, 1.4, -2.15), Vector3(-9.5, 1.4, -2.15), 1.8)
	dock_body = c.done()


## Другая отделка стен: своя оболочка вместо каменной. Тень остаётся от камня. Пустое имя: родной камень.
func set_walls(id: String, map: Dictionary) -> void:
	if id != "" and _skins.is_empty():
		var src: Node3D = (load("res://assets/models/walls.glb") as PackedScene).instantiate()
		add_child(src)
		for n: Node in src.get_children():
			var s: GeometryInstance3D = n
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.layers = 0
			_skins[str(n.name)] = s
	var stone: GeometryInstance3D = model.find_child("tower_out", true, false)
	var next: GeometryInstance3D = _skins.get(id, stone)
	for s: GeometryInstance3D in _skins.values():
		s.visible = s == next
	if next != stone:
		var mi: MeshInstance3D = next
		for i: int in mi.mesh.get_surface_count():
			var src_id: String = mi.mesh.surface_get_material(i).resource_name
			mi.set_surface_override_material(i, Materials.get_mat(map.get(src_id, src_id)))
	next.layers = _shell[0].layers
	if _shell[0] != next:
		_shell[0].layers = 0
	_shell[0] = next


## Прячет наружную кладку, пока видна комната: изнутри комнаты просторнее башни. Тень от кладки остаётся.
func _set_shell(on: bool) -> void:
	for n: GeometryInstance3D in _shell:
		# Копия для тени лежит внутри узла, поэтому прячем не узел, а только его слой.
		n.layers = 8 if on else 0
	for n: Node3D in _shell_props:
		n.visible = on


## Наружная кладка на своём слое: лампы в колодце её не просвечивают.
func mark_shell() -> void:
	for n: GeometryInstance3D in _shell:
		n.layers = 8


## card, shop: видна ли комната. sealed: игрок внутри и дверь закрыта, остального маяка не видно.
func show_rooms(card: bool, shop: bool, sealed: bool) -> void:
	var key: int = int(card) + int(shop) * 2 + int(sealed) * 4
	if key == _shown:
		return
	_shown = key
	_set_shell(not (card or shop))
	for n: Node3D in _hidden_inside:
		n.visible = not sealed
	card_body.process_mode = Node.PROCESS_MODE_INHERIT if card else Node.PROCESS_MODE_DISABLED
	shop_body.process_mode = Node.PROCESS_MODE_INHERIT if shop else Node.PROCESS_MODE_DISABLED
	outer_body.process_mode = Node.PROCESS_MODE_DISABLED if shop else Node.PROCESS_MODE_INHERIT


## Двери комнат открываются сами, когда смотритель подходит. Возвращает, насколько открыта.
func swing(id: String, near: bool, delta: float) -> float:
	var d: Dictionary = doors[id]
	var was: float = d["open"]
	if near and not d["want"]:
		door_moved.emit(id, true)
	elif d["want"] and not near:
		door_moved.emit(id, false)
	d["want"] = near
	d["open"] = move_toward(was, 1.0 if near else 0.0, delta * (2.6 if near else 1.7))
	if d["open"] != was:
		(d["node"] as Node3D).rotation.y = float(d["turn"]) * smoothstep(0.0, 1.0, float(d["open"]))
	return d["open"]


func shut(id: String) -> void:
	doors[id]["want"] = false
	doors[id]["open"] = 0.0
	(doors[id]["node"] as Node3D).rotation.y = 0.0

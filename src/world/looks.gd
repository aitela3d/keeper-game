class_name Looks
extends Node
## Надевает отделку на маяк, орудия и комнаты. Верстак примеряет её до покупки.

const HOME: String = "res://assets/models/home.glb"

var main: Node
var _now: Dictionary = {}
var _made: Dictionary = {}
var _home: Dictionary = {}
var _glow: OmniLight3D


func all(state: GameState) -> void:
	for id: String in Data.decor.slots:
		put(id, Data.decor.worn(state, id))


func put(slot: String, id: String) -> void:
	if _now.get(slot, "") == id:
		return
	_now[slot] = id
	var s: Dictionary = Data.decor.slots[slot]
	var o: Dictionary = Data.decor.option(slot, id)
	var map: Dictionary = o.get("map", {})
	for place: Array in s["on"]:
		_paint(_root(place[0]), place[1], _keys(s), map, place[0] != "station")
	if slot == "walls":
		main.station.set_walls(o.get("skin", ""), map)
		return
	for n: Node3D in _made.get(slot, []):
		n.visible = false
	for other: Dictionary in s["options"]:
		for name_: String in other.get("hide", []):
			var h: Node3D = main.rooms.shop.find_child(name_, false, false)
			if h:
				h.visible = not (o.get("hide", []) as Array).has(name_)
	if slot == "stove" and _glow:
		_glow.visible = o.has("glow")
	if o.is_empty():
		return
	var show: Array[Node3D] = []
	if o.has("prop"):
		show.append(_prop(slot, o["prop"]))
	if o.has("skin"):
		for name_: String in (o["skin"] if o["skin"] is Array else [o["skin"]]):
			var n: Node3D = _piece(name_)
			_paint(n, ["*"], {}, map, true)
			show.append(n)
	if o.has("glow"):
		_light(o["glow"])
	for n: Node3D in show:
		n.visible = true
	_made[slot] = show


## Все материалы, которые этот слот вообще умеет менять: остальные чужие.
static func _keys(s: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for o: Dictionary in s["options"]:
		for k: String in o.get("map", {}):
			out[k] = true
	return out


func _root(id: String) -> Node:
	match id:
		"harpoon": return main.harpoon
		"rifle": return main.rifle
		"shop": return main.rooms.shop
		"card": return main.rooms.card
	return main.station


## Пустой keys: красить всё.
static func _paint(root: Node, names: Array, keys: Dictionary, map: Dictionary, local: bool) -> void:
	for n: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		if not n is MeshInstance3D or not names.any(func(p: String) -> bool: return str(n.name).match(p)):
			continue
		var mi: MeshInstance3D = n
		for i: int in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			if src and (keys.is_empty() or keys.has(src.resource_name)):
				mi.set_surface_override_material(i, Materials.get_mat(map.get(src.resource_name, src.resource_name), local))


func _piece(id: String) -> Node3D:
	if _home.is_empty():
		var kit: Node = (load(HOME) as PackedScene).instantiate()
		for n: Node in kit.get_children():
			kit.remove_child(n)
			n.owner = null
			(n as Node3D).visible = false
			main.rooms.shop.add_child(Rooms._own(n))
			_home[str(n.name)] = n
		kit.free()
	return _home[id]


func _prop(slot: String, p: Array) -> Node3D:
	var key: String = slot + "." + str(p[0])
	if not _home.has(key):
		_piece("rug")
		var n: Node3D = Props.make(p[0], 0.1)
		main.rooms.shop.add_child(Rooms._own(n))
		n.position = Vector3(p[1][0], p[1][1], p[1][2])
		n.rotation.y = deg_to_rad(p[2])
		n.scale = Vector3.ONE * float(p[3])
		_home[key] = n
	return _home[key]


func _light(at: Array) -> void:
	if _glow == null:
		_glow = main.rooms._omni(main.rooms.shop, Vector3(at[0], at[1], at[2]), "#ff8a3c", 0.9, 2.2)
	_glow.visible = true

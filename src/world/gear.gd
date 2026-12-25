class_name Gear
extends Node3D
## Купленные улучшения на моделях: что показать, что спрятать, как новая деталь встаёт на место.

signal settled(at: Vector3)

## Показывать только текущий уровень, прежняя деталь уступает место.
const SINGLE: Array[String] = ["harpoon.rope", "harpoon.tip", "harpoon.sight", "rifle.barrel", "rifle.bolt", "rifle.sight", "rifle.stock", "rifle.magazine", "fishing.rod", "fishing.reel"]
## Часть орудия, к которой крепится деталь. Остальное сидит на люльке.
const HOLD: Dictionary = {"barrel": "barrel", "barrel_3": "pitch", "barrel_4": "pitch", "barrel_5_shield": "pitch", "winch_3": "drum", "winch_5": "drum", "rope": "drum", "tip": "spear", "rope_2_roller": "pitch", "rope_4_roller": "pitch", "rope_5_roller": "pitch"}

var gun: Harpoon
var station: Station
## "harpoon.barrel" -> {уровень: [узлы]}
var _nodes: Dictionary = {}
var _moving: Array[Dictionary] = []
var radar_ants: Array[Node3D] = []
var heads: Array[Node3D] = []
var screen: MeshInstance3D


func _ready() -> void:
	_mount_gun()
	_mount_light()


func _mount_gun() -> void:
	var model: Node3D = (load("res://assets/models/upg_harpoon.glb") as PackedScene).instantiate()
	Materials.dress(model, true)
	var spear: Node3D = gun.part("spear")
	_move(gun.part("tip_0"), spear, true)
	note("harpoon.tip", 0, gun.part("tip_0"))
	for n: Node in model.get_children():
		var id: String = n.name
		var kind: String = id.get_slice("_", 0)
		var hold: String = HOLD.get(id, HOLD.get(kind, "pitch"))
		var at: Vector3 = (n as Node3D).position
		model.remove_child(n)
		n.owner = null
		gun.part(hold).add_child(n)
		(n as Node3D).position = at - _origin(hold)
		note("harpoon." + kind, int(id.get_slice("_", 1)), n)
	model.free()
	gun.renew_shot()


## Начало координат части орудия относительно люльки.
func _origin(hold: String) -> Vector3:
	return Vector3.ZERO if hold == "pitch" else gun.rest(hold)


func _move(n: Node3D, to: Node3D, zero: bool) -> void:
	n.get_parent().remove_child(n)
	n.owner = null
	to.add_child(n)
	if zero:
		n.position = Vector3.ZERO


func _mount_light() -> void:
	var model: Node3D = (load("res://assets/models/upg_light.glb") as PackedScene).instantiate()
	add_child(model)
	Materials.dress(model)
	for n: Node in model.get_children():
		var id: String = n.name
		if id == "radar_screen":
			screen = n
		if id.ends_with("_ant"):
			radar_ants.append(n)
		if id.ends_with("_head"):
			heads.append(n)
		note("light." + id.get_slice("_", 0), int(id.get_slice("_", 1)) if id != "radar_screen" else 1, n)


func note(item: String, level: int, n: Node3D) -> void:
	if not _nodes.has(item):
		_nodes[item] = {}
	if not _nodes[item].has(level):
		_nodes[item][level] = []
	(_nodes[item][level] as Array).append(n)


## Добавляет узлы из других моделей: мастерская, рыбалка, винтовка.
func adopt(root: Node3D, prefix: String) -> void:
	for n: Node in root.get_children():
		if not n is Node3D:
			continue
		var id: String = n.name
		var lv: String = id.get_slice("_", 1)
		if lv.is_valid_int():
			note(prefix + id.get_slice("_", 0), int(lv), n)


func nodes(item: String, level: int) -> Array:
	return _nodes.get(item, {}).get(level, [])


func refresh(state: GameState) -> void:
	for item: String in _nodes:
		var have: int = Upgrades.level(state, item)
		var single: bool = item in SINGLE
		for lv: int in _nodes[item]:
			for n: Node3D in _nodes[item][lv]:
				n.visible = lv == have if single and not String(n.name).ends_with("_roller") else lv <= have
	gun.renew_shot()


## Новая деталь прилетает и встаёт на место с лязгом.
func assemble(item: String, level: int, from: Vector3) -> void:
	for n: Node3D in nodes(item, level):
		_moving.append({"node": n, "home": n.position, "turn": n.rotation, "t": 0.0, "from": n.get_parent_node_3d().global_basis.inverse() * from})
	if nodes(item, level).is_empty():
		settled.emit(global_position)


func busy() -> bool:
	return not _moving.is_empty()


func _process(delta: float) -> void:
	for i: int in range(_moving.size() - 1, -1, -1):
		var m: Dictionary = _moving[i]
		m["t"] = float(m["t"]) + delta / 0.85
		var n: Node3D = m["node"]
		var t: float = clampf(m["t"], 0.0, 1.0)
		# Подлёт, короткая остановка у места и резкая посадка.
		var k: float = lerpf(1.0, 0.16, smoothstep(0.0, 0.62, t)) if t < 0.72 else 0.16 * (1.0 - pow((t - 0.72) / 0.28, 3.0))
		n.position = (m["home"] as Vector3) + (m["from"] as Vector3) * k
		n.rotation = (m["turn"] as Vector3) + Vector3(0.10, 0.22, -0.08) * maxf(k - 0.16, 0.0)
		if t >= 1.0:
			n.position = m["home"]
			n.rotation = m["turn"]
			var at: Vector3 = n.global_position
			_moving.remove_at(i)
			if _moving.is_empty():
				settled.emit(at)
	for a: Node3D in radar_ants:
		if a.is_visible_in_tree():
			a.rotate_y(delta * 0.9)

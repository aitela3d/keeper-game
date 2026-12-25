class_name Shelves
extends Node3D
## Полки мастерской: первый экземпляр каждой находки встаёт на своё место, лучший заменяет прежний.

## Место: точка на полке и поворот. Ряды задаёт модель стеллажей.
const ROWS: Array[float] = [0.36, 0.78, 1.20, 1.62, 2.04]
const STEP: float = 0.30
const SIZE: float = 0.255

var _own: Dictionary = {}


## Места по порядку журнала: сначала левая стена, потом стена у входа.
static func place(i: int) -> Transform3D:
	var side: int = 16
	var row: int
	if i < side * ROWS.size():
		row = i / side
		return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.60, ROWS[ROWS.size() - 1 - row], -2.28 + STEP * (i % side)))
	i -= side * ROWS.size()
	row = i / 5
	return Transform3D(Basis(Vector3.UP, PI), Vector3(-2.02 + STEP * (i % 5), ROWS[ROWS.size() - 1 - row], 2.50))


func refresh(state: GameState) -> void:
	for i: int in Data.all_finds.size():
		var f: Dictionary = Data.all_finds[i]
		if not state.collection.has(f["id"]) or Data.model_path(f) == "":
			continue
		var cond: int = int(state.collection[f["id"]]["best_condition"])
		if _own.has(f["id"]) and _own[f["id"]]["cond"] == cond:
			continue
		if _own.has(f["id"]):
			(_own[f["id"]]["node"] as Node3D).queue_free()
		var n: Node3D = _make(f, cond)
		add_child(n)
		n.transform = place(i) * n.transform
		_own[f["id"]] = {"node": n, "cond": cond}


func _make(f: Dictionary, cond: int) -> Node3D:
	var hold: Node3D = Node3D.new()
	var model: Node3D = Props.make_find(f, [1.0, 0.7, 0.35, 0.0][cond])
	hold.add_child(model)
	if f.get("lie", false) and f["group"] != "cargo":
		model.rotation.x = PI * 0.5
	else:
		model.rotation = Props.show_turn(f)
	var b: AABB = Props.bounds(hold)
	var long: float = maxf(b.size.x, maxf(b.size.y, b.size.z * 0.9))
	# Крупное на полке стоит уменьшенным, мелкое почти в свой размер.
	var k: float = SIZE * lerpf(0.72, 1.0, clampf(long / 0.9, 0.0, 1.0)) / maxf(long, 0.01)
	k = minf(k, 0.30 / maxf(b.size.z, 0.01))
	k = minf(k, 0.33 / maxf(b.size.y, 0.01))
	var c: Vector3 = b.get_center()
	model.position -= Vector3(c.x, b.position.y, c.z)
	hold.scale = Vector3.ONE * k
	hold.rotation.y = sin(float(hash(f["id"]) % 100)) * 0.25
	for m: Node in hold.find_children("*", "VisualInstance3D", true, false):
		(m as VisualInstance3D).layers = 4
		if m is GeometryInstance3D:
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return hold

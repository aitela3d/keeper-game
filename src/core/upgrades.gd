class_name Upgrades
extends RefCounted
## Прокачка: что куплено, что можно купить, какими стали числа. Сменные детали тоже меняют числа.

var items: Array = []
var by_id: Dictionary = {}
var branches: Array = []
var endless: Dictionary = {}
var _parts: Dictionary = {}


func _init(table: Dictionary, finds_by_id: Dictionary) -> void:
	items = table["items"]
	branches = table["branches"]
	endless = table["endless"]
	for it: Dictionary in items:
		by_id[it["id"]] = it
	for id: String in finds_by_id:
		if (finds_by_id[id] as Dictionary).has("slot"):
			_parts[id] = finds_by_id[id]


static func level(state: GameState, id: String) -> int:
	return int(state.upgrades.get(id, 0))


func total(state: GameState) -> int:
	var n: int = 0
	for it: Dictionary in items:
		n += level(state, it["id"])
	return n


func count_all() -> int:
	var n: int = 0
	for it: Dictionary in items:
		n += (it["levels"] as Array).size()
	return n


## Следующий уровень или пустой словарь, если всё куплено.
func next(state: GameState, id: String) -> Dictionary:
	if id == endless["id"]:
		if total(state) < count_all():
			return {}
		var n: int = level(state, id)
		return {"name": T.t("%s, уровень %d") % [T.t(endless["name"]), n + 1], "text": endless["text"], "price": roundi(float(endless["price"]) * pow(float(endless["grow"]), n)), "after": 0}
	var levels: Array = by_id[id]["levels"]
	var at: int = level(state, id)
	return levels[at] if at < levels.size() else {}


## Почему пока нельзя: "" можно, "done" всё куплено, "needs", "after", "scrap".
func barrier(state: GameState, id: String) -> String:
	var n: Dictionary = next(state, id)
	if n.is_empty():
		return "done"
	var needs: String = by_id[id].get("needs", "") if by_id.has(id) else ""
	if needs != "" and level(state, needs) < 1:
		return "needs"
	if total(state) < int(n["after"]):
		return "after"
	return "" if state.scrap >= int(n["price"]) else "scrap"


func buy(state: GameState, id: String) -> bool:
	if barrier(state, id) != "":
		return false
	state.scrap -= int(next(state, id)["price"])
	state.upgrades[id] = level(state, id) + 1
	return true


## Все текущие числа одним словарём.
func stats(state: GameState) -> Dictionary:
	var out: Dictionary = {}
	for it: Dictionary in items:
		var at: int = level(state, it["id"])
		for key: String in it["stats"]:
			var row: Array = it["stats"][key]
			out[key] = float(row[mini(at, row.size() - 1)])
	for slot: String in state.fitted:
		var part: Dictionary = _parts.get(state.fitted[slot], {})
		for key: String in part.get("mods", {}):
			out[key] = float(out[key]) * float(part["mods"][key])
	out["bought"] = float(total(state))
	out["r_rounds"] = roundf(out["r_rounds"])
	out["beyond"] = float(level(state, endless["id"]))
	out["rifle"] = 1.0 if level(state, "rifle.barrel") > 0 else 0.0
	return out


## Ставит найденную деталь на место, пустая строка снимает.
func fit(state: GameState, slot: String, id: String) -> bool:
	if id == "":
		state.fitted.erase(slot)
		return true
	if not _parts.has(id) or _parts[id]["slot"] != slot or not state.collection.has(id):
		return false
	state.fitted[slot] = id
	return true


func parts_for(slot: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in _parts:
		if _parts[id]["slot"] == slot:
			out.append(_parts[id])
	return out

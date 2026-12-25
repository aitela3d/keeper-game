class_name Decor
extends RefCounted
## Отделка за монеты: что есть, сколько стоит, что надето. Силы не даёт, купленное остаётся навсегда.

var groups: Array = []
var slots: Dictionary = {}


func _init(table: Dictionary) -> void:
	groups = table["groups"]
	for g: Dictionary in groups:
		for s: Dictionary in g["slots"]:
			slots[s["id"]] = s


func option(slot: String, id: String) -> Dictionary:
	for o: Dictionary in slots.get(slot, {}).get("options", []):
		if o["id"] == id:
			return o
	return {}


func count() -> int:
	var n: int = 0
	for s: Dictionary in slots.values():
		n += (s["options"] as Array).size()
	return n


## Обычный вид есть у всех и ничего не стоит.
func owned(s: GameState, slot: String, id: String) -> bool:
	return id == "" or s.looks.has(slot + "." + id)


func worn(s: GameState, slot: String) -> String:
	var id: String = s.worn.get(slot, "")
	return id if id != "" and owned(s, slot, id) and not option(slot, id).is_empty() else ""


func buy(s: GameState, slot: String, id: String) -> bool:
	var o: Dictionary = option(slot, id)
	if o.is_empty() or owned(s, slot, id) or s.coins < int(o["price"]):
		return false
	s.coins -= int(o["price"])
	s.looks.append(slot + "." + id)
	s.worn[slot] = id
	return true


func wear(s: GameState, slot: String, id: String) -> bool:
	if not slots.has(slot) or not owned(s, slot, id):
		return false
	if id == "":
		s.worn.erase(slot)
	else:
		s.worn[slot] = id
	return true

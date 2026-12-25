class_name FindsTable
extends RefCounted
## Выбор находок: что приплывает, что клюёт, сколько весит и в каком состоянии.

var _finds: Array[Dictionary]
var _conditions: Array
var _rng: RandomNumberGenerator
var _fade: float
## Погода и события: множители групп и доля ночных странных находок днём.
var mood: Dictionary = {}
var veil: float = 0.0


func _init(finds: Array[Dictionary], conditions: Array, rng: RandomNumberGenerator, fade_old: float = 1.0) -> void:
	_finds = finds
	_conditions = conditions
	_rng = rng
	_fade = fade_old


## Может ли находка появиться при таких условиях.
func fits(f: Dictionary, src: String, phase: String, st: Dictionary) -> bool:
	if str(f.get("src", "drift")) != src:
		return false
	if not (f["time"] as Array).has(phase) and not (veil > 0.0 and str(f["group"]) == "strange"):
		return false
	if int(f.get("tier", 0)) > int(st.get("tier", 0)):
		return false
	if int(f.get("after", 0)) > int(st.get("bought", 999)):
		return false
	if f.has("needs") and float(st.get("rifle", 0.0)) <= 0.0:
		return false
	return float(f["kg"][0]) <= float(st.get("fish_kg" if src == "rod" else "max_kg", 1e9))


## Описание находки: id, kg, condition (номер состояния), scrap. st: числа из Upgrades.stats.
func roll(phase: String, rare: float, avoid: Array[String] = [], src: String = "drift", st: Dictionary = {}, known: Dictionary = {}) -> Dictionary:
	var total: float = 0.0
	var pool: Array[Dictionary] = []
	var weights: Array[float] = []
	var tier: int = int(st.get("tier", 0))
	for f: Dictionary in _finds:
		if not fits(f, src, phase, st):
			continue
		var w: float = f["weight"]
		if w < 10.0:
			w *= rare
		w *= float(mood.get(f["group"], 1.0))
		if not (f["time"] as Array).has(phase):
			w *= veil
		w *= pow(_fade, tier - int(f.get("tier", 0)))
		if avoid.has(f["id"]):
			w *= 0.2
		# Сменная деталь нужна в одном экземпляре, повторы попадаются редко.
		if str(f["group"]) == "parts" and known.has(f["id"]):
			w *= 0.15
		pool.append(f)
		weights.append(w)
		total += w
	if pool.is_empty():
		return {}
	var r: float = _rng.randf() * total
	for i: int in pool.size():
		r -= weights[i]
		if r <= 0.0:
			return make(pool[i], st)
	return make(pool[-1], st)


func make(find: Dictionary, st: Dictionary = {}) -> Dictionary:
	var kg_range: Array = find["kg"]
	# Большинство находок средние, рекордные встречаются редко.
	var k: float = (_rng.randf() + _rng.randf() + _rng.randf() * _rng.randf()) / 3.0
	var top: float = minf(float(kg_range[1]), maxf(float(st.get("fish_kg" if str(find.get("src", "")) == "rod" else "max_kg", 1e9)), float(kg_range[0])))
	var beyond: float = float(st.get("beyond", 0.0))
	var kg: float = snappedf(lerpf(kg_range[0], top, k) * (1.0 + 0.05 * beyond), 0.1)
	var cond: int = roll_condition()
	var scrap: float = float(find["scrap"]) * float(_conditions[cond]["scrap"]) * lerpf(0.8, 1.3, k) * float(st.get("scrap_k", 1.0)) * (1.0 + 0.045 * beyond)
	return {"id": find["id"], "kg": maxf(kg, 0.1), "condition": cond, "scrap": maxi(1, roundi(scrap))}


func roll_condition() -> int:
	var total: float = 0.0
	for c: Dictionary in _conditions:
		total += c["weight"]
	var r: float = _rng.randf() * total
	for i: int in _conditions.size():
		r -= _conditions[i]["weight"]
		if r <= 0.0:
			return i
	return 0

class_name CreatureTable
extends RefCounted
## Кто приходит: зависит от времени суток, рычага и силы лампы.
## Часть заглядывает раньше срока. Виды чередуются: кто приходил недавно, пропускает очередь, незнакомый приходит охотнее.


static func fits(c: Dictionary, when: String, lever: int, tier: int, ahead: int = 0) -> bool:
	var own: int = int(c["tier"])
	return str(c["time"]) == when and int(c["from_level"]) <= lever and own <= tier + (0 if c.get("giant", false) else ahead)


## cfg: раздел guests из balance.json. recent: кто приходил последними, свежий в конце. known: кого уже прогоняли.
static func weight(c: Dictionary, tier: int, cfg: Dictionary, known: Dictionary) -> float:
	var over: int = int(c["tier"]) - tier
	var w: float = float(c["weight"]) * pow(float(cfg["ahead_k"]) if over > 0 else float(cfg["old_k"]), absi(over))
	if not known.has(c["id"]):
		w *= float(cfg["new_k"])
	return w


static func pick(list: Array, when: String, lever: int, tier: int, rng: RandomNumberGenerator, cfg: Dictionary, recent: Array = [], known: Dictionary = {}) -> Dictionary:
	var total: float = 0.0
	var pool: Array[Dictionary] = []
	var weights: Array[float] = []
	for c: Dictionary in list:
		if fits(c, when, lever, tier, int(cfg["ahead"])):
			pool.append(c)
	# Последние приходившие отдыхают: из пяти видов три, из десяти шесть.
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return recent.rfind(a["id"]) < recent.rfind(b["id"]))
	var rest: int = roundi(pool.size() * float(cfg["rest"]))
	while rest > 0 and pool.size() > 1 and recent.has(pool[-1]["id"]):
		pool.pop_back()
		rest -= 1
	for c: Dictionary in pool:
		weights.append(weight(c, tier, cfg, known))
		total += weights[-1]
	var r: float = rng.randf() * total
	for i: int in pool.size():
		r -= weights[i]
		if r <= 0.0:
			return pool[i]
	return pool[-1] if not pool.is_empty() else {}


## Память о последних приходивших, лежит в сохранении.
static func remember(recent: Array, id: String, cfg: Dictionary) -> void:
	recent.append(id)
	while recent.size() > int(cfg["memory"]):
		recent.pop_front()

class_name Deeds
extends RefCounted
## Ранги и достижения. Всё выводится из счётчиков прогресса, поэтому ничего нельзя потерять или пропустить.

var ranks: Dictionary
var list: Array = []
var groups: Dictionary = {}
var _groups_of: Dictionary = {}
var _night: Dictionary = {}
var _branch_of: Dictionary = {}


## finds, beasts, upgrades: таблицы игры, нужны для счёта видов и веток.
func _init(rank_table: Dictionary, deed_table: Dictionary, more: Array, finds: Array, beasts: Array, items: Array) -> void:
	ranks = rank_table
	groups = deed_table["groups"]
	list = (deed_table["list"] as Array) + more
	for f: Dictionary in finds:
		_groups_of[f["id"]] = f["group"]
	for c: Dictionary in beasts:
		_night[c["id"]] = c["time"]
	for it: Dictionary in items:
		_branch_of[it["id"]] = it["branch"]


func value(s: GameState, key: String) -> float:
	var a: String = key.get_slice(":", 0)
	var b: String = key.get_slice(":", 1) if key.contains(":") else ""
	match a:
		"catches": return float(s.records["catches"])
		"kinds": return float(s.collection.keys().filter(func(id: String) -> bool: return b == "" or _groups_of.get(id, "") == b).size())
		"beasts":
			var n: int = 0
			for id: String in s.creatures:
				if b == "":
					n += int(s.creatures[id])
				elif _night.get(id, "") == b:
					n += 1
			return n
		"bought", "branch":
			var n: int = 0
			for id: String in s.upgrades:
				if _branch_of.has(id) and (b == "" or _branch_of[id] == b):
					n += int(s.upgrades[id])
			return n
		"watches": return s.watches
		"looks": return s.looks.size()
		"events": return s.events.size()
		"record": return float(s.records.get(b, 0.0))
		"stat": return s.stat(b)
		"set": return float((s.stats.get(b, {}) as Dictionary).size()) if s.stats.get(b, {}) is Dictionary else 0.0
		"story": return float(s.story.get(b, 0))
		"have": return float(s.collection.has(b))
	push_error("Неизвестное условие " + key)
	return 0.0


## Насколько выполнено: 0..1 по самому отстающему условию.
func progress(s: GameState, d: Dictionary) -> float:
	var k: float = 1.0
	for key: String in d["need"]:
		k = minf(k, value(s, key) / float(d["need"][key]))
	return clampf(k, 0.0, 1.0)


func xp(s: GameState) -> int:
	var g: Dictionary = ranks["gain"]
	return int(float(s.records["catches"]) * float(g["catch"]) + s.collection.size() * float(g["kind"]) + value(s, "beasts") * float(g["creature"]) \
		+ value(s, "bought") * float(g["bought"]) + s.watches * float(g["watch"]) + s.achievements.size() * float(g["deed"]) + s.xp)


## Ранг с единицы. После двадцатого продолжается без конца.
func rank(points: int) -> int:
	var from: Array = ranks["from"]
	var n: int = 0
	while n < from.size() and points >= int(from[n]):
		n += 1
	if n < from.size():
		return maxi(n, 1)
	return n + int((points - int(from[-1])) / float(ranks["endless"]["step"]))


func need(n: int) -> int:
	var from: Array = ranks["from"]
	return int(from[n - 1]) if n <= from.size() else int(from[-1]) + (n - from.size()) * int(ranks["endless"]["step"])


func rank_name(n: int) -> String:
	var names: Array = ranks["names"]
	return T.t(names[n - 1]) if n <= names.size() else T.t("%s, %d-й") % [T.t(ranks["endless"]["name"]), n - names.size()]


func rank_coins(n: int) -> int:
	var coins: Array = ranks["coins"]
	return int(coins[n - 1]) if n <= coins.size() else int(ranks["endless"]["coins"])


## Выдаёт всё заслуженное. Возвращает новости по порядку: {kind, name, text, coins}.
func settle(s: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in list:
		if not s.achievements.has(d["id"]) and progress(s, d) >= 1.0:
			s.achievements[d["id"]] = roundf(s.played_seconds)
			_pay(s, int(d["coins"]))
			out.append({"kind": "deed", "name": d["name"], "text": d["text"], "coins": int(d["coins"])})
	var now: int = rank(xp(s))
	for n: int in range(maxi(int(s.stat("rank")), 1) + 1, now + 1):
		s.stats["rank"] = n
		_pay(s, rank_coins(n))
		out.append({"kind": "rank", "name": rank_name(n), "text": "", "coins": rank_coins(n)})
	return out


func _pay(s: GameState, coins: int) -> void:
	s.coins += coins
	s.bump("coins", coins)

class_name GameState
extends RefCounted
## Прогресс игрока. Ничего из записанного сюда не уменьшается без покупки.

var version: int = 2
var scrap: int = 0
var coins: int = 0
var lamp_level: int = 1
var played_seconds: float = 0.0
var clock_minutes: float = -1.0
var day_index: int = 0
var weather: String = ""
## Секунд без каждого вида погоды.
var weather_away: Dictionary = {}
## id находки -> {count, best_kg, best_condition}
var collection: Dictionary = {}
var creatures: Dictionary = {}
var records: Dictionary = {"kg": 0.0, "kg_id": "", "shot_m": 0.0, "catches": 0}
## Купленные улучшения: id -> уровень. Надетые сменные детали: место -> id.
var upgrades: Dictionary = {}
var fitted: Dictionary = {}
## Улов в ящике на причале, ждёт отправки подъёмником.
var box: Array = []
## Когда сети проверяли в последний раз, секунды с 1970 года.
var nets_at: float = 0.0
## Тяжёлые патроны с верстака, расходуются первыми.
var heavy: int = 0
## Счётчики для достижений и журнала.
var stats: Dictionary = {}
var achievements: Dictionary = {}
var xp: int = 0
var watches: int = 0
var watch_day: int = -1
## Внешний вид: куплено и надето.
var looks: Array = []
var worn: Dictionary = {}
var story: Dictionary = {}
var events: Dictionary = {}
## Секунд игры до следующего редкого события, −1: ещё не назначено.
var event_wait: float = -1.0
## План прихода чудищ на эту ночь или день и кто приходил последними.
var visits: Dictionary = {}
var recent: Array = []
## Уже показанные подсказки: каждая появляется в игре один раз.
var told: Dictionary = {}


## Записывает добычу и говорит, что в ней особенного.
func add_find(roll: Dictionary, shot_m: float = 0.0) -> Dictionary:
	var id: String = roll["id"]
	var kg: float = roll["kg"]
	var cond: int = roll["condition"]
	var is_new: bool = not collection.has(id)
	var entry: Dictionary = collection.get(id, {"count": 0, "best_kg": 0.0, "best_condition": 0})
	var best: bool = not is_new and kg > float(entry["best_kg"])
	entry["count"] = int(entry["count"]) + 1
	entry["best_kg"] = maxf(entry["best_kg"], kg)
	entry["best_condition"] = maxi(entry["best_condition"], cond)
	collection[id] = entry
	if is_new:
		entry["at"] = roundf(played_seconds)
	earn(int(roll["scrap"]))
	records["catches"] = int(records["catches"]) + 1
	records["shot_m"] = maxf(records["shot_m"], shot_m)
	if kg > float(records["kg"]):
		records["kg"] = kg
		records["kg_id"] = id
	return {"new": is_new, "best": best}


func add_creature(id: String, reward: int) -> void:
	creatures[id] = int(creatures.get(id, 0)) + 1
	earn(reward)


## Подсказка показывается один раз за игру: true, если эту ещё не видели.
func tell(id: String) -> bool:
	if told.has(id):
		return false
	told[id] = true
	return true


## В сохранении прежних версий списка подсказок нет: что уже сделано, тому учить не нужно.
func _guess_told() -> void:
	for row: Array in [["gun", records["catches"]], ["bite", stat("rod_fish")], ["reel", stat("rod_fish")], ["theft", stat("stolen")], ["watch", watches], ["afford", upgrades.size()]]:
		if float(row[1]) > 0.0:
			told[row[0]] = true


func earn(amount: int) -> void:
	scrap += maxi(0, amount)
	bump("scrap", maxi(0, amount))


func bump(key: String, by: float = 1.0) -> void:
	stats[key] = float(stats.get(key, 0.0)) + by


func peak(key: String, value: float) -> bool:
	if value <= float(stats.get(key, 0.0)):
		return false
	stats[key] = value
	return true


## Самый дальний выстрел из любого оружия, метры.
func longest() -> float:
	return maxf(records["shot_m"], stat("far"))


func stat(key: String) -> float:
	return float(stats.get(key, 0.0))


## Чудище забирает из ящика до трети улова, не больше трёх вещей. Редкое (keep) не трогает.
func steal(keep: Callable) -> Array:
	var can: Array = []
	for i: int in range(box.size() - 1, -1, -1):
		if not keep.call(box[i]):
			can.append(i)
	var out: Array = []
	for i: int in can.slice(0, clampi(ceili(box.size() / 3.0), 1, 3)):
		out.append(box[i])
		box.remove_at(i)
	stats["stolen"] = float(stats.get("stolen", 0)) + out.size()
	return out


func to_dict() -> Dictionary:
	return {
		"version": version, "scrap": scrap, "coins": coins, "lamp_level": lamp_level, "played_seconds": played_seconds,
		"clock_minutes": clock_minutes, "day_index": day_index, "weather": weather, "weather_away": weather_away,
		"collection": collection, "creatures": creatures, "records": records,
		"upgrades": upgrades, "fitted": fitted, "box": box, "nets_at": nets_at, "heavy": heavy, "stats": stats, "achievements": achievements,
		"xp": xp, "watches": watches, "watch_day": watch_day, "looks": looks, "worn": worn, "story": story, "events": events, "event_wait": event_wait, "visits": visits, "recent": recent, "told": told,
	}


static func from_dict(d: Dictionary) -> GameState:
	var s: GameState = GameState.new()
	s.version = 2
	s.scrap = int(d.get("scrap", 0))
	s.coins = int(d.get("coins", 0))
	s.lamp_level = clampi(int(d.get("lamp_level", 1)), 0, 2)
	s.played_seconds = float(d.get("played_seconds", 0.0))
	s.clock_minutes = float(d.get("clock_minutes", -1.0))
	s.day_index = int(d.get("day_index", 0))
	s.weather = str(d.get("weather", ""))
	s.collection = d.get("collection", {})
	s.creatures = d.get("creatures", {})
	for key: String in ["upgrades", "fitted", "box", "stats", "achievements", "looks", "worn", "story", "events", "visits", "recent", "told", "weather_away"]:
		if d.has(key) and typeof(d[key]) == typeof(s.get(key)):
			s.set(key, d[key])
	s.event_wait = float(d.get("event_wait", -1.0))
	s.nets_at = float(d.get("nets_at", 0.0))
	s.heavy = int(d.get("heavy", 0))
	s.xp = int(d.get("xp", 0))
	s.watches = int(d.get("watches", 0))
	s.watch_day = int(d.get("watch_day", -1))
	s.records.merge(d.get("records", {}), true)
	if not d.has("told"):
		s._guess_told()
	return s

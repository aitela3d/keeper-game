extends Node
## Все числа и описания игры читаются из файлов данных один раз при запуске.

var balance: Dictionary = {}
## Всё, что бывает в игре: по порядку журнала и полок.
var all_finds: Array[Dictionary] = []
## Только то, для чего уже есть модель.
var finds: Array[Dictionary] = []
var finds_by_id: Dictionary = {}
var creatures: Array[Dictionary] = []
var creatures_by_id: Dictionary = {}
var secret: Dictionary = {}
var events: Dictionary = {}
var secret_events: Array = []
var slots: Array = []
var upgrades: Upgrades
var deeds: Deeds
var decor: Decor
var _paths: Dictionary = {}

const GROUPS: Dictionary = {"cargo": "Грузы и обломки", "parts": "Сменные детали", "fish": "Рыба и морская живность", "strange": "Странное", "story": "Без подписи"}


func _init() -> void:
	balance = read_json("res://data/balance.json")
	var table: Dictionary = read_json("res://data/finds.json")
	slots = table["slots"]
	secret = read_json("res://docs/secret/data/finds.json")
	for entry: Dictionary in (table["finds"] as Array) + (secret["finds"] as Array):
		all_finds.append(entry)
		finds_by_id[entry["id"]] = entry
		if model_path(entry) != "":
			finds.append(entry)
	for path: String in ["res://data/creatures.json", "res://docs/secret/data/night.json"]:
		for c: Dictionary in read_json(path)["creatures"]:
			creatures_by_id[c["id"]] = c
			if c.has("script"):
				creatures.append(c)
	events = read_json("res://data/events.json")
	secret_events = read_json("res://docs/secret/data/events.json")["events"]
	decor = Decor.new(read_json("res://data/looks.json"))
	upgrades = Upgrades.new(read_json("res://data/upgrades.json"), finds_by_id)
	deeds = Deeds.new(read_json("res://data/ranks.json"), read_json("res://data/achievements.json"), read_json("res://docs/secret/data/achievements.json")["list"], all_finds, creatures_by_id.values(), upgrades.items)


## Где лежит модель находки. Пустая строка, если её ещё нет.
func model_path(f: Dictionary) -> String:
	var m: String = f["model"]
	if not _paths.has(m):
		_paths[m] = ""
		for p: String in ["res://assets/models/props/%s/%s.gltf" % [m, m], "res://assets/models/finds/%s.glb" % m, "res://assets/models/fish/%s.glb" % m, "res://docs/secret/models/%s.glb" % m]:
			if ResourceLoader.exists(p):
				_paths[m] = p
				break
	return _paths[m]


static func read_json(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("Не читается файл данных: " + path)
	return {}

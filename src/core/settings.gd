extends Node
## Настройки игрока и клавиши. Клавиши заданы физическими кодами: русская раскладка не мешает.

signal changed

const KEYS: Dictionary = {
	"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
	"use": KEY_E, "run": KEY_SHIFT, "reload": KEY_R, "rifle": KEY_Q, "journal": KEY_TAB, "pause": KEY_ESCAPE,
}

const KEY_NAMES: Dictionary = {
	"move_forward": "Вперёд", "move_back": "Назад", "move_left": "Влево", "move_right": "Вправо",
	"use": "Действие", "run": "Идти быстрее", "reload": "Перезарядка", "rifle": "Винтовка", "journal": "Журнал", "pause": "Пауза",
}

var keys: Dictionary = {}
var values: Dictionary = {
	"mouse": 1.0, "fov": 75.0, "brightness": 1.0, "contrast": "normal", "sway": 1.0, "day_minutes": 60, 
	"quality": "high", "resolution": "2560x1440", "aspect": "full", "metalfx": "quality", "sharp": "off", "vsync": true, "fps": 60,
	"textures": 3, "shadows": 2, "water": 1, "fog": 2, "models": 2, "aa": "taa", "glow": true, "corners": false,
	"vol_master": 0.9, "vol_music": 0.5, "vol_ambient": 0.8, "vol_effects": 0.9, "vol_creatures": 0.6, "vol_ui": 0.7, "music_turns": true, "music_track": 0, "text_size": 1.0,
	"fullscreen": true, "drops": true, "language": "ru",
}


func _ready() -> void:
	# Первый запуск: русская система открывает игру по-русски, любая другая по-английски.
	values["language"] = first_language(OS.get_locale_language())
	for action: String in KEYS:
		InputMap.add_action(action)
		keys[action] = KEYS[action]
		_set_event(action)
	for pair: Array in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT]]:
		InputMap.add_action(pair[0])
		var mb: InputEventMouseButton = InputEventMouseButton.new()
		mb.button_index = pair[1]
		InputMap.action_add_event(pair[0], mb)
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SaveStore.place("settings.cfg")) == OK:
		for key: String in values:
			values[key] = cfg.get_value("settings", key, values[key])
		for action: String in KEYS:
			keys[action] = int(cfg.get_value("keys", action, KEYS[action]))
			_set_event(action)
		values["quality"] = {"beautiful": "high", "quiet": "low"}.get(values["quality"], values["quality"])
		# Раньше чудища звучали вместе с выстрелами. Теперь у них своя громкость, вдвое тише прежней.
		if not cfg.has_section_key("settings", "vol_creatures"):
			values["vol_creatures"] = snappedf(float(values["vol_effects"]) * 0.67, 0.01)
		# Настройки прежних версий: набор был, отдельных деталей ещё не было.
		if not cfg.has_section_key("settings", "textures") and values["quality"] != "custom":
			var kit: Dictionary = Quality.data()["presets"].get(values["quality"], {}).get("set", {})
			for key: String in kit:
				values[key] = int(kit[key]) if kit[key] is float else kit[key]


static func first_language(system: String) -> String:
	return "ru" if system == "ru" else "en"


func num(key: String) -> float:
	return float(values[key])


func _set_event(action: String) -> void:
	InputMap.action_erase_events(action)
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = keys[action] as Key
	InputMap.action_add_event(action, ev)


## Назначает клавишу. Если она занята другим действием, они меняются местами.
func bind(action: String, code: Key) -> void:
	for other: String in keys:
		if other != action and keys[other] == code:
			keys[other] = keys[action]
			_set_event(other)
	keys[action] = code
	_set_event(action)
	_write()


func reset_keys() -> void:
	for action: String in KEYS:
		keys[action] = KEYS[action]
		_set_event(action)
	_write()


func key_name(action: String) -> String:
	var code: Key = keys[action] as Key
	return {KEY_SHIFT: "Shift", KEY_TAB: "Tab", KEY_ESCAPE: "Esc", KEY_SPACE: T.t("Пробел")}.get(code, OS.get_keycode_string(code))


func put(key: String, value: Variant) -> void:
	values[key] = value
	_write()


func _write() -> void:
	# Проверочные запуски меняют настройки только у себя в памяти.
	if not OS.get_cmdline_user_args().is_empty():
		changed.emit()
		return
	var cfg: ConfigFile = ConfigFile.new()
	for k: String in values:
		cfg.set_value("settings", k, values[k])
	for a: String in keys:
		cfg.set_value("keys", a, keys[a])
	cfg.save(SaveStore.place("settings.cfg"))
	changed.emit()

class_name T
extends RefCounted
## Второй язык. Вся игра написана по-русски, английский берётся из таблиц «русская строка: английская».
## Простые надписи движок переводит сам, составные проходят через t() до подстановки чисел.

const TABLES: Array[String] = ["res://data/en.json", "res://docs/secret/data/en.json"]

static var lang: String = ""
static var english: bool = false
static var _words: Dictionary = {}
static var _table: Translation


static func use(id: String) -> void:
	lang = id
	english = id == "en"
	if _table == null and english:
		_table = Translation.new()
		_table.locale = "en"
		for path: String in TABLES:
			_words.merge(JSON.parse_string(FileAccess.get_file_as_string(path)))
		for ru: String in _words:
			_table.add_message(ru, _words[ru])
	# Без русской таблицы движок подставил бы английскую и для русского, поэтому она подключается только для английского.
	if _table:
		if english:
			TranslationServer.add_translation(_table)
		else:
			TranslationServer.remove_translation(_table)
	TranslationServer.set_locale("en" if english else "ru")


static func t(s: String) -> String:
	return _words.get(s, s) if english else s


## Внутри предложения: с маленькой буквы.
static func low(s: String) -> String:
	return t(s).to_lower()


## Дробные числа: запятая по-русски, точка по-английски.
static func dot(s: String) -> String:
	return s if english else s.replace(".", ",")

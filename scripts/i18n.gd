class_name I18n
extends RefCounted
## Localisation : l'anglais sert de clé ; data/i18n/<code>.json donne les traductions.
## Les Label et Button traduisent leur texte automatiquement ; le reste passe par I18n.t().

const LANGS := [
	["en", "English"], ["fr", "Français"], ["it", "Italiano"], ["ja", "日本語"], ["pt", "Português"],
	["es", "Español"], ["zh", "中文（简体）"], ["hi", "हिन्दी"], ["ar", "العربية"], ["bn", "বাংলা"],
]

static var current := "en"


static func t(text: String) -> String:
	return TranslationServer.translate(text)


static func native_name(code: String) -> String:
	for l in LANGS:
		if l[0] == code:
			return l[1]
	return code


static func load_all() -> void:
	for l in LANGS:
		var code: String = l[0]
		var path := "res://data/i18n/%s.json" % code
		if code == "en" or not FileAccess.file_exists(path):
			continue
		var dict: Variant = DataStore.load_json(path)
		if typeof(dict) != TYPE_DICTIONARY:
			continue
		var trans := Translation.new()
		trans.locale = code
		for k in dict:
			trans.add_message(k, dict[k])
		TranslationServer.add_translation(trans)


static func apply(code: String) -> void:
	current = code
	TranslationServer.set_locale(code)


static func set_language(code: String) -> void:
	apply(code)
	var settings := SaveManager.load_settings()
	settings["lang"] = code
	SaveManager.save_settings(settings)


## Langue enregistrée, sinon celle de l'appareil si elle est gérée, sinon l'anglais.
static func detect() -> String:
	var saved: String = SaveManager.load_settings().get("lang", "")
	var wanted := saved if saved != "" else OS.get_locale_language()
	for l in LANGS:
		if l[0] == wanted:
			return wanted
	return "en"


## Police par défaut + polices de secours (sous-ensembles Noto) pour CJK, hindi, bengali, arabe.
static func make_font(code: String) -> Font:
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	var order: Array = ["NotoSansSC", "NotoSansJP"] if code == "zh" else ["NotoSansJP", "NotoSansSC"]
	order.append_array(["NotoSansDevanagari", "NotoSansBengali", "NotoSansArabic"])
	var fallbacks: Array[Font] = []
	for n in order:
		var path := "res://assets/fonts/%s.ttf" % n
		if ResourceLoader.exists(path):
			fallbacks.append(load(path))
	fv.fallbacks = fallbacks
	return fv

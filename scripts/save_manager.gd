class_name SaveManager
extends RefCounted
## Sauvegarde et réglages dans user:// (JSON). Un emplacement de sauvegarde.

const SAVE_PATH := "user://greencooling_save.json"
const SETTINGS_PATH := "user://greencooling_settings.json"


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func save_game(state: GameState) -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state.to_dict()))
	return true


static func load_game(state: GameState) -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	return state.from_dict(parsed)


static func save_summary() -> String:
	if not has_save():
		return "No save"
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return "Unreadable save"
	var camp := "Tropicaux" if parsed.get("player_faction", "") == "tropicaux" else "Septentrionaux"
	var secs := float(parsed.get("game_seconds", 28800.0))
	var day := 1 + int(secs / 86400.0)
	var rem := fmod(secs, 86400.0)
	var hh := int(rem / 3600.0)
	var mm := int(fmod(rem, 3600.0) / 60.0)
	var clock := I18n.t("Day %d · %02d:%02d") % [day, hh, mm]
	return "%s · %s · %s" % [camp, clock, String(parsed.get("mode", ""))]


static func load_settings() -> Dictionary:
	var defaults := {"music": true}
	if not FileAccess.file_exists(SETTINGS_PATH):
		return defaults
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return defaults
	defaults.merge(parsed, true)
	return defaults


static func save_settings(settings: Dictionary) -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))

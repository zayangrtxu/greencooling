class_name DataStore
extends RefCounted
## Chargement des fichiers JSON du dossier data/.

static func load_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Fichier introuvable : " + path)
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("JSON invalide : " + path)
	return parsed

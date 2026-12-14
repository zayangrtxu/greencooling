class_name GameState
extends RefCounted
## Logique pure de GreenCooling (aucune dépendance à l'interface, donc testable en headless).
##
## Deux camps jouent sur la même planète : les Tropicaux (verdissement du Sahara) et les
## Septentrionaux (sobriété en Europe). Chaque tâche peut exiger un "levier" que seul le camp
## adverse peut fournir : on ne gagne que si les deux camps atteignent leurs objectifs.

const SLOTS := 3
const WIN_REACHED := 4        # territoires atteints requis par camp
const REACHED_SOIL := 0.55    # qualité minimale pour "Charney atteint"
const MAX_LEVEL := 3
const FACTIONS := ["tropicaux", "septentrionaux"]
const DATA_DIR := "res://data/"

var bots: Array = []
var tasks: Dictionary = {}
var events: Array = []
var lessons: Dictionary = {}
var notes: Array = []
var plot_defs: Dictionary = {}
var means_defs: Dictionary = {}
var difficulty_defs: Dictionary = {}

var player_faction := "tropicaux"
var mode := "libre"           # "libre" ou "fixe"
var difficulty := "moyen"  # facile / moyen / difficile (data/difficulty.json)
var beginner := true
var turn := 1
var plots := {"tropicaux": [], "septentrionaux": []}
var ch := {"tropicaux": 0.0, "septentrionaux": 0.0}   # Carbon-Hydrix par camp
var gauges := {}
var levers := {"tropicaux": {}, "septentrionaux": {}} # leviers fournis PAR chaque camp
var unlocked_notes := 0
var done_count := 0
var journal: Array = []
var finished := false
var won := false
var end_reason := ""
var rng := RandomNumberGenerator.new()
var _tips: Dictionary = {}


func _init() -> void:
	bots = DataStore.load_json(DATA_DIR + "bots.json")
	for t in DataStore.load_json(DATA_DIR + "tasks.json"):
		tasks[t["id"]] = t
	events = DataStore.load_json(DATA_DIR + "events.json")
	lessons = DataStore.load_json(DATA_DIR + "lessons.json")
	notes = DataStore.load_json(DATA_DIR + "notes.json")
	plot_defs = DataStore.load_json(DATA_DIR + "plots.json")
	means_defs = DataStore.load_json(DATA_DIR + "means.json")
	difficulty_defs = DataStore.load_json(DATA_DIR + "difficulty.json")
	_tips = DataStore.load_json(DATA_DIR + "tips.json")


func new_game(faction: String, game_mode: String, level_id: String, is_beginner: bool, seed_value := -1) -> void:
	player_faction = faction
	mode = game_mode
	difficulty = level_id if difficulty_defs.has(level_id) else "moyen"
	beginner = is_beginner
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	turn = 1
	finished = false
	won = false
	end_reason = ""
	unlocked_notes = 0
	done_count = 0
	journal = []
	ch = {"tropicaux": 120.0, "septentrionaux": 120.0}
	gauges = {"impots": 30.0, "ordre": 60.0, "rebellion": 10.0, "guerre": 5.0, "capitaux": 50.0}
	levers = {"tropicaux": {}, "septentrionaux": {}}
	for f in FACTIONS:
		plots[f] = []
		for d in plot_defs[f]:
			var slots: Array = []
			for i in SLOTS:
				slots.append(_empty_slot())
			plots[f].append({
				"id": d["id"], "name": d["name"], "faction": f,
				"x": float(d["x"]), "y": float(d["y"]),
				"coastal": bool(d.get("coastal", false)),
				"value": float(d["value"]), "econ": float(d["econ"]), "soil": float(d["soil"]),
				"profile": d.get("profile", "plain"), "tips": _tips[d["theme"]], "slots": slots, "reached": false,
			})
	_log(I18n.t("Turn 1: pick a territory and assign a first task."))


# ---------------------------------------------------------------- Aides

static func opposite(f: String) -> String:
	return "septentrionaux" if f == "tropicaux" else "tropicaux"


func switch_faction() -> void:
	if mode == "libre":
		player_faction = opposite(player_faction)


func _empty_slot() -> Dictionary:
	return {"task": "", "progress": 0, "status": "empty"}


## Difficulté : vrai seulement en Difficile (Gulf Stream, captage absent).
func hard() -> bool:
	return bool(difficulty_defs[difficulty].get("hard_events", false))


func difficulty_label() -> String:
	return I18n.t(difficulty_defs[difficulty]["label"])


func means_name(id: String) -> String:
	for m in means_defs["means"]:
		if m["id"] == id:
			return I18n.t(m["name"])
	return id


## Moyens techniques encore disponibles pour un camp (stock moins ceux mobilisés).
func means_available(faction: String, id: String) -> int:
	var total := int(means_defs["pools"][faction].get(id, 0))
	for p in plots[faction]:
		for s in p["slots"]:
			if s["status"] == "running" or s["status"] == "failed":
				total -= int(tasks[s["task"]].get("means", {}).get(id, 0))
	return total


func means_summary(faction: String) -> String:
	var parts: Array = []
	for m in means_defs["means"]:
		if m["pool"] == faction:
			parts.append(I18n.t("%s %d/%d") % [I18n.t(m["name"]), means_available(faction, m["id"]), int(means_defs["pools"][faction][m["id"]])])
	return " · ".join(parts)


func means_text(t: Dictionary) -> String:
	var parts: Array = []
	var m: Dictionary = t.get("means", {})
	for id in m:
		parts.append(I18n.t("%d %s") % [int(m[id]), means_name(id).to_lower()])
	return ", ".join(parts)


func level() -> int:
	return clampi(1 + int(done_count / 8.0), 1, MAX_LEVEL)


func plot_value(p: Dictionary) -> int:
	return int(round(p["value"] * (0.5 + p["soil"]) * (0.6 + p["econ"])))


func is_managed(p: Dictionary) -> bool:
	for s in p["slots"]:
		if s["status"] == "running" or s["status"] == "done":
			return true
	return false


func done_ids(p: Dictionary) -> Array:
	var out: Array = []
	for s in p["slots"]:
		if s["status"] == "done":
			out.append(s["task"])
	return out


func reached_count(faction: String) -> int:
	var n := 0
	for p in plots[faction]:
		if p["reached"]:
			n += 1
	return n


func bot_name(bot_id: String) -> String:
	for b in bots:
		if b["id"] == bot_id:
			return I18n.t(b["name"])
	return bot_id


func available_tasks(faction: String) -> Array:
	var list: Array = []
	for t in tasks.values():
		if t["faction"] == faction or t["faction"] == "both":
			list.append(t)
	list.sort_custom(_task_less)
	return list


static func _task_less(a: Dictionary, b: Dictionary) -> bool:
	if a["order"] != b["order"]:
		return a["order"] < b["order"]
	return a["name"] < b["name"]


func bots_for(faction: String) -> Array:
	var out: Array = []
	for b in bots:
		for t in available_tasks(faction):
			if t["bot"] == b["id"]:
				out.append(b)
				break
	return out


func _log(text: String) -> void:
	journal.append(text)
	if journal.size() > 20:
		journal.pop_front()


# ---------------------------------------------------------------- Tâches

## Renvoie "" si la tâche peut être assignée, sinon la raison du refus.
func assign_problem(p: Dictionary, slot_idx: int, task_id: String) -> String:
	var s: Dictionary = p["slots"][slot_idx]
	var t: Dictionary = tasks[task_id]
	if s["status"] != "empty":
		return I18n.t("Slot already in use.")
	if t["faction"] != "both" and t["faction"] != p["faction"]:
		return I18n.t("Task reserved for the other faction.")
	if ch[p["faction"]] < float(t["cost"]):
		return I18n.t("Not enough Carbon-Hydrix.")
	for o in p["slots"]:
		if o["task"] == task_id and (o["status"] == "running" or o["status"] == "done"):
			return I18n.t("Already engaged here.")
	var need: Dictionary = t.get("means", {})
	for id in need:
		if means_available(p["faction"], id) < int(need[id]):
			return I18n.t("Not enough means: %s.") % means_name(id).to_lower()
	return ""


func _start_task(p: Dictionary, slot_idx: int, task_id: String) -> void:
	ch[p["faction"]] -= float(tasks[task_id]["cost"])
	p["slots"][slot_idx] = {"task": task_id, "progress": 0, "status": "running"}


func assign(p: Dictionary, slot_idx: int, task_id: String) -> void:
	var t: Dictionary = tasks[task_id]
	_start_task(p, slot_idx, task_id)
	_log(I18n.t("%s: %s started (%d turns).") % [p["name"], I18n.t(t["name"]), int(t["duration"])])


func clear_slot(p: Dictionary, slot_idx: int) -> void:
	p["slots"][slot_idx] = _empty_slot()


## Raison de l'échec d'une tâche arrivée à terme ("" si elle réussit).
func _failure_reason(p: Dictionary, t: Dictionary) -> String:
	if t.has("prereq") and not done_ids(p).has(t["prereq"]):
		return "prereq"
	if t.get("needs_coastal", false) and not p["coastal"]:
		return "coastal"
	if t.has("requires") and not levers[opposite(p["faction"])].has(t["requires"]):
		return "lever"
	return ""


func _resolve(p: Dictionary, idx: int, reports: Array) -> void:
	var s: Dictionary = p["slots"][idx]
	var t: Dictionary = tasks[s["task"]]
	var f: String = p["faction"]
	var reason := _failure_reason(p, t)
	if reason != "":
		s["status"] = "failed"
		_apply_gauges({"rebellion": 2.0})
		if f == player_faction:
			var lesson_id: String = t.get("lessons", {}).get(reason, "generic_" + reason)
			reports.append({"kind": "lesson", "title": I18n.t("Failed: ") + I18n.t(t["name"]), "body": I18n.t(lessons.get(lesson_id, ""))})
		return
	var eff: Dictionary = t.get("effects", {})
	p["soil"] = clampf(p["soil"] + float(eff.get("soil", 0.0)), 0.0, 1.0)
	p["econ"] = clampf(p["econ"] + float(eff.get("econ", 0.0)), 0.0, 1.0)
	p["value"] += float(eff.get("value", 0.0))
	ch[f] += float(t.get("reward", 0.0))
	_apply_gauges(t.get("gauges", {}))
	if t.has("gives"):
		levers[f][t["gives"]] = true
	if t.get("transient", false):
		clear_slot(p, idx)
	else:
		s["status"] = "done"
	if f == player_faction:
		_log(I18n.t("%s: %s completed.") % [p["name"], I18n.t(t["name"])])
		if not t.get("transient", false):
			done_count += 1
			if unlocked_notes < notes.size():
				var n: Dictionary = notes[unlocked_notes]
				unlocked_notes += 1
				reports.append({"kind": "note", "titleI18n.t(": ")%s · %s" % [n["year"], I18n.t(n["title"])], "body": I18n.t(n["text"])})


# ---------------------------------------------------------------- Tour de jeu

func end_turn() -> Array:
	var reports: Array = []
	for f in FACTIONS:
		for p in plots[f]:
			for i in SLOTS:
				var s: Dictionary = p["slots"][i]
				if s["status"] == "running":
					s["progress"] += 1
					if s["progress"] >= int(tasks[s["task"]]["duration"]):
						_resolve(p, i, reports)
	ai_play(opposite(player_faction), 2)
	_economy()
	_random_event(reports)
	_drift()
	_update_reached()
	_check_end()
	turn += 1
	return reports


## L'IA joue pour un camp : quelques assignations aléatoires, plutôt censées.
func ai_play(faction: String, actions: int) -> void:
	for _n in actions:
		var plot_list: Array = plots[faction]
		var p: Dictionary = plot_list[rng.randi_range(0, plot_list.size() - 1)]
		for i in SLOTS:
			if p["slots"][i]["status"] == "failed":
				clear_slot(p, i)
		var free := -1
		for i in SLOTS:
			if p["slots"][i]["status"] == "empty":
				free = i
				break
		if free < 0:
			continue
		var emergency := _emergency_task()
		var options: Array = []
		for t in available_tasks(faction):
			if assign_problem(p, free, t["id"]) != "":
				continue
			if emergency != "" and t["id"] != emergency:
				continue
			if t.get("needs_coastal", false) and not p["coastal"]:
				continue
			if t.has("prereq") and not done_ids(p).has(t["prereq"]) and rng.randf() < 0.85:
				continue
			if t.get("transient", false) and rng.randf() < 0.85:
				continue
			options.append(t)
		if options.is_empty():
			continue
		var pick: Dictionary = options[rng.randi_range(0, options.size() - 1)]
		if rng.randf() < 0.5:
			for t in options:
				if float(t.get("effects", {}).get("soil", 0.0)) > float(pick.get("effects", {}).get("soil", 0.0)):
					pick = t
		_start_task(p, free, pick["id"])


## Tâche de crise que l'IA privilégie quand une jauge devient dangereuse.
func _emergency_task() -> String:
	if gauges["rebellion"] > 50.0 or gauges["ordre"] < 30.0:
		return "maintien_ordre"
	if gauges["guerre"] > 45.0:
		return "sommet_diplomatique"
	return ""


func _economy() -> void:
	var mult: float = 0.5 + gauges["capitaux"] / 100.0
	for f in FACTIONS:
		var total := 0.0
		for p in plots[f]:
			total += plot_value(p)
		ch[f] += total * 0.08 * mult


func _random_event(reports: Array) -> void:
	if rng.randf() > float(difficulty_defs[difficulty]["event_chance"]):
		return
	var pool: Array = []
	for e in events:
		if e.get("hard_only", false) and not hard():
			continue
		if int(e.get("min_level", 1)) > level():
			continue
		pool.append(e)
	if pool.is_empty():
		return
	var e: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	var severity := rng.randi_range(1, mini(level(), int(difficulty_defs[difficulty]["severity_max"])))
	_apply_event(e, severity)
	if e["faction"] == "both" or e["faction"] == player_faction:
		reports.append({
			"kind": "event", "positive": e["kind"] == "positif", "title": I18n.t(e["name"]),
			"bodyI18n.t(": ")%s\nSeverity: %d/3" % [I18n.t(e["text"]), severity],
		})


func _apply_event(e: Dictionary, severity: int) -> void:
	var targets: Array = FACTIONS if e["faction"] == "both" else [e["faction"]]
	var eff: Dictionary = e.get("effects", {})
	for f in targets:
		for p in plots[f]:
			p["soil"] = clampf(p["soil"] + float(eff.get("soil", 0.0)) * severity, 0.0, 1.0)
			p["econ"] = clampf(p["econ"] + float(eff.get("econ", 0.0)) * severity, 0.0, 1.0)
	_apply_gauges(eff.get("gauges", {}), float(severity))


func _apply_gauges(delta: Dictionary, mult := 1.0) -> void:
	for k in delta:
		gauges[k] = clampf(gauges[k] + float(delta[k]) * mult, 0.0, 100.0)


## Dérive naturelle des jauges : impôts élevés et ordre faible nourrissent la rébellion.
func _drift() -> void:
	var g := gauges
	g["rebellion"] = clampf(g["rebellion"] + (g["impots"] - 45.0) / 20.0 - (g["ordre"] - 50.0) / 30.0, 0.0, 100.0)
	g["guerre"] = clampf(g["guerre"] + maxf(0.0, g["rebellion"] - 60.0) / 25.0 + maxf(0.0, 30.0 - g["capitaux"]) / 30.0 - 0.5, 0.0, 100.0)
	g["ordre"] = clampf(g["ordre"] - 0.5, 0.0, 100.0)
	g["impots"] = clampf(g["impots"] - 1.0, 0.0, 100.0)
	g["capitaux"] = clampf(g["capitaux"] + (50.0 - g["capitaux"]) * 0.05, 0.0, 100.0)


func _update_reached() -> void:
	for f in FACTIONS:
		for p in plots[f]:
			var now: bool = p["soil"] >= REACHED_SOIL and done_ids(p).size() >= 2
			if now and not p["reached"] and f == player_faction:
				_log(I18n.t("%s: goal reached!") % p["name"])
			p["reached"] = now


func _check_end() -> void:
	if gauges["guerre"] >= 100.0:
		_finish(false, "guerre")
	elif gauges["rebellion"] >= 100.0:
		_finish(false, "rebellion")
	elif reached_count("tropicaux") >= WIN_REACHED and reached_count("septentrionaux") >= WIN_REACHED:
		_finish(true, "paradis")


func _finish(victory: bool, reason: String) -> void:
	finished = true
	won = victory
	end_reason = reason


func score() -> int:
	var s := 0.0
	for f in FACTIONS:
		for p in plots[f]:
			s += plot_value(p) * (3.0 if p["reached"] else 1.0)
	if won:
		s += maxf(0.0, 60.0 - turn) * 15.0
	return int(s)


func grade() -> String:
	var s := score()
	if s < 600:
		return I18n.t("Apprentice gardener")
	if s < 1100:
		return I18n.t("Desert technician")
	if s < 1700:
		return I18n.t("Site manager")
	return I18n.t("Master of paradise")


# ---------------------------------------------------------------- Alertes (calque ALERTS)

func ssp() -> String:
	var soil := 0.0
	var n := 0
	for f in FACTIONS:
		for p in plots[f]:
			soil += p["soil"]
			n += 1
	var s: float = 0.6 * (soil / n * 100.0) + 0.2 * (100.0 - gauges["guerre"]) + 0.2 * (100.0 - gauges["rebellion"])
	if s >= 70.0:
		return I18n.t("SSP1-2.6")
	if s >= 50.0:
		return I18n.t("SSP2-4.5")
	if s >= 35.0:
		return I18n.t("SSP3-7.0")
	return I18n.t("SSP5-8.5")


## 0 = correct, 1 = fragile, 2 = seuil critique.
func plot_alert_level(p: Dictionary) -> int:
	if p["soil"] < 0.3:
		return 2
	if p["soil"] < 0.5:
		return 1
	return 0


## Ressenti des usagers (Septentrionaux).
func feel(p: Dictionary) -> String:
	if p["soil"] < 0.3:
		return I18n.t("stifling")
	if p["econ"] > 0.6 and p["soil"] < 0.5:
		return I18n.t("boredom, temptation to return to consumerism")
	return I18n.t("comfortable")


func alerts(faction: String) -> Array:
	var out: Array = []
	for p in plots[faction]:
		var lvl := plot_alert_level(p)
		if lvl == 0:
			continue
		var text: String
		if faction == "tropicaux":
			text = I18n.t("%s: %s") % [p["name"], I18n.t("degraded soil, critical threshold") if lvl == 2 else I18n.t("fragile soil")]
		else:
			text = I18n.t("%s: satisfaction %s (%s)") % [p["name"], I18n.t("very low") if lvl == 2 else I18n.t("average"), feel(p)]
		out.append({"level": lvl, "text": text})
		for s in p["slots"]:
			if s["status"] == "failed":
				out.append({"level": 1, "textI18n.t(": ")%s: a task failed" % p["name"]})
				break
	if gauges["guerre"] >= 60.0:
		out.append({"level": 2, "text": I18n.t("High world-war risk")})
	elif gauges["guerre"] >= 40.0:
		out.append({"level": 1, "text": I18n.t("International tensions")})
	if gauges["rebellion"] >= 60.0:
		out.append({"level": 2, "text": I18n.t("Rebellion near breaking point")})
	elif gauges["rebellion"] >= 40.0:
		out.append({"level": 1, "text": I18n.t("Popular anger")})
	if gauges["ordre"] < 30.0:
		out.append({"level": 1, "text": I18n.t("Fragile public order")})
	if gauges["impots"] > 60.0:
		out.append({"level": 1, "text": I18n.t("High tax pressure")})
	if gauges["capitaux"] < 25.0:
		out.append({"level": 1, "text": I18n.t("Capital flight")})
	out.sort_custom(func(a, b): return a["level"] > b["level"])
	return out


# ---------------------------------------------------------------- Sauvegarde

const SAVE_VERSION := 2


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "player_faction": player_faction, "mode": mode,
		"difficulty": difficulty, "beginner": beginner, "turn": turn, "plots": plots,
		"ch": ch, "gauges": gauges, "levers": levers, "unlocked_notes": unlocked_notes,
		"done_count": done_count, "journal": journal, "finished": finished, "won": won,
		"end_reason": end_reason,
	}


## Restaure une partie ; renvoie false si les données sont invalides.
func from_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) != SAVE_VERSION or not d.has("plots"):
		return false
	player_faction = d["player_faction"]
	mode = d["mode"]
	difficulty = d["difficulty"] if difficulty_defs.has(d["difficulty"]) else "moyen"
	beginner = bool(d["beginner"])
	turn = int(d["turn"])
	plots = d["plots"]
	for f in FACTIONS:
		for p in plots[f]:
			p["x"] = float(p["x"])
			p["y"] = float(p["y"])
			p["value"] = float(p["value"])
			p["econ"] = float(p["econ"])
			p["soil"] = float(p["soil"])
			for sl in p["slots"]:
				sl["progress"] = int(sl["progress"])
	ch = d["ch"]
	gauges = d["gauges"]
	levers = d["levers"]
	unlocked_notes = int(d["unlocked_notes"])
	done_count = int(d["done_count"])
	journal = d["journal"]
	finished = bool(d["finished"])
	won = bool(d["won"])
	end_reason = d["end_reason"]
	return true

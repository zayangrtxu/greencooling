class_name GameState
extends RefCounted
## Core real-time engine for GreenCooling v0.6 (headless-testable, zero UI dependency).
## 10 real minutes (600 s) = 1 in-game day (24 in-game hours => 1 in-game hour = 25 real seconds).

const INITIAL_SLOTS := 6
const REAL_SECONDS_PER_GAME_DAY := 600.0
const REAL_SECONDS_PER_GAME_HOUR := 25.0
const WIN_REACHED := 4
const REACHED_SOIL := 0.55
const MAX_LEVEL := 3
const FACTIONS := ["tropicaux", "septentrionaux"]
const DATA_DIR := "res://data/"
const SAVE_VERSION := 4

const STRATEGIC_KEYS := {
	"septentrionaux": ["climat", "phosphore_perte", "equilibre_culture", "dechets", "scolaire"],
	"tropicaux": ["climat", "eau_autonomie", "scolaire", "mal_loges", "agri_experience"],
}

const STRATEGIC_META := {
	"climat": {"label": "Climate", "color": "#5fbf6a", "invert": false},
	"phosphore_perte": {"label": "Phosphorus loss", "color": "#e07b53", "invert": true},
	"equilibre_culture": {"label": "Culture vs Consum.", "color": "#e8789a", "invert": false},
	"dechets": {"label": "Waste mgmt", "color": "#4aa3df", "invert": false},
	"scolaire": {"label": "School level", "color": "#f2b84b", "invert": false},
	"eau_autonomie": {"label": "Water autonomy", "color": "#3a9ad9", "invert": false},
	"mal_loges": {"label": "Poorly housed", "color": "#e0524d", "invert": true},
	"agri_experience": {"label": "Agri. experience", "color": "#7bc96f", "invert": false},
}

const TOPOGRAPHIES := ["Coastal ridge", "Sand erg", "Rocky plateau", "Alluvial valley", "Rolling hills", "Urban basin"]
const AGRONOMIES := ["Oasis palms & cereals", "Dry pastoral steppe", "Permaculture orchards", "Mixed grain fields"]
const PEDOLOGIES := ["Sandy regosol", "Calcareous loam", "Clay-humus soil", "Saline crust"]
const BIOTOPES := ["Acacia & shrubland", "Temperate woodland", "Wetland reedbed", "Arid dune"]
const HYDROLOGIES := ["Deep aquifer", "Seasonal wadi", "River network", "Coastal fog & sea"]

var rgs: Array = []
var categories: Array = []
var tasks: Dictionary = {}
var events: Array = []
var lessons: Dictionary = {}
var notes: Array = []
var plot_defs: Dictionary = {}
var difficulty_defs: Dictionary = {}
var buildings_3d: Array = []
var buildings_3d_by_id: Dictionary = {}

var player_faction := "tropicaux"
var selected_action_3d := "" # id from buildings_3d.json currently selected for 2D/3D placement
var player_3d := {"active": false, "faction": "tropicaux", "primary_idx": 0, "sub_idx": 0, "term_idx": 0, "x": 0.0, "z": 0.0}
var war_active := false
var locust_active := false
var weather_state := "clear" # clear | charney_dust | biotic_pump_breeze | flying_river_rain | locust_swarm | war_alert
var graphics_quality := "fluide" # fluide | optimal | realiste
var port_manifest := {"glass_bricks": 120, "bioethanol": 80, "food": 150, "robots": 24}
var mode := "libre"
var difficulty := "moyen"
var beginner := true

# Real-time clock (in-game seconds: 86400 per day; starts Day 1 at 08:00)
var game_seconds := 28800.0
var _hour_accum := 0.0
var _ai_accum := 0.0
var _event_accum := 0.0
var _last_attractiveness := {"tropicaux": 50.0, "septentrionaux": 50.0}

var plots := {"tropicaux": [], "septentrionaux": []}
var currency := {"tropicaux": 180.0, "septentrionaux": 180.0} # CHX / CSX
var gauges := {}
var strategic := {}
var levers := {"tropicaux": {}, "septentrionaux": {}}
var completed_tasks := {"tropicaux": {}, "septentrionaux": {}}
var unlocked_notes := 0
var done_count := 0
var journal: Array = []
var finished := false
var won := false
var end_reason := ""
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rgs = DataStore.load_json(DATA_DIR + "rgs.json")
	categories = DataStore.load_json(DATA_DIR + "categories.json")
	for t in DataStore.load_json(DATA_DIR + "tasks.json"):
		tasks[t["id"]] = t
	events = DataStore.load_json(DATA_DIR + "events.json")
	lessons = DataStore.load_json(DATA_DIR + "lessons.json")
	notes = DataStore.load_json(DATA_DIR + "notes.json")
	plot_defs = DataStore.load_json(DATA_DIR + "plots.json")
	difficulty_defs = DataStore.load_json(DATA_DIR + "difficulty.json")
	buildings_3d = DataStore.load_json(DATA_DIR + "buildings_3d.json")
	for item in buildings_3d:
		buildings_3d_by_id[item["id"]] = item


func new_game(faction: String, game_mode: String, level_id: String, is_beginner: bool, seed_value := -1) -> void:
	player_faction = faction
	mode = game_mode
	difficulty = level_id if difficulty_defs.has(level_id) else "moyen"
	beginner = is_beginner
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	game_seconds = 28800.0 # Day 1, 08:00
	_hour_accum = 0.0
	_ai_accum = 0.0
	_event_accum = 0.0
	finished = false
	won = false
	end_reason = ""
	unlocked_notes = 0
	done_count = 0
	journal = []
	selected_action_3d = ""
	war_active = false
	locust_active = false
	weather_state = "clear"
	player_3d = {"active": false, "faction": faction, "primary_idx": 0, "sub_idx": 0, "term_idx": 0, "x": 0.0, "z": 0.0}
	currency = {"tropicaux": 180.0, "septentrionaux": 180.0}
	gauges = {
		"tropicaux": {"impots": 28.0, "ordre": 62.0, "rebellion": 12.0, "guerre": 8.0, "capitaux": 52.0},
		"septentrionaux": {"impots": 34.0, "ordre": 64.0, "rebellion": 14.0, "guerre": 8.0, "capitaux": 56.0},
	}
	strategic = {
		"septentrionaux": {"climat": 42.0, "phosphore_perte": 58.0, "equilibre_culture": 38.0, "dechets": 40.0, "scolaire": 62.0},
		"tropicaux": {"climat": 36.0, "eau_autonomie": 22.0, "scolaire": 36.0, "mal_loges": 54.0, "agri_experience": 34.0},
	}
	levers = {"tropicaux": {}, "septentrionaux": {}}
	completed_tasks = {"tropicaux": {}, "septentrionaux": {}}
	for f in FACTIONS:
		plots[f] = []
		for pi in plot_defs[f].size():
			var d: Dictionary = plot_defs[f][pi]
			var prim := _build_primary_plot(d, f, pi)
			plots[f].append(prim)
		_last_attractiveness[f] = attractiveness(f)
	_log(I18n.t("Real-time simulation started. Tap any territory to zoom in."))


func _build_primary_plot(d: Dictionary, faction: String, pi: int) -> Dictionary:
	var subs: Array = []
	var sub_names: Array = d.get("subs", ["Sector A", "Sector B", "Sector C", "Sector D", "Sector E"])
	var total_wells := int(d.get("oil_wells", 0))
	var is_coastal := bool(d.get("coastal", false)) or pi >= 6 # coastal & southern maritime plots
	for si in 5:
		var sname: String = sub_names[si] if si < sub_names.size() else ("Sector %d" % (si + 1))
		var terminals: Array = []
		for ti in 5:
			var slots: Array = []
			for _k in INITIAL_SLOTS:
				slots.append(_empty_slot())
			var well := 1 if (total_wells > 0 and si == 0 and ti == 0) else 0
			var tank := (pi == 1 and si == 2 and ti == 2) or (pi == 5 and si == 3 and ti == 1)
			var base_soil := clampf(float(d["soil"]) + ((si + ti) % 3 - 1) * 0.04, 0.12, 0.85)
			var base_econ := clampf(float(d["econ"]) + ((ti - si) % 3) * 0.03, 0.15, 0.90)
			var loc_strat := {}
			for k in STRATEGIC_KEYS[faction]:
				loc_strat[k] = clampf(float(strategic[faction][k]) + ((pi + si * 2 + ti) % 5 - 2) * 4.0, 5.0, 95.0)
			terminals.append({
				"id": "%s_s%d_t%d" % [d["id"], si, ti],
				"name": "%s · %d" % [sname, ti + 1],
				"faction": faction,
				"primary_id": d["id"],
				"sub_idx": si,
				"term_idx": ti,
				"coastal": is_coastal and (si == 0 or ti == 0 or si == 4),
				"has_port": false,
				"value": float(d["value"]),
				"soil": base_soil,
				"econ": base_econ,
				"topography": TOPOGRAPHIES[(pi + si) % TOPOGRAPHIES.size()],
				"agronomy": AGRONOMIES[(0 if faction == "tropicaux" else 2) + ((si + ti) % 2)],
				"pedology": PEDOLOGIES[(pi + ti) % PEDOLOGIES.size()],
				"biotope": BIOTOPES[(0 if faction == "tropicaux" else 1) + ((si + ti) % 2) * 2] if ((si + ti) % 2 == 0) else BIOTOPES[(pi + si + ti) % BIOTOPES.size()],
				"hydrology": HYDROLOGIES[(pi + si + ti) % HYDROLOGIES.size()],
				"oil_wells": well,
				"hostile_tank": tank,
				"deposits": _gen_deposits(faction, pi, si, ti, well > 0),
				"dune": faction == "tropicaux" and ((pi + si + ti) % 3 == 0),
				"wadi": (pi + si * 3 + ti) % 4 == 0,
				"has_heating": false,
				"placed_3d": [],
				"strategic": loc_strat,
				"buildings": [],
				"slots": slots,
			})
		subs.append({
			"id": "%s_s%d" % [d["id"], si],
			"name": sname,
			"faction": faction,
			"primary_id": d["id"],
			"sub_idx": si,
			"coastal": is_coastal,
			"profile": d.get("profile", "plain"),
			"terminals": terminals,
		})
	return {
		"id": d["id"], "name": d["name"], "faction": faction,
		"x": float(d["x"]), "y": float(d["y"]),
		"coastal": is_coastal,
		"value": float(d["value"]), "econ": float(d["econ"]), "soil": float(d["soil"]),
		"profile": d.get("profile", "plain"), "subs": subs, "reached": false,
	}


# ---------------------------------------------------------------- Helpers

static func opposite(f: String) -> String:
	return "septentrionaux" if f == "tropicaux" else "tropicaux"


static func currency_code(f: String) -> String:
	return "CHX" if f == "tropicaux" else "CSX"


func switch_faction() -> void:
	if mode == "libre":
		player_faction = opposite(player_faction)


func _empty_slot() -> Dictionary:
	return {"task": "", "progress_pct": 0.0, "status": "empty", "duration_s": 0.0}


func game_day() -> int:
	return 1 + int(game_seconds / 86400.0)


func game_hour() -> int:
	return int(fmod(game_seconds, 86400.0) / 3600.0)


func game_minute() -> int:
	return int(fmod(game_seconds, 3600.0) / 60.0)


func is_daytime() -> bool:
	var h := game_hour()
	return h >= 6 and h < 20


func clock_text() -> String:
	return I18n.t("Day %d · %02d:%02d") % [game_day(), game_hour(), game_minute()]


func difficulty_label() -> String:
	return I18n.t(difficulty_defs[difficulty]["label"])


func level() -> int:
	return clampi(1 + int(done_count / 6.0), 1, MAX_LEVEL)


func rgs_for(faction: String) -> Array:
	var out: Array = []
	for r in rgs:
		if r["faction"] == faction:
			out.append(r)
	return out


func rg_name(rg_id: String) -> String:
	for r in rgs:
		if r["id"] == rg_id:
			return I18n.t(r["name"])
	return rg_id


func tasks_for_category(faction: String, cat_id: String) -> Array:
	var out: Array = []
	for t in tasks.values():
		if t["faction"] == faction and t["category"] == cat_id:
			out.append(t)
	out.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
	return out


func tasks_for_rg(rg_id: String) -> Array:
	var out: Array = []
	for t in tasks.values():
		if t["rg"] == rg_id:
			out.append(t)
	out.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
	return out


func water_stage_label() -> String:
	var v: float = strategic["tropicaux"]["eau_autonomie"]
	if v < 15.0:
		return I18n.t("None")
	if v < 32.0:
		return I18n.t("Charney")
	if v < 50.0:
		return I18n.t("Biotic pumps")
	if v < 68.0:
		return I18n.t("Flying rivers")
	if v < 85.0:
		return I18n.t("Aquifer renewal")
	return I18n.t("Seawater desalination")


func _log(text: String) -> void:
	journal.append(text)
	if journal.size() > 24:
		journal.pop_front()


# ---------------------------------------------------------------- Layer Aggregates

func primary_soil(prim: Dictionary) -> float:
	var s := 0.0
	var n := 0
	for sub in prim["subs"]:
		for term in sub["terminals"]:
			s += float(term["soil"])
			n += 1
	return s / maxf(1.0, float(n))


func sub_soil(sub: Dictionary) -> float:
	var s := 0.0
	for term in sub["terminals"]:
		s += float(term["soil"])
	return s / maxf(1.0, float(sub["terminals"].size()))


func plot_oil_wells(node: Dictionary) -> int:
	if node.has("oil_wells"):
		return int(node["oil_wells"])
	var c := 0
	if node.has("terminals"):
		for term in node["terminals"]:
			c += int(term["oil_wells"])
	elif node.has("subs"):
		for sub in node["subs"]:
			c += plot_oil_wells(sub)
	return c


func plot_has_tank(node: Dictionary) -> bool:
	if node.has("hostile_tank"):
		return bool(node["hostile_tank"])
	if node.has("terminals"):
		for term in node["terminals"]:
			if bool(term["hostile_tank"]):
				return true
	elif node.has("subs"):
		for sub in node["subs"]:
			if plot_has_tank(sub):
				return true
	return false


func plot_has_port(node: Dictionary) -> bool:
	if node.has("has_port"):
		return bool(node["has_port"])
	if node.has("terminals"):
		for term in node["terminals"]:
			if bool(term.get("has_port", false)):
				return true
	elif node.has("subs"):
		for sub in node["subs"]:
			if plot_has_port(sub):
				return true
	return false


func plot_buildings(node: Dictionary) -> Array:
	if node.has("buildings"):
		return node["buildings"]
	var out: Array = []
	if node.has("terminals"):
		for term in node["terminals"]:
			out.append_array(term.get("buildings", []))
	elif node.has("subs"):
		for sub in node["subs"]:
			out.append_array(plot_buildings(sub))
	return out


func plot_avg_hp(node: Dictionary) -> float:
	var blds := plot_buildings(node)
	if blds.is_empty():
		return -1.0
	var s := 0.0
	for b in blds:
		s += float(b.get("hp", 100.0))
	return s / float(blds.size())


func plot_logos(node: Dictionary) -> Array:
	var seen := {}
	var out: Array = []
	for b in plot_buildings(node):
		var lg := String(b.get("logo", b.get("category", "eau")))
		if not seen.has(lg):
			seen[lg] = true
			out.append(lg)
			if out.size() >= 6:
				break
	return out


func plot_strategic_avg(node: Dictionary, faction: String) -> Dictionary:
	if node.has("strategic"):
		return node["strategic"]
	var keys: Array = STRATEGIC_KEYS[faction]
	var acc := {}
	for k in keys:
		acc[k] = 0.0
	var count := 0
	if node.has("terminals"):
		for term in node["terminals"]:
			for k in keys:
				acc[k] += float(term["strategic"][k])
			count += 1
	elif node.has("subs"):
		for sub in node["subs"]:
			for term in sub["terminals"]:
				for k in keys:
					acc[k] += float(term["strategic"][k])
				count += 1
	for k in keys:
		acc[k] = acc[k] / maxf(1.0, float(count))
	return acc


func active_slots_count(terminal: Dictionary) -> int:
	var n := 0
	for s in terminal["slots"]:
		if s["status"] == "pending" or s["status"] == "running":
			n += 1
	return n


# ---------------------------------------------------------------- Dependencies, Priority & Queue

func missing_prereqs(faction: String, task_id: String) -> Array:
	var t: Dictionary = tasks[task_id]
	var miss: Array = []
	for pid in t.get("prereqs", []):
		if not completed_tasks[faction].has(pid) and tasks.has(pid):
			miss.append(I18n.t(tasks[pid]["name"]))
	return miss


func can_queue_task(terminal: Dictionary, task_id: String) -> String:
	var t: Dictionary = tasks[task_id]
	var f: String = terminal["faction"]
	if bool(t.get("coastal_only", false)) and not bool(terminal.get("coastal", false)):
		return I18n.t("Coastal plot required")
	var miss := missing_prereqs(f, task_id)
	if not miss.is_empty():
		return I18n.t("Missing prerequisite: %s") % ", ".join(miss)
	if currency[f] < float(t["cost"]):
		return I18n.t("Not enough %s") % currency_code(f)
	return ""


func queue_task(terminal: Dictionary, slot_idx: int, task_id: String) -> bool:
	if can_queue_task(terminal, task_id) != "":
		return false
	var t: Dictionary = tasks[task_id]
	var dur_s := maxf(8.0, float(t["duration_hours"]) * REAL_SECONDS_PER_GAME_HOUR)
	terminal["slots"][slot_idx] = {
		"task": task_id,
		"progress_pct": 0.0,
		"status": "pending",
		"duration_s": dur_s,
	}
	_ensure_empty_slot(terminal)
	return true


func cancel_pending(terminal: Dictionary, slot_idx: int) -> void:
	terminal["slots"][slot_idx] = _empty_slot()


func confirm_launch(terminal: Dictionary, slot_idx: int) -> String:
	var s: Dictionary = terminal["slots"][slot_idx]
	if s["status"] != "pending":
		return ""
	var t: Dictionary = tasks[s["task"]]
	var f: String = terminal["faction"]
	if currency[f] < float(t["cost"]):
		return ""
	currency[f] -= float(t["cost"])
	s["status"] = "running"
	s["progress_pct"] = 0.0
	_log("%s: %s" % [terminal["name"], I18n.t(t["name"])])
	return String(t.get("anim", ""))


func finish_dissolve(terminal: Dictionary, slot_idx: int) -> void:
	if slot_idx >= 0 and slot_idx < terminal["slots"].size():
		terminal["slots"][slot_idx] = _empty_slot()
		_ensure_empty_slot(terminal)


func _ensure_empty_slot(terminal: Dictionary) -> void:
	var empty_count := 0
	for s in terminal["slots"]:
		if s["status"] == "empty":
			empty_count += 1
	if empty_count == 0 and terminal["slots"].size() < 12:
		terminal["slots"].append(_empty_slot())


func repair_cost(b: Dictionary) -> int:
	var missing := maxf(0.0, 100.0 - float(b.get("hp", 100.0)))
	if missing <= 0.1:
		return 0
	return maxi(5, int(round(missing * 0.25)))


func repair_building(terminal: Dictionary, b_idx: int) -> bool:
	var blds: Array = terminal.get("buildings", [])
	if b_idx < 0 or b_idx >= blds.size():
		return false
	var b: Dictionary = blds[b_idx]
	var cost := repair_cost(b)
	var f: String = terminal["faction"]
	if cost <= 0 or currency[f] < float(cost):
		return false
	currency[f] -= float(cost)
	b["hp"] = 100.0
	return true


## Returns 1-3 recommended priority task IDs for the current causality stage (used in Easy mode).
func priority_tasks_for(terminal: Dictionary, faction: String) -> Array:
	var out: Array = []
	if bool(terminal["hostile_tank"]):
		var mil := "t_mil_frappe" if faction == "tropicaux" else "s_mil_frappe"
		if can_queue_task(terminal, mil) == "":
			out.append(mil)
		else:
			out.append("t_mil_patrouille" if faction == "tropicaux" else "s_mil_protection")
	if faction == "tropicaux":
		for tid in ["t_eco_camp_chantier", "t_forage_charney", "t_pepinieres", "t_edu_caravanes", "t_mil_logistique", "t_com_port", "t_pompe_biotique", "t_agroforesterie"]:
			if not completed_tasks[faction].has(tid) and missing_prereqs(faction, tid).is_empty():
				if not bool(tasks[tid].get("coastal_only", false)) or bool(terminal.get("coastal", false)):
					out.append(tid)
					if out.size() >= 3:
						break
		if out.is_empty():
			out.append("t_compost_toilettes")
	else:
		for tid in ["s_eau_pluie", "s_agri_toilettes_seches", "s_com_vrac", "s_fin_fiscalite", "s_edu_ecologie", "s_loi_culture", "s_ind_velomobile", "s_com_port", "s_fin_csx_chx"]:
			if not completed_tasks[faction].has(tid) and missing_prereqs(faction, tid).is_empty():
				if not bool(tasks[tid].get("coastal_only", false)) or bool(terminal.get("coastal", false)):
					out.append(tid)
					if out.size() >= 3:
						break
		if out.is_empty():
			out.append("s_agri_permaculture")
	return out


func best_easy_task_for(terminal: Dictionary, faction: String) -> String:
	var prios := priority_tasks_for(terminal, faction)
	return prios[0] if not prios.is_empty() else ""


func category_has_priority(terminal: Dictionary, faction: String, cat_id: String) -> bool:
	for tid in priority_tasks_for(terminal, faction):
		if tasks.has(tid) and tasks[tid]["category"] == cat_id:
			return true
	return false


# ---------------------------------------------------------------- Real-Time Tick

func tick(delta: float) -> Dictionary:
	var out := {"completed": [], "reports": [], "anims": [], "migrations": []}
	if finished:
		return out
	game_seconds += delta * (86400.0 / REAL_SECONDS_PER_GAME_DAY)

	# 1. Advance running background tasks
	for f in FACTIONS:
		for prim in plots[f]:
			for sub in prim["subs"]:
				for term in sub["terminals"]:
					for idx in term["slots"].size():
						var s: Dictionary = term["slots"][idx]
						if s["status"] == "running":
							var dur := maxf(1.0, float(s.get("duration_s", 30.0)))
							s["progress_pct"] = minf(100.0, float(s["progress_pct"]) + (delta / dur) * 100.0)
							if s["progress_pct"] >= 100.0:
								_resolve_task(prim, term, idx, out)

	# 2. Hourly simulation step (every 25 real s = 1 in-game hour)
	_hour_accum += delta
	if _hour_accum >= REAL_SECONDS_PER_GAME_HOUR:
		_hour_accum -= REAL_SECONDS_PER_GAME_HOUR
		_economy_tick()
		_drift_tick()
		_building_conflict_tick()
		_check_migration(out)
		_update_reached()
		_check_end()

	# 3. AI Opponent decisions
	var ai_int := float(difficulty_defs[difficulty].get("ai_interval", 14.0))
	_ai_accum += delta
	if _ai_accum >= ai_int:
		_ai_accum = 0.0
		_ai_step(opposite(player_faction), out)

	# 4. Periodic random events (every ~75 real s = 3 in-game hours)
	_event_accum += delta
	if _event_accum >= REAL_SECONDS_PER_GAME_HOUR * 3.0:
		_event_accum = 0.0
		_maybe_random_event(out)

	return out


func _resolve_task(prim: Dictionary, term: Dictionary, idx: int, out: Dictionary) -> void:
	var s: Dictionary = term["slots"][idx]
	var t: Dictionary = tasks[s["task"]]
	var f: String = term["faction"]
	var eff: Dictionary = t.get("effects", {})
	term["soil"] = clampf(float(term["soil"]) + float(eff.get("soil", 0.0)), 0.0, 1.0)
	term["econ"] = clampf(float(term["econ"]) + float(eff.get("econ", 0.0)), 0.0, 1.0)
	term["value"] = float(term["value"]) + float(eff.get("value", 0.0))
	if int(eff.get("oil_well", 0)) > 0:
		term["oil_wells"] = int(term["oil_wells"]) + int(eff["oil_well"])
	if int(eff.get("port", 0)) > 0:
		term["has_port"] = true
	if bool(eff.get("clear_tank", false)):
		term["hostile_tank"] = false
	currency[f] += float(t.get("reward", 0.0))
	_apply_gauges(f, t.get("gauges", {}))
	_apply_strategic(f, term, t.get("strategic", {}))
	if not t.get("opp_strategic", {}).is_empty():
		_apply_strategic_global(opposite(f), t["opp_strategic"])
	if t.has("gives"):
		levers[f][t["gives"]] = true
	completed_tasks[f][t["id"]] = true
	_add_or_repair_building(term, t)
	s["status"] = "dissolving"
	out["completed"].append({"terminal": term, "slot_idx": idx, "task_id": t["id"], "faction": f})
	prim["soil"] = primary_soil(prim)
	if f == player_faction:
		done_count += 1
		if unlocked_notes < notes.size() and done_count % 2 == 1:
			var n: Dictionary = notes[unlocked_notes]
			unlocked_notes += 1
			out["reports"].append({
				"kind": "note",
				"title": "%s · %s" % [n["year"], I18n.t(n["title"])],
				"body": I18n.t(n["text"]),
			})


func _add_or_repair_building(term: Dictionary, t: Dictionary) -> void:
	var blds: Array = term["buildings"]
	for b in blds:
		if b["id"] == t["id"]:
			b["hp"] = 100.0
			return
	if blds.size() < 8:
		blds.append({
			"id": t["id"],
			"name": t["name"],
			"category": t["category"],
			"logo": String(t.get("logo", t["category"])),
			"hp": 100.0,
			"max_hp": 100.0,
		})


func damage_buildings(prim: Dictionary, term: Dictionary, power: float, dmg_range: int, kind: String) -> int:
	var max_hit := 0
	var targets: Array = [term]
	if dmg_range >= 2:
		for sb in prim["subs"]:
			for tm in sb["terminals"]:
				if tm != term and not tm["buildings"].is_empty():
					targets.append(tm)
					if targets.size() >= 3:
						break
			if targets.size() >= 3:
				break
	for ti in targets.size():
		var tm: Dictionary = targets[ti]
		var falloff := 1.0 if ti == 0 else 0.55
		var dmg := power * falloff
		for b in tm["buildings"]:
			var before := float(b["hp"])
			b["hp"] = clampf(before - dmg, 0.0, 100.0)
			max_hit = maxi(max_hit, int(round(before - float(b["hp"]))))
	if max_hit > 0:
		if kind == "military":
			_log(I18n.t("Military attack struck buildings (-%d HP)") % max_hit)
		else:
			_log(I18n.t("Civil unrest damaged buildings (-%d HP)") % max_hit)
	return max_hit


func _building_conflict_tick() -> void:
	# Ongoing hostile tank military attrition & high civil rebellion attrition
	for f in FACTIONS:
		var high_reb := float(gauges[f]["rebellion"]) > 58.0
		for prim in plots[f]:
			for sub in prim["subs"]:
				for term in sub["terminals"]:
					if term["buildings"].is_empty():
						continue
					if bool(term["hostile_tank"]):
						for b in term["buildings"]:
							b["hp"] = clampf(float(b["hp"]) - 6.0, 0.0, 100.0)
					elif high_reb:
						for b in term["buildings"]:
							b["hp"] = clampf(float(b["hp"]) - 2.0, 0.0, 100.0)


func _apply_gauges(faction: String, delta: Dictionary, mult := 1.0) -> void:
	for k in delta:
		if gauges[faction].has(k):
			gauges[faction][k] = clampf(float(gauges[faction][k]) + float(delta[k]) * mult, 0.0, 100.0)


func _apply_strategic(faction: String, term: Dictionary, delta: Dictionary, mult := 1.0) -> void:
	for k in delta:
		if strategic[faction].has(k):
			strategic[faction][k] = clampf(float(strategic[faction][k]) + float(delta[k]) * mult * 0.45, 0.0, 100.0)
		if term["strategic"].has(k):
			term["strategic"][k] = clampf(float(term["strategic"][k]) + float(delta[k]) * mult, 0.0, 100.0)


func _apply_strategic_global(faction: String, delta: Dictionary, mult := 1.0) -> void:
	for k in delta:
		if strategic[faction].has(k):
			strategic[faction][k] = clampf(float(strategic[faction][k]) + float(delta[k]) * mult * 0.6, 0.0, 100.0)


func _economy_tick() -> void:
	for f in FACTIONS:
		var mult := 0.5 + float(gauges[f]["capitaux"]) / 100.0
		var income := 0.0
		for prim in plots[f]:
			var hp_avg := plot_avg_hp(prim)
			var hp_factor := 1.0 if hp_avg < 0.0 else (0.5 + 0.5 * (hp_avg / 100.0))
			income += float(prim["value"]) * (0.4 + primary_soil(prim)) * 0.04 * mult * hp_factor
			var wells := plot_oil_wells(prim)
			if wells > 0:
				income += wells * 2.5
				strategic[f]["climat"] = clampf(float(strategic[f]["climat"]) - wells * 0.12, 0.0, 100.0)
		currency[f] += income


func _drift_tick() -> void:
	for f in FACTIONS:
		var g: Dictionary = gauges[f]
		g["rebellion"] = clampf(float(g["rebellion"]) + (float(g["impots"]) - 45.0) / 35.0 - (float(g["ordre"]) - 50.0) / 45.0, 0.0, 100.0)
		g["guerre"] = clampf(float(g["guerre"]) + maxf(0.0, float(g["rebellion"]) - 60.0) / 35.0 - 0.15, 0.0, 100.0)
		g["ordre"] = clampf(float(g["ordre"]) - 0.15, 0.0, 100.0)


func attractiveness_threshold(faction: String) -> float:
	# Chronological minimal attractiveness threshold evolving over game days
	var base := 42.0 if faction == "tropicaux" else 48.0
	return clampf(base + float(game_day() - 1) * 0.85, 40.0, 78.0)


func has_camp_heating(faction: String) -> bool:
	if faction != "tropicaux":
		return true
	for prim in plots[faction]:
		for sub in prim["subs"]:
			for term in sub["terminals"]:
				if bool(term.get("has_heating", false)):
					return true
	return false


func attractiveness(faction: String) -> float:
	var g: Dictionary = gauges[faction]
	var eco_score := (float(g["capitaux"]) + float(g["ordre"]) + (100.0 - float(g["impots"])) + (100.0 - float(g["rebellion"])) + (100.0 - float(g["guerre"]))) / 5.0
	var s_sum := 0.0
	var keys: Array = STRATEGIC_KEYS[faction]
	for k in keys:
		var v := float(strategic[faction][k])
		s_sum += (100.0 - v) if bool(STRATEGIC_META[k]["invert"]) else v
	var base := (eco_score + s_sum / float(keys.size())) * 0.5
	if faction == "tropicaux" and not has_camp_heating(faction):
		base = maxf(5.0, base - 4.5) # missing plastic-waste incinerator camp heating degrades attractiveness
	# Bonus from operative 3D placements
	var b_bonus := 0.0
	for prim in plots[faction]:
		for sub in prim["subs"]:
			for term in sub["terminals"]:
				for p3 in term.get("placed_3d", []):
					if bool(p3.get("operative", true)):
						b_bonus += float(p3.get("attractiveness_delta", 0.0)) * 0.25
	return clampf(base + clampf(b_bonus, -10.0, 18.0), 0.0, 100.0)


func _check_migration(out: Dictionary) -> void:
	var att_t := attractiveness("tropicaux")
	var att_s := attractiveness("septentrionaux")
	var diff_t := absf(att_t - float(_last_attractiveness["tropicaux"]))
	var diff_s := absf(att_s - float(_last_attractiveness["septentrionaux"]))
	if diff_t < 1.2 and diff_s < 1.2:
		return
	_last_attractiveness["tropicaux"] = att_t
	_last_attractiveness["septentrionaux"] = att_s
	var from_f := "tropicaux" if att_s >= att_t else "septentrionaux"
	var to_f := opposite(from_f)
	var gap := clampf(absf(att_s - att_t), 2.0, 35.0)
	var count := clampi(int(gap / 4.0) + 2, 2, 8)
	var cap_shift := clampf(gap * 0.14, 0.8, 4.5)
	gauges[to_f]["capitaux"] = clampf(float(gauges[to_f]["capitaux"]) - cap_shift, 0.0, 100.0)
	gauges[from_f]["capitaux"] = clampf(float(gauges[from_f]["capitaux"]) + cap_shift, 0.0, 100.0)
	var cause := I18n.t("Higher ecological & economic attractiveness") if to_f == player_faction else I18n.t("Climate & tax pressure pushing citizens away")
	var consequence := I18n.t("Capital shift: host -%.1f, origin +%.1f") % [cap_shift, cap_shift]
	out["migrations"].append({
		"from": from_f, "to": to_f, "count": count,
		"capital_shift": cap_shift, "cause": cause, "consequence": consequence,
	})
	_log(I18n.t("Migration: %d citizens moved (%s → %s), capital shifted.") % [
		count,
		I18n.t("Tropicaux") if from_f == "tropicaux" else I18n.t("Septentrionaux"),
		I18n.t("Tropicaux") if to_f == "tropicaux" else I18n.t("Septentrionaux"),
	])


func _ai_step(faction: String, out: Dictionary) -> void:
	var prim_list: Array = plots[faction]
	var prim: Dictionary = prim_list[rng.randi_range(0, prim_list.size() - 1)]
	var sub: Dictionary = prim["subs"][rng.randi_range(0, prim["subs"].size() - 1)]
	var term: Dictionary = sub["terminals"][rng.randi_range(0, sub["terminals"].size() - 1)]
	var free := -1
	for i in term["slots"].size():
		if term["slots"][i]["status"] == "empty":
			free = i
			break
	if free < 0:
		return
	var err_coeff := float(difficulty_defs[difficulty].get("ai_error", 0.25))
	var pool: Array = []
	for t in tasks.values():
		if t["faction"] == faction and can_queue_task(term, t["id"]) == "":
			pool.append(t)
	if pool.is_empty():
		return
	var pick: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	if rng.randf() > err_coeff:
		var best_id := best_easy_task_for(term, faction)
		if tasks.has(best_id) and can_queue_task(term, best_id) == "":
			pick = tasks[best_id]
	if queue_task(term, free, pick["id"]):
		var anim := confirm_launch(term, free)
		if anim != "":
			out["anims"].append({"kind": anim, "faction": faction, "primary_id": prim["id"]})


func _maybe_random_event(out: Dictionary) -> void:
	if rng.randf() > float(difficulty_defs[difficulty]["event_chance"]):
		return
	var pool: Array = []
	for e in events:
		if int(e.get("min_level", 1)) <= level():
			pool.append(e)
	if pool.is_empty():
		return
	var e: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	var sev := rng.randi_range(1, mini(level(), int(difficulty_defs[difficulty]["severity_max"])))
	var impact_lines := _apply_event(e, sev, out)
	if e["faction"] == "both" or e["faction"] == player_faction:
		var body := "%s\n%s\n%s %s" % [
			I18n.t(e["text"]),
			I18n.t("Severity: %d/3") % sev,
			I18n.t("Impacts:"),
			", ".join(impact_lines),
		]
		out["reports"].append({
			"kind": "event",
			"positive": e["kind"] == "positif",
			"title": I18n.t(e["name"]),
			"body": body,
		})


func _apply_event(e: Dictionary, sev: int, out: Dictionary) -> Array:
	var targets: Array = FACTIONS if e["faction"] == "both" else [e["faction"]]
	var eff: Dictionary = e.get("effects", {})
	var lines: Array = []
	var dmg_kind := String(e.get("damage_kind", "none"))
	var dmg_power := float(e.get("damage_power", 0.0)) * (0.7 + 0.35 * float(sev))
	var dmg_range := int(e.get("damage_range", 0))
	for f in targets:
		var prim: Dictionary = plots[f][rng.randi_range(0, plots[f].size() - 1)]
		var sub: Dictionary = prim["subs"][rng.randi_range(0, prim["subs"].size() - 1)]
		var term: Dictionary = sub["terminals"][rng.randi_range(0, sub["terminals"].size() - 1)]
		if eff.has("soil"):
			var ds := float(eff["soil"]) * sev
			for p in plots[f]:
				for sb in p["subs"]:
					for tm in sb["terminals"]:
						tm["soil"] = clampf(float(tm["soil"]) + ds, 0.0, 1.0)
			if f == targets[0]:
				lines.append("Soil %+.0f%%" % (ds * 100.0))
		if eff.has("gauges"):
			_apply_gauges(f, eff["gauges"], float(sev))
			if f == targets[0]:
				for k in eff["gauges"]:
					lines.append("%s %+d" % [I18n.t(_gauge_label(k)), int(float(eff["gauges"][k]) * sev)])
		if eff.has("strategic"):
			_apply_strategic_global(f, eff["strategic"], float(sev))
			if f == targets[0]:
				for k in eff["strategic"]:
					if STRATEGIC_META.has(k):
						lines.append("%s %+d" % [I18n.t(STRATEGIC_META[k]["label"]), int(float(eff["strategic"][k]) * sev)])
		if bool(eff.get("spawn_tank", false)):
			term["hostile_tank"] = true
			if f == targets[0]:
				lines.append(I18n.t("Hostile armed faction present!"))
		if dmg_kind != "none" and dmg_power > 0.0:
			var hit := damage_buildings(prim, term, dmg_power, dmg_range, dmg_kind)
			if hit > 0 and f == targets[0]:
				lines.append("HP -%d" % hit)
		var anim := String(eff.get("anim", ""))
		if anim != "":
			out["anims"].append({"kind": anim, "faction": f, "primary_id": prim["id"]})
		var ev3d := String(e.get("event_3d", ""))
		if ev3d == "war":
			war_active = true
			weather_state = "war_alert"
			term["hostile_tank"] = true
		elif ev3d == "locust":
			locust_active = true
			weather_state = "locust_swarm" 
	return lines


func _gauge_label(k: String) -> String:
	match k:
		"impots": return "Taxes"
		"ordre": return "Public order"
		"rebellion": return "Rebellion"
		"guerre": return "War risk"
		"capitaux": return "Capital"
	return k


func _update_reached() -> void:
	for f in FACTIONS:
		for prim in plots[f]:
			prim["soil"] = primary_soil(prim)
			prim["reached"] = float(prim["soil"]) >= REACHED_SOIL


func reached_count(faction: String) -> int:
	var n := 0
	for p in plots[faction]:
		if bool(p["reached"]):
			n += 1
	return n


func _check_end() -> void:
	if float(gauges[player_faction]["guerre"]) >= 100.0:
		finished = true; won = false; end_reason = "guerre"
	elif float(gauges[player_faction]["rebellion"]) >= 100.0:
		finished = true; won = false; end_reason = "rebellion"
	elif reached_count("tropicaux") >= WIN_REACHED and reached_count("septentrionaux") >= WIN_REACHED:
		finished = true; won = true; end_reason = "paradis"


func score() -> int:
	var s := 0.0
	for f in FACTIONS:
		s += attractiveness(f) * 8.0
		for p in plots[f]:
			s += float(p["value"]) * (1.5 if bool(p["reached"]) else 0.7)
	return int(s)


func grade() -> String:
	var s := score()
	if s < 900: return I18n.t("Apprentice gardener")
	if s < 1400: return I18n.t("Desert technician")
	if s < 2000: return I18n.t("Site manager")
	return I18n.t("Master of paradise")


# ---------------------------------------------------------------- Save / Load

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "player_faction": player_faction, "mode": mode,
		"difficulty": difficulty, "beginner": beginner, "game_seconds": game_seconds,
		"plots": plots, "currency": currency, "gauges": gauges, "strategic": strategic,
		"levers": levers, "completed_tasks": completed_tasks, "unlocked_notes": unlocked_notes,
		"done_count": done_count, "journal": journal, "finished": finished, "won": won, "end_reason": end_reason,
		"war_active": war_active, "locust_active": locust_active, "weather_state": weather_state, "port_manifest": port_manifest,
	}


func from_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) != SAVE_VERSION or not d.has("plots"):
		return false
	player_faction = d["player_faction"]
	mode = d["mode"]
	difficulty = d["difficulty"] if difficulty_defs.has(d["difficulty"]) else "moyen"
	beginner = bool(d["beginner"])
	game_seconds = float(d.get("game_seconds", 28800.0))
	plots = d["plots"]
	currency = d["currency"]
	gauges = d["gauges"]
	strategic = d["strategic"]
	levers = d["levers"]
	completed_tasks = d.get("completed_tasks", {"tropicaux": {}, "septentrionaux": {}})
	unlocked_notes = int(d["unlocked_notes"])
	done_count = int(d["done_count"])
	journal = d["journal"]
	finished = bool(d["finished"])
	won = bool(d["won"])
	end_reason = d["end_reason"]
	war_active = bool(d.get("war_active", false))
	locust_active = bool(d.get("locust_active", false))
	weather_state = String(d.get("weather_state", "clear"))
	if d.has("port_manifest") and typeof(d["port_manifest"]) == TYPE_DICTIONARY:
		port_manifest = d["port_manifest"]
	return true


# ---------------------------------------------------------------- 3D World, Seasons, Weather & Placement Engine

func _gen_deposits(faction: String, pi: int, si: int, ti: int, has_oil_well: bool) -> Dictionary:
	# Natural rarity distribution: coal (common ~28%), oil (moderate ~18%), lithium (rare ~9%), rare_earth (rarest ~5%)
	var h := (pi * 31 + si * 13 + ti * 7 + (0 if faction == "tropicaux" else 53)) % 100
	return {
		"oil": has_oil_well or (h < 18),
		"coal": (h >= 12 and h < 40),
		"lithium": (h >= 40 and h < 49),
		"rare_earth": (h >= 49 and h < 54),
	}


func season_index() -> int:
	# 10 in-game days per season: 0=Spring, 1=Summer, 2=Autumn, 3=Winter
	return int((game_day() - 1) / 10) % 4


func season_name() -> String:
	match season_index():
		0: return I18n.t("Spring")
		1: return I18n.t("Summer")
		2: return I18n.t("Autumn")
		_: return I18n.t("Winter")


func temperature_c(faction := "") -> float:
	var f := player_faction if faction == "" else faction
	var s := season_index()
	var base_trop: float = [29.0, 41.0, 31.0, 19.0][s]
	var base_sept: float = [14.0, 25.0, 13.0, 3.0][s]
	var base: float = base_trop if f == "tropicaux" else base_sept
	# Day/night sinusoidal swing (coolest at 05:00, hottest at 15:00)
	var hr := float(game_hour()) + float(game_minute()) / 60.0
	var swing := (10.5 if f == "tropicaux" else 5.5) * sin((hr - 9.0) * PI / 12.0)
	# Greening / biotic pump cooling effect
	var green_cool := -clampf((float(strategic[f]["climat"]) - 35.0) * 0.08, -2.0, 4.5)
	return snappedf(base + swing + green_cool, 0.5)


func update_weather_model() -> String:
	if war_active:
		weather_state = "war_alert"
		return weather_state
	if locust_active:
		weather_state = "locust_swarm"
		return weather_state
	var clim := float(strategic[player_faction]["climat"])
	var s := season_index()
	if player_faction == "tropicaux":
		if clim < 38.0 and (s == 1 or s == 2):
			weather_state = "charney_dust"
		elif clim >= 60.0:
			weather_state = "flying_river_rain" if (game_hour() % 6 < 2) else "biotic_pump_breeze"
		elif clim >= 46.0:
			weather_state = "biotic_pump_breeze"
		else:
			weather_state = "clear"
	else:
		if s == 2 or s == 3:
			weather_state = "flying_river_rain" if (game_hour() % 5 == 0) else "biotic_pump_breeze"
		else:
			weather_state = "clear"
	return weather_state


func weather_label() -> String:
	match weather_state:
		"charney_dust": return I18n.t("Charney dust albedo")
		"biotic_pump_breeze": return I18n.t("Biotic pump breeze")
		"flying_river_rain": return I18n.t("Flying rivers rain")
		"locust_swarm": return I18n.t("Locust swarm!")
		"war_alert": return I18n.t("War alert!")
		_: return I18n.t("Clear sky")


func items_3d_for_rg(rg_id: String, faction: String) -> Array:
	var res: Array = []
	for item in buildings_3d:
		var f: String = item["faction"]
		if f != faction and f != "both":
			continue
		if item["rg_id"] == rg_id or item.get("rg_id_alt", "") == rg_id:
			res.append(item)
	return res


func robotics_items_3d() -> Array:
	var res: Array = []
	for item in buildings_3d:
		if item["category"] == "robotique":
			res.append(item)
	return res


func is_zone_effective(term: Dictionary, item: Dictionary) -> bool:
	var req: String = String(item.get("zone_req", "any"))
	match req:
		"any": return true
		"oil": return bool(term.get("deposits", {}).get("oil", false)) or int(term.get("oil_wells", 0)) > 0
		"coal": return bool(term.get("deposits", {}).get("coal", false))
		"lithium": return bool(term.get("deposits", {}).get("lithium", false))
		"rare_earth": return bool(term.get("deposits", {}).get("rare_earth", false))
		"coastal": return bool(term.get("coastal", false))
		"dune": return bool(term.get("dune", false))
		"wadi": return bool(term.get("wadi", false))
		_: return true


func node_has_effective_zone(node: Dictionary, item_id: String) -> bool:
	if not buildings_3d_by_id.has(item_id):
		return false
	var item: Dictionary = buildings_3d_by_id[item_id]
	if node.has("subs"):
		for s in node["subs"]:
			if node_has_effective_zone(s, item_id):
				return true
		return false
	if node.has("terminals"):
		for t in node["terminals"]:
			if is_zone_effective(t, item):
				return true
		return false
	return is_zone_effective(node, item)


func place_action_3d(term: Dictionary, item_id: String) -> Dictionary:
	# Places an isometric 3D action on a terminal plot. Always deducts credit; marks inoperative if outside effective zone!
	if not buildings_3d_by_id.has(item_id):
		return {"ok": false, "reason": "Unknown item"}
	var item: Dictionary = buildings_3d_by_id[item_id]
	var f: String = term["faction"]
	var cost := float(item["cost"])
	if float(currency[f]) < cost:
		return {"ok": false, "reason": "Not enough credit"}
	currency[f] = float(currency[f]) - cost
	var operative := is_zone_effective(term, item)
	var rec := {
		"id": item_id,
		"name": item["name"],
		"kind": item["kind"],
		"mesh_type": item["mesh_type"],
		"simulator": item["simulator"],
		"interactive_panel": item["interactive_panel"],
		"color": item["color"],
		"operative": operative,
		"converted": false,
		"attractiveness_delta": float(item.get("attractiveness_delta", 0.0)),
		"hp": 100.0,
	}
	term["placed_3d"].append(rec)
	# Also reflect in 2D buildings list so HP bars & tidy logos stay synced
	term["buildings"].append({
		"task_id": item_id, "name": item["name"], "category": item["category"],
		"hp": 100.0, "max_hp": 100.0, "operative": operative,
	})
	if operative:
		if bool(item.get("heating", false)):
			term["has_heating"] = true
		if item["mesh_type"] == "port":
			term["has_port"] = true
		if item["mesh_type"] == "oil_well":
			term["oil_wells"] = int(term.get("oil_wells", 0)) + 1
		if item_id == "s_cned":
			_apply_strategic(f, term, {"scolaire": 8})
		elif item_id == "s_centre_temps_libre":
			_apply_strategic(f, term, {"climat": 7, "equilibre_culture": 6})
		elif item_id == "t_bourse_crv":
			_apply_gauges(f, {"capitaux": 8})
		_log(I18n.t("3D built: %s on %s") % [I18n.t(item["name"]), term["name"]])
	else:
		_log(I18n.t("Out of effective zone! %s built on %s is INOPERATIVE (credit spent)") % [I18n.t(item["name"]), term["name"]])
	return {"ok": true, "operative": operative, "record": rec}


func convert_solar_foundry(term: Dictionary, rec_idx: int) -> bool:
	var arr: Array = term.get("placed_3d", [])
	if rec_idx < 0 or rec_idx >= arr.size():
		return false
	var rec: Dictionary = arr[rec_idx]
	if rec["id"] != "t_fonderie_solaire" or bool(rec.get("converted", false)):
		return false
	rec["converted"] = true
	rec["name"] = "Solar power plant (converted)"
	_apply_strategic(term["faction"], term, {"climat": 6})
	_apply_gauges(term["faction"], {"capitaux": 4})
	_log(I18n.t("Solar foundry converted into a solar power plant on %s") % term["name"])
	return true


func apply_3d_intervention(cost_ratio: float, time_ratio: float, label: String) -> void:
	# Pro-rata 2D cost & time accounting from player's 3D intervention
	var f := player_faction
	var cost := clampf(cost_ratio * 10.0, 0.0, 15.0)
	currency[f] = maxf(0.0, float(currency[f]) - cost)
	game_seconds += clampf(time_ratio * 1800.0, 0.0, 7200.0)
	_log(I18n.t("3D intervention (%s): -%.0f %s pro-rata") % [label, cost, currency_code(f)])


func crv_bourse_snapshot() -> Dictionary:
	var carbon_tons := 0.0
	for prim in plots["tropicaux"]:
		carbon_tons += primary_soil(prim) * 1450.0
	var cap := float(gauges["tropicaux"]["capitaux"])
	var div_rate := snappedf(2.2 + (carbon_tons / 4000.0) * 1.8, 0.1)
	return {
		"carbon_tons": int(carbon_tons),
		"capital_liquidity": int(cap),
		"dividend_chx": int(carbon_tons * 0.008),
		"yield_pct": div_rate,
	}


func bcig_weather_windows() -> Array:
	var s := season_name()
	return [
		{"season": s, "window": "06:00-10:00", "phenomenon": I18n.t("Biotic pump breeze"), "feasibility": "92%"},
		{"season": s, "window": "13:00-17:00", "phenomenon": I18n.t("Charney dust albedo"), "feasibility": "48%"},
		{"season": s, "window": "19:00-23:00", "phenomenon": I18n.t("Flying rivers rain"), "feasibility": "81%"},
	]


func trigger_war_event() -> void:
	war_active = true
	weather_state = "war_alert"
	var p0: Dictionary = plots[player_faction][0]
	p0["subs"][0]["terminals"][0]["hostile_tank"] = true
	_log(I18n.t("Declaration of war! Armed factions active in 3D."))


func trigger_locust_event() -> void:
	locust_active = true
	weather_state = "locust_swarm"
	_log(I18n.t("Desert locust invasion! Enter 3D to monitor & protect crops."))


func clear_hostile_at(term: Dictionary) -> void:
	term["hostile_tank"] = false
	war_active = false
	_apply_gauges(player_faction, {"ordre": 6, "guerre": -8})
	_log(I18n.t("Armed faction neutralized in 3D on %s!") % term["name"])

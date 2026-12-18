class_name PlotPopup
extends ModalPanel
## Terminal plot management popup: scientific layers, Building HP bars + Repair,
## scrollable queue with Red Cancel / Green Launch confirmations, dissolution tween,
## 10 textured categories, red blocking highlight for missing prerequisites,
## Easy-mode priority highlight + missing-prereq tooltip, and touch drag-scrolling.

signal state_changed
signal anim_triggered(kind: String, primary_id: String)

var state: GameState
var terminal: Dictionary
var _view := "plot" # "plot", "categories", "tasks"
var _slot_idx := 0
var _cat_id := ""
var _confirm_slot := -1
var _confirm_action := "" # "cancel" or "launch"
var _running_bars := {} # slot_idx -> {bar, label}
var _dissolving_cards := {} # slot_idx -> Control
var _ui_accum := 0.0


func _init(game: GameState, term: Dictionary) -> void:
	super._init(48, 48)
	state = game
	terminal = term


func _ready() -> void:
	super._ready()
	_render_plot()


func _process(delta: float) -> void:
	if _view != "plot":
		return
	_ui_accum += delta
	if _ui_accum < 0.25:
		return
	_ui_accum = 0.0
	var need_refresh := false
	for idx in terminal["slots"].size():
		var s: Dictionary = terminal["slots"][idx]
		if s["status"] == "running" and _running_bars.has(idx):
			var pct := clampf(float(s["progress_pct"]), 0.0, 100.0)
			_running_bars[idx]["bar"].value = pct
			_running_bars[idx]["label"].text = I18n.t("Running · %d%%") % int(pct)
		elif s["status"] == "dissolving" and _dissolving_cards.has(idx):
			var card: Control = _dissolving_cards[idx]
			_dissolving_cards.erase(idx)
			_play_dissolve(card, idx)
		elif s["status"] == "dissolving" and not _dissolving_cards.has(idx):
			state.finish_dissolve(terminal, idx)
			need_refresh = true
	if need_refresh:
		_render_plot()


func _play_dissolve(card: Control, idx: int) -> void:
	if not is_instance_valid(card):
		state.finish_dissolve(terminal, idx)
		_render_plot()
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(card, "modulate:a", 0.0, 0.50)
	tw.tween_property(card, "scale", Vector2(0.88, 0.72), 0.50)
	tw.chain().tween_callback(func():
		state.finish_dissolve(terminal, idx)
		state_changed.emit()
		if is_instance_valid(self) and _view == "plot":
			_render_plot())


func _render_plot() -> void:
	_view = "plot"
	_running_bars.clear()
	_dissolving_cards.clear()
	clear()
	add_title(terminal["name"], Ui.ACCENT)

	# 5 scientific attributes card
	var sci := PanelContainer.new()
	sci.mouse_filter = Control.MOUSE_FILTER_PASS
	sci.add_theme_stylebox_override("panel", Ui.box(Ui.BG, 14, Ui.PANEL_LIGHT, 1, 10))
	var sv := VBoxContainer.new()
	sv.mouse_filter = Control.MOUSE_FILTER_PASS
	sv.add_theme_constant_override("separation", 4)
	sv.add_child(Ui.raw_label("%s: %s · %s: %s" % [I18n.t("Topography"), I18n.t(terminal["topography"]), I18n.t("Agronomy"), I18n.t(terminal["agronomy"])], 18, Ui.TEXT))
	sv.add_child(Ui.raw_label("%s: %s · %s: %s" % [I18n.t("Pedology"), I18n.t(terminal["pedology"]), I18n.t("Biotope"), I18n.t(terminal["biotope"])], 18, Ui.MUTED))
	var hydro_line := "%s: %s · %s" % [I18n.t("Hydrology"), I18n.t(terminal["hydrology"]), I18n.t("Oil wells: %d") % int(terminal["oil_wells"])]
	if bool(terminal.get("has_port", false)):
		hydro_line += " · ⚓ " + I18n.t("Port built")
	sv.add_child(Ui.raw_label(hydro_line, 18, Ui.BLUE))
	if bool(terminal["hostile_tank"]):
		sv.add_child(Ui.label("Hostile armed faction present!", 19, Ui.BAD))
	sci.add_child(sv)
	content.add_child(sci)

	# Buildings & HP bars + Repair
	var blds: Array = terminal.get("buildings", [])
	content.add_child(Ui.label("Buildings & HP", 21, Ui.ACCENT))
	if blds.is_empty():
		content.add_child(Ui.label("No buildings yet on this plot.", 17, Ui.MUTED))
	else:
		var code := GameState.currency_code(terminal["faction"])
		for bi in blds.size():
			var b: Dictionary = blds[bi]
			var hp := clampf(float(b.get("hp", 100.0)), 0.0, 100.0)
			var row := HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_PASS
			row.add_theme_constant_override("separation", 8)
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.mouse_filter = Control.MOUSE_FILTER_PASS
			col.add_child(Ui.raw_label("%s · %s" % [I18n.t(b["name"]), I18n.t("HP %d%%") % int(round(hp))], 17, Ui.TEXT))
			var hp_col := Ui.GOOD if hp >= 65.0 else (Ui.WARN if hp >= 35.0 else Ui.BAD)
			col.add_child(Ui.bar(hp, hp_col, 10))
			row.add_child(col)
			var rcost := state.repair_cost(b)
			if rcost > 0:
				var rep := Ui.button(I18n.t("Repair (%d %s)") % [rcost, code], 16, Ui.WARN, Ui.BG)
				rep.custom_minimum_size = Vector2(130, 42)
				rep.disabled = state.currency[terminal["faction"]] < float(rcost)
				var b_idx := bi
				rep.pressed.connect(func():
					if state.repair_building(terminal, b_idx):
						state_changed.emit()
						_render_plot())
				row.add_child(rep)
			content.add_child(row)

	# Easy-mode cute monkey helper suggestion
	if state.difficulty == "facile":
		var best_id := state.best_easy_task_for(terminal, terminal["faction"])
		if state.tasks.has(best_id):
			var bt: Dictionary = state.tasks[best_id]
			var hint := I18n.t(bt["name"])
			if String(bt.get("easy_tip", "")) != "":
				hint += " — " + I18n.t(bt["easy_tip"])
			content.add_child(Ui.monkey_badge(hint))

	# Scrollable queue header
	content.add_child(Ui.raw_label(I18n.t("Task queue (%d active)") % state.active_slots_count(terminal), 22, Ui.ACCENT))

	for i in terminal["slots"].size():
		content.add_child(_slot_card(i))

	var close_btn := Ui.button("Close", 24, Ui.PANEL_LIGHT)
	close_btn.pressed.connect(close)
	content.add_child(close_btn)


func _slot_card(idx: int) -> PanelContainer:
	var s: Dictionary = terminal["slots"][idx]
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", Ui.box(Ui.PANEL_LIGHT.darkened(0.22), 14, Color(1, 1, 1, 0.1), 1, 10))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	match s["status"]:
		"empty":
			var b := Ui.button("Empty slot · Tap to choose a task", 20, Ui.PANEL_LIGHT)
			b.pressed.connect(func():
				_slot_idx = idx
				_confirm_slot = -1
				_render_categories())
			v.add_child(b)
		"pending":
			var t: Dictionary = state.tasks[s["task"]]
			v.add_child(Ui.raw_label("%s (%d %s)" % [I18n.t(t["name"]), int(t["cost"]), GameState.currency_code(terminal["faction"])], 21, Ui.ACCENT))
			v.add_child(Ui.label("Pending confirmation", 17, Ui.MUTED))
			if _confirm_slot == idx and _confirm_action == "cancel":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var yes_c := Ui.button("Yes, cancel", 19, Ui.BAD)
				yes_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				yes_c.pressed.connect(func():
					state.cancel_pending(terminal, idx)
					_confirm_slot = -1
					state_changed.emit()
					_render_plot())
				var no_c := Ui.button("Back", 19, Ui.PANEL)
				no_c.pressed.connect(func():
					_confirm_slot = -1
					_render_plot())
				row.add_child(yes_c)
				row.add_child(no_c)
				v.add_child(row)
			elif _confirm_slot == idx and _confirm_action == "launch":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var yes_l := Ui.button("Yes, launch", 19, Ui.GOOD, Ui.BG)
				yes_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				yes_l.pressed.connect(func():
					var anim := state.confirm_launch(terminal, idx)
					_confirm_slot = -1
					if anim != "":
						anim_triggered.emit(anim, terminal["primary_id"])
					state_changed.emit()
					_render_plot())
				var no_l := Ui.button("Back", 19, Ui.PANEL)
				no_l.pressed.connect(func():
					_confirm_slot = -1
					_render_plot())
				row.add_child(yes_l)
				row.add_child(no_l)
				v.add_child(row)
			else:
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 10)
				var red_btn := Ui.button("Cancel task", 20, Ui.BAD)
				red_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				red_btn.pressed.connect(func():
					_confirm_slot = idx
					_confirm_action = "cancel"
					_render_plot())
				var green_btn := Ui.button("Launch task", 20, Ui.GOOD, Ui.BG)
				green_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				green_btn.pressed.connect(func():
					_confirm_slot = idx
					_confirm_action = "launch"
					_render_plot())
				row.add_child(red_btn)
				row.add_child(green_btn)
				v.add_child(row)
		"running":
			var t: Dictionary = state.tasks[s["task"]]
			v.add_child(Ui.raw_label("%s · %s" % [I18n.t(t["name"]), state.rg_name(t["rg"])], 20, Ui.TEXT))
			var pct := clampf(float(s["progress_pct"]), 0.0, 100.0)
			var bar := Ui.bar(pct, Ui.GOOD, 16)
			v.add_child(bar)
			var lbl := Ui.raw_label(I18n.t("Running · %d%%") % int(pct), 17, Ui.MUTED)
			v.add_child(lbl)
			_running_bars[idx] = {"bar": bar, "label": lbl}
			_dissolving_cards[idx] = card
		"dissolving":
			var t: Dictionary = state.tasks[s["task"]]
			v.add_child(Ui.raw_label(I18n.t(t["name"]), 20, Ui.GOOD))
			v.add_child(Ui.label("Completing...", 17, Ui.GOOD))
			_dissolving_cards[idx] = card
	return card


func _render_categories() -> void:
	_view = "categories"
	clear()
	add_title("Choose a category", Ui.ACCENT)
	var f: String = terminal["faction"]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for c in state.categories:
		var col := Color(c["color"])
		var b := Ui.button(c["name"], 21, col.darkened(0.28), Ui.TEXT)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		b.icon = Ui.tex(String(c["icon"]))
		b.expand_icon = true
		var cid: String = c["id"]
		# Easy mode: highlight categories containing priority recommended tasks!
		if state.difficulty == "facile" and state.category_has_priority(terminal, f, cid):
			var glow := Ui.box(col.darkened(0.10), 16, Color("#f2d04b"), 3, 8)
			glow.shadow_color = Color(0.95, 0.82, 0.25, 0.55)
			glow.shadow_size = 8
			b.add_theme_stylebox_override("normal", glow)
			b.text = "★ " + b.text
		b.pressed.connect(func():
			_cat_id = cid
			_render_tasks())
		grid.add_child(b)
	content.add_child(grid)
	var back_btn := Ui.button("Back", 22, Ui.PANEL)
	back_btn.pressed.connect(_render_plot)
	content.add_child(back_btn)


func _render_tasks() -> void:
	_view = "tasks"
	clear()
	add_title("Choose a task", Ui.ACCENT)
	var f: String = terminal["faction"]
	var cur_code := GameState.currency_code(f)
	var prios := state.priority_tasks_for(terminal, f) if state.difficulty == "facile" else []

	for t in state.tasks_for_category(f, _cat_id):
		var tid: String = t["id"]
		var miss := state.missing_prereqs(f, tid)
		var problem := state.can_queue_task(terminal, tid)
		var is_priority := prios.has(tid) and problem == ""
		var is_locked := not miss.is_empty()
		var dur_h := float(t["duration_hours"])
		var dur_s := int(round(dur_h * GameState.REAL_SECONDS_PER_GAME_HOUR))
		var line := "%s%s\n%s · %s" % [
			"★ " if is_priority else "",
			I18n.t(t["name"]),
			state.rg_name(t["rg"]),
			I18n.t("Cost: %d %s · Duration: %.1fh (~%ds)") % [int(t["cost"]), cur_code, dur_h, dur_s],
		]
		if is_priority:
			line += "\n" + I18n.t("★ Priority task")
		if bool(t.get("non_eco", false)):
			line += "\n⚠ " + I18n.t("Non-ecological (cheap/high profit)")
		if problem != "":
			line += "\n(" + problem + ")"

		var bg := Color("#543b2a") if bool(t.get("non_eco", false)) else Ui.PANEL_LIGHT
		var b := Ui.button(line, 18, bg)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = problem != ""
		b.custom_minimum_size = Vector2(0, 98)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.mouse_filter = Control.MOUSE_FILTER_PASS

		if is_locked:
			# Red blocking highlight for missing mandatory prerequisite!
			var red_style := Ui.box(Color("#5a1d22"), 16, Color("#ff5252"), 3, 10)
			b.add_theme_stylebox_override("disabled", red_style)
			b.add_theme_stylebox_override("normal", red_style)
			b.add_theme_color_override("font_disabled_color", Color("#ffd6d6"))
			if state.difficulty == "facile":
				b.tooltip_text = I18n.t("Missing prerequisite: %s") % ", ".join(miss)
		elif is_priority:
			# Easy-mode golden/green priority glow highlight!
			var prio_style := Ui.box(Color("#1f5c3e"), 16, Color("#f2d04b"), 3, 10)
			prio_style.shadow_color = Color(0.45, 0.92, 0.52, 0.55)
			prio_style.shadow_size = 10
			b.add_theme_stylebox_override("normal", prio_style)
			b.add_theme_stylebox_override("hover", prio_style)

		for c in state.categories:
			if c["id"] == _cat_id:
				b.icon = Ui.tex(String(c["icon"]))
				b.expand_icon = true
				break
		b.pressed.connect(func():
			if state.queue_task(terminal, _slot_idx, tid):
				state_changed.emit()
				_render_plot())
		content.add_child(b)

		# Easy-mode missing prerequisite inline tooltip OR monkey priority tip
		if state.difficulty == "facile" and is_locked:
			var lock_badge := PanelContainer.new()
			lock_badge.mouse_filter = Control.MOUSE_FILTER_PASS
			lock_badge.add_theme_stylebox_override("panel", Ui.box(Color("#47171b"), 10, Color("#ff5252"), 1, 6))
			lock_badge.add_child(Ui.raw_label("🔒 " + (I18n.t("Missing prerequisite: %s") % ", ".join(miss)), 16, Color("#ffd8d8")))
			content.add_child(lock_badge)
		elif state.difficulty == "facile" and is_priority and String(t.get("easy_tip", "")) != "":
			content.add_child(Ui.monkey_badge(String(t["easy_tip"])))

	var back_btn := Ui.button("Back", 22, Ui.PANEL)
	back_btn.pressed.connect(_render_categories)
	content.add_child(back_btn)

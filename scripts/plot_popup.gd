class_name PlotPopup
extends ModalPanel
## Popup d'un territoire : valeur, conseil, 3 emplacements de tâches avec barres de progression.

signal state_changed

var state: GameState
var plot: Dictionary


func _init(game: GameState, p: Dictionary) -> void:
	super(110, 110)
	state = game
	plot = p
	_render_plot()


func _render_plot() -> void:
	clear()
	var tropic: bool = plot["faction"] == "tropicaux"
	add_title(plot["name"])
	content.add_child(PlotLandscape.new(plot, state.hard()))
	content.add_child(Ui.label(I18n.t("%s : %d") % ["Carbon-Hydrix value" if tropic else "Cultural value", state.plot_value(plot)], 30))
	content.add_child(_stat("Economy", plot["econ"], Ui.BLUE))
	content.add_child(_stat("Soil" if tropic else "Satisfaction", plot["soil"], Ui.GOOD))
	if state.beginner:
		content.add_child(Ui.label("Beginner tip: start order-1 tasks first, then 2, then 3. Finishing a task before the one it depends on makes it fail.", 21, Ui.MUTED))
	content.add_child(Ui.label(I18n.t("Technical means available: ") + state.means_summary(plot["faction"]), 19, Ui.MUTED))
	for i in GameState.SLOTS:
		content.add_child(_slot_row(i))
	var close_button := Ui.button("Close", 28, Ui.PANEL)
	close_button.pressed.connect(close)
	content.add_child(close_button)


func _stat(text: String, value: float, color: Color) -> Control:
	var row := HBoxContainer.new()
	var l := Ui.label(text, 22, Ui.MUTED)
	l.custom_minimum_size = Vector2(170, 0)
	row.add_child(l)
	var b := Ui.bar(value * 100.0, color, 18)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return row


func _slot_row(i: int) -> Control:
	var s: Dictionary = plot["slots"][i]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.box(Ui.PANEL_LIGHT, 16, Color(0, 0, 0, 0), 0, 12))
	var v := VBoxContainer.new()
	card.add_child(v)
	match s["status"]:
		"empty":
			var b := Ui.button(I18n.t("+ Task %d: assign") % (i + 1), 26, Ui.PANEL, Ui.MUTED)
			b.pressed.connect(_render_choose.bind(i))
			v.add_child(b)
		"running":
			var t: Dictionary = state.tasks[s["task"]]
			v.add_child(Ui.label(t["name"], 24))
			v.add_child(Ui.bar(100.0 * s["progress"] / float(t["duration"]), Ui.ACCENT, 18))
			v.add_child(Ui.label(I18n.t("Turn %d/%d · %s") % [s["progress"], int(t["duration"]), state.bot_name(t["bot"])], 19, Ui.MUTED))
		"done":
			v.add_child(Ui.label(state.tasks[s["task"]]["name"], 24, Ui.GOOD))
			v.add_child(Ui.label("Done", 19, Ui.MUTED))
		"failed":
			v.add_child(Ui.label(state.tasks[s["task"]]["name"], 24, Ui.BAD))
			var b := Ui.button("Failed: tap to free the slot", 20, Ui.PANEL, Ui.MUTED)
			b.pressed.connect(func():
				state.clear_slot(plot, i)
				state_changed.emit()
				_render_plot())
			v.add_child(b)
	return card


func _render_choose(slot_idx: int) -> void:
	clear()
	add_title("Choose a task")
	for t in state.available_tasks(plot["faction"]):
		var problem := state.assign_problem(plot, slot_idx, t["id"])
		var text := I18n.t("%s\n%s · %d CH · %d turns · order %d") % [t["name"], state.bot_name(t["bot"]), int(t["cost"]), int(t["duration"]), int(t["order"])]
		var means := state.means_text(t)
		if means != "":
			text += "\n" + I18n.t("Means: ") + means
		if t.has("requires"):
			text += "\n" + I18n.t("Depends on the other faction")
		if problem != "":
			text += I18n.t("\n(%s)") % problem
		var b := Ui.button(text, 21, Ui.PANEL_LIGHT)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = problem != ""
		b.custom_minimum_size = Vector2(0, 112)
		var task_id: String = t["id"]
		b.pressed.connect(func():
			state.assign(plot, slot_idx, task_id)
			state_changed.emit()
			_render_plot())
		content.add_child(b)
		if state.beginner and (t.has("prereq") or t.has("requires_label")):
			var hint := ""
			if t.has("prereq"):
				hint += I18n.t("Prerequisite: %s. ") % I18n.t(state.tasks[t["prereq"]]["name"])
			if t.has("requires_label"):
				hint += I18n.t(t["requires_label"])
			content.add_child(Ui.label(I18n.t("Hint: ") + hint, 19, Ui.MUTED))
	var back_button := Ui.button("Back", 26, Ui.PANEL)
	back_button.pressed.connect(_render_plot)
	content.add_child(back_button)

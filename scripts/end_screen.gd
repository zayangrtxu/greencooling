class_name EndScreen
extends Control
## End of game with lightweight <=20s procedural vector cinematics for Victory & GAME OVER.

signal replay
signal menu

var state: GameState
var cinematic: VectorCinematic


func _init(game: GameState) -> void:
	state = game


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 14)
	box.add_child(Ui.margin(inner, 28))
	if state.won:
		inner.add_child(Ui.label("A well-earned retirement", 48, Ui.ACCENT))
		inner.add_child(Ui.label("\"You see, this used to be a desert, and look at the paradise it has become! We must protect it.\"", 26, Ui.TEXT))
	else:
		inner.add_child(Ui.label("Game over", 54, Ui.BAD))
		var why := "World war broke out: repeated droughts and floods in the north, total ecological desolation in the south."
		if state.end_reason == "rebellion":
			why = "Rebellion toppled the project: repeated droughts and floods in the north, total ecological desolation in the south."
		inner.add_child(Ui.label(why, 24, Ui.TEXT))
		inner.add_child(Ui.label("Every failure teaches: try again, and above all cooperate with the other faction.", 21, Ui.MUTED))

	# Lightweight <=20s procedural vector ending cinematic
	cinematic = VectorCinematic.new("victory" if state.won else "defeat")
	cinematic.custom_minimum_size = Vector2(0, 340)
	inner.add_child(cinematic)

	var cine_btns := HBoxContainer.new()
	cine_btns.add_theme_constant_override("separation", 12)
	var replay_c := Ui.button("Replay cinematic", 20, Ui.PANEL)
	replay_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_c.pressed.connect(func(): cinematic.restart())
	var skip_c := Ui.button("Skip", 20, Ui.PANEL)
	skip_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_c.pressed.connect(func(): cinematic.skip_to_end())
	cine_btns.add_child(replay_c)
	cine_btns.add_child(skip_c)
	inner.add_child(cine_btns)

	inner.add_child(Ui.raw_label("%s · %s · %s" % [I18n.t("Score: %d") % state.score(), I18n.t("Grade: %s") % state.grade(), state.clock_text()], 24, Ui.ACCENT))
	var again := Ui.button("Play again", 34, Ui.ACCENT, Ui.BG)
	again.pressed.connect(func(): replay.emit())
	inner.add_child(again)
	var home := Ui.button("Main menu", 26, Ui.PANEL)
	home.pressed.connect(func(): menu.emit())
	inner.add_child(home)


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), Color("#11352d") if state.won else Color("#2b1917"))

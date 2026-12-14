extends SceneTree
## Simulation headless : des parties jouées par l'IA des deux côtés, pour vérifier
## que la logique tourne sans erreur et que l'équilibrage reste plausible.
## Lancement : godot --headless --path . --script res://tests/simulate.gd

func _init() -> void:
	var wins := 0
	var losses := 0
	var timeouts := 0
	var turns_total := 0
	var n := 200
	for i in n:
		var g := GameState.new()
		g.new_game("tropicaux" if i % 2 == 0 else "septentrionaux", "libre", ["facile", "moyen", "difficile"][i % 3], false, i)
		var guard := 0
		while not g.finished and guard < 150:
			g.ai_play(g.player_faction, 2)
			g.end_turn()
			guard += 1
		turns_total += g.turn
		if g.finished and g.won:
			wins += 1
		elif g.finished:
			losses += 1
		else:
			timeouts += 1
	print("Parties : %d | victoires : %d | défaites : %d | sans issue : %d | tours moyens : %.1f" % [n, wins, losses, timeouts, turns_total / float(n)])
	quit()

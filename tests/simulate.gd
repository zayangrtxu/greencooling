extends SceneTree
## Headless balance simulation for GreenCooling v0.5 real-time engine.

func _init() -> void:
	for diff in ["facile", "moyen", "difficile"]:
		var g := GameState.new()
		g.new_game("tropicaux", "fixe", diff, false, 123)
		var completed := 0
		var migrations := 0
		for _s in 300:
			var ev := g.tick(2.0)
			completed += ev["completed"].size()
			migrations += ev["migrations"].size()
			for c in ev["completed"]:
				g.finish_dissolve(c["terminal"], c["slot_idx"])
		print("Sim [%s]: %s | CHX=%.0f CSX=%.0f | AI completed=%d migrations=%d | Att T=%.1f S=%.1f" % [
			diff, g.clock_text(), g.currency["tropicaux"], g.currency["septentrionaux"],
			completed, migrations, g.attractiveness("tropicaux"), g.attractiveness("septentrionaux")
		])
	quit()

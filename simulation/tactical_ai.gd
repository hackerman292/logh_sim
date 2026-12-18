extends RefCounted

func plan(battle, side: String) -> void:
	var friends: Array = battle.living(side)
	var foes: Array = battle.living("alliance" if side == "imperial" else "imperial")
	# Give capital ships first choice, then escorts.
	for unit in friends:
		if battle.points_used(side) >= battle.POINTS or foes.is_empty():
			break
		var best = null
		var best_score := INF
		for foe in foes:
			var score: float = unit.position.distance_to(foe.position) + float(foe.hull + foe.shield) * 0.06
			if score < best_score:
				best_score = score
				best = foe
		if best == null:
			continue
		var distance: float = unit.position.distance_to(best.position)
		if distance <= float(unit.stats["range"]) and unit.ammo > 0:
			battle.queue_order(unit.id, "attack", best.id)
		elif distance > 0.1:
			var step: float = minf(float(unit.stats["speed"]), maxf(0.0, distance - float(unit.stats["range"]) * 0.75))
			var destination: Vector2 = unit.position.move_toward(best.position, step)
			battle.queue_order(unit.id, "move", destination)

extends SceneTree

const Battle = preload("res://simulation/battle_engine.gd")
const AI = preload("res://simulation/tactical_ai.gd")
var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func _initialize() -> void:
	var battle = Battle.new()
	battle.setup(123)
	check(battle.units.size() == 10, "initial fleet size")
	check(battle.living("imperial").size() == 5, "imperial fleet")
	check(not battle.queue_order(0, "attack", 1), "friendly attack rejected")
	check(not battle.queue_order(0, "attack", 5), "out-of-range attack rejected")
	check(not battle.queue_order(0, "move", Vector2(500, 0)), "out-of-bounds move rejected")
	check(battle.queue_order(0, "move", Vector2(-25, 0)), "legal move accepted")
	check(battle.queue_order(0, "hold", null), "queued order can be replaced")
	for i in range(1, 4):
		check(battle.queue_order(i, "hold", null), "command point available")
	check(not battle.queue_order(4, "hold", null), "command budget enforced")
	battle.cancel(1)
	check(battle.points_used("imperial") == 3, "cancel refunds command point")
	var unit = battle.get_unit(0)
	var old_hull: int = unit.hull
	var damage: Dictionary = unit.apply_hit(unit.shield + 20)
	check(unit.hull == old_hull - (20 - int(unit.stats.armor)), "armor reduces hull damage")
	check(damage.shield > 0 and unit.shield == 0, "shields absorb first")
	var first := self_play(944)
	var second := self_play(944)
	check(first == second, "seeded simulation reproducible")
	check(first.hits > 0, "AI produces combat events")
	check(first.turns <= 31, "battle terminates within turn limit")
	print("Battle tests: ", checks, " checks, ", failures, " failures. Self-play: ", first)
	quit(1 if failures else 0)

func self_play(seed_value: int) -> Dictionary:
	var battle = Battle.new()
	var ai = AI.new()
	battle.setup(seed_value)
	var hits := 0
	var invariant_ok := true
	while battle.winner == "" and battle.turn <= 31:
		ai.plan(battle, "imperial")
		var events: Array = battle.resolve("imperial")
		for event in events:
			if event.type == "hit":
				hits += 1
		for u in battle.units:
			invariant_ok = invariant_ok and u.hull >= 0 and u.shield >= 0 and u.ammo >= 0
			invariant_ok = invariant_ok and absf(u.position.x) <= Battle.LIMIT.x and absf(u.position.y) <= Battle.LIMIT.y
	check(invariant_ok, "resource and position invariants")
	return {"winner": battle.winner, "turns": battle.turn, "hits": hits, "imperial": battle.strength("imperial"), "alliance": battle.strength("alliance")}

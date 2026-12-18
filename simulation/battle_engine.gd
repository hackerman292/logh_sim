extends RefCounted

const Unit = preload("res://simulation/battle_unit.gd")
const AI = preload("res://simulation/tactical_ai.gd")
const LIMIT := Vector2(54, 36)
const POINTS := 4
var units: Array = []
var orders: Dictionary = {}
var turn := 1
var winner := ""
var rng := RandomNumberGenerator.new()

func setup(seed_value: int = 8241) -> void:
	rng.seed = seed_value
	units.clear()
	orders.clear()
	turn = 1
	winner = ""
	var roles := ["battleship", "cruiser", "cruiser", "scout", "scout"]
	var offsets := [Vector2(-29, 0), Vector2(-32, -13), Vector2(-32, 13), Vector2(-23, -23), Vector2(-23, 23)]
	for side in ["imperial", "alliance"]:
		for i in range(roles.size()):
			var p: Vector2 = offsets[i]
			if side == "alliance":
				p.x = -p.x
			units.append(Unit.new(units.size(), side, roles[i], p))

func get_unit(id: int):
	for unit in units:
		if unit.id == id:
			return unit
	return null

func living(side: String) -> Array:
	return units.filter(func(u): return u.faction == side and u.alive())

func queue_order(id: int, type: String, target) -> bool:
	if winner != "":
		return false
	var unit = get_unit(id)
	if unit == null or not unit.alive() or not type in ["move", "attack", "hold"]:
		return false
	if not orders.has(id) and points_used(unit.faction) >= POINTS:
		return false
	if type == "move":
		if not target is Vector2 or absf(target.x) > LIMIT.x or absf(target.y) > LIMIT.y:
			return false
		if unit.position.distance_to(target) > float(unit.stats["speed"]) + 0.01:
			return false
	elif type == "attack":
		var enemy = get_unit(int(target))
		if enemy == null or not enemy.alive() or enemy.faction == unit.faction or unit.ammo <= 0 or unit.cooldown > 0:
			return false
		if unit.position.distance_to(enemy.position) > float(unit.stats["range"]):
			return false
	orders[id] = {"type": type, "target": target}
	return true

func points_used(side: String) -> int:
	var count := 0
	for id in orders:
		var unit = get_unit(id)
		if unit != null and unit.faction == side:
			count += 1
	return count

func cancel(id: int) -> void:
	orders.erase(id)

func resolve(player_side: String) -> Array:
	if winner != "":
		return []
	var enemy_side := "alliance" if player_side == "imperial" else "imperial"
	var ai = AI.new()
	ai.plan(self, enemy_side)
	var events: Array = []
	# Movement resolves before attacks. Targets can move out of range.
	var ids := orders.keys()
	ids.sort()
	for id in ids:
		var unit = get_unit(id)
		var order: Dictionary = orders[id]
		if unit.alive() and order.type == "move":
			var old: Vector2 = unit.position
			unit.position = order.target
			if old.distance_to(unit.position) > 0.01:
				unit.heading = (unit.position - old).angle()
			events.append({"type": "move", "id": id, "from": old, "to": unit.position})
	var attack_ids := ids.duplicate()
	if turn % 2 == 0:
		attack_ids.reverse()
	for id in attack_ids:
		var unit = get_unit(id)
		var order: Dictionary = orders[id]
		if not unit.alive() or order.type != "attack":
			continue
		var target = get_unit(order.target)
		if target == null or not target.alive() or unit.ammo <= 0:
			continue
		if unit.position.distance_to(target.position) > float(unit.stats["range"]):
			events.append({"type": "miss", "id": id, "target": target.id, "reason": "out of range"})
			continue
		unit.heading = (target.position - unit.position).angle()
		unit.ammo -= 1
		unit.cooldown = 2
		if rng.randf() <= float(unit.stats["accuracy"]):
			var amount := int(unit.stats["power"])
			var incoming: float = (unit.position - target.position).angle()
			var flank := absf(wrapf(incoming - target.heading, -PI, PI)) > PI * 0.65
			if flank:
				amount = roundi(amount * 1.2)
			var damage: Dictionary = target.apply_hit(amount)
			events.append({"type": "hit", "id": id, "target": target.id, "damage": damage, "destroyed": not target.alive(), "flank": flank})
		else:
			events.append({"type": "miss", "id": id, "target": target.id, "reason": "evaded"})
	for unit in units:
		unit.cooldown = maxi(0, unit.cooldown - 1)
		if unit.alive():
			unit.shield = mini(int(unit.stats["shield"]), unit.shield + 4)
	orders.clear()
	if living("imperial").is_empty():
		winner = "alliance"
	elif living("alliance").is_empty():
		winner = "imperial"
	elif turn >= 30:
		var a := strength("imperial")
		var b := strength("alliance")
		winner = "imperial" if a > b else ("alliance" if b > a else "draw")
	turn += 1
	return events

func strength(side: String) -> int:
	var total := 0
	for unit in living(side):
		total += unit.hull + unit.shield
	return total

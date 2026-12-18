extends RefCounted

var systems: Array = []
var player := "imperial"
var enemy := "alliance"
var player_location := 0
var enemy_location := 7
var player_home := 0
var enemy_home := 7
var turn := 1
var encounter := false
var winner := ""
var enemy_active := true
var seed_value := 0

func setup(side: String, map_seed: int) -> void:
	player = side
	enemy = "alliance" if side == "imperial" else "imperial"
	seed_value = map_seed
	player_home = 0 if side == "imperial" else 7
	enemy_home = 7 - player_home
	player_location = player_home
	enemy_location = enemy_home
	enemy_active = true
	turn = 1
	encounter = false
	winner = ""
	systems.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	var positions := [Vector2(0.10, 0.50), Vector2(0.23, 0.24), Vector2(0.35, 0.70), Vector2(0.46, 0.34), Vector2(0.61, 0.72), Vector2(0.71, 0.28), Vector2(0.83, 0.60), Vector2(0.92, 0.36)]
	var names := ["Aster Reach", "Vesper Gate", "Cinder Vale", "Orison", "Pelagic", "Nacre Drift", "Sable Crossing", "Meridian Crown"]
	for i in range(positions.size()):
		var p: Vector2 = positions[i]
		p += Vector2(rng.randf_range(-0.025, 0.025), rng.randf_range(-0.07, 0.07))
		var owner := "neutral"
		if i == 0:
			owner = "imperial"
		elif i == 7:
			owner = "alliance"
		systems.append({"name": names[i], "position": p, "owner": owner, "links": [], "yield": rng.randi_range(2, 7)})
	for edge in [[0,1], [0,2], [1,3], [2,3], [2,4], [3,5], [3,4], [4,6], [5,6], [5,7], [6,7]]:
		link(edge[0], edge[1])
	if rng.randf() > 0.5:
		link(1, 2)
	else:
		link(4, 5)

func link(a: int, b: int) -> void:
	systems[a].links.append(b)
	systems[b].links.append(a)

func distance_between(start: int, goal: int) -> int:
	var queue: Array = [[start, 0]]
	var seen := {start: true}
	while not queue.is_empty():
		var item: Array = queue.pop_front()
		if item[0] == goal:
			return item[1]
		for n in systems[item[0]].links:
			if not seen.has(n):
				seen[n] = true
				queue.append([n, item[1] + 1])
	return 999

func deploy(destination: int) -> bool:
	if winner != "" or encounter or not systems[player_location].links.has(destination):
		return false
	player_location = destination
	if enemy_active and player_location == enemy_location:
		encounter = true
		return true
	systems[player_location].owner = player
	if player_location == enemy_home:
		winner = player
		return true
	advance_enemy()
	turn += 1
	return true

func advance_enemy() -> void:
	if not enemy_active:
		return
	var best := enemy_location
	var best_distance := distance_between(enemy_location, player_location)
	for n in systems[enemy_location].links:
		var d := distance_between(n, player_location)
		if d < best_distance:
			best = n
			best_distance = d
	enemy_location = best
	if enemy_location == player_location:
		encounter = true
	else:
		systems[enemy_location].owner = enemy
		if enemy_location == player_home:
			winner = enemy

func wait_turn() -> void:
	if winner == "" and not encounter:
		advance_enemy()
		turn += 1

func finish_encounter(player_won: bool, drawn: bool = false) -> void:
	encounter = false
	if drawn:
		winner = "draw"
	elif player_won:
		enemy_active = false
		systems[player_location].owner = player
		if player_location == enemy_home:
			winner = player
	else:
		winner = enemy

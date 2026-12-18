extends SceneTree

const Galaxy = preload("res://simulation/galaxy.gd")
var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func _initialize() -> void:
	run_tests.call_deferred()

func run_tests() -> void:
	for seed_value in [12, 29, 543]:
		for side in ["imperial", "alliance"]:
			var galaxy = Galaxy.new()
			galaxy.setup(side, seed_value)
			check(galaxy.systems.size() == 8, "eight systems")
			for i in range(8):
				check(galaxy.distance_between(galaxy.player_home, i) < 999, "connected system")
			check(not galaxy.deploy(galaxy.enemy_home), "non-adjacent deployment rejected")
			var neighbor: int = galaxy.systems[galaxy.player_location].links[0]
			check(galaxy.deploy(neighbor), "adjacent deployment accepted")
			check(galaxy.systems[neighbor].owner == side or galaxy.encounter, "capture or encounter")
			for i in range(8):
				if galaxy.encounter or galaxy.winner != "":
					break
				galaxy.wait_turn()
			check(galaxy.encounter, "opponent reaches player")
			galaxy.finish_encounter(true)
			check(not galaxy.enemy_active and not galaxy.encounter, "victory resolves encounter")
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.start_game("alliance")
	check(scene.galaxy_screen != null, "galaxy screen opened")
	for i in range(8):
		if scene.campaign.encounter:
			break
		scene.advance_galaxy()
	check(scene.campaign.encounter, "encounter available in UI")
	scene.begin_engagement(true)
	check(scene.battle.winner != "", "simulation completes")
	scene.finish_engagement()
	check(scene.galaxy_screen != null, "return to galaxy")
	scene.queue_free()
	await process_frame
	print("Campaign tests: ", checks, " checks, ", failures, " failures.")
	quit(1 if failures else 0)

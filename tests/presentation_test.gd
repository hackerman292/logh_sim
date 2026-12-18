extends SceneTree

var failures := 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func _initialize() -> void:
	run_tests.call_deferred()

func run_tests() -> void:
	Engine.time_scale = 8
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.start_game("imperial")
	scene.enter_battle()
	var attacker = scene.battle.get_unit(0)
	var target = scene.battle.get_unit(5)
	target.position = attacker.position + Vector2(15, 0)
	scene.refresh_ships()
	check(scene.battle.queue_order(attacker.id, "attack", target.id), "attack queued")
	scene.refresh_ui()
	await scene.end_turn()
	check(not scene.busy, "animation completes")
	check(scene.battle.turn == 2, "turn advances")
	check(attacker.ammo == int(attacker.stats.ammo) - 1, "attack consumes ammunition")
	scene.perspective = true
	scene.update_camera()
	check(scene.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "perspective camera")
	scene.perspective = false
	scene.update_camera()
	check(scene.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "orthographic camera")
	scene.queue_free()
	await process_frame
	Engine.time_scale = 1
	print("Presentation tests: ", failures, " failures.")
	quit(1 if failures else 0)

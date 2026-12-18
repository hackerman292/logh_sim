extends SceneTree

func _initialize() -> void:
	run_check.call_deferred()

func run_check() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in range(12):
		await process_frame
	await capture("command-selection.png")
	scene.start_game("imperial")
	for i in range(12):
		await process_frame
	await capture("galaxy-preview.png")
	scene.enter_battle()
	for i in range(12):
		await process_frame
	var result := await capture("prototype-preview.png")
	quit(0 if result == OK else 1)

func capture(filename: String) -> Error:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		printerr("No rendered frame available.")
		return ERR_CANT_CREATE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs"))
	var result := image.save_png("res://docs/" + filename)
	print("Preview saved: ", result)
	return result

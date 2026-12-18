extends Node3D

const EngineModel = preload("res://simulation/battle_engine.gd")
const Ships = preload("res://presentation/ship_renderer.gd")
const Space = preload("res://presentation/space_scene.gd")
const Galaxy = preload("res://simulation/galaxy.gd")
const GalaxyScreen = preload("res://presentation/galaxy_screen.gd")
const TacticalAI = preload("res://simulation/tactical_ai.gd")
var battle = EngineModel.new()
var campaign = Galaxy.new()
var galaxy_screen
var models = Ships.new()
var camera := Camera3D.new()
var ships_root := Node3D.new()
var markers := Node3D.new()
var ship_nodes: Dictionary = {}
var selected: Array = []
var player := "imperial"
var mode := "move"
var formation := 0
var busy := false
var started := false
var camera_target := Vector3.ZERO
var zoom := 70.0
var orbit := 0.0
var perspective := false
var dragging := false
var ui := Control.new()
var modal: ColorRect
var turn_label: Label
var unit_label: Label
var hint_label: Label
var log_label: Label
var end_button: Button
var formation_button: Button
var move_button: Button
var attack_button: Button
var log_lines: Array[String] = []
var accent := Color("#65c9ed")
var text_color := Color("#e3edf7")
var muted := Color("#9db2c9")
var panel_color := Color(0.035, 0.065, 0.105, 0.94)

func _ready() -> void:
	var space = Space.new()
	add_child(space)
	add_child(ships_root)
	add_child(markers)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom
	camera.far = 600
	camera.current = true
	update_camera()
	battle.setup()
	refresh_ships()
	build_ui()
	refresh_ui()
	show_briefing()

func update_camera() -> void:
	var offset := Vector3(20, 72, 68).rotated(Vector3.UP, orbit)
	camera.position = camera_target + offset
	camera.look_at(camera_target, Vector3.UP)
	if perspective:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = rad_to_deg(2.0 * atan(zoom / (2.0 * offset.length())))
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = zoom

func world(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)

func refresh_ships() -> void:
	for child in ships_root.get_children():
		ships_root.remove_child(child)
		child.queue_free()
	ship_nodes.clear()
	for unit in battle.units:
		if not unit.alive():
			continue
		var ship: Node3D = models.create_ship(unit.faction, unit.kind, float(unit.stats["scale"]))
		ship.position = world(unit.position)
		ship.rotation.y = -unit.heading
		ships_root.add_child(ship)
		ship_nodes[unit.id] = ship
	refresh_markers()

func clear_markers() -> void:
	for child in markers.get_children():
		markers.remove_child(child)
		child.queue_free()

func ring(at: Vector3, radius: float, color: Color) -> void:
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for i in range(48):
		var a := TAU * float(i) / 48.0
		var b := TAU * float(i + 1) / 48.0
		mesh.surface_add_vertex(at + Vector3(cos(a), 0, sin(a)) * radius)
		mesh.surface_add_vertex(at + Vector3(cos(b), 0, sin(b)) * radius)
	mesh.surface_end()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	markers.add_child(instance)

func refresh_markers() -> void:
	clear_markers()
	for unit in battle.units:
		if not unit.alive():
			continue
		var col := Color("#e7bd72") if unit.faction == "imperial" else Color("#68c8ff")
		ring(world(unit.position) + Vector3.DOWN * 0.3, 4.2 * float(unit.stats["scale"]), Color(col, 0.55))
		if unit.id in selected:
			ring(world(unit.position) + Vector3.DOWN * 0.23, 5.1 * float(unit.stats["scale"]), Color("#a4f4ff"))
			if mode == "attack":
				ring(world(unit.position) + Vector3.DOWN * 0.4, float(unit.stats["range"]), Color(0.36, 0.77, 0.95, 0.3))
		if battle.orders.has(unit.id):
			var order: Dictionary = battle.orders[unit.id]
			if order.type == "move":
				ring(world(order.target) + Vector3.DOWN * 0.2, 1.5, Color("#75e9dc"))

func make_panel(parent: Control, anchor: Rect2, offset: Rect2) -> Panel:
	var p := Panel.new()
	parent.add_child(p)
	place(p, anchor, offset)
	var style := StyleBoxFlat.new()
	style.bg_color = panel_color
	style.border_color = Color("#31475d")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p

func place(node: Control, anchor: Rect2, offset: Rect2) -> void:
	node.anchor_left = anchor.position.x
	node.anchor_top = anchor.position.y
	node.anchor_right = anchor.size.x
	node.anchor_bottom = anchor.size.y
	node.offset_left = offset.position.x
	node.offset_top = offset.position.y
	node.offset_right = offset.end.x
	node.offset_bottom = offset.end.y

func label(parent: Control, content: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = content
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(parent: Control, caption: String, pos: Vector2, size: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.position = pos
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = {"normal": Color("#172d41"), "hover": Color("#23465d"), "pressed": Color("#24627b"), "disabled": Color("#162333")}[state]
		style.border_color = Color("#37536b")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		b.add_theme_stylebox_override(state, style)
	b.add_theme_font_size_override("font_size", 15)
	parent.add_child(b)
	return b

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI", "Arial"])
	ui.add_theme_font_override("font", font)
	var top := make_panel(ui, Rect2(0, 0, 1, 0), Rect2(12, 10, -24, 62))
	label(top, "GALACTIC WARFARE", Vector2(18, 5), 23, text_color)
	label(top, "TACTICAL COMMAND  /  PROTOTYPE 01", Vector2(19, 34), 12, accent)
	turn_label = label(top, "", Vector2.ZERO, 18, text_color)
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	place(turn_label, Rect2(1, 0, 1, 0), Rect2(-320, 0, 300, 62))
	turn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var log_panel := make_panel(ui, Rect2(1, 0, 1, 0), Rect2(-284, 84, 272, 151))
	label(log_panel, "COMMAND LOG", Vector2(13, 8), 13, accent)
	log_label = label(log_panel, "", Vector2(13, 31), 14, muted)
	log_label.size = Vector2(246, 112)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var info := make_panel(ui, Rect2(0, 1, 0, 1), Rect2(12, -157, 365, 145))
	label(info, "UNIT STATUS", Vector2(15, 8), 13, accent)
	unit_label = label(info, "", Vector2(15, 32), 17, text_color)
	unit_label.size = Vector2(337, 74)
	unit_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var commands := make_panel(ui, Rect2(1, 1, 1, 1), Rect2(-458, -157, 446, 145))
	label(commands, "ORDERS", Vector2(14, 7), 13, accent)
	move_button = button(commands, "Move [M]", Vector2(14, 32), Vector2(130, 34), func(): set_mode("move"))
	attack_button = button(commands, "Attack [A]", Vector2(150, 32), Vector2(130, 34), func(): set_mode("attack"))
	formation_button = button(commands, "Line", Vector2(286, 32), Vector2(144, 34), cycle_formation)
	end_button = button(commands, "End turn  ·  Enter", Vector2(14, 76), Vector2(416, 35), end_turn)
	hint_label = label(commands, "", Vector2(14, 115), 12, muted)

func show_briefing() -> void:
	modal = ColorRect.new()
	modal.color = Color(0.012, 0.024, 0.045, 0.78)
	ui.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := make_panel(modal, Rect2(0.5, 0.5, 0.5, 0.5), Rect2(-270, -165, 540, 330))
	label(card, "GALACTIC WARFARE", Vector2(24, 18), 15, accent)
	label(card, "Choose your command", Vector2(24, 47), 30, text_color)
	label(card, "A tactical engagement between two fleets.", Vector2(24, 92), 16, muted)
	button(card, "Imperial Army", Vector2(24, 133), Vector2(236, 48), func(): start_game("imperial"))
	button(card, "Free Alliance Nations", Vector2(278, 133), Vector2(236, 48), func(): start_game("alliance"))
	label(card, "Select ships with click or Shift + click.", Vector2(24, 200), 16, text_color)
	label(card, "Right-click to move or attack. Enter ends the turn.", Vector2(24, 225), 15, muted)
	label(card, "Wheel zooms · Middle drag pans · F cycles formation", Vector2(24, 252), 15, muted)
	label(card, "Q / E rotate · P changes perspective · X cancels orders", Vector2(24, 277), 15, muted)

func start_game(side: String) -> void:
	player = side
	campaign.setup(side, randi_range(10000, 99999))
	started = false
	modal.queue_free()
	show_galaxy()

func show_galaxy() -> void:
	started = false
	busy = false
	galaxy_screen = GalaxyScreen.new()
	galaxy_screen.bind_campaign(campaign)
	ui.add_child(galaxy_screen)
	galaxy_screen.deploy_requested.connect(deploy_fleet)
	galaxy_screen.wait_requested.connect(advance_galaxy)
	galaxy_screen.battle_requested.connect(begin_engagement)
	galaxy_screen.return_requested.connect(restart)
	galaxy_screen.refresh()

func deploy_fleet(destination: int) -> void:
	if campaign.deploy(destination):
		galaxy_screen.refresh()

func advance_galaxy() -> void:
	campaign.wait_turn()
	galaxy_screen.refresh()

func begin_engagement(simulate: bool) -> void:
	if not campaign.encounter:
		return
	enter_battle()
	if simulate:
		var ai = TacticalAI.new()
		while battle.winner == "" and battle.turn <= 31:
			ai.plan(battle, player)
			battle.resolve(player)
		show_result()
		refresh_ui()

func enter_battle() -> void:
	if galaxy_screen != null:
		galaxy_screen.queue_free()
		galaxy_screen = null
	battle.setup(campaign.seed_value + campaign.turn)
	selected.clear()
	selected.append(0 if player == "imperial" else 5)
	started = true
	busy = false
	mode = "move"
	formation = 0
	log_lines.clear()
	add_log("Fleet ready. Issue orders.")
	refresh_ships()
	refresh_ui()

func add_log(message: String) -> void:
	log_lines.push_front(message)
	while log_lines.size() > 4:
		log_lines.pop_back()

func refresh_ui() -> void:
	turn_label.text = "TURN %02d   /   CP %d / %d" % [battle.turn, EngineModel.POINTS - battle.points_used(player), EngineModel.POINTS]
	if selected.is_empty():
		unit_label.text = "No unit selected\nClick a friendly ship to issue orders."
	elif selected.size() > 1:
		unit_label.text = "%d ships selected\nShift + click to add or remove ships." % selected.size()
	else:
		var unit = battle.get_unit(selected[0])
		if unit != null:
			var state := "Order queued" if battle.orders.has(unit.id) else "Awaiting orders"
			unit_label.text = "%s  /  %s\nHull %d   Shield %d   Ammo %d\n%s" % [unit.stats["label"], "Imperial" if unit.faction == "imperial" else "Alliance", unit.hull, unit.shield, unit.ammo, state]
	log_label.text = "\n".join(log_lines)
	formation_button.text = ["Line", "Wedge", "Defensive"][formation]
	hint_label.text = "Click a destination" if mode == "move" else "Click an enemy in range"
	end_button.disabled = busy or not started or battle.winner != ""
	move_button.disabled = busy or not started
	attack_button.disabled = busy or not started
	formation_button.disabled = busy or not started
	refresh_markers()

func set_mode(next: String) -> void:
	if not busy and started:
		mode = next
		refresh_ui()

func cycle_formation() -> void:
	if not busy and started:
		formation = (formation + 1) % 3
		mode = "move"
		refresh_ui()

func pick_unit(point: Vector2) -> int:
	var best := -1
	var distance := INF
	for unit in battle.units:
		if not unit.alive():
			continue
		var screen := camera.unproject_position(world(unit.position))
		var d := screen.distance_to(point)
		var edge := camera.unproject_position(world(unit.position) + camera.global_basis.x * 4.5 * float(unit.stats["scale"]) * 1.35)
		var radius := maxf(18.0, screen.distance_to(edge))
		if d < radius and d < distance:
			best = unit.id
			distance = d
	return best

func ground_point(point: Vector2) -> Variant:
	var plane := Plane(Vector3.UP, 0)
	var hit = plane.intersects_ray(camera.project_ray_origin(point), camera.project_ray_normal(point))
	if hit == null:
		return null
	return Vector2(hit.x, hit.z)

func issue_at(point: Vector2, order_type: String) -> void:
	if selected.is_empty():
		return
	var accepted := 0
	if order_type == "attack":
		var target := pick_unit(point)
		if target >= 0:
			for id in selected:
				if battle.queue_order(id, "attack", target):
					accepted += 1
	else:
		var destination = ground_point(point)
		if destination == null:
			return
		var center := Vector2.ZERO
		for id in selected:
			center += battle.get_unit(id).position
		center /= selected.size()
		for i in range(selected.size()):
			var unit = battle.get_unit(selected[i])
			var offset: Vector2 = unit.position - center
			if selected.size() > 1:
				var side := 1.0 if player == "imperial" else -1.0
				var row := float(i) - float(selected.size() - 1) / 2.0
				if formation == 0:
					offset = Vector2(0, row * 5)
				elif formation == 1:
					offset = Vector2(-absf(row) * 3 * side, row * 4)
				else:
					offset = Vector2(cos(float(i) * TAU / selected.size()), sin(float(i) * TAU / selected.size())) * 5
			var goal: Vector2 = destination + offset
			goal = goal.clamp(-EngineModel.LIMIT, EngineModel.LIMIT)
			goal = unit.position.move_toward(goal, float(unit.stats["speed"]))
			if battle.queue_order(unit.id, "move", goal):
				accepted += 1
	if accepted > 0:
		add_log("%d %s order(s) queued." % [accepted, order_type])
	else:
		add_log("Order unavailable. Check range and command points.")
	refresh_ui()

func _unhandled_input(event: InputEvent) -> void:
	if galaxy_screen != null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		dragging = event.pressed
		return
	if event is InputEventMouseMotion and dragging:
		var right := camera.global_basis.x
		var forward := Vector3(camera.global_basis.y.x, 0, camera.global_basis.y.z).normalized()
		camera_target -= right * event.relative.x * zoom / 800.0
		camera_target += forward * event.relative.y * zoom / 600.0
		camera_target.y = 0
		camera_target = camera_target.clamp(Vector3(-55, 0, -36), Vector3(55, 0, 36))
		update_camera()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom * (0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 32, 140)
			update_camera()
			return
		if busy or not started or battle.winner != "":
			return
		if event.button_index == MOUSE_BUTTON_RIGHT:
			var id := pick_unit(event.position)
			var attack: bool = id >= 0 and battle.get_unit(id).faction != player
			issue_at(event.position, "attack" if attack else "move")
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var id := pick_unit(event.position)
			if id >= 0 and battle.get_unit(id).faction == player:
				if event.shift_pressed:
					if id in selected:
						selected.erase(id)
					else:
						selected.append(id)
				else:
					selected = [id]
				refresh_ui()
			elif mode == "attack" and id >= 0:
				issue_at(event.position, "attack")
			elif mode == "move":
				issue_at(event.position, "move")
	if event is InputEventKey and event.pressed and not event.echo and started and not busy:
		match event.keycode:
			KEY_M: set_mode("move")
			KEY_A: set_mode("attack")
			KEY_F: cycle_formation()
			KEY_Q, KEY_E:
				orbit = clampf(orbit + (PI / 12 if event.keycode == KEY_E else -PI / 12), -PI / 3, PI / 3)
				update_camera()
			KEY_P:
				perspective = not perspective
				update_camera()
			KEY_X:
				for id in selected:
					battle.cancel(id)
				add_log("Selected orders cancelled.")
				refresh_ui()
			KEY_ENTER: end_turn()
			KEY_ESCAPE:
				selected.clear()
				refresh_ui()

func end_turn() -> void:
	if busy or not started or battle.winner != "":
		return
	busy = true
	refresh_ui()
	var events: Array = battle.resolve(player)
	clear_markers()
	for event in events:
		if event.type == "move" and ship_nodes.has(event.id):
			var node: Node3D = ship_nodes[event.id]
			var tween := create_tween()
			tween.tween_property(node, "position", world(event.to), 0.24).set_trans(Tween.TRANS_SINE)
			var unit = battle.get_unit(event.id)
			node.rotation.y = -unit.heading
			await tween.finished
		elif event.type == "hit" or event.type == "miss":
			if ship_nodes.has(event.id) and ship_nodes.has(event.target):
				await animate_shot(ship_nodes[event.id].position, ship_nodes[event.target].position, event.type == "hit", event.get("destroyed", false))
			if event.type == "hit":
				add_log("Unit %d hit unit %d%s." % [event.id + 1, event.target + 1, " · destroyed" if event.destroyed else ""])
				if event.destroyed and ship_nodes.has(event.target):
					ship_nodes[event.target].visible = false
			else:
				add_log("Unit %d: %s." % [event.id + 1, event.reason])
	for unit in battle.units:
		if ship_nodes.has(unit.id):
			ship_nodes[unit.id].visible = unit.alive()
			ship_nodes[unit.id].rotation.y = -unit.heading
	selected = selected.filter(func(id): return battle.get_unit(id).alive())
	busy = false
	if battle.winner != "":
		add_log("Engagement complete.")
		show_result()
	else:
		add_log("Turn %d ready." % battle.turn)
	refresh_ui()

func animate_shot(from: Vector3, to: Vector3, hit: bool, destroyed: bool) -> void:
	var bolt := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.19
	sphere.height = 1.7
	bolt.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#a9eaff")
	bolt.material_override = mat
	add_child(bolt)
	bolt.position = from + Vector3.UP
	bolt.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	var tween := create_tween()
	tween.tween_property(bolt, "position", to + Vector3.UP, 0.24)
	await tween.finished
	bolt.queue_free()
	if not hit:
		return
	var impact := MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.45
	flash_mesh.height = 0.9
	impact.mesh = flash_mesh
	impact.material_override = mat
	add_child(impact)
	impact.position = to + Vector3.UP
	impact.scale = Vector3.ONE * 0.5
	var sparks: Array[MeshInstance3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_ticks_msec()
	for i in range(18 if destroyed else 6):
		var spark := MeshInstance3D.new()
		spark.mesh = flash_mesh
		spark.material_override = mat
		spark.position = impact.position
		spark.scale = Vector3.ONE * rng.randf_range(0.08, 0.22)
		add_child(spark)
		sparks.append(spark)
		var direction := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.8), rng.randf_range(-1, 1)).normalized()
		var flight := create_tween()
		flight.tween_property(spark, "position", spark.position + direction * rng.randf_range(1.5, 4.5 if destroyed else 2.0), 0.35)
		flight.parallel().tween_property(spark, "scale", Vector3.ONE * 0.005, 0.35)
	var flash := create_tween()
	flash.tween_property(impact, "scale", Vector3.ONE * (9 if destroyed else 4), 0.18)
	flash.tween_property(impact, "scale", Vector3.ONE * 0.01, 0.18)
	await flash.finished
	impact.queue_free()
	for spark in sparks:
		spark.queue_free()

func show_result() -> void:
	modal = ColorRect.new()
	modal.color = Color(0.012, 0.024, 0.045, 0.78)
	ui.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := make_panel(modal, Rect2(0.5, 0.5, 0.5, 0.5), Rect2(-260, -155, 520, 310))
	label(card, "ENGAGEMENT COMPLETE", Vector2(20, 14), 14, accent)
	var outcome := "Draw" if battle.winner == "draw" else ("Victory" if battle.winner == player else "Defeat")
	label(card, outcome, Vector2(20, 43), 30, text_color)
	var y := 91
	for side in ["imperial", "alliance"]:
		var destroyed := 0
		var damaged := 0
		var spent := 0
		for unit in battle.units:
			if unit.faction != side:
				continue
			if not unit.alive():
				destroyed += 1
			elif unit.hull < int(unit.stats.hull):
				damaged += 1
			spent += int(unit.stats.ammo) - unit.ammo
		var side_name := "Imperial Army" if side == "imperial" else "Free Alliance Nations"
		label(card, "%s\n%d destroyed  ·  %d damaged  ·  %d ammo spent" % [side_name, destroyed, damaged, spent], Vector2(20, y), 16, muted)
		y += 58
	button(card, "Return to galaxy", Vector2(20, 250), Vector2(480, 40), finish_engagement)

func finish_engagement() -> void:
	modal.queue_free()
	campaign.finish_encounter(battle.winner == player, battle.winner == "draw")
	show_galaxy()

func restart() -> void:
	if galaxy_screen != null:
		galaxy_screen.queue_free()
		galaxy_screen = null
	else:
		modal.queue_free()
	started = false
	selected.clear()
	battle.setup()
	refresh_ships()
	refresh_ui()
	show_briefing()

func _process(_delta: float) -> void:
	var pulse := 1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.008)
	for ship in ship_nodes.values():
		if not is_instance_valid(ship):
			continue
		for part in ship.get_children():
			if part.has_meta("exhaust"):
				part.scale.y = pulse

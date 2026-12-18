extends ColorRect

const Map = preload("res://presentation/galaxy_map.gd")
signal deploy_requested(id: int)
signal wait_requested
signal battle_requested(simulate: bool)
signal return_requested
var galaxy
var map_view = Map.new()
var selected := 0
var heading := Label.new()
var details := Label.new()
var action := Button.new()
var command := Button.new()
var simulate := Button.new()
var wait := Button.new()
var back := Button.new()

func _ready() -> void:
	color = Color("#0b1424")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Label.new()
	title.text = "GALACTIC WARFARE  /  STRATEGIC MAP"
	title.position = Vector2(22, 15)
	title.add_theme_font_size_override("font_size", 24)
	add_child(title)
	heading.position = Vector2(24, 48)
	heading.add_theme_font_size_override("font_size", 14)
	heading.modulate = Color("#78ccec")
	add_child(heading)
	add_child(map_view)
	map_view.anchor_right = 1
	map_view.anchor_bottom = 1
	map_view.offset_left = 16
	map_view.offset_right = -324
	map_view.offset_top = 82
	map_view.offset_bottom = -42
	map_view.system_selected.connect(func(id: int):
		selected = id
		refresh()
	)
	var sidebar := PanelContainer.new()
	sidebar.anchor_left = 1
	sidebar.anchor_right = 1
	sidebar.anchor_bottom = 1
	sidebar.offset_left = -310
	sidebar.offset_right = -16
	sidebar.offset_top = 82
	sidebar.offset_bottom = -42
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#132238")
	style.border_color = Color("#304960")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	sidebar.add_theme_stylebox_override("panel", style)
	add_child(sidebar)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	sidebar.add_child(stack)
	var kicker := Label.new()
	kicker.text = "SYSTEM INSPECTION"
	kicker.modulate = Color("#78ccec")
	kicker.add_theme_font_size_override("font_size", 13)
	stack.add_child(kicker)
	stack.add_child(details)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_size_override("font_size", 17)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 15
	stack.add_child(spacer)
	for b in [action, command, simulate, wait, back]:
		b.custom_minimum_size.y = 42
		stack.add_child(b)
	action.text = "Deploy fleet here"
	command.text = "Command engagement"
	simulate.text = "Simulate engagement"
	wait.text = "Advance strategic turn"
	back.text = "Return to command selection"
	action.pressed.connect(func(): deploy_requested.emit(selected))
	command.pressed.connect(func(): battle_requested.emit(false))
	simulate.pressed.connect(func(): battle_requested.emit(true))
	wait.pressed.connect(func(): wait_requested.emit())
	back.pressed.connect(func(): return_requested.emit())
	var footer := Label.new()
	footer.text = "Select a system to inspect it. Fleets travel along connected routes."
	footer.position = Vector2(22, 0)
	footer.anchor_top = 1
	footer.anchor_bottom = 1
	footer.offset_top = -36
	footer.offset_bottom = -8
	footer.modulate = Color("#9db2c9")
	add_child(footer)
	refresh()

func bind_campaign(model) -> void:
	galaxy = model
	selected = galaxy.player_location
	map_view.galaxy = galaxy
	map_view.selected = selected

func refresh() -> void:
	if galaxy == null or not is_node_ready():
		return
	heading.text = "STRATEGIC TURN %02d   /   %s   /   SEED %d" % [galaxy.turn, "Imperial Army" if galaxy.player == "imperial" else "Free Alliance Nations", galaxy.seed_value]
	var system: Dictionary = galaxy.systems[selected]
	details.text = "%s\n\nControl  /  %s\nResource value  /  %d\nRoutes  /  %d" % [system.name, system.owner.capitalize(), system.yield, system.links.size()]
	if galaxy.encounter:
		details.text += "\n\nHostile fleet detected. Resolve the engagement."
	elif galaxy.winner != "":
		if galaxy.winner == "draw":
			details.text += "\n\nCampaign complete. The engagement ended in a draw."
		else:
			details.text += "\n\nCampaign complete. %s victory." % ("Your" if galaxy.winner == galaxy.player else "Opposing faction")
	elif selected == galaxy.player_location:
		details.text += "\n\nYour fleet is stationed here."
	action.visible = not galaxy.encounter and galaxy.winner == ""
	action.disabled = not galaxy.systems[galaxy.player_location].links.has(selected)
	command.visible = galaxy.encounter
	simulate.visible = galaxy.encounter
	wait.visible = not galaxy.encounter and galaxy.winner == ""
	back.visible = galaxy.winner != ""
	map_view.selected = selected
	map_view.queue_redraw()

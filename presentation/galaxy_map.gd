extends Control

signal system_selected(id: int)
var galaxy
var selected := 0
var stars: Array = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 912
	for i in range(350):
		stars.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.5, 2.0)))
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func map_point(p: Vector2) -> Vector2:
	return Vector2(32, 35) + p * (size - Vector2(64, 70))

func side_color(side: String) -> Color:
	match side:
		"imperial": return Color("#e8bd72")
		"alliance": return Color("#6ac9ff")
		_: return Color("#a4b6ca")

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b1424"))
	for star in stars:
		draw_circle(Vector2(star.x * size.x, star.y * size.y), star.z * 0.6, Color(0.6, 0.75, 1, 0.48))
	if galaxy == null:
		return
	for i in range(galaxy.systems.size()):
		var system: Dictionary = galaxy.systems[i]
		var a := map_point(system.position)
		for n in system.links:
			if n > i:
				draw_line(a, map_point(galaxy.systems[n].position), Color("#354b63"), 1.5, true)
	for i in range(galaxy.systems.size()):
		var system: Dictionary = galaxy.systems[i]
		var p := map_point(system.position)
		var col := side_color(system.owner)
		draw_circle(p, 15, Color(col, 0.09))
		draw_circle(p, 10, Color(col, 0.2))
		draw_circle(p, 5, col)
		draw_arc(p, 12, 0, TAU, 32, Color(col, 0.8), 1.5, true)
		if i == selected:
			draw_arc(p, 20, 0, TAU, 32, Color("#b5f3ff"), 2, true)
		var name_pos := p + Vector2(15, -12)
		if p.x > size.x * 0.82:
			name_pos.x = p.x - ThemeDB.fallback_font.get_string_size(system.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x - 15
		draw_string(ThemeDB.fallback_font, name_pos, system.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#e0eafa"))
		if i == galaxy.player_location:
			draw_string(ThemeDB.fallback_font, p + Vector2(14, 18), "YOUR FLEET", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8ae8dc"))
		if galaxy.enemy_active and i == galaxy.enemy_location:
			draw_string(ThemeDB.fallback_font, p + Vector2(14, 32), "ENEMY FLEET", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ff998e"))

func _gui_input(event: InputEvent) -> void:
	if galaxy == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for i in range(galaxy.systems.size()):
			if map_point(galaxy.systems[i].position).distance_to(event.position) < 26:
				selected = i
				system_selected.emit(i)
				queue_redraw()
				accept_event()
				return

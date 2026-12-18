extends RefCounted

var cache: Dictionary = {}
var plate_shader: Shader

func plated_material(color: Color) -> ShaderMaterial:
	if plate_shader == null:
		plate_shader = Shader.new()
		plate_shader.code = """
shader_type spatial;
uniform vec4 base_color : source_color;
varying vec3 local_pos;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() { local_pos = VERTEX; }
void fragment() {
	vec2 p = vec2(local_pos.x * 1.4, local_pos.z * 2.5 + local_pos.y * 1.7);
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float edge = min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
	float aa = max(fwidth(edge),0.002);
	float seam = 1.0-smoothstep(0.012,0.012+aa,edge);
	float variation = mix(0.86,1.06,hash(cell));
	ALBEDO = base_color.rgb * variation * (1.0-0.24*seam);
	METALLIC = 0.62;
	ROUGHNESS = 0.34 + 0.13*hash(cell+3.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = plate_shader
	mat.set_shader_parameter("base_color", color)
	mat.render_priority = 0
	return mat

func material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.55
	m.roughness = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.position = pos
	parent.add_child(item)

func hull_mesh(outline: Array, height: float, mat: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := outline.size()
	for i in range(n):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		var top_a := Vector3(a.x * 0.88, height, a.y * 0.86)
		var top_b := Vector3(b.x * 0.88, height, b.y * 0.86)
		var low_a := Vector3(a.x, 0, a.y)
		var low_b := Vector3(b.x, 0, b.y)
		triangle(st, Vector3(0, height, 0), top_a, top_b, Vector3.UP)
		var outward := Vector3(a.x + b.x, 0, a.y + b.y).normalized()
		triangle(st, top_a, low_a, low_b, outward)
		triangle(st, top_a, low_b, top_b, outward)
		triangle(st, Vector3(0, 0, 0), low_b, low_a, Vector3.DOWN)
	st.set_material(mat)
	return st.commit()

func triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, desired: Vector3) -> void:
	# Godot treats clockwise winding as the front face.
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(desired) < 0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	for p in [a, b, c]:
		st.set_normal(normal)
		st.add_vertex(p)

func create_ship(faction: String, kind: String, scale_value: float) -> Node3D:
	# Cache the constructed model and share its meshes and materials across instances.
	var key := faction + ":" + kind
	if not cache.has(key):
		var template := Node3D.new()
		var imperial := faction == "imperial"
		var plate := material(Color("#d5cfb8") if imperial else Color("#aec9dc"))
		var dark := material(Color("#424854") if imperial else Color("#344b67"))
		var trim := material(Color("#c4a35b") if imperial else Color("#397ab0"))
		var glow := material(Color("#7bd9ff"), 2.4)
		var exhaust := StandardMaterial3D.new()
		exhaust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		exhaust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		exhaust.albedo_color = Color(0.22, 0.66, 1.0, 0.55)
		var outline: Array
		if imperial:
			outline = [Vector2(3.5, 0), Vector2(2.1, 1.35), Vector2(-2.8, 1.35), Vector2(-3.4, 0.8), Vector2(-3.4, -0.8), Vector2(-2.8, -1.35), Vector2(2.1, -1.35)]
		else:
			outline = [Vector2(3.9, 0), Vector2(0.5, 0.9), Vector2(-2.8, 1.7), Vector2(-2.1, 0), Vector2(-2.8, -1.7), Vector2(0.5, -0.9)]
		if kind == "scout":
			outline = [Vector2(3.5, 0), Vector2(-2.5, 1.4), Vector2(-1.5, 0), Vector2(-2.5, -1.4)]
		elif kind == "cruiser":
			outline = [Vector2(3.7, 0), Vector2(1.4, 0.9), Vector2(-1.9, 1.2), Vector2(-3.1, 0.75), Vector2(-3.1, -0.75), Vector2(-1.9, -1.2), Vector2(1.4, -0.9)]
		var hull := MeshInstance3D.new()
		hull.mesh = hull_mesh(outline, 0.48, dark)
		template.add_child(hull)
		var deck := MeshInstance3D.new()
		deck.mesh = hull_mesh(outline, 0.28, plated_material(Color("#d5cfb8") if imperial else Color("#aec9dc")))
		deck.position.y = 0.45
		deck.scale = Vector3(0.94, 1, 0.9)
		template.add_child(deck)
		box(template, Vector3(3.3, 0.14, 0.72), Vector3(-0.2, 0.78, 0), trim)
		box(template, Vector3(2.6, 0.32, 0.65), Vector3(-0.35, 0.95, 0), plate)
		box(template, Vector3(0.9, 0.18, 0.5), Vector3(0.1, 1.18, 0), dark)
		box(template, Vector3(0.55, 0.05, 0.38), Vector3(0.2, 1.29, 0), glow)
		var spine := MeshInstance3D.new()
		var spine_outline := [Vector2(2.4, 0), Vector2(0.7, 0.48), Vector2(-2.0, 0.4), Vector2(-2.0, -0.4), Vector2(0.7, -0.48)]
		spine.mesh = hull_mesh(spine_outline, 0.18, plate)
		spine.position.y = 0.78
		template.add_child(spine)
		if kind != "scout":
			for side in [-1.0, 1.0]:
				box(template, Vector3(3.0, 0.12, 0.15), Vector3(-0.6, 0.78, side * 0.85), trim)
				box(template, Vector3(0.9, 0.2, 0.3), Vector3(-1.7, 0.86, side * 0.7), dark)
				for j in range(5):
					var x := -1.8 + float(j) * 0.65
					box(template, Vector3(0.43, 0.09, 0.33), Vector3(x, 0.78, side * 0.52), plate)
					box(template, Vector3(0.23, 0.055, 0.08), Vector3(x, 0.85, side * 0.63), dark)
				box(template, Vector3(1.0, 0.12, 0.27), Vector3(1.25, 0.77, side * 0.5), plate)
			if kind == "battleship":
				box(template, Vector3(0.9, 0.32, 0.5), Vector3(-1.4, 1.1, 0), dark)
				box(template, Vector3(0.7, 0.08, 0.42), Vector3(-1.4, 1.29, 0), trim)
				for side in [-1.0, 1.0]:
					box(template, Vector3(1.5, 0.1, 0.21), Vector3(-1.15, 0.55, side * 1.2), trim)
		for side in [-1.0, 1.0]:
			var stripe := MeshInstance3D.new()
			var stripe_mesh := BoxMesh.new()
			stripe_mesh.size = Vector3(0.34, 0.025, 0.22)
			stripe.mesh = stripe_mesh
			stripe.material_override = trim
			stripe.position = Vector3(0.85, 0.99, side * 0.24)
			stripe.rotation.y = PI / 4
			template.add_child(stripe)
			box(template, Vector3(0.12, 0.25, 0.38), Vector3(-2.95, 0.32, side * 0.65), glow)
			var trail := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = 0.13
			cone.height = 2.4
			cone.radial_segments = 8
			trail.mesh = cone
			trail.material_override = exhaust
			trail.set_meta("exhaust", true)
			trail.rotation.z = PI / 2
			trail.position = Vector3(-4.1, 0.32, side * 0.65)
			template.add_child(trail)
		cache[key] = template
	var ship: Node3D = cache[key].duplicate()
	ship.scale = Vector3.ONE * scale_value * 1.35
	return ship

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for template in cache.values():
			template.free()

extends Node3D

func _ready() -> void:
	var env := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("#070d1b")
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("#a2b7d6")
	world.ambient_light_energy = 0.65
	env.environment = world
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color("#fff0d7")
	sun.light_energy = 1.45
	add_child(sun)
	_make_backdrop()
	_make_grid()

func _unlit(color: Color, transparent := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _make_backdrop() -> void:
	# A distant, camera-facing nebula layer supplies broad color variation.
	var nebula := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(400, 300)
	nebula.mesh = quad
	nebula.position = Vector3(0, -130, -104)
	add_child(nebula)
	nebula.look_at(Vector3.ZERO, Vector3.UP)
	var cloud_shader := Shader.new()
	cloud_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p) {
	return noise(p)*0.52 + noise(p*2.03)*0.26 + noise(p*4.11)*0.14 + noise(p*8.2)*0.08;
}
void fragment() {
	vec2 p=(UV-0.5)*vec2(15.0,11.0);
	float warp=fbm(p*0.7+4.0);
	float cloud=fbm(p*1.6+vec2(warp*2.0,warp));
	float band=exp(-pow((p.y+0.38*p.x+0.25+warp*0.65)*1.25,2.0));
	float detail=smoothstep(0.27,0.84,cloud)*band;
	vec3 tint=mix(vec3(0.035,0.16,0.24),vec3(0.23,0.075,0.28),warp);
	ALBEDO=vec3(0.012,0.022,0.045)+tint*detail*1.8;
}
"""
	var clouds := ShaderMaterial.new()
	clouds.shader = cloud_shader
	nebula.material_override = clouds
	var rng := RandomNumberGenerator.new()
	rng.seed = 442
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.09
	star_mesh.height = 0.18
	star_mesh.radial_segments = 6
	star_mesh.rings = 3
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_colors = true
	stars.mesh = star_mesh
	stars.instance_count = 1600
	for i in range(stars.instance_count):
		var pos := Vector3(rng.randf_range(-130, 130), rng.randf_range(-65, -30), rng.randf_range(-120, 120))
		var s := rng.randf_range(0.3, 1.7)
		stars.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), pos))
		stars.set_instance_color(i, Color(0.65, 0.8, 1.0).lerp(Color.WHITE, rng.randf()))
	var star_mat := _unlit(Color.WHITE)
	star_mat.vertex_color_use_as_albedo = true
	var star_node := MultiMeshInstance3D.new()
	star_node.multimesh = stars
	star_node.material_override = star_mat
	add_child(star_node)
	# Distant planet with a thin atmospheric rim.
	var planet := MeshInstance3D.new()
	var globe := SphereMesh.new()
	globe.radius = 9
	globe.height = 18
	globe.radial_segments = 64
	globe.rings = 32
	planet.mesh = globe
	planet.position = Vector3(-65, -32, -54)
	var pm := StandardMaterial3D.new()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.025
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 256
	texture.noise = noise
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.53, 0.65, 1.0])
	gradient.colors = PackedColorArray([Color("#143052"), Color("#215b79"), Color("#418a9b"), Color("#71969a"), Color("#bbc7b7")])
	texture.color_ramp = gradient
	pm.albedo_texture = texture
	pm.uv1_triplanar = true
	pm.uv1_scale = Vector3.ONE * 0.055
	pm.roughness = 0.85
	planet.material_override = pm
	add_child(planet)
	var atmosphere := MeshInstance3D.new()
	var shell := SphereMesh.new()
	shell.radius = 9.12
	shell.height = 18.24
	atmosphere.mesh = shell
	atmosphere.position = planet.position
	var rim_shader := Shader.new()
	rim_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	ALBEDO = vec3(0.15, 0.57, 0.95);
	ALPHA = rim * 0.75;
}
"""
	var am := ShaderMaterial.new()
	am.shader = rim_shader
	atmosphere.material_override = am
	add_child(atmosphere)

func _make_grid() -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _unlit(Color(0.18, 0.38, 0.52, 0.32), true))
	for x in range(-54, 55, 6):
		mesh.surface_add_vertex(Vector3(x, -0.8, -36))
		mesh.surface_add_vertex(Vector3(x, -0.8, 36))
	for z in range(-36, 37, 6):
		mesh.surface_add_vertex(Vector3(-54, -0.8, z))
		mesh.surface_add_vertex(Vector3(54, -0.8, z))
	mesh.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)

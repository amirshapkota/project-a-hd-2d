extends SceneTree
## Builds the 3D world props (trees, bushes, rocks, fence, lantern, barrel,
## training dummy) as low-poly, flat-shaded meshes with pixel-art materials.
##
## Materials use small seamless 16x16 textures with triplanar mapping, so every
## prop shows exactly 16 px per metre like the GridMap blocks, without UV work.
## Each model is merged into one mesh with one surface per material (few draw calls).
##
## Run from the project folder (two steps, so Godot imports the textures in between):
##   godot --headless --path . --script res://tools/world_props/generate_prop_models.gd
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/world_props/generate_prop_models.gd -- models-only

const TEX_DIR: String = "res://assets/textures/materials"
const MAT_DIR: String = "res://assets/materials"
const MODEL_DIR: String = "res://assets/models/props"
const SPRITE_DIR: String = "res://assets/sprites/props"
const T: int = 16

var img: Image
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var materials: Dictionary = {}


func _init() -> void:
	for dir: String in [TEX_DIR, MAT_DIR, MODEL_DIR, SPRITE_DIR]:
		DirAccess.make_dir_recursive_absolute(dir)
	if "models-only" in OS.get_cmdline_user_args():
		build_materials()
		build_models()
	else:
		rng.seed = 7
		draw_textures()
	quit()


# --------------------------------------------------------------- textures ----

func draw_textures() -> void:
	tex("leaves", [Color(0.42, 0.68, 0.3), Color(0.33, 0.58, 0.24), Color(0.24, 0.45, 0.19), Color(0.52, 0.77, 0.36)], 70, "clusters")
	tex("pine", [Color(0.27, 0.52, 0.33), Color(0.2, 0.42, 0.27), Color(0.14, 0.3, 0.2), Color(0.34, 0.6, 0.38)], 60, "needles")
	tex("bark", [Color(0.5, 0.35, 0.22), Color(0.42, 0.28, 0.17), Color(0.3, 0.19, 0.11), Color(0.58, 0.42, 0.27)], 30, "vertical")
	tex("rock", [Color(0.56, 0.54, 0.51), Color(0.47, 0.45, 0.43), Color(0.35, 0.33, 0.32), Color(0.63, 0.61, 0.58)], 60, "cracks")
	tex("wood", [Color(0.66, 0.47, 0.28), Color(0.56, 0.38, 0.22), Color(0.42, 0.27, 0.15), Color(0.72, 0.53, 0.33)], 20, "planks")
	tex("dark_wood", [Color(0.45, 0.32, 0.22), Color(0.36, 0.25, 0.17), Color(0.25, 0.17, 0.11), Color(0.5, 0.37, 0.26)], 20, "vertical")
	tex("metal", [Color(0.5, 0.5, 0.54), Color(0.4, 0.4, 0.44), Color(0.3, 0.3, 0.34), Color(0.62, 0.62, 0.66)], 18, "plain")
	tex("straw", [Color(0.9, 0.78, 0.44), Color(0.8, 0.66, 0.34), Color(0.64, 0.5, 0.24), Color(0.95, 0.86, 0.55)], 50, "vertical")
	tex("cloth_red", [Color(0.66, 0.24, 0.2), Color(0.56, 0.18, 0.16), Color(0.42, 0.12, 0.11), Color(0.72, 0.3, 0.25)], 20, "plain")
	tex("stone", [Color(0.7, 0.68, 0.64), Color(0.6, 0.58, 0.54), Color(0.47, 0.45, 0.42), Color(0.78, 0.76, 0.72)], 30, "plain")
	tex("glass", [Color(1.0, 0.86, 0.5), Color(1.0, 0.8, 0.42), Color(0.95, 0.7, 0.35), Color(1.0, 0.94, 0.7)], 10, "plain")
	draw_grass_cards()
	draw_crate_box()


## A seamless 16x16 tile: base colour, speckles that wrap around the edges, and a pattern.
func tex(tex_name: String, pal: Array, speckles: int, pattern: String) -> void:
	img = Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
	img.fill(pal[1])
	for i: int in speckles:
		var c: Color = pal[[0, 2, 0, 3][rng.randi() % 4]]
		img.set_pixel(rng.randi_range(0, T - 1), rng.randi_range(0, T - 1), c)
	match pattern:
		"clusters":  # leaf clumps: a light top-left, dark bottom-right
			for i: int in 7:
				var x: int = rng.randi_range(0, T - 1)
				var y: int = rng.randi_range(0, T - 1)
				wp(x, y, pal[3]); wp(x + 1, y, pal[0]); wp(x, y + 1, pal[0])
				wp(x + 2, y + 2, pal[2]); wp(x + 1, y + 2, pal[2])
		"needles":
			for i: int in 10:
				var x: int = rng.randi_range(0, T - 1)
				var y: int = rng.randi_range(0, T - 1)
				for k: int in 3:
					wp(x + k, y + k, pal[2] if k == 2 else pal[0])
		"vertical":
			for x: int in [2, 7, 11]:
				for y: int in T:
					if rng.randf() < 0.8:
						wp(x, y, pal[2])
		"cracks":
			for i: int in 3:
				var x: int = rng.randi_range(0, T - 1)
				var y: int = rng.randi_range(0, T - 1)
				for k: int in 5:
					wp(x + k, y + (k / 2), pal[2])
					wp(x + k, y + (k / 2) - 1, pal[3])
		"planks":
			for y: int in [0, 5, 10]:
				for x: int in T:
					wp(x, y, pal[2])
					wp(x, y + 1, pal[3])
			for nail: Vector2i in [Vector2i(2, 3), Vector2i(12, 8), Vector2i(6, 13)]:
				wp(nail.x, nail.y, pal[2])
	img.save_png("%s/%s.png" % [TEX_DIR, tex_name])
	print("texture ", tex_name)


## Sets a pixel, wrapping around the edges so the tile repeats seamlessly.
func wp(x: int, y: int, c: Color) -> void:
	img.set_pixel(posmod(x, T), posmod(y, T), c)


## Grass tuft and flower cards, drawn on crossed planes standing in the world.
func draw_grass_cards() -> void:
	var leaf: Array = [Color(0.5, 0.76, 0.34), Color(0.36, 0.62, 0.26), Color(0.25, 0.47, 0.2)]
	for card: String in ["grass_tuft", "flowers"]:
		img = Image.create_empty(16, 12, false, Image.FORMAT_RGBA8)
		for blade: Array in [[2, 7], [4, 10], [6, 8], [8, 11], [10, 7], [12, 9], [14, 6]]:
			for y: int in blade[1]:
				var x: int = blade[0] + (1 if y > blade[1] / 2 and blade[0] > 7 else 0) - (1 if y > blade[1] / 2 and blade[0] < 5 else 0)
				img.set_pixel(clampi(x, 0, 15), 11 - y, leaf[1] if y > 2 else leaf[2])
			img.set_pixel(blade[0], 12 - blade[1], leaf[0])
		if card == "flowers":
			var petals: Array = [Color(1, 0.95, 0.95), Color(1, 0.85, 0.3), Color(0.95, 0.5, 0.65), Color(0.6, 0.72, 1.0)]
			for f: Array in [[3, 3], [8, 1], [13, 3]]:
				var c: Color = petals[rng.randi() % petals.size()]
				for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					img.set_pixel(f[0] + d.x, f[1] + d.y + 1, c)
				img.set_pixel(f[0], f[1] + 1, Color(0.95, 0.8, 0.2))
		img.save_png("%s/%s.png" % [SPRITE_DIR, card])
		print("card ", card)


## Crate texture in BoxMesh's 3 x 2 face layout (each face 16x16).
func draw_crate_box() -> void:
	var wood: Array = [Color(0.7, 0.5, 0.3), Color(0.56, 0.38, 0.22), Color(0.4, 0.26, 0.14)]
	img = Image.create_empty(48, 32, false, Image.FORMAT_RGBA8)
	for face: int in 6:
		var o: Vector2i = Vector2i(face % 3, face / 3) * 16
		for y: int in 16:
			for x: int in 16:
				var c: Color = wood[1]
				if x % 5 == 4:
					c = wood[2]
				elif x % 5 == 0:
					c = wood[0]
				img.set_pixel(o.x + x, o.y + y, c)
		for i: int in 16:
			for e: Vector2i in [Vector2i(i, 0), Vector2i(i, 1), Vector2i(i, 14), Vector2i(i, 15), Vector2i(0, i), Vector2i(1, i), Vector2i(14, i), Vector2i(15, i)]:
				img.set_pixel(o.x + e.x, o.y + e.y, wood[0] if e.x < 2 or e.y < 2 else wood[2])
			img.set_pixel(o.x + i, o.y + i, wood[2])
	img.save_png("%s/crate_box.png" % SPRITE_DIR)
	print("card crate_box")


# -------------------------------------------------------------- materials ----

func build_materials() -> void:
	for mat_name: String in ["leaves", "pine", "bark", "rock", "wood", "dark_wood", "metal", "straw", "cloth_red", "stone", "glass"]:
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load("%s/%s.png" % [TEX_DIR, mat_name])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.uv1_triplanar = true  # Project the tile from all three axes: 1 tile (16 px) per metre.
		m.uv1_triplanar_sharpness = 40.0  # Hard switch between projections keeps pixels crisp.
		m.roughness = 1.0
		if mat_name == "metal":
			m.metallic = 0.5
			m.roughness = 0.5
		if mat_name == "glass":
			m.emission_enabled = true
			m.emission = Color(1.0, 0.78, 0.4)
			m.emission_energy_multiplier = 2.5
		var path: String = "%s/%s.tres" % [MAT_DIR, mat_name]
		ResourceSaver.save(m, path)
		materials[mat_name] = load(path)
	print("materials saved")


# ----------------------------------------------------------------- models ----

## Parts: [material, primitive mesh, position, scale, jitter]. Primitives are
## merged per material with flat (faceted) normals.
func build_models() -> void:
	rng.seed = 21
	save_model("tree_round_a", [
		["bark", cyl(0.17, 0.27, 2.4, 6), Vector3(0, 1.2, 0)],
		["leaves", sphere(1.55, 7, 4), Vector3(0, 3.0, 0), Vector3(1, 0.85, 1), 0.12],
		["leaves", sphere(1.05, 6, 4), Vector3(-1.0, 2.55, 0.35), Vector3(1, 0.85, 1), 0.1],
		["leaves", sphere(1.15, 6, 4), Vector3(0.95, 2.65, -0.25), Vector3(1, 0.85, 1), 0.1],
		["leaves", sphere(0.95, 6, 4), Vector3(0.1, 3.75, 0.1), Vector3(1, 0.85, 1), 0.1],
	])
	save_model("tree_round_b", [
		["bark", cyl(0.15, 0.25, 2.0, 6), Vector3(0, 1.0, 0)],
		["bark", cyl(0.06, 0.1, 0.9, 5), Vector3(0.35, 1.9, 0), Vector3.ONE, 0.0, Vector3(0, 0, -40)],
		["leaves", sphere(1.3, 7, 4), Vector3(-0.2, 2.6, 0), Vector3(1, 0.8, 1), 0.12],
		["leaves", sphere(1.0, 6, 4), Vector3(0.9, 2.9, 0.2), Vector3(1, 0.85, 1), 0.1],
		["leaves", sphere(0.85, 6, 4), Vector3(-0.6, 3.3, -0.3), Vector3(1, 0.85, 1), 0.1],
	])
	save_model("tree_pine", [
		["bark", cyl(0.12, 0.2, 1.4, 6), Vector3(0, 0.7, 0)],
		["pine", cone(1.45, 1.7, 7), Vector3(0, 1.05 + 0.85, 0)],
		["pine", cone(1.1, 1.5, 7), Vector3(0, 2.1 + 0.75, 0)],
		["pine", cone(0.8, 1.3, 7), Vector3(0, 3.0 + 0.65, 0)],
		["pine", cone(0.45, 1.0, 6), Vector3(0, 3.8 + 0.5, 0)],
	])
	save_model("bush", [
		["leaves", sphere(0.6, 6, 4), Vector3(0, 0.45, 0), Vector3(1, 0.8, 1), 0.08],
		["leaves", sphere(0.45, 6, 3), Vector3(-0.5, 0.33, 0.15), Vector3(1, 0.85, 1), 0.06],
		["leaves", sphere(0.5, 6, 3), Vector3(0.48, 0.36, -0.12), Vector3(1, 0.85, 1), 0.06],
	])
	save_model("rock_a", [["rock", sphere(0.6, 6, 3), Vector3(0, 0.3, 0), Vector3(1.25, 0.75, 1.0), 0.14]])
	save_model("rock_b", [
		["rock", sphere(0.5, 6, 3), Vector3(-0.2, 0.25, 0), Vector3(1.2, 0.8, 1.0), 0.12],
		["rock", sphere(0.32, 5, 3), Vector3(0.45, 0.16, 0.25), Vector3(1.2, 0.75, 1.0), 0.08],
	])
	save_model("fence", [
		["wood", box(Vector3(0.16, 1.1, 0.16)), Vector3(-1.0, 0.55, 0)],
		["wood", box(Vector3(0.16, 1.1, 0.16)), Vector3(1.0, 0.55, 0)],
		["wood", box(Vector3(2.1, 0.12, 0.08)), Vector3(0, 0.45, 0)],
		["wood", box(Vector3(2.1, 0.12, 0.08)), Vector3(0, 0.85, 0)],
	])
	save_model("lantern", [
		["stone", box(Vector3(0.36, 0.16, 0.36)), Vector3(0, 0.08, 0)],
		["dark_wood", box(Vector3(0.14, 2.2, 0.14)), Vector3(0, 1.1, 0)],
		["metal", box(Vector3(0.44, 0.06, 0.44)), Vector3(0, 2.2, 0)],
		["glass", box(Vector3(0.34, 0.4, 0.34)), Vector3(0, 2.43, 0)],
		["metal", cone(0.34, 0.24, 4), Vector3(0, 2.75, 0), Vector3.ONE, 0.0, Vector3(0, 45, 0)],
	])
	save_model("barrel", [
		["wood", cyl(0.36, 0.36, 0.2, 10), Vector3(0, 0.1, 0)],
		["wood", cyl(0.42, 0.42, 0.6, 10), Vector3(0, 0.5, 0)],
		["wood", cyl(0.36, 0.36, 0.2, 10), Vector3(0, 0.9, 0)],
		["metal", cyl(0.44, 0.44, 0.07, 10), Vector3(0, 0.25, 0)],
		["metal", cyl(0.44, 0.44, 0.07, 10), Vector3(0, 0.75, 0)],
	])
	save_model("training_dummy", [
		["dark_wood", cyl(0.07, 0.07, 1.9, 6), Vector3(0, 0.95, 0)],
		["dark_wood", box(Vector3(1.1, 0.1, 0.1)), Vector3(0, 1.35, 0)],
		["straw", cyl(0.28, 0.34, 0.85, 7), Vector3(0, 1.15, 0)],
		["straw", sphere(0.26, 6, 4), Vector3(0, 1.82, 0), Vector3.ONE, 0.03],
		["cloth_red", cyl(0.36, 0.36, 0.12, 7), Vector3(0, 1.25, 0)],
	])
	save_grass_card("grass_card", "grass_tuft")
	save_grass_card("flower_card", "flowers")


func cyl(top: float, bottom: float, height: float, segments: int) -> CylinderMesh:
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return m


func cone(radius: float, height: float, segments: int) -> CylinderMesh:
	var m: CylinderMesh = cyl(0.0, radius, height, segments)
	m.cap_top = false
	return m


func sphere(radius: float, segments: int, rings: int) -> SphereMesh:
	var m: SphereMesh = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = rings
	return m


func box(size: Vector3) -> BoxMesh:
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	return m


func save_model(model_name: String, parts: Array) -> void:
	# Group parts by material: one surface each.
	var by_material: Dictionary = {}
	for part: Array in parts:
		if not by_material.has(part[0]):
			by_material[part[0]] = []
		by_material[part[0]].append(part)
	var mesh: ArrayMesh = ArrayMesh.new()
	for mat_name: String in by_material:
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: Array in by_material[mat_name]:
			var scale: Vector3 = part[3] if part.size() > 3 else Vector3.ONE
			var jitter: float = part[4] if part.size() > 4 else 0.0
			var rot: Vector3 = part[5] if part.size() > 5 else Vector3.ZERO
			var basis: Basis = Basis.from_euler(rot * PI / 180.0).scaled(scale)
			add_flat(st, part[1], Transform3D(basis, part[2]), jitter)
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials[mat_name])
	var path: String = "%s/%s.tres" % [MODEL_DIR, model_name]
	print(model_name, " -> ", ResourceSaver.save(mesh, path), "  (", mesh.get_surface_count(), " surfaces)")


## Appends a primitive with flat normals (one per triangle) for a faceted look.
## `jitter` nudges vertices by a position-based amount, so shared corners move
## together and shapes look hand-made instead of perfectly round.
func add_flat(st: SurfaceTool, primitive: PrimitiveMesh, xform: Transform3D, jitter: float) -> void:
	var arrays: Array = primitive.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for t: int in range(0, indices.size(), 3):
		var points: Array[Vector3] = []
		var normal_sum: Vector3 = Vector3.ZERO
		for k: int in 3:
			var v: Vector3 = verts[indices[t + k]]
			if jitter > 0.0:
				v += hash_offset(v) * jitter
			points.append(xform * v)
			normal_sum += xform.basis * normals[indices[t + k]]
		var face: Vector3 = (points[1] - points[0]).cross(points[2] - points[0])
		if face.length_squared() < 1e-12:
			continue
		face = face.normalized()
		if face.dot(normal_sum) < 0.0:
			face = -face
		for k: int in 3:
			st.set_normal(face)
			st.set_uv(Vector2.ZERO)
			st.add_vertex(points[k])


func hash_offset(v: Vector3) -> Vector3:
	var key: Vector3 = (v * 100.0).round()
	return Vector3(
		fmod(sin(key.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453, 1.0),
		fmod(sin(key.dot(Vector3(39.346, 11.135, 83.155))) * 24634.6345, 1.0),
		fmod(sin(key.dot(Vector3(73.156, 52.235, 9.151))) * 56445.2345, 1.0))


## Two crossed upright planes with a grass card texture, lit from above.
func save_grass_card(model_name: String, texture_name: String) -> void:
	var texture: Texture2D = load("%s/%s.png" % [SPRITE_DIR, texture_name])
	var size: Vector2 = Vector2(texture.get_size()) / 16.0
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = texture
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle: float in [PI / 4.0, -PI / 4.0]:
		var right: Vector3 = Vector3(cos(angle), 0, sin(angle)) * size.x * 0.5
		var corners: Array[Vector3] = [-right, right, right + Vector3(0, size.y, 0), -right + Vector3(0, size.y, 0)]
		var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3.UP)  # Lit like the ground it grows from.
			st.set_uv(uvs[k])
			st.add_vertex(corners[k])
	st.set_material(m)
	var path: String = "%s/%s.tres" % [MODEL_DIR, model_name]
	print(model_name, " -> ", ResourceSaver.save(st.commit(), path))

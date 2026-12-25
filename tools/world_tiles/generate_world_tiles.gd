extends SceneTree
## Draws the 16x16 pixel-art block textures (16 px per metre) into one atlas,
## then builds the GridMap MeshLibrary: one 1 m block per material, with its
## own top, side and bottom faces, plus collision.
##
## Run from the project folder (two steps, so Godot imports the atlas in between):
##   godot --headless --path . --script res://tools/world_tiles/generate_world_tiles.gd
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/world_tiles/generate_world_tiles.gd -- library-only

const T: int = 16  # Tile size in pixels (1 metre).
const COLS: int = 8
const OUT_DIR: String = "res://assets/textures/world"
const ATLAS_PATH: String = "res://assets/textures/world/world_tiles.png"
const LIBRARY_PATH: String = "res://assets/textures/world/world_blocks.tres"

## Atlas slots, in order.
const TILES: Array[String] = [
	"grass_top", "grass_flowers_top", "grass_side", "dirt", "path_top", "stone_top", "stone_side", "stone_side_moss",
	"cobble_top", "rock", "planks", "water_top", "water_side", "rock_top",
]

## GridMap items: [name, top tile, side tile, bottom tile, kind].
## Item ids are their index here; the sandbox builder refers to them by name.
const ITEMS: Array = [
	["grass", "grass_top", "grass_side", "dirt", "block"],
	["grass_flowers", "grass_flowers_top", "grass_side", "dirt", "block"],
	["dirt", "dirt", "dirt", "dirt", "block"],
	["path", "path_top", "dirt", "dirt", "block"],
	["stone_floor", "stone_top", "stone_side", "stone_side", "block"],
	["stone_wall", "stone_top", "stone_side_moss", "stone_side", "block"],
	["cobble", "cobble_top", "stone_side", "stone_side", "block"],
	["rock", "rock_top", "rock", "rock", "block"],
	["cliff_top", "grass_top", "rock", "rock", "block"],
	["planks", "planks", "planks", "planks", "block"],
	["water", "water_top", "water_side", "water_side", "water"],
	["stairs_low", "stone_top", "stone_side", "stone_side", "stairs_low"],
	["stairs_high", "stone_top", "stone_side", "stone_side", "stairs_high"],
	# Smooth grass ramps, rising towards -Z: low then high climbs 1 m over 2 cells.
	["grass_slope_low", "grass_top", "dirt", "dirt", "slope_low"],
	["grass_slope_high", "grass_top", "dirt", "dirt", "slope_high"],
]

var img: Image
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	if "library-only" in OS.get_cmdline_user_args():
		build_library()
	else:
		draw_atlas()
	quit()


# ------------------------------------------------------------------ atlas ----

func draw_atlas() -> void:
	rng.seed = 1234
	var rows: int = ceili(float(TILES.size()) / COLS)
	img = Image.create_empty(COLS * T, rows * T, false, Image.FORMAT_RGBA8)
	for i: int in TILES.size():
		var o: Vector2i = Vector2i(i % COLS, i / COLS) * T
		call("tile_" + TILES[i], o)
	img.save_png(ATLAS_PATH)
	print("wrote ", ATLAS_PATH)


func p(o: Vector2i, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < T and y < T:
		img.set_pixel(o.x + x, o.y + y, c)


func fill(o: Vector2i, c: Color) -> void:
	img.fill_rect(Rect2i(o, Vector2i(T, T)), c)


## Scatters single pixels of the given colours over the tile.
func speckle(o: Vector2i, colours: Array, count: int) -> void:
	for i: int in count:
		p(o, rng.randi_range(0, T - 1), rng.randi_range(0, T - 1), colours[rng.randi() % colours.size()])


const GRASS: Array = [Color(0.42, 0.68, 0.3), Color(0.35, 0.6, 0.25), Color(0.27, 0.5, 0.21), Color(0.52, 0.76, 0.36)]
const DIRT: Array = [Color(0.56, 0.4, 0.25), Color(0.48, 0.33, 0.2), Color(0.4, 0.27, 0.16), Color(0.63, 0.47, 0.3)]
const STONE: Array = [Color(0.66, 0.64, 0.6), Color(0.57, 0.55, 0.51), Color(0.45, 0.43, 0.41), Color(0.74, 0.72, 0.68)]
const ROCK: Array = [Color(0.55, 0.51, 0.47), Color(0.46, 0.42, 0.39), Color(0.36, 0.33, 0.31), Color(0.63, 0.59, 0.55)]


func tile_grass_top(o: Vector2i) -> void:
	fill(o, GRASS[1])
	speckle(o, [GRASS[0], GRASS[2], GRASS[0]], 46)
	for i: int in 7:  # little blades: a light pixel over a dark one
		var x: int = rng.randi_range(0, T - 1)
		var y: int = rng.randi_range(1, T - 1)
		p(o, x, y, GRASS[2])
		p(o, x, y - 1, GRASS[3])


func tile_grass_flowers_top(o: Vector2i) -> void:
	tile_grass_top(o)
	var petals: Array = [Color(1, 1, 0.95), Color(1.0, 0.86, 0.3), Color(0.95, 0.55, 0.7), Color(0.6, 0.7, 1.0)]
	for i: int in 6:
		var x: int = rng.randi_range(1, T - 2)
		var y: int = rng.randi_range(1, T - 2)
		var c: Color = petals[rng.randi() % petals.size()]
		p(o, x, y, c)
		p(o, x + 1, y, c.darkened(0.15))
		p(o, x, y + 1, Color(0.95, 0.85, 0.3))


func tile_grass_side(o: Vector2i) -> void:
	tile_dirt(o)
	for x: int in T:  # grass overhang with a ragged lower edge
		var depth: int = 3 + (1 if (x * 7 + 3) % 5 < 2 else 0) + (1 if x % 6 == 0 else 0)
		for y: int in depth:
			p(o, x, y, GRASS[1] if y < depth - 1 else GRASS[2])
		p(o, x, 0, GRASS[0] if x % 3 else GRASS[3])


func tile_dirt(o: Vector2i) -> void:
	fill(o, DIRT[1])
	speckle(o, [DIRT[0], DIRT[2], DIRT[0]], 50)
	for i: int in 3:  # pebbles
		var x: int = rng.randi_range(1, T - 3)
		var y: int = rng.randi_range(1, T - 2)
		p(o, x, y, STONE[1])
		p(o, x + 1, y, STONE[0])
		p(o, x, y + 1, DIRT[2])


func tile_path_top(o: Vector2i) -> void:
	var sand: Array = [Color(0.78, 0.66, 0.46), Color(0.7, 0.58, 0.4), Color(0.6, 0.48, 0.32)]
	fill(o, sand[1])
	speckle(o, [sand[0], sand[2], sand[0]], 44)
	for i: int in 4:
		var x: int = rng.randi_range(1, T - 3)
		var y: int = rng.randi_range(1, T - 2)
		p(o, x, y, STONE[0])
		p(o, x + 1, y, STONE[1])


func tile_stone_top(o: Vector2i) -> void:
	fill(o, STONE[1])
	speckle(o, [STONE[0], STONE[2]], 26)
	for i: int in T:  # four slabs with dark grout
		p(o, i, 7, STONE[2])
		p(o, 7, i, STONE[2])
		p(o, i, 15, STONE[2])
		p(o, 15, i, STONE[2])
	for s: Vector2i in [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 8), Vector2i(8, 8)]:
		for i: int in 6:
			p(o, s.x + i, s.y, STONE[3])
			p(o, s.x, s.y + i, STONE[3])
	p(o, 3, 4, STONE[2])
	p(o, 4, 4, STONE[2])
	p(o, 11, 12, STONE[2])


func tile_stone_side(o: Vector2i) -> void:
	fill(o, STONE[1])
	speckle(o, [STONE[0], STONE[2]], 22)
	for row: int in 4:  # bricks 8 wide, 4 tall, every other row offset
		var y: int = row * 4
		for x: int in T:
			p(o, x, y + 3, STONE[2])
			p(o, x, y, STONE[3] if x % 8 != 0 else STONE[1])
		var shift: int = 4 if row % 2 else 0
		for x: int in [shift, shift + 8]:
			for yy: int in 4:
				p(o, x % T, y + yy, STONE[2])


func tile_stone_side_moss(o: Vector2i) -> void:
	tile_stone_side(o)
	var moss: Array = [Color(0.36, 0.55, 0.26), Color(0.28, 0.45, 0.2)]
	for x: int in T:  # moss creeping down from the top
		var depth: int = (x * 5 + 1) % 4 + (2 if x % 5 == 0 else 0)
		for y: int in depth:
			p(o, x, y, moss[y % 2])
	speckle(o, [moss[0]], 6)


func tile_cobble_top(o: Vector2i) -> void:
	fill(o, STONE[2])
	var centres: Array = [Vector2i(3, 3), Vector2i(10, 2), Vector2i(6, 8), Vector2i(13, 9), Vector2i(2, 12), Vector2i(10, 14)]
	for ctr: Vector2i in centres:
		for y: int in range(-2, 3):
			for x: int in range(-3, 3):
				if x * x + y * y * 2 <= 7:
					p(o, (ctr.x + x + T) % T, (ctr.y + y + T) % T, STONE[1] if y > -1 else STONE[0])


func tile_rock(o: Vector2i) -> void:
	fill(o, ROCK[1])
	speckle(o, [ROCK[0], ROCK[2]], 40)
	for y: int in [4, 10]:  # horizontal strata with cracks
		for x: int in T:
			p(o, x, y + (1 if (x + y) % 7 == 0 else 0), ROCK[2])
		for x: int in T:
			p(o, x, y - 1, ROCK[3] if x % 4 else ROCK[0])
	for y: int in range(11, 16):
		p(o, 6, y, ROCK[2])
	for y: int in range(0, 4):
		p(o, 12, y, ROCK[2])


func tile_rock_top(o: Vector2i) -> void:
	fill(o, ROCK[0])
	speckle(o, [ROCK[1], ROCK[3], ROCK[2]], 50)


func tile_planks(o: Vector2i) -> void:
	var wood: Array = [Color(0.66, 0.47, 0.28), Color(0.56, 0.38, 0.22), Color(0.42, 0.27, 0.15)]
	fill(o, wood[1])
	for x: int in T:
		for y: int in T:
			if x % 4 == 3:
				p(o, x, y, wood[2])
			elif x % 4 == 0:
				p(o, x, y, wood[0])
	for nail: Vector2i in [Vector2i(1, 2), Vector2i(5, 2), Vector2i(9, 13), Vector2i(13, 13)]:
		p(o, nail.x, nail.y, wood[2])


func tile_water_top(o: Vector2i) -> void:
	var water: Array = [Color(0.45, 0.72, 0.9), Color(0.27, 0.53, 0.78), Color(0.2, 0.42, 0.66)]
	fill(o, water[1])
	speckle(o, [water[2]], 24)
	for r: Vector2i in [Vector2i(2, 3), Vector2i(9, 6), Vector2i(4, 11), Vector2i(11, 13)]:
		for i: int in 4:  # small ripple highlights
			p(o, r.x + i, r.y, water[0])


func tile_water_side(o: Vector2i) -> void:
	fill(o, Color(0.17, 0.33, 0.52))
	speckle(o, [Color(0.13, 0.26, 0.42)], 30)


# ---------------------------------------------------------------- library ----

func build_library() -> void:
	var atlas: Texture2D = load(ATLAS_PATH)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = atlas
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.roughness = 1.0
	var water_material: StandardMaterial3D = material.duplicate() as StandardMaterial3D
	water_material.roughness = 0.25
	water_material.metallic_specular = 0.7

	var rows: int = ceili(float(TILES.size()) / COLS)
	var atlas_size: Vector2 = Vector2(COLS * T, rows * T)
	var library: MeshLibrary = MeshLibrary.new()
	for id: int in ITEMS.size():
		var item: Array = ITEMS[id]
		var uv: Dictionary = {
			"top": tile_rect(item[1], atlas_size), "side": tile_rect(item[2], atlas_size), "bottom": tile_rect(item[3], atlas_size),
		}
		var mesh: ArrayMesh
		var shape: Shape3D
		var shape_xform: Transform3D = Transform3D.IDENTITY
		match item[4]:
			"block":
				mesh = box_mesh([[Vector3(-0.5, -0.5, -0.5), Vector3(0.5, 0.5, 0.5)]], uv, material)
				shape = BoxShape3D.new()
				(shape as BoxShape3D).size = Vector3.ONE
			"water":
				# Surface 0.2 m below the ground; the collider stands tall so nobody walks on it.
				mesh = box_mesh([[Vector3(-0.5, -0.5, -0.5), Vector3(0.5, 0.3, 0.5)]], uv, water_material)
				shape = BoxShape3D.new()
				(shape as BoxShape3D).size = Vector3(1, 2, 1)
				shape_xform.origin = Vector3(0, 0.5, 0)
			"stairs_low":
				# Two steps rising towards -Z; together with stairs_high a 1 m climb over 2 cells.
				mesh = box_mesh([[Vector3(-0.5, -0.5, 0.0), Vector3(0.5, -0.25, 0.5)], [Vector3(-0.5, -0.5, -0.5), Vector3(0.5, 0.0, 0.0)]], uv, material)
				shape = wedge(-0.5, 0.0)
			"stairs_high":
				mesh = box_mesh([[Vector3(-0.5, -0.5, 0.0), Vector3(0.5, 0.25, 0.5)], [Vector3(-0.5, -0.5, -0.5), Vector3(0.5, 0.5, 0.0)]], uv, material)
				shape = wedge(0.0, 0.5)
			"slope_low":
				mesh = slope_mesh(-0.5, 0.0, uv, material)
				shape = wedge(-0.5, 0.0)
			"slope_high":
				mesh = slope_mesh(0.0, 0.5, uv, material)
				shape = wedge(0.0, 0.5)
		library.create_item(id)
		library.set_item_name(id, item[0])
		library.set_item_mesh(id, mesh)
		library.set_item_shapes(id, [shape, shape_xform])
		library.set_item_preview(id, null)
	print(LIBRARY_PATH, " -> ", ResourceSaver.save(library, LIBRARY_PATH))


func tile_rect(tile_name: String, atlas_size: Vector2) -> Rect2:
	var i: int = TILES.find(tile_name)
	var px_rect: Rect2 = Rect2(Vector2(i % COLS, i / COLS) * T, Vector2(T, T))
	return Rect2(px_rect.position / atlas_size, px_rect.size / atlas_size)


## A ramp collider filling the cell below a slope from `front_y` (+Z edge) up to `back_y` (-Z edge).
func wedge(front_y: float, back_y: float) -> ConvexPolygonShape3D:
	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	var points: PackedVector3Array = PackedVector3Array()
	for x: float in [-0.5, 0.5]:
		points.append(Vector3(x, -0.5, 0.5))
		points.append(Vector3(x, -0.5, -0.5))
		points.append(Vector3(x, back_y, -0.5))
		if front_y > -0.5:
			points.append(Vector3(x, front_y, 0.5))
	shape.points = points
	return shape


## A ramp filling the cell under a slope from `front_y` (+Z edge) to `back_y` (-Z edge).
## The sloped top shows the top tile; the sides show the side tile.
func slope_mesh(front_y: float, back_y: float, uv: Dictionary, material: Material) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rise: float = back_y - front_y
	var top_normal: Vector3 = Vector3(0, 1, rise).normalized()
	var faces: Array = [
		[top_normal, [Vector3(-0.5, front_y, 0.5), Vector3(0.5, front_y, 0.5), Vector3(0.5, back_y, -0.5), Vector3(-0.5, back_y, -0.5)], "top"],
		[Vector3.DOWN, [Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5), Vector3(0.5, -0.5, 0.5), Vector3(-0.5, -0.5, 0.5)], "bottom"],
		[Vector3.FORWARD, [Vector3(0.5, -0.5, -0.5), Vector3(-0.5, -0.5, -0.5), Vector3(-0.5, back_y, -0.5), Vector3(0.5, back_y, -0.5)], "side"],
		[Vector3.RIGHT, [Vector3(0.5, -0.5, 0.5), Vector3(0.5, -0.5, -0.5), Vector3(0.5, back_y, -0.5), Vector3(0.5, front_y, 0.5)], "side"],
		[Vector3.LEFT, [Vector3(-0.5, -0.5, -0.5), Vector3(-0.5, -0.5, 0.5), Vector3(-0.5, front_y, 0.5), Vector3(-0.5, back_y, -0.5)], "side"],
	]
	if front_y > -0.5:
		faces.append([Vector3.BACK, [Vector3(-0.5, -0.5, 0.5), Vector3(0.5, -0.5, 0.5), Vector3(0.5, front_y, 0.5), Vector3(-0.5, front_y, 0.5)], "side"])
	for face: Array in faces:
		var r: Rect2 = uv[face[2]]
		var uvs: Array[Vector2] = []
		for corner: Vector3 in face[1]:
			if face[2] == "side":
				# u along the face, v by height, so the side tile is never stretched.
				var along: float = corner.z + 0.5 if absf(face[0].x) > 0.5 else corner.x + 0.5
				uvs.append(Vector2(r.position.x + r.size.x * along, r.position.y + r.size.y * (0.5 - corner.y)))
			else:
				uvs.append(Vector2(r.position.x + r.size.x * (corner.x + 0.5), r.position.y + r.size.y * (corner.z + 0.5)))
		for k: int in [0, 2, 1, 0, 3, 2]:  # clockwise = front face in Godot
			st.set_normal(face[0])
			st.set_uv(uvs[k])
			st.add_vertex(face[1][k])
	st.set_material(material)
	return st.commit()


## Boxes with their faces mapped to atlas tiles. Side faces show a slice of the
## side tile matching their height, so short steps don't squash the texture.
func box_mesh(boxes: Array, uv: Dictionary, material: Material) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in boxes:
		var lo: Vector3 = b[0]
		var hi: Vector3 = b[1]
		# Each face: normal, four corners (counter-clockwise seen from outside), and its tile.
		var faces: Array = [
			[Vector3.UP, [Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z)], "top"],
			[Vector3.DOWN, [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z)], "bottom"],
			[Vector3.BACK, [Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)], "side"],
			[Vector3.FORWARD, [Vector3(hi.x, lo.y, lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z)], "side"],
			[Vector3.RIGHT, [Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z)], "side"],
			[Vector3.LEFT, [Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z)], "side"],
		]
		for face: Array in faces:
			var r: Rect2 = uv[face[2]]
			var corners: Array = face[1]
			var uvs: Array[Vector2] = []
			if face[2] == "side":
				# Top of the face samples the top of the tile; height sets how much of the tile shows.
				var v_bottom: float = r.position.y + r.size.y * clampf(hi.y - lo.y, 0.0, 1.0)
				uvs = [Vector2(r.position.x, v_bottom), Vector2(r.end.x, v_bottom), Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.position.y)]
			else:
				uvs = [Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.position.y)]
			# Godot treats clockwise triangles (seen from outside) as front faces.
			for tri: Array in [[0, 2, 1], [0, 3, 2]]:
				for k: int in tri:
					st.set_normal(face[0])
					st.set_uv(uvs[k])
					st.add_vertex(corners[k])
	st.set_material(material)
	return st.commit()

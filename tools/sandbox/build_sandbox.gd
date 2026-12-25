extends Node
## Builds the Karsa outskirts sandbox: a GridMap meadow with paths, grass hills
## with slopes, a raised stone ruin with stairs, a pond, cliff terraces at the
## back and forest at the sides, 3D props, enemies, the player, camera, lighting
## and UI. Bakes the enemy navigation mesh and saves scenes/levels/sandbox/karsa_sandbox.tscn.
##
## Run as a scene (the gameplay scripts need the autoloads):
##   godot --headless --path . res://tools/sandbox/build_sandbox.tscn
## Running it again overwrites the sandbox, including any edits made in the editor.

const OUT_PATH: String = "res://scenes/levels/sandbox/karsa_sandbox.tscn"
const MODELS: String = "res://assets/models/props/"

## Playable area (the boundary walls sit just outside it).
const PLAY_MIN: Vector2 = Vector2(-21, -14)
const PLAY_MAX: Vector2 = Vector2(21, 15)

var gm: GridMap
var ids: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var level: Node3D
var scenery: Node3D
var path_cells: Dictionary = {}
var blocked_cells: Dictionary = {}  # Cells where clutter (grass, flowers) must not go.
var heights: Dictionary = {}  # Vector2i cell -> height of its walkable top (0 = meadow).


func _ready() -> void:
	rng.seed = 2026
	var library: MeshLibrary = load("res://assets/textures/world/world_blocks.tres")
	for id: int in library.get_item_list():
		ids[library.get_item_name(id)] = id

	level = Node3D.new()
	level.name = "KarsaSandbox"
	add_child(level)

	var nav: NavigationRegion3D = NavigationRegion3D.new()
	nav.name = "Navigation"
	nav.navigation_mesh = make_navmesh()
	own(level, nav)
	gm = GridMap.new()
	gm.name = "World"
	gm.mesh_library = library
	gm.cell_size = Vector3.ONE
	own(nav, gm)
	scenery = Node3D.new()
	scenery.name = "Scenery"
	own(nav, scenery)

	build_ground()
	build_paths()
	build_pond()
	build_ruins()
	build_hills()
	build_cliffs()
	scatter_flowers()
	place_scenery()
	build_boundary(nav)

	# Bake the navigation mesh from the GridMap and static props.
	await get_tree().physics_frame
	await get_tree().physics_frame
	nav.bake_navigation_mesh(false)
	print("navmesh polygons: ", nav.navigation_mesh.get_polygon_count())

	# Take the level out of the tree before adding gameplay nodes, so their
	# scripts don't run and change anything before it is saved.
	remove_child(level)
	add_gameplay()

	DirAccess.make_dir_recursive_absolute(OUT_PATH.get_base_dir())
	var packed: PackedScene = PackedScene.new()
	var error: Error = packed.pack(level)
	print("pack: ", error, "  save: ", ResourceSaver.save(packed, OUT_PATH))
	level.free()
	get_tree().quit()


## Adds `child` under `parent` and makes it part of the saved scene.
func own(parent: Node, child: Node) -> Node:
	parent.add_child(child)
	child.owner = level
	return child


func cell(x: int, y: int, z: int, item: String, orientation: int = 0) -> void:
	gm.set_cell_item(Vector3i(x, y, z), ids[item], orientation)


func make_navmesh() -> NavigationMesh:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1  # The world layer only.
	# Multiples of the 0.25 m voxel size, so baking keeps them exact.
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.75
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 40.0
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.filter_baking_aabb = AABB(Vector3(PLAY_MIN.x - 1, -2, PLAY_MIN.y - 1), Vector3(PLAY_MAX.x - PLAY_MIN.x + 2, 8, PLAY_MAX.y - PLAY_MIN.y + 2))
	return mesh


# ---------------------------------------------------------------- terrain ----

func build_ground() -> void:
	for x: int in range(-40, 41):
		for z: int in range(-22, 37):
			cell(x, -1, z, "grass")


## Winding dirt paths: spawn -> ruin stairs, with branches to the pond and the east meadow.
func build_paths() -> void:
	var lines: Array = [
		[Vector2(0, 16), Vector2(0, 8), Vector2(3.5, 3), Vector2(9.5, -1), Vector2(9.5, -2.5)],
		[Vector2(0, 8), Vector2(-5, 6.5), Vector2(-9, 6.5)],
		[Vector2(3.5, 3), Vector2(11, 5), Vector2(16, 9)],
	]
	for line: Array in lines:
		for x: int in range(-22, 23):
			for z: int in range(-14, 17):
				var c: Vector2 = Vector2(x, z)
				for i: int in line.size() - 1:
					if distance_to_segment(c, line[i], line[i + 1]) <= 1.05:
						cell(x, -1, z, "path")
						path_cells[Vector2i(x, z)] = true
						blocked_cells[Vector2i(x, z)] = true
						break


func distance_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func build_pond() -> void:
	var centre: Vector2 = Vector2(-13.5, 6.5)
	for x: int in range(-19, -7):
		for z: int in range(2, 11):
			var d: Vector2 = (Vector2(x, z) - centre) / Vector2(4.4, 2.9)
			if d.length_squared() <= 1.0:
				cell(x, -1, z, "water")
			if d.length_squared() <= 1.6:
				blocked_cells[Vector2i(x, z)] = true


## A raised stone platform with stairs, broken walls and pillars.
func build_ruins() -> void:
	for x: int in range(4, 16):
		for z: int in range(-12, -4):
			var edge: bool = x == 4 or x == 15 or z == -12 or z == -5
			cell(x, 0, z, "stone_floor" if edge else "cobble")
			blocked_cells[Vector2i(x, z)] = true
	# Stairs up the front (they rise towards -Z), two cells deep for a gentle climb.
	for x: int in [9, 10]:
		cell(x, 0, -3, "stairs_low")
		cell(x, 0, -4, "stairs_high")
		blocked_cells[Vector2i(x, -3)] = true
		blocked_cells[Vector2i(x, -4)] = true
	# Back wall with a collapsed gap, crumbling side walls.
	for x: int in range(4, 16):
		if x == 9 or x == 10:
			continue
		var height: int = 1 if x == 12 or x == 6 else 2
		for y: int in range(1, 1 + height):
			cell(x, y, -12, "stone_wall")
	for z: int in range(-12, -8):
		var height: int = 1 if z == -9 else 2
		for side_x: int in [4, 15]:
			for y: int in range(1, 1 + height):
				cell(side_x, y, z, "stone_wall")
	# Pillars, two whole and two broken.
	for pillar: Array in [[5, -6, 3], [14, -6, 3], [7, -9, 1], [12, -9, 2]]:
		for y: int in range(1, 1 + pillar[2]):
			cell(pillar[0], y, pillar[1], "stone_wall")


## Grass hills: a two-tier plateau in the west and a mound in the east meadow,
## each reached by grass slopes. Edges are 1 m drops, too high to climb.
func build_hills() -> void:
	raise_area(-21, -13, -13, -6, 1)  # West plateau...
	raise_area(-21, -17, -13, -9, 2, true)  # ...and its upper tier, with rocky sides.
	raise_area(13, 20, 10, 14, 1)  # East mound.
	for x: int in [-15, -14]:
		slope(x, 0, -4, false)  # Meadow up to the plateau.
	for x: int in [-19, -18]:
		slope(x, 1, -7, false)  # Plateau up to the upper tier.
	for x: int in [15, 16]:
		slope(x, 0, 8, true)  # East meadow up onto the mound (climbing towards the camera).
	# Banks on both sides of every ramp, so it is cut into the hill and can only be
	# entered from its foot. Bodies can't step onto a ramp's low side edge, and
	# this keeps the navigation mesh from routing enemies that way.
	for bank_x: int in [-16, -13]:
		raise_area(bank_x, bank_x, -5, -4, 1)
	for bank_x: int in [-20, -17]:
		raise_area(bank_x, bank_x, -8, -7, 2, true)
	for bank_x: int in [14, 17]:
		raise_area(bank_x, bank_x, 8, 9, 1)


## Raises every cell in the rectangle to `h` metres: grass on top, and dirt
## below (or rock, for a cliff-like look that makes the height easier to read).
func raise_area(x0: int, x1: int, z0: int, z1: int, h: int, rocky: bool = false) -> void:
	for x: int in range(x0, x1 + 1):
		for z: int in range(z0, z1 + 1):
			for y: int in h:
				if y == h - 1:
					cell(x, y, z, "cliff_top" if rocky else "grass")
				else:
					cell(x, y, z, "rock" if rocky else "dirt")
			heights[Vector2i(x, z)] = h


## A two-cell grass ramp climbing 1 m from height `base`. It climbs towards -Z
## (away from the camera) starting at `z`, or towards +Z when `towards_camera`.
func slope(x: int, base: int, z: int, towards_camera: bool) -> void:
	var step: int = 1 if towards_camera else -1
	var orientation: int = gm.get_orthogonal_index_from_basis(Basis(Vector3.UP, PI)) if towards_camera else 0
	cell(x, base, z, "grass_slope_low", orientation)
	cell(x, base, z + step, "grass_slope_high", orientation)
	for i: int in 2:
		blocked_cells[Vector2i(x, z + step * i)] = true
		heights[Vector2i(x, z + step * i)] = base


## Height of the walkable surface at a world position (the ruin floor counts too).
func ground_y(x: float, z: float) -> float:
	var c: Vector2i = Vector2i(roundi(x), roundi(z))
	if c.x >= 4 and c.x <= 15 and c.y >= -12 and c.y <= -5:
		return 1.0
	return float(heights.get(c, 0))


## Rock terraces stepping up behind the meadow: the backdrop and the back edge.
## The tallest row is a solid 8 m face, which the camera bounds rely on.
func build_cliffs() -> void:
	for x: int in range(-40, 41):
		var heights: Dictionary = {-14: 1 if rng.randf() < 0.25 else 0, -15: 2, -16: 3 + (1 if posmod(x, 5) < 2 else 0), -17: 6, -18: 8}
		for z: int in heights:
			var h: int = heights[z]
			for y: int in h:
				cell(x, y, z, "cliff_top" if y == h - 1 else "rock")
		# Behind the face only the top is ever seen.
		for z: int in range(-22, -18):
			cell(x, 7, z, "cliff_top")


func scatter_flowers() -> void:
	for x: int in range(-40, 41):
		for z: int in range(-13, 37):
			if not blocked_cells.has(Vector2i(x, z)) and rng.randf() < 0.07:
				cell(x, int(heights.get(Vector2i(x, z), 0)) - 1, z, "grass_flowers")


# ---------------------------------------------------------------- scenery ----

func place_scenery() -> void:
	var model_prop: PackedScene = load("res://scenes/props/model_prop/model_prop.tscn")
	var round_a: Mesh = load(MODELS + "tree_round_a.tres")
	var round_b: Mesh = load(MODELS + "tree_round_b.tres")
	var pine: Mesh = load(MODELS + "tree_pine.tres")
	var bush: Mesh = load(MODELS + "bush.tres")
	var rocks: Array[Mesh] = [load(MODELS + "rock_a.tres"), load(MODELS + "rock_b.tres")]

	# Trees inside the play area (solid trunks, real shadows), some up on the hills.
	for t: Array in [[-8.5, -8.0, round_a], [-17.5, -4.6, pine], [18.0, -6.0, round_b], [-17.5, 1.5, round_a],
			[17.0, 13.0, pine], [-2.5, -10.5, pine], [3.5, 13.5, round_b], [19.0, 3.0, pine], [-11.0, -12.0, round_a],
			[-19.5, -11.5, pine], [-15.0, -7.5, round_b], [19.5, 11.5, round_a]]:
		add_model(model_prop, t[2], Vector3(t[0], 0, t[1]), 0.35, 3.0)
	# Bushes, rocks and rubble.
	for b: Vector2 in [Vector2(-6.5, -7), Vector2(2.5, -6), Vector2(-20, -10.5), Vector2(19.5, -12), Vector2(-11.8, -6),
			Vector2(17, 6.5), Vector2(-20, 13.5), Vector2(8, 12.5), Vector2(-4, 13.8), Vector2(12.5, 9.2), Vector2(-9.5, 1.5),
			Vector2(-14.5, -10.5), Vector2(14.5, 13.5)]:
		add_model(model_prop, bush, Vector3(b.x, 0, b.y), 0.55, 1.0)
	for r: Vector2 in [Vector2(-9.2, 4.5), Vector2(-17.5, 8.5), Vector2(-10, 9.6), Vector2(3, -3.5), Vector2(16.5, -9.5),
			Vector2(17.2, -3.0), Vector2(1.5, -12.5), Vector2(-13, -1), Vector2(-20, -7), Vector2(13.6, 11)]:
		add_model(model_prop, rocks[rng.randi() % 2], Vector3(r.x, 0, r.y), 0.6, 0.9, rng.randf() * TAU)
	# A small fenced field west of the spawn: one run along X, a corner run along Z.
	var fence: PackedScene = load("res://scenes/props/fence/fence_segment.tscn")
	for i: int in 5:
		place(fence, "Fence%d" % i, Vector3(-17.4 + i * 2.1, 0, 13.0), 0.0)
	for i: int in 2:
		place(fence, "FenceSide%d" % i, Vector3(-18.5, 0, 11.95 - i * 2.1), PI / 2.0)
	# Lanterns by the ruin stairs and along the path.
	var lantern: PackedScene = load("res://scenes/props/lantern/lantern.tscn")
	var lanterns: Array[Vector3] = [Vector3(7.6, 0, -2.6), Vector3(12.4, 0, -2.6), Vector3(-2.0, 0, 5.0), Vector3(2.2, 0, 11.0)]
	for i: int in lanterns.size():
		place(lantern, "Lantern%d" % i, lanterns[i], 0.0)

	# Background forest at the sides and front, and trees on the cliff terraces:
	# MultiMeshes, so each tree type costs a couple of draw calls however many there are.
	var forest_a: Array[Vector3] = []
	var forest_b: Array[Vector3] = []
	var forest_pine: Array[Vector3] = []
	for x: int in range(-36, 37, 3):
		for z: int in range(-13, 34, 3):
			if x > PLAY_MIN.x - 1 and x < PLAY_MAX.x + 1 and z < PLAY_MAX.y + 3:
				continue
			var pos: Vector3 = Vector3(x + rng.randf_range(-1.2, 1.2), 0, z + rng.randf_range(-1.2, 1.2))
			var roll: float = rng.randf()
			if roll < 0.4:
				forest_pine.append(pos)
			elif roll < 0.7:
				forest_a.append(pos)
			else:
				forest_b.append(pos)
	for x: int in range(-38, 39, 4):
		forest_pine.append(Vector3(x + rng.randf_range(-1.0, 1.0), 8, -20 + rng.randf_range(-1.5, 1.0)))
		if rng.randf() < 0.5:
			forest_a.append(Vector3(x + rng.randf_range(-1.0, 1.0), 6, -17))
	add_multimesh("ForestRoundA", round_a, forest_a, true)
	add_multimesh("ForestRoundB", round_b, forest_b, true)
	add_multimesh("ForestPine", pine, forest_pine, true)

	# Ground clutter: crossed grass and flower cards (no shadows; cheap).
	var tufts: Array[Vector3] = []
	var flowers: Array[Vector3] = []
	for i: int in 460:
		var x: float = rng.randf_range(-34, 34)
		var z: float = rng.randf_range(-13, 32)
		if blocked_cells.has(Vector2i(roundi(x), roundi(z))):
			continue
		(flowers if rng.randf() < 0.3 else tufts).append(Vector3(x, ground_y(x, z), z))
	add_multimesh("GrassTufts", load(MODELS + "grass_card.tres"), tufts, false)
	add_multimesh("Flowers", load(MODELS + "flower_card.tres"), flowers, false)


## A ModelProp standing on the terrain at (pos.x, pos.z).
func add_model(scene: PackedScene, mesh: Mesh, pos: Vector3, radius: float, height: float, yaw: float = -1.0) -> void:
	var prop: ModelProp = scene.instantiate() as ModelProp
	prop.mesh = mesh
	prop.collision_radius = radius
	prop.collision_height = height
	prop.position = Vector3(pos.x, ground_y(pos.x, pos.z), pos.z)
	prop.rotation.y = yaw if yaw >= 0.0 else rng.randf() * TAU
	prop.name = "%s_%d" % [mesh.resource_path.get_file().get_basename(), scenery.get_child_count()]
	own(scenery, prop)


## A scene instance standing on the terrain, turned by `yaw`.
func place(scene: PackedScene, node_name: String, pos: Vector3, yaw: float) -> void:
	var node: Node3D = scene.instantiate() as Node3D
	node.name = node_name
	node.position = Vector3(pos.x, ground_y(pos.x, pos.z), pos.z)
	node.rotation.y = yaw
	own(scenery, node)


## Many copies of one mesh in a single MultiMesh, each turned and sized a little differently.
func add_multimesh(node_name: String, mesh: Mesh, positions: Array[Vector3], shadows: bool) -> void:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = positions.size()
	for i: int in positions.size():
		var s: float = rng.randf_range(0.8, 1.2)
		var basis: Basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.1), s))
		multimesh.set_instance_transform(i, Transform3D(basis, positions[i]))
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = multimesh
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	own(scenery, mmi)


## Invisible walls just outside the play area (trees and cliffs hide them).
func build_boundary(parent: Node) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Boundary"
	own(parent, body)
	var walls: Array = [
		[Vector3(PLAY_MIN.x - 0.5, 2, 0.5), Vector3(1, 4, 32)],
		[Vector3(PLAY_MAX.x + 0.5, 2, 0.5), Vector3(1, 4, 32)],
		[Vector3(0, 2, PLAY_MAX.y + 0.5), Vector3(44, 4, 1)],
	]
	for w: Array in walls:
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = w[1]
		shape.shape = box
		shape.position = w[0]
		own(body, shape)


# --------------------------------------------------------------- gameplay ----

func instance(scene_path: String, parent: Node, node_name: String, pos: Vector3 = Vector3.ZERO) -> Node:
	var node: Node = (load(scene_path) as PackedScene).instantiate()
	node.name = node_name
	if node is Node3D:
		(node as Node3D).position = pos
	own(parent, node)
	return node


func add_gameplay() -> void:
	var player: Node3D = instance("res://scenes/player/player.tscn", level, "Player", Vector3(0, 0.05, 11))

	var bounds: Node3D = instance("res://scenes/camera/camera_bounds.tscn", level, "CameraBounds", Vector3(0, 0, 4.25))
	bounds.set("size", Vector3(54, 8, 43.5))  # x -27..27, z -17.5 (cliff face)..26, up to the cliff top
	var camera: Node = instance("res://scenes/camera/follow_camera.tscn", level, "FollowCamera")
	camera.set("target", player)
	camera.set("bounds", bounds)

	var lighting: Node3D = Node3D.new()
	lighting.name = "Lighting"
	own(level, lighting)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "WorldEnvironment"
	env.set_script(load("res://scripts/room_environment.gd"))
	env.environment = load("res://scenes/levels/parts/karsa_day_environment.tres")
	own(lighting, env)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation = Vector3(deg_to_rad(-55), deg_to_rad(-25), 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 48.0
	own(lighting, sun)

	# Training corner by the spawn, breakables, a trap on the ruin.
	var targets: Node3D = Node3D.new()
	targets.name = "Targets"
	own(level, targets)
	instance("res://scenes/props/training_dummy/training_dummy.tscn", targets, "TrainingDummy", Vector3(-5, 0, 9))
	for c: Array in [["Crate1", Vector3(5, 0, 9)], ["Crate2", Vector3(6.1, 0, 9)], ["Crate3", Vector3(5.5, 0, 10.1)], ["Crate4", Vector3(13, 1, -7)]]:
		instance("res://scenes/props/breakable/breakable_crate.tscn", targets, c[0], c[1])
	for b: Array in [["Barrel1", Vector3(7.4, 0, 8.6)], ["Barrel2", Vector3(5.6, 1, -10.6)], ["Barrel3", Vector3(-7.5, 0, -2.5)]]:
		instance("res://scenes/props/breakable/breakable_barrel.tscn", targets, b[0], b[1])
	instance("res://scenes/props/spikes/spikes.tscn", targets, "SpikeTrap", Vector3(10, 1, -8.5))

	var enemies: Node3D = Node3D.new()
	enemies.name = "Enemies"
	own(level, enemies)
	var thug: Resource = load("res://data/enemies/thug.tres")
	var ash: Resource = load("res://data/enemies/ash_creature.tres")
	for e: Array in [["ThugA", thug, Vector3(6.5, 1.05, -7.5)], ["ThugB", thug, Vector3(13, 1.05, -10)], ["ThugC", thug, Vector3(17, 0.05, -1)],
			["AshA", ash, Vector3(14, 0.05, 7)], ["AshB", ash, Vector3(17.5, 0.05, 11)], ["AshC", ash, Vector3(-10, 0.05, -5)]]:
		var spot: Vector3 = e[2]
		spot.y = ground_y(spot.x, spot.z) + 0.05
		var enemy: Node = instance("res://scenes/enemies/enemy.tscn", enemies, e[0], spot)
		enemy.set("data", e[1])

	instance("res://scenes/effects/vignette/vignette.tscn", level, "Vignette")
	var hud: Node = instance("res://scenes/ui/hud/hud.tscn", level, "Hud")
	hud.set("player_health", player.get_node("Health"))
	instance("res://scenes/ui/touch_controls/touch_controls.tscn", level, "TouchControls")
	instance("res://scenes/ui/settings_menu/settings_menu.tscn", level, "SettingsMenu")
	var switcher: Node = instance("res://scenes/debug/character_switcher/character_switcher.tscn", level, "CharacterSwitcher")
	switcher.set("player", player)
	switcher.set("enemies_root", enemies)
	var heroes: Array[CharacterProfile] = [load("res://data/characters/ren.tres"), load("res://data/characters/warden.tres")]
	switcher.set("characters", heroes)

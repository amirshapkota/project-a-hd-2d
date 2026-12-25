extends SceneTree
## Draws the hero sprite sheets (Ren and the Warden) as pixel art, writes them
## in Aseprite's sprite-sheet export format (PNG + JSON), then builds the Godot
## SpriteFrames from them with AsepriteSheetImporter.
##
## Run from the project folder (two steps, so Godot imports the new PNGs between them):
##   godot --headless --path . --script res://tools/character_sprites/generate_hero_sprites.gd
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/character_sprites/generate_hero_sprites.gd -- frames-only
##
## Hand-drawn Aseprite exports that use the same tag names replace these sheets
## directly; see tools/character_sprites/README.md.

const FRAME: int = 64  # Frame size in pixels. Feet stand on row BASE.
const CX: int = 32
const BASE: int = 60
const COLUMNS: int = 16
## The five drawn views. The three left-facing directions are these, mirrored in-game.
const VIEWS: Array[String] = ["s", "se", "e", "ne", "n"]
## Screen angle each view faces: 0 = right, 90 = up the screen, -90 = towards the camera.
const VIEW_ANGLE: Dictionary = {"s": -90.0, "se": -45.0, "e": 0.0, "ne": 45.0, "n": 90.0}
## Attacks happen flat along the ground; the tilted camera shortens distances towards
## and away from it to about this much (roughly the sine of the 38° tilt).
const DEPTH_SCALE: float = 0.6

var img: Image  # The frame being drawn.
var c: Dictionary  # The costume being drawn.
var frame_tick: int = 0  # Counts frames, for small flutters (ribbon, cloak).


func _init() -> void:
	var frames_only: bool = "frames-only" in OS.get_cmdline_user_args()
	for costume: Dictionary in [ren_costume(), warden_costume()]:
		var dir: String = "res://assets/sprites/characters/%s" % costume.id
		DirAccess.make_dir_recursive_absolute(dir)
		if not frames_only:
			build_sheet(costume, dir)
		else:
			AsepriteSheetImporter.import_sheet("%s/%s.json" % [dir, costume.id])
	quit()


# ---------------------------------------------------------------- costumes ----

func ren_costume() -> Dictionary:
	return {
		"id": "ren", "outline": Color(0.09, 0.07, 0.1),
		"skin": [Color(1.0, 0.86, 0.72), Color(0.94, 0.75, 0.6), Color(0.79, 0.56, 0.44)],
		"hair": [Color(0.38, 0.26, 0.18), Color(0.25, 0.16, 0.12), Color(0.15, 0.09, 0.07)],
		"top": [Color(0.3, 0.6, 0.6), Color(0.19, 0.44, 0.46), Color(0.11, 0.28, 0.31)],
		"shirt": Color(0.93, 0.89, 0.78),
		"legs": [Color(0.3, 0.33, 0.44), Color(0.21, 0.23, 0.32), Color(0.13, 0.14, 0.21)],
		"boots": [Color(0.48, 0.32, 0.2), Color(0.36, 0.23, 0.14), Color(0.23, 0.14, 0.08)],
		"strap": Color(0.58, 0.38, 0.2),
		"shaft": [Color(0.72, 0.52, 0.3), Color(0.55, 0.36, 0.18)],
		"tip": Color(0.96, 0.78, 0.32), "mark": Color(1.0, 0.93, 0.5),
		"helmet": false, "cloak": false, "satchel": true, "spear": false,
		"weapon_back": 6, "weapon_front": 20,
		"dodge": "sidestep", "walk_ms": 100,
	}


func warden_costume() -> Dictionary:
	return {
		"id": "warden", "outline": Color(0.07, 0.07, 0.1),
		"skin": [Color(0.82, 0.85, 0.9), Color(0.6, 0.63, 0.69), Color(0.38, 0.4, 0.47)],  # gauntlets
		"steel": [Color(0.84, 0.87, 0.92), Color(0.6, 0.63, 0.69), Color(0.38, 0.4, 0.47)],
		"visor": Color(0.06, 0.06, 0.09),
		"top": [Color(0.62, 0.65, 0.71), Color(0.45, 0.48, 0.55), Color(0.3, 0.32, 0.38)],
		"tabard": [Color(0.32, 0.41, 0.64), Color(0.21, 0.28, 0.48), Color(0.12, 0.16, 0.31)],
		"cloak": [Color(0.25, 0.27, 0.36), Color(0.16, 0.17, 0.24), Color(0.09, 0.1, 0.15)],
		"legs": [Color(0.27, 0.27, 0.32), Color(0.19, 0.19, 0.23), Color(0.11, 0.11, 0.14)],
		"boots": [Color(0.6, 0.63, 0.69), Color(0.42, 0.44, 0.5), Color(0.26, 0.27, 0.33)],
		"shaft": [Color(0.42, 0.33, 0.25), Color(0.3, 0.23, 0.17)],
		"blade": [Color(0.95, 0.97, 1.0), Color(0.72, 0.76, 0.84)],
		"ribbon": [Color(0.5, 0.74, 1.0), Color(0.22, 0.47, 0.93)],
		"helmet": true, "cloak_on": true, "satchel": false, "spear": true,
		"weapon_back": 8, "weapon_front": 22,
		"dodge": "roll", "walk_ms": 85,
	}


# ------------------------------------------------------------- sheet layout ----

## Every animation per view: [name, frame count, ms per frame].
func animations(costume: Dictionary) -> Array:
	return [
		["idle", 4, 250], ["walk", 6, costume.walk_ms],
		["attack_1", 3, 90], ["attack_2", 3, 90], ["attack_3", 3, 90],
		["dodge", 3 if costume.dodge == "sidestep" else 4, 70],
		["hurt", 2, 120], ["death", 4, 160],
	]


func build_sheet(costume: Dictionary, dir: String) -> void:
	c = costume
	var anims: Array = animations(costume)
	var total: int = 0
	for a: Array in anims:
		total += a[1]
	total *= VIEWS.size()
	var rows: int = ceili(float(total) / COLUMNS)
	var sheet: Image = Image.create_empty(COLUMNS * FRAME, rows * FRAME, false, Image.FORMAT_RGBA8)

	var frames_json: Array = []
	var tags_json: Array = []
	var index: int = 0
	for view: String in VIEWS:
		for a: Array in anims:
			var start: int = index
			for f: int in a[1]:
				frame_tick = f
				img = Image.create_empty(FRAME, FRAME, false, Image.FORMAT_RGBA8)
				draw_frame(view, a[0], f)
				add_outline(c.outline)
				var at: Vector2i = Vector2i(index % COLUMNS, index / COLUMNS) * FRAME
				sheet.blit_rect(img, Rect2i(0, 0, FRAME, FRAME), at)
				frames_json.append({
					"filename": "%s_%s %d" % [a[0], view, f],
					"frame": {"x": at.x, "y": at.y, "w": FRAME, "h": FRAME},
					"rotated": false, "trimmed": false,
					"spriteSourceSize": {"x": 0, "y": 0, "w": FRAME, "h": FRAME},
					"sourceSize": {"w": FRAME, "h": FRAME},
					"duration": a[2],
				})
				index += 1
			tags_json.append({"name": "%s_%s" % [a[0], view], "from": start, "to": index - 1, "direction": "forward"})

	var png_path: String = "%s/%s.png" % [dir, c.id]
	sheet.save_png(png_path)
	var json: Dictionary = {
		"frames": frames_json,
		"meta": {
			"app": "project-a hero sprite generator (Aseprite sheet format)",
			"image": "%s.png" % c.id, "format": "RGBA8888",
			"size": {"w": sheet.get_width(), "h": sheet.get_height()}, "scale": "1",
			"frameTags": tags_json,
		},
	}
	var file: FileAccess = FileAccess.open("%s/%s.json" % [dir, c.id], FileAccess.WRITE)
	file.store_string(JSON.stringify(json, "\t"))
	file.close()
	print("wrote %s (%d frames)" % [png_path, index])


# -------------------------------------------------------------------- poses ----

## A direction lying flat on the ground, as seen through the tilted camera.
func planar(angle_deg: float) -> Vector2:
	return Vector2(cos(deg_to_rad(angle_deg)), -sin(deg_to_rad(angle_deg)) * DEPTH_SCALE)


## Unit vector on screen for an angle (screen y points down).
func dirv(angle_deg: float) -> Vector2:
	return Vector2(cos(deg_to_rad(angle_deg)), -sin(deg_to_rad(angle_deg)))


func base_pose() -> Dictionary:
	return {
		"bob": 0, "lean": 0, "crouch": 0,
		"lift_a": 0, "lift_b": 0, "dx_a": 0, "dx_b": 0,
		"swing": 0, "eyes_closed": false, "mode": "stand",
		# Weapon: screen angle, hand offset from the weapon shoulder, extra reach,
		# and whether it is drawn in front of the body.
		"w_angle": 80.0, "w_hand": Vector2(1, 6), "w_extend": 0, "w_front": true,
		# Planar weapons lie along the ground (attacks); others stand upright (carrying).
		"w_planar": false,
	}


func pose_for(view: String, anim: String, f: int) -> Dictionary:
	var p: Dictionary = base_pose()
	var d: float = VIEW_ANGLE[view]
	var facing: Vector2 = dirv(d)
	# Idle and walk: weapon carried upright, tip leaning away from the body.
	var carry_angle: float = 100.0 if view in ["n", "ne"] else 75.0
	p.w_angle = carry_angle
	p.w_front = not (view in ["n", "ne"])
	match anim:
		"idle":
			p.bob = [0, 0, 1, 1][f]
		"walk":
			p.bob = [1, 0, 0, 1, 0, 0][f]
			p.lift_a = [0, 2, 1, 0, 0, 0][f]
			p.lift_b = [0, 0, 0, 0, 2, 1][f]
			if view == "e":
				p.dx_a = [-3, -1, 2, 3, 1, -2][f]
				p.dx_b = -p.dx_a
			elif view in ["se", "ne"]:
				p.dx_a = [-1, 0, 1, 1, 0, -1][f]
				p.dx_b = -p.dx_a
			p.swing = [0, 1, 1, 0, -1, -1][f]
			p.w_hand = Vector2(1, 6 + [0, -1, -1, 0, 0, 0][f])
		"attack_1", "attack_2", "attack_3":
			attack_pose(p, anim, f, d, facing, view)
		"dodge":
			if c.dodge == "sidestep":
				p.crouch = [2, 3, 1][f]
				p.lean = int(round(facing.x * [-1, -2, 0][f]))
				p.w_angle = 30.0
				p.w_hand = Vector2(-1, 5)
			else:
				if f == 0 or f == 3:
					p.crouch = 4 if f == 0 else 3
					p.lean = int(round(facing.x * 2))
					p.w_angle = 15.0
					p.w_hand = Vector2(0, 6)
				else:
					p.mode = "roll"
		"hurt":
			p.eyes_closed = true
			p.lean = int(round(-facing.x * [2, 1][f]))
			p.bob = [-1, 0][f]
			p.swing = 2
			p.w_angle = carry_angle + 25.0
			p.w_hand = Vector2(2, 3)
		"death":
			p.eyes_closed = true
			match f:
				0:
					p.crouch = 3
					p.lean = int(round(-facing.x * 2))
					p.w_angle = 120.0
				1:
					p.crouch = 6
					p.lean = int(round(-facing.x * 3))
					p.w_angle = 150.0
					p.w_hand = Vector2(3, 4)
				_:
					p.mode = "fallen" if f == 2 else "lying"
	return p


## Three frames per attack: wind-up, strike (the hitbox frame), follow-through.
func attack_pose(p: Dictionary, anim: String, f: int, d: float, facing: Vector2, view: String) -> void:
	p.w_planar = true
	facing = planar(d)
	var lean_x: int = int(round(facing.x * 2))
	var bob_y: int = 1 if view == "s" else (-1 if view == "n" else 0)
	var slash: Array = []  # [angle offsets] for slashes
	var thrust: bool = false
	if c.spear:
		match anim:
			"attack_1": thrust = true
			"attack_2": slash = [100.0, 5.0, -60.0]
			"attack_3": thrust = true
	else:
		match anim:
			"attack_1": slash = [110.0, 10.0, -55.0]
			"attack_2": slash = [-110.0, -10.0, 55.0]
			"attack_3": thrust = true
	var finisher: bool = anim == "attack_3"
	if thrust:
		p.w_angle = d
		var reach: Array = [-3.0, 7.0, 4.0] if not finisher else [-4.0, 9.0, 5.0]
		p.w_hand = facing * reach[f] + Vector2(0, 2)
		p.w_extend = [0, 3, 1][f] + (2 if finisher and f == 1 else 0)
		p.lean = [-lean_x / 2, lean_x * (2 if finisher and c.spear else 1), lean_x / 2][f]
		p.bob = [0, bob_y, 0][f]
		p.crouch = [1, 2 if finisher else 1, 0][f]
	else:
		p.w_angle = d + slash[f]
		p.w_hand = planar(d + slash[f]) * [3.0, 5.0, 3.0][f] + Vector2(0, 2)
		p.lean = [-lean_x / 2, lean_x, 0][f]
		p.bob = [0, bob_y, 0][f]
		p.crouch = [1, 1, 0][f]
	# Weapons pointing up the screen (away from the camera) go behind the body.
	p.w_front = dirv(p.w_angle).y > -0.45 or view == "s"


# ------------------------------------------------------------------ drawing ----

func draw_frame(view: String, anim: String, f: int) -> void:
	var p: Dictionary = pose_for(view, anim, f)
	match p.mode:
		"roll": draw_roll(f)
		"fallen": draw_lying(true)
		"lying": draw_lying(false)
		_: draw_figure(view, p)


func draw_figure(view: String, p: Dictionary) -> void:
	var side: bool = view == "e"
	var back: bool = view in ["n", "ne"]
	var hip_y: int = BASE - 8 + p.crouch
	var torso_w: int = {"s": 10, "se": 9, "e": 7, "ne": 9, "n": 10}[view]
	var tx: int = CX + p.lean  # torso centre
	var torso_top: int = hip_y - 9 + p.bob
	var head_top: int = torso_top - 11
	var sy: int = torso_top + 2
	var shoulders: Array = shoulder_points(view, tx, sy)  # [weapon shoulder, free shoulder]
	var hand: Vector2 = Vector2(shoulders[0]) + p.w_hand

	if not p.w_front:
		draw_weapon(hand, p.w_angle, p.w_extend, p.w_planar)
	if side:
		draw_arm(shoulders[1], Vector2(shoulders[1]) + Vector2(-p.swing, 7), true)
	if c.get("cloak_on", false) and not back:
		draw_cloak_behind(view, tx, torso_top, hip_y)
	draw_legs(view, p, hip_y)
	draw_torso(view, tx, torso_top, torso_w, hip_y)
	if c.get("cloak_on", false) and back:
		draw_cloak_back(view, tx, torso_top, hip_y)
	draw_head(view, tx, head_top, p.eyes_closed)
	if not side:
		draw_arm(shoulders[1], Vector2(shoulders[1]) + Vector2(0, 7 + p.swing), false)
	draw_arm(shoulders[0], hand, false)
	if p.w_front:
		draw_weapon(hand, p.w_angle, p.w_extend, p.w_planar)


func shoulder_points(view: String, tx: int, sy: int) -> Array:
	match view:
		"e": return [Vector2i(tx + 1, sy), Vector2i(tx - 1, sy)]
		"se", "ne": return [Vector2i(tx + 4, sy), Vector2i(tx - 5, sy)]
		_: return [Vector2i(tx + 5, sy), Vector2i(tx - 6, sy)]


func draw_legs(view: String, p: Dictionary, hip_y: int) -> void:
	var length: int = maxi(BASE - hip_y, 2)
	var xs: Array = [CX - 4 + p.dx_a, CX + 1 + p.dx_b]
	if view == "e":
		xs = [CX - 1 + p.dx_a, CX - 1 + p.dx_b]
	var lifts: Array = [p.lift_a, p.lift_b]
	# Draw the far leg first so the near one overlaps it.
	var order: Array = [1, 0] if view == "e" else [0, 1]
	for i: int in order:
		var top: int = hip_y
		var bottom: int = BASE - lifts[i]
		var far: bool = view == "e" and i == 1
		var leg: Array = c.legs if not far else [c.legs[1], c.legs[2], c.legs[2]]
		shade_rect(xs[i], top, 3, maxi(bottom - top - 2, 1), leg)
		var boot: Array = c.boots if not far else [c.boots[1], c.boots[2], c.boots[2]]
		var boot_w: int = 4 if view == "e" else 3
		shade_rect(xs[i], bottom - 2, boot_w, 2, boot)
	if length <= 0:
		return


func draw_torso(view: String, tx: int, top: int, w: int, hip_y: int) -> void:
	var x0: int = tx - w / 2
	var h: int = hip_y - top + 1
	shade_rect(x0, top, w, h, c.top)
	if c.helmet:
		# The Warden: tabard over a steel breastplate, pauldrons on the shoulders.
		if view != "n" and view != "ne":
			var tab_x: int = tx - 2 + (1 if view == "se" else 0) + (1 if view == "e" else 0)
			shade_rect(tab_x, top + 2, 4 if view != "e" else 3, h + 3, c.tabard)
		rect(x0, hip_y - 1, w, 1, c.tabard[2])
		var pads: Array = [[tx - 7, top - 1], [tx + 4, top - 1]]
		if view == "e":
			pads = [[tx - 1, top - 1]]
		elif view in ["se", "ne"]:
			pads = [[tx - 6, top - 1], [tx + 3, top - 1]]
		for pad: Array in pads:
			shade_rect(pad[0], pad[1], 4, 3, c.steel)
	else:
		# Ren: open jacket over a cream shirt, a satchel strap across the chest.
		match view:
			"s", "se":
				var shirt_x: int = tx - 1 + (1 if view == "se" else 0)
				rect(shirt_x, top, 2, h - 2, c.shirt)
				draw_line(Vector2(x0, top), Vector2(x0 + w - 1, top + h - 2), c.strap, 1)
				shade_rect(x0 + w - 1, top + h - 4, 3, 4, [c.strap.lightened(0.2), c.strap, c.strap.darkened(0.35)])
			"e":
				rect(tx + 2, top, 1, h - 3, c.shirt)
				draw_line(Vector2(x0 + 1, top), Vector2(x0 + 1, top + h - 3), c.strap, 1)
				shade_rect(x0 - 2, top + h - 5, 3, 4, [c.strap.lightened(0.2), c.strap, c.strap.darkened(0.35)])
			_:
				draw_line(Vector2(x0 + w - 1, top), Vector2(x0, top + h - 2), c.strap, 1)
				shade_rect(x0 - 2, top + h - 5, 4, 4, [c.strap.lightened(0.2), c.strap, c.strap.darkened(0.35)])
		rect(x0, hip_y - 1, w, 1, c.top[2])


func draw_cloak_behind(view: String, tx: int, top: int, hip_y: int) -> void:
	var bottom: int = hip_y + 3  # Knee length, so the legs stay readable.
	var x0: int = tx - 7
	var w: int = 14
	if view == "e":
		x0 = tx - 6
		w = 5
	elif view == "se":
		x0 = tx - 7
		w = 12
	shade_rect(x0, top, w, bottom - top, c.cloak)
	tattered_hem(x0, bottom, w)


func draw_cloak_back(view: String, tx: int, top: int, hip_y: int) -> void:
	var bottom: int = hip_y + 4
	var x0: int = tx - 6 + (1 if view == "ne" else 0)
	var w: int = 12
	shade_rect(x0, top, w, bottom - top, c.cloak)
	for fold_x: int in [x0 + 3, x0 + 7]:
		rect(fold_x, top + 3, 1, bottom - top - 4, c.cloak[2])
	tattered_hem(x0, bottom, w)


func tattered_hem(x0: int, bottom: int, w: int) -> void:
	for i: int in w:
		if (i + frame_tick) % 3 == 0:
			px(x0 + i, bottom, c.cloak[2])
		elif (i + frame_tick) % 3 == 1:
			px(x0 + i, bottom, c.cloak[1])
			px(x0 + i, bottom + 1, c.cloak[2])


func draw_head(view: String, tx: int, top: int, eyes_closed: bool) -> void:
	var w: int = 11 if view == "e" else 12
	var x0: int = tx - 6 + (1 if view == "e" else 0)
	var face: Array = c.steel if c.helmet else c.skin
	shade_rect(x0, top, w, 11, face)
	# Round the corners.
	for corner: Vector2i in [Vector2i(x0, top), Vector2i(x0 + w - 1, top), Vector2i(x0, top + 10), Vector2i(x0 + w - 1, top + 10)]:
		img.set_pixelv(corner, Color(0, 0, 0, 0))
	if c.helmet:
		draw_helmet_details(view, tx, x0, w, top)
	else:
		draw_hair_and_face(view, tx, x0, w, top, eyes_closed)


func draw_hair_and_face(view: String, tx: int, x0: int, w: int, top: int, eyes_closed: bool) -> void:
	var hair: Array = c.hair
	var eye: Color = Color(0.1, 0.08, 0.12)
	match view:
		"s":
			shade_rect(x0, top, w, 4, hair)
			for i: int in [1, 4, 7, 10]:
				px(x0 + i, top + 4, hair[1])
			rect(x0, top + 4, 1, 3, hair[2])
			rect(x0 + w - 1, top + 4, 1, 3, hair[2])
			face_eyes([tx - 3, tx + 2], top + 6, eyes_closed, eye)
			px(tx, top + 9, c.skin[2])
		"se":
			shade_rect(x0, top, w, 4, hair)
			rect(x0, top + 4, 3, 4, hair[1])
			for i: int in [4, 7, 10]:
				px(x0 + i, top + 4, hair[1])
			face_eyes([tx, tx + 4], top + 6, eyes_closed, eye)
			px(tx + 2, top + 9, c.skin[2])
		"e":
			shade_rect(x0, top, w, 4, hair)
			shade_rect(x0, top + 4, 5, 5, hair)
			px(x0 + 6, top + 4, hair[1])
			face_eyes([tx + 3], top + 6, eyes_closed, eye)
			px(x0 + w, top + 7, c.skin[1])  # nose
			px(x0 + 5, top + 6, c.skin[2])  # ear
		"ne":
			shade_rect(x0, top, w, 9, hair)
			rect(x0 + w - 2, top + 5, 2, 4, c.skin[1])
			px(x0 + 2, top + 9, hair[2])
		_:
			shade_rect(x0, top, w, 10, hair)
			for i: int in [3, 8]:
				rect(x0 + i, top + 1, 1, 2, hair[0])
			px(x0 + 5, top + 4, hair[0])
			for i: int in [2, 5, 9]:
				px(x0 + i, top + 10, hair[2])


func face_eyes(xs: Array, y: int, closed: bool, eye: Color) -> void:
	for x: int in xs:
		if closed:
			rect(x, y + 1, 2, 1, eye)
		else:
			rect(x, y, 1, 2, eye)
			px(x + 1, y, Color(1, 1, 1))


func draw_helmet_details(view: String, tx: int, x0: int, w: int, top: int) -> void:
	# A light crest ridge along the top, a dark neck guard, a visor slit at the front.
	match view:
		"s":
			rect(tx - 4, top + 5, 8, 1, c.visor)
			rect(tx - 1, top + 6, 2, 2, c.visor)
			rect(tx, top, 1, 4, c.steel[0])
		"se":
			rect(tx - 2, top + 5, 7, 1, c.visor)
			rect(tx + 1, top + 6, 2, 2, c.visor)
			rect(tx + 1, top, 1, 4, c.steel[0])
		"e":
			rect(tx + 1, top + 5, 5, 1, c.visor)
			rect(x0 + 2, top, 6, 1, c.steel[0])
		"ne":
			rect(tx - 1, top, 1, 6, c.steel[0])
			rect(x0 + w - 2, top + 5, 2, 1, c.visor)
		_:
			rect(tx - 1, top, 1, 7, c.steel[0])
	rect(x0 + 1, top + 9, w - 2, 1, c.steel[2])


func draw_arm(from: Vector2i, to: Vector2, far: bool) -> void:
	var sleeve: Color = c.top[2] if far else c.top[1]
	draw_line(Vector2(from), to, sleeve, 3)
	var hand_col: Color = c.skin[1] if not far else c.skin[2]
	rect(int(to.x) - 1, int(to.y) - 1, 3, 3, hand_col)


func draw_weapon(hand: Vector2, angle: float, extend: int, flat: bool) -> void:
	var v: Vector2 = planar(angle) if flat else dirv(angle)
	var butt: Vector2 = hand - v * c.weapon_back
	var tip: Vector2 = hand + v * (c.weapon_front + extend)
	draw_line(butt, tip, c.shaft[1], 2)
	draw_line(butt, tip, c.shaft[0], 1)
	if c.spear:
		# Blade, and Tara's blue ribbon tied just below it.
		var blade_end: Vector2 = tip + v * 6
		draw_line(tip, blade_end, c.blade[1], 3)
		draw_line(tip, blade_end + v, c.blade[0], 1)
		var knot: Vector2 = tip - v * 2
		var perp: Vector2 = Vector2(-v.y, v.x)
		var flutter: float = [0.0, 1.0, 2.0, 1.0][frame_tick % 4]
		var tail1: Vector2 = knot - v * 4 + perp * (2.0 + flutter * 0.5) + Vector2(0, 2)
		var tail2: Vector2 = knot - v * 6 + perp * (4.0 + flutter) + Vector2(0, 3)
		rect(int(knot.x) - 1, int(knot.y) - 1, 2, 2, c.ribbon[1])
		draw_line(knot, tail1, c.ribbon[0], 1)
		draw_line(tail1, tail2, c.ribbon[1], 1)
	else:
		# Grandfather's staff: a brass cap, and the carved star near the grip.
		rect(int(tip.x) - 1, int(tip.y) - 1, 3, 3, c.tip)
		var mark: Vector2 = hand + v * 6
		px(int(mark.x), int(mark.y), c.mark)


func draw_roll(f: int) -> void:
	# The Warden tucked into a ball: cloak around him, helmet turning with the roll.
	var center: Vector2i = Vector2i(CX, BASE - 8)
	ellipse(center, 9, 8, c.cloak[1])
	ellipse(center + Vector2i(-2, -2), 6, 5, c.cloak[0])
	var angle: float = [0.0, 120.0, 240.0, 0.0][f]
	var head: Vector2 = Vector2(center) + Vector2(cos(deg_to_rad(angle - 90.0)), sin(deg_to_rad(angle - 90.0))) * 5.0
	ellipse(Vector2i(head), 4, 4, c.steel[1])
	px(int(head.x), int(head.y) - 2, c.steel[0])
	draw_line(Vector2(center.x - 10, center.y + 4), Vector2(center.x + 10, center.y - 3), c.shaft[1], 2)


func draw_lying(half: bool) -> void:
	var y: int = BASE - 5
	if half:
		# Sinking to the knees, slumped forward.
		shade_rect(CX - 6, BASE - 4, 12, 4, c.legs)
		shade_rect(CX - 5, BASE - 13, 10, 9, c.top)
		var head_c: Array = c.steel if c.helmet else c.skin
		shade_rect(CX - 2, BASE - 21, 11, 9, head_c)
		if not c.helmet:
			shade_rect(CX - 2, BASE - 21, 11, 3, c.hair)
		draw_line(Vector2(CX - 18, BASE - 1), Vector2(CX + 14, BASE - 3), c.shaft[1], 2)
		return
	# Lying flat on the ground, weapon fallen beside.
	draw_line(Vector2(CX - 16, BASE - 1), Vector2(CX + 18, BASE - 1), c.shaft[1], 2)
	shade_rect(CX + 3, y, 11, 4, c.legs)
	shade_rect(CX + 12, y, 3, 4, c.boots)
	shade_rect(CX - 6, y - 1, 10, 6, c.top)
	if c.get("cloak_on", false):
		shade_rect(CX - 7, y + 3, 16, 2, c.cloak)
	var head_c: Array = c.steel if c.helmet else c.skin
	shade_rect(CX - 15, y - 3, 10, 8, head_c)
	if c.helmet:
		rect(CX - 15, y + 1, 2, 4, c.visor)
	else:
		shade_rect(CX - 15, y - 3, 10, 3, c.hair)
		rect(CX - 12, y + 1, 2, 1, Color(0.1, 0.08, 0.12))


# --------------------------------------------------------------- primitives ----

func px(x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < FRAME and y < FRAME:
		img.set_pixel(x, y, col)


func rect(x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			px(xx, yy, col)


## A box lit from the top-left: light edge top and left, dark edge right and bottom.
func shade_rect(x: int, y: int, w: int, h: int, pal: Array) -> void:
	rect(x, y, w, h, pal[1])
	if w >= 3 and h >= 3:
		rect(x, y, w - 1, 1, pal[0])
		rect(x, y, 1, h - 1, pal[0])
		rect(x + w - 1, y, 1, h, pal[2])
		rect(x, y + h - 1, w, 1, pal[2])
	elif h >= 2:
		rect(x, y + h - 1, w, 1, pal[2])


func ellipse(center: Vector2i, rx: int, ry: int, col: Color) -> void:
	for yy: int in range(-ry, ry + 1):
		for xx: int in range(-rx, rx + 1):
			if float(xx * xx) / (rx * rx) + float(yy * yy) / (ry * ry) <= 1.0:
				px(center.x + xx, center.y + yy, col)


func draw_line(a: Vector2, b: Vector2, col: Color, thickness: int) -> void:
	var steps: int = maxi(int(ceil(a.distance_to(b))), 1)
	var r: int = thickness / 2
	for i: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(i) / steps)
		var x: int = int(round(p.x))
		var y: int = int(round(p.y))
		if thickness <= 1:
			px(x, y, col)
		else:
			rect(x - r, y - r, thickness, thickness, col)


## One-pixel dark outline around everything drawn, the classic pixel-art finish.
func add_outline(col: Color) -> void:
	var src: Image = img.duplicate()
	for y: int in FRAME:
		for x: int in FRAME:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + n
				if q.x >= 0 and q.y >= 0 and q.x < FRAME and q.y < FRAME and src.get_pixelv(q).a > 0.0:
					img.set_pixel(x, y, col)
					break

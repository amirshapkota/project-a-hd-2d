class_name AsepriteSheetImporter
## Turns an Aseprite sprite-sheet export (PNG + JSON) into a Godot SpriteFrames
## resource. In Aseprite: File > Export Sprite Sheet, with "JSON Data" ticked
## (Hash or Array), "Tags" included, and one tag per animation.
##
## Tag names become animation names, e.g. "walk_se" or "attack_1_n". Per-frame
## durations are kept. Tags starting with a name in LOOPING loop; the rest play once.

## Animations whose tags start with these names loop.
const LOOPING: Array[String] = ["idle", "walk", "run"]


## Builds `<json path without .json>_frames.tres` next to the JSON file.
## Returns OK, or an error if the files can't be read or saved.
static func import_sheet(json_path: String) -> Error:
	var text: String = FileAccess.get_file_as_string(json_path)
	if text.is_empty():
		push_error("AsepriteSheetImporter: can't read %s" % json_path)
		return ERR_FILE_CANT_READ
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary or not (data as Dictionary).has("meta"):
		push_error("AsepriteSheetImporter: %s is not an Aseprite sheet export" % json_path)
		return ERR_PARSE_ERROR

	var meta: Dictionary = data["meta"]
	var image_path: String = json_path.get_base_dir().path_join(str(meta["image"]).get_file())
	var sheet: Texture2D = load(image_path) as Texture2D
	if sheet == null:
		push_error("AsepriteSheetImporter: can't load sheet image %s (import it first)" % image_path)
		return ERR_FILE_NOT_FOUND

	# Aseprite writes frames either as an array or as a name -> frame dictionary.
	var frames_data: Variant = data["frames"]
	var frame_list: Array = frames_data if frames_data is Array else (frames_data as Dictionary).values()

	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	for tag: Dictionary in meta.get("frameTags", []):
		var name: StringName = StringName(tag["name"])
		var from: int = int(tag["from"])
		var to: int = int(tag["to"])
		# SpriteFrames stores a speed (fps) plus a per-frame multiplier, so
		# use the shortest frame as one "tick".
		var shortest_ms: float = INF
		for i: int in range(from, to + 1):
			shortest_ms = minf(shortest_ms, float(frame_list[i]["duration"]))
		frames.add_animation(name)
		frames.set_animation_speed(name, 1000.0 / shortest_ms)
		frames.set_animation_loop(name, LOOPING.any(func(prefix: String) -> bool: return str(name).begins_with(prefix)))
		for i: int in range(from, to + 1):
			var rect: Dictionary = frame_list[i]["frame"]
			var region: AtlasTexture = AtlasTexture.new()
			region.atlas = sheet
			region.region = Rect2(rect["x"], rect["y"], rect["w"], rect["h"])
			frames.add_frame(name, region, float(frame_list[i]["duration"]) / shortest_ms)

	var out_path: String = json_path.get_basename() + "_frames.tres"
	var error: Error = ResourceSaver.save(frames, out_path)
	if error == OK:
		print("AsepriteSheetImporter: wrote %s (%d animations)" % [out_path, frames.get_animation_names().size()])
	return error

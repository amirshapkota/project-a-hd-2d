@tool
extends EditorScript
## Rebuilds every character's SpriteFrames from its Aseprite export.
## Open this file in the Script editor and use File > Run (Ctrl+Shift+X)
## after replacing a sheet in assets/sprites/characters/<name>/.

const ROOT: String = "res://assets/sprites/characters"


func _run() -> void:
	for folder: String in DirAccess.get_directories_at(ROOT):
		var json_path: String = "%s/%s/%s.json" % [ROOT, folder, folder]
		if FileAccess.file_exists(json_path):
			AsepriteSheetImporter.import_sheet(json_path)
	EditorInterface.get_resource_filesystem().scan()

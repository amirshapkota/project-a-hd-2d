extends Node
## Plays sound effects from a small pool of players, so overlapping sounds
## don't cut each other off. Registered as the "Audio" autoload.

## How many sound effects can play at once.
const POOL_SIZE: int = 10

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # Menus can make sounds while paused.
	for i: int in POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## `pitch_variation` randomises the pitch a little so repeats don't sound robotic.
func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_variation: float = 0.08) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	player.play()

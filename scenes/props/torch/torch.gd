class_name Torch
extends Node3D
## A standing torch whose warm light flickers smoothly, driven by noise.

## Average brightness of the light.
@export_range(0.0, 16.0, 0.05) var base_energy: float = 2.5
## How far the brightness swings either side of base_energy, as a fraction.
@export_range(0.0, 1.0, 0.01) var flicker_strength: float = 0.3
## How fast the flicker changes. Higher looks more agitated.
@export_range(0.0, 20.0, 0.1) var flicker_speed: float = 6.0
## How far the light drifts from its rest position, which makes shadows sway.
@export_range(0.0, 0.2, 0.005, "suffix:m") var wobble: float = 0.03
## Omni shadows cost far more than the sun's, so they are off by default.
## Turn on for the one or two torches that matter most in a room.
@export var cast_shadows: bool = false:
	set(value):
		cast_shadows = value
		if is_node_ready():
			_light.shadow_enabled = value

var _noise: FastNoiseLite = FastNoiseLite.new()
var _time: float = 0.0

@onready var _light: OmniLight3D = $Light
@onready var _rest_position: Vector3 = _light.position


func _ready() -> void:
	# The flicker moves the light every rendered frame, so the engine must not
	# also interpolate it between physics ticks.
	_light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_light.shadow_enabled = cast_shadows
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.5
	_noise.seed = randi()  # Each torch flickers differently.


func _process(delta: float) -> void:
	_time += delta * flicker_speed
	_light.light_energy = base_energy * (1.0 + flicker_strength * _noise.get_noise_1d(_time))
	# Sample the noise further along its second axis for independent drift on each axis.
	_light.position = _rest_position + Vector3(
		_noise.get_noise_2d(_time, 100.0),
		_noise.get_noise_2d(_time, 200.0),
		_noise.get_noise_2d(_time, 300.0)
	) * wobble

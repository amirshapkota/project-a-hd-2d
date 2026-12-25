class_name CharacterProfile
extends Resource
## A playable character: looks, movement feel and fighting style. The player
## scene swaps profiles to become Ren or the Warden.

@export var display_name: String = ""
## 8-direction animations named "<action>_<view>" (see DirectionalSprite).
@export var sprite_frames: SpriteFrames
## Shifts the sprite so the feet stand on the ground. For 64x64 frames with the
## feet on row 60, that is 28 px up.
@export var sprite_offset: Vector2 = Vector2(0, 28)
@export var move_set: MoveSet

@export_group("Movement")
## Top walking speed.
@export_range(0.5, 15.0, 0.1, "suffix:m/s") var move_speed: float = 4.0
## How quickly top speed is reached.
@export_range(1.0, 200.0, 0.5, "suffix:m/s²") var acceleration: float = 30.0
## How quickly the character stops when there is no input.
@export_range(1.0, 200.0, 0.5, "suffix:m/s²") var friction: float = 25.0

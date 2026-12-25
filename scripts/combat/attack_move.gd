class_name AttackMove
extends Resource
## One hit of a combo: its timing, reach, movement and what it does on contact.
## Timeline: startup (wind-up) -> active (hitbox live) -> recovery.

## What happens to whatever this move hits.
@export var attack: AttackData
## The sprite animation for this move. Frame 0 shows during startup, the last
## frame from the moment the hitbox goes live.
@export var animation: StringName = &"attack_1"
## Played when the swing starts (hit or miss).
@export var swing_sound: AudioStream

@export_group("Timing")
@export_range(0.0, 2.0, 0.01, "suffix:s") var startup: float = 0.1
@export_range(0.01, 2.0, 0.01, "suffix:s") var active: float = 0.1
@export_range(0.0, 2.0, 0.01, "suffix:s") var recovery: float = 0.25
## How far into recovery the next combo hit may start. Lower feels faster.
@export_range(0.0, 2.0, 0.01, "suffix:s") var chain_from: float = 0.1
## After recovery ends, how long a press still continues the combo instead of restarting it.
@export_range(0.0, 2.0, 0.01, "suffix:s") var combo_window: float = 0.25

@export_group("Reach")
## Hitbox size: width (X), height (Y), depth (Z, the reach direction).
@export var hitbox_size: Vector3 = Vector3(1.2, 1.0, 1.4)
## How far in front of the character the hitbox centre sits.
@export_range(0.0, 5.0, 0.05, "suffix:m") var hitbox_distance: float = 0.9

@export_group("Movement")
## Forward push from the start of the move, e.g. a lunge.
@export_range(0.0, 30.0, 0.1, "suffix:m/s") var lunge_speed: float = 0.0
@export_range(0.0, 2.0, 0.01, "suffix:s") var lunge_time: float = 0.0

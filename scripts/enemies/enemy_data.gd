class_name EnemyData
extends Resource
## Every number that makes one kind of enemy what it is. The Enemy scene reads
## this, so a new enemy type is a new .tres file (and sprites), not new code.

@export var display_name: String = ""
@export var sprite_frames: SpriteFrames

@export_group("Health")
@export var max_health: int = 4
@export_range(0.0, 2.0, 0.01, "suffix:s") var invincibility_time: float = 0.15
## How far hits push it: 1 = normal, below 1 = heavy.
@export_range(0.0, 3.0, 0.05) var knockback_weight: float = 1.0
## Time it is stunned after a hit before it acts again.
@export_range(0.0, 2.0, 0.01, "suffix:s") var hurt_time: float = 0.3
## If off, hits during its wind-up and attack do damage but don't interrupt it.
@export var staggers_during_attack: bool = true

@export_group("Movement")
@export_range(0.0, 15.0, 0.1, "suffix:m/s") var wander_speed: float = 1.5
@export_range(0.0, 15.0, 0.1, "suffix:m/s") var chase_speed: float = 3.0
@export_range(1.0, 200.0, 0.5, "suffix:m/s²") var acceleration: float = 20.0
## How far from its start point it wanders.
@export_range(0.0, 20.0, 0.1, "suffix:m") var wander_radius: float = 3.0
## Random pause between wanders.
@export var idle_time: Vector2 = Vector2(1.0, 2.5)

@export_group("Senses")
## Notices the player within this distance.
@export_range(0.0, 40.0, 0.1, "suffix:m") var detection_radius: float = 8.0
## Gives up the chase beyond this distance.
@export_range(0.0, 60.0, 0.1, "suffix:m") var lose_interest_radius: float = 13.0

@export_group("Attack")
@export var attack: AttackData
## Starts its wind-up when the player is this close.
@export_range(0.0, 10.0, 0.05, "suffix:m") var attack_range: float = 1.8
## The tell: how long it visibly prepares before striking. The player's chance to react.
@export_range(0.0, 3.0, 0.01, "suffix:s") var wind_up: float = 0.6
@export_range(0.01, 2.0, 0.01, "suffix:s") var attack_active: float = 0.15
@export_range(0.0, 3.0, 0.01, "suffix:s") var attack_recovery: float = 0.5
## Minimum time between attacks.
@export_range(0.0, 10.0, 0.01, "suffix:s") var attack_cooldown: float = 1.0
@export var hitbox_size: Vector3 = Vector3(1.2, 1.0, 1.4)
@export_range(0.0, 5.0, 0.05, "suffix:m") var hitbox_distance: float = 0.9
## Forward push as the attack starts: a step, a pounce...
@export_range(0.0, 30.0, 0.1, "suffix:m/s") var lunge_speed: float = 0.0
@export_range(0.0, 2.0, 0.01, "suffix:s") var lunge_time: float = 0.0

@export_group("Sounds")
@export var wind_up_sound: AudioStream
@export var attack_sound: AudioStream
@export var death_sound: AudioStream
## How long the body stays after death before it is removed.
@export_range(0.0, 10.0, 0.1, "suffix:s") var corpse_time: float = 1.5

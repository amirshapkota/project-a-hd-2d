class_name DodgeData
extends Resource
## How a character dodges: distance, speed, invincibility and recovery.

enum IdleDirection {
	FORWARD,  ## With no stick input, dodge the way the character faces (a roll).
	BACKWARD,  ## With no stick input, step away from where the character faces.
}

@export var animation: StringName = &"dodge"
## Starting speed. The dodge eases out to a stop, covering about 2/3 x speed x duration.
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var speed: float = 10.0
@export_range(0.05, 2.0, 0.01, "suffix:s") var duration: float = 0.3
## Invincibility from the start of the dodge. 0 = none.
@export_range(0.0, 2.0, 0.01, "suffix:s") var invincibility: float = 0.0
## Time after a dodge before the next one.
@export_range(0.0, 3.0, 0.01, "suffix:s") var cooldown: float = 0.3
@export var idle_direction: IdleDirection = IdleDirection.FORWARD
## Whether a dodge can cut short the recovery at the end of an attack.
@export var cancels_attack_recovery: bool = true

class_name TouchControls
extends CanvasLayer
## On-screen joystick and buttons for phones and tablets. They press the same
## Input Map actions as the keyboard and gamepad, so gameplay code never needs
## to know which one is in use. Shown automatically on touch devices only.
##
## Sizes are in canvas units, so they scale with the window through the
## project's stretch settings (Project Settings > Display > Window > Stretch).
## The SafeArea child keeps everything clear of notches.

## Show the controls on PC too. In debug builds, the debug_toggle_touch_controls
## action (F2) flips this while the game runs.
@export var show_on_desktop: bool = false:
	set(value):
		show_on_desktop = value
		_update_visibility()

@onready var _joystick: VirtualJoystick = $SafeArea/VirtualJoystick


func _ready() -> void:
	_update_visibility()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event.is_action_pressed(&"debug_toggle_touch_controls"):
		show_on_desktop = not show_on_desktop


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_joystick()


## True on phones and tablets, including a phone's browser.
static func is_touch_device() -> bool:
	if OS.has_feature("mobile"):
		return true
	if OS.has_feature("web"):
		return DisplayServer.is_touchscreen_available()
	return false


func _update_visibility() -> void:
	if not is_node_ready():
		return
	visible = is_touch_device() or show_on_desktop
	if not visible:
		_release_joystick()


## The built-in joystick keeps its actions held if it is hidden mid-drag, which
## would leave the player walking. The TouchButtons release themselves.
func _release_joystick() -> void:
	for action: StringName in [_joystick.action_left, _joystick.action_right, _joystick.action_up, _joystick.action_down]:
		Input.action_release(action)

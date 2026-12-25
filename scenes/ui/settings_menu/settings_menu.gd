class_name SettingsMenu
extends CanvasLayer
## Pause-and-settings overlay: screen shake strength and hit-stop. Opens with
## the "pause" action (Esc / gamepad Start) or the on-screen Settings button,
## pauses the game while open, and saves when closed.

@onready var _open_button: Button = $SafeArea/OpenButton
@onready var _dim: Control = $Dim
@onready var _shake_slider: HSlider = $Dim/Panel/Margin/Rows/ShakeRow/Slider
@onready var _shake_value: Label = $Dim/Panel/Margin/Rows/ShakeRow/Value
@onready var _hit_stop_check: CheckBox = $Dim/Panel/Margin/Rows/HitStop
@onready var _close_button: Button = $Dim/Panel/Margin/Rows/Close


func _ready() -> void:
	# Keeps working while the rest of the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim.hide()
	_shake_slider.value = Settings.screen_shake * 100.0
	_hit_stop_check.button_pressed = Settings.hit_stop
	_update_shake_label()
	_open_button.pressed.connect(open)
	_close_button.pressed.connect(close)
	_shake_slider.value_changed.connect(_on_shake_changed)
	_hit_stop_check.toggled.connect(func(on: bool) -> void: Settings.hit_stop = on)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if _dim.visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	_dim.show()
	_open_button.hide()
	get_tree().paused = true
	_shake_slider.grab_focus()  # So a gamepad can adjust it straight away.


func close() -> void:
	_dim.hide()
	_open_button.show()
	get_tree().paused = false
	Settings.save()


func _on_shake_changed(value: float) -> void:
	Settings.screen_shake = value / 100.0
	_update_shake_label()


func _update_shake_label() -> void:
	_shake_value.text = "%d%%" % roundi(_shake_slider.value)

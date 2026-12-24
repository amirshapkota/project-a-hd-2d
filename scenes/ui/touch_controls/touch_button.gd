@tool
class_name TouchButton
extends Control
## Round on-screen button that holds an Input Map action down while touched.
## Several can be pressed at once, alongside the joystick.

@export var action: StringName = &"attack"
@export var label: String = "A":
	set(value):
		label = value
		queue_redraw()
## Button size. The control resizes itself to fit.
@export_range(16.0, 200.0, 1.0) var radius: float = 50.0:
	set(value):
		radius = value
		custom_minimum_size = Vector2(radius, radius) * 2.0
		size = custom_minimum_size
		queue_redraw()
@export var color: Color = Color(1, 1, 1, 0.18)
@export var pressed_color: Color = Color(1, 1, 1, 0.45)
@export var outline_color: Color = Color(1, 1, 1, 0.4)
@export var label_color: Color = Color(1, 1, 1, 0.9)

var _touch_index: int = -1  # Which finger holds the button; -1 when none.


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed and _touch_index == -1 and _is_inside(touch.position):
		_touch_index = touch.index
		Input.action_press(action)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif not touch.pressed and touch.index == _touch_index:
		_release()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	draw_circle(c, radius, pressed_color if _touch_index != -1 else color, true, -1.0, true)
	draw_arc(c, radius, 0.0, TAU, 48, outline_color, 3.0, true)

	var font: Font = get_theme_default_font()
	var font_size: int = int(radius * 0.45)
	var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: float = c.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(c.x - text_size.x * 0.5, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, label_color)


## Slightly bigger than the drawn circle, so near-misses with a thumb still count.
func _is_inside(point: Vector2) -> bool:
	return point.distance_to(global_position + size * 0.5) <= radius * 1.15


func _release() -> void:
	if _touch_index != -1:
		_touch_index = -1
		Input.action_release(action)
		queue_redraw()

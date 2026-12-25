class_name SafeArea
extends Control
## A full-screen Control that shrinks itself to stay clear of notches, rounded
## corners and the home indicator. Put HUD and touch controls inside it and
## anchor them to its edges.

## Extra space kept clear inside the screen edges, on top of the device's safe area.
@export_range(0.0, 200.0, 1.0) var edge_padding: float = 24.0:
	set(value):
		edge_padding = value
		_update()


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_update)
	_update()


func _update() -> void:
	if not is_node_ready():
		return
	var insets: Rect2 = Rect2()  # Left/top in position, right/bottom in size.
	if OS.has_feature("mobile"):
		# The safe area is in screen pixels; Controls work in canvas units.
		var screen: Vector2 = Vector2(DisplayServer.screen_get_size())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var to_canvas: Vector2 = get_viewport().get_visible_rect().size / Vector2(DisplayServer.window_get_size())
		insets.position = safe.position * to_canvas
		insets.size = (screen - safe.end) * to_canvas
	# On the web, Safari already keeps the page out of the notch in landscape,
	# so only the padding applies there.
	offset_left = insets.position.x + edge_padding
	offset_top = insets.position.y + edge_padding
	offset_right = -(insets.size.x + edge_padding)
	offset_bottom = -(insets.size.y + edge_padding)

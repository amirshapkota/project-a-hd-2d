shader_type canvas_item;
// Darkens the screen edges. It only blends a colour over the image and never
// reads the screen texture, so it costs almost nothing on mobile.

// How dark the corners get: 0 = no vignette, 1 = fully `color`.
uniform float strength : hint_range(0.0, 1.0) = 0.45;
// Where darkening starts, from the centre (0) to the corners (1).
uniform float inner_radius : hint_range(0.0, 1.0) = 0.45;
uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	// 0 at the centre of the screen, 1 at the corners.
	float d = length(UV - 0.5) * 1.41421356;
	COLOR = vec4(color.rgb, smoothstep(inner_radius, 1.0, d) * strength);
}

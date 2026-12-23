shader_type canvas_item;
// Fades a picture out toward its edges, so it blends into the panel behind it.

// The control's size in pixels. UV can't be used: a "covered" texture is cropped.
uniform vec2 rect_size = vec2(100.0, 100.0);
// How far each fade reaches, in pixels: left, top, right, bottom.
uniform vec4 fade = vec4(20.0);
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	COLOR.a *= smoothstep(0.0, fade.x, spot.x) * smoothstep(0.0, fade.y, spot.y);
	COLOR.a *= smoothstep(0.0, fade.z, rect_size.x - spot.x);
	COLOR.a *= smoothstep(0.0, fade.w, rect_size.y - spot.y);
}

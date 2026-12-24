shader_type canvas_item;
render_mode unshaded;
// One card turning in perspective over the whole window. Its face is whatever the screen shows
// underneath, so the live room itself turns over. Its back is a texture.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D card_back : source_color, repeat_disable, filter_linear;
uniform vec2 area = vec2(1280.0, 720.0);
uniform vec2 center = vec2(640.0, 360.0);
uniform vec2 half_size = vec2(200.0, 332.0);
// Turn around the upright axis and tilt in the plane, in radians.
uniform float turn = 0.0;
uniform float tilt = 0.0;
uniform bool show_face = false;
// How dark the table under the card is. 1 hides it.
uniform float dim = 0.0;
uniform vec4 dark : source_color = vec4(0.04, 0.02, 0.015, 1.0);
uniform vec4 gold : source_color = vec4(0.94, 0.78, 0.47, 1.0);

const float EYE = 1900.0;
const float RIM = 8.0;

void fragment() {
	vec2 p = UV * area - center;
	float c = cos(tilt);
	float s = sin(tilt);
	p = vec2(c * p.x + s * p.y, c * p.y - s * p.x);
	float away = EYE * cos(turn) - p.x * sin(turn);
	vec2 on_card = vec2(1e6);
	if (away > 1.0) {
		on_card.x = p.x * EYE / away;
		on_card.y = p.y * (EYE + on_card.x * sin(turn)) / EYE;
	}
	vec2 past = abs(on_card) - half_size;
	float outside = max(past.x, past.y);
	COLOR = vec4(dark.rgb, dim);
	if (outside < 0.0) {
		vec2 spot = on_card / (2.0 * half_size) + 0.5;
		vec3 paint = show_face ? texture(screen, spot).rgb : texture(card_back, spot).rgb;
		COLOR = vec4(paint * mix(0.45, 1.0, cos(turn)), 1.0);
	} else if (outside < RIM) {
		COLOR = vec4(gold.rgb * mix(0.6, 1.0, cos(turn)), 1.0);
	} else if (outside < 60.0) {
		float shade = 0.5 * (1.0 - smoothstep(RIM, 60.0, outside));
		COLOR.a = max(dim, shade);
	}
}

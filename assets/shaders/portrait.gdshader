shader_type canvas_item;
// Card portrait: element-colored radial glow, a fine diagonal hatch, and a moving foil
// shine for Epic and Legendary troops (foil = 0 turns it off).

uniform vec4 base_color : source_color = vec4(1.0, 0.4, 0.2, 1.0);
uniform vec4 deep_color : source_color = vec4(0.05, 0.05, 0.1, 1.0);
uniform float foil = 0.0;
uniform float seed = 0.0;
uniform float aspect = 1.4;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.45)) * vec2(aspect, 1.0);
	float r = length(p);
	vec3 col = mix(base_color.rgb * 0.9, deep_color.rgb, smoothstep(0.0, 0.85, r));
	float hatch = step(0.5, fract((UV.x * aspect + UV.y) * 18.0));
	col *= 0.93 + 0.07 * hatch;
	float rings = sin(r * 40.0 - seed * 6.0) * 0.5 + 0.5;
	col += base_color.rgb * rings * 0.04 * (1.0 - r);
	float band = fract(TIME * 0.18 + seed * 0.37);
	float d = abs((UV.x + UV.y * 0.6) * 0.62 - (band * 2.2 - 0.6));
	float shine = smoothstep(0.12, 0.0, d);
	vec3 rainbow = 0.5 + 0.5 * cos(6.2832 * (UV.x + UV.y + vec3(0.0, 0.33, 0.67)));
	col += mix(vec3(1.0), rainbow, 0.5) * shine * 0.35 * foil;
	COLOR = vec4(col, 1.0);
}

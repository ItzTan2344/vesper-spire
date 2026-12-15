shader_type canvas_item;
// Card portrait: element-colored radial glow, a fine diagonal hatch, and a moving foil
// shine for Epic and Legendary troops (foil = 0 turns it off).

uniform vec4 base_color : source_color = vec4(1.0, 0.4, 0.2, 1.0);
uniform vec4 deep_color : source_color = vec4(0.05, 0.05, 0.1, 1.0);
uniform float foil = 0.0;
uniform float seed = 0.0;
uniform float aspect = 1.4;
uniform bool illustrated = false;
uniform float sweep = 0.0;
varying vec4 modulation;

void vertex() {
	modulation = COLOR;
}

vec3 monogram(vec2 uv) {
	vec2 p = (uv - vec2(0.5, 0.45)) * vec2(aspect, 1.0);
	float r = length(p);
	vec3 col = mix(base_color.rgb * 0.9, deep_color.rgb, smoothstep(0.0, 0.85, r));
	float hatch = step(0.5, fract((uv.x * aspect + uv.y) * 18.0));
	col *= 0.93 + 0.07 * hatch;
	float rings = sin(r * 40.0 - seed * 6.0) * 0.5 + 0.5;
	col += base_color.rgb * rings * 0.04 * (1.0 - r);
	float band = fract(TIME * 0.18 + seed * 0.37);
	float d = abs((uv.x + uv.y * 0.6) * 0.62 - (band * 2.2 - 0.6));
	float shine = 1.0 - smoothstep(0.0, 0.12, d);
	vec3 rainbow = 0.5 + 0.5 * cos(6.2832 * (uv.x + uv.y + vec3(0.0, 0.33, 0.67)));
	col += mix(vec3(1.0), rainbow, 0.5) * shine * 0.35 * foil;
	return col;
}

void fragment() {
	if (illustrated) {
		// Average four quadrants when the illustration is reduced to a small card.
		vec2 offset = fwidth(UV) * 0.25;
		vec4 art = (texture(TEXTURE, UV + offset) + texture(TEXTURE, UV - offset)
				+ texture(TEXTURE, UV + vec2(offset.x, -offset.y))
				+ texture(TEXTURE, UV + vec2(-offset.x, offset.y))) * 0.25;
		float light = dot(art.rgb, vec3(0.299, 0.587, 0.114));
		vec3 pigment = mix(vec3(light), art.rgb, 1.18);
		pigment *= 1.22 - 0.32 * smoothstep(0.25, 0.72, length(UV - 0.5));
		float x = UV.x + UV.y * 0.46;
		float band = 1.0 - smoothstep(0.0, 0.17, abs(x - mix(-0.2, 1.7, sweep)));
		vec3 prism = 0.7 + 0.3 * cos(6.2832 * (x + vec3(0.0, 0.33, 0.67)));
		pigment += foil * band * prism * (0.12 + light * 0.35);
		COLOR = vec4(pigment, art.a) * modulation;
	} else {
		COLOR = vec4(monogram(UV), 1.0) * modulation;
	}
}

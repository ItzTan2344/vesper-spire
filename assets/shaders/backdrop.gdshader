shader_type canvas_item;
// Moonlit backdrop: vertical gradient, drifting fog, faint stars, an optional perspective
// floor (battle arena) and a vignette. Cheap enough for GL Compatibility.

uniform vec4 top_color : source_color = vec4(0.07, 0.08, 0.16, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.03, 0.035, 0.07, 1.0);
uniform vec4 glow_color : source_color = vec4(0.36, 0.28, 0.62, 1.0);
uniform vec2 glow_center = vec2(0.5, 0.15);
uniform float glow_strength = 0.35;
uniform float fog_strength = 0.18;
uniform float star_strength = 0.6;
uniform float floor_amount = 0.0;
uniform sampler2D city : source_color, filter_linear, repeat_disable;
uniform float horizon = 0.42;
uniform vec4 floor_color : source_color = vec4(0.09, 0.08, 0.14, 1.0);
uniform vec2 aspect = vec2(1.7778, 1.0);
// Chapter skyline on the horizon: a far and a near silhouette. Height 0 hides it.
uniform vec4 ridge_color : source_color = vec4(0.05, 0.05, 0.1, 1.0);
uniform float ridge_height = 0.0;
uniform float ridge_sharpness = 0.5;
uniform float ridge_scale = 6.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		value += noise(p) * amp;
		p *= 2.03;
		amp *= 0.5;
	}
	return value;
}

// Skyline height at x in [0, 1]: smooth fbm hills blended toward spiky ridged noise.
float ridge(float x, float seed) {
	float hills = fbm(vec2(x * ridge_scale, seed));
	float spikes = 1.0 - abs(2.0 * noise(vec2(x * ridge_scale * 1.7, seed + 5.0)) - 1.0);
	return mix(hills, pow(spikes, 3.0), ridge_sharpness);
}

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(top_color.rgb, bottom_color.rgb, uv.y);
	vec2 a = uv * aspect;
	float glow = 1.0 - smoothstep(0.0, 0.9, distance(a, glow_center * aspect));
	col += glow_color.rgb * glow * glow * glow_strength;

	float t = TIME * 0.02;
	float fog = fbm(a * 2.2 + vec2(t, t * 0.4)) * fbm(a * 1.3 - vec2(t * 0.7, 0.0));
	col += glow_color.rgb * fog * fog_strength;

	vec2 grid = a * 60.0;
	vec2 cell = floor(grid);
	vec2 spot = vec2(hash(cell + 7.0), hash(cell + 13.0)) * 0.6 + 0.2;
	float star = step(0.985, hash(cell)) * smoothstep(0.09, 0.0, distance(fract(grid), spot));
	float twinkle = 0.5 + 0.5 * sin(TIME * 1.5 + hash(cell + 3.0) * 30.0);
	col += vec3(star * twinkle * star_strength * (1.0 - uv.y) * (1.0 - floor_amount));

	if (ridge_height > 0.0 && uv.y < horizon) {
		float far_top = horizon - ridge_height * (0.35 + 0.65 * ridge(uv.x + 0.37, 11.0));
		float near_top = horizon - ridge_height * 0.6 * (0.25 + 0.75 * ridge(uv.x, 3.0));
		vec3 sky = col;
		vec3 far_col = mix(ridge_color.rgb, col, 0.45) + glow_color.rgb * 0.04;
		col = mix(col, far_col, smoothstep(far_top - 0.002, far_top + 0.002, uv.y));
		col = mix(col, ridge_color.rgb, smoothstep(near_top - 0.002, near_top + 0.002, uv.y));
		if (floor_amount == 0.0) {
			col = mix(col, sky, smoothstep(horizon - 0.045, horizon, uv.y));
		}
	}

	if (floor_amount > 0.0 && uv.y <= horizon) {
		// Frame the tower between the front cards, preserving the moon's aspect.
		vec2 p = vec2((uv.x - 0.5) * aspect.x, uv.y - horizon);
		vec2 city_uv = vec2(0.5, 1.0) + p * 720.0 / vec2(textureSize(city, 0));
		vec4 skyline = texture(city, city_uv);
		vec3 tint = glow_color.rgb / max(0.1, max(glow_color.r, max(glow_color.g, glow_color.b)));
		vec3 stone = skyline.rgb * mix(tint, vec3(1.0), smoothstep(0.3, 0.95, skyline.r));
		float veil = smoothstep(horizon - 0.045, horizon, uv.y);
		col = mix(col, stone, skyline.a * smoothstep(0.07, 0.2, uv.y));
		col = mix(col, floor_color.rgb + glow_color.rgb * 0.35, veil);
	}

	if (floor_amount > 0.0 && uv.y > horizon) {
		float depth = (uv.y - horizon) / (1.0 - horizon);
		vec3 ground = mix(floor_color.rgb * 0.6, floor_color.rgb * 1.4, depth);
		// Concentric paving stones and warm metal inlay on the dais.
		vec2 p = vec2((uv.x - 0.5) * aspect.x, (depth - 0.49) * 1.72);
		float r = length(p);
		float angle = atan(p.y, p.x + 0.00001);
		float joint = abs(sin(angle * 12.0 + floor(r * 5.0) * 1.57)) * r;
		ground *= 0.72 + 0.28 * smoothstep(0.0, 0.05, joint);
		ground += glow_color.rgb * (0.16 * (1.0 - smoothstep(0.0, 1.1, r)) + 0.10 * fog);
		float seam = abs(fract(r * 5.0 + 0.5) - 0.5);
		ground *= 0.7 + 0.3 * smoothstep(0.0, 0.025, seam);
		float rim = min(abs(r - 0.59), abs(r - 0.63));
		float ticks = smoothstep(0.87, 0.99, cos(angle * 96.0))
			* (1.0 - smoothstep(0.012, 0.015, abs(r - 0.61)));
		vec3 brass = vec3(0.24, 0.19, 0.11);
		ground += brass * (1.0 - smoothstep(0.0, 0.004, rim) + ticks * 0.6);
		// A compass rose in the gap between the two front slots.
		vec2 q = abs(p);
		float point = max(q.x, q.y) + 4.0 * min(q.x, q.y);
		float rose = 1.0 - smoothstep(0.109, 0.12, point);
		float dial = min(abs(r - 0.071), abs(r - 0.083));
		ground += brass * (rose + 0.7 * (1.0 - smoothstep(0.0, 0.006, dial)));
		float edge = smoothstep(0.0, 0.04, uv.y - horizon);
		col = mix(floor_color.rgb, ground, edge * floor_amount);
		col += glow_color.rgb * (1.0 - smoothstep(0.0, 0.07, uv.y - horizon)) * 0.35 * floor_amount;
	}

	vec2 v = uv - 0.5;
	col *= 1.0 - dot(v, v) * 1.1;
	COLOR = vec4(col, 1.0);
}

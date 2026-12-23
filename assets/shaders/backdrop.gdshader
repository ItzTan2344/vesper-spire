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
uniform float brightness = 1.0;
uniform float floor_amount = 0.0;
uniform sampler2D city : source_color, filter_linear, repeat_disable;
uniform float horizon = 0.42;
uniform vec4 floor_color : source_color = vec4(0.09, 0.08, 0.14, 1.0);
// 0 stone dais, 1 pier deck, 2 moor stone circle, 3 shattered star-glass.
uniform int floor_style = 0;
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

const vec3 BRASS = vec3(0.24, 0.19, 0.11);

float line(float dist, float width) {
	return 1.0 - smoothstep(width * 0.4, width, dist);
}

// Distance shape of a four-point star, 0 at the center.
float rose_shape(vec2 p) {
	vec2 q = abs(p);
	return max(q.x, q.y) + 4.0 * min(q.x, q.y);
}

// Concentric paving stones, warm metal inlay and a compass rose between the front slots.
vec3 dais(vec3 ground, vec2 p) {
	float r = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	float joint = abs(sin(angle * 12.0 + floor(r * 5.0) * 1.57)) * r;
	ground *= 0.72 + 0.28 * smoothstep(0.0, 0.05, joint);
	float seam = abs(fract(r * 5.0 + 0.5) - 0.5);
	ground *= 0.7 + 0.3 * smoothstep(0.0, 0.025, seam);
	float rim = min(abs(r - 0.59), abs(r - 0.63));
	float ticks = smoothstep(0.87, 0.99, cos(angle * 96.0))
		* (1.0 - smoothstep(0.012, 0.015, abs(r - 0.61)));
	ground += BRASS * (1.0 - smoothstep(0.0, 0.004, rim) + ticks * 0.6);
	float rose = 1.0 - smoothstep(0.109, 0.12, rose_shape(p));
	float dial = min(abs(r - 0.071), abs(r - 0.083));
	return ground + BRASS * (rose + 0.7 * (1.0 - smoothstep(0.0, 0.006, dial)));
}

// Wet planks running out to sea, moonlight down the middle and a coiled mooring rope.
vec3 pier(vec3 ground, vec2 p, float depth) {
	float near = depth + 0.45;
	float across = p.x / near * 7.0 + 0.5;
	float plank = floor(across);
	float u = fract(across);
	float along = 3.2 / near + hash(vec2(plank, 4.0)) * 2.0;
	float board = floor(along);
	float grain = noise(vec2(across * 16.0, along * 1.5 + plank * 9.0));
	ground *= 0.95 + 0.6 * hash(vec2(plank, board)) + 0.4 * (grain - 0.5);
	float gap = min(u, 1.0 - u);
	float butt = min(fract(along), 1.0 - fract(along));
	ground *= 0.35 + 0.65 * smoothstep(0.012, 0.035, gap) * smoothstep(0.006, 0.02, butt);
	vec2 nail = vec2(min(abs(u - 0.18), abs(u - 0.82)) * near / 7.0, (butt - 0.06) * near * near / 5.5);
	ground += BRASS * 0.9 * line(length(nail), 0.005);
	float sheen = (1.0 - smoothstep(0.0, 0.34, abs(p.x))) * (1.0 - smoothstep(0.0, 0.9, depth));
	ground += vec3(0.30, 0.27, 0.20) * sheen * smoothstep(0.35, 0.75, grain) * 0.55;
	float r = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	float coil = 1.0 - smoothstep(0.009, 0.012, abs(r - 0.61));
	float twist = 0.55 + 0.45 * sin(angle * 150.0 + (r - 0.61) * 260.0);
	ground = mix(ground, BRASS * (0.45 + 0.75 * twist), coil * 0.85);
	return ground;
}

// Wind-combed turf with a trodden ring of flat stones.
vec3 moor(vec3 ground, vec2 p) {
	float r = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	float patches = fbm(p * 4.0 + 3.0);
	float blades = noise(vec2(p.x * 38.0 - p.y * 22.0, p.y * 90.0));
	ground *= 0.65 + 0.7 * patches + 0.45 * blades;
	float path = 1.0 - smoothstep(0.045, 0.10, abs(r - 0.61) + (patches - 0.5) * 0.06);
	float heart = 1.0 - smoothstep(0.10, 0.20, r + (patches - 0.5) * 0.12);
	ground = mix(ground, vec3(0.15, 0.115, 0.07) * (0.7 + 0.6 * blades), max(path, heart) * 0.75);
	// One flat stone per angular cell, each with its own size and shade.
	float turn = (angle / TAU + 0.5) * 44.0;
	float id = floor(turn);
	float size = 0.7 + 0.3 * hash(vec2(id, 2.0));
	vec2 q = vec2((fract(turn) - 0.5) / (0.43 * size), (r - 0.61) / (0.032 * size));
	float slab = pow(abs(q.x), 3.0) + pow(abs(q.y), 3.0);
	vec3 stone = mix(floor_color.rgb, vec3(0.24, 0.23, 0.20), 0.75) * (0.75 + 0.5 * hash(vec2(id, 8.0)));
	stone *= 0.85 + 0.35 * noise(p * 60.0) - 0.15 * q.y * sign(p.y);
	ground = mix(ground, ground * 0.45, 1.0 - smoothstep(1.0, 1.9, slab));
	ground = mix(ground, stone, 1.0 - smoothstep(0.75, 1.0, slab));
	ground += BRASS * 0.8 * (1.0 - smoothstep(0.085, 0.095, rose_shape(p)));
	// Pale moorland flowers, kept off the path.
	vec2 cell = floor(p * vec2(26.0, 30.0));
	vec2 spot = vec2(hash(cell + 21.0), hash(cell + 34.0)) * 0.6 + 0.2;
	float flower = step(0.93, hash(cell + 5.0)) * line(distance(fract(p * vec2(26.0, 30.0)), spot), 0.11);
	return ground + vec3(0.42, 0.38, 0.24) * flower * (1.0 - max(path, heart));
}

// Dark glass broken by the fallen star: glowing cracks, cold facets and orbit inlays.
vec3 star_glass(vec3 ground, vec2 p) {
	float r = length(p);
	vec2 g = p * 5.0;
	vec2 base = floor(g);
	float first = 8.0;
	float second = 8.0;
	vec2 shard = base;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = base + vec2(float(x), float(y));
			float d = distance(g, cell + 0.1 + 0.8 * vec2(hash(cell), hash(cell + 19.0)));
			if (d < first) {
				second = first;
				first = d;
				shard = cell;
			} else if (d < second) {
				second = d;
			}
		}
	}
	float crack = second - first;
	float tilt = hash(shard + 3.0);
	ground *= 0.6 + 0.85 * tilt;
	ground += glow_color.rgb * 0.10 * tilt * smoothstep(0.3, 1.0, fract((p.x + p.y * (tilt - 0.5)) * 2.5 + tilt));
	float heat = 1.0 - smoothstep(0.1, 0.95, r);
	ground += glow_color.rgb * heat * (0.75 * line(crack, 0.045) + 0.16 * (1.0 - smoothstep(0.0, 0.3, crack)));
	ground *= 0.55 + 0.45 * max(heat, smoothstep(0.0, 0.05, crack));
	// Stars caught under the glass.
	vec2 sky = p * 24.0;
	vec2 spot = vec2(hash(floor(sky) + 7.0), hash(floor(sky) + 13.0)) * 0.6 + 0.2;
	float spark = step(0.9, hash(floor(sky) + 1.0)) * line(distance(fract(sky), spot), 0.09);
	ground += vec3(0.45, 0.42, 0.6) * spark;
	// Two tilted orbits, each with a planet, around the star.
	vec2 a = mat2(vec2(0.966, 0.259), vec2(-0.259, 0.966)) * p;
	vec2 b = mat2(vec2(0.940, -0.342), vec2(0.342, 0.940)) * p;
	float orbits = line(abs(length(a * vec2(1.0, 1.25)) - 0.62), 0.006)
		+ line(abs(length(b * vec2(1.0, 1.45)) - 0.47), 0.005);
	float planets = line(distance(a, vec2(0.0, -0.496)), 0.022) + line(distance(b, vec2(0.0, 0.324)), 0.017);
	ground += BRASS * (orbits + planets * 1.8);
	float core = 1.0 - smoothstep(0.02, 0.14, rose_shape(p));
	return ground + vec3(0.62, 0.55, 0.8) * core * 0.6;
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
		vec2 p = vec2((uv.x - 0.5) * aspect.x, (depth - 0.49) * 1.72);
		vec3 ground = mix(floor_color.rgb * 0.6, floor_color.rgb * 1.4, depth);
		if (floor_style == 1) {
			ground = pier(ground, p, depth);
		} else if (floor_style == 2) {
			ground = moor(ground, p);
		} else if (floor_style == 3) {
			ground = star_glass(ground, p);
		} else {
			ground = dais(ground, p);
		}
		ground += glow_color.rgb * (0.16 * (1.0 - smoothstep(0.0, 1.1, length(p))) + 0.10 * fog);
		float edge = smoothstep(0.0, 0.04, uv.y - horizon);
		col = mix(floor_color.rgb, ground, edge * floor_amount);
		col += glow_color.rgb * (1.0 - smoothstep(0.0, 0.07, uv.y - horizon)) * 0.35 * floor_amount;
	}

	vec2 v = uv - 0.5;
	col *= 1.0 - dot(v, v) * 1.1;
	COLOR = vec4(col, 1.0);
	COLOR.rgb *= brightness;
}

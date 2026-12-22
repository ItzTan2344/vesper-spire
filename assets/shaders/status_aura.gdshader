shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Lasting status effects painted on and around a battle card. Each weight is 0 (off) to 1.
// Everything stays near the card's rim so the art, stats and HP remain readable.

uniform vec2 card = vec2(150.0, 206.0);
uniform float margin = 48.0;
uniform float time = 0.0;
uniform float seed = 0.0;
uniform float burn = 0.0;
uniform float armor = 0.0;
uniform float cracks = 0.0;
uniform float frost = 0.0;

vec2 hash2(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030) + seed);
	p += dot(p, p.yx + 33.33);
	return fract((p.xx + p.yx) * p.yy + vec2(0.0, p.x * 7.13));
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash2(i).x, hash2(i + vec2(1.0, 0.0)).x, f.x),
		mix(hash2(i + vec2(0.0, 1.0)).x, hash2(i + vec2(1.0, 1.0)).x, f.x),
		f.y
	);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 2.9) * 0.15;
}

// xy = the nearest cell's id, z = distance to that cell's border.
vec3 voronoi(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 near_offset;
	vec2 near_dir;
	float best = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 dir = o + hash2(cell + o) - f;
			float d = dot(dir, dir);
			if (d < best) {
				best = d;
				near_dir = dir;
				near_offset = o;
			}
		}
	}
	float border = 8.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 o = near_offset + vec2(float(x), float(y));
			vec2 dir = o + hash2(cell + o) - f;
			vec2 between = dir - near_dir;
			if (dot(between, between) > 0.0001) {
				border = min(border, dot(0.5 * (near_dir + dir), normalize(between)));
			}
		}
	}
	return vec3(cell + near_offset, border);
}

// Adds a layer over what is already there. `glow` 1 = pure light, 0 = opaque paint.
void layer(inout vec4 base, vec3 color, float alpha, float glow) {
	alpha = clamp(alpha, 0.0, 1.0);
	float cover = alpha * (1.0 - glow);
	base = vec4(base.rgb * (1.0 - cover) + color * alpha, base.a * (1.0 - cover) + cover);
}

void fragment() {
	vec2 p = UV * (card + 2.0 * margin) - margin;
	vec2 corner = abs(p - card * 0.5) - card * 0.5 + 8.0;
	// Signed distance to the card's rounded edge: negative inside.
	float edge = length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0) - 8.0;
	vec4 result = vec4(0.0);
	// 0 over the HP bar, which no effect may cover.
	vec2 bar = abs(p - vec2(card.x * 0.5, card.y - 15.0)) - vec2(card.x * 0.5 - 11.0, 9.0);
	float off_bar = smoothstep(-1.0, 1.0, max(bar.x, bar.y));

	if (frost > 0.0) {
		// Hoarfrost climbs the lower rim and hangs off the bottom edge as icicles.
		vec3 facet = voronoi(p / 11.0);
		float climb = smoothstep(card.y * 0.45, card.y, p.y);
		float reach = (6.0 + 15.0 * climb) * (0.55 + noise(p * 0.09)) * step(0.01, climb);
		float ice = smoothstep(0.0, 5.0, reach * frost + edge) * step(edge, 0.0);
		ice *= off_bar;
		float shade = hash2(facet.xy).x;
		layer(result, mix(vec3(0.25, 0.55, 0.72), vec3(0.8, 0.97, 1.0), shade), ice * 0.8 * climb, 0.0);
		layer(result, vec3(0.9, 1.0, 1.0), ice * climb * (1.0 - smoothstep(0.0, 0.09, facet.z)) * 0.7, 0.3);
		float column = floor(p.x / 9.0);
		float across = abs(fract(p.x / 9.0) - 0.5) * 2.0;
		float drop = (5.0 + 17.0 * hash2(vec2(column, 3.0)).x) * frost * (1.0 - across);
		float below = p.y - card.y;
		float icicle = step(-1.0, below) * smoothstep(0.0, 1.5, drop - below);
		icicle *= step(4.0, p.x) * step(p.x, card.x - 4.0);
		layer(result, mix(vec3(0.85, 0.98, 1.0), vec3(0.35, 0.68, 0.85), across), icicle * 0.9, 0.0);
	}

	if (cracks > 0.0) {
		// The frame splinters: chips are missing at the rim and fractures run inward.
		vec3 shard = voronoi(p / 21.0 + 4.0);
		float inside = smoothstep(0.0, -1.0, edge);
		float depth = 1.0 - smoothstep(8.0, 34.0 * cracks, -edge + noise(p * 0.06) * 16.0);
		float chip = step(0.6, hash2(shard.xy + 9.0).x) * smoothstep(-9.0, -7.0, edge);
		layer(result, vec3(0.03, 0.025, 0.06), chip * inside * off_bar * cracks * 0.92, 0.0);
		float width = shard.z * 21.0;
		float pulse = 0.75 + 0.25 * sin(time * 2.6);
		layer(result, vec3(0.02, 0.01, 0.04), (1.0 - smoothstep(1.2, 2.6, width)) * depth * inside * off_bar * 0.85, 0.0);
		layer(result, vec3(1.0, 0.42, 0.45), (1.0 - smoothstep(0.3, 1.3, width)) * depth * inside * off_bar * pulse, 0.4);
	}

	if (armor > 0.0) {
		// Riveted steel clamps onto the corners and sides. Plates slide in from outside.
		vec2 q = card * 0.5 - abs(p - card * 0.5) + (1.0 - armor) * 14.0;
		float lo = min(q.x, q.y);
		float hi = max(q.x, q.y);
		float along = abs(p.y - card.y * 0.5);
		float plate = max(max(-8.0 - lo, lo - 4.0), hi + lo * 0.6 - 46.0);
		plate = min(plate, max(-8.0 - lo, (q.x + q.y - 12.0) * 0.7));
		plate = max(plate, (-9.0 - q.x - q.y) * 0.7);
		plate = min(plate, max(max(-7.0 - q.x, q.x - 4.0), along + q.x * 0.6 - 15.0));
		float show = armor * off_bar;
		layer(result, vec3(0.01, 0.015, 0.04), (1.0 - smoothstep(0.0, 5.0, plate)) * show * 0.7, 0.0);
		float solid = 1.0 - smoothstep(-0.7, 0.3, plate);
		float brushed = noise(vec2(p.x * 0.12 + p.y * 0.5, p.y * 0.9 - p.x * 0.3));
		vec3 steel = mix(vec3(0.27, 0.36, 0.52), vec3(0.5, 0.62, 0.8), brushed * 0.5 + 0.5 - p.y / card.y * 0.4);
		vec2 slope = vec2(dFdx(plate), dFdy(plate));
		float lit = dot(slope / max(length(slope), 0.001), vec2(-0.55, -0.83));
		steel = mix(steel, lit > 0.0 ? vec3(0.86, 0.94, 1.0) : vec3(0.12, 0.17, 0.29), smoothstep(-2.6, -1.4, plate) * 0.85);
		float sweep = abs(fract((p.x * 0.7 + p.y) / 380.0 - time * 0.3) - 0.5);
		steel += vec3(0.5, 0.6, 0.7) * pow(max(0.0, 1.0 - sweep * 9.0), 2.0);
		float rivet = min(length(q + 2.0), length(vec2(lo + 2.5, hi - 36.0)));
		rivet = min(rivet, length(vec2(q.x + 1.5, along - 8.0)));
		steel = mix(steel, vec3(0.1, 0.14, 0.24), 1.0 - smoothstep(2.0, 2.9, rivet));
		steel = mix(steel, vec3(0.88, 0.95, 1.0), 1.0 - smoothstep(1.0, 1.9, rivet));
		layer(result, steel, solid * show, 0.0);
	}

	if (burn > 0.0) {
		// Resting fire is low but still solid.
		float solid = min(burn * 1.6, 1.0);
		// The card's rim chars while real flame climbs its sides and stands off the top.
		vec2 flow = vec2(p.x * 0.055, p.y * 0.032 + time * 1.7);
		float warp = noise(flow * 0.7 + 11.0) - 0.5;
		float n = fbm(flow + vec2(warp * 1.3, 0.0));
		float char_edge = edge + (fbm(p * 0.09) - 0.35) * 13.0 + 6.0;
		float inside = smoothstep(1.0, -1.0, edge) * off_bar;
		layer(result, vec3(0.05, 0.015, 0.02), inside * smoothstep(-2.0, 3.0, char_edge) * solid * 0.8, 0.0);
		float ember = exp(-abs(char_edge + 1.0) * 0.8) * (0.6 + 0.4 * n);
		layer(result, vec3(1.0, 0.45, 0.12), inside * ember * burn, 0.7);
		float above = smoothstep(14.0, -6.0, p.y);
		float climb = smoothstep(card.y + 6.0, card.y * 0.25, p.y);
		float reach = mix(mix(7.0, 17.0, climb), 44.0, above) * burn;
		float heat = n * 1.75 - max(edge, 0.0) / reach - 0.22;
		heat *= smoothstep(-6.0, 1.0, edge) * off_bar;
		// Never let a tall flame meet the edge of the quad.
		heat *= smoothstep(-margin, -margin + 14.0, p.y);
		vec3 flame = mix(vec3(0.75, 0.08, 0.05), vec3(1.0, 0.42, 0.08), smoothstep(0.05, 0.4, heat));
		flame = mix(flame, vec3(1.0, 0.88, 0.45), smoothstep(0.4, 0.8, heat));
		layer(result, flame, smoothstep(0.02, 0.28, heat) * solid, 0.35);
	}
	COLOR = result;
}

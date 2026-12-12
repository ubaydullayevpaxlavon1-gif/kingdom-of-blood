shader_type canvas_item;
// One mine level in a single pass. map: R = tile type
// 0 void, 1 floor, 2 rail (horizontal), 3 rail (vertical), 4 face row 1, 5 face row 2, 6 rim rock.
uniform sampler2D map : filter_nearest;
uniform vec2 size = vec2(1024.0, 704.0);
uniform vec2 tiles = vec2(64.0, 44.0);
uniform int theme = 0; // 0 earth, 1 frost, 2 magma, 3 crystal

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
int at(vec2 t) {
	if (t.x < 0.0 || t.y < 0.0 || t.x >= tiles.x || t.y >= tiles.y) return 0;
	return int(texelFetch(map, ivec2(t), 0).r * 255.0 + 0.5);
}
vec3 floor_col() {
	if (theme == 1) return vec3(0.42, 0.50, 0.58);
	if (theme == 2) return vec3(0.30, 0.22, 0.20);
	if (theme == 3) return vec3(0.30, 0.26, 0.40);
	return vec3(0.42, 0.33, 0.24);
}
vec3 rock_col() {
	if (theme == 1) return vec3(0.45, 0.62, 0.78);
	if (theme == 2) return vec3(0.26, 0.20, 0.20);
	if (theme == 3) return vec3(0.40, 0.32, 0.55);
	return vec3(0.50, 0.40, 0.30);
}
vec3 rock(vec2 px, float d) {
	vec2 q = vec2(px.x / 9.0, d / 6.5);
	vec2 cell = floor(q);
	float f1 = 9.0; float f2 = 9.0; vec2 best = vec2(0.0); vec2 bo = vec2(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = cell + vec2(float(i), float(j));
		vec2 o = vec2(hash(g), hash(g + 5.3)) * 0.8 + 0.1;
		vec2 r = g + o - q;
		float dd = dot(r, r);
		if (dd < f1) { f2 = f1; f1 = dd; best = g; bo = r; } else if (dd < f2) { f2 = dd; }
	}
	vec3 c = rock_col() * (0.8 + 0.35 * hash(best));
	c *= 0.75 + 0.55 * clamp(0.55 + bo.y * 1.1 + bo.x * 0.5, 0.0, 1.0);
	float e = sqrt(f2) - sqrt(f1);
	if (e < 0.07) c *= 0.4; else if (e < 0.14) c *= 0.72;
	if (theme == 2 && e < 0.06) c = mix(c, vec3(1.0, 0.35, 0.08), 0.55 + 0.3 * sin(TIME * 2.0 + px.x * 0.15));
	if (theme == 3 && hash(best) > 0.86) c = mix(c, vec3(0.6, 0.9, 1.0), 0.45);
	return c;
}
void fragment() {
	vec2 px = floor(UV * size);
	vec2 t = floor(px / 16.0);
	vec2 l = mod(px, 16.0);
	int k = at(t);
	vec3 c = vec3(0.0);
	if (k == 1 || k == 2 || k == 3) {
		// packed earth with flagstones and pebbles
		vec3 f = floor_col();
		float n = vnoise(px * 0.12);
		c = f * (0.82 + 0.25 * n);
		vec2 fs = floor((px + vec2(hash(vec2(floor(px.y / 10.0), 1.0)) * 10.0, 0.0)) / vec2(12.0, 10.0));
		float fl = hash(fs);
		if (fl > 0.6) {
			vec2 fl2 = mod(px + vec2(hash(vec2(floor(px.y / 10.0), 1.0)) * 10.0, 0.0), vec2(12.0, 10.0));
			c *= (fl2.x < 1.0 || fl2.y < 1.0) ? 0.72 : 1.08;
		}
		if (hash(floor(px / 2.0)) > 0.975) c *= 1.35;
		if (hash(floor(px / 2.0) + 7.0) > 0.98) c *= 0.6;
		// rails: two steel lines on wooden sleepers
		if (k == 2) {
			if (mod(px.x, 6.0) < 2.0 && l.y > 3.0 && l.y < 13.0) c = vec3(0.36, 0.24, 0.14);
			if (l.y == 5.0 || l.y == 11.0) c = vec3(0.62, 0.62, 0.66);
			if (l.y == 6.0 || l.y == 12.0) c = vec3(0.25, 0.25, 0.3);
		} else if (k == 3) {
			if (mod(px.y, 6.0) < 2.0 && l.x > 3.0 && l.x < 13.0) c = vec3(0.36, 0.24, 0.14);
			if (l.x == 5.0 || l.x == 11.0) c = vec3(0.62, 0.62, 0.66);
			if (l.x == 6.0 || l.x == 12.0) c = vec3(0.25, 0.25, 0.3);
		}
		// soft shadow under walls
		int up = at(t + vec2(0.0, -1.0));
		if (up >= 4) c *= 0.55 + 0.45 * smoothstep(0.0, 9.0, l.y);
		if (at(t + vec2(-1.0, 0.0)) == 6 || at(t + vec2(-1.0, 0.0)) == 0) c *= 0.7 + 0.3 * smoothstep(0.0, 5.0, l.x);
		if (at(t + vec2(1.0, 0.0)) == 6 || at(t + vec2(1.0, 0.0)) == 0) c *= 0.7 + 0.3 * smoothstep(0.0, 5.0, 16.0 - l.x);
	} else if (k == 4 || k == 5) {
		float d = (k == 4 ? 0.0 : 16.0) + l.y - floor(vnoise(vec2(px.x * 0.3, 2.0)) * 3.0);
		if (d < 0.0) c = rock_col() * 0.35;
		else c = rock(px, d) * (1.05 - 0.4 * d / 32.0);
		if (d >= 0.0 && d < 2.0) c *= 1.3;
	} else if (k == 6) {
		// the dark mass of rock above the faces, rimmed where it meets the floor
		c = rock(px * 0.7, 40.0 + px.y * 0.2) * 0.38;
		if (at(t + vec2(-1.0, 0.0)) == 1 && l.x < 2.0) c *= 1.8;
		if (at(t + vec2(1.0, 0.0)) == 1 && l.x > 13.0) c *= 1.5;
	}
	COLOR = vec4(c, 1.0);
}

shader_type canvas_item;
// A dungeon level in one pass. map R = tile kind:
// 0 void, 1 floor, 2 carpet/inlay, 3 water, 4 wall face top, 5 wall face bottom, 6 wall mass, 8 cracked face (secret)
// dtype: 0 temple, 1 crypt, 2 cave, 3 castle, 4 lost city
uniform sampler2D map : filter_nearest;
uniform vec2 size = vec2(1152.0, 832.0);
uniform vec2 tiles = vec2(72.0, 52.0);
uniform int dtype = 0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * vnoise(p); p *= 2.07; a *= 0.5; } return v; }
int at(vec2 t) {
	if (t.x < 0.0 || t.y < 0.0 || t.x >= tiles.x || t.y >= tiles.y) return 0;
	return int(texelFetch(map, ivec2(t), 0).r * 255.0 + 0.5);
}
bool is_floor(int k) { return k >= 1 && k <= 3; }
bool is_face(int k) { return k == 4 || k == 5 || k == 8; }
vec3 floor_base() {
	if (dtype == 0) return vec3(0.60, 0.50, 0.35);
	if (dtype == 1) return vec3(0.29, 0.29, 0.33);
	if (dtype == 2) return vec3(0.29, 0.26, 0.34);
	if (dtype == 3) return vec3(0.39, 0.38, 0.37);
	return vec3(0.28, 0.40, 0.38);
}
vec3 wall_base() {
	if (dtype == 0) return vec3(0.72, 0.59, 0.38);
	if (dtype == 1) return vec3(0.35, 0.34, 0.40);
	if (dtype == 2) return vec3(0.36, 0.30, 0.48);
	if (dtype == 3) return vec3(0.47, 0.46, 0.45);
	return vec3(0.31, 0.46, 0.44);
}
vec3 mist_col() {
	if (dtype == 0) return vec3(0.85, 0.72, 0.50);
	if (dtype == 1) return vec3(0.55, 0.50, 0.75);
	if (dtype == 2) return vec3(0.45, 0.65, 0.85);
	if (dtype == 3) return vec3(0.65, 0.62, 0.60);
	return vec3(0.45, 0.80, 0.72);
}
// bricks with a bevel on every block
vec3 bricks(vec2 px, float row_h, float w) {
	float row = floor(px.y / row_h);
	float off = mod(row, 2.0) * w * 0.5;
	vec2 b = vec2(floor((px.x + off) / w), row);
	vec2 l = vec2(mod(px.x + off, w), mod(px.y, row_h));
	vec3 c = wall_base() * (0.80 + 0.32 * hash(b));
	c *= 0.92 + 0.14 * vnoise(px * 0.6 + b * 3.0);
	if (l.x < 1.0 || l.y < 1.0) c *= 0.45;
	else if (l.y < 2.0 || l.x < 2.0) c *= 1.18;
	else if (l.y > row_h - 2.0 || l.x > w - 2.0) c *= 0.8;
	if (hash(b + 3.1) > 0.9 && abs(l.x - l.y * 1.4 - 3.0) < 0.7) c *= 0.55; // a cracked block
	return c;
}
vec3 cave_rock(vec2 px, float d) {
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
	vec3 c = wall_base() * (0.8 + 0.35 * hash(best));
	c *= 0.7 + 0.6 * clamp(0.55 + bo.y * 1.1 + bo.x * 0.5, 0.0, 1.0);
	float e = sqrt(f2) - sqrt(f1);
	if (e < 0.07) c *= 0.4;
	if (hash(best) > 0.84) {
		vec3 cc = hash(best + 2.0) > 0.5 ? vec3(0.50, 0.85, 1.0) : vec3(0.78, 0.55, 1.0);
		c = mix(c, cc * 1.4, 0.55 + 0.25 * sin(TIME * 1.5 + best.x * 3.0));
	}
	return c;
}
// irregular flagstones: 32 px cells split into one, two or four stones
vec3 flagstones(vec2 px, out float joint) {
	vec2 m = floor(px / 32.0);
	vec2 lm = mod(px, 32.0);
	float h = hash(m + 11.0);
	vec2 sid; vec2 sl; vec2 ss;
	if (h < 0.28) { sid = m; sl = lm; ss = vec2(32.0); }
	else if (h < 0.5) { float r = floor(lm.y / 16.0); sid = m * 4.0 + vec2(0.0, r); sl = vec2(lm.x, mod(lm.y, 16.0)); ss = vec2(32.0, 16.0); }
	else if (h < 0.72) { float r = floor(lm.x / 16.0); sid = m * 4.0 + vec2(r, 2.0); sl = vec2(mod(lm.x, 16.0), lm.y); ss = vec2(16.0, 32.0); }
	else { sid = floor(px / 16.0) + 500.0; sl = mod(px, 16.0); ss = vec2(16.0); }
	vec3 c = floor_base() * (0.80 + 0.26 * hash(sid));
	c *= 0.9 + 0.16 * vnoise(px * 0.22 + sid);
	if (hash(floor(px)) > 0.93) c *= 0.88;                 // grit
	joint = 0.0;
	if (sl.x < 1.0 || sl.y < 1.0) { c *= 0.5; joint = 1.0; }
	else if (sl.x < 2.0 || sl.y < 2.0) c *= 1.14;            // bevel lit from above-left
	else if (sl.x > ss.x - 2.0 || sl.y > ss.y - 2.0) c *= 0.82;
	// worn hollows and cracks
	float wn = vnoise(px * 0.08 + sid * 7.0);
	if (wn > 0.7) c *= 0.9;
	if (hash(sid + 9.0) > 0.8 && abs(sl.x - sl.y * (ss.x / ss.y) * 0.9 - 2.0) < 0.6 && sl.x > 3.0) c *= 0.55;
	return c;
}
void fragment() {
	vec2 px = floor(UV * size);
	vec2 t = floor(px / 16.0);
	vec2 l = mod(px, 16.0);
	int k = at(t);
	vec3 c = vec3(0.012, 0.01, 0.018);
	if (is_floor(k)) {
		float joint = 0.0;
		if (dtype == 2) {
			c = floor_base() * (0.78 + 0.34 * fbm(px * 0.06));
			c *= 0.92 + 0.12 * vnoise(px * 0.5);
			float pb = hash(floor(px / 2.0));
			if (pb > 0.975) c *= 1.4; else if (pb < 0.02) c *= 0.6;
			// glowing spores in the dirt
			if (hash(floor(px)) > 0.997) c += vec3(0.3, 0.7, 0.9) * (0.5 + 0.5 * sin(TIME * 2.0 + px.x));
		} else {
			c = flagstones(px, joint);
			if ((dtype == 4 || dtype == 0 || dtype == 1) && joint > 0.5 && vnoise(px * 0.06 + 3.0) > 0.55) c = mix(c, vec3(0.22, 0.40, 0.16), 0.7); // moss in the joints
			if ((dtype == 4 || dtype == 0) && vnoise(px * 0.05 + 7.0) > 0.74) c = mix(c, vec3(0.26, 0.42, 0.18) * (0.8 + 0.4 * hash(floor(px / 2.0))), 0.5);
			// temple: a gold sun inlay on the big slabs
			vec2 s = floor(px / 16.0);
			if (dtype == 0 && mod(s.x, 6.0) == 3.0 && mod(s.y, 6.0) == 3.0) {
				float r = length(l - 8.0);
				if (r < 5.5 && r > 3.5 || r < 1.5) c = vec3(0.86, 0.66, 0.26) * (0.9 + 0.2 * hash(px));
			}
			// pebbles and grit
			float pb = hash(floor(px / 2.0) + 3.0);
			if (pb > 0.988) c = floor_base() * 1.25; else if (pb > 0.984) c *= 0.55;
		}
		// puddles in crypts, caves and the drowned cities
		if (dtype == 1 || dtype == 2 || dtype == 4) {
			float pn = fbm(px * 0.025 + vec2(13.0, 4.0));
			if (pn > 0.62 && k == 1) {
				vec3 wc = vec3(0.06, 0.10, 0.14) + mist_col() * 0.08;
				// short glints that wink as the surface trembles
				float gl = hash(vec2(floor(px.x / 4.0), px.y));
				wc += vec3(0.22, 0.27, 0.32) * step(0.985, gl) * step(0.4, sin(TIME * 1.7 + gl * 40.0)) * step(pn, 0.72);
				wc += mist_col() * 0.05 * vnoise(px * 0.1 + TIME * 0.2);
				c = mix(c, wc, smoothstep(0.62, 0.66, pn) * 0.85);
				if (pn < 0.64) c *= 0.75;      // damp rim
			}
		}
		if (k == 2) {
			vec3 cp = dtype == 1 ? vec3(0.30, 0.14, 0.36) : (dtype == 4 ? vec3(0.10, 0.32, 0.34) : vec3(0.48, 0.09, 0.11));
			c = cp * (0.82 + 0.2 * vnoise(px * 0.4));
			if (mod(px.x + px.y, 6.0) < 1.0) c *= 0.85;          // weave
			if (hash(floor(px / 3.0) + 77.0) > 0.93) c *= 0.7;   // moth holes and wear
			vec3 gold = vec3(0.78, 0.60, 0.22);
			if (at(t + vec2(-1.0, 0.0)) != 2 && l.x < 3.0) c = l.x < 1.0 ? gold * 0.6 : gold;
			if (at(t + vec2(1.0, 0.0)) != 2 && l.x > 12.0) c = l.x > 14.0 ? gold * 0.6 : gold;
			if (at(t + vec2(0.0, -1.0)) != 2 && l.y < 3.0) c = gold;
			if (at(t + vec2(0.0, 1.0)) != 2 && l.y > 12.0) c = gold * 0.8;
		}
		if (k == 3) {
			// deep still water with caustics and a lit rim
			float edge = 16.0;
			if (at(t + vec2(0.0, -1.0)) != 3) edge = min(edge, l.y);
			if (at(t + vec2(0.0, 1.0)) != 3) edge = min(edge, 16.0 - l.y);
			if (at(t + vec2(-1.0, 0.0)) != 3) edge = min(edge, l.x);
			if (at(t + vec2(1.0, 0.0)) != 3) edge = min(edge, 16.0 - l.x);
			vec3 deep = vec3(0.03, 0.12, 0.18), shallow = vec3(0.12, 0.36, 0.44);
			c = mix(shallow, deep, smoothstep(0.0, 8.0, edge));
			vec2 q = px * 0.09;
			float cs = abs(sin(q.x + sin(q.y * 1.3 + TIME) + TIME * 0.7) * sin(q.y + sin(q.x * 1.1 - TIME * 0.8)));
			c += vec3(0.15, 0.35, 0.4) * pow(1.0 - cs, 8.0) * 0.6;
			if (hash(floor(px / 2.0) + floor(TIME * 1.5)) > 0.996) c += 0.35;
			if (edge < 1.5) c = vec3(0.45, 0.65, 0.7) * (0.7 + 0.3 * sin(TIME * 2.0 + px.x * 0.4));
			if (at(t + vec2(0.0, -1.0)) > 3 && l.y < 4.0) c *= 0.55;
		}
		// contact shadow under the north wall, softer at the sides, grime gathering in the corners
		float occ = 1.0;
		float dirt = 0.0;
		if (!is_floor(at(t + vec2(0.0, -1.0)))) { occ *= 0.42 + 0.58 * smoothstep(0.0, 12.0, l.y); dirt = max(dirt, 1.0 - l.y / 7.0); }
		if (!is_floor(at(t + vec2(-1.0, 0.0)))) { occ *= 0.62 + 0.38 * smoothstep(0.0, 7.0, l.x); dirt = max(dirt, 1.0 - l.x / 5.0); }
		if (!is_floor(at(t + vec2(1.0, 0.0)))) { occ *= 0.62 + 0.38 * smoothstep(0.0, 7.0, 16.0 - l.x); dirt = max(dirt, 1.0 - (16.0 - l.x) / 5.0); }
		if (!is_floor(at(t + vec2(0.0, 1.0)))) { occ *= 0.8 + 0.2 * smoothstep(0.0, 5.0, 16.0 - l.y); }
		if (!is_floor(at(t + vec2(-1.0, -1.0))) && l.x < 5.0 && l.y < 5.0) occ *= 0.8;
		if (!is_floor(at(t + vec2(1.0, -1.0))) && l.x > 11.0 && l.y < 5.0) occ *= 0.8;
		if (k == 1 && dirt > 0.0 && vnoise(px * 0.3) * dirt > 0.25) c = mix(c, vec3(0.16, 0.13, 0.11), 0.5);
		c *= occ;
		// low mist drifting across the floor
		float mn = vnoise(px * 0.012 + vec2(TIME * 0.018, TIME * 0.007)) * 0.65 + vnoise(px * 0.03 - TIME * 0.01) * 0.35;
		mn = smoothstep(0.45, 0.85, mn + 0.12 * sin(TIME * 0.3 + px.y * 0.01));
		c = mix(c, mist_col() * 0.55, mn * 0.22);
	} else if (is_face(k)) {
		float d = (k == 4 ? 0.0 : 16.0) + l.y;   // 0 at the ledge, 32 at the floor
		vec3 base;
		if (dtype == 2) base = cave_rock(px, d);
		else if (dtype == 3) base = bricks(px, 8.0, 20.0);
		else if (dtype == 0) base = bricks(px, 6.0, 16.0);
		else base = bricks(px, 8.0, 16.0);
		c = base * (1.12 - 0.42 * d / 32.0);
		// per-type character on the wall
		if (dtype == 0 && d > 11.0 && d < 19.0) {
			// a painted frieze with gold glyphs
			c = vec3(0.42, 0.13, 0.10) * (0.85 + 0.2 * vnoise(px * 0.3));
			if (d < 12.0 || d > 18.0) c = vec3(0.80, 0.62, 0.25);
			vec2 g = vec2(floor(px.x / 4.0), floor((d - 12.0) / 2.0));
			if (d >= 13.0 && d <= 17.0 && mod(px.x, 4.0) < 3.0 && hash(g) > 0.45) c = vec3(0.86, 0.68, 0.30);
		}
		if (dtype == 1 && mod(t.x, 5.0) == 2.0 && d > 7.0 && d < 25.0 && l.x > 2.0 && l.x < 14.0) {
			// a burial niche with a skull
			c = vec3(0.04, 0.035, 0.05);
			if (d < 9.0 && abs(l.x - 8.0) < 4.0 + (d - 7.0) * 2.0) c = vec3(0.04, 0.035, 0.05);
			vec2 sk = vec2(l.x - 8.0, d - 20.0);
			if (length(sk * vec2(1.0, 1.2)) < 3.2) c = vec3(0.78, 0.74, 0.64) * (sk.y > 0.5 ? 0.7 : 1.0);
			if ((abs(sk.x - 1.3) < 0.7 || abs(sk.x + 1.3) < 0.7) && abs(sk.y + 0.3) < 0.8) c = vec3(0.05);
			if (d > 23.0) c = wall_base() * 0.7;
		}
		if (dtype == 3) {
			if (mod(t.x, 6.0) == 3.0 && abs(l.x - 8.0) < 1.0 && d > 6.0 && d < 22.0) c = vec3(0.02);           // arrow slit
			if (mod(t.x, 6.0) == 3.0 && abs(l.x - 8.0) < 3.0 && abs(d - 14.0) < 1.0) c = vec3(0.02);
			if (d > 23.0 && d < 25.0) c = vec3(0.30, 0.28, 0.26);                                         // a string course
		}
		if (dtype == 4 && d > 13.0 && d < 18.0) {
			// a band of old runes that still remember the light
			c = wall_base() * 0.55;
			float gl = hash(vec2(floor(px.x / 5.0), 3.0));
			float on = step(0.4, gl) * step(mod(px.x, 5.0), 3.0) * step(abs(d - 15.5), 1.6);
			if (on > 0.5 && hash(vec2(px.x, d)) > 0.3) c = vec3(0.35, 1.0, 0.85) * (0.6 + 0.4 * sin(TIME * 1.7 + floor(px.x / 5.0)));
		}
		// wet streaks and a drop sliding down them
		float sx = hash(vec2(px.x, 7.0));
		float sl = 10.0 + 22.0 * hash(vec2(px.x, 9.0));
		if (sx > 0.93 && d < sl) {
			c *= 0.72;
			float y = mod(TIME * (8.0 + 10.0 * sx) + sx * 60.0, sl + 30.0);
			if (abs(d - y) < 1.0) c += vec3(0.35, 0.42, 0.5);
		}
		// moss and roots creeping over the stones
		if (dtype != 3) {
			float mo = vnoise(vec2(px.x * 0.12, d * 0.2) + t.x);
			if (mo > 0.72 && (d < 8.0 || d > 26.0)) c = mix(c, vec3(0.20, 0.36, 0.14) * (0.8 + 0.4 * hash(floor(px / 2.0))), 0.75);
		}
		// the ledge: a lit cap, a shadow line under it
		if (d < 1.0) c = wall_base() * 1.35;
		else if (d < 3.0) c = wall_base() * 1.05 * (0.9 + 0.15 * hash(vec2(floor(px.x / 6.0), 1.0)));
		else if (d < 4.0) c *= 0.5;
		// baseboard and contact with the floor
		if (d > 28.0) c *= 0.55 + 0.1 * (32.0 - d) / 4.0;
		// corners darken where the wall turns
		if (!is_face(at(t + vec2(-1.0, 0.0))) && l.x < 3.0) c *= 0.65;
		if (!is_face(at(t + vec2(1.0, 0.0))) && l.x > 12.0) c *= 0.65;
		if (k == 8) {
			float cr = abs(sin(px.x * 0.9 + px.y * 0.4)) * abs(sin(px.y * 0.7 - px.x * 0.3));
			if (cr < 0.08) c *= 0.3;
			if (cr < 0.02) c += vec3(0.25, 0.2, 0.12) * (0.5 + 0.5 * sin(TIME * 2.0));   // a draught of light through the cracks
		}
	} else if (k == 6) {
		// the tops of the walls: dark rough stone that fades into the black of the rock
		float near = 0.0;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
			int n = at(t + vec2(float(i), float(j)));
			if (n != 6 && n != 0) near = 1.0;
		}
		float n2 = 0.0;
		for (int j = -2; j <= 2; j += 2) for (int i = -2; i <= 2; i += 2) {
			int n = at(t + vec2(float(i), float(j)));
			if (n != 6 && n != 0) n2 = 1.0;
		}
		vec3 top = (dtype == 2 ? cave_rock(px * 0.7, 40.0) : bricks(px, 16.0, 16.0)) * 0.34;
		top *= 0.8 + 0.3 * fbm(px * 0.05);
		float lit = near > 0.5 ? 1.0 : (n2 > 0.5 ? 0.55 : 0.18);
		c = top * lit;
		// a rim of worn stone where the top meets the face or the floor
		int dn = at(t + vec2(0.0, 1.0));
		if (is_face(dn) && l.y > 12.0) c = wall_base() * (l.y > 14.0 ? 0.85 : 0.6);
		if (is_floor(at(t + vec2(-1.0, 0.0))) || is_face(at(t + vec2(-1.0, 0.0)))) { if (l.x < 2.0) c = wall_base() * 0.7; }
		if (is_floor(at(t + vec2(1.0, 0.0))) || is_face(at(t + vec2(1.0, 0.0)))) { if (l.x > 13.0) c = wall_base() * 0.5; }
		if (is_floor(at(t + vec2(0.0, -1.0))) && l.y < 2.0) c = wall_base() * 0.45;
		if (is_floor(dn) && l.y > 13.0) c = wall_base() * 0.75;
	}
	COLOR = vec4(c, 1.0);
}

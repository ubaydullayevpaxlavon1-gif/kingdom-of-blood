shader_type canvas_item;
//COAT
#ifndef WILD
#ifndef ISLE
#define HOME
#endif
#endif
uniform vec2 scr = vec2(480.0, 270.0);   // the viewport size (wider on phones)
// The whole world floor in one pass: per-pixel material lookup with noise-warped borders
// (no blocky tile seams), path rims, shore foam, animated water - and Stardew-style terrain:
// raised plateaus with rocky cliff faces, grass lips, side outlines, base shadows and stone stairs.
// mat_map: R = material id, G = cliff face (row | rows << 3), B = zone * 16 + level.
uniform sampler2D atlas : filter_nearest;
uniform sampler2D mat_map : filter_nearest;
// value noise is looked up, not computed: one bilinear read of a tile of random numbers (Sea.noise_tile)
uniform sampler2D nz : filter_linear, repeat_enable;
uniform vec2 world = vec2(5120.0, 2880.0);
uniform vec2 tiles = vec2(320.0, 180.0);
uniform vec2 origin = vec2(0.0);       // the floor reaches far out to sea on every side of the kingdom
uniform sampler2D isl_map : filter_nearest;   // the lost isle: its own tile map, out in the north-west
uniform vec2 isl_o = vec2(-9999.0);
uniform vec2 isl_n = vec2(1.0);
uniform int isl_th = 0;               // 1 Hrimfell 2 Skarn 3 Verdance 4 Avalorn 5 Coral Throne 6 Gravewater
#ifdef WILD
// the fifteen wild lands (7 and up): every ground takes a dark and a light tone from tools/wilds.py
uniform vec3 w_c[12];                 // four grounds, the path, the shore: dark, light, dark, light ...
uniform ivec4 w_g = ivec4(0, 1, 2, 3);
uniform vec3 w_rock = vec3(0.4);
uniform vec4 w_wat = vec4(0.0);       // colour of the lakes, and how strongly
uniform vec4 w_vein = vec4(0.0);      // threads of light in the ground: colour, width
uniform vec4 w_sp1 = vec4(0.0);       // two kinds of small bright things: colour, how many
uniform vec4 w_sp2 = vec4(0.0);
uniform float w_spg = 0.0;            // 1 = they glow in the dark
// FX: 2 salt plates, 3 flower fields, 5 painted strata, 7 boiling springs
#endif
// always 1. Loops that count up to it cannot be unrolled when the shader is built: written out in full they took
// graphics drivers on Windows (Direct3D) the better part of a minute.
uniform int once = 1;
uniform float detail = 1.0;
uniform vec2 player = vec2(-9999.0);   // tall grass bends away from the player's feet
uniform float grass = 1.0;
uniform float wet = 0.0;              // Crimson Hollow: rain-slick cobbles
uniform float night_k = 0.0;          // blood-moon glints on water at night
uniform vec3 amb = vec3(1.0);
uniform float s_aut = 0.0;            // seasons: autumn / winter snow / spring, only in the temperate lands
uniform float s_snow = 0.0;
uniform float s_spr = 0.0;         // current CanvasModulate colour: glowing lava divides it out so it burns at night
             // tall-grass volume (0 = off, for weak GPUs)

float hash(vec2 p) { p = mod(p, 8192.0); return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	return textureLod(nz, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}
vec3 texel(vec2 t) {
	if (t.x < 0.0 || t.y < 0.0 || t.x >= tiles.x || t.y >= tiles.y) {
		vec2 q = t - isl_o;
		if (q.x >= 0.0 && q.y >= 0.0 && q.x < isl_n.x && q.y < isl_n.y) return texelFetch(isl_map, ivec2(q), 0).rgb;
		return vec3(19.0 / 255.0, 0.0, 13.0 * 16.0 / 255.0);
	}
	return texelFetch(mat_map, ivec2(t), 0).rgb;
}
int mat_at(vec2 px) { return int(texel(floor(px / 16.0)).r * 255.0 + 0.5); }
int face_at(vec2 t) { return int(texel(t).g * 255.0 + 0.5); }
int lvl_at(vec2 px) { return int(texel(floor(px / 16.0)).b * 255.0 + 0.5) % 16; }
// levels are stored modulo 16 (the world has more terraces than that): compare them as wrapped differences
int rel(int other, int me) { int d = (other - me + 16) % 16; return me + (d < 8 ? d : d - 16); }
float hash_t(vec2 p) { p = mod(p, 8192.0); return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }
float vn_t(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	return textureLod(nz, (i + f * f * (3.0 - 2.0 * f) + 97.5) / 256.0, 0.0).r;
}
vec3 tex_of(int id, vec2 px) {
	vec2 blk = vec2(float(id % 8), float(id / 8)) * 64.0;
	vec2 l = mod(px, 64.0);
	vec3 a = texelFetch(atlas, ivec2(blk + l), 0).rgb;
	// a second, mirrored and shifted copy of the same painting, revealed in irregular patches: no visible tiling
	vec2 l2 = mod(vec2(37.0 - px.y * 0.0 - px.x, px.y + 23.0), 64.0);
	vec3 b = texelFetch(atlas, ivec2(blk + l2), 0).rgb;
	float m = smoothstep(0.42, 0.58, vn_t(px * 0.021 + float(id) * 3.1) * 0.7 + vn_t(px * 0.09) * 0.3);
	return mix(a, b, m);
}
vec2 warp(vec2 px) {
	vec2 j = vec2(vnoise(px * 0.09), vnoise(px * 0.09 + 17.3)) - 0.5;
	return px + j * 11.0 + (vec2(hash(floor(px / 2.0)), hash(floor(px / 2.0) + 3.1)) - 0.5) * 2.0;
}
bool is_path(int id) { return id >= 12 && id <= 16; }
bool is_grassy(int id) { return id < 12 && id != 2 && id != 6 && id != 8; }

// AAA ground pass: breaks up the tiling with broad tone drift, then paints living detail per material -
// individual grass blades that lean and catch the light as gusts roll across the meadow, wildflowers,
// pebbles on the paths, glittering snow and sand.
vec3 ground_detail(vec3 c, int id, vec2 px, int zone) {
	float m1 = vnoise(px * 0.0055 + 7.0);
	float m2 = vnoise(px * 0.021 + 3.3);
	c *= 0.86 + 0.18 * m1 + 0.06 * m2;
	// big soft patches: drier ochre grass here, cold blue-grey there
	float warm = smoothstep(0.55, 0.85, vnoise(px * 0.0035 + 31.0));
	c = mix(c, c * vec3(1.08, 1.04, 0.82), warm * 0.5);
	float cold = smoothstep(0.6, 0.9, vnoise(px * 0.004 + 77.0));
	c = mix(c, c * vec3(0.9, 0.95, 1.08), cold * 0.5);
	if (is_grassy(id)) {
		float gust = sin(dot(px, vec2(0.011, 0.019)) - TIME * 1.2 + vnoise(px * 0.008) * 5.0);
		c *= 1.0 + 0.04 * smoothstep(0.6, 1.0, gust);
	}
	if (is_grassy(id) && false) {
		// wind: broad bright bands rolling across the grass
		float gust = sin(dot(px, vec2(0.011, 0.019)) - TIME * 1.5 + vnoise(px * 0.008) * 5.0);
		float g = smoothstep(0.55, 1.0, gust);
		c *= 1.0 + 0.09 * g;
		// blades: a 3x4 grid of cells, about a third holding a blade with a lit tip and a dark root
		vec2 cs = vec2(3.0, 4.0);
		vec2 cell = floor(px / cs);
		vec2 l = px - cell * cs;
		float hb = hash(cell + float(zone) * 7.0);
		if (hb > 0.6) {
			float bx = floor(hash(cell + 1.7) * 2.0) + (g > 0.4 ? 1.0 : 0.0);
			if (l.x == bx && l.y <= 2.0) {
				if (l.y == 0.0) c *= 1.3;
				else if (l.y == 1.0) c *= 1.08;
				else c *= 0.72;
			}
		}
		// wildflowers in the meadows
		if (id == 0 || id == 7 || id == 11 || id == 3) {
			vec2 fc = floor(px / 6.0);
			float hf = hash(fc + 91.0);
			if (hf > 0.965 && vnoise(px * 0.03 + 5.0) > 0.45) {
				vec2 fl = px - fc * 6.0;
				vec2 at = vec2(1.0 + floor(hash(fc + 2.0) * 3.0), 1.0 + floor(hash(fc + 4.0) * 3.0));
				vec3 pc = hf > 0.988 ? vec3(0.95, 0.85, 0.35) : (hf > 0.977 ? vec3(0.92, 0.92, 0.98) : vec3(0.72, 0.5, 0.9));
				if (id == 7) pc = vec3(1.0, 0.72, 0.82);
				if (fl == at) c = pc;
				else if (fl == at + vec2(1.0, 0.0) || fl == at + vec2(-1.0, 0.0) || fl == at + vec2(0.0, -1.0)) c = mix(c, pc * 0.85, 0.7);
				else if (fl == at + vec2(0.0, 1.0)) c *= 0.7;
			}
		}
		// clover and darker damp patches
		float dp = vnoise(px * 0.045 + 12.0);
		if (dp > 0.72) c *= 0.9;
	} else if (is_path(id)) {
		vec2 pc = floor(px / 2.0);
		float hp = hash(pc + 13.0);
		vec2 pl = mod(px, 2.0);
		if (hp > 0.975) c = (pl.x + pl.y < 1.0) ? c * 1.28 : c * 0.78;   // a pebble lit from the top-left
		else if (hp < 0.02) c *= 0.9;
		// cartwheel ruts and footprints worn into the middle of the road
		c *= 0.96 + 0.06 * vnoise(px * vec2(0.08, 0.02));
	}
	if (id == 2 || id == 14) {
		float sp = hash(floor(px) + floor(TIME * 1.5));
		if (sp > 0.996) c += vec3(0.3, 0.32, 0.36);
		c = mix(c, c * vec3(0.9, 0.95, 1.08), smoothstep(0.4, 0.8, m2) * 0.5);
	}
	if (id == 6 || id == 15) {
		if (hash(floor(px) + floor(TIME * 0.7) * 3.0) > 0.997) c += vec3(0.25, 0.2, 0.1);
		c *= 0.97 + 0.06 * sin(px.y * 0.55 + vnoise(px * 0.04) * 6.0);   // wind ripples
	}
	return c;
}
bool is_water(int id) { return id >= 17; }

// Tall grass with real volume. Every 1-px world cell may hold a blade of some height; a blade rooted at g
// covers the screen from g up to g + up*H, where "up" is the tilted camera's vertical (leans away from the
// screen centre, like the trees). Marching from the tallest layer down, the first blade found is the one in
// front - so meadows read as thick, waist-high grass with depth instead of a painted floor.
vec4 tall_grass(vec2 px, vec2 sp, int zone) {
	vec2 d = clamp((sp - vec2(240.0, 135.0)) / vec2(240.0, 135.0), vec2(-1.4), vec2(1.4));
	vec2 up = vec2(d.x * 0.26, -1.0 + d.y * 0.06);
	float gust = sin(dot(px, vec2(0.011, 0.019)) - TIME * 1.2 + vnoise(px * 0.008) * 5.0);
	for (int k = 9; k >= once; k--) {
		float h = float(k);
		vec2 g = px - up * h;
		// wind bends the tips: the higher the layer, the further its root sits upwind
		float wv = sin(TIME * 1.7 + g.x * 0.07 + g.y * 0.05) * 0.6 + gust * 0.9;
		g.x -= wv * h * h * 0.035;
		vec2 cell = floor(g);
		float field = vnoise(cell * 0.028 + float(zone) * 13.1) * 0.75 + vnoise(cell * 0.11 + 4.0) * 0.25;
		float dens = smoothstep(0.5, 0.78, field);
		if (dens <= 0.0) continue;
		float hb = hash(cell * 1.37 + 2.1);
		if (hb > 0.62) continue;
		float H = dens * (3.0 + 6.5 * hash(cell + 9.7)) * (zone == 0 || zone == 11 ? 0.75 : 1.0);
		// flattened where the player walks
		float pd = length((cell - player) * vec2(1.0, 1.7));
		H *= smoothstep(5.0, 15.0, pd);
		if (H < h) continue;
		vec2 tt = floor(cell / 16.0);
		if (texel(tt).g > 0.0) continue;
		int id = mat_at(warp(cell));
		if (!is_grassy(id)) continue;
		vec3 base = tex_of(id, cell);
		float f = h / H;
		vec3 c = base * (0.74 + 0.42 * f);
		c = mix(c, c * vec3(1.03, 1.07, 1.0), smoothstep(0.7, 1.0, f) * 0.5);   // pale, cold tips
		c *= 1.0 + 0.1 * smoothstep(0.6, 1.0, gust) * f;
		if (hash(cell + 3.3) > 0.985 && f > 0.8 && (id == 0 || id == 3 || id == 7 || id == 11))
			c = mix(vec3(0.78, 0.6, 0.95), vec3(0.95, 0.88, 0.5), step(0.5, hash(cell + 8.1)));   // wildflower heads
		return vec4(c, 1.0);
	}
	return vec4(0.0);
}

// the four ways round, one after another: up, down, left, right
vec2 way(int q) { float k = float(q % 2) * 2.0 - 1.0; return q % 4 < 2 ? vec2(0.0, k) : vec2(k, 0.0); }

vec3 rock_base(int zone) {
	if (zone == 0) return vec3(0.52, 0.47, 0.40);   // town: warm grey stone
	if (zone == 1) return vec3(0.36, 0.30, 0.24);   // forest: dark earth
	if (zone == 2) return vec3(0.42, 0.62, 0.78);   // snow: icy blue
	if (zone == 3) return vec3(0.50, 0.50, 0.50);   // highlands: granite
	if (zone == 4) return vec3(0.33, 0.36, 0.26);   // swamp: mossy
	if (zone == 5) return vec3(0.36, 0.30, 0.44);   // hollow: violet
	if (zone == 6) return vec3(0.78, 0.55, 0.32);   // desert: sandstone
	if (zone == 7) return vec3(0.46, 0.44, 0.42);   // japan: river stone
	if (zone == 8) return vec3(0.22, 0.19, 0.19);   // lava: basalt
	if (zone == 9) return vec3(0.28, 0.42, 0.44);   // sunken: sea rock
	if (zone == 10) return vec3(0.40, 0.20, 0.20);  // blood: red rock
	if (zone == 12) return vec3(0.30, 0.36, 0.46);  // the lost isle: blue slate
	return vec3(0.48, 0.47, 0.46);                  // capital: dressed stone
}

vec3 rock(vec2 px, float d, float H, int zone) {
	// natural boulders: Voronoi cells (wider than tall), lit from the upper left, dark cracks between
	vec2 q = vec2(px.x / 9.0, d / 6.5);
	vec2 cell = floor(q);
	float f1 = 9.0; float f2 = 9.0; vec2 best = vec2(0.0); vec2 bo = vec2(0.0);
	for (int j = -1; j <= once; j++) {
		for (int i = -1; i <= once; i++) {
			vec2 g = cell + vec2(float(i), float(j));
			vec2 o = vec2(hash(g), hash(g + 5.3)) * 0.8 + 0.1;
			vec2 r = g + o - q;
			r.x *= 0.85;
			float dd = dot(r, r);
			if (dd < f1) { f2 = f1; f1 = dd; best = g; bo = r; }
			else if (dd < f2) { f2 = dd; }
		}
	}
	float h = hash(best);
	vec3 base = rock_base(zone);
	vec3 c = base * (0.8 + 0.35 * h);
	// rounded shading inside each boulder: light from the top-left
	float lit = clamp(0.55 + bo.y * 1.1 + bo.x * 0.5, 0.0, 1.0);
	c *= 0.78 + 0.5 * lit;
	// cracks between boulders
	float edge = sqrt(f2) - sqrt(f1);
	if (edge < 0.07) c *= 0.42;
	else if (edge < 0.14) c *= 0.75;
	// grain
	c *= 0.95 + 0.1 * hash(floor(px));
	// moss / frost / embers by biome
	float sp = hash(floor(px / 2.0) + 51.3);
	if (sp > 0.955 && lit > 0.5) {
		if (zone == 2) c = mix(c, vec3(0.92, 0.97, 1.0), 0.65);
		else if (zone == 8) c = mix(c, vec3(1.0, 0.35, 0.1), 0.75);
		else if (zone == 6) c *= 1.12;
		else c = mix(c, vec3(0.32, 0.46, 0.22), 0.6);
	}
	if (zone == 8 && edge < 0.05) c = mix(c, vec3(0.9, 0.25, 0.05), 0.5 + 0.3 * sin(TIME * 2.0 + px.x * 0.2));
	// darker toward the foot of the cliff
	c *= 1.08 - 0.4 * clamp(d / H, 0.0, 1.0);
	return c;
}

vec3 stairs(vec2 px, float d, vec3 ground) {
	float sy = mod(d, 5.0);
	vec3 c = vec3(0.62, 0.58, 0.52) * (0.9 + 0.15 * hash(vec2(floor(px.x / 6.0), floor(d / 5.0))));
	if (sy < 1.0) c *= 1.25;
	else if (sy > 3.0) c *= 0.62;
	if (mod(px.x, 6.0) < 1.0) c *= 0.8;
	return mix(c, ground, 0.06);
}

// The open sea: long swells crossing, their backs dark and their faces catching the sky, crests that break into
// short runs of foam, a net of light near the surface. h = how deep it is here (0 shallows .. 1 open sea).
vec3 sea(vec2 px, float h) {
	vec2 p = floor(px / 2.0) * 2.0;
	float T = TIME;
	vec2 w = vec2(vnoise(p * 0.011 + vec2(T * 0.05, 0.0)), vnoise(p * 0.011 + vec2(31.0, T * 0.04))) - 0.5;
	vec2 q = p + w * 46.0;
	float s1 = sin(dot(q, vec2(0.031, 0.064)) - T * 0.95);
	float s2 = sin(dot(q, vec2(-0.052, 0.041)) - T * 0.7 + 1.7);
	float s3 = sin(dot(q, vec2(0.098, 0.151)) - T * 1.7);
	float hgt = s1 * 0.5 + s2 * 0.32 + s3 * 0.18;
	vec3 deepc = mix(vec3(0.13, 0.31, 0.39), vec3(0.052, 0.150, 0.255), h);
	vec3 lit = mix(vec3(0.25, 0.50, 0.56), vec3(0.120, 0.300, 0.420), h);
	float st = floor(clamp(hgt * 0.5 + 0.5, 0.0, 0.999) * 6.0) / 5.0;
	vec3 c = mix(deepc, lit, st);
	c *= 0.90 + 0.2 * vnoise(p * 0.0045 + 5.0);
	// net of light on the slopes
	vec2 g = p * 0.052 + w * 2.0;
	float cs = abs(sin(g.x + sin(g.y * 1.3 + T * 0.6)) * sin(g.y * 0.8 + sin(g.x * 1.1 - T * 0.5)));
	c += vec3(0.05, 0.09, 0.10) * step(cs, 0.075) * (1.0 - 0.35 * h) * smoothstep(-0.2, 0.7, hgt);
	// breaking crests
	float br = vnoise(vec2(p.x * 0.045, p.y * 0.16) + vec2(T * 0.16, -T * 0.10));
	if (hgt > 0.60 && br > 0.66) c = mix(c, vec3(0.74, 0.84, 0.88), 0.62 * step(0.35, hash(floor(px / vec2(3.0, 2.0)))));
	else if (hgt > 0.5 && br > 0.62) c = mix(c, vec3(0.42, 0.58, 0.66), 0.5);
	if (hash(floor(px / 2.0) + floor(T * 2.0)) > 0.9982) c += mix(vec3(0.4, 0.42, 0.42), vec3(0.42, 0.14, 0.16), night_k);
	return c;
}

#ifdef WILD
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
int wslot(int id) { return id == w_g.x ? 0 : (id == w_g.y ? 1 : (id == w_g.z ? 2 : (id == w_g.w ? 3 : (is_path(id) ? 4 : (id == 6 ? 5 : 0))))); }
// how bright each painting is on average, so that all of them can be re-dyed alike
float wmean(int id) {
	if (id == 2) return 0.715;
	if (id == 6) return 0.536;
	return id == 0 ? 0.322 : (id == 1 ? 0.243 : (id == 3 ? 0.362 : (id == 4 ? 0.226 : (id == 5 ? 0.251 : (id == 7 ? 0.326 : (id == 8 ? 0.191 : (id == 9 ? 0.246 : (id == 10 ? 0.237 : (id == 11 ? 0.315 : 0.370)))))))));
}
vec3 dye(vec3 c, int id) {
	int s = wslot(id);
	float m = wmean(id);
	return mix(w_c[s * 2], w_c[s * 2 + 1], clamp(0.5 + (lum(c) - m) / m * (id == 6 ? 2.6 : 1.15), -0.25, 1.35));
}
vec3 wild(vec3 c, int id, vec2 px, vec3 inv) {
	c = dye(c, id) * (0.92 + 0.16 * vnoise(px * 0.012 + 9.0));
	vec2 h2 = floor(px / 2.0);
	bool bare = is_path(id);
#if FX == 3
	if (!bare && id != 6) {
		// Elysmere: whole hillsides planted in one colour, row upon row
		float f = vnoise(px * 0.0016 + 21.0) * 0.8 + vnoise(px * 0.008) * 0.2;
		vec3 fc = f > 0.60 ? vec3(0.86, 0.32, 0.50) : (f > 0.535 ? vec3(0.93, 0.74, 0.34) : (f < 0.40 ? vec3(0.93, 0.89, 0.90) : (f < 0.45 ? vec3(0.58, 0.42, 0.78) : vec3(0.0))));
		float rows = mod(px.y + px.x * 0.22 + floor(vnoise(px * 0.03) * 4.0), 7.0);
		float hf = hash(h2 + 5.0);
		if (fc.r > 0.0) {
			if (rows < 4.2 && hf > 0.34) c = fc * (0.70 + 0.42 * hash(h2 + 11.0)) * (rows < 1.4 ? 1.10 : (rows > 3.2 ? 0.76 : 1.0));
		} else if (hf > 0.965) c = hf > 0.988 ? vec3(0.95, 0.80, 0.42) : (hf > 0.976 ? vec3(0.95, 0.90, 0.92) : vec3(0.88, 0.42, 0.58));
	}
#endif
#if FX == 2
	if (!bare && id != 3) {
		// Salmire: plates of salt, their raised rims, and here and there a skin of water with the sky in it
		vec2 q = px / vec2(46.0, 30.0); vec2 cl = floor(q); float f1 = 9.0, f2 = 9.0;
		for (int q9 = 0; q9 < 9 * once; q9++) { int i = q9 % 3 - 1, j = q9 / 3 - 1; vec2 g = cl + vec2(float(i), float(j)); vec2 o = g + vec2(hash(g), hash(g + 5.3)) * 0.7 + 0.15 - q; float d = dot(o, o); if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) f2 = d; }
		float e = sqrt(f2) - sqrt(f1);
		float mir = smoothstep(0.56, 0.64, vnoise(px * 0.0045 + 50.0));
		if (mir > 0.0 && id != 8) {
			vec2 sp = px * vec2(0.010, 0.022) + vec2(TIME * 0.02, 0.0) - player * vec2(0.002, 0.004);
			float cl2 = vnoise(sp) * 0.65 + vnoise(sp * 2.7) * 0.35;
			vec3 sky = mix(vec3(0.52, 0.68, 0.86), vec3(0.97, 0.82, 0.86), floor(smoothstep(0.35, 0.72, cl2) * 6.0) / 6.0);
			sky += vec3(0.10) * step(0.93, sin(px.y * 0.35 + vnoise(px * 0.05) * 6.0 + TIME * 0.8));
			c = mix(c, sky, mir * 0.82);
		}
		if (e < 0.075) c = mix(c, vec3(1.0, 0.98, 0.98), 0.62); else if (e < 0.14) c *= 0.88;
	}
#endif
#if FX == 5
	if (!bare) {
		// Redmaw: the old sea floors lie bare, one colour over another
		float b = px.y * 0.030 + vnoise(px * 0.006) * 7.0 + vnoise(px * 0.03) * 0.8;
		float bb = fract(b * 0.5); float t5 = hash(vec2(floor(b * 0.5), 3.0));
		c *= 0.88 + 0.26 * t5; c = mix(c, c * vec3(1.10, 0.86, 0.74), step(0.62, t5) * 0.7);
		if (bb < 0.07) c *= 0.80;
	}
#endif
	if (w_vein.w > 0.0 && !bare && id != 6) {
		float ve = abs(vnoise(h2 * 0.020 + 60.0) - 0.5);
		float fade = smoothstep(0.40, 0.62, vnoise(px * 0.0035 + 14.0));
		float pu = 0.5 + 0.5 * sin(TIME * 0.9 + vnoise(px * 0.006) * 12.0);
		if (ve < w_vein.w * fade) c = mix(c, w_vein.rgb * mix(vec3(1.0), inv, 0.8), 0.45 + 0.45 * pu); else if (ve < w_vein.w * 3.2 * fade) c = mix(c, w_vein.rgb * mix(vec3(1.0), inv, 0.4), 0.10 + 0.10 * pu);
	}
	if (!bare) {
		float sp = hash(h2 + 71.0); vec3 gl = mix(vec3(1.0), inv, w_spg * 0.8); float cl3 = 0.35 + 1.5 * smoothstep(0.35, 0.8, vnoise(px * 0.02 + 6.0));
		float tw = mix(1.0, 0.35 + 0.65 * sin(TIME * 1.3 + sp * 9000.0), w_spg);
		if (sp > 1.0 - w_sp1.w * cl3) c = mix(c, w_sp1.rgb * gl, 0.9 * max(tw, 0.0)); else if (sp < w_sp2.w * cl3) c = mix(c, w_sp2.rgb * gl, 0.9 * max(tw, 0.0));
	}
	return c;
}
#endif

void fragment() {
	vec2 px = floor(UV * world) + origin;
	vec2 t = floor(px / 16.0);
	vec3 tx = texel(t);
	int fc = int(tx.g * 255.0 + 0.5);
	int zone = int(tx.b * 255.0 + 0.5) / 16;
	int th = 0;
	if (isl_th > 0) { vec2 iq = t - isl_o; if (iq.x >= 0.0 && iq.y >= 0.0 && iq.x < isl_n.x && iq.y < isl_n.y) th = isl_th; }
	vec3 inv = mix(vec3(1.0), vec3(1.0) / max(amb, vec3(0.25)), 0.85);
	vec3 c;
	bool done = false;
	float rkk = 0.0, rkd = 0.0, rkh = 1.0;   // a rock face to be painted here: how bright, how far down, how tall
	vec2 rkp = vec2(0.0);
	int id = 0, lv = 0, lw = 0, le = 0, ln = 0, ls = 0;
	float lx = 0.0, lyy = 0.0;
	bool fw = false, fe = false;
	vec3 lipc = vec3(0.0), dark = vec3(0.0);
	if (fc > 0) {
		// ---- cliff face
		int fidx = fc % 8;
		int ftot = fc / 8;
		float ly = mod(px.y, 16.0);
		float jag = floor(vnoise(vec2(px.x * 0.33, 3.7)) * 4.0) + floor(hash(vec2(floor(px.x / 2.0), 9.1)) * 1.6);
		float d = float(fidx - 1) * 16.0 + ly - jag;
		float H = float(ftot) * 16.0;
		int topmat = int(texel(t - vec2(0.0, float(fidx))).r * 255.0 + 0.5);
		int me = int(tx.r * 255.0 + 0.5);
		// what the face shows here: the turf overhanging it, its foot, a stair, or bare rock under a dripping lip.
		// One ground painting and one rock are worked out for all of them (every further copy costs seconds of building)
		int part = d < 0.0 ? 0 : (d > H - 2.0 - floor(vnoise(vec2(px.x * 0.4, 11.0)) * 3.0) ? 1 : (is_path(me) ? 2 : 3));
		float drip = 2.0 + floor(hash(vec2(floor(px.x / 2.0), 4.4)) * 3.5);
		int gid = part == 1 || part == 2 ? me : topmat;
		vec3 g = tex_of(gid, px);
#ifdef WILD
		if (th >= 7) g = dye(g, gid);
#endif
		if (part == 0) c = d > -2.0 ? g * 1.18 : g;
		else if (part == 1) c = g * 0.62;
		else if (part == 2) {
			c = stairs(px, d, g);
#ifdef WILD
			if (th >= 7) c = mix(c, w_c[9] * lum(c) * 2.0, 0.7);
#endif
		} else if (d < drip && !is_path(topmat)) c = g * (0.78 - 0.08 * d);
		else { rkk = 1.0; rkp = px; rkd = d; rkh = H; }
		done = true;
	}
	if (!done) {
		vec2 w = warp(px);      // the ragged edge is worked out once; everything near by is looked up through the same raggedness
		id = mat_at(w);
		c = tex_of(id, px);
		if (detail > 0.5 && !is_water(id)) c = ground_detail(c, id, px, zone);
		if (!is_water(id)) {
			if (zone == 6) {
				// Scarlet Dunes: long dune ripples, golden sand bleeding into great fields of crimson sand
				float rn = vnoise(px * 0.0035 + vec2(17.0, 3.0)) * 0.7 + vnoise(px * 0.011) * 0.3;
				c = mix(c, c * vec3(1.02, 0.58, 0.46), smoothstep(0.52, 0.74, rn) * 0.62);
				float rip = sin(px.x * 0.06 + px.y * 0.21 + vnoise(px * 0.02) * 4.0);
				c *= 0.95 + 0.07 * step(0.75, rip) - 0.05 * step(rip, -0.85);
			}
			if (zone == 0 && is_path(id) && wet > 0.0) {
				// wet cobblestones: darker stone, cold sky glints and puddles that catch the light
				c *= 1.0 - 0.2 * wet;
				float pud = vnoise(px * 0.05 + 7.0);
				if (pud > 0.68) c = mix(c, c * vec3(0.7, 0.78, 0.98) + vec3(0.03, 0.04, 0.07), wet * 0.7);
				if (hash(floor(px / 2.0) + floor(TIME * 0.8)) > 0.988) c += vec3(0.2, 0.22, 0.3) * wet;
			}
		}
		// what lies two pixels off on each side, and a little further
		int nw = 0, np = 0;
		bool edge = false, below = false, moist = false;
		for (int i = 0; i < 8 * once; i++) {
			vec2 o = way(i);
			int m = mat_at(w + (i < 4 ? o * 2.0 : o * 5.0 + (i % 4 < 2 ? vec2(o.y, 0.0) : vec2(0.0, o.x))));
			if (i < 4) {
				if (m != id) edge = true;
				if (is_water(m)) nw++;
				if (is_path(m)) { np++; if (i == 1) below = true; }
			}
			if (is_water(m)) moist = true;
		}
		if (th == 2 && id == 18) {
			// rivers of fire: a dark crust adrift on the melt, cracking open as it moves
			vec2 lp = floor(px / 2.0) * 2.0;
			vec2 fl = lp + vec2(TIME * 5.0, TIME * 2.6);
			vec2 wv = vec2(vnoise(lp * 0.02 + TIME * 0.05), vnoise(lp * 0.02 + 31.0)) * 30.0;
			float n5 = vnoise((fl + wv) * 0.045) * 0.65 + vnoise((fl + wv) * 0.13) * 0.35;
			float rim = 0.0;
			for (int i = 0; i < 12 * once; i++) {
				if (mat_at(w + way(i) * float(i / 4 + 1) * 4.0) != 18) { rim = 1.0 - float(i / 4) / 3.0; break; }
			}

			float heat = clamp(n5 * 1.5 - 0.22 + rim * 0.38 + 0.08 * sin(TIME * 1.3 + lp.x * 0.02), 0.0, 1.0);
			float q5 = floor(heat * 6.0) / 6.0;
			c = mix(vec3(0.26, 0.05, 0.04), vec3(0.86, 0.22, 0.05), smoothstep(0.1, 0.5, q5));
			c = mix(c, vec3(1.0, 0.58, 0.12), smoothstep(0.45, 0.75, q5));
			c = mix(c, vec3(1.0, 0.92, 0.5), smoothstep(0.78, 1.0, q5));
			if (edge) c = vec3(1.0, 0.8, 0.3);
			c *= inv;
		} else if (is_water(id)) {
			// Water that reads as water (SpriteCook recipe): deep and dark away from the shore, a lighter
			// shallow band that mirrors the sky, the far (north) bank mirrored dark into it, a creeping
			// waterline with lapping dashes, glints, and lily pads drifting in calm water.
			float shore = 99.0;
			bool open_sea = zone == 13;
			for (int i = 0; i < (open_sea ? 0 : 20 * once); i++) {
				float d = float(i / 4 + 1) * 5.0;
				if (!is_water(mat_at(w + way(i) * d))) { shore = d; break; }
			}

			float north_bank = 0.0;
			for (int r = 1; r <= (open_sea ? 0 : 4 * once); r++) {
				if (!is_water(mat_at(w + vec2(0.0, -float(r) * 4.0)))) { north_bank = 1.0 - float(r - 1) / 4.0; break; }
			}
			float deep = smoothstep(4.0, 26.0, shore);
			vec3 shallow = c * 1.28 + vec3(0.03, 0.05, 0.06);
			vec3 abyss = c * 0.62 + vec3(0.0, 0.01, 0.03);
			c = mix(shallow, abyss, deep);
#ifdef WILD
			if (th >= 7) {
				float wl = lum(c);
#if FX == 7
					// the springs of Prismere: rust and gold at the rim, then green, then a blue without a bottom
					float sh7 = shore + (vnoise(px * 0.05) - 0.5) * 7.0;
					vec3 r7 = sh7 < 6.0 ? vec3(0.80, 0.40, 0.18) : (sh7 < 11.0 ? vec3(0.93, 0.70, 0.26) : (sh7 < 17.0 ? vec3(0.50, 0.78, 0.40) : (sh7 < 24.0 ? vec3(0.22, 0.72, 0.68) : vec3(0.10, 0.42, 0.70))));
					c = mix(c, r7 * (0.80 + 0.9 * wl), 0.88);
#else
				c = mix(c, w_wat.rgb * (0.55 + 1.5 * wl), w_wat.a);
#endif
			}
#endif

			// salt water: the sea round the coast and beyond it, blending smoothly from the shallows out
			bool salt = open_sea || (th >= 3 && th <= 5) || zone == 12 || (id == 19 && zone != 9);
			float sd = 1.0;
			if (!open_sea) {
				// how much of the neighbourhood is deep: a soft edge between the two waters
				sd = 0.0;
				for (int j = 0; j < 16 * once; j++) {
					float an = float(j / 2) * 0.785;
					int m1 = mat_at(px + vec2(cos(an), sin(an)) * (j % 2 == 0 ? 30.0 : 74.0));
					if (m1 == 19) { sd += j % 2 == 0 ? 0.07 : 0.055; if (zone != 9 && j % 2 == 1) salt = true; }
				}

			}
			if (salt) {
				vec3 sw = sea(px, clamp(sd, 0.0, 1.0));
				if (th >= 3 && th <= 5) {
					// warm shallows: turquoise over white sand, the light net dancing on the bottom
					float shl = 1.0 - smoothstep(0.35, 0.95, sd);
					vec2 cp = floor(px / 2.0) * 2.0 * 0.06;
					cp += (vec2(vnoise(cp * 0.55 + TIME * 0.12), vnoise(cp * 0.55 + 20.0 - TIME * 0.1)) - 0.5) * 5.0;
					float net = abs(sin(cp.x + sin(cp.y * 1.2 + TIME * 0.7)) * sin(cp.y + sin(cp.x * 1.1 - TIME * 0.6)));
					vec3 tq = mix(vec3(0.16, 0.62, 0.66), vec3(0.42, 0.86, 0.80), 0.35 + 0.65 * vnoise(px * 0.016)) + vec3(0.09, 0.10, 0.08) * step(net, 0.05 + 0.05 * vnoise(cp * 0.3));
					sw = mix(sw, tq, shl * (th == 5 ? 0.86 : (th == 4 ? 0.62 : 0.42)));
				}
				c = mix(c, sw, smoothstep(2.0, 14.0, shore));
				// surf: two slow lines of foam rolling in
				if (shore < 26.0) {
					float sf = sin(shore * 0.32 + TIME * 1.1 + vnoise(px * 0.03) * 5.0);
					if (sf > 0.86 && hash(floor(px / 2.0)) > 0.3) c = mix(c, vec3(0.80, 0.88, 0.90), 0.55);
				}
			}
			// the bank above throws its dark reflection, rows shifted by whole pixels as the water moves
			float wob = floor(sin(px.y * 0.6 + TIME * 1.3) * 1.5);
			c = mix(c, c * vec3(0.55, 0.62, 0.6), north_bank * 0.6 * step(0.5, fract((px.x + wob) * 0.25 + 0.3) + 0.4));
			// slow ripple bands
			vec2 g = floor(px / 3.0);
			float b = sin(g.x * 0.21 + g.y * 0.35 + TIME * 1.6) * sin(g.y * 0.17 - TIME * 1.1);
			if (!salt) c += smoothstep(0.78, 1.0, b) * 0.07 * (1.0 - deep * 0.5);
			// glints
			if (hash(g + floor(TIME * 2.0)) > 0.996) c += mix(vec3(0.32, 0.34, 0.36), vec3(0.5, 0.1, 0.12), night_k);
			// the cursed swamp: the water holds a red reflection
			if (zone == 4) c = mix(c, c * vec3(1.5, 0.55, 0.55) + vec3(0.05, 0.0, 0.0), 0.35 + 0.15 * sin(px.x * 0.05 + px.y * 0.08 + TIME * 0.6));
			// lapping dashes along the waterline
			if (shore <= 5.0) {
				float lap = sin(px.x * 0.45 + px.y * 0.3 - TIME * 2.2 + hash(floor(px / 7.0)) * 6.0);
				if (lap > 0.82 && mod(px.y, 2.0) < 1.0) c = mix(c, vec3(0.78, 0.84, 0.86), 0.55);
				if (edge && !(nw == 4)) c = mix(c, vec3(0.2, 0.17, 0.13), 0.5);
			}
			// lily pads in calm, middling water (swamp, forest, hollow, japan)
			if ((zone == 4 || zone == 1 || zone == 5 || zone == 7) && shore > 8.0 && shore < 30.0) {
				vec2 lc = floor(px / 14.0);
				if (hash(lc + 3.1) > 0.82) {
					vec2 o = lc * 14.0 + 3.0 + floor(vec2(hash(lc + 1.0), hash(lc + 2.0)) * 6.0) + vec2(floor(sin(TIME * 0.5 + lc.x) * 1.0), 0.0);
					vec2 q = (px - o) / vec2(4.0, 3.0);
					float rr = dot(q, q);
					if (rr < 1.0 && !(q.x > 0.1 && abs(q.y) < 0.25)) {
						c = rr > 0.65 ? vec3(0.12, 0.24, 0.14) : vec3(0.25, 0.45, 0.25) * (0.85 + 0.3 * step(q.y, -0.2));
						if (hash(lc + 9.0) > 0.7 && length(q - vec2(-0.2, -0.1)) < 0.35) c = vec3(0.92, 0.9, 0.95);
					}
				}
			}
		} else if (is_path(id) && edge && !(np == 4)) {
			c *= 0.72;
		} else if (!is_water(id) && moist) {
			// muddy riverbank: wet brown earth, an ochre rim right at the water, ragged into the grass
			bool near = nw > 0;
			vec3 mud = vec3(0.24, 0.17, 0.11) * (0.8 + 0.4 * hash_t(floor(px / 2.0)));
			if (near) mud = mix(mud, vec3(0.42, 0.27, 0.13), 0.55);
			float k = near ? 0.9 : 0.55 + 0.35 * step(0.45, vn_t(px * 0.35));
			if (id == 2 || id == 14) { mud = mix(mud, vec3(0.2, 0.19, 0.25), 0.5); k *= 0.8; }
			c = mix(c, mud, k);
		} else if (!is_path(id) && !is_water(id) && below) {
			c *= 1.06;
		} else if (edge) {
			c *= 0.9;
		}
#ifndef WILD
		if (zone == 8 && !is_water(id) && !is_path(id) && !(th == 2 && id == 10)) {
			// Ashen Reach: the basalt is split by veins of molten rock that pulse and breathe heat
			c *= 1.22;
			vec2 jp = floor(px / 2.0) * 2.0;
			vec2 q = jp + vec2(vnoise(jp * 0.02) - 0.5, vnoise(jp * 0.02 + 40.0) - 0.5) * 36.0
				+ vec2(hash(floor(jp / 4.0)) - 0.5, hash(floor(jp / 4.0) + 5.0) - 0.5) * 3.0;
			float r1 = abs(vnoise(q * 0.009) - 0.5);
			float r2 = abs(vnoise(q * 0.021 + 17.0) - 0.5);
			float fade = smoothstep(0.3, 0.55, vnoise(px * 0.003 + 3.0));
			float w1 = (0.006 + 0.008 * vnoise(px * 0.04)) * fade;
			float w2 = (0.004 + 0.006 * vnoise(px * 0.06 + 2.0)) * fade * step(0.45, vnoise(px * 0.005 + 9.0));
			float crack = max(1.0 - smoothstep(w1 * 0.55, w1, r1), 1.0 - smoothstep(w2 * 0.55, w2, r2));
			float halo = max(1.0 - smoothstep(w1, w1 * 4.5, r1), (1.0 - smoothstep(w2, w2 * 4.5, r2)) * step(0.0005, w2)) * fade;
			float flow = 0.5 + 0.5 * sin(px.x * 0.07 + px.y * 0.05 - TIME * 1.4 + vnoise(px * 0.03) * 6.0);
			vec3 ember = vec3(0.55, 0.12, 0.03) + vec3(0.45, 0.42, 0.12) * flow;
			c = mix(c, c * 0.55 + vec3(0.2, 0.05, 0.02), halo * 0.65);
			vec3 inv8 = vec3(1.0) / max(amb, vec3(0.25));
			if (crack > 0.5) {
				c = ember * mix(vec3(1.0), inv8, 0.85);
				if (crack < 0.8) c *= 0.6;   // dark cooling crust at the lip
			} else if (halo > 0.3) {
				c += vec3(0.16, 0.04, 0.01) * halo * mix(vec3(1.0), inv8, 0.6);
			}
		}
#endif
		if (grass > 0.5 && detail > 0.5 && !is_water(id)) {
			vec4 tg = tall_grass(px, SCREEN_UV * scr, zone);
			if (tg.a > 0.0) c = tg.rgb;
			else if (is_grassy(id)) c *= 0.92;   // the earth between the blades sits in their shade
		}
#ifdef ISLE
		if (zone == 12 && !is_water(id) && !is_path(id)) {
			// Ys-Maren breathes: threads of cold light run through the turf and sparks wake and die in it
			vec3 inv12 = mix(vec3(1.0), vec3(1.0) / max(amb, vec3(0.25)), 0.8);
			float vein = abs(vnoise(floor(px / 2.0) * 0.022 + 60.0) - 0.5);
			float pulse = 0.5 + 0.5 * sin(TIME * 0.8 + vnoise(px * 0.006) * 12.0);
			if (id != 6 && vein < 0.010) c = mix(c, vec3(0.18, 0.72, 0.66) * inv12, 0.22 + 0.40 * pulse);
			float sp12 = hash(floor(px / 2.0) + 71.0);
			if (id != 6 && sp12 > 0.9962) c = mix(c, (sp12 > 0.9982 ? vec3(0.55, 1.0, 0.92) : vec3(0.72, 0.52, 1.0)) * inv12, smoothstep(0.1, 1.0, sin(TIME * 1.1 + sp12 * 9000.0)));
		}
#endif
#ifdef WILD
		if (th >= 7 && !is_water(id)) c = wild(c, id, px, inv) * (edge ? 0.93 : 1.0);
#endif
#ifdef ISLE
		if (th > 0 && !is_water(id)) {
			float a1 = vnoise(px * 0.006 + 40.0);
			vec2 h2 = floor(px / 2.0);
			float sp6 = hash(h2 + 71.0);
			if (th == 1 && id == 8) {
				// bare ice: pale and dark sheets, long hairline cracks, a sheen that slides as one walks
				float sh = vnoise(px * 0.014) * 0.7 + vnoise(px * 0.05) * 0.3;
				c = mix(vec3(0.36, 0.60, 0.76), vec3(0.72, 0.89, 0.97), floor(smoothstep(0.3, 0.75, sh) * 7.0 + 0.6 * hash(h2)) / 7.0);
				vec2 cq = h2 * 2.0 + (vec2(vnoise(h2 * 0.05), vnoise(h2 * 0.05 + 9.0)) - 0.5) * 40.0;
				float ck = min(abs(vnoise(cq * 0.013 + 4.0) - 0.5), abs(vnoise(cq * 0.024 + 60.0) - 0.5));
				float cm = smoothstep(0.50, 0.66, vnoise(px * 0.007 + 90.0));
				if (ck < 0.0055 * cm) c = mix(c, vec3(0.93, 0.98, 1.0), 0.6); else if (ck < 0.015 * cm) c *= 0.92;
				float gl = sin((px.x + px.y * 0.6) * 0.03 - player.x * 0.02 - player.y * 0.012);
				c += vec3(0.10, 0.11, 0.12) * smoothstep(0.86, 1.0, gl);
				if (edge) c = mix(c, vec3(0.93, 0.97, 1.0), 0.7);
			} else if (th == 3 && is_grassy(id)) {
				c = mix(c, c * vec3(0.80, 1.16, 0.74) + vec3(0.0, 0.02, 0.0), 0.8) * (0.88 + 0.24 * a1);
				if (sp6 > 0.9965) c = mix(c, vec3(0.95, 0.35, 0.55), 0.9); else if (sp6 > 0.995) c = mix(c, vec3(0.7, 0.45, 0.95), 0.9);
			} else if (th == 4) {
				if (is_grassy(id)) {
					// a land in one long golden afternoon
					float lu = dot(c, vec3(0.3, 0.59, 0.11));
					c = mix(c, vec3(1.12, 0.98, 0.44) * lu * 1.42, 0.28 + 0.42 * smoothstep(0.35, 0.75, a1));
					if (sp6 > 0.975) c = mix(c, sp6 > 0.989 ? vec3(0.96, 0.78, 0.28) : vec3(0.86, 0.52, 0.16), 0.85);
				} else if (is_path(id)) c = mix(c, vec3(0.84, 0.76, 0.62) * (0.42 + dot(c, vec3(0.5))), 0.5);
			} else if (th == 5) {
				if (id == 6 || id == 15) c = mix(c, vec3(0.97, 0.90, 0.76) * (0.60 + dot(c, vec3(0.24))), id == 6 ? 0.75 : 0.4);
				else if (is_grassy(id)) c = mix(c, c * vec3(0.9, 1.2, 0.85), 0.7);
			} else if (th == 6 && is_grassy(id)) {
				float lu = dot(c, vec3(0.3, 0.59, 0.11));
				c = mix(c, vec3(0.80, 0.84, 1.0) * lu, 0.55) * (0.80 + 0.28 * a1);
				// spider lilies: they flower where somebody lies
				float cl = vnoise(px * 0.03 + 8.0);
				if (sp6 > 0.9985 - 0.03 * smoothstep(0.62, 0.85, cl)) c = mix(c, vec3(0.82, 0.10, 0.14) * mix(vec3(1.0), inv, 0.4), 0.9);
			}
		}
#endif
#ifdef HOME
		// ---- seasons (temperate zones only)
		bool temper = th == 0 && (zone == 0 || zone == 1 || zone == 3 || zone == 4 || zone == 7 || zone == 11);
		if (temper && !is_water(id) && (s_aut + s_snow + s_spr) > 0.001) {
			float lum = dot(c, vec3(0.3, 0.59, 0.11));
			if (s_aut > 0.0) {
				if (is_grassy(id)) c = mix(c, vec3(1.0, 0.72, 0.36) * lum * 1.75, s_aut * 0.62);
				// fallen leaves: little orange, red and gold flecks, thicker under the woods
				float lf = hash(floor(px / 2.0) + 3.7);
				if (lf > 0.955 - (zone == 1 ? 0.04 : 0.0)) {
					float hv = hash(floor(px / 2.0) + 9.1);
					vec3 leafc = hv < 0.4 ? vec3(0.86, 0.42, 0.12) : (hv < 0.7 ? vec3(0.66, 0.18, 0.1) : vec3(0.88, 0.7, 0.22));
					c = mix(c, leafc, s_aut * 0.9);
				}
			}
			if (s_spr > 0.0 && is_grassy(id)) {
				c = mix(c, c * vec3(0.92, 1.2, 0.86) + vec3(0.0, 0.025, 0.0), s_spr);
				// wildflowers everywhere: pink, white, yellow and blue dots in clumps
				float clump = vnoise(px * 0.04 + 11.0);
				float fl = hash(floor(px / 2.0) + 17.3);
				if (fl > 0.985 - clump * 0.05) {
					float hv = hash(floor(px / 2.0) + 4.4);
					vec3 fc = hv < 0.3 ? vec3(1.0, 0.62, 0.8) : (hv < 0.55 ? vec3(1.0, 0.97, 0.9) : (hv < 0.8 ? vec3(1.0, 0.88, 0.3) : vec3(0.55, 0.7, 1.0)));
					c = mix(c, fc, s_spr);
				}
			}
			if (s_snow > 0.0) {
				// drifts: deep snow on the meadows, trodden slush on the roads
				float cov = vnoise(px * 0.025) * 0.55 + vnoise(px * 0.11) * 0.3 + vnoise(px * 0.5) * 0.15;
				cov = smoothstep(0.62 - s_snow * 0.62, 0.78 - s_snow * 0.5, cov);
				if (is_path(id)) cov *= 0.55;
				vec3 snowc = vec3(0.86, 0.9, 0.98) * (0.9 + 0.1 * vnoise(px * 0.3));
				snowc = mix(snowc, snowc * vec3(0.78, 0.84, 0.98), 0.5 * vnoise(px * 0.07 + 5.0));   // cold blue hollows
				if (hash(floor(px) + floor(TIME * 0.7)) > 0.997) snowc += vec3(0.25);              // glitter
				c = mix(c, snowc, cov * smoothstep(0.0, 0.6, s_snow));
			}
		}
#endif
		// ---- level edges outside the cliff faces
		if (!is_water(id)) {
			lv = lvl_at(px);
			lx = mod(px.x, 16.0);
			lyy = mod(px.y, 16.0);
			lw = rel(lvl_at(px + vec2(-16.0, 0.0)), lv);
			le = rel(lvl_at(px + vec2(16.0, 0.0)), lv);
			ln = rel(lvl_at(px + vec2(0.0, -16.0)), lv);
			ls = rel(lvl_at(px + vec2(0.0, 16.0)), lv);
			fw = face_at(t + vec2(-1.0, 0.0)) > 0;
			fe = face_at(t + vec2(1.0, 0.0)) > 0;
			// plateau sides: a rock wall seen edge-on, with a ragged grass lip spilling over its top
			lipc = c * vec3(1.12, 1.15, 1.04);
			dark = c * vec3(0.42, 0.46, 0.5);
			if (lw < lv && !fw) {
				float wob = floor(vnoise(vec2(5.7, px.y * 0.35)) * 4.0) + floor(hash(vec2(9.0, floor(px.y / 2.0))) * 1.6);
				float wd = 13.0 + wob;
				if (lx < wd - 3.0) {
					rkk = (0.62 + 0.05 * lx) * (lx < 1.0 ? 0.55 : 1.0); rkp = vec2(px.x * 1.4, px.y); rkd = 4.0 + (wd - lx) * 1.4; rkh = 22.0;
				} else if (lx < wd - 2.0) c = dark;
				else if (lx < wd) c = lipc;
			}
			if (le < lv && !fe) {
				float wob = floor(vnoise(vec2(8.3, px.y * 0.35)) * 4.0) + floor(hash(vec2(4.0, floor(px.y / 2.0))) * 1.6);
				float wd = 13.0 + wob;
				float rx = 15.0 - lx;
				if (rx < wd - 3.0) {
					rkk = (0.55 + 0.05 * rx) * (rx < 1.0 ? 0.55 : 1.0); rkp = vec2(px.x * 1.4, px.y); rkd = 4.0 + (wd - rx) * 1.4; rkh = 22.0;
				} else if (rx < wd - 2.0) c = dark;
				else if (rx < wd) c = lipc;
			}
		}
	}
	if (rkk > 0.0) {
		vec3 rc = rock(rkp, rkd, rkh, zone);
#ifdef WILD
		if (th >= 7) {
			rc = lum(rc) / max(lum(rock_base(zone)), 0.1) * w_rock;
#if FX == 5
			rc *= mix(vec3(0.74, 0.62, 0.60), vec3(1.22, 1.24, 1.26), hash(vec2(floor((rkd + vnoise(px * 0.05) * 5.0) / 6.0), 2.0)));
#endif
			if (w_vein.w > 0.0 && abs(vnoise(px * 0.045 + 8.0) - 0.5) < 0.022) rc = mix(rc, w_vein.rgb * inv, 0.55);
		}
#endif
		c = rc * rkk;
	}
	if (!done) {
		if (!is_water(id)) {
			// north rim: a ragged turf edge, brightly lit on top; the lower ground behind it sits in its shadow
			if (ln < lv) {
				float wob = floor(vnoise(vec2(px.x * 0.3, 2.9)) * 3.0) + floor(hash(vec2(floor(px.x / 2.0), 5.0)) * 1.6);
				if (is_path(id)) { if (lyy < 9.0) c = stairs(px, lyy + 3.0, c); }
				else if (lyy < wob) c *= 0.6;
				else if (lyy < wob + 1.0) c = dark;
				else if (lyy < wob + 4.0) c = lipc * 1.05;
			}
			if (ls < lv && face_at(t + vec2(0.0, 1.0)) == 0) {
				// a plateau's southern edge that has no cliff (a gentle slope): just a soft bevel
				if (lyy > 13.0) c *= 0.86;
			}
			if (ls > lv && face_at(t + vec2(0.0, 1.0)) == 0) {
				// ground just behind (north of) a rise sits in its shade
				c *= 0.6 + 0.4 * smoothstep(16.0, 4.0, lyy);
			}
			// low ground beside a plateau: soft cast shadow
			if (lw > lv && !fw) c *= 0.58 + 0.42 * smoothstep(0.0, 10.0, lx);
			if (le > lv && !fe) c *= 0.7 + 0.3 * smoothstep(0.0, 7.0, 16.0 - lx);
			// shadow pooled at the foot of a cliff face
			int fu = face_at(t + vec2(0.0, -1.0));
			if (fu > 0 && fu % 8 == fu / 8) c *= 0.66 + 0.34 * smoothstep(0.0, 10.0, lyy);
			// higher ground is a touch brighter: reads as height at a glance
			c *= vec3(1.0 + 0.04 * float(lv % 3), 1.0 + 0.035 * float(lv % 3), 1.0 + 0.018 * float(lv % 3));
		}
	}
	COLOR = vec4(c, 1.0);
}

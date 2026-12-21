shader_type canvas_item;
// Pixel-art room transitions: 0 iris (a ring closing on the hero), 1 Bayer dither (2x2 blocks going black
// in a fixed 8x8 order), 2 diamonds growing in a diagonal wave. p: 0 clear -> 1 black.
uniform float p = 0.0;
uniform int mode = 0;
uniform vec2 center = vec2(0.5);      // in UV
uniform vec2 scr = vec2(480.0, 270.0);
uniform vec4 col : source_color = vec4(0.02, 0.0, 0.01, 1.0);

float bayer8(vec2 c) {
	int x = int(mod(c.x, 8.0));
	int y = int(mod(c.y, 8.0));
	int M[64] = int[](0,32,8,40,2,34,10,42, 48,16,56,24,50,18,58,26, 12,44,4,36,14,46,6,38, 60,28,52,20,62,30,54,22,
		3,35,11,43,1,33,9,41, 51,19,59,27,49,17,57,25, 15,47,7,39,13,45,5,37, 63,31,55,23,61,29,53,21);
	return (float(M[y * 8 + x]) + 0.5) / 64.0;
}

void fragment() {
	vec2 px = floor(UV * scr / 2.0) * 2.0;          // 2x2 blocks: stays pixel-art at any size
	float a = 0.0;
	vec4 outc = vec4(0.0);
	if (mode == 0) {
		vec2 c = center * scr;
		float maxr = length(scr) * 0.62;
		float r = (1.0 - p) * maxr;
		float d = length(px - c);
		a = step(r, d);
		// a thin crimson rim just inside the closing ring
		float rim = step(r - 2.0, d) * (1.0 - a) * step(0.02, p) * step(p, 0.98);
		outc = mix(vec4(0.0), col, a) + vec4(0.45, 0.04, 0.06, 1.0) * rim;
	} else if (mode == 1) {
		a = step(bayer8(px / 2.0), p * 1.02);
		outc = vec4(col.rgb, a);
	} else {
		float cell = 16.0;
		vec2 g = floor(px / cell);
		vec2 l = (px - g * cell) / cell - 0.5;
		float wave = (g.x + g.y) / (scr.x / cell + scr.y / cell);
		float s = clamp(p * 2.0 - wave, 0.0, 1.0);
		a = step(abs(l.x) + abs(l.y), s * 1.02);
		outc = vec4(col.rgb, a);
	}
	COLOR = outc;
}

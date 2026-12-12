shader_type canvas_item;
// Title painting brought to life: rippling lake, flowing waterfall, flickering windows.
uniform sampler2D mask : filter_linear;
uniform float t = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 m = texture(mask, uv);
	vec4 col = texture(TEXTURE, uv);
	// waterfall: two-phase flow so it never jumps
	if (m.b > 0.02) {
		float a = fract(t * 0.45);
		float b = fract(t * 0.45 + 0.5);
		vec4 c1 = texture(TEXTURE, uv - vec2(0.0, a * 60.0 * px.y));
		vec4 c2 = texture(TEXTURE, uv - vec2(0.0, b * 60.0 * px.y));
		vec4 f = mix(c1, c2, abs(2.0 * a - 1.0));
		col = mix(col, f, m.b);
	}
	// lake: horizontal ripple bands + glints
	if (m.r > 0.02) {
		float row = floor(uv.y / px.y / 2.0);
		float d = sin(row * 0.55 + t * 2.2) * 1.2 + sin(row * 0.21 - t * 1.4) * 0.8;
		vec4 w = texture(TEXTURE, uv + vec2(d * px.x * 1.6, 0.0));
		float lum = dot(w.rgb, vec3(0.3, 0.59, 0.11));
		float g = step(0.985, hash(vec2(floor(uv.x / px.x / 3.0), row) + floor(t * 3.0))) * smoothstep(0.35, 0.7, lum);
		w.rgb += g * vec3(1.0, 0.8, 0.5) * 0.6;
		col = mix(col, w, m.r);
	}
	// windows and torches breathe
	if (m.g > 0.02) {
		vec2 cell = floor(uv / px / 6.0);
		float ph = hash(cell) * 40.0;
		float fl = 0.82 + 0.18 * sin(t * (5.0 + hash(cell + 3.0) * 6.0) + ph) * sin(t * 2.3 + ph);
		col.rgb = mix(col.rgb, col.rgb * (1.0 + 0.35 * fl) + vec3(0.12, 0.06, 0.0) * fl, m.g);
	}
	COLOR = col;
}

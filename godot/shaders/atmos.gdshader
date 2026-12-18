shader_type canvas_item;
uniform vec2 scr = vec2(480.0, 270.0);   // the viewport size (wider on phones)
render_mode blend_premul_alpha;
// World-space atmosphere over the pixel viewport: drifting volumetric fog, slanted light
// shafts through the canopy and moving leaf shadows. Pixel-snapped to the 480x270 grid.
uniform vec2 cam = vec2(0.0);
uniform float fog = 0.0;
uniform float rays = 0.0;
uniform float dapple = 0.0;
uniform vec4 fog_col : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec4 ray_col : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float aurora = 0.0;           // Frostfang Reach: faint red aurora curtains drifting over the night snow
uniform float storm = 0.0;            // Scarlet Dunes: red sandstorm walls

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.07 + 13.1; a *= 0.5; } return v; }

void fragment() {
	vec2 sp = floor(UV * scr);
	vec2 w = sp + floor(cam);
	float t = TIME;
	// fog: two layers drifting at different speeds = depth
	float f1 = fbm(w * 0.012 + vec2(t * 0.05, t * 0.012));
	float f2 = fbm(w * 0.025 + vec2(-t * 0.08, t * 0.03) + 40.0);
	float fa = smoothstep(0.38, 0.85, f1 * 0.65 + f2 * 0.45) * fog;
	fa = floor(fa * 10.0) / 10.0;            // banded, pixel-art fog
	// light shafts
	float band = w.x * 0.62 + w.y * 0.38;
	float shaft = smoothstep(0.55, 0.95, noise(vec2(band * 0.018 + t * 0.03, 0.5)));
	shaft *= smoothstep(0.35, 0.75, fbm(vec2(band * 0.01, w.y * 0.004 - t * 0.02)));
	float ra = floor(shaft * rays * 0.38 * 8.0) / 8.0;
	// leaf dapple
	float d = fbm(w * 0.05 + vec2(sin(t * 0.4) * 0.6, cos(t * 0.33) * 0.5));
	float da = step(0.56, d) * dapple * 0.22;
	vec3 rgb = fog_col.rgb * fa * 0.7 + ray_col.rgb * ra;
	float al = fa * 0.7 + da;
	if (aurora > 0.0) {
		// curtains: vertical streaks whose height wanders, screen-locked high and world-locked sideways
		float cx = w.x * 0.012 + t * 0.05;
		float band = sin(cx * 2.3 + sin(cx * 0.7 + t * 0.2) * 2.0) * 0.5 + 0.5;
		float top = 0.2 + 0.18 * sin(cx * 1.3 + t * 0.15);
		float yv = UV.y;
		float cur = smoothstep(top - 0.12, top, yv) * (1.0 - smoothstep(top + 0.05, top + 0.42, yv));
		float streak = 0.55 + 0.45 * step(0.5, fract(w.x * 0.25));
		float aa = floor(band * cur * streak * aurora * 10.0) / 10.0 * 0.6;
		vec3 ac = mix(vec3(0.85, 0.1, 0.16), vec3(0.42, 0.06, 0.2), smoothstep(0.0, 1.0, yv / max(top + 0.3, 0.01)));
		rgb += ac * aa;
		al += aa * 0.6;
	}
	if (storm > 0.0) {
		// a wall of red sand rolling across the screen, banded like the fog
		float s1 = fbm(w * 0.008 + vec2(-t * 0.45, t * 0.05));
		float s2 = fbm(w * 0.03 + vec2(-t * 1.6, 0.0) + 9.0);
		float sa = floor(smoothstep(0.25, 0.8, s1 * 0.7 + s2 * 0.4) * storm * 0.75 * 8.0) / 8.0;
		rgb = mix(rgb, vec3(0.62, 0.24, 0.14) * 0.75, sa);
		al = mix(al, 1.0, sa);
	}
	COLOR = vec4(rgb, al);
}

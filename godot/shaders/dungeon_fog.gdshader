shader_type canvas_item;
// Slow banks of underground haze above everything; lit by the torches, swallowed by the dark.
uniform vec2 size = vec2(1152.0, 832.0);
uniform vec4 tint : source_color = vec4(0.6, 0.6, 0.7, 1.0);
uniform float strength = 0.2;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 3; i++) { v += a * vnoise(p); p *= 2.03; a *= 0.5; } return v / 0.875; }
void fragment() {
	vec2 px = floor(UV * size / 2.0) * 2.0;
	float n = fbm(px * vec2(0.008, 0.014) + vec2(TIME * 0.025, TIME * 0.006));
	n = n * 0.75 + 0.25 * vnoise(px * 0.02 - vec2(TIME * 0.012, -TIME * 0.01));
	float a = smoothstep(0.42, 0.82, n) * strength;
	// a little dither so the bands stay pixel-crisp
	a *= 0.85 + 0.3 * step(0.5, hash(px + floor(TIME * 3.0)));
	COLOR = vec4(tint.rgb, a);
}

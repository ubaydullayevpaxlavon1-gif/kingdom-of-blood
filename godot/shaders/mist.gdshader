shader_type canvas_item;
// Drifting pixel mist for the title screen.
uniform float t = 0.0;
uniform vec4 tint : source_color = vec4(0.72, 0.66, 0.9, 1.0);
uniform float band_y = 0.5;
uniform float band_h = 0.1;
uniform float strength = 0.25;
uniform float speed = 0.01;
uniform float pix = 3.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; } return v; }

void fragment() {
	vec2 q = floor(UV * vec2(1920.0, 1080.0) / pix) * pix / vec2(1920.0, 1080.0);
	float b = 1.0 - smoothstep(0.0, band_h, abs(UV.y - band_y));
	float n = fbm(vec2(q.x * 6.0 + t * speed * 60.0, q.y * 14.0 + t * 0.05));
	float a = smoothstep(0.42, 0.8, n) * b * strength;
	COLOR = vec4(tint.rgb, a);
}

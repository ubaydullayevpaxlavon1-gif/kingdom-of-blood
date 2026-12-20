shader_type canvas_item;
render_mode blend_add, unshaded;
// Molten veins crawling under the lava's crust, a slow throb of heat; a cold glint on still water.
// TEXTURE is the 1/4-scale mask: r = lava, g = water.
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
void fragment() {
	vec4 m = texture(TEXTURE, UV);
	vec2 px = floor(UV * vec2(2048.0, 1536.0) / 2.0) * 2.0;
	float n1 = vnoise(px * 0.045 + vec2(TIME * 0.35, TIME * 0.12));
	float n2 = vnoise(px * 0.09 - vec2(TIME * 0.2, -TIME * 0.27));
	float vein = smoothstep(0.62, 0.8, n1 * 0.6 + n2 * 0.5);
	float throb = 0.55 + 0.45 * sin(TIME * 1.3 + px.x * 0.01);
	vec3 lava = vec3(1.0, 0.45, 0.08) * (vein * 0.9 + 0.12 * throb) * m.r;
	float g = step(0.985, vnoise(px * 0.2 + vec2(TIME * 0.6, 0.0))) * m.g;
	vec3 water = vec3(0.25, 0.55, 0.6) * (0.05 + 0.5 * g) * m.g;
	COLOR = vec4(lava + water, 1.0);
}

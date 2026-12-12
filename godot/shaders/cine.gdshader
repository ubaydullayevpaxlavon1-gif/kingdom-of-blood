shader_type canvas_item;
// Painting -> pixel-art: posterize, ordered dither, grade, vignette, grain.
uniform float levels = 14.0;
uniform float night = 0.0;
uniform float bright = 1.0;
uniform float fade = 1.0;
uniform float flash = 0.0;
uniform float t = 0.0;

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[y * 4 + x]) / 16.0 - 0.5;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 col = c.rgb * bright;
	// dark-fantasy grade
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(l) * vec3(1.05, 0.92, 0.82), 0.22);
	col = mix(col, col * vec3(0.45, 0.55, 0.95), night);
	col = pow(col, vec3(1.08));
	vec2 px = FRAGCOORD.xy;
	col += bayer(px) / levels;
	col = floor(col * levels + 0.5) / levels;
	COLOR = vec4(col * fade + flash, c.a);
}

shader_type canvas_item;
// Film finish for the loading paintings: warm-cold grade, soft vignette, gentle grain and a breath of flicker.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float fade = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// shadows lean cold, highlights lean ember
	c = mix(c, c * vec3(0.9, 0.95, 1.08), (1.0 - smoothstep(0.0, 0.45, l)) * 0.35);
	c = mix(c, c * vec3(1.1, 0.98, 0.86), smoothstep(0.5, 1.0, l) * 0.35);
	c = mix(vec3(l), c, 1.08);
	c = c * c * (3.0 - 2.0 * c) * 0.35 + c * 0.65;
	vec2 d = uv - 0.5;
	float v = smoothstep(0.95, 0.25, length(d * vec2(1.0, 1.25)));
	c *= mix(0.5, 1.0, v);
	c *= 1.12;
	c += (hash(floor(FRAGCOORD.xy / 2.0) + fract(TIME * 13.0) * 91.0) - 0.5) * 0.045;
	c *= 0.985 + 0.015 * sin(TIME * 37.0);
	c *= 1.0 - fade;
	COLOR = vec4(c, 1.0);
}

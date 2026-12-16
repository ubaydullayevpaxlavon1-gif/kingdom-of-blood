shader_type canvas_item;
// Tall-grass tuft: the quad's top edge sways in the wind; the root (local y = 0) stays planted.
// Lean and trampling come from the node's own skew / scale, set by scripts/tall_grass.gd.

void vertex() {
	float h = clamp(-VERTEX.y / 19.0, 0.0, 1.0);
	vec2 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float gust = sin(w.x * 0.011 + w.y * 0.019 - TIME * 1.2);
	float s = sin(TIME * 1.7 + w.x * 0.07 + w.y * 0.05) * 0.6 + gust * 0.9;
	VERTEX.x += s * h * 1.6;
}

uniform float s_aut = 0.0;
uniform float s_snow = 0.0;
uniform float s_spr = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(1.0, 0.7, 0.3) * lum * 1.7, s_aut * 0.75);
	c.rgb = mix(c.rgb, c.rgb * vec3(0.96, 1.12, 0.92), s_spr);
	float tip = smoothstep(0.55, 0.15, UV.y);
	c.rgb = mix(c.rgb, mix(vec3(lum) * vec3(0.8, 0.88, 0.86), vec3(0.9, 0.93, 1.0), tip), s_snow * 0.75);
	COLOR = c;
}

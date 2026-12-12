shader_type canvas_item;
// Water tiles: drifting light bands and sparkles over the painted tile.
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 w = floor(FRAGCOORD.xy / 3.0);
	float b = sin(w.x * 0.21 + w.y * 0.35 + TIME * 1.6) * sin(w.y * 0.17 - TIME * 1.1);
	c.rgb += smoothstep(0.75, 1.0, b) * 0.12;
	float s = fract(sin(dot(w, vec2(12.9898, 78.233)) + floor(TIME * 2.0)) * 43758.5453);
	c.rgb += step(0.995, s) * 0.35;
	COLOR = c;
}

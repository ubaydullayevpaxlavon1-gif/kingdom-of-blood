shader_type canvas_item;
// Tall things in a tilted-camera world: wind sway (base stays put, the top bends) plus fake perspective -
// the camera looks down at an angle, so everything with height leans away from the screen centre and
// grows a touch taller toward the top of the screen. Moving the camera makes the world parallax like 3D.
// Ground-cast sun shadows (Props.sun_col) are recognised by their colour and stay flat on the ground.
uniform float strength = 1.0;
uniform float lean = 1.0;
uniform float lean_y = 1.0;     // 0 for buildings: their sprite height is mostly roof depth, not real height
uniform float hcap = 999.0;     // cap the height that leans (roof back edges are far away, not high up)
uniform vec2 view = vec2(480.0, 270.0);
uniform vec2 player = vec2(-99999.0);   // world position of the hero: crowns and roofs in front of him turn see-through
varying vec2 wpos;
varying float infront;
void vertex() {
	infront = MODEL_MATRIX[3].y > player.y + 4.0 ? 1.0 : 0.0;
	float phase = MODEL_MATRIX[3].x * 0.05 + MODEL_MATRIX[3].y * 0.02;
	float h = clamp(-VERTEX.y / 40.0, 0.0, 1.0);
	float w = sin(TIME * 1.3 + phase) * 0.8 + sin(TIME * 2.9 + phase * 1.7) * 0.35;
	VERTEX.x += round(w * h * h * 2.2 * strength);
	bool shadow = COLOR.a < 0.99 && COLOR.r < 0.04 && abs(COLOR.b - 0.08) < 0.02;
	if (!shadow && lean > 0.0) {
		vec2 base_w = MODEL_MATRIX[3].xy;
		vec2 wv = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
		float hh = base_w.y - wv.y;
		if (hh > 0.5) {
			vec2 base_s = (CANVAS_MATRIX * vec4(base_w, 0.0, 1.0)).xy;
			vec2 d = clamp((base_s - view * 0.5) / (view * 0.5), vec2(-1.4), vec2(1.4));
			vec2 off = vec2(d.x * 0.26, d.y * 0.06 * lean_y) * min(hh, hcap) * lean;
			wv += round(off);
			VERTEX = (inverse(MODEL_MATRIX) * vec4(wv, 0.0, 1.0)).xy;
		}
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	if (infront > 0.5) {
		float d = length((wpos - (player + vec2(0.0, -10.0))) * vec2(1.0, 0.8));
		c.a *= mix(0.42, 1.0, smoothstep(12.0, 26.0, d));
	}
	COLOR = c;
}

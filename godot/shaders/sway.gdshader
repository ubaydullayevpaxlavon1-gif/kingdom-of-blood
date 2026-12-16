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
// SEASONS (NOSTRA-style: same map, the render engine changes the trees, the roofs and the light)
uniform float s_aut = 0.0;
uniform float s_snow = 0.0;
uniform float s_spr = 0.0;
uniform sampler2D smap : filter_nearest;   // world material map: B = zone * 16 + level
uniform vec2 stiles = vec2(0.0);
varying vec2 wpos;
varying float infront;
varying float temper;
varying float tseed;
void vertex() {
	infront = MODEL_MATRIX[3].y > player.y + 4.0 ? 1.0 : 0.0;
	temper = 0.0;
	tseed = fract(sin(dot(MODEL_MATRIX[3].xy, vec2(12.9898, 78.233))) * 43758.5453);
	if (stiles.x > 0.0) {
		vec2 tt = clamp(floor(MODEL_MATRIX[3].xy / 16.0), vec2(0.0), stiles - 1.0);
		int zn = int(texelFetch(smap, ivec2(tt), 0).b * 255.0 + 0.5) / 16;
		// Greenvale, Blackwood, Ironfang, the swamp, Sakura and the capital have seasons; the rest keep their curse
		temper = (zn == 0 || zn == 1 || zn == 3 || zn == 4 || zn == 7 || zn == 11) ? 1.0 : 0.0;
	}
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
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	bool shadow = COLOR.a < 0.99 && COLOR.r < 0.04 && abs(COLOR.b - 0.08) < 0.02;
	if (temper > 0.5 && !shadow && c.a > 0.5 && (s_aut + s_snow + s_spr) > 0.001) {
		vec2 tp = floor(UV / TEXTURE_PIXEL_SIZE);
		float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		bool leaf = c.g > c.r * 1.04 && c.g > c.b * 1.02;
		if (leaf && s_aut > 0.0) {
			// autumn: every tree picks its own colour - orange, rust red or gold
			vec3 hue = tseed < 0.4 ? vec3(1.0, 0.52, 0.14) : (tseed < 0.7 ? vec3(0.86, 0.26, 0.12) : vec3(0.98, 0.78, 0.24));
			vec3 f = hue * lum * 2.1;
			c.rgb = mix(c.rgb, f, s_aut * 0.88);
		}
		if (leaf && s_spr > 0.0) {
			c.rgb = mix(c.rgb, c.rgb * vec3(0.94, 1.2, 0.9), s_spr);
			float b = h2(floor(tp / 2.0) + floor(tseed * 50.0));
			if (b > 0.86 && tseed > 0.25) c.rgb = mix(c.rgb, tseed < 0.5 ? vec3(1.0, 0.72, 0.84) : vec3(0.98, 0.96, 0.92), s_spr * 0.9);
		}
		if (s_snow > 0.0) {
			if (leaf) c.rgb = mix(c.rgb, vec3(lum) * vec3(0.72, 0.86, 0.8), s_snow * 0.55);
			// snow settles on every upward-facing edge: leaf tops, branches, roof ridges
			float up1 = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
			float up2 = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y * 2.0)).a;
			float cap = (up1 < 0.5 ? 1.0 : 0.0) + (up2 < 0.5 ? 0.6 : 0.0);
			float speck = step(0.8 - 0.25 * s_snow, h2(tp)) * (leaf ? 0.7 : 0.35);
			float k = clamp(max(cap, speck), 0.0, 1.0) * smoothstep(0.15, 0.7, s_snow);
			vec3 sn = vec3(0.88, 0.92, 1.0) * (0.9 + 0.1 * h2(tp + 7.0));
			c.rgb = mix(c.rgb, sn, k);
		}
	}
	if (infront > 0.5) {
		float d = length((wpos - (player + vec2(0.0, -10.0))) * vec2(1.0, 0.8));
		c.a *= mix(0.42, 1.0, smoothstep(12.0, 26.0, d));
	}
	COLOR = c;
}

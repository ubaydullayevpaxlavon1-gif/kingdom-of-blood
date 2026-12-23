shader_type canvas_item;
uniform vec2 scr = vec2(480.0, 270.0);   // the viewport size (wider on phones)
// Final grade: colour grading, vignette, film grain, a breath of chromatic aberration,
// low-health red pulse and forest fog. Runs on the 480x270 viewport, so grain stays pixel-sized.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D screen_lin : hint_screen_texture, filter_linear;
// pixel-art friendly resample for the tilt warp: crisp texels, anti-aliased seams (no uneven pixel columns)
vec3 sharp(vec2 uv) {
	vec2 sz = scr;
	vec2 p = uv * sz;
	vec2 seam = floor(p + 0.5);
	vec2 d = p - seam;
	vec2 fw = max(fwidth(p), vec2(1e-4));
	p = seam + clamp(d / fw, -0.5, 0.5);
	return texture(screen_lin, p / sz).rgb;
}
uniform float vignette = 0.55;
uniform float grain = 0.0;
uniform float hurt = 0.0;
uniform float lowhp = 0.0;
uniform float fog = 0.0;
uniform float sat = 1.16;
uniform float dark = 0.4;             // KINGDOM OF BLOOD grade strength
uniform vec3 lift = vec3(0.02, 0.0, 0.03);
uniform vec3 gain = vec3(1.1, 1.1, 1.1);
uniform float flash = 0.0;
uniform float cut_dim = 0.0;
uniform float moon = 0.8;             // moonlit dark-fantasy grade: inky navy shadows, cold teal greens, warm lights untouched
uniform float stipple = 0.55;         // ordered-dither grain pinned to the world (the hand-stippled / ASCII texture)          // MOONLIT FLASH CUT: the world sinks into blue night, bright light stays
uniform float black = 0.0;
uniform float haze = 0.0;
uniform float drain = 0.0;            // the deeper the curse, the more colour drains out of the world: only red survives
uniform float mono = 0.0;             // manga impact frame: one stark black-and-white beat on a heavy blow
uniform float redv = 0.0;             // a constant blood-red rim that closes in as health runs low             // Scarlet Dunes: heat shimmer at midday
uniform float bloom = 0.55;
uniform vec3 grade_hi = vec3(1.0);   // tint for highlights (golden hour, dawn)
uniform vec3 grade_lo = vec3(1.0);   // tint for shadows (blue hour)
uniform float tilt = 1.0;
uniform float pix = 1.0;              // 8-bit look: the world is drawn in pix x pix blocks (240x135 at 2)
uniform vec2 grid_off = vec2(0.0);    // camera's sub-block offset, so blocks stay locked to the world (no crawl)
uniform float rays = 0.0;
uniform float overcast = 0.0;
uniform vec2 cam_o = vec2(0.0);       // canvas origin: lets screen effects stay pinned to the world
uniform float cshadow = 0.0;           // drifting cloud shadows on a sunny day         // cloud cover: flatter, greyer, dimmer light             // low sun: warm god-rays slanting through the canopy (dawn / golden hour)
uniform vec3 ray_col = vec3(1.0, 0.62, 0.28);
// water mirrors the world (NOSTRA): trees, roofs and everyone on the bank, flipped and rippling
uniform sampler2D wmap : filter_nearest;
uniform vec2 wtiles = vec2(0.0);
uniform float refl = 0.0;
uniform vec2 swimmer = vec2(-999.0);      // Kael in the water: the mirror must not be laid over him
bool wat(vec2 w) {
	vec2 t = floor(w / 16.0);
	if (t.x < 0.0 || t.y < 0.0 || t.x >= wtiles.x || t.y >= wtiles.y) return false;
	return int(texelFetch(wmap, ivec2(t), 0).r * 255.0 + 0.5) >= 17;
}
uniform float persp = 0.93;           // camera tilt: near ground (screen bottom) magnified; 1 = flat            // tilt-shift depth of field + aerial haze: the world reads as a deep diorama

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = hash(i), b = hash(i + vec2(1, 0)), c = hash(i + vec2(0, 1)), d = hash(i + vec2(1, 1));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 sp = SCREEN_UV * scr;
	vec2 blk = (floor((sp + grid_off) / pix) * pix - grid_off + pix * 0.5);   // block centre, in screen px
	vec2 uv = blk / scr;
	if (haze > 0.0) {
		// heat haze: rows waver by whole pixels, strongest low on the screen (the ground nearest the eye)
		float row = floor(sp.y / 2.0);
		uv.x += floor(sin(row * 0.55 + TIME * 4.0) * sin(row * 0.13 - TIME * 1.7) * 1.6 * haze * smoothstep(0.1, 0.9, uv.y) + 0.5) / scr.x;
	}
	uv = vec2(0.5 + (uv.x - 0.5) * mix(1.0, persp, uv.y), uv.y - (1.0 - persp) * 0.5 * uv.y * uv.y);
	vec2 dc = SCREEN_UV - 0.5;
	float ca = hurt * 0.004;   // colour fringing only when hit: a clean, sharp picture otherwise
	vec3 col;
	if (pix > 1.5) {
		// one crisp texel per block, never a blend: normally the top-left one, but if one of the four stands
		// far out (a blade's edge, an eye, a spark, an outline) it wins, so thin details survive the 8-bit grid
		vec2 e = vec2(1.0) / scr;
		vec2 tl = uv - e * 0.5;
		vec3 c0 = texture(screen_tex, tl).rgb;
		vec3 c1 = texture(screen_tex, tl + vec2(e.x, 0.0)).rgb;
		vec3 c2 = texture(screen_tex, tl + vec2(0.0, e.y)).rgb;
		vec3 c3 = texture(screen_tex, tl + e).rgb;
		vec3 m = (c0 + c1 + c2 + c3) * 0.25;
		col = c0;
		float best = length(c0 - m) + 0.18;
		float d1 = length(c1 - m); if (d1 > best) { col = c1; best = d1; }
		float d2 = length(c2 - m); if (d2 > best) { col = c2; best = d2; }
		float d3 = length(c3 - m); if (d3 > best) { col = c3; }
	} else {
		col.r = sharp(uv + dc * ca).r;
		col.g = sharp(uv).g;
		col.b = sharp(uv - dc * ca).b;
	}
	if (refl > 0.0 && wtiles.x > 0.0) {
		vec2 w = floor(sp - cam_o);
		if (wat(w)) {
			float d = -1.0;
			for (int i = 1; i <= 26; i++) {
				if (!wat(w - vec2(0.0, float(i) * 2.0))) { d = float(i) * 2.0; break; }
			}
			if (d > 0.0) {
				float y0 = floor((w.y - d) / 16.0) * 16.0 + 16.0;     // the waterline (tile edge above)
				float dd = w.y - y0;
				float rip = floor(sin(sp.y * 0.8 + TIME * 3.2) * sin(sp.y * 0.13 - TIME * 1.3) * 1.6 + 0.5);
				vec2 rs = vec2(sp.x + rip, sp.y - 2.0 * dd - 1.0);
				if (rs.y > 1.0 && dd >= 0.0) {
					vec3 r = texture(screen_tex, rs / scr).rgb;
					float k = refl * 0.80 * (1.0 - smoothstep(14.0, 60.0, dd)) * smoothstep(0.0, 3.0, dd);
					k *= smoothstep(12.0, 18.0, length((sp - swimmer) * vec2(1.0, 1.15)));
					col = mix(col, r * vec3(0.72, 0.84, 0.98) + vec3(0.0, 0.01, 0.03), k);
				}
			}
		}
	}
	// bloom: bright pixels (lamps, windows, fire, sunlit water) bleed a soft glow
	vec2 px = 1.0 / scr;
	vec3 bl = vec3(0.0);
	vec3 bn = vec3(0.0);
	vec3 bf = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		vec2 o = vec2(cos(a), sin(a));
		vec3 s1 = texture(screen_tex, uv + o * px * 2.5).rgb;
		vec3 s2 = texture(screen_tex, uv + o * px * 6.0).rgb;
		float l1 = dot(s1, vec3(0.299, 0.587, 0.114));
		float l2 = dot(s2, vec3(0.299, 0.587, 0.114));
		bl += s1 * max(l1 - 0.8, 0.0) * 2.2 + s2 * max(l2 - 0.8, 0.0) * 1.4;
		bn += s1;
		bf += s2;
	}
	// tilt-shift: the camera focuses on the player's band; the far ground (top) and the near ground (bottom)
	// soften out of focus - the single strongest cue that this is a deep, tilted world and not a flat map
	if (tilt > 0.0) {
		float far = smoothstep(0.24, 0.0, uv.y);
		float near = smoothstep(0.84, 1.0, uv.y);
		float dof = max(far * 0.55, near * 0.45) * tilt;
		vec3 soft = mix(bn / 8.0, (bn + bf) / 16.0, smoothstep(0.4, 1.0, dof));
		col = mix(col, soft, smoothstep(0.0, 0.7, dof));
		// aerial perspective: distant ground fades into cold lavender air
		col = mix(col, vec3(0.50, 0.52, 0.62) * (0.35 + 0.65 * dot(col, vec3(0.33))) + vec3(0.06, 0.06, 0.09), far * 0.16 * tilt);
	}
	col = min(col, vec3(1.25));
	col += bl * bloom * 0.22;
	// grade
	float lum0 = dot(col, vec3(0.299, 0.587, 0.114));
	col *= mix(grade_lo, grade_hi, smoothstep(0.15, 0.7, lum0));
	col = col * gain + lift * (1.0 - col);
	// KINGDOM OF BLOOD grade: charcoal shadows, muted cold greens and blues, dark crimson kept deep,
	// while fire, torch, candle and window light stay warm and saturated - the only warmth in a cursed world
	float lumf = dot(col, vec3(0.299, 0.587, 0.114));
	float warm = clamp((col.r - col.b) * 2.2, 0.0, 1.0) * smoothstep(0.32, 0.7, lumf);
	float blood = clamp((col.r - max(col.g, col.b)) * 3.0, 0.0, 1.0);
	float sk = mix(0.62, 1.18, max(warm, blood * 0.8));
	col = mix(vec3(lumf), col, mix(1.0, sk, dark));
	vec3 cold = col * vec3(0.8, 0.95, 1.14) + vec3(0.0, 0.006, 0.02);
	col = mix(col, cold, (1.0 - smoothstep(0.06, 0.62, lumf)) * 0.75 * dark * (1.0 - warm));
	col = mix(col, col * col * 1.7, 0.07 * dark);   // deeper, inkier darks
	col = col * 0.97 + vec3(0.012, 0.012, 0.02);
	col = clamp(col, 0.0, 1.0);   // over-lit snow under a torch must not fold over into black/green
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, sat - lowhp * 0.6);
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.25);
	if (moon > 0.0) {
		float lm = dot(col, vec3(0.299, 0.587, 0.114));
		float green = clamp((col.g - max(col.r, col.b)) * 4.0, 0.0, 1.0);
		vec3 teal = vec3(col.r * 0.82, col.g * 0.93, col.g * 0.6 + col.b * 0.5);
		col = mix(col, teal, green * 0.5 * moon * (1.0 - warm));
		// moonlight is grey-teal, never cobalt: pull saturated blues back toward slate
		float blu = clamp((col.b - max(col.r, col.g)) * 3.5, 0.0, 1.0);
		col = mix(col, vec3(lm * 0.74, lm * 1.0, lm * 1.06), blu * 0.85 * moon);
		float shd = 1.0 - smoothstep(0.0, 0.42, lm);
		vec3 ink = vec3(0.02, 0.035, 0.08) + col * vec3(0.62, 0.78, 1.05);
		col = mix(col, ink, shd * 0.5 * moon * (1.0 - warm));
		col = mix(col, col * col * 1.6, 0.18 * moon * (1.0 - warm));   // inkier blacks, more contrast
		// cold rim on the mids, warm light stays gold
		col = mix(col, col * vec3(0.94, 1.0, 1.08), smoothstep(0.2, 0.6, lm) * (1.0 - warm) * 0.35 * moon);
	}
	if (stipple > 0.0) {
		vec2 wq = floor(blk - cam_o);
		int bx = int(mod(wq.x, 4.0));
		int by = int(mod(wq.y, 4.0));
		int bi = bx + by * 4;
		float bay = float((bi == 0) ? 0 : (bi == 1) ? 8 : (bi == 2) ? 2 : (bi == 3) ? 10 : (bi == 4) ? 12 : (bi == 5) ? 4 : (bi == 6) ? 14 : (bi == 7) ? 6 : (bi == 8) ? 3 : (bi == 9) ? 11 : (bi == 10) ? 1 : (bi == 11) ? 9 : (bi == 12) ? 15 : (bi == 13) ? 7 : (bi == 14) ? 13 : 5) / 16.0;
		float lq0 = dot(col, vec3(0.299, 0.587, 0.114));
		float lv = 9.0;
		float lq = floor(lq0 * lv + bay) / lv;
		col *= mix(1.0, clamp(lq / max(lq0, 0.02), 0.55, 1.5), stipple * 0.32);
	}
	// cloud shadows sliding over the land (pinned to the world, so they glide as you walk)
	if (cshadow > 0.0) {
		vec2 w = blk - cam_o;
		float cn = noise(w * 0.0045 + vec2(TIME * 0.018, TIME * 0.006)) * 0.65 + noise(w * 0.011 - vec2(TIME * 0.01, 0.0)) * 0.35;
		float cs = smoothstep(0.56, 0.7, cn);
		col *= 1.0 - cs * 0.2 * cshadow;
		col = mix(col, col * vec3(0.9, 0.95, 1.08), cs * cshadow * 0.5);
	}
	if (overcast > 0.0) {
		float lo = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(col, vec3(lo) * vec3(0.92, 0.95, 1.0), overcast * 0.35) * (1.0 - overcast * 0.22);
	}
	// god-rays: broad slanted shafts of low sunlight, slowly breathing; strongest on dark ground under trees
	if (rays > 0.0) {
		vec2 q = blk / 270.0;
		float a = q.x * 0.82 + q.y * 0.57;
		float sh = noise(vec2(a * 5.5 + TIME * 0.02, 0.5)) * 0.7 + noise(vec2(a * 13.0 - TIME * 0.035, 3.1)) * 0.3;
		sh = smoothstep(0.52, 0.85, sh);
		float fade = smoothstep(1.25, 0.0, q.y * 0.6 + (1.0 - q.x / 1.78) * 0.4);
		float lum2 = dot(col, vec3(0.299, 0.587, 0.114));
		// Nostra-style: thick, glowing shafts - the light itself is visible in the air
		col += ray_col * sh * fade * rays * (0.3 - 0.15 * lum2);
		col = mix(col, col * ray_col * 1.3, sh * fade * rays * 0.18);
		col += ray_col * 0.025 * rays * fade;   // the whole air warms up a touch
	}
	// fog banks drifting through the Blackwood
	if (fog > 0.0) {
		vec2 p = uv * vec2(4.0, 2.4) + vec2(TIME * 0.03, TIME * 0.01);
		float n = noise(p) * 0.6 + noise(p * 2.3 - TIME * 0.02) * 0.4;
		col = mix(col, vec3(0.62, 0.66, 0.68), fog * smoothstep(0.35, 0.95, n) * 0.35);
	}
	if (cut_dim > 0.0) {
		float lc = dot(col, vec3(0.299, 0.587, 0.114));
		float hot = max(smoothstep(0.62, 0.92, lc), clamp((col.r - max(col.g, col.b)) * 3.0, 0.0, 1.0) * step(0.25, col.r));
		col = mix(col, vec3(lc) * vec3(0.3, 0.36, 0.55), cut_dim * (1.0 - hot));
	}
	if (drain > 0.0) {
		// colour drain: everything goes to grey ink except reds, which stay (and read even redder by contrast)
		float ld = dot(col, vec3(0.299, 0.587, 0.114));
		float rd = clamp((col.r - max(col.g, col.b)) * 3.2, 0.0, 1.0) * step(0.12, col.r);
		col = mix(col, vec3(ld) * vec3(1.0, 0.99, 0.97), drain * (1.0 - rd));
	}
	// vignette + low health
	float v = smoothstep(0.85, 0.2, length(dc * vec2(1.0, 1.15)));
	col *= mix(1.0 - vignette, 1.0, v);
	float pulse = lowhp * (0.5 + 0.5 * sin(TIME * 5.0));
	col = mix(col, vec3(0.45, 0.0, 0.03), (1.0 - v) * (pulse * 0.55 + hurt * 0.6));
	if (redv > 0.0) {
		float rv = smoothstep(0.55 - redv * 0.25, 1.0, length(dc * vec2(1.0, 1.15)));
		col = mix(col, vec3(0.38, 0.0, 0.03), rv * redv * 0.75);
	}
	if (mono > 0.0) {
		// impact frame: posterised ink - black, white and the red of the blood
		float lmn = dot(col, vec3(0.299, 0.587, 0.114));
		float rdm = clamp((col.r - max(col.g, col.b)) * 3.0, 0.0, 1.0);
		vec3 ink = vec3(step(0.33, lmn));
		ink = mix(ink, vec3(0.85, 0.05, 0.08), rdm * step(0.2, col.r));
		col = mix(col, ink, mono);
	}
	// grain
	float g = hash(floor(blk / pix) + fract(TIME * 7.0) * 100.0) - 0.5;
	col += g * grain;
	col = mix(col, vec3(1.0, 0.95, 0.85), flash);
	COLOR = vec4(col, 1.0);
	COLOR.rgb *= 1.0 - black;
}

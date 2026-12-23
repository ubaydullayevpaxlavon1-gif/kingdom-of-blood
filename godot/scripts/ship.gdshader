shader_type canvas_item;
// One layer of a ship. The helmsman is not a sprite standing on her: he is mixed into the rigging's own picture,
// in the ship's own pixels, so no rounding of the camera can ever move him against the deck.
// Under a zoomed-out camera each screen pixel averages the ship pixels it covers, so nothing shimmers under way.
uniform sampler2D helm : filter_nearest, repeat_disable;
uniform bool manned = false;
uniform vec2 frame_at;      // this heading's frame in the layer's sheet, px
uniform vec2 frame_size;
uniform vec2 helm_at;       // where the helm picture lies in the frame, px
uniform vec2 helm_from;     // its frame in the helm sheet, px
uniform vec2 helm_size;

varying vec4 tint;          // damage, sinking, and the dark of the shadow layer

void vertex() {
	tint = COLOR;
}

vec4 pick(sampler2D tex, vec2 p) {
	p = clamp(floor(p), vec2(0.0), frame_size - 1.0);
	vec4 c = texelFetch(tex, ivec2(frame_at + p), 0);
	c.rgb *= c.a;
	if (manned) {
		vec2 q = p - helm_at;
		if (q.x >= 0.0 && q.y >= 0.0 && q.x < helm_size.x && q.y < helm_size.y) {
			vec4 h = texelFetch(helm, ivec2(helm_from + q), 0);
			c = vec4(h.rgb * h.a, h.a) + c * (1.0 - h.a);
		}
	}
	return c;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size - frame_at;
	vec2 w = vec2(length(vec2(dFdx(p.x), dFdy(p.x))), length(vec2(dFdx(p.y), dFdy(p.y))));
	vec4 c;
	if (max(w.x, w.y) < 1.02) {
		c = pick(TEXTURE, p);
	} else {
		c = vec4(0.0);
		for (int y = 0; y < 3; y++) {
			for (int x = 0; x < 3; x++) {
				c += pick(TEXTURE, p + (vec2(float(x), float(y)) - 1.0) / 3.0 * w);
			}
		}
		c /= 9.0;
	}
	COLOR = vec4(c.rgb / max(c.a, 0.001), c.a) * tint;
}

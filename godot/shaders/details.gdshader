shader_type canvas_item;
// Ground details atlas. Cells in the first two atlas rows (grass, flowers, ferns, reeds)
// bend in the wind from their base; the rest stay put. Phase comes from world position.
uniform vec2 atlas_px = vec2(256.0, 64.0);
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 cellf = UV * atlas_px / 16.0;
	float row = floor(cellf.y);
	vec2 uv = UV;
	float keep = 1.0;
	if (row < 2.0) {
		float v = fract(cellf.y);          // 0 at the top of the cell, 1 at the base
		float bend = (1.0 - v) * (1.0 - v);
		float w = sin(TIME * 1.7 + world.x * 0.09 + world.y * 0.05) * 0.7 + sin(TIME * 3.1 + world.x * 0.21) * 0.3;
		float px = round(w * bend * 2.0);
		uv.x -= px / atlas_px.x;
		// stay inside the cell
		float cx = floor(cellf.x);
		float lx = uv.x * atlas_px.x / 16.0 - cx;
		if (lx < 0.0 || lx >= 1.0) { keep = 0.0; }
	}
	COLOR = texture(TEXTURE, uv) * keep;
}

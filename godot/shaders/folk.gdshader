shader_type canvas_item;
// Indexed 8-bit villagers: the sheet's red channel holds a palette index (x10); each person owns a palette.
uniform vec4 pal[20];
uniform float flash = 0.0;
void fragment() {
	vec4 tx = texture(TEXTURE, UV);
	int i = int(tx.r * 255.0 / 10.0 + 0.5);
	if (tx.a > 0.5 && tx.g < 0.02 && tx.b < 0.02 && i >= 1 && i < 20) {
		vec4 c = pal[i];
		COLOR = vec4(mix(c.rgb, vec3(1.0), flash), c.a * COLOR.a);
	} else {
		COLOR = tx * COLOR;
	}
}

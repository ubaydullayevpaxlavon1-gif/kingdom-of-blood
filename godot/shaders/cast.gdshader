shader_type canvas_item;
// the people of the realm: 8-bit figures (tools/folk) dressed by a palette of their own
uniform sampler2D pal : filter_nearest;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	float i = texture(TEXTURE, UV).r * 255.0;
	COLOR = texelFetch(pal, ivec2(int(i + 0.5), 0), 0) * tint;
}

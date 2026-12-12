shader_type canvas_item;
// Clips everything the minimap draws to a circle, using the local position (works for every
// texture region, rect and marker drawn into it), with a soft dark vignette at the rim.
uniform vec2 center = vec2(33.0, 33.0);
uniform float radius = 33.0;
varying vec2 lp;
void vertex() {
	lp = VERTEX;
}
void fragment() {
	float d = length(lp - center);
	if (d > radius) discard;
	COLOR.rgb *= 1.0 - smoothstep(radius * 0.72, radius, d) * 0.45;
}

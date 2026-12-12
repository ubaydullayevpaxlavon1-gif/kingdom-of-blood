shader_type canvas_item;
// Re-colours a pixelfx sheet into the dark-fantasy palette: luminance kept, hue replaced by `tint`,
// highlights pushed toward a pale bone-white so the effect still reads as light.
uniform vec3 tint = vec3(0.92, 0.88, 0.84);
uniform float amt = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 g = mix(tint * l * 1.2, vec3(0.95, 0.92, 0.88), smoothstep(0.75, 1.0, l));
	COLOR = vec4(mix(c.rgb, g, amt), COLOR.a);   // COLOR already carries the texture colour; keep only its alpha
}

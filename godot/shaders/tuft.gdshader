shader_type canvas_item;
// Tall-grass tuft: the quad's top edge sways in the wind; the root (local y = 0) stays planted.
// Lean and trampling come from the node's own skew / scale, set by scripts/tall_grass.gd.

void vertex() {
	float h = clamp(-VERTEX.y / 19.0, 0.0, 1.0);
	vec2 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float gust = sin(w.x * 0.011 + w.y * 0.019 - TIME * 1.2);
	float s = sin(TIME * 1.7 + w.x * 0.07 + w.y * 0.05) * 0.6 + gust * 0.9;
	VERTEX.x += s * h * 1.6;
}

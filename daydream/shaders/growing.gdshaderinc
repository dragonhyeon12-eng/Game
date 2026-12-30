// Trees, hedges and houses that were photographed once (tools/bake/outside.py): eight squares, 12 m to a side.
uniform sampler2D trees8 : filter_linear_mipmap, repeat_disable, hint_default_transparent;

// Square `k` (0 oak, 1 a round one, 2 poplar, 3 fir / 4 hedge, 5 copse, 6 farm, 7 birch) at `q` (0..1 across, 0..1 up)
vec4 grown(int k, vec2 q, float lod) {
	if (q.x <= 0.012 || q.x >= 0.988 || q.y <= 0.0 || q.y >= 0.985) { return vec4(0.0); }
	return textureLod(trees8, vec2((float(k % 4) + q.x) * 0.25, (float(k / 4) + 1.0 - q.y) * 0.5), lod);
}

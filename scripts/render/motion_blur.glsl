#[compute]
#version 450
// Per-object motion blur (motion_blur.gd). What moves by itself - something running at you, a door swinging, a thrown thing - smears
// along the way it's going. Turning your head doesn't smear the world: how much of each pixel's movement is only the camera's
// is worked out from its depth and left out, but for a trace toward the edges of the picture. The middle stays sharp.

layout(local_size_x = 8, local_size_y = 8) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict readonly image2D from_img;
layout(rgba16f, set = 0, binding = 1) uniform restrict writeonly image2D to_img;
layout(set = 0, binding = 2) uniform sampler2D velocity_tex;
layout(set = 0, binding = 3) uniform sampler2D depth_tex;
layout(push_constant, std430) uniform Params {
	mat4 back;            // from this frame's picture to the last one's
	vec2 size;
	float strength;       // of the shutter: 1 = open the whole frame
	float edges;          // the trace of camera movement
	float most;           // pixels
	float samples;
	float copy;           // 1: only copy across
	float pad;
} p;

// How far whatever is at a spot has moved by itself since the last frame, and how far the camera has moved it, in pixels.
vec4 moved(vec2 uv) {
	vec2 v = texture(velocity_tex, uv).xy;
	vec4 was = p.back * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	vec2 cam = (was.xy / was.w * 0.5 + 0.5) - uv;         // (the engine's movement points back to where a thing was)
	// (exactly nothing, or -1: a thing the engine didn't see move, or the sky.) What a moving thing does on the screen and what it
	// does in the world differ by the camera's part; the smaller of the two is the smear. So your own hands, which turn
	// when you do, stay sharp, and so does a thing that only seems to move because you turned.
	vec2 own = (v.x <= -0.99 || v == vec2(0.0)) ? vec2(0.0) : (dot(v, v) < dot(v - cam, v - cam) ? v : v - cam);
	own *= p.size;
	float l = length(own);
	return vec4(l < 0.6 ? vec2(0.0) : own * p.strength, cam * p.size);
}

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (at.x >= int(p.size.x) || at.y >= int(p.size.y)) {
		return;
	}
	vec4 here = imageLoad(from_img, at);
	if (p.copy > 0.5) {
		imageStore(to_img, at, here);
		return;
	}
	vec2 uv = (vec2(at) + 0.5) / p.size;
	vec4 m = moved(uv);
	vec2 go = m.xy;
	// the smear reaches outside the thing's outline: take after the fastest thing near by
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 n = moved(clamp(uv + vec2(x, y) * p.most * 0.45 / p.size, vec2(0.001), vec2(0.999))).xy;
			if (dot(n, n) > dot(go, go)) {
				go = n;
			}
		}
	}
	vec2 r = (uv - 0.5) * vec2(p.size.x / p.size.y, 1.0);
	go += m.zw * p.edges * smoothstep(0.35, 0.95, length(r));
	float l = length(go);
	if (l < 1.0) {
		imageStore(to_img, at, here);
		return;
	}
	go *= min(1.0, p.most / l);
	float still = 1.0 - smoothstep(0.5, 3.0, length(m.xy));
	float shake = fract(52.9829189 * fract(dot(vec2(at), vec2(0.06711056, 0.00583715)))) - 0.5;
	vec4 sum = here;
	float all = 1.0;
	int k = int(p.samples);
	for (int i = 0; i < k; i++) {
		float t = (float(i) + 0.5 + shake) / float(k) - 0.5;
		vec2 q = clamp(uv + go * t / p.size, vec2(0.0), vec2(0.9999));
		// (behind a moving thing: only what's moving smears over what isn't)
		float w = mix(1.0, 0.15 + 0.85 * smoothstep(0.5, 3.0, length(moved(q).xy)), still);
		sum += imageLoad(from_img, ivec2(q * p.size)) * w;
		all += w;
	}
	imageStore(to_img, at, sum / all);
}

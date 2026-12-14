shader_type canvas_item;

uniform sampler2D sheet_tex : filter_linear_mipmap, repeat_enable;
// Normalized [0..1] X coords of the trapezoid inside this ColorRect
uniform float top_left = 0.18;
uniform float top_right = 0.82;
uniform float bot_left = 0.02;
uniform float bot_right = 0.98;

// Pinhole perspective depth constants (must match PlayScreen.gd projection!)
uniform float z_far = 1.6413;
uniform float z_near = 0.9773;

// Visual tuning
uniform float uv_tiles = 1.42;
uniform float scroll_v = 0.0;
uniform float press_glow : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float hold_glow : hint_range(0.0, 1.0) = 0.0;
uniform float miss_dim : hint_range(0.0, 1.0) = 0.0;
uniform float lane_index = 0.0; // 0..3 for warm concert spotlight balance

void fragment() {
	vec2 p = UV;
	float lx = mix(top_left, bot_left, p.y);
	float rx = mix(top_right, bot_right, p.y);
	float width = max(0.001, rx - lx);

	float dist_l = (p.x - lx) / width;
	float dist_r = (rx - p.x) / width;
	float edge_dist = min(dist_l, dist_r);
	float y_dist = min(p.y, 1.0 - p.y);

	if (edge_dist < -0.075 || p.y < 0.0 || p.y > 1.0) {
		discard;
	}

	if (edge_dist < 0.0) {
		// Natural soft grounded shadow cast by each parchment strip onto the polished stage floor
		float sh = pow(smoothstep(-0.075, 0.0, edge_dist), 1.45) * 0.52 * smoothstep(0.0, 0.08, p.y);
		COLOR = vec4(0.04, 0.015, 0.004, sh);
	} else {
		float u = clamp((p.x - lx) / width, 0.0, 1.0);

		// True perspective-correct V coordinate from screen py
		float inv_z_far = 1.0 / z_far;
		float inv_z_near = 1.0 / z_near;
		float inv_z = mix(inv_z_far, inv_z_near, p.y);
		float z = 1.0 / inv_z;
		float v = (z_far - z) / (z_far - z_near); // 0 at far end, 1 at near edge

		// Distinct printed score slice per lane
		float page_offset = lane_index * 0.27;
		vec2 tex_uv = vec2(u * 0.90 + 0.05, fract(v * uv_tiles - scroll_v + page_offset));
		vec3 raw = texture(sheet_tex, tex_uv).rgb;

		// Warm tan antique parchment palette matched closely to play-approved.jpg
		// (warm sepia staves on warm-tan parchment — never dull gray, never yellow/orange, never dark brown!)
		float luma = dot(raw, vec3(0.299, 0.587, 0.114));
		vec3 sepia_ink = vec3(0.30, 0.17, 0.08);
		vec3 aged_vellum = vec3(0.885, 0.645, 0.395);
		vec3 paper = mix(sepia_ink, aged_vellum, smoothstep(0.14, 0.88, luma));
		// Preserve organic subtle vellum texture grain
		paper *= mix(vec3(0.94, 0.91, 0.86), vec3(1.03, 1.00, 0.96), clamp(raw, 0.0, 1.0));

		// Soft natural paper thickness edge (no harsh dark borders!)
		float outer_edge = smoothstep(0.0, 0.016, edge_dist) * smoothstep(0.0, 0.012, y_dist);
		float inner_bevel = smoothstep(0.008, 0.055, edge_dist);
		paper *= mix(0.93, 1.02, inner_bevel);
		paper = mix(paper * 0.87, paper, outer_edge);

		// Smooth continuous overhead concert-hall radial spotlight across ALL 4 sheets (zero step cliff at outer lanes!):
		// matches play-approved.jpg warm tan on outer lanes and calm creamy-tan center lift without clipping
		float x_from_center = abs((lane_index - 1.5) + (u - 0.5));
		float center_spot = mix(1.01, 0.91, smoothstep(0.15, 2.0, x_from_center));
		float overhead_peak = 0.91 + 0.10 * exp(-pow((p.y - 0.48) * 1.85, 2.0));
		float outer_near_falloff = 1.0 - 0.11 * smoothstep(0.55, 1.0, p.y) * smoothstep(0.75, 2.0, x_from_center);
		float cone = exp(-pow(x_from_center * 0.68, 2.0) - pow((p.y - 0.50) * 1.40, 2.0));
		paper *= center_spot * overhead_peak * outer_near_falloff;
		paper += vec3(0.062, 0.048, 0.030) * cone;

		// Subtle warm golden floor bounce right beside the near gold judgment bar (not blown out or yellow!)
		float rest_bar_bounce = pow(smoothstep(0.80, 1.0, p.y), 2.8) * 0.07;
		paper += vec3(0.96, 0.72, 0.30) * rest_bar_bounce;

		// Rich warm golden candlelight surge rising along the lane on press, hit, or sustained hold!
		float near_grad = pow(smoothstep(0.08, 1.0, p.y), 1.45);
		float center_beam = 0.72 + 0.28 * (1.0 - pow((u - 0.5) * 2.0, 2.0));
		vec3 gold_hit = vec3(1.0, 0.78, 0.26);
		float total_glow = press_glow * 0.16 + hit_flash * 0.44 + hold_glow * 0.34;
		paper += gold_hit * total_glow * near_grad * center_beam;

		// Subtle muted cooling/dimming near judgment line on a missed beat (never neon red!)
		if (miss_dim > 0.005) {
			float miss_zone = smoothstep(0.32, 1.0, p.y);
			paper = mix(paper, paper * vec3(0.76, 0.62, 0.58), miss_dim * miss_zone * 0.65);
		}

		// Anti-aliased soft edge
		float aa = smoothstep(0.0, 0.008, edge_dist) * smoothstep(0.0, 0.008, y_dist);
		COLOR = vec4(paper, aa * 0.99);
	}
}

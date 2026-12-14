shader_type canvas_item;

// Unified solid 3D cast-gold long musical note matched directly to note_quarter.png & play-approved.jpg:
// - Large plump tilted 3D oval notehead (direct high-res artwork from note_quarter.png, classic horizontal tilt)
// - Thick, deeply beveled 3D extruded cast-gold stem running straight up the perspective lane (length = duration)
//   with full dark-bronze right sidewall, bright champagne-gold face, and warm burnished gold left bevel
// - Sculpted 3D cast-gold musical pennant flag emerging cleanly to the RIGHT of the stem's pointed apex
//   and sweeping gracefully downward (lane-independent, NEVER buried behind stem, NEVER a hook or cane!)
// - When held: ONE dimensional note glowing warmly on the judgment line with remaining duration shown by its own 3D stem!

uniform sampler2D tex_quarter : filter_linear, repeat_disable;
uniform sampler2D tex_eighth : filter_linear, repeat_disable;

uniform vec2 box_pos = vec2(0.0);
uniform vec2 box_size = vec2(256.0, 256.0);

// head_anchor: exact screen position of note_quarter.png's stem-to-head shoulder (103.5, 192.0)
uniform vec2 head_anchor = vec2(150.0, 194.0);
uniform vec2 stem_top = vec2(110.0, 60.0);
uniform float sc_near = 1.0;
uniform float sc_far = 0.72;

uniform float hold_energy : hint_range(0.0, 1.0) = 0.0;
uniform float near_glow : hint_range(0.0, 1.0) = 0.0;
uniform float miss_amt : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;
uniform float time_sec = 0.0;

// Distance to a tapered line segment
float sd_tapered_seg(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ba = b - a;
	vec2 pa = p - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}

// Evaluate quadratic Bezier point
vec2 bez2(vec2 a, vec2 b, vec2 c, float t) {
	float mt = 1.0 - t;
	return mt * mt * a + 2.0 * mt * t * b + t * t * c;
}

// Signed distance to a sculpted tapered golden musical pennant flag emerging cleanly to the RIGHT of the stem apex
// and sweeping gracefully downward alongside the stem (using pure horizontal right + stem-down coordinates so it works
// identically on ALL 4 perspective lanes — NEVER hidden behind the stem, NEVER tilted up into a hook, NEVER a cane!).
// Returns vec3(sdf_dist, param_t_along_flag, signed_side_offset_norm).
vec3 sd_sculpted_flag(vec2 p, vec2 apex, vec2 d_stem_down, float sc_f, float hw_f) {
	vec2 h_right = vec2(1.0, 0.0);

	// Anchor seamlessly inside the top-right shoulder of the pointed musical apex,
	// then sweep smoothly outward-right and gracefully DOWNWARD into a sleek flame tip!
	vec2 p0 = apex + d_stem_down * (5.0 * sc_f)  + h_right * (hw_f * 0.35);
	vec2 p1 = apex + d_stem_down * (34.0 * sc_f) + h_right * (hw_f + 50.0 * sc_f);
	vec2 p2 = apex + d_stem_down * (124.0 * sc_f) + h_right * (hw_f + 40.0 * sc_f);

	float best_d = 1e6;
	float best_t = 0.0;
	float best_side = 0.0;

	const int N = 14;
	vec2 prev = p0;
	float prev_r = 12.8 * sc_f;
	for (int i = 1; i <= N; i++) {
		float t1 = float(i) / float(N);
		vec2 cur = bez2(p0, p1, p2, t1);
		// Lush calligraphic musical flag taper: thick beveled shoulder at top, tapering smoothly to a crisp golden flame tip
		float r1 = mix(12.8, 1.4, pow(t1, 0.72)) * sc_f;
		r1 += sin(t1 * 3.14159) * 3.8 * (1.0 - t1) * sc_f;

		vec2 ba = cur - prev;
		vec2 pa = p - prev;
		float ba2 = max(dot(ba, ba), 0.0001);
		float h = clamp(dot(pa, ba) / ba2, 0.0, 1.0);
		vec2 q = pa - ba * h;
		float rad = mix(prev_r, r1, h);
		float d = length(q) - rad;
		if (d < best_d) {
			best_d = d;
			best_t = mix(float(i - 1) / float(N), t1, h);
			vec2 tang = normalize(ba);
			vec2 perp = vec2(tang.y, -tang.x); // points outer-right (+1) vs inner-left (-1) of downward blade
			best_side = clamp(dot(q, perp) / max(rad, 0.5), -1.0, 1.0);
		}
		prev = cur;
		prev_r = r1;
	}
	return vec3(best_d, best_t, best_side);
}

// Rich 3D cast-gold beveled shading matching the exact RGB cross-section of note_quarter.png!
// u_across in [-1.0 (left edge), +1.0 (right edge)], t_len in [0.0 (near/bottom), 1.0 (far/top)].
vec3 shade_cast_gold_3d(float u_across, float t_len, float edge_d_px) {
	vec3 col_rim     = vec3(0.28, 0.11, 0.014); // deep burnished chocolate-bronze outer rim
	vec3 col_side    = vec3(0.46, 0.21, 0.022); // extruded dark mahogany-bronze right 3D sidewall
	vec3 col_bounce  = vec3(0.74, 0.42, 0.060); // warm amber reflection inside right sidewall
	vec3 col_warm    = vec3(0.94, 0.71, 0.20);  // warm gold left bevel
	vec3 col_face    = vec3(0.99, 0.87, 0.46);  // bright champagne-gold front face
	vec3 col_spec    = vec3(1.00, 0.96, 0.74);  // crisp specular highlight ridge

	vec3 c = col_face;

	// Left outer dark-bronze rim + bright gold left chamfer bevel (-1.0 .. -0.58)
	if (u_across < -0.58) {
		float k = smoothstep(-0.98, -0.76, u_across);
		float k2 = smoothstep(-0.76, -0.58, u_across);
		c = mix(col_rim, col_warm, k);
		c = mix(c, col_face, k2 * 0.65);
	}
	// Broad rounded champagne-gold front face with sculpted longitudinal luster (-0.58 .. +0.34)
	else if (u_across < 0.34) {
		float u_norm = (u_across + 0.58) / 0.92;
		float ridge = exp(-pow((u_norm - 0.36) / 0.30, 2.0));
		float sheen = 0.50 + 0.50 * sin(t_len * 4.4 + 0.55);
		c = mix(col_warm, col_face, 0.56 + 0.44 * (1.0 - abs(u_norm - 0.45) * 1.4));
		c = mix(c, col_spec, ridge * (0.38 + 0.30 * sheen));
		float turn = smoothstep(0.72, 1.0, u_norm);
		c = mix(c, vec3(0.84, 0.54, 0.10), turn * 0.82);
	}
	// Bold 3D extruded dark-bronze right sidewall (+0.34 .. +1.0) — signature 3D thickness of note_quarter.png!
	else {
		float rs = (u_across - 0.34) / 0.66;
		float drop = smoothstep(0.0, 0.22, rs);
		float bounce = exp(-pow((rs - 0.60) / 0.24, 2.0));
		float outer_rim = smoothstep(0.78, 0.98, rs);
		c = mix(vec3(0.84, 0.54, 0.10), col_side, drop);
		c = mix(c, col_bounce, bounce * 0.74);
		c = mix(c, col_rim, outer_rim * 0.88);
	}

	// Crisp dark metallic bevel edge right at the physical perimeter so the 3D note pops cleanly off the parchment!
	float perim_dark = 1.0 - smoothstep(0.0, 2.3, edge_d_px);
	c = mix(c, col_rim, perim_dark * 0.72);
	return c;
}

// Composite source-over
vec4 over(vec4 dst, vec4 src) {
	float a = src.a + dst.a * (1.0 - src.a);
	vec3 rgb = (a > 0.0001) ? ((src.rgb * src.a + dst.rgb * dst.a * (1.0 - src.a)) / a) : vec3(0.0);
	return vec4(rgb, a);
}

// Sample the unified 3D golden long note (large plump head + thick 3D extruded stem + sculpted downward flag)
vec4 sample_long_note(vec2 p, out float out_t) {
	vec2 stem_vec = stem_top - head_anchor;
	float stem_len = max(length(stem_vec), 1.0);
	vec2 u_dir = stem_vec / stem_len;        // points UP along perspective lane
	vec2 n_dir = vec2(-u_dir.y, u_dir.x);    // points perpendicular RIGHT of stem (+X)
	vec2 d_stem_down = -u_dir;

	// Generously plump dimensional scale: short quarter notes use 0.493*sc; long note uses 0.655*sc_near!
	float px_near = 0.655 * sc_near;
	float sc_far_solid = max(sc_far, sc_near * 0.74);
	float px_far = 0.655 * sc_far_solid;

	// Thick chunky stem matching short-note cast-gold stems (22-24px near -> 16-17px far!)
	float hw_near = 18.2 * px_near;
	float hw_far  = 16.4 * px_far;

	vec2 rel = p - head_anchor;
	float s = dot(rel, u_dir);
	float w = dot(rel, n_dir);
	float t = clamp(s / stem_len, 0.0, 1.0);
	out_t = t;

	// ---- 1. THICK 3D EXTRUDED CAST-GOLD STEM (running straight up the perspective lane!) ----
	vec4 col_stem = vec4(0.0);
	float hw = mix(hw_near, hw_far, t);
	// Crisp sculpted pointed musical apex rising slightly above stem_top (matches note_eighth.png peak, NOT a round rod end!)
	float cap_ext = 15.0 * px_far;
	float s_min = -18.0 * px_near;
	float s_max = stem_len + cap_ext;
	if (s >= s_min && s <= s_max + 2.0 && abs(w) <= hw + 3.0) {
		float cap_t = clamp((s - stem_len) / max(cap_ext, 1.0), 0.0, 1.0);
		// Left edge rises straight to the pointed musical peak while right edge sweeps smoothly into the flag collar!
		float left_bound  = -hw;
		float right_bound = hw * (1.0 - 0.82 * pow(cap_t, 1.15));
		float d_left  = left_bound - w;
		float d_right = w - right_bound;
		float d_top   = s - s_max;
		float d_bot   = s_min - s;
		float d_stem  = max(max(d_left, d_right), max(d_top, d_bot));
		float stem_a  = 1.0 - smoothstep(-1.0, 0.9, d_stem);
		if (stem_a > 0.002) {
			float mid_w = 0.5 * (left_bound + right_bound);
			float half_span = max(0.5 * (right_bound - left_bound), 1.5);
			float u_across = clamp((w - mid_w) / half_span, -1.0, 1.0);
			vec3 sc_col = shade_cast_gold_3d(u_across, t, max(0.0, -d_stem));

			// Subtle real texture micro-grain from note_quarter.png stem interior for seamless material match
			float tx_s = clamp(103.5 + u_across * 13.5, 90.0, 117.0);
			float ty_s = mix(168.0, 32.0, t);
			vec4 tex_s = texture(tex_quarter, vec2(tx_s / 123.0, ty_s / 280.0));
			if (tex_s.a > 0.85) {
				sc_col = mix(sc_col, tex_s.rgb, 0.28);
			}

			// Crisp golden apex glint at the pointed top peak
			if (cap_t > 0.04) {
				float cap_glint = smoothstep(0.08, 0.80, cap_t) * (1.0 - smoothstep(0.20, 0.90, u_across));
				sc_col = mix(sc_col, vec3(1.0, 0.96, 0.78), cap_glint * 0.45);
			}

			// Subtle ambient-occlusion grounding right at notehead shoulder join
			float root_ao = smoothstep(-2.0 * px_near, 18.0 * px_near, s);
			sc_col *= mix(0.86, 1.0, root_ao);
			float root_a = smoothstep(s_min, -4.0 * px_near, s);
			col_stem = vec4(sc_col, stem_a * root_a);
		}
	}

	// ---- 2. SCULPTED 3D CAST-GOLD MUSICAL FLAG AT FAR END (cleanly to the RIGHT of stem, sweeping DOWNWARD!) ----
	vec4 col_flag = vec4(0.0);
	vec3 fl_info = sd_sculpted_flag(p, stem_top + u_dir * (4.0 * px_far), d_stem_down, sc_far_solid, hw_far);
	float d_fl = fl_info.x;
	float t_fl = fl_info.y;
	float u_fl = fl_info.z;
	float fl_a = 1.0 - smoothstep(-1.0, 0.95, d_fl);
	if (fl_a > 0.002) {
		// Same 3D cast-gold beveled shading: luminous champagne-gold upper spine, rich dark-bronze lower-right edge!
		vec3 fl_col = shade_cast_gold_3d(u_fl, 1.0 - t_fl * 0.72, max(0.0, -d_fl));
		// Warm specular highlight sweeping along the curved upper crest of the pennant
		float crest_glint = exp(-pow((u_fl - 0.05) / 0.38, 2.0)) * (1.0 - t_fl * 0.48);
		fl_col = mix(fl_col, vec3(1.0, 0.96, 0.74), crest_glint * 0.36);
		// Deep sculpted bronze shadow along the inner-lower undercut curve (gives dramatic 3D relief like play-approved.jpg!)
		float inner_sh = smoothstep(-0.22, -0.94, u_fl) * smoothstep(0.05, 0.28, t_fl);
		fl_col = mix(fl_col, vec3(0.32, 0.13, 0.018), inner_sh * 0.65);
		// Warm golden metallic edge catch along the outer curved spine
		float outer_rim_catch = exp(-pow((u_fl - 0.68) / 0.22, 2.0));
		fl_col = mix(fl_col, vec3(0.76, 0.44, 0.06), outer_rim_catch * 0.32);
		col_flag = vec4(fl_col, fl_a);
	}

	// ---- 3. LARGE PLUMP TILTED 3D OVAL NOTEHEAD (direct note_quarter.png artwork, classic musical tilt!) ----
	vec4 col_head = vec4(0.0);
	vec2 qh = rel / max(px_near, 0.05);
	float tx_h = 103.5 + qh.x;
	float ty_h = 192.0 + qh.y;
	if (tx_h >= 0.0 && tx_h <= 122.5 && ty_h >= 170.0 && ty_h <= 279.5) {
		vec2 uv_h = vec2(tx_h / 123.0, ty_h / 280.0);
		vec4 hd = texture(tex_quarter, uv_h);
		float left_of_stem = smoothstep(92.0, 82.0, tx_h);
		float below_shoulder = smoothstep(182.0, 204.0, ty_h);
		float h_mask = max(left_of_stem, below_shoulder);
		col_head = vec4(hd.rgb, hd.a * h_mask);
	}

	// Unified seamless fusion: flag emerges smoothly out of the right side of the stem apex, plump head fuses at shoulder
	vec4 res = col_stem;
	if (col_flag.a > 0.002) {
		// Inside the stem's left/center face keep the crisp stem highlight; across the right shoulder smoothly blend into the flag!
		float fl_blend = smoothstep(hw * 0.15, hw * 0.68, w);
		// Where stem doesn't cover, show 100% flag
		float show_fl = max(fl_blend, 1.0 - col_stem.a);
		res = over(res, vec4(col_flag.rgb, col_flag.a * show_fl));
	}
	res = over(res, col_head);
	return res;
}

void fragment() {
	vec2 p = box_pos + UV * box_size;

	float stem_t = 0.0;
	vec4 body = sample_long_note(p, stem_t);

	float px_near = 0.655 * sc_near;
	float sc_far_solid = max(sc_far, sc_near * 0.74);
	float hw_far = 16.4 * (0.655 * sc_far_solid);
	vec2 d_stem_down = normalize(head_anchor - stem_top);

	// Grounded dark elliptical contact shadow right beneath the plump notehead (exact match to short notes & play-approved.jpg!)
	vec2 head_base = head_anchor + vec2(-27.0 * px_near, 82.0 * px_near);
	vec2 hq = (p - (head_base + vec2(3.0 * sc_near, 4.0 * sc_near))) / vec2(49.0 * sc_near, 14.5 * sc_near);
	float contact_head = exp(-dot(hq, hq) * 2.15) * 0.84;

	// Soft elevated drop shadow cast onto the sheet music paper beneath the thick 3D stem & sculpted flag
	float d_stem_sh = sd_tapered_seg(
		p,
		head_anchor + vec2(14.0 * sc_near, 24.0 * sc_near),
		stem_top + vec2(18.0 * sc_far, 28.0 * sc_far),
		11.0 * sc_near,
		8.0 * sc_far
	);
	float d_flag_sh = sd_sculpted_flag(p - vec2(16.0 * sc_far, 24.0 * sc_far), stem_top, d_stem_down, sc_far_solid, hw_far).x;
	float soft_upper_sh = smoothstep(20.0 * sc_near, -4.0 * sc_near, min(d_stem_sh, d_flag_sh)) * 0.26;
	float total_sh = clamp(max(contact_head, soft_upper_sh), 0.0, 0.84);

	// Warm golden acoustic halo hugging this ONE dimensional note when held or arriving at the judgment bar!
	float glow_str = max(hold_energy, near_glow * 0.36);
	float aura = 0.0;
	if (glow_str > 0.01 && miss_amt < 0.5) {
		vec2 head_mid = head_anchor + vec2(-24.0 * px_near, 42.0 * px_near);
		float d_head_a = length((p - head_mid) / vec2(1.20, 0.92)) - 35.0 * sc_near;
		float d_stem_a = sd_tapered_seg(p, head_anchor, stem_top, 13.0 * sc_near, 9.6 * sc_far_solid);
		float d_flag_a = sd_sculpted_flag(p, stem_top, d_stem_down, sc_far_solid, hw_far).x;
		float d_aura = min(min(d_head_a, d_stem_a), d_flag_a);
		float spread = mix(16.0, 34.0, hold_energy) * sc_near;
		float pulse = 0.88 + 0.12 * sin(time_sec * 10.0 - stem_t * 6.0);
		aura = exp(-max(0.0, d_aura) / max(spread, 1.0)) * glow_str * mix(0.26, 0.78, hold_energy) * pulse;
	}

	if (body.a < 0.002 && total_sh < 0.003 && aura < 0.003) {
		discard;
	}

	// Background shadow + golden hold aura
	vec3 out_rgb = vec3(0.04, 0.015, 0.002);
	float out_a = total_sh;

	if (aura > 0.002) {
		vec3 gcol = mix(vec3(1.0, 0.78, 0.22), vec3(1.0, 0.94, 0.58), hold_energy * 0.55);
		float ga = clamp(aura, 0.0, 0.88);
		float new_a = out_a + ga * (1.0 - out_a);
		out_rgb = mix(out_rgb, gcol, ga / max(new_a, 0.001));
		out_a = new_a;
	}

	if (body.a > 0.002) {
		// Exact burnished gold palette matched to short notes (Color(0.96, 0.88, 0.76) in PlayScreen.gd)
		vec3 gold = body.rgb * vec3(0.96, 0.88, 0.76);

		// When actively HELD: warm acoustic golden radiance pulsing along the head & thick 3D stem
		// while STRICTLY preserving dark-bronze 3D beveled edge depth so it never washes out into a flat strip!
		if (hold_energy > 0.01) {
			float wave = 0.55 + 0.45 * sin(stem_t * 9.0 - time_sec * 11.0);
			float near_heat = 1.0 - 0.32 * stem_t;
			float luma = dot(gold, vec3(0.30, 0.59, 0.11));
			float bright_mask = smoothstep(0.24, 0.72, luma);
			gold *= mix(1.0, 1.18 + 0.14 * wave * near_heat, hold_energy * bright_mask);
			gold += vec3(0.24, 0.16, 0.02) * hold_energy * (0.38 + 0.40 * wave) * bright_mask * near_heat;
		} else if (near_glow > 0.05 && miss_amt < 0.5) {
			gold *= mix(1.0, 1.08, near_glow);
		}

		// Tarnished muted bronze if missed
		if (miss_amt > 0.01) {
			gold *= mix(vec3(1.0), vec3(0.58, 0.46, 0.38), miss_amt);
		}

		float new_a = body.a + out_a * (1.0 - body.a);
		out_rgb = (gold * body.a + out_rgb * out_a * (1.0 - body.a)) / max(new_a, 0.0001);
		out_a = new_a;
	}

	COLOR = vec4(clamp(out_rgb, 0.0, 1.28), clamp(out_a * alpha_mul, 0.0, 1.0));
}

shader_type canvas_item;
render_mode unshaded;

// Geometry comes from PlayScreen. Both stage light and beat motion freeze on pause.
uniform vec4 track; // far_y, judge_y, half width at far edge, half width at strike
uniform vec3 theme_tint = vec3(0.99, 0.8, 0.45);
uniform vec3 left_tint = vec3(0.18, 0.86, 1.0);
uniform vec3 right_tint = vec3(1.0, 0.32, 0.74);
uniform vec4 key_power;
uniform vec4 key_hold;
uniform vec4 key_miss;
uniform float pulse;
uniform float fever;
uniform float entrance;
uniform float combo_tier = 0.0;
uniform float chord_flash = 0.0;
uniform float travel;
uniform float clock;
uniform float beat_interval;
uniform float curve = 1.2;

float glow(float dist, float width) {
	return exp2(-abs(dist) / width);
}

float line(float dist, float radius, float aa) {
	return 1.0 - smoothstep(radius, radius + aa, abs(dist));
}

// Two footlights on each wing open into a fan with the music. The cone
// and its reflection share a fixed source on the floor, outside the runway.
float footlight(float x, float y, float source, float angle) {
	float rise = .674 - y;
	float width = .003 + max(rise, 0.) * .062;
	float beam = glow(x - source - angle * rise, width);
	float spread = smoothstep(-.006, .009, rise) * (1. - smoothstep(.04, .52, rise));
	float base = glow(x - source, .012) * glow(rise, .004);
	float reflection = glow(x - source, .006) * glow(rise, .067);
	return .55 * beam * spread + 1.8 * base + .45 * reflection;
}

vec3 ambient(vec3 art, vec2 p) {
	float s = sign(p.x);
	float ax = abs(p.x);
	vec3 tint = mix(left_tint, right_tint, step(0.0, p.x));
	// Leave the top of the frame and the keyboard quiet, so that each stays readable.
	float edge = smoothstep(.30, .73, length(vec2(p.x * .90, p.y - .47)));
	vec3 rgb = mix(art * vec3(.78, .81, .98), vec3(.014, .026, .103), .12 + .54 * edge);
	rgb = mix(rgb, vec3(.02, .035, .103), .72 * (1.0 - smoothstep(.03, .26, p.y)));
	rgb *= 1.0 - smoothstep(.64, 1.0, p.y) * .61;
	vec2 delta = vec2(p.x * 1.4, p.y - track.x / 720.0);
	float center = dot(delta, delta);
	float t = clock * 0.95;
	float beam1 = glow(ax - (.40 - p.y * (.26 + .18 * sin(t + s))), .033 + .025 * p.y);
	float beam2 = glow(ax - (.30 - p.y * (.51 + .11 * sin(t + 2.0))), .012 + .02 * p.y);
	vec3 keys = mix(tint, theme_tint, fever * .30);
	rgb += keys * (.12 + .10 * pulse + .16 * fever) * (beam1 + .65 * beam2) * smoothstep(.025, .19, p.y);
	rgb += mix(vec3(.32, .61, 1.0), theme_tint, fever) * (.22 + .25 * pulse) * exp2(-center * 108.0);
	// A narrow horizon glint at the runway's vanishing edge.
	rgb += mix(tint, theme_tint, .56) * (.35 + .16 * pulse) * glow(delta.y, .0034) * glow(ax, .14);
	rgb += combo_tier * (.09 + .05 * pulse) * mix(tint, theme_tint, .42) * exp2(-center * 32.0);
	rgb += (.16 + .06 * pulse) * (fever + combo_tier * .45) * tint * pow(max(0.0, ax * 2.0), 3.0);
	if (fever > .001 && ax > .275) {
		float sweep = .09 * sin(t * 1.4 + s);
		float lights = footlight(ax, p.y, .405, -.13 + sweep) + footlight(ax, p.y, .478, .08 + sweep);
		rgb += (tint + vec3(.22, .18, .13)) * lights * fever * (.68 + .46 * pulse);
	}
	rgb += entrance * (.15 * theme_tint + .24 * tint) * smoothstep(.04, .50, ax) * smoothstep(.04, .25, p.y);
	return rgb;
}

void fragment() {
	vec2 p = UV * vec2(1280.0, 720.0);
	p.x -= 640.0;
	vec2 scale = vec2(textureSize(TEXTURE, 0)) / vec2(1280.0, 720.0);
	vec2 stage_uv = .5 + (UV - .5) * min(scale.x, scale.y) / scale;
	vec3 rgb = ambient(texture(TEXTURE, stage_uv).rgb, p / vec2(1280., 720.));
	float t = (p.y - track.x) / (track.y - track.x);
	float width = mix(track.z, track.w, max(t, 0.0));
	float x = p.x / width;
	float ax = abs(x);
	float zoom = width / track.w;
	float dist = abs(p.x) - width;
	vec3 accent = mix(left_tint, right_tint, step(0.0, p.x));
	vec3 rail = mix(accent, theme_tint, fever * .70);
	float edge = smoothstep(0., .17, t);
	if (t >= -.035 && dist < 0.5) {
		float u = x * 2.0 + 2.0;
		int idx = clamp(int(floor(u)), 0, 3);
		float loc = u - float(idx) - 0.5;
		float border = (0.5 - abs(loc)) * width * .50;
		float power = key_power[idx];
		float held = key_hold[idx];
		float miss = key_miss[idx];
		float near = smoothstep(.02, .95, t);
		float falloff = 1.0 - smoothstep(1.0, 1.25, t);
		vec3 lane_rgb = mix(vec3(.025, .048, .136), vec3(.034, .044, .124), near);
		lane_rgb += accent * (.018 + .017 * step(1., abs(u - 2.)));
		lane_rgb += mix(vec3(.13, .17, .45), theme_tint * .34, fever) * glow(t, .14);
		lane_rgb += accent * (.026 + fever * .018) * (1.0 - 2.0 * abs(loc));
		// Beat lines use the inverse of the motion curve used by the game, never shader TIME.
		float seconds = (1.0 - t) / max(.25, 1.0 + curve * t);
		float grid_coord = travel + seconds * beat_interval;
		float beat_d = abs(fract(grid_coord + .5) - .5);
		float beat_w = ((1. + curve) * beat_interval / (track.y - track.x)) / pow(max(.25, 1. + curve * t), 2.);
		lane_rgb += mix(vec3(.44, .66, 1.), theme_tint, .36) * line(beat_d, .35 * beat_w, beat_w) * .20;
		lane_rgb += rail * line(beat_d, .90 * beat_w, beat_w) * .23 * glow(border, 8. * zoom);
		lane_rgb += accent * .058 * glow(border, 13. * zoom);
		float stripe = glow(abs(x) - .72, .18) * (.12 + .15 * pulse);
		lane_rgb += rail * stripe * smoothstep(.78, 1., t);
		float key = power * .68 + held * .38;
		// Struck keys cast light up the center groove and further along the lane edges.
		vec3 response = mix(accent, theme_tint, max(held, fever * .4));
		lane_rgb += response * key * (glow(t - 1., .19) * (.3 + .5 * glow(loc, .13)) + .72 * near * glow(border, 16. * zoom));
		lane_rgb += vec3(.54, .70, .92) * line(border, .10, 1.05) * (.38 + .45 * near + key * .70);
		lane_rgb += theme_tint * line(p.x, .25, .85) * (.25 + .2 * fever);
		lane_rgb = mix(lane_rgb, vec3(.46, .045, .114), miss * near * .84);
		lane_rgb *= .45 + .55 * falloff;
		rgb = mix(rgb, lane_rgb, (.87 + .07 * near) * edge);
	}
	// Inlaid double rail with travelling lights. Keep the far edge softer than the strike.
	float rail_d = dist - 9. * zoom;
	float flux = glow(fract(t * 1.4 - clock * .59) - .5, .045);
	float floor_fade = (1. - smoothstep(1.03, 1.31, t));
	float rail_gain = edge * floor_fade;
	rgb += rail * rail_gain * ((.22 + .15 * fever + .14 * pulse) * glow(rail_d, 12. * zoom) + .18 * glow(dist, 3.));
	rgb += rail_gain * line(dist, .96 * zoom, 1.2) * mix(rail, vec3(1.0), .55);
	rgb += rail_gain * line(rail_d, 1.6 * zoom, 1.) * rail * (.88 + .65 * flux);
	rgb += rail_gain * line(rail_d - 5. * zoom, .2, .96) * vec3(1., .90, .75) * .65;
	rgb += rail_gain * glow(rail_d, 8. * zoom) * (flux + entrance * .34 + chord_flash * .55 + combo_tier * .22) * rail;
	rgb += chord_flash * .24 * mix(vec3(0.45, 0.90, 1.0), theme_tint, .45) * glow(t - 1.0, .14) * edge * floor_fade;
	// Floating illuminated segments beyond the outer rail.
	float side_d = dist - 27. * zoom;
	float stripe = smoothstep(.10, .18, fract(t * 7. - clock * .56));
	rgb += rail_gain * rail * stripe * line(side_d, 2.2 * zoom, 1.) * (.42 + .42 * fever + .26 * combo_tier);
	rgb += rail * rail_gain * glow(side_d, 20.) * (.11 + .07 * fever + .06 * combo_tier);
	COLOR = vec4(rgb, 1.);
}

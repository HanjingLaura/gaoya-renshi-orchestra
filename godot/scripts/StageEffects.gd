extends RefCounted

# All positions are in the same 1280 x 720 space as the receptors. Only
# successful heads create links, and only the last few are ever drawn.
const TRAIL_SECONDS := 0.64
const GOLD := Color("ffdb76")
const PEARL := Color("fff9e4")

var hits: Array[Vector3] = []  # receptor x, y and the instant of the attack
var _staves: Array[PackedVector2Array] = []

func _init() -> void:
	# Build the five parallel curves on each side once per play screen.
	for side in [-1, 1]:
		for row in range(-2, 3):
			var line := PackedVector2Array()
			for i in 33:
				var t := i / 32.0
				line.append(_staff_point(side, t, row))
			_staves.append(line)

func record(point: Vector2, time: float) -> void:
	if hits.size() == 4:
		hits.pop_front()
	hits.append(Vector3(point.x, point.y, time))

func draw_chain(c: CanvasItem, time: float, fever: bool) -> void:
	var tint := GOLD if fever else Color("93f4ff")
	for i in range(1, hits.size()):
		var arrive := hits[i]
		var age := time - arrive.z
		if age < 0.0 or age >= TRAIL_SECONDS:
			continue
		var x0 := hits[i - 1].x
		var x1 := arrive.x
		var y := arrive.y + 5.0
		var k := 1.0 - age / TRAIL_SECONDS
		if is_equal_approx(x0, x1):
			# Repeated taps echo concentrically, without suggesting a lane change.
			c.draw_set_transform(Vector2(x1, y), 0.0, Vector2(1.0, 0.35))
			c.draw_arc(Vector2.ZERO, 77.0 + age * 67, 0, TAU, 52, Color(tint, k), 2.7, true)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		var end := clampf(age / 0.125, 0.0, 1.0)
		if end < 0.01:
			continue
		var line := PackedVector2Array()
		var depth := 22.0 + absf(x1 - x0) * 0.024
		for j in 25:
			var u := j * end / 24.0
			line.append(Vector2(lerpf(x0, x1, u), y + 4.0 * depth * u * (1.0 - u)))
		c.draw_polyline(line, Color(tint, 0.20 * k), 9.0, true)
		c.draw_polyline(line, Color(tint, k), 2.2, true)
		for j in range(0, 25, 6):
			ConcertUI.draw_twinkle(c, line[j], 4.5 * k, Color(PEARL, k))
		ConcertUI.draw_smooth_glow(c, line[-1], 44, 19, Color(tint, k))
		ConcertUI.draw_twinkle(c, line[-1], 13.0 * k, Color(PEARL, k))

func _staff_point(side: int, t: float, row: int) -> Vector2:
	# The inside tip stays clear of the outermost head at the vanishing point.
	var reach := lerpf(660.0, 168.0, t)
	return Vector2(640.0 + side * reach, 124.0 + 38.0 * t + sin(t * PI) * 72.0 + row * (9.0 - 8.5 * t))

func draw_fever(c: CanvasItem, beat: float, amount: float, pulse: float, left: Color, right: Color) -> void:
	if amount < 0.015:
		return
	var gain := amount * (0.8 + pulse * 0.2)
	for wing in 2:
		var side := wing * 2 - 1
		var tint := left if wing == 0 else right
		var staff := tint.lerp(PEARL, 0.54)
		var middle := _staves[wing * 5 + 2]
		c.draw_polyline(middle, Color(tint, gain * 0.11), 12, true)
		for row in 5:
			c.draw_polyline(_staves[wing * 5 + row], Color(staff, gain * (0.71 if row == 2 else 0.46)), 1.25, true)
		ConcertUI.draw_smooth_glow(c, middle[-1], 37, 20, Color(tint, gain))
		ConcertUI.draw_twinkle(c, middle[-1], 9.0 + 6.0 * pulse, Color(PEARL, gain))
		# One new note enters on each beat. The outer notes grow brighter as
		# the music travels away from the lanes and into the sides of the hall.
		for j in 6:
			var t := 1.0 - fposmod(beat + j + wing * 0.5, 6.0) / 6.0
			var row := (j * 5 + wing) % 7 - 3
			var anchor := _staff_point(side, t, row)
			var alpha := gain * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.86, 1.0, t))
			var col := Color(PEARL, alpha)
			var s := (1.23 - t * 0.76) * (1.0 + pulse * 0.15)
			ConcertUI.draw_smooth_glow(c, anchor, 38 * s, 30 * s, Color(tint, 0.84 * alpha))
			c.draw_set_transform(anchor, -0.34, Vector2(s * 1.35, s))
			c.draw_circle(Vector2.ZERO, 4.6, col, true, -1, true)
			c.draw_set_transform(anchor, 0.0, Vector2(s, s))
			c.draw_line(Vector2(5, -1), Vector2(5, -22), col, 2.4, true)
			c.draw_polyline(PackedVector2Array([Vector2(5, -22), Vector2(11, -16), Vector2(12, -11)]), col, 2.6, true)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_key(c: CanvasItem, center: Vector2, label: String, tint: Color, level: float) -> void:
	c.draw_set_transform(center + Vector2(0.0, level * 2.0))
	var cap := PackedVector2Array([
		Vector2(-50, 0), Vector2(-32, -21), Vector2(32, -21), Vector2(50, 0),
		Vector2(32, 21), Vector2(-32, 21), Vector2(-50, 0),
	])
	var amount := clampf(level, 0.0, 1.0)
	c.draw_colored_polygon(cap.slice(0, 6), Color("06132e").lerp(tint, amount * 0.88))
	c.draw_polyline(cap, Color(tint.lerp(Color.WHITE, amount), 0.72 + 0.28 * amount), 1.4 + amount, true)
	for sign_x in [-1, 1]:
		ConcertUI.draw_twinkle(c, Vector2(sign_x * 65, 0), 4.5 + 3 * amount, Color(tint, 0.8))
	c.draw_string(ConcertUI.font_score(), Vector2(-31, 11), label, HORIZONTAL_ALIGNMENT_CENTER, 62, 34, Color.WHITE if amount < 0.55 else Color("041231"))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _bezier_sample(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, steps: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var u := 1.0 - t
		pts.append(p0 * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + p3 * (t * t * t))
	return pts

static func _flag_band(c: CanvasItem, stem_x: float, top_y: float, tint: Color, bright: Color, alpha: float, sc: float, drop_y: float) -> void:
	var outer := _bezier_sample(
		Vector2(stem_x, top_y + drop_y),
		Vector2(stem_x + 28.0 * sc, top_y + drop_y + 10.0 * sc),
		Vector2(stem_x + 48.0 * sc, top_y + drop_y + 28.0 * sc),
		Vector2(stem_x + 36.0 * sc, top_y + drop_y + 56.0 * sc),
		14
	)
	var inner := _bezier_sample(
		Vector2(stem_x + 34.0 * sc, top_y + drop_y + 54.0 * sc),
		Vector2(stem_x + 39.0 * sc, top_y + drop_y + 33.0 * sc),
		Vector2(stem_x + 24.0 * sc, top_y + drop_y + 19.0 * sc),
		Vector2(stem_x, top_y + drop_y + 15.0 * sc),
		14
	)
	var poly := PackedVector2Array()
	poly.append_array(outer)
	poly.append_array(inner)
	var dark_edge := Color("111b4a", alpha * 0.92)
	var fill_col := tint.lerp(bright, 0.25)
	fill_col.a = alpha
	var glow_col := Color(tint, alpha * 0.34)
	c.draw_polyline(outer, glow_col, maxf(1.8, 12.0 * sc), true)
	c.draw_colored_polygon(poly, fill_col)
	var outline := PackedVector2Array()
	outline.append_array(poly)
	outline.append(poly[0])
	c.draw_polyline(outline, Color(dark_edge, alpha * 0.72), maxf(1.0, 2.8 * sc), true)
	c.draw_polyline(outer, Color(bright, alpha * 0.95), maxf(1.0, 2.1 * sc), true)

static func _oval_points(rx: float, ry: float, segments: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts

static func _diamond_poly(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -ry),
		center + Vector2(rx, 0.0),
		center + Vector2(0.0, ry),
		center + Vector2(-rx, 0.0),
	])

static func draw_tail_ring(c: CanvasItem, center: Vector2, sc: float, tint: Color, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var bright := tint.lerp(PEARL, 0.72)
	ConcertUI.draw_smooth_glow(c, center, 68.0 * sc, 28.0 * sc, Color(tint, alpha * 0.56))
	c.draw_set_transform(center, 0.0, Vector2(1.0, 0.38))
	c.draw_circle(Vector2.ZERO, 40.0 * sc, Color("141936", alpha * 0.94), true, -1.0, true)
	c.draw_arc(Vector2.ZERO, 40.0 * sc, 0.0, TAU, 36, Color(PEARL, alpha * 0.95), maxf(1.2, 3.0 * sc), true)
	c.draw_arc(Vector2.ZERO, 31.0 * sc, 0.0, TAU, 32, Color(tint, alpha * 0.98), maxf(1.2, 4.2 * sc), true)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	c.draw_colored_polygon(_diamond_poly(center, 11.0 * sc, 6.0 * sc), Color(PEARL, alpha))
	for sx in [-1.0, 1.0]:
		var dp := center + Vector2(sx * 42.0 * sc, 0.0)
		c.draw_colored_polygon(_diamond_poly(dp, 7.5 * sc, 6.0 * sc), Color(bright, alpha))
		c.draw_colored_polygon(_diamond_poly(dp, 3.8 * sc, 3.0 * sc), Color(PEARL, alpha))

static func draw_chord_bridge(c: CanvasItem, p1: Vector2, p2: Vector2, sc: float, col: Color, alpha: float, sway: float) -> void:
	for width in [24.0, 12.0, 6.0]:
		c.draw_line(p1, p2, Color(col, alpha * 3.6 / width), width * sc, true)
	c.draw_line(p1, p2, Color(PEARL, alpha), maxf(1.0, 2.6 * sc), true)
	var glint := 0.5 + 0.32 * sin(sway * 4.0)
	ConcertUI.draw_twinkle(c, p1.lerp(p2, glint), 10.0 * sc, Color(PEARL, alpha))

static func draw_chord_burst(c: CanvasItem, p1: Vector2, p2: Vector2, progress: float, col: Color) -> void:
	var k := 1.0 - pow(1.0 - clampf(progress, 0.0, 1.0), 2.4)
	var fade := pow(maxf(0.0, 1.0 - progress), 1.45)
	if fade <= 0.01:
		return
	var mid := p1.lerp(p2, 0.5)
	var span := absf(p2.x - p1.x)
	ConcertUI.draw_smooth_glow(c, mid, span * 0.62 + 64.0 * k, 28.0 + 36.0 * (1.0 - k), Color(col, 0.68 * fade))
	var arc := PackedVector2Array()
	for i in 25:
		var u := float(i) / 24.0
		var x := lerpf(p1.x, p2.x, u)
		var lift := -sin(u * PI) * (16.0 + 28.0 * k)
		arc.append(Vector2(x, p1.y + lift))
	c.draw_polyline(arc, Color(col, 0.42 * fade), 18.0 * (1.0 - k * 0.45), true)
	c.draw_polyline(arc, Color(PEARL, 0.92 * fade), 3.6 * (1.0 - k * 0.4), true)
	for pt in [p1, p2]:
		ConcertUI.draw_twinkle(c, pt, (24.0 + 18.0 * k) * fade, Color(col, fade))
		ConcertUI.draw_twinkle(c, pt, (14.0 + 10.0 * k) * fade, Color(PEARL, fade))
	for i in 6:
		var u := (float(i) + 0.5) / 6.0
		var sp := Vector2(lerpf(p1.x, p2.x, u), p1.y - sin(u * PI) * 14.0 - k * (42.0 + float(i % 3) * 18.0))
		ConcertUI.draw_twinkle(c, sp, 7.5 * fade, Color(PEARL if i % 2 == 0 else col, fade))

static func draw_trill_span(c: CanvasItem, p_head: Vector2, p_tail: Vector2, sc_head: float, sc_tail: float, alpha: float, sway: float, remaining_hits: int, active: bool) -> void:
	if alpha <= 0.01:
		return
	var jade := Color("62ffd4")
	var gold := Color("ffd96a")
	var steps := 18
	if p_head.y - p_tail.y > 4.0:
		var left_wave := PackedVector2Array()
		var right_wave := PackedVector2Array()
		var center_wave := PackedVector2Array()
		for i in range(steps + 1):
			var u := float(i) / float(steps)
			var base := p_head.lerp(p_tail, u)
			var sc := lerpf(sc_head, sc_tail, u)
			var amp := (13.0 if active else 9.0) * sc
			var wave := sin(u * 14.0 - sway * 16.0) * amp
			var half_w := 30.0 * sc
			left_wave.append(base + Vector2(-half_w + wave * 0.4, 0.0))
			right_wave.append(base + Vector2(half_w + wave * 0.4, 0.0))
			center_wave.append(base + Vector2(wave, 0.0))
		var poly := PackedVector2Array()
		poly.append_array(left_wave)
		for i in range(steps, -1, -1):
			poly.append(right_wave[i])
		c.draw_colored_polygon(poly, Color(jade, alpha * (0.34 if active else 0.22)))
		c.draw_polyline(left_wave, Color(gold, alpha * 0.90), maxf(1.2, 2.4 * sc_head), true)
		c.draw_polyline(right_wave, Color(gold, alpha * 0.90), maxf(1.2, 2.4 * sc_head), true)
		c.draw_polyline(center_wave, Color(PEARL, alpha * 0.92), maxf(1.2, 2.8 * sc_head), true)
	if remaining_hits > 0:
		var badge_pos := p_head + Vector2(0.0, -56.0 * sc_head)
		var r := Vector2(46.0 * sc_head, 22.0 * sc_head)
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#0c3638f0"), Color(gold, alpha), 8, 1, 0), Rect2(badge_pos - r * 0.5, r))
		ConcertUI.draw_centered(c, badge_pos, "连打×%d" % remaining_hits, ConcertUI.font_bold(), maxi(10, int(round(14.0 * sc_head))), Color(gold, alpha))

static func draw_gliss_ribbon(c: CanvasItem, p_head: Vector2, p_tail: Vector2, sc_head: float, sc_tail: float, alpha: float, sway: float, active: bool) -> void:
	if alpha <= 0.01:
		return
	var steps := 20
	var colors := [Color("59ecff"), Color("a98cff"), Color("ff7ad6"), Color("ffe27a")]
	var left_pts := PackedVector2Array()
	var right_pts := PackedVector2Array()
	var mid_pts := PackedVector2Array()
	for i in range(steps + 1):
		var u := float(i) / float(steps)
		var smooth_u := u * u * (3.0 - 2.0 * u)
		var x := lerpf(p_head.x, p_tail.x, smooth_u)
		var y := lerpf(p_head.y, p_tail.y, u)
		var sc := lerpf(sc_head, sc_tail, u)
		var hw := (26.0 if active else 20.0) * sc
		left_pts.append(Vector2(x - hw, y))
		right_pts.append(Vector2(x + hw, y))
		mid_pts.append(Vector2(x, y))
	var poly := PackedVector2Array()
	poly.append_array(left_pts)
	for i in range(steps, -1, -1):
		poly.append(right_pts[i])
	c.draw_colored_polygon(poly, Color(colors[1], alpha * (0.40 if active else 0.28)))
	for i in range(steps):
		var seg_col: Color = colors[i % colors.size()]
		c.draw_line(mid_pts[i], mid_pts[i + 1], Color(seg_col, alpha * 0.90), maxf(2.0, 9.0 * lerpf(sc_head, sc_tail, float(i) / float(steps))), true)
	c.draw_polyline(mid_pts, Color(PEARL, alpha * 0.95), maxf(1.2, 2.4 * sc_head), true)
	c.draw_polyline(left_pts, Color(colors[3], alpha * 0.85), maxf(1.0, 1.8 * sc_head), true)
	c.draw_polyline(right_pts, Color(colors[0], alpha * 0.85), maxf(1.0, 1.8 * sc_head), true)
	var dir_sign := 1.0 if p_tail.x >= p_head.x else -1.0
	for k in range(3):
		var ph := fposmod(float(k) / 3.0 + sway * 1.4, 1.0)
		var idx := clampi(int(ph * float(steps)), 0, steps)
		var ap := mid_pts[idx]
		var sc := lerpf(sc_head, sc_tail, ph)
		c.draw_colored_polygon(PackedVector2Array([
			ap + Vector2(-8.0 * dir_sign * sc, -9.0 * sc),
			ap + Vector2(10.0 * dir_sign * sc, 0.0),
			ap + Vector2(-8.0 * dir_sign * sc, 9.0 * sc),
		]), Color(PEARL, alpha * 0.92))
	ConcertUI.draw_smooth_glow(c, p_tail, 44.0 * sc_tail, 20.0 * sc_tail, Color(colors[3], alpha * 0.72))
	c.draw_colored_polygon(_diamond_poly(p_tail, 15.0 * sc_tail, 10.0 * sc_tail), Color(PEARL, alpha))
	c.draw_colored_polygon(_diamond_poly(p_tail, 9.0 * sc_tail, 6.0 * sc_tail), Color(colors[0], alpha))
	var tag_pos := p_head + Vector2(0.0, -56.0 * sc_head)
	var tbox := Vector2(54.0 * sc_head, 22.0 * sc_head)
	c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#2a1746f0"), Color(colors[3], alpha), 8, 1, 0), Rect2(tag_pos - tbox * 0.5, tbox))
	ConcertUI.draw_centered(c, tag_pos, "滑扫→" if dir_sign > 0.0 else "←滑扫", ConcertUI.font_bold(), maxi(10, int(round(13.0 * sc_head))), Color(colors[3], alpha))

static func draw_musical_note(c: CanvasItem, center: Vector2, sc: float, tint: Color, notation: String, alpha: float, held: bool = false, shimmer_t: float = 0.0, approach_bloom: float = 0.0, accent: bool = false) -> void:
	if alpha <= 0.01:
		return
	if accent:
		tint = Color("ffb72d")
	var is_whole := notation == "whole"
	var is_hollow := is_whole or notation == "half" or notation == "dotted_half"
	var has_stem := not is_whole
	var flag_count := 2 if notation == "sixteenth" else (1 if (notation == "eighth" or notation == "dotted_eighth") else 0)
	var has_dot := notation.begins_with("dotted_")
	var pulse := 1.0 + (0.07 * sin(shimmer_t * 14.0) if held else 0.0)
	var s := sc * pulse
	var bright := tint.lerp(PEARL, 0.80 if held else 0.58)
	var ice := tint.lerp(Color.WHITE, 0.72)
	var core_glow := tint.lerp(Color.WHITE, 0.45 if held else 0.24)
	var deep := Color("091334", alpha * 0.96)
	var dark_edge := Color("0a1130", alpha * 0.96)
	var enamel_mid := tint.lerp(Color("1c2f74"), 0.26)
	enamel_mid.a = alpha
	var near_gain := clampf(approach_bloom, 0.0, 1.0)

	# 1. Floor halo & approach readiness bloom anchored strictly on center.y (exact hit timing!).
	var glow_gain := (0.90 if held else (0.56 + near_gain * 0.32)) * alpha
	ConcertUI.draw_smooth_glow(c, center, (108.0 + near_gain * 18.0) * s, (34.0 + near_gain * 8.0) * s, Color(tint, glow_gain))
	ConcertUI.draw_smooth_glow(c, center + Vector2(0.0, -34.0 * s if has_stem else 0.0), 58.0 * s, 48.0 * s, Color(core_glow, glow_gain * 0.52))
	if near_gain > 0.02 and not held:
		ConcertUI.draw_smooth_glow(c, center, 86.0 * s, 18.0 * s, Color(PEARL, alpha * near_gain * 0.42))

	# 2. Luminous 3D chamfered crystal prism deck combining the punchy old crystal bar with exact noteheads.
	var deck_w := 84.0 * s
	var wing_w := 98.0 * s
	var deck_ch := 12.0 * s
	var deck_h := 13.5 * s
	var drop := 5.5 * s
	# Extruded lower bevel rim (gives solid tactile arcade thickness).
	var lower_deck := PackedVector2Array([
		center + Vector2(-deck_w, 2.0 * s),
		center + Vector2(-deck_w + deck_ch, -deck_h + drop),
		center + Vector2(deck_w - deck_ch, -deck_h + drop),
		center + Vector2(deck_w, 2.0 * s),
		center + Vector2(deck_w - deck_ch, deck_h + drop),
		center + Vector2(-deck_w + deck_ch, deck_h + drop),
	])
	c.draw_colored_polygon(lower_deck, Color(tint.lerp(Color("0a0e32"), 0.62), alpha * 0.94))
	# Top chamfered octagonal crystal face.
	var top_deck := PackedVector2Array([
		center + Vector2(-deck_w, -1.0 * s),
		center + Vector2(-deck_w + deck_ch, -deck_h),
		center + Vector2(deck_w - deck_ch, -deck_h),
		center + Vector2(deck_w, -1.0 * s),
		center + Vector2(deck_w - deck_ch, deck_h * 0.68),
		center + Vector2(-deck_w + deck_ch, deck_h * 0.68),
	])
	var tl_col := Color(tint.lerp(Color.WHITE, 0.30), alpha * 0.92)
	var tr_col := Color(tint.lerp(Color.WHITE, 0.14), alpha * 0.90)
	var br_col := Color(tint.lerp(Color("1c2f74"), 0.25), alpha * 0.94)
	var bl_col := Color(tint.lerp(Color("1c2f74"), 0.14), alpha * 0.92)
	c.draw_polygon(top_deck, PackedColorArray([tl_col, tr_col, tr_col, br_col, bl_col, tl_col]))
	# Diagonal internal crystal refraction facets on both wings.
	for sx in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([
			center + Vector2(sx * 24.0 * s, -deck_h + 2.0 * s),
			center + Vector2(sx * 64.0 * s, -deck_h + 2.0 * s),
			center + Vector2(sx * 40.0 * s, deck_h * 0.56),
		]), Color(Color.WHITE, alpha * 0.28))
		c.draw_colored_polygon(PackedVector2Array([
			center + Vector2(sx * 68.0 * s, -deck_h + 2.0 * s),
			center + Vector2(sx * (deck_w - 4.0 * s), -1.0 * s),
			center + Vector2(sx * 54.0 * s, deck_h * 0.56),
		]), Color(Color("13205a"), alpha * 0.30))
	# Traveling specular glint sweep across the crystal deck.
	var sweep_x := fposmod(shimmer_t * 0.85, 2.2) - 1.1
	var gx := sweep_x * deck_w
	if absf(gx) < deck_w - 14.0 * s:
		var band := PackedVector2Array([
			center + Vector2(gx - 10.0 * s, -deck_h + 1.5 * s),
			center + Vector2(gx + 6.0 * s, -deck_h + 1.5 * s),
			center + Vector2(gx - 2.0 * s, deck_h * 0.62),
			center + Vector2(gx - 18.0 * s, deck_h * 0.62),
		])
		c.draw_colored_polygon(band, Color(PEARL, alpha * 0.42))
	# Crisp tapered outer sighting rail & beveled bright border.
	c.draw_line(center + Vector2(-wing_w, -1.0 * s), center + Vector2(wing_w, -1.0 * s), Color(tint, alpha * 0.56), maxf(1.2, 4.2 * s), true)
	var top_outline := PackedVector2Array()
	top_outline.append_array(top_deck)
	top_outline.append(top_deck[0])
	c.draw_polyline(top_outline, Color(ice, alpha * 0.96), maxf(1.1, 2.0 * s), true)
	c.draw_line(center + Vector2(-deck_w + 14.0 * s, deck_h + drop - 2.0 * s), center + Vector2(deck_w - 14.0 * s, deck_h + drop - 2.0 * s), Color(PEARL, alpha * 0.78), maxf(1.0, 1.5 * s), true)
	for sx in [-1.0, 1.0]:
		var tip := center + Vector2(sx * deck_w, -1.0 * s)
		c.draw_colored_polygon(_diamond_poly(tip, 8.2 * s, 6.8 * s), Color(tint, alpha))
		c.draw_colored_polygon(_diamond_poly(tip, 3.8 * s, 3.2 * s), Color(PEARL, alpha))

	# 3. Beveled upright stem & calligraphic Bézier flag(s) (skip stem for whole notes).
	var stem_x := center.x + 21.5 * s
	var stem_h := 104.0 * s
	var stem_top_y := center.y - stem_h
	if has_stem:
		var sw := 6.0 * s
		var stem_poly := PackedVector2Array([
			Vector2(stem_x - sw * 0.65, center.y - 4.0 * s),
			Vector2(stem_x + sw * 0.85, center.y - 4.0 * s),
			Vector2(stem_x + sw * 0.85, stem_top_y),
			Vector2(stem_x - sw * 0.65, stem_top_y),
		])
		c.draw_line(Vector2(stem_x, center.y - 6.0 * s), Vector2(stem_x, stem_top_y), Color(tint, alpha * 0.44), maxf(2.0, 15.0 * s), true)
		c.draw_line(Vector2(stem_x, center.y - 6.0 * s), Vector2(stem_x, stem_top_y), dark_edge, maxf(1.8, 10.5 * s), true)
		c.draw_colored_polygon(stem_poly, Color(enamel_mid, alpha))
		var stem_out := PackedVector2Array()
		stem_out.append_array(stem_poly)
		stem_out.append(stem_poly[0])
		c.draw_polyline(stem_out, Color(bright, alpha * 0.96), maxf(1.0, 1.8 * s), true)
		c.draw_line(Vector2(stem_x - sw * 0.15, center.y - 8.0 * s), Vector2(stem_x - sw * 0.15, stem_top_y + 3.0 * s), Color(PEARL, alpha * 0.92), maxf(1.0, 2.1 * s), true)
		if flag_count >= 1:
			_flag_band(c, stem_x + sw * 0.35, stem_top_y, tint, bright, alpha, s, 0.0)
		if flag_count >= 2:
			_flag_band(c, stem_x + sw * 0.35, stem_top_y, tint, bright, alpha, s, 24.0 * s)

	# 4. Sculpted 3D tilted crystal-enamel notehead with bold dark-sapphire contrast rim centered strictly at `center`.
	var rx := (31.5 if is_whole else 28.0) * s
	var ry := (19.5 if is_whole else 21.0) * s
	var tilt := -0.06 if is_whole else -0.32
	c.draw_set_transform(center, tilt, Vector2.ONE)
	var shadow_head := _oval_points(rx + 4.0 * s, ry + 4.2 * s, 30)
	for i in range(shadow_head.size()):
		shadow_head[i] += Vector2(0.0, 2.2 * s)
	c.draw_colored_polygon(shadow_head, dark_edge)
	var outer_head := _oval_points(rx, ry, 30)
	var head_fill := bright if held else tint.lerp(bright, 0.36)
	head_fill.a = alpha
	c.draw_colored_polygon(outer_head, head_fill)
	if is_hollow:
		# Classic hollow oval cutout for half / dotted-half / whole notes.
		var hole := _oval_points(rx * 0.56, ry * 0.50, 24)
		c.draw_colored_polygon(hole, deep)
		var hole_ring := PackedVector2Array()
		hole_ring.append_array(hole)
		hole_ring.append(hole[0])
		c.draw_polyline(hole_ring, Color(PEARL, alpha * 0.80), maxf(1.0, 1.9 * s), true)
	else:
		# Faceted glossy internal sheen for filled noteheads (quarter, eighth, sixteenth).
		var facet := _oval_points(rx * 0.72, ry * 0.55, 22)
		for i in range(facet.size()):
			facet[i] += Vector2(-2.2 * s, -4.0 * s)
		c.draw_colored_polygon(facet, Color(PEARL, alpha * 0.58))
	var outer_ring := PackedVector2Array()
	outer_ring.append_array(outer_head)
	outer_ring.append(outer_head[0])
	c.draw_polyline(outer_ring, Color(PEARL, alpha * 0.99), maxf(1.3, 2.7 * s), true)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

	# 5. Raised pearl augmentation dot for dotted rhythms.
	if has_dot:
		var dot_pos := center + Vector2(rx + 16.0 * s, -6.0 * s)
		ConcertUI.draw_smooth_glow(c, dot_pos, 19.0 * s, 19.0 * s, Color(tint, alpha * 0.74))
		c.draw_circle(dot_pos, 9.6 * s, dark_edge, true, -1.0, true)
		c.draw_circle(dot_pos, 7.0 * s, Color(PEARL, alpha), true, -1.0, true)
		c.draw_arc(dot_pos, 7.0 * s, 0.0, TAU, 16, Color(bright, alpha), maxf(1.0, 1.5 * s), true)

	# 6. Specular glints and active-hold crown radiance.
	var shine := 0.5 + 0.5 * sin(shimmer_t * 5.0)
	ConcertUI.draw_twinkle(c, center + Vector2(-11.0 * s, -8.5 * s), (7.5 + (3.5 if held else 1.8 * shine)) * s, Color(PEARL, alpha))
	if held:
		ConcertUI.draw_twinkle(c, center, 21.0 * s, Color(PEARL, alpha * 0.95))
	elif has_stem:
		ConcertUI.draw_twinkle(c, Vector2(stem_x, stem_top_y + 2.0 * s), 7.2 * s, Color(PEARL, alpha * 0.90))
	if accent:
		var gold := Color("ffcf47", alpha)
		var crown := center - Vector2(8, 46) * s
		ConcertUI.draw_smooth_glow(c, crown, 55 * s, 42 * s, Color(gold, alpha * 0.8))
		c.draw_arc(crown, 20 * s, 0, TAU, 32, gold, maxf(1.0, 3 * s), true)
		var crest := PackedVector2Array()
		for point in [Vector2(-18, -19), Vector2(-21, -33), Vector2(-9, -26), Vector2(0, -39), Vector2(9, -26), Vector2(21, -33), Vector2(18, -19)]:
			crest.append(crown + point * s)
		c.draw_polyline(crest, gold, maxf(1.0, 3.0 * s), true)
		var star := PackedVector2Array()
		for i in 8:
			var ray := Vector2.from_angle(shimmer_t * 2.0 + PI * i / 4.0)
			star.append(crown + ray * (26 if i % 2 == 0 else 7) * s)
		c.draw_colored_polygon(star, Color(PEARL, alpha))
		star.append(star[0])
		c.draw_polyline(star, gold, maxf(1.0, 2.5 * s), true)

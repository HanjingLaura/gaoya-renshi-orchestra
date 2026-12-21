class_name ConcertUI
extends RefCounted

# Shared typography, stage lighting, menu controls and performer attachments.

static var _font_reg: Font
static var _font_bold: Font
static var _font_display: Font
static var _font_score: Font
static var _sys_reg: Font
static var _sys_bold: Font
static var _tex_cache: Dictionary = {}
static var _radial_glow_tex: Texture2D = null

# Canonical whole-drawn penguin musicians (zero layering, zero clipping).

static func _system_font_fallback(bold: bool) -> Font:
	if bold:
		if _sys_bold == null:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "SimHei"])
			sf.font_weight = 600
			_sys_bold = sf
		return _sys_bold
	if _sys_reg == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "SimHei"])
		sf.font_weight = 400
		_sys_reg = sf
	return _sys_reg

static func font_regular() -> Font:
	if _font_reg == null:
		var loaded := load("res://assets/fonts/LXGWWenKai-Regular.ttf")
		if loaded is Font:
			_font_reg = loaded
		else:
			_font_reg = _system_font_fallback(false)
	return _font_reg

static func font_bold() -> Font:
	if _font_bold == null:
		var loaded := load("res://assets/fonts/LXGWWenKai-Medium.ttf")
		if loaded is Font:
			_font_bold = loaded
		else:
			_font_bold = _system_font_fallback(true)
	return _font_bold

static func font_display() -> Font:
	if _font_display == null:
		var loaded := load("res://assets/fonts/PlayfairDisplay-Bold.ttf")
		if loaded is Font:
			_font_display = loaded
		else:
			_font_display = font_bold()
	return _font_display

static func font_score() -> Font:
	if _font_score == null:
		_font_score = load("res://assets/fonts/Rajdhani-Bold.ttf") as Font
	return _font_score

static func tracked_width(font: Font, text: String, font_size: int, tracking: float) -> float:
	if text.is_empty():
		return 0.0
	var w := 0.0
	for i in range(text.length()):
		w += font.get_string_size(text.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if i < text.length() - 1:
			w += tracking
	return w

static func draw_tracked_string(c: CanvasItem, font: Font, pos: Vector2, text: String, font_size: int, col: Color, tracking: float = 2.0) -> float:
	var x := pos.x
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		c.draw_string(font, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if i < text.length() - 1:
			x += tracking
	return x - pos.x

static func get_tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _tex_cache.has(path):
		var t := load(path)
		if t is Texture2D:
			_tex_cache[path] = t
		else:
			_tex_cache[path] = null
	return _tex_cache[path]

static func penguin_tex(inst: String) -> Texture2D:
	var safe := "flute" if inst.is_empty() else inst
	var path := "res://assets/penguins/%s.png" % safe
	var tex := get_tex(path if ResourceLoader.exists(path) else "res://assets/penguins/flute.png")
	if tex == null:
		tex = get_tex("res://assets/penguins/flute.png")
	return tex

# Smooth band-free radial glow texture (128x128 RGBA8)
static func _get_radial_glow_tex() -> Texture2D:
	if _radial_glow_tex != null:
		return _radial_glow_tex
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		var dy := (float(y) - half) / half
		for x in range(sz):
			var dx := (float(x) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := 0.0
			if r < 1.0:
				var u := 1.0 - r
				a = u * u * (3.0 - 2.0 * u)
				a = pow(a, 1.35)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_radial_glow_tex = ImageTexture.create_from_image(img)
	return _radial_glow_tex

static func draw_smooth_glow(c: CanvasItem, center: Vector2, rx: float, ry: float, col: Color) -> void:
	if col.a <= 0.002 or rx <= 0.5 or ry <= 0.5:
		return
	var tex := _get_radial_glow_tex()
	c.draw_texture_rect(tex, Rect2(center.x - rx, center.y - ry, rx * 2.0, ry * 2.0), false, col)

static func draw_soft_ellipse_shadow(canvas: CanvasItem, center: Vector2, rx: float, ry: float, max_alpha: float = 0.52) -> void:
	if max_alpha <= 0.002 or rx <= 0.5 or ry <= 0.5:
		return
	var tex := _get_radial_glow_tex()
	canvas.draw_texture_rect(
		tex,
		Rect2(center.x - rx, center.y - ry, rx * 2.0, ry * 2.0),
		false,
		Color(0.02, 0.01, 0.005, max_alpha)
	)

static func draw_stage_spotlight(c: CanvasItem, center: Vector2, rx: float, ry: float, alpha: float = 0.18, tint: Color = Color(1.0, 0.80, 0.36)) -> void:
	draw_smooth_glow(c, center, rx * 1.15, ry * 1.15, Color(tint.r, tint.g, tint.b, alpha * 0.72))
	draw_smooth_glow(c, center, rx * 0.62, ry * 0.62, Color(minf(1.0, tint.r + 0.10), minf(1.0, tint.g + 0.12), minf(1.0, tint.b + 0.22), alpha * 0.64))

static func draw_stage_aura(c: CanvasItem, center: Vector2, radius: float, aura_id: String, pulse: float = 0.0) -> void:
	if aura_id == "aura_none" or aura_id.is_empty():
		return
	var p := clampf(pulse, 0.0, 1.0)
	if aura_id == "aura_staff":
		var gold := Color(0.96, 0.80, 0.42)
		draw_smooth_glow(c, center, radius * (1.28 + p * 0.14), radius * (0.98 + p * 0.10), Color(gold.r, gold.g, gold.b, 0.22 + p * 0.16))
		for ring_i in range(3):
			var r := radius * (0.68 + float(ring_i) * 0.14) * (1.0 + p * 0.05)
			c.draw_arc(center, r, 0.0, TAU, 48, Color(gold.r, gold.g, gold.b, (0.44 - float(ring_i) * 0.10) + p * 0.18), 1.4, true)
		var f_bold := font_bold()
		for k in range(5):
			var ang := -PI * 0.85 + float(k) * 0.42
			var orb_r := radius * (0.86 + p * 0.05)
			var pt := center + Vector2(cos(ang) * orb_r, sin(ang) * orb_r * 0.72)
			c.draw_circle(pt, 5.5, Color(1.0, 0.86, 0.48, 0.34 + p * 0.25))
			c.draw_circle(pt, 2.4, Color(1.0, 0.95, 0.76, 0.86))
			if k == 0 or k == 4:
				c.draw_string(f_bold, pt + Vector2(-5.0, -7.0), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.88, 0.54, 0.78 + p * 0.20))
	elif aura_id == "aura_starlight":
		var ice := Color(0.62, 0.86, 1.0)
		var champ := Color(0.98, 0.90, 0.68)
		draw_smooth_glow(c, center, radius * (1.36 + p * 0.16), radius * (1.06 + p * 0.12), Color(ice.r, ice.g, ice.b, 0.24 + p * 0.16))
		c.draw_arc(center, radius * (0.82 + p * 0.06), -PI * 0.95, -PI * 0.05, 42, Color(ice.r, ice.g, ice.b, 0.56 + p * 0.24), 2.0, true)
		c.draw_arc(center, radius * (0.94 + p * 0.06), 0.15, PI - 0.15, 42, Color(champ.r, champ.g, champ.b, 0.38 + p * 0.20), 1.4, true)
		for k in range(8):
			var ang := TAU * float(k) / 8.0 + 0.3
			var dist := radius * (0.72 + float(k % 3) * 0.14 + p * 0.06)
			var pt := center + Vector2(cos(ang) * dist, sin(ang) * dist * 0.76)
			var m_col := ice if (k % 2 == 0) else champ
			draw_smooth_glow(c, pt, 10.0, 10.0, Color(m_col.r, m_col.g, m_col.b, 0.42 + p * 0.24))
			c.draw_circle(pt, 2.6 + p * 0.8, Color(1.0, 0.98, 0.94, 0.92))

	elif aura_id == "aura_baroque":
		var gold := Color(1.0, 0.84, 0.44)
		var ivory := Color(1.0, 0.96, 0.82)
		var amber := Color(0.88, 0.60, 0.20)
		draw_smooth_glow(c, center, radius * (1.38 + p * 0.14), radius * (1.12 + p * 0.12), Color(gold.r, gold.g, gold.b, 0.28 + p * 0.16))
		for k in range(16):
			var ang := TAU * float(k) / 16.0
			var is_long := (k % 2 == 0)
			var inner_r := radius * (0.48 if is_long else 0.56)
			var outer_r := radius * ((1.04 if is_long else 0.86) + p * 0.07)
			var half_w := (0.068 if is_long else 0.048)
			var p_left := center + Vector2.from_angle(ang - half_w) * inner_r
			var p_tip := center + Vector2.from_angle(ang) * outer_r
			var p_right := center + Vector2.from_angle(ang + half_w) * inner_r
			var ray_col := Color(gold if is_long else amber, (0.68 if is_long else 0.48) + p * 0.20)
			c.draw_colored_polygon(PackedVector2Array([p_left, p_tip, p_right]), ray_col)
		c.draw_arc(center, radius * (0.78 + p * 0.04), 0.0, TAU, 56, Color(gold.r, gold.g, gold.b, 0.72 + p * 0.20), 2.2, true)
		c.draw_arc(center, radius * (0.92 + p * 0.05), 0.0, TAU, 56, Color(ivory.r, ivory.g, ivory.b, 0.46 + p * 0.18), 1.4, true)
		for k in range(8):
			var ang := TAU * float(k) / 8.0 + PI / 8.0
			var pt := center + Vector2.from_angle(ang) * (radius * (0.92 + p * 0.05))
			draw_twinkle(c, pt, 6.5 + p * 3.5, Color(ivory, 0.88))

static func _fx_ellipse(c: CanvasItem, pos: Vector2, rx: float, ry: float, color: Color, weight: float, start: float = 0.0, end: float = TAU) -> void:
	var points := PackedVector2Array()
	var segments := maxi(10, ceili(absf(end - start) * 7.0))
	for k in range(segments + 1):
		var a := lerpf(start, end, float(k) / float(segments))
		points.append(pos + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_polyline(points, color, weight, true)

static func _fx_spark(c: CanvasItem, pos: Vector2, radius: float, color: Color) -> void:
	if radius < 1.2:
		return
	var shape := PackedVector2Array()
	for i in range(8):
		var angle := PI * float(i) * 0.25
		var r := radius * (1.0 if i % 2 == 0 else 0.22)
		shape.append(pos + Vector2(cos(angle) * 0.80, sin(angle)) * r)
	c.draw_colored_polygon(shape, color)

static func draw_hit_fx_burst(c: CanvasItem, center: Vector2, fx_id: String, lane_col: Color, col: Color, progress: float, strength: float = 1.0) -> void:
	var prog := clampf(progress, 0.0, 1.0)
	var k := 1.0 - pow(1.0 - prog, 2.3)
	var fade := pow(1.0 - prog, 1.45)
	if fade <= 0.01:
		return
	var flare := 0.70 + strength * 0.36
	var cream := Color("fff9e4")
	var gold := Color("ffd670")
	match fx_id:
		"fx_gold_notes":
			var champ := Color("fff4cf")
			var pillar_h := (275.0 if strength >= 1.0 else 180.0) * (1.0 - k * 0.30)
			var pillar_w := (84.0 if strength >= 1.0 else 56.0) * (1.0 - k * 0.40)
			var top_pt := center + Vector2(0.0, -pillar_h)
			c.draw_polygon(
				PackedVector2Array([top_pt + Vector2(-pillar_w * 0.58, 0), top_pt + Vector2(pillar_w * 0.58, 0), center + Vector2(pillar_w, 0), center + Vector2(-pillar_w, 0)]),
				PackedColorArray([Color(gold, 0.0), Color(gold, 0.0), Color(gold, fade * 0.42), Color(gold, fade * 0.42)])
			)
			draw_smooth_glow(c, center, 185.0 * flare, 74.0, Color(gold, fade * 0.96))
			draw_smooth_glow(c, center, 92.0, 38.0, Color(champ, fade))
			# Three golden staff concentric wave rings.
			for ri in range(3):
				var rr := (32.0 + float(ri) * 18.0) + k * (74.0 + float(ri) * 20.0)
				_fx_ellipse(c, center, rr, rr * 0.33, Color(champ if ri == 1 else gold, fade * (0.95 - float(ri) * 0.2)), (2.8 - float(ri) * 0.6) * flare)
			# Rising glowing musical notes & golden dust.
			var f_note := font_bold()
			var ncount := 10 if strength >= 1.0 else 6
			for i in range(ncount):
				var spread := (float(i) - float(ncount - 1) * 0.5) * (20.0 if strength >= 1.0 else 16.0)
				var lift := 22.0 + k * (92.0 + float((i * 19) % 72))
				var pt := center + Vector2(spread * (0.6 + k * 0.65) + sin(prog * 7.0 + float(i)) * 8.0, -lift)
				var glyph := "♫" if (i % 3 == 0) else "♪"
				var sz := (24 if (i % 2 == 0) else 19)
				draw_smooth_glow(c, pt, 16.0, 16.0, Color(gold, fade * 0.48))
				c.draw_string(f_note, pt + Vector2(-7.0, 7.0), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(champ if i % 2 == 0 else gold, fade))
			for j in range(12):
				var a := -PI * (0.08 + 0.84 * fposmod(float(j) * 0.618, 1.0))
				var pt := center + Vector2(cos(a) * (45.0 + k * 112.0), sin(a) * (26.0 + k * 66.0))
				_fx_spark(c, pt, (8.0 + float(j % 4) * 2.0) * fade, Color(champ, fade))
			# Warm ivory core diamond burst.
			var dr := 34.0 * fade * flare
			c.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -dr), center + Vector2(dr * 1.4, 0), center + Vector2(0, dr), center + Vector2(-dr * 1.4, 0)]), Color(champ, fade * 0.90))
			_fx_spark(c, center, 44.0 * fade * strength, Color(Color.WHITE, fade))
		"fx_petal":
			var crimson := Color("ff5c8a")
			var ruby := Color("e62b5c")
			var warm := Color("ffbe6b")
			var pillar_h := (265.0 if strength >= 1.0 else 175.0) * (1.0 - k * 0.34)
			var pillar_w := (82.0 if strength >= 1.0 else 56.0) * (1.0 - k * 0.44)
			var top_pt := center + Vector2(0.0, -pillar_h)
			c.draw_polygon(
				PackedVector2Array([top_pt + Vector2(-pillar_w * 0.62, 0), top_pt + Vector2(pillar_w * 0.62, 0), center + Vector2(pillar_w, 0), center + Vector2(-pillar_w, 0)]),
				PackedColorArray([Color(warm, 0.0), Color(warm, 0.0), Color(ruby, fade * 0.38), Color(ruby, fade * 0.38)])
			)
			draw_smooth_glow(c, center, 180.0 * flare, 72.0, Color(crimson, fade * 0.94))
			draw_smooth_glow(c, center, 86.0, 36.0, Color(warm, fade * 0.85))
			_fx_ellipse(c, center, 48.0 + k * 96.0, 16.0 + k * 34.0, Color(crimson, fade), 3.4 * flare)
			_fx_ellipse(c, center, 30.0 + k * 124.0, 10.0 + k * 42.0, Color(warm, fade * 0.86), 2.2)
			# 16 fluttering curved rose petals with angular drift.
			var pcount := 16 if strength >= 1.0 else 9
			for i in range(pcount):
				var base_a := -PI * (0.04 + 0.92 * fposmod(float(i) * 0.547, 1.0))
				var drift := sin(prog * 8.0 + float(i) * 1.3) * 14.0
				var dist := (50.0 + fposmod(float(i) * 23.1, 102.0)) * flare * k
				var pt := center + Vector2(cos(base_a) * dist + drift, sin(base_a) * dist * 0.78 + prog * prog * 42.0)
				var rot := base_a + prog * 2.8 * (1.0 if i % 2 == 0 else -1.0)
				var ps := (9.5 + float(i % 4) * 2.5) * (0.65 + 0.35 * fade)
				var petal := PackedVector2Array([
					pt + Vector2(-ps, 0).rotated(rot),
					pt + Vector2(-ps * 0.25, -ps * 0.85 * 0.58).rotated(rot),
					pt + Vector2(ps * 1.15, 0).rotated(rot),
					pt + Vector2(-ps * 0.25, ps * 0.85 * 0.58).rotated(rot),
				])
				var pcol := crimson if (i % 3 == 0) else (ruby if (i % 3 == 1) else warm)
				c.draw_colored_polygon(petal, Color(pcol, fade))
			for j in range(10):
				var a := -PI * (0.1 + 0.8 * float(j) / 9.0)
				var pt := center + Vector2(cos(a) * (40.0 + k * 90.0), sin(a) * (24.0 + k * 56.0))
				c.draw_circle(pt, 3.0 * fade, Color(warm, fade), true, -1.0, true)
			_fx_spark(c, center, 42.0 * fade * strength, Color(cream, fade))
		"fx_celestial":
			var cyan := Color("80d8ff")
			var violet := Color("b88cff")
			var star_w := Color("eef9ff")
			var pillar_h := (310.0 if strength >= 1.0 else 200.0) * (1.0 - k * 0.28)
			var pillar_w := (88.0 if strength >= 1.0 else 58.0) * (1.0 - k * 0.42)
			var top_pt := center + Vector2(0.0, -pillar_h)
			c.draw_polygon(
				PackedVector2Array([top_pt + Vector2(-pillar_w * 0.50, 0), top_pt + Vector2(pillar_w * 0.50, 0), center + Vector2(pillar_w, 0), center + Vector2(-pillar_w, 0)]),
				PackedColorArray([Color(violet, 0.0), Color(violet, 0.0), Color(cyan, fade * 0.42), Color(cyan, fade * 0.42)])
			)
			draw_smooth_glow(c, center, 195.0 * flare, 78.0, Color(violet, fade * 0.84))
			draw_smooth_glow(c, center, 130.0 * flare, 54.0, Color(cyan, fade * 0.90))
			# Three tilted star-orbit rings (pure point transform so caller transforms remain intact).
			for oi in range(3):
				var tilt := (-0.28 + float(oi) * 0.28)
				var orx := (48.0 + float(oi) * 20.0) + k * (86.0 + float(oi) * 20.0)
				var ory := orx * 0.30
				var ring_pts := PackedVector2Array()
				for si in range(41):
					var ra := TAU * float(si) / 40.0
					ring_pts.append(center + Vector2(cos(ra) * orx, sin(ra) * ory).rotated(tilt))
				c.draw_polyline(ring_pts, Color(cyan if oi % 2 == 0 else violet, fade * 0.90), 2.4 - float(oi) * 0.3, true)
				var star_ang := prog * 4.5 + float(oi) * 2.1
				_fx_spark(c, center + Vector2(cos(star_ang) * orx, sin(star_ang) * ory).rotated(tilt), 11.0 * fade, Color(star_w, fade))
			# Streaming comet-tail rays & sharp diamond starbursts.
			var ccount := 16 if strength >= 1.0 else 9
			for i in range(ccount):
				var a := -PI * (0.04 + 0.92 * fposmod(float(i) * 0.635, 1.0))
				var dir := Vector2(cos(a), sin(a) * 0.82)
				var dist := (68.0 + fposmod(float(i) * 21.7, 94.0)) * flare
				var p := center + dir * dist * k
				var tail := p - dir * ((1.0 - k) * 42.0 + 10.0)
				var rcol := cyan if (i % 2 == 0) else violet
				c.draw_line(tail, p, Color(rcol, fade * 0.82), 2.6, true)
				_fx_spark(c, p, (9.0 + float(i % 3) * 3.0) * fade, Color(star_w, fade))
			_fx_spark(c, center, 56.0 * fade * strength, Color(Color.WHITE, fade))
			_fx_spark(c, center, 34.0 * fade * strength, Color(cyan, fade))
		_:
			# Default: "fx_prism" — crisp crystal pillar, double shockwaves, shards & flare wings.
			var pillar_h := (290.0 if strength >= 1.0 else 190.0) * (1.0 - k * 0.35)
			var pillar_w := (86.0 if strength >= 1.0 else 60.0) * (1.0 - k * 0.45)
			var top_pt := center + Vector2(0.0, -pillar_h)
			c.draw_polygon(
				PackedVector2Array([top_pt + Vector2(-pillar_w * 0.65, 0), top_pt + Vector2(pillar_w * 0.65, 0), center + Vector2(pillar_w, 0), center + Vector2(-pillar_w, 0)]),
				PackedColorArray([Color(lane_col, 0.0), Color(lane_col, 0.0), Color(col, fade * 0.34), Color(col, fade * 0.34)])
			)
			draw_smooth_glow(c, center, 190.0 * flare, 78, Color(col, fade * 0.98))
			draw_smooth_glow(c, center, 98, 42, Color(cream, fade))
			_fx_ellipse(c, center, 52 + k * 98, 17 + k * 42, Color(col, fade), 3.8 * flare)
			_fx_ellipse(c, center, 34 + k * 84, 11 + k * 30, Color(Color.WHITE, fade * 0.94), 2.2)
			if strength >= 1.0:
				_fx_ellipse(c, center, 68 + k * 126, 22 + k * 54, Color(lane_col, fade * 0.72), 2.0)
			for i in range(18 if strength >= 1.0 else 9):
				var a := -PI * (0.05 + 0.90 * fposmod(float(i) * 0.58, 1.0))
				var dir := Vector2(cos(a), sin(a) * 0.76)
				var dist := (64.0 + fposmod(i * 19.37, 86.0)) * flare
				var p := center + dir * dist * k + Vector2(0, prog * prog * 34)
				var ray := Color(col if i % 3 else lane_col, fade)
				var streak := (1.0 - k) * (24.0 + float(i % 3) * 12)
				var side := dir.orthogonal() * 2.5
				c.draw_colored_polygon(PackedVector2Array([p - side, p - dir * streak, p + side, p + dir * 6.0]), ray)
				if i % 3 == 0:
					_fx_spark(c, p + dir * 11, 9.5 * fade, Color(cream, fade))
				elif strength >= 1.0 and i % 5 == 0:
					c.draw_string(font_bold(), p + Vector2(-5.0, -4.0), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(gold, fade))
			_fx_spark(c, center, fade * 48.0 * strength, Color(Color.WHITE, fade))
			if strength >= 1.0:
				for sx in [-1.0, 1.0]:
					c.draw_colored_polygon(PackedVector2Array([
						center + Vector2(sx * 16.0, -5.0 * fade),
						center + Vector2(sx * (148.0 + k * 42.0), 0.0),
						center + Vector2(sx * 16.0, 5.0 * fade),
					]), Color(cream, fade * 0.82))
			c.draw_line(center - Vector2(126, 0), center + Vector2(126, 0), Color(cream, fade), 3.2, true)

const GOLD := Color("#ffe298")
const ICE := Color("#8af2ff")
const ROSE := Color("#ffa2c7")
const PAPER := Color("#fff9ef")
const DETAIL := Color("#c4d5f4")
const INK := Color("#091431")
const LINE := Color("#81b6fb66")

static func stage_texture(theme_id: String = "") -> Texture2D:
	var key := str(GameData.get_equipped_theme()["id"]) if theme_id.is_empty() else theme_id
	var name: String = {"theme_swan": "swan", "theme_crimson": "crimson", "theme_jade": "jade"}.get(key, "concert")
	var path := "res://assets/art/%s.webp" % name
	return get_tex(path if ResourceLoader.exists(path) else "res://assets/art/concert.webp")

# Keep the zodiac directly behind the soloist when the controls sit to one side.
static func add_concert_backdrop(parent: Control, focal_x: float = 640.0, brightness: float = 1.0) -> TextureRect:
	var bg := TextureRect.new()
	bg.texture = stage_texture()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var width := 1280.0 + 2.0 * absf(focal_x - 640.0)
	bg.size = Vector2(width, width * 9.0 / 16.0)
	bg.position = Vector2(focal_x, 360.0) - bg.size * 0.5
	bg.modulate = Color(brightness, brightness, brightness, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	return bg

static func draw_fade(c: CanvasItem, box: Rect2, start_col: Color, end_col: Color, horizontal := true) -> void:
	var pts := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	var cols := PackedColorArray([start_col, end_col if horizontal else start_col, end_col, start_col if horizontal else end_col])
	c.draw_polygon(pts, cols)

static func draw_menu_shade(c: CanvasItem, edge: float) -> void:
	draw_fade(c, Rect2(edge - 430.0, 0, 430, 720), Color("#030b2200"), Color("#030b22ed"))
	draw_fade(c, Rect2(edge, 0, 1280.0 - edge, 720), Color("#030b22ed"), Color("#0d1843dc"))

static func draw_centered(c: CanvasItem, center: Vector2, text: String, font: Font, fs: int, col: Color, tracking: float = 0.0) -> void:
	var w := tracked_width(font, text, fs, tracking)
	var baseline := center.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
	draw_tracked_string(c, font, Vector2(center.x - w * 0.5, baseline), text, fs, col, tracking)

static func draw_twinkle(c: CanvasItem, center: Vector2, size: float, tint: Color) -> void:
	# Tiny concave stars lose winding precision near the edges of the stage.
	# A single soft glint keeps the fade smooth below one logical pixel.
	if size < 0.25 or tint.a < 0.01:
		return
	if size < 1.25:
		draw_smooth_glow(c, center, 2.3, 2.3, Color(tint, tint.a * size * 0.7))
		return
	var p := PackedVector2Array()
	for i in 8:
		p.append(center + Vector2.from_angle(i * PI / 4.0) * size * (1.0 if i % 2 == 0 else 0.20))
	c.draw_colored_polygon(p, tint)

static func skin_tex(skin_id: String) -> Texture2D:
	var path := "res://assets/skins/%s.png" % skin_id
	return get_tex(path if ResourceLoader.exists(path) else "res://assets/skins/skin_classic.png")

static func back_tex(back_id: String) -> Texture2D:
	if back_id in ["", "back_none"]:
		return null
	return get_tex("res://assets/back/%s.png" % back_id)

static func podium_tex(podium_id: String) -> Texture2D:
	return get_tex("res://assets/art/podium.webp" if podium_id in ["", "podium_star"] else "res://assets/art/%s.webp" % podium_id)

static func draw_back_ornament(c: CanvasItem, back_id: String, center: Vector2, size_w: float, pulse: float, t: float) -> void:
	var tex := back_tex(back_id)
	if tex == null:
		return
	var extent := Vector2(1, 1.0 / tex.get_size().aspect()) * size_w * (1.0 + 0.025 * pulse)
	var angle := t * 0.14 if back_id == "back_astrolabe" else 0.0
	# Rotate the quad itself so nested previews retain the caller's draw transform.
	var uv := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	var points := PackedVector2Array()
	for corner in uv:
		points.append(center + ((corner - Vector2.ONE * 0.5) * extent).rotated(angle))
	c.draw_polygon(points, PackedColorArray([Color.WHITE]), uv, tex)

static func draw_podium(c: CanvasItem, feet: Vector2, radius: float, tint: Color, pulse: float, t: float, podium_id := "") -> void:
	if podium_id.is_empty():
		podium_id = str(GameData.get_equipped_podium()["id"])
	var size := Vector2(radius * 2.0, radius * 2.0 / 3.0)
	var rect := Rect2(feet - size * Vector2(0.5, 0.39), size)
	draw_smooth_glow(c, feet, radius * 1.8, radius * 0.42, Color(tint, 0.22 + 0.16 * pulse))
	c.draw_texture_rect(podium_tex(podium_id), rect, false)
	draw_soft_ellipse_shadow(c, feet, radius * 0.67, radius * 0.086, 0.85)
	for i in 2:
		var a := float(i) * PI + t * 0.4
		var pos := feet + Vector2(cos(a) * 0.96, sin(a) * 0.104 + 0.025) * radius
		draw_smooth_glow(c, pos, 24.0, 12.0, Color(tint, 0.44 + 0.2 * pulse))
		draw_twinkle(c, pos, 3.0 + 3.0 * pulse, PAPER)

static func foot_drop(_inst: String) -> float:
	# All 16 whole-drawn penguin sprites are bottom-trimmed uniformly.
	return 0.0

static func draw_soloist(c: CanvasItem, inst: String, aura: String, feet: Vector2, h: float, radius: float, tint: Color, pulse: float, t: float, mod: Color = Color.WHITE, back_id := "__equipped__", podium_id := "__equipped__") -> void:
	if back_id == "__equipped__":
		back_id = str(GameData.get_equipped_back().id)
	if podium_id == "__equipped__":
		podium_id = str(GameData.get_equipped_podium().id)
	var grounded := inst in ["piano", "snare_drum", "drum_kit", "cello", "guzheng", "marimba"]
	_draw_artist(c, penguin_tex(inst), aura, back_id, podium_id, feet, h, radius, tint, pulse, t, mod, grounded)

static func draw_conductor(c: CanvasItem, skin_id: String, aura: String, back_id: String, podium_id: String, feet: Vector2, h: float, radius: float, tint: Color, pulse: float, t: float, mod: Color = Color.WHITE) -> void:
	_draw_artist(c, skin_tex(skin_id), aura, back_id, podium_id, feet, h, radius, tint, pulse, t, mod, false)

static func _draw_artist(c: CanvasItem, tex: Texture2D, aura: String, back_id: String, podium_id: String, feet: Vector2, h: float, radius: float, tint: Color, pulse: float, t: float, mod: Color, grounded: bool) -> void:
	if tex == null:
		return
	var asp := tex.get_size().aspect()
	var draw_h := h
	var draw_w := draw_h * asp
	var max_w := radius * 2.25
	if draw_w > max_w:
		var k := max_w / draw_w
		draw_w *= k
		draw_h *= k
	draw_stage_spotlight(c, feet - Vector2(0.0, draw_h * 0.45), radius * 1.45, draw_h * 0.62, 0.19 + pulse * 0.08, tint)
	draw_podium(c, feet, radius, tint, pulse, t, podium_id)
	var base := Transform2D(0.0, feet) if grounded else Transform2D(sin(t * 2.5) * 0.009, feet + Vector2(0.0, -pulse * 3.6))
	c.draw_set_transform_matrix(base)
	draw_stage_aura(c, Vector2(0.0, -draw_h * 0.50), draw_h * 0.56, aura, pulse)
	draw_back_ornament(c, back_id, Vector2(0, -draw_h * 0.50), minf(draw_h * 1.54, radius * 2.42), pulse, t)
	c.draw_texture_rect(tex, Rect2(-draw_w * 0.5, -draw_h * 0.97, draw_w, draw_h), false, mod)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for side in [-1, 1]:
		var rim := feet + Vector2(side * radius * 0.91, radius * 0.09)
		draw_twinkle(c, rim, radius * (0.024 + 0.018 * pulse), Color(tint, 0.85))

static func action(parent: Control, rect: Rect2, text: String, callback: Callable, variant: String = "secondary", font_size: int = 19) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	style_glass_button(button, font_size, variant)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

static func add_mute(parent: Control, pos := Vector2(1204.0, 16.0)) -> Button:
	var button := Button.new()
	button.position = pos
	button.size = Vector2(48.0, 44.0)
	style_glass_button(button, 16, "ghost")
	button.tooltip_text = "打开声音" if AudioSynth.is_muted() else "静音"
	button.pressed.connect(func():
		AudioSynth.toggle_mute()
		button.tooltip_text = "打开声音" if AudioSynth.is_muted() else "静音"
		button.queue_redraw()
	)
	button.draw.connect(func():
		var ctr := button.size * 0.5
		var colour := GOLD if button.is_hovered() else PAPER
		var points := PackedVector2Array([Vector2(-11, -4), Vector2(-6, -4), Vector2(0, -10), Vector2(0, 10), Vector2(-6, 4), Vector2(-11, 4)])
		for i in points.size():
			points[i] += ctr
		button.draw_colored_polygon(points, colour)
		if AudioSynth.is_muted():
			button.draw_line(ctr + Vector2(4, -4), ctr + Vector2(12, 4), ROSE, 2.0, true)
			button.draw_line(ctr + Vector2(4, 4), ctr + Vector2(12, -4), ROSE, 2.0, true)
		else:
			for radius in [6.0, 10.0]:
				button.draw_arc(ctr, radius, -0.85, 0.85, 16, colour, 2.0, true)
	)
	parent.add_child(button)
	return button

static func add_back(parent: Control, callback: Callable, label: String = "返回大厅") -> void:
	action(parent, Rect2(26.0, 16.0, 124.0, 44.0), "‹  " + label, callback, "ghost", 18)

static func draw_header(c: CanvasItem, title: String, coins: int, stars: Dictionary = {}) -> void:
	draw_top_bar_bg(c, 1280.0, 76.0)
	c.draw_string(font_bold(), Vector2(177.0, 48.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 29, PAPER)
	draw_coin_pill(c, Rect2(1056, 18, 123, 40), coins)
	if not stars.is_empty():
		draw_star(c, Vector2(909, 38), 11.5, true)
		draw_centered(c, Vector2(977.0, 38.0), "%d / %d" % [int(stars["earned"]), int(stars["max"])], font_score(), 23, PAPER, 0.6)
		c.draw_line(Vector2(1040, 28), Vector2(1040, 48), LINE, 1.0, true)

static func make_glass_stylebox(bg: Color = Color(0.06, 0.05, 0.075, 0.86), border: Color = Color(0.88, 0.70, 0.34, 0.42), radius: int = 14, border_w: int = 1, shadow_sz: int = 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow_sz > 0:
		sb.shadow_color = Color(0.01, 0.008, 0.015, 0.55)
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb

static func draw_glass_panel(c: CanvasItem, rect: Rect2, radius: float = 14.0, highlight: bool = false, tint: Color = Color(0.957, 0.788, 0.420), bg_alpha: float = 0.84) -> void:
	var r_int := maxi(0, int(round(radius)))
	var bg := Color(Color("#192e56") if highlight else Color("#071331"), bg_alpha)
	var bcol := Color(tint.r, tint.g, tint.b, 0.82 if highlight else 0.34)
	var sb := make_glass_stylebox(bg, bcol, mini(r_int, 8), 2 if highlight else 1, 0)
	c.draw_style_box(sb, rect)
	# Subtle warm top bevel shimmer inside the glass frame
	var inset := clampf(radius * 0.75, 8.0, 20.0)
	if rect.size.x > inset * 2.5:
		c.draw_line(
			Vector2(rect.position.x + inset, rect.position.y + 1.5),
			Vector2(rect.end.x - inset, rect.position.y + 1.5),
			Color(1.0, 0.96, 0.86, 0.24 if highlight else 0.11),
			1.0,
			true
		)

static func style_glass_button(btn: Button, font_size: int = 18, variant: String = "secondary") -> void:
	btn.add_theme_font_override("font", font_bold())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var base := Color("#122951ed")
	var edge := Color("#9bbcf78c")
	var label := PAPER
	var hover := Color("#215091")
	match variant:
		"primary":
			base = Color("#ffda88")
			edge = Color("#fff3c4")
			label = Color("#2a1931")
			hover = Color("#ffeba9")
		"ghost":
			base = Color("#07153591")
			label = DETAIL
			edge = Color("#88b8f655")
			hover = Color("#143769")
		"danger":
			base = Color("#592645")
			label = Color("#ffe6ec")
			edge = Color("#ff9fb5aa")
			hover = Color("#943557")
	var states := {
		"normal": [base, edge, label],
		"hover": [hover, PAPER, label if variant == "primary" else PAPER],
		"pressed": [base.darkened(0.20), edge, label],
		"disabled": [Color("#0c19339d"), Color("#93bcfd36"), Color("#9eb2d2")],
	}
	for key in states:
		var colors: Array = states[key]
		var box := make_glass_stylebox(colors[0], colors[1], 7, 1, 0)
		box.content_margin_left = 11
		box.content_margin_right = 11
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		if variant == "primary" and key != "disabled" and key != "pressed":
			box.shadow_color = Color("#eaa83c42")
			box.shadow_size = 8
			box.shadow_offset = Vector2(0, 3)
		btn.add_theme_stylebox_override(key, box)
		var col_name := "font_color" if key == "normal" else "font_%s_color" % key
		btn.add_theme_color_override(col_name, colors[2])
	var ring := make_glass_stylebox(Color.TRANSPARENT, ICE, 7, 2, 0)
	ring.draw_center = false
	ring.expand_margin_left = 3.0
	ring.expand_margin_right = 3.0
	ring.expand_margin_top = 3.0
	ring.expand_margin_bottom = 3.0
	btn.add_theme_stylebox_override("focus", ring)

static func style_glass_input(le: LineEdit, font_size: int = 19) -> void:
	le.add_theme_font_override("font", font_regular())
	le.add_theme_font_size_override("font_size", font_size)
	le.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	le.add_theme_color_override("font_placeholder_color", Color(0.68, 0.62, 0.54, 0.85))
	le.add_theme_color_override("caret_color", Color(0.98, 0.82, 0.42))

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#06132bec")
	sb.border_color = LINE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8

	var focus_sb := sb.duplicate() as StyleBoxFlat
	focus_sb.bg_color = Color("#112242")
	focus_sb.border_color = ICE
	focus_sb.set_border_width_all(2)

	le.add_theme_stylebox_override("normal", sb)
	le.add_theme_stylebox_override("focus", focus_sb)

static func draw_top_bar_bg(c: CanvasItem, width: float, height: float = 64.0) -> void:
	draw_fade(c, Rect2(0.0, 0.0, width, height), Color("#020920f2"), Color("#071531b7"), false)
	c.draw_line(Vector2(0.0, height), Vector2(width, height), Color("#a3d2ff44"), 1.0)
	draw_fade(c, Rect2(0.0, height, 460.0, 1.0), GOLD, Color(GOLD, 0.0))

static func draw_coin_pill(c: CanvasItem, rect: Rect2, coins: int) -> void:
	var cy := rect.get_center().y
	draw_coin_medallion(c, Vector2(rect.position.x + 20.0, cy), 12.8)
	var fs := 22 if coins < 1000000 else 17
	c.draw_string(font_score(), Vector2(rect.position.x + 43.0, cy + fs * 0.35), str(coins), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 43.0, fs, GOLD)

static func draw_difficulty_pips(c: CanvasItem, pos: Vector2, level: int, col: Color = Color(0.96, 0.78, 0.38)) -> void:
	var lv := clampi(level, 1, 3)
	for i in range(3):
		var ctr := pos + Vector2(float(i) * 14.0, 0.0)
		var filled := i < lv
		var r := 4.4
		var pts := PackedVector2Array([
			ctr + Vector2(0.0, -r),
			ctr + Vector2(r, 0.0),
			ctr + Vector2(0.0, r),
			ctr + Vector2(-r, 0.0),
		])
		if filled:
			c.draw_colored_polygon(pts, col)
		else:
			c.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.16))
			pts.append(pts[0])
			c.draw_polyline(pts, Color(col.r, col.g, col.b, 0.45), 1.0, true)

static func draw_ornamental_divider(c: CanvasItem, cx: float, y: float, half_w: float, col: Color = Color(0.88, 0.70, 0.36, 0.80)) -> void:
	var soft := Color(col.r, col.g, col.b, col.a * 0.50)
	var center_gap := minf(16.0, maxf(10.0, half_w * 0.22))
	var sec_gap := center_gap + 4.5
	var sec_hw := half_w * 0.86
	c.draw_line(Vector2(cx - half_w, y), Vector2(cx - center_gap, y), col, 1.35, true)
	c.draw_line(Vector2(cx + center_gap, y), Vector2(cx + half_w, y), col, 1.35, true)
	if sec_hw > sec_gap + 4.0:
		c.draw_line(Vector2(cx - sec_hw, y + 3.2), Vector2(cx - sec_gap, y + 3.2), soft, 0.85, true)
		c.draw_line(Vector2(cx + sec_gap, y + 3.2), Vector2(cx + sec_hw, y + 3.2), soft, 0.85, true)
	c.draw_circle(Vector2(cx - half_w, y), 1.5, col)
	c.draw_circle(Vector2(cx + half_w, y), 1.5, col)
	var ds := clampf(half_w / 72.0, 0.62, 1.0)
	var diam := PackedVector2Array([
		Vector2(cx, y - 5.0 * ds), Vector2(cx + 7.0 * ds, y),
		Vector2(cx, y + 5.0 * ds), Vector2(cx - 7.0 * ds, y),
	])
	c.draw_colored_polygon(diam, Color(0.95, 0.78, 0.38, col.a))
	var diam_in := PackedVector2Array([
		Vector2(cx, y - 2.3 * ds), Vector2(cx + 3.2 * ds, y),
		Vector2(cx, y + 2.3 * ds), Vector2(cx - 3.2 * ds, y),
	])
	c.draw_colored_polygon(diam_in, Color(1.0, 0.96, 0.80, col.a * 0.84))

static func draw_coin_medallion(c: CanvasItem, center: Vector2, radius: float = 12.0) -> void:
	c.draw_circle(center + Vector2(1.0, 1.5), radius, Color(0.05, 0.02, 0.01, 0.50))
	c.draw_circle(center, radius, Color(0.96, 0.76, 0.24, 1.0))
	c.draw_circle(center + Vector2(-radius * 0.12, -radius * 0.12), radius * 0.76, Color(1.0, 0.88, 0.46, 0.86))
	c.draw_circle(center, radius * 0.74, Color(0.84, 0.58, 0.14, 0.92))
	c.draw_arc(center, radius, 0.0, TAU, 28, Color(0.56, 0.36, 0.08, 0.95), 1.5, true)
	var fs := maxi(10, int(round(radius * 1.15)))
	var f := font_bold()
	var gw := f.get_string_size("♪", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(f, Vector2(center.x - gw * 0.5, center.y + float(fs) * 0.36), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.97, 0.82, 1.0))

static func draw_star(canvas: CanvasItem, center: Vector2, radius: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * PI / 5.0
		var r := radius if (i % 2 == 0) else radius * 0.44
		pts.append(center + Vector2(cos(ang) * r, sin(ang) * r))
	if filled:
		canvas.draw_circle(center, radius * 1.24, Color(1.0, 0.80, 0.26, 0.22))
		canvas.draw_colored_polygon(pts, Color(1.0, 0.80, 0.26, 1.0))
		var inner := PackedVector2Array()
		for i in range(10):
			var ang := -PI * 0.5 + float(i) * PI / 5.0
			var r := (radius * 0.68) if (i % 2 == 0) else radius * 0.30
			inner.append(center + Vector2(cos(ang) * r, sin(ang) * r))
		canvas.draw_colored_polygon(inner, Color(1.0, 0.95, 0.68, 0.94))
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(0.68, 0.44, 0.08, 0.96), 1.8, true)
	else:
		canvas.draw_colored_polygon(pts, Color(0.54, 0.48, 0.40, 0.32))
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(0.76, 0.64, 0.42, 0.52), 1.4, true)

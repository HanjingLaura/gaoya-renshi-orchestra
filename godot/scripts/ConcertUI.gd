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

# Unified 1:1 2D Paper-Doll Layered Avatar System (512x512 registration canvas).
# Feet baseline sits uniformly at y = 0.885 of square canvas height; crown sits at y = 0.230.
const PAPERDOLL_FEET_Y := 0.885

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

static func paperdoll_tex(layer_name: String) -> Texture2D:
	if layer_name.is_empty():
		return null
	var path := "res://assets/paperdoll/%s.png" % layer_name
	return get_tex(path if ResourceLoader.exists(path) else "")

static func costume_icon_tex(cid: String) -> Texture2D:
	var path := "res://assets/paperdoll/icons/%s.png" % cid
	return get_tex(path if ResourceLoader.exists(path) else "")

static func penguin_tex(_inst: String) -> Texture2D:
	return paperdoll_tex("body_base")

static func costume_tex(cid: String) -> Texture2D:
	return costume_icon_tex(cid)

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

# ---- 9-Layer 1:1 Paper-Doll Layered Avatar Renderer (zero drift, split back/front!) ----
static func _draw_pd_layer(canvas: CanvasItem, rect: Rect2, layer_name: String, mod: Color) -> void:
	var tex := paperdoll_tex(layer_name)
	if tex != null:
		canvas.draw_texture_rect(tex, rect, false, mod)

static func draw_dressed_penguin(canvas: CanvasItem, rect: Rect2, inst: String, equipped: Array = [], mod: Color = Color.WHITE, aura_id: String = "aura_none", beat_pulse: float = 0.0, _base_xform: Transform2D = Transform2D.IDENTITY) -> void:
	var slots := GameData.resolve_equipped_slots(equipped)
	draw_stage_aura(canvas, rect.position + rect.size * Vector2(0.5, 0.54), rect.size.y * 0.42, aura_id, beat_pulse)
	var outfit := str(slots["outfit"])
	var head := str(slots["head"])
	var face := str(slots["face"])
	var back := str(slots["back"])
	var has_inst := not inst.is_empty()
	# Layer 2: Back accessory (wings / golden laurel crest)
	if not back.is_empty():
		_draw_pd_layer(canvas, rect, back, mod)
	# Layer 3: Outfit back layer (cape drapery / swallowtails)
	_draw_pd_layer(canvas, rect, "%s_back" % outfit, mod)
	# Layer 4: Instrument back layer (e.g. trombone rear bell behind collar)
	if has_inst:
		_draw_pd_layer(canvas, rect, "inst_%s_back" % inst, mod)
	# Layer 5: Canonical body base (armless torso when holding an instrument so zero 4-arm glitch!)
	_draw_pd_layer(canvas, rect, "body_torso" if has_inst else "body_base", mod)
	# Layer 6: Outfit front layer (shoulder mantle / collar / tuxedo vest / royal tunic)
	_draw_pd_layer(canvas, rect, "%s_front" % outfit, mod)
	# Layer 7: Face eyewear (shades / monocle / gold glasses)
	if not face.is_empty():
		_draw_pd_layer(canvas, rect, face, mod)
	# Layer 8: Headwear (fedora / plume / top hat / crown)
	if not head.is_empty():
		_draw_pd_layer(canvas, rect, head, mod)
	# Layer 9: Instrument front layer + gripping flipper-arms
	if has_inst:
		_draw_pd_layer(canvas, rect, "inst_%s_front" % inst, mod)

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

static func draw_podium(c: CanvasItem, feet: Vector2, radius: float, tint: Color, pulse: float, t: float) -> void:
	var size := Vector2(radius * 2.0, radius * 2.0 / 3.0)
	var rect := Rect2(feet - size * Vector2(0.5, 0.39), size)
	draw_smooth_glow(c, feet, radius * 1.8, radius * 0.42, Color(tint, 0.22 + 0.16 * pulse))
	c.draw_texture_rect(get_tex("res://assets/art/podium.webp"), rect, false)
	draw_soft_ellipse_shadow(c, feet, radius * 0.67, radius * 0.086, 0.85)
	for i in 2:
		var a := float(i) * PI + t * 0.4
		var pos := feet + Vector2(cos(a) * 0.96, sin(a) * 0.104 + 0.025) * radius
		draw_smooth_glow(c, pos, 24.0, 12.0, Color(tint, 0.44 + 0.2 * pulse))
		draw_twinkle(c, pos, 3.0 + 3.0 * pulse, PAPER)

static func foot_drop(_inst: String) -> float:
	# Canonical 1:1 paper-doll canvas plants all feet uniformly at y = PAPERDOLL_FEET_Y.
	return 0.0

static func draw_soloist(c: CanvasItem, inst: String, equipped: Array, aura: String, feet: Vector2, h: float, radius: float, tint: Color, pulse: float, t: float) -> void:
	# h is the visible body height (~0.66 of the 1:1 registration square); size square uniformly so hats/wings/drums fit!
	var box := minf(h * 1.48, radius * (2.60 if inst == "drum_kit" else 2.50))
	var grounded := inst in ["piano", "snare_drum", "drum_kit", "cello"]
	draw_stage_spotlight(c, feet - Vector2(0.0, box * 0.36), radius * 1.45, box * 0.56, 0.19 + pulse * 0.08, tint)
	draw_podium(c, feet, radius, tint, pulse, t)
	var position := Vector2(-box * 0.5, -box * PAPERDOLL_FEET_Y)
	var base := Transform2D(0.0, feet) if grounded else Transform2D(sin(t * 2.5) * 0.009, feet + Vector2(0.0, -pulse * 3.6))
	c.draw_set_transform_matrix(base)
	draw_dressed_penguin(c, Rect2(position, Vector2(box, box)), inst, equipped, Color.WHITE, aura, pulse, base)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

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

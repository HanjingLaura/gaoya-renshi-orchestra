class_name ConcertUI
extends RefCounted

# Shared warm wooden concert-hall styling, printed concert program typography (LXGW WenKai + Noto Serif Display),
# parchment & brass visual primitives, calibrated per-instrument penguin costume rendering
# (with seamless fedora replacement when the tall silk top hat is worn), and texture caching.

static var _font_reg: Font
static var _font_bold: Font
static var _font_display: Font
static var _tex_cache: Dictionary = {}
static var _hatless_tex_cache: Dictionary = {}
static var _radial_glow_tex: Texture2D = null

# Exact measured normalized anchors [head_x, hat_y, eye_x, eye_y, neck_x, neck_y, baton_x, baton_y, body_scale]
# relative to each penguin sprite's rendered Rect2!
const PENGUIN_ANCHORS := {
	"flute":       [0.655, 0.205, 0.77, 0.25, 0.67, 0.422, 0.87, 0.48, 0.56],
	"clarinet":    [0.375, 0.200, 0.56, 0.23, 0.48, 0.405, 0.21, 0.48, 0.56],
	"trombone":    [0.715, 0.192, 0.72, 0.25, 0.63, 0.415, 0.86, 0.48, 0.54],
	"french_horn": [0.715, 0.205, 0.73, 0.25, 0.60, 0.415, 0.85, 0.49, 0.55],
	"oboe":        [0.585, 0.192, 0.64, 0.23, 0.54, 0.390, 0.82, 0.48, 0.56],
	"violin":      [0.305, 0.208, 0.43, 0.25, 0.38, 0.415, 0.16, 0.48, 0.55],
	"cello":       [0.515, 0.190, 0.57, 0.25, 0.44, 0.415, 0.19, 0.47, 0.55],
	"drum_kit":    [0.520, 0.185, 0.57, 0.22, 0.51, 0.350, 0.70, 0.22, 0.38],
	"piano":       [0.295, 0.175, 0.41, 0.24, 0.36, 0.435, 0.16, 0.46, 0.55],
	"snare_drum":  [0.445, 0.185, 0.61, 0.24, 0.53, 0.395, 0.20, 0.47, 0.56],
}

# Calibrated normalized [monocle_x, monocle_y, temple_x] placing the monocle cleanly BESIDE the outer
# temple of the sunglasses (never a gold ring pasted onto the dark sunglasses lenses!).
const MONOCLE_BESIDE := {
	"flute":       [0.910, 0.194, 0.876],
	"clarinet":    [0.640, 0.192, 0.608],
	"trombone":    [0.896, 0.196, 0.864],
	"french_horn": [0.916, 0.198, 0.886],
	"oboe":        [0.846, 0.192, 0.814],
	"violin":      [0.582, 0.198, 0.550],
	"cello":       [0.762, 0.196, 0.730],
	"drum_kit":    [0.692, 0.182, 0.662],
	"piano":       [0.476, 0.188, 0.448],
	"snare_drum":  [0.712, 0.192, 0.680],
}

# Measured normalized fedora mask: [x_min, x_max, y_brim_cut]. Extra brim wings catch the
# thin fedora brim that sticks out beside the sunglasses when the tall hat is worn.
const FEDORA_MASKS := {
	"flute":       [0.30, 1.00, 0.228],
	"clarinet":    [0.00, 0.74, 0.222],
	"trombone":    [0.42, 1.00, 0.214],
	"french_horn": [0.40, 1.00, 0.226],
	"oboe":        [0.16, 1.00, 0.214],
	"violin":      [0.00, 0.62, 0.230],
	"cello":       [0.16, 0.90, 0.214],
	"drum_kit":    [0.28, 0.76, 0.210],
	"piano":       [0.00, 0.58, 0.198],
	"snare_drum":  [0.04, 0.84, 0.214],
}
# Extra [x0, x1, y_cut] strips for the fedora brim that sits beside the sunglasses.
const FEDORA_BRIM_WINGS := {
	"flute":       [[0.84, 1.00, 0.335], [0.26, 0.46, 0.270]],
	"clarinet":    [[0.00, 0.18, 0.320], [0.58, 0.78, 0.270]],
	"trombone":    [[0.88, 1.00, 0.320]],
	"french_horn": [[0.88, 1.00, 0.330]],
	"oboe":        [[0.86, 1.00, 0.320]],
	"violin":      [[0.00, 0.16, 0.330], [0.48, 0.64, 0.270]],
	"cello":       [[0.72, 0.96, 0.320]],
	"drum_kit":    [[0.64, 0.82, 0.300]],
	"piano":       [[0.00, 0.14, 0.300], [0.46, 0.62, 0.260]],
	"snare_drum":  [[0.70, 0.92, 0.320]],
}

static func font_regular() -> Font:
	if _font_reg == null:
		_font_reg = load("res://assets/fonts/LXGWWenKai-Regular.ttf")
		if _font_reg == null:
			_font_reg = load("res://assets/fonts/NotoSerifCJK-Regular.ttc")
	return _font_reg

static func font_bold() -> Font:
	if _font_bold == null:
		_font_bold = load("res://assets/fonts/LXGWWenKai-Medium.ttf")
		if _font_bold == null:
			_font_bold = load("res://assets/fonts/NotoSerifCJK-Bold.ttc")
	return _font_bold

static func font_display() -> Font:
	if _font_display == null:
		_font_display = load("res://assets/fonts/PlayfairDisplay-Bold.ttf")
		if _font_display == null:
			_font_display = load("res://assets/fonts/LXGWWenKai-Medium.ttf")
		if _font_display == null:
			_font_display = load("res://assets/fonts/NotoSerifCJK-Bold.ttc")
		if _font_display == null:
			_font_display = font_bold()
	return _font_display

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

static func has_cjk(text: String) -> bool:
	for i in range(text.length()):
		var cp := text.unicode_at(i)
		if cp >= 0x3400 and cp <= 0x9FFF:
			return true
	return false

# Striking gilded concert-hall title with letterpress gold-leaf depth. CJK always uses bundled LXGW WenKai Medium.
static func draw_gold_title(c: CanvasItem, center: Vector2, text: String, font_size: int, tracking: float = 2.2, use_display: bool = true) -> void:
	var f := font_bold() if (has_cjk(text) or not use_display) else font_display()
	var total := tracked_width(f, text, font_size, tracking)
	var pos := Vector2(center.x - total * 0.5, center.y)
	draw_tracked_string(c, f, pos + Vector2(3.0, 4.5), text, font_size, Color(0.03, 0.01, 0.0, 0.90), tracking)
	draw_tracked_string(c, f, pos + Vector2(1.2, 2.0), text, font_size, Color(0.52, 0.28, 0.04, 0.94), tracking)
	draw_tracked_string(c, f, pos, text, font_size, Color(1.0, 0.93, 0.56, 1.0), tracking)
	draw_tracked_string(c, f, pos + Vector2(0.0, -1.0), text, font_size, Color(1.0, 0.99, 0.90, 0.56), tracking)

# Printed concert-program ink title on parchment: large, crisp deep espresso letterpress with delicate gilt impression.
static func draw_ink_title(c: CanvasItem, center: Vector2, text: String, font_size: int, tracking: float = 3.0) -> void:
	var f := font_bold()
	var total := tracked_width(f, text, font_size, tracking)
	var pos := Vector2(center.x - total * 0.5, center.y)
	draw_tracked_string(c, f, pos + Vector2(1.3, 1.8), text, font_size, Color(0.74, 0.54, 0.18, 0.42), tracking)
	draw_tracked_string(c, f, pos, text, font_size, Color(0.11, 0.05, 0.018, 1.0), tracking)

static func get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		var t := load(path)
		if t is Texture2D:
			_tex_cache[path] = t
		else:
			_tex_cache[path] = null
	return _tex_cache[path]

# Always returns the default elegant gentleman penguin (black fedora, sunglasses, white collar, black tie, holding instrument).
# Never uses assets/penguins_bare.
static func penguin_tex(inst: String) -> Texture2D:
	var p := "res://assets/penguins/%s.png" % inst
	var t := get_tex(p)
	if t == null:
		t = get_tex("res://assets/penguins/flute.png")
	return t

# Returns the elegant gentleman texture normally, or a cleanly fedora-masked variant when the tall silk top hat
# ("hat") is equipped so the tall hat replaces the fedora rather than stacking a second hat!
static func penguin_tex_for_costumes(inst: String, equipped: Array) -> Texture2D:
	var base := penguin_tex(inst)
	if base == null or not ("hat" in equipped):
		return base
	if _hatless_tex_cache.has(inst):
		return _hatless_tex_cache[inst]
	var img: Image = base.get_image()
	if img == null:
		return base
	var copy_img := img.duplicate() as Image
	if copy_img.is_compressed():
		copy_img.decompress()
	copy_img.convert(Image.FORMAT_RGBA8)
	var iw := copy_img.get_width()
	var ih := copy_img.get_height()
	var a: Array = PENGUIN_ANCHORS.get(inst, PENGUIN_ANCHORS["flute"])
	var head_nx := float(a[0])
	var brim_ny := float(a[1])
	var eye_nx := float(a[2])
	var eye_ny := float(a[3])
	var y_max := mini(ih, int(0.34 * float(ih)))
	for y in range(y_max):
		var yn := float(y) / float(ih)
		for x in range(iw):
			var xn := float(x) / float(iw)
			var col := copy_img.get_pixel(x, y)
			if col.a <= 0.001:
				continue
			var luma := col.r * 0.30 + col.g * 0.59 + col.b * 0.11
			# Keep orange beak, silver/wood instruments, and pale shirt highlights.
			if col.r > 0.55 and col.g > 0.28 and col.g < 0.72 and (col.r - col.b) > 0.18:
				continue
			if col.r > 0.50 and col.g > 0.50 and col.b > 0.45:
				continue
			if luma > 0.36:
				continue
			# Keep the sunglasses. The fedora brim sits beside them, not on the lenses.
			var dx := (xn - eye_nx) / 0.132
			var dy := (yn - eye_ny) / 0.092
			if dx * dx + dy * dy < 1.05:
				continue
			var in_crown := yn < 0.170
			var right_brim := xn > eye_nx + 0.105 and yn < eye_ny + 0.02
			var left_brim := xn < head_nx - 0.18 and yn < brim_ny + 0.05
			if in_crown or right_brim or left_brim:
				col.a = 0.0
				copy_img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(copy_img)
	_hatless_tex_cache[inst] = tex
	return tex

static func costume_tex(cid: String) -> Texture2D:
	return get_tex("res://assets/ui/costume_%s.png" % cid)

# Warm carved mahogany frame StyleBox
static func make_wood_panel(radius: int = 12, border_w: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.09, 0.05, 0.96)
	sb.border_color = Color(0.84, 0.64, 0.28, 0.94)
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb

# Aged concert parchment paper StyleBox
static func make_parchment_panel(radius: int = 8, border_w: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.91, 0.78, 0.99)
	sb.border_color = Color(0.64, 0.46, 0.22, 0.95)
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb

static func style_wood_button(btn: Button, font_size: int = 22, gold_accent: bool = false) -> void:
	btn.add_theme_font_override("font", font_bold())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.90))
	btn.add_theme_color_override("font_pressed_color", Color(0.94, 0.82, 0.56))
	btn.add_theme_color_override("font_disabled_color", Color(0.58, 0.50, 0.40))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.52, 0.12, 0.12, 0.96) if gold_accent else Color(0.24, 0.14, 0.07, 0.94)
	normal.border_color = Color(0.92, 0.74, 0.34, 0.98) if gold_accent else Color(0.76, 0.56, 0.26, 0.92)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 3)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.64, 0.16, 0.14, 0.98) if gold_accent else Color(0.32, 0.19, 0.10, 0.98)
	hover.border_color = Color(1.0, 0.86, 0.44, 1.0)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.40, 0.09, 0.09, 0.98) if gold_accent else Color(0.18, 0.10, 0.05, 0.98)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)

static func style_line_edit(le: LineEdit, font_size: int = 20) -> void:
	le.add_theme_font_override("font", font_regular())
	le.add_theme_font_size_override("font_size", font_size)
	le.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
	le.add_theme_color_override("font_placeholder_color", Color(0.72, 0.62, 0.46))
	le.add_theme_color_override("caret_color", Color(1.0, 0.85, 0.42))

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.11, 0.06, 0.96)
	sb.border_color = Color(0.74, 0.56, 0.28, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8

	var focus_sb := sb.duplicate() as StyleBoxFlat
	focus_sb.border_color = Color(0.98, 0.80, 0.36, 1.0)

	le.add_theme_stylebox_override("normal", sb)
	le.add_theme_stylebox_override("focus", focus_sb)

# Guestbook parchment signature-line LineEdit (blends seamlessly onto concert parchment pages!)
static func style_parchment_line_edit(le: LineEdit, font_size: int = 21) -> void:
	le.add_theme_font_override("font", font_bold())
	le.add_theme_font_size_override("font_size", font_size)
	le.add_theme_color_override("font_color", Color(0.16, 0.09, 0.04))
	le.add_theme_color_override("font_placeholder_color", Color(0.54, 0.42, 0.27))
	le.add_theme_color_override("caret_color", Color(0.56, 0.14, 0.12))

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.91, 0.84, 0.68, 0.58)
	sb.border_color = Color(0.62, 0.44, 0.20, 0.88)
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 5

	var focus_sb := sb.duplicate() as StyleBoxFlat
	focus_sb.bg_color = Color(0.98, 0.93, 0.79, 0.85)
	focus_sb.border_color = Color(0.76, 0.22, 0.14, 0.96)
	focus_sb.border_width_bottom = 3

	le.add_theme_stylebox_override("normal", sb)
	le.add_theme_stylebox_override("focus", focus_sb)

# Engraved fine ivory rag-paper sheet with warm inner glow, double gilt-sepia border & corner flourishes
static func draw_parchment_sheet(c: CanvasItem, rect: Rect2, ornate: bool = true) -> void:
	c.draw_rect(rect, Color(0.97, 0.92, 0.80, 1.0))
	# Warm candlelit center highlight
	var ctr := rect.get_center()
	c.draw_circle(ctr, minf(rect.size.x, rect.size.y) * 0.48, Color(1.0, 0.97, 0.88, 0.28))
	# Subtle aged rag-paper edge shading
	var edge_col := Color(0.72, 0.58, 0.36, 0.16)
	c.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 12.0), edge_col)
	c.draw_rect(Rect2(rect.position.x, rect.end.y - 12.0, rect.size.x, 12.0), edge_col)
	c.draw_rect(Rect2(rect.position.x, rect.position.y, 10.0, rect.size.y), edge_col)
	c.draw_rect(Rect2(rect.end.x - 10.0, rect.position.y, 10.0, rect.size.y), edge_col)

	if ornate:
		var inner1 := rect.grow(-8.0)
		var inner2 := rect.grow(-13.0)
		c.draw_rect(inner1, Color(0.68, 0.48, 0.20, 0.78), false, 1.8)
		c.draw_rect(inner2, Color(0.62, 0.44, 0.20, 0.42), false, 1.0)
		# Delicate gilded corner flourishes
		var fcol := Color(0.72, 0.50, 0.18, 0.88)
		var corners := [
			[inner1.position, Vector2(1, 1)],
			[Vector2(inner1.end.x, inner1.position.y), Vector2(-1, 1)],
			[Vector2(inner1.position.x, inner1.end.y), Vector2(1, -1)],
			[inner1.end, Vector2(-1, -1)],
		]
		for entry in corners:
			var pt: Vector2 = entry[0]
			var d: Vector2 = entry[1]
			c.draw_line(pt + Vector2(d.x * 2, d.y * 14), pt + Vector2(d.x * 14, d.y * 2), fcol, 1.5, true)
			c.draw_circle(pt + Vector2(d.x * 8, d.y * 8), 2.8, Color(0.84, 0.62, 0.22, 0.92))

# Consistent engraved double hairline rule used across all concert-program headers, plaques & slips
static func draw_engraved_double_rule(c: CanvasItem, x1: float, x2: float, y: float, col: Color = Color(0.68, 0.48, 0.18, 0.78), gap: float = 2.8) -> void:
	var inset := minf(10.0, maxf(0.0, (x2 - x1) * 0.08))
	var soft := Color(col.r, col.g, col.b, col.a * 0.46)
	c.draw_line(Vector2(x1, y), Vector2(x2, y), col, 1.2, true)
	c.draw_line(Vector2(x1 + inset, y + gap), Vector2(x2 - inset, y + gap), soft, 0.75, true)
	c.draw_circle(Vector2(x1, y), 1.3, col)
	c.draw_circle(Vector2(x2, y), 1.3, col)

# Classical printed concert program engraved double rule with central gilded diamond & terminal serif ticks
static func draw_ornamental_divider(c: CanvasItem, cx: float, y: float, half_w: float, col: Color = Color(0.68, 0.48, 0.18, 0.84)) -> void:
	var soft := Color(col.r, col.g, col.b, col.a * 0.50)
	var center_gap := minf(16.0, maxf(10.0, half_w * 0.22))
	var sec_gap := center_gap + 4.5
	var sec_hw := half_w * 0.86
	# Primary upper engraved hairline
	c.draw_line(Vector2(cx - half_w, y), Vector2(cx - center_gap, y), col, 1.35, true)
	c.draw_line(Vector2(cx + center_gap, y), Vector2(cx + half_w, y), col, 1.35, true)
	# Companion lower engraved double hairline
	if sec_hw > sec_gap + 4.0:
		c.draw_line(Vector2(cx - sec_hw, y + 3.2), Vector2(cx - sec_gap, y + 3.2), soft, 0.85, true)
		c.draw_line(Vector2(cx + sec_gap, y + 3.2), Vector2(cx + sec_hw, y + 3.2), soft, 0.85, true)
		c.draw_line(Vector2(cx - sec_hw, y + 1.2), Vector2(cx - sec_hw, y + 5.0), soft, 0.8, true)
		c.draw_line(Vector2(cx + sec_hw, y + 1.2), Vector2(cx + sec_hw, y + 5.0), soft, 0.8, true)
	# Delicate terminal end-pips
	c.draw_circle(Vector2(cx - half_w, y), 1.5, col)
	c.draw_circle(Vector2(cx + half_w, y), 1.5, col)
	# Central engraved diamond lozenge + flanking pips (scales gently for compact dividers)
	var ds := clampf(half_w / 72.0, 0.62, 1.0)
	var diam := PackedVector2Array([
		Vector2(cx, y - 5.0 * ds), Vector2(cx + 7.0 * ds, y),
		Vector2(cx, y + 5.0 * ds), Vector2(cx - 7.0 * ds, y),
	])
	c.draw_colored_polygon(diam, Color(0.92, 0.72, 0.28, col.a))
	var diam_in := PackedVector2Array([
		Vector2(cx, y - 2.3 * ds), Vector2(cx + 3.2 * ds, y),
		Vector2(cx, y + 2.3 * ds), Vector2(cx - 3.2 * ds, y),
	])
	c.draw_colored_polygon(diam_in, Color(1.0, 0.96, 0.78, col.a * 0.84))
	c.draw_circle(Vector2(cx - center_gap + 1.0, y), 1.8 * ds, col)
	c.draw_circle(Vector2(cx + center_gap - 1.0, y), 1.8 * ds, col)

# Printed concert-program small-caps overline flanked by crisp engraved double rules & end pips
static func draw_flanked_kicker(c: CanvasItem, cx: float, y: float, text: String, font_size: int = 10, tracking: float = 3.2, col: Color = Color(0.98, 0.84, 0.50, 0.94), rule_len: float = 42.0, with_shadow: bool = true) -> void:
	var f := font_display()
	var tw := tracked_width(f, text, font_size, tracking)
	var lx := cx - tw * 0.5
	var rx := cx + tw * 0.5
	var mid_y := y - float(font_size) * 0.34
	var rcol := Color(col.r, col.g, col.b, col.a * 0.74)
	var rsoft := Color(col.r, col.g, col.b, col.a * 0.38)
	var gap := 13.0
	if rule_len > 4.0:
		# Left & right double engraved flanking rules
		c.draw_line(Vector2(lx - gap - rule_len, mid_y), Vector2(lx - gap, mid_y), rcol, 1.1, true)
		c.draw_line(Vector2(lx - gap - rule_len * 0.74, mid_y + 2.5), Vector2(lx - gap - 4.0, mid_y + 2.5), rsoft, 0.75, true)
		c.draw_circle(Vector2(lx - gap, mid_y), 1.35, rcol)
		c.draw_line(Vector2(rx + gap, mid_y), Vector2(rx + gap + rule_len, mid_y), rcol, 1.1, true)
		c.draw_line(Vector2(rx + gap + 4.0, mid_y + 2.5), Vector2(rx + gap + rule_len * 0.74, mid_y + 2.5), rsoft, 0.75, true)
		c.draw_circle(Vector2(rx + gap, mid_y), 1.35, rcol)
	if with_shadow:
		draw_tracked_string(c, f, Vector2(lx + 1.0, y + 1.4), text, font_size, Color(0.03, 0.01, 0.0, 0.86), tracking)
	draw_tracked_string(c, f, Vector2(lx, y), text, font_size, col, tracking)

# Sculpted antique gold coin medallion with bevel rim and ♪ engraving
static func draw_coin_medallion(c: CanvasItem, center: Vector2, radius: float = 12.0) -> void:
	c.draw_circle(center + Vector2(1.2, 1.8), radius, Color(0.18, 0.09, 0.02, 0.42))
	c.draw_circle(center, radius, Color(0.96, 0.76, 0.22, 1.0))
	c.draw_circle(center + Vector2(-radius * 0.12, -radius * 0.12), radius * 0.76, Color(1.0, 0.88, 0.44, 0.85))
	c.draw_circle(center, radius * 0.74, Color(0.84, 0.58, 0.12, 0.92))
	c.draw_arc(center, radius, 0.0, TAU, 28, Color(0.56, 0.34, 0.06, 0.95), 1.6, true)
	var fs := maxi(10, int(round(radius * 1.15)))
	var f := font_bold()
	var gw := f.get_string_size("♪", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(f, Vector2(center.x - gw * 0.5, center.y + float(fs) * 0.36), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.96, 0.78, 1.0))

# Printed concert-hall architectural wing inscription (open-sided engraved margin typography with consistent
# double horizontal rules & small-caps kicker — ZERO opaque button box, ZERO side borders, ZERO pinheads!)
static func draw_hanging_plaque(c: CanvasItem, r: Rect2, main_txt: String, sub_txt: String, hovered: bool, overline_txt: String = "") -> void:
	var rr := r
	var cx := rr.get_center().x
	var cy := rr.get_center().y

	# Silky band-free vignette backing behind the gilded lettering (zero hard rectangular button outline!)
	draw_smooth_glow(c, Vector2(cx, cy), rr.size.x * 0.98, rr.size.y * 0.82, Color(0.016, 0.006, 0.002, 0.88))
	if hovered:
		draw_smooth_glow(c, Vector2(cx, cy), rr.size.x * 0.88, rr.size.y * 0.72, Color(1.0, 0.84, 0.38, 0.28))

	var rule_hi := Color(1.0, 0.92, 0.58, 0.99) if hovered else Color(0.96, 0.80, 0.44, 0.94)
	var rule_lo := Color(0.96, 0.80, 0.42, 0.65) if hovered else Color(0.88, 0.70, 0.36, 0.52)

	var f_bold := font_bold()
	var f_reg := font_regular()
	var f_disp := font_display()
	var has_ov := not overline_txt.is_empty()

	# 1. Crown engraved double rule interrupted cleanly by the small-caps Latin kicker
	var top_y := rr.position.y + 15.0
	if has_ov:
		var ov_fs := 9 if overline_txt.length() >= 8 else 10
		var ov_trk := 1.4 if overline_txt.length() >= 9 else (2.0 if overline_txt.length() >= 7 else 2.8)
		var ow := tracked_width(f_disp, overline_txt, ov_fs, ov_trk)
		var ox := cx - ow * 0.5
		var mid_y := top_y - float(ov_fs) * 0.34
		if (ox - 6.0) > (rr.position.x - 4.0):
			c.draw_line(Vector2(rr.position.x - 2.0, mid_y), Vector2(ox - 6.0, mid_y), rule_hi, 1.15, true)
			c.draw_line(Vector2(rr.position.x + 5.0, mid_y + 2.6), Vector2(ox - 7.0, mid_y + 2.6), rule_lo, 0.75, true)
			c.draw_circle(Vector2(ox - 6.0, mid_y), 1.35, rule_hi)
			c.draw_line(Vector2(ox + ow + 6.0, mid_y), Vector2(rr.end.x + 2.0, mid_y), rule_hi, 1.15, true)
			c.draw_line(Vector2(ox + ow + 7.0, mid_y + 2.6), Vector2(rr.end.x - 5.0, mid_y + 2.6), rule_lo, 0.75, true)
			c.draw_circle(Vector2(ox + ow + 6.0, mid_y), 1.35, rule_hi)
		else:
			draw_engraved_double_rule(c, rr.position.x + 2.0, rr.end.x - 2.0, top_y - 11.5, rule_hi, 2.3)
		draw_tracked_string(c, f_disp, Vector2(ox + 1.0, top_y + 1.4), overline_txt, ov_fs, Color(0.02, 0.008, 0.0, 0.94), ov_trk)
		draw_tracked_string(c, f_disp, Vector2(ox, top_y), overline_txt, ov_fs, Color(1.0, 0.90, 0.56, 0.99), ov_trk)
	else:
		draw_engraved_double_rule(c, rr.position.x + 2.0, rr.end.x - 2.0, top_y, rule_hi, 2.4)

	# 2. Larger letterpress printed display label with generous breathing room & refined tracking
	var main_y := rr.position.y + (58.0 if has_ov else 51.0)
	var clean_m := main_txt.strip_edges()
	var fs_m := 32 if clean_m.length() <= 2 else (28 if clean_m.length() <= 3 else 22)
	var trk_m := 12.0 if clean_m.length() <= 2 else (5.6 if clean_m.length() <= 3 else 2.6)
	var w1 := tracked_width(f_bold, clean_m, fs_m, trk_m)
	draw_tracked_string(c, f_bold, Vector2(cx - w1 * 0.5 + 2.2, main_y + 3.2), clean_m, fs_m, Color(0.02, 0.008, 0.0, 0.95), trk_m)
	draw_tracked_string(c, f_bold, Vector2(cx - w1 * 0.5 + 0.8, main_y + 1.3), clean_m, fs_m, Color(0.54, 0.30, 0.05, 0.88), trk_m)
	draw_tracked_string(c, f_bold, Vector2(cx - w1 * 0.5, main_y), clean_m, fs_m, Color(1.0, 0.98, 0.90, 1.0) if hovered else Color(1.0, 0.95, 0.82, 0.99), trk_m)

	# 3. Consistent miniature engraved double rule + diamond separating display title & supporting caption
	var div_y := rr.position.y + (73.5 if has_ov else 67.0)
	draw_ornamental_divider(c, cx, div_y, rr.size.x * 0.46, Color(0.98, 0.80, 0.42, 0.92))

	# 4. Refined smaller supporting caption with wide editorial letter spacing
	var sub_y := rr.position.y + (98.0 if has_ov else 92.0)
	var trk_s := 4.8 if sub_txt.length() <= 3 else 2.8
	var w2 := tracked_width(f_reg, sub_txt, 13, trk_s)
	draw_tracked_string(c, f_reg, Vector2(cx - w2 * 0.5 + 1.1, sub_y + 1.5), sub_txt, 13, Color(0.02, 0.008, 0.0, 0.95), trk_s)
	draw_tracked_string(c, f_reg, Vector2(cx - w2 * 0.5, sub_y), sub_txt, 13, Color(1.0, 0.94, 0.76, 0.99), trk_s)

	# 5. Subtle engraved double closing rule anchoring the bottom of the printed margin inscription
	draw_engraved_double_rule(c, rr.position.x + 8.0, rr.end.x - 8.0, rr.end.y - 7.5, rule_hi, 2.5)
	c.draw_circle(Vector2(rr.position.x + 8.0, rr.end.y - 7.5), 1.3, rule_hi)
	c.draw_circle(Vector2(cx, rr.end.y - 7.5), 1.8, rule_hi)
	c.draw_circle(Vector2(rr.end.x - 8.0, rr.end.y - 7.5), 1.3, rule_hi)

# Embossed crimson-gold concert wax seal
static func draw_wax_seal(c: CanvasItem, center: Vector2, radius: float, main_txt: String, sub_txt: String = "", hovered: bool = false) -> void:
	if hovered:
		c.draw_circle(center, radius + 9.0, Color(1.0, 0.82, 0.32, 0.28))
	c.draw_circle(center + Vector2(2.0, 3.5), radius, Color(0.06, 0.02, 0.01, 0.44))
	# Outer warm crimson wax rim
	c.draw_circle(center, radius, Color(0.72, 0.16, 0.14, 0.99) if hovered else Color(0.58, 0.12, 0.12, 0.98))
	c.draw_circle(center + Vector2(-radius * 0.18, -radius * 0.18), radius * 0.72, Color(0.82, 0.24, 0.18, 0.35))
	c.draw_arc(center, radius, 0.0, TAU, 36, Color(1.0, 0.86, 0.44, 1.0) if hovered else Color(0.88, 0.68, 0.30, 0.96), 2.6, true)
	c.draw_arc(center, radius * 0.82, 0.0, TAU, 32, Color(0.98, 0.84, 0.50, 0.62), 1.2, true)
	var f_bold := font_bold()
	var f_reg := font_regular()
	var fs1 := maxi(14, int(round(radius * 0.56)))
	var w1 := f_bold.get_string_size(main_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs1).x
	if sub_txt.is_empty():
		c.draw_string(f_bold, Vector2(center.x - w1 * 0.5, center.y + float(fs1) * 0.34), main_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs1, Color(1.0, 0.96, 0.84))
	else:
		c.draw_string(f_bold, Vector2(center.x - w1 * 0.5, center.y + 2.0), main_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs1, Color(1.0, 0.96, 0.84))
		var fs2 := maxi(11, int(round(radius * 0.30)))
		var w2 := f_reg.get_string_size(sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		c.draw_string(f_reg, Vector2(center.x - w2 * 0.5, center.y + float(fs2) + 8.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(0.98, 0.88, 0.66, 0.96))

# Smooth band-free radial glow texture (256x256 RGBA8) for warm concert spotlights & golden candlelit halos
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

# Silky band-free warm glow ellipse (for spotlights, hit halos, candlelit floor reflections)
static func draw_smooth_glow(c: CanvasItem, center: Vector2, rx: float, ry: float, col: Color) -> void:
	if col.a <= 0.002 or rx <= 0.5 or ry <= 0.5:
		return
	var tex := _get_radial_glow_tex()
	c.draw_texture_rect(tex, Rect2(center.x - rx, center.y - ry, rx * 2.0, ry * 2.0), false, col)

# Soft warm overhead concert stage spotlight glow (band-free silky falloff!)
static func draw_stage_spotlight(c: CanvasItem, center: Vector2, rx: float, ry: float, alpha: float = 0.18) -> void:
	draw_smooth_glow(c, center, rx * 1.15, ry * 1.15, Color(1.0, 0.78, 0.34, alpha * 0.72))
	draw_smooth_glow(c, center, rx * 0.62, ry * 0.62, Color(1.0, 0.90, 0.56, alpha * 0.64))

# Reusable player dressed avatar medallion + nickname plaque (shows worn costumes clearly!)
static func draw_player_avatar_plaque(c: CanvasItem, rect: Rect2, prof: Dictionary, hovered: bool = false) -> void:
	var f_bold := font_bold()
	c.draw_rect(rect, Color(0.16, 0.09, 0.05, 0.92) if hovered else Color(0.14, 0.08, 0.04, 0.88))
	c.draw_rect(rect, Color(0.98, 0.82, 0.38, 1.0) if hovered else Color(0.78, 0.58, 0.26, 0.88), false, 2.0)

	var av_r := minf(22.0, rect.size.y * 0.44)
	var av_center := Vector2(rect.position.x + av_r + 10.0, rect.get_center().y)
	c.draw_circle(av_center, av_r, Color(0.24, 0.15, 0.08, 1.0))
	c.draw_circle(av_center, av_r - 2.0, Color(0.32, 0.20, 0.10, 0.65))
	var av_inst: String = str(prof.get("avatar", "flute"))
	var equipped: Array = prof.get("equipped_costumes", [])
	var av_tex := penguin_tex_for_costumes(av_inst, equipped)
	if av_tex:
		var ph := av_r * 1.85
		var pw := ph * (av_tex.get_size().x / maxf(1.0, av_tex.get_size().y))
		if pw > av_r * 1.85:
			pw = av_r * 1.85
			ph = pw * (av_tex.get_size().y / maxf(1.0, av_tex.get_size().x))
		var av_rect := Rect2(av_center.x - pw * 0.5, av_center.y - ph * 0.5 + 1.0, pw, ph)
		c.draw_texture_rect(av_tex, av_rect, false)
		draw_costumes_on_penguin(c, av_rect, equipped, av_inst)
	c.draw_arc(av_center, av_r, 0.0, TAU, 28, Color(0.92, 0.72, 0.32, 0.96), 2.0, true)

	var nick: String = str(prof.get("nickname", ""))
	var tx := av_center.x + av_r + 10.0
	var max_w := rect.end.x - tx - 8.0
	c.draw_string(f_bold, Vector2(tx, rect.get_center().y + 7.0), nick, HORIZONTAL_ALIGNMENT_LEFT, max_w, 17, Color(0.98, 0.92, 0.76, 1.0))

# Convenience helper to draw any elegant gentleman penguin + its equipped accessories cleanly
# (automatically swaps in fedora-masked base whenever "hat" is equipped so top hat replaces fedora!).
static func draw_dressed_penguin(canvas: CanvasItem, rect: Rect2, inst: String, equipped: Array = [], mod: Color = Color(1, 1, 1, 1)) -> void:
	var tex := penguin_tex_for_costumes(inst, equipped)
	if tex == null:
		return
	canvas.draw_texture_rect(tex, rect, false, mod)
	if not equipped.is_empty():
		draw_costumes_on_penguin(canvas, rect, equipped, inst)

# Draw equipped costumes accurately onto the elegant gentleman penguin!
# - Tall top hat cleanly replaces the fedora (base fedora is masked out by penguin_tex_for_costumes).
# - Bow tie sits tailored at the white collar knot with subtle grounded depth shadow.
# - Unequipping any item returns cleanly to the elegant gentleman base.
static func draw_costumes_on_penguin(canvas: CanvasItem, rect: Rect2, equipped: Array, inst: String = "flute") -> void:
	if equipped.is_empty():
		return
	var a: Array = PENGUIN_ANCHORS.get(inst, PENGUIN_ANCHORS["flute"])
	var head_x := rect.position.x + rect.size.x * float(a[0])
	var brim_y := rect.position.y + rect.size.y * float(a[1])
	var neck_x := rect.position.x + rect.size.x * float(a[4])
	var neck_y := rect.position.y + rect.size.y * float(a[5])
	var bat_x  := rect.position.x + rect.size.x * float(a[6])
	var bat_y  := rect.position.y + rect.size.y * float(a[7])
	var w      := rect.size.y * float(a[8])

	# 1. Scarf (draped warmly around collar/neck)
	if "scarf" in equipped:
		var t := costume_tex("scarf")
		if t:
			var sz := Vector2(w * 0.48, w * 0.54)
			canvas.draw_texture_rect(t, Rect2(Vector2(neck_x - sz.x * 0.5, neck_y - sz.y * 0.24), sz), false)

	# 2. Bow tie (tailored crimson silk bow tie seated intentionally at the white collar knot with soft shadow)
	if "bow_tie" in equipped:
		var t := costume_tex("bow_tie")
		if t:
			var sz := Vector2(w * 0.30, w * 0.182)
			var bpos := Vector2(neck_x - sz.x * 0.5, neck_y - sz.y * 0.62)
			draw_soft_ellipse_shadow(canvas, Vector2(neck_x, neck_y + sz.y * 0.04), sz.x * 0.44, sz.y * 0.36, 0.48)
			canvas.draw_texture_rect(t, Rect2(bpos, sz), false)

	# 3. Monocle sits cleanly BESIDE the outer temple of the sunglasses with a delicate brass hinge link —
	# NEVER a gold ring pasted over the dark sunglasses lenses!
	if "monocle" in equipped:
		var t := costume_tex("monocle")
		if t:
			var mb: Array = MONOCLE_BESIDE.get(inst, MONOCLE_BESIDE["flute"])
			var sz := Vector2(w * 0.195, w * 0.396)
			var mx := rect.position.x + rect.size.x * float(mb[0])
			var my := rect.position.y + rect.size.y * float(mb[1])
			var temple_x := rect.position.x + rect.size.x * float(mb[2])
			var hinge_y := my + sz.x * 0.44
			# Delicate brass clasp linking the monocle rim to the outer temple of the sunglasses
			canvas.draw_line(Vector2(temple_x, hinge_y), Vector2(mx + sz.x * 0.08, hinge_y), Color(0.24, 0.14, 0.04, 0.82), 4.0, true)
			canvas.draw_line(Vector2(temple_x, hinge_y), Vector2(mx + sz.x * 0.08, hinge_y), Color(0.92, 0.74, 0.34, 0.98), 2.0, true)
			canvas.draw_circle(Vector2(temple_x, hinge_y), 2.4, Color(0.98, 0.84, 0.44, 0.98))
			draw_smooth_glow(canvas, Vector2(mx + sz.x * 0.44, my + sz.x * 0.44), sz.x * 0.65, sz.x * 0.65, Color(1.0, 0.86, 0.42, 0.18))
			canvas.draw_texture_rect(t, Rect2(Vector2(mx, my), sz), false)

	# 4. Top Hat sits on the brow so sunglasses stay visible; brim is wide enough to cover fedora remnants.
	if "hat" in equipped:
		var t := costume_tex("hat")
		if t:
			var sz := Vector2(w * 0.86, w * 0.62)
			var hpos := Vector2(head_x - sz.x * 0.50, brim_y - sz.y * 0.90)
			draw_soft_ellipse_shadow(canvas, Vector2(head_x, brim_y + sz.y * 0.02), sz.x * 0.36, sz.y * 0.07, 0.42)
			canvas.draw_texture_rect(t, Rect2(hpos, sz), false)

	# 5. Baton (ebony & gold maestro baton tucked with warm golden sheen at the penguin's side)
	if "baton" in equipped:
		var t := costume_tex("baton")
		if t:
			var sz := Vector2(w * 0.46, w * 0.46)
			canvas.draw_circle(Vector2(bat_x, bat_y), sz.x * 0.28, Color(1.0, 0.84, 0.36, 0.16))
			canvas.draw_texture_rect(t, Rect2(Vector2(bat_x - sz.x * 0.5, bat_y - sz.y * 0.5), sz), false)

# Draw a graceful hand-crafted sepia Treble Clef (avoids missing-glyph tofu boxes!)
static func draw_treble_clef(c: CanvasItem, center: Vector2, height: float, col: Color) -> void:
	var s := height / 44.0
	var pts := PackedVector2Array([
		center + Vector2(-4.0, 19.0) * s,
		center + Vector2(1.0, 22.0) * s,
		center + Vector2(4.0, 17.0) * s,
		center + Vector2(1.5, -18.0) * s,
		center + Vector2(4.5, -23.0) * s,
		center + Vector2(7.5, -17.0) * s,
		center + Vector2(2.0, -5.0) * s,
		center + Vector2(-7.5, 4.0) * s,
		center + Vector2(-6.5, 12.0) * s,
		center + Vector2(1.0, 14.0) * s,
		center + Vector2(8.0, 9.5) * s,
		center + Vector2(7.0, 2.0) * s,
		center + Vector2(0.5, 0.5) * s,
		center + Vector2(-3.0, 4.5) * s,
		center + Vector2(-0.5, 8.5) * s,
	])
	c.draw_polyline(pts, col, maxf(1.8, 2.2 * s), true)
	c.draw_circle(center + Vector2(-4.0, 18.5) * s, 2.4 * s, col)

static func draw_soft_ellipse_shadow(canvas: CanvasItem, center: Vector2, rx: float, ry: float, max_alpha: float = 0.55) -> void:
	for i in range(4, 0, -1):
		var frac := float(i) / 4.0
		var pts := PackedVector2Array()
		for k in range(28):
			var ang := TAU * float(k) / 28.0
			pts.append(center + Vector2(cos(ang) * rx * frac, sin(ang) * ry * frac))
		canvas.draw_colored_polygon(pts, Color(0.03, 0.01, 0.0, max_alpha * (1.0 - frac * 0.65) * 0.45))

static func draw_star(canvas: CanvasItem, center: Vector2, radius: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * PI / 5.0
		var r := radius if (i % 2 == 0) else radius * 0.44
		pts.append(center + Vector2(cos(ang) * r, sin(ang) * r))
	if filled:
		canvas.draw_circle(center, radius * 1.18, Color(1.0, 0.80, 0.24, 0.18))
		canvas.draw_colored_polygon(pts, Color(1.0, 0.80, 0.24, 1.0))
		var inner := PackedVector2Array()
		for i in range(10):
			var ang := -PI * 0.5 + float(i) * PI / 5.0
			var r := (radius * 0.68) if (i % 2 == 0) else radius * 0.30
			inner.append(center + Vector2(cos(ang) * r, sin(ang) * r))
		canvas.draw_colored_polygon(inner, Color(1.0, 0.94, 0.64, 0.94))
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(0.68, 0.42, 0.08, 0.96), 2.0, true)
	else:
		canvas.draw_colored_polygon(pts, Color(0.76, 0.66, 0.50, 0.48))
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(0.56, 0.42, 0.22, 0.82), 1.8, true)

# Audience-facing orchestral music stand: thin brass pole, tripod, sleek tilted mahogany-and-brass desk.
# Houses BOTH an engraved brass instrument nameplate AND a high-contrast lower status/star band cleanly
# inside the desk back (above the brass pole — never a blur colliding with the stand stem!).
static func draw_hall_music_stand(c: CanvasItem, cx: float, floor_y: float, tilt: float, inst_name: String, unlocked: bool, stars: int, hovered: bool, locked_caption: String = "静候", sub_caption: String = "", part_numeral: String = "") -> void:
	var f_bold := font_bold()
	var f_disp := font_display()
	var lift := -4.0 if hovered else 0.0
	var joint := Vector2(cx + tilt * 5.0, floor_y - 16.0 + lift)
	var desk_top_y := floor_y - 108.0 + lift

	draw_soft_ellipse_shadow(c, Vector2(cx, floor_y + 4.0), 30.0, 7.5, 0.58)

	# Slender brass tripod feet
	var brass_d := Color(0.24, 0.14, 0.05, 1.0)
	var brass_m := Color(0.78, 0.58, 0.24, 1.0)
	c.draw_line(joint, Vector2(cx - 24.0 + tilt * 3.0, floor_y + 6.0), brass_d, 3.6, true)
	c.draw_line(joint, Vector2(cx + 24.0 + tilt * 3.0, floor_y + 6.0), brass_d, 3.6, true)
	c.draw_line(joint, Vector2(cx + tilt * 1.5, floor_y + 8.0), brass_d, 3.2, true)
	c.draw_line(joint, Vector2(cx - 24.0 + tilt * 3.0, floor_y + 6.0), brass_m, 1.5, true)
	c.draw_line(joint, Vector2(cx + 24.0 + tilt * 3.0, floor_y + 6.0), brass_m, 1.5, true)

	# Slender brass central pole (stops cleanly at the underside of the desk)
	var desk_bot_y := desk_top_y + 64.0
	c.draw_line(joint, Vector2(cx + tilt * 6.0, desk_bot_y - 2.0), Color(0.16, 0.09, 0.04), 5.2, true)
	c.draw_line(joint, Vector2(cx + tilt * 6.0, desk_bot_y - 2.0), Color(0.82, 0.62, 0.26), 2.3, true)
	c.draw_circle(joint, 3.6, Color(0.90, 0.70, 0.30))

	# Sleek tilted dark-mahogany orchestral desk back with subtle perspective slant
	var hw := 57.0
	var slant := clampf(tilt, -1.0, 1.0) * 4.0
	var desk := PackedVector2Array([
		Vector2(cx - hw + tilt * 7.0, desk_top_y + slant),
		Vector2(cx + hw + tilt * 7.0, desk_top_y - slant),
		Vector2(cx + hw + tilt * 2.0, desk_bot_y - slant * 0.6),
		Vector2(cx - hw + tilt * 2.0, desk_bot_y + slant * 0.6),
	])
	if hovered:
		draw_smooth_glow(c, Vector2(cx + tilt * 4.5, (desk_top_y + desk_bot_y) * 0.5), 76.0, 44.0, Color(1.0, 0.84, 0.36, 0.34))

	# Cream sheet music pages peeking gently over the top rim (player's side of the stand)
	var sheet := PackedVector2Array([
		desk[0] + Vector2(8.0, -12.0),
		desk[1] + Vector2(-8.0, -12.0),
		desk[1] + Vector2(-5.0, 2.0),
		desk[0] + Vector2(5.0, 2.0),
	])
	c.draw_colored_polygon(sheet, Color(0.97, 0.92, 0.79, 1.0))
	c.draw_line(sheet[0] + Vector2(5.0, 5.0), sheet[1] + Vector2(-5.0, 5.0), Color(0.46, 0.32, 0.14, 0.42), 1.0)
	c.draw_line(sheet[0] + Vector2(6.0, 8.5), sheet[1] + Vector2(-6.0, 8.5), Color(0.46, 0.32, 0.14, 0.32), 1.0)

	# Dark carved mahogany desk back + double-engraved antique brass rim
	c.draw_colored_polygon(desk, Color(0.14, 0.075, 0.032, 0.99))
	var desk_out := desk.duplicate()
	desk_out.append(desk[0])
	c.draw_polyline(desk_out, Color(1.0, 0.84, 0.38, 1.0) if hovered else Color(0.78, 0.58, 0.26, 0.94), 1.8, true)

	var dcx := (desk[0].x + desk[1].x + desk[2].x + desk[3].x) * 0.25
	var dcy := (desk[0].y + desk[1].y + desk[2].y + desk[3].y) * 0.25

	# Upper printed ivory-parchment Urtext part nameplate (matches levels/tasks printed concert-program palette!)
	var pw := 102.0
	var ph := 38.0 if not part_numeral.is_empty() else 28.0
	var plate := Rect2(dcx - pw * 0.5, dcy - 29.5, pw, ph)
	c.draw_rect(plate, Color(0.97, 0.93, 0.81, 1.0))
	c.draw_rect(plate, Color(0.98, 0.84, 0.42, 0.98) if hovered else Color(0.72, 0.52, 0.22, 0.92), false, 1.2)
	c.draw_rect(plate.grow(-2.8), Color(0.68, 0.48, 0.20, 0.48), false, 0.75)
	for cp in [plate.position + Vector2(5.4, 5.4), Vector2(plate.end.x - 5.4, plate.position.y + 5.4), Vector2(plate.position.x + 5.4, plate.end.y - 5.4), plate.end - Vector2(5.4, 5.4)]:
		c.draw_circle(cp, 1.15, Color(0.74, 0.52, 0.18, 0.84))
	if not part_numeral.is_empty():
		var pnw := tracked_width(f_disp, part_numeral, 9, 2.2)
		var pnx := dcx - pnw * 0.5
		var pny := plate.position.y + 11.4
		c.draw_line(Vector2(plate.position.x + 8.5, pny - 3.0), Vector2(pnx - 4.0, pny - 3.0), Color(0.60, 0.36, 0.12, 0.78), 0.9, true)
		c.draw_line(Vector2(pnx + pnw + 4.0, pny - 3.0), Vector2(plate.end.x - 8.5, pny - 3.0), Color(0.60, 0.36, 0.12, 0.78), 0.9, true)
		draw_tracked_string(c, f_disp, Vector2(pnx, pny), part_numeral, 9, Color(0.54, 0.14, 0.08, 0.98), 2.2)
		c.draw_line(Vector2(plate.position.x + 11.0, plate.position.y + 14.5), Vector2(plate.end.x - 11.0, plate.position.y + 14.5), Color(0.62, 0.40, 0.14, 0.54), 0.75, true)
		c.draw_line(Vector2(plate.position.x + 18.0, plate.position.y + 16.4), Vector2(plate.end.x - 18.0, plate.position.y + 16.4), Color(0.62, 0.40, 0.14, 0.28), 0.55, true)
	var trk_i := 7.6 if inst_name.length() <= 2 else 3.4
	var fs_i := 22 if inst_name.length() <= 3 else 18
	var inw := tracked_width(f_bold, inst_name, fs_i, trk_i)
	var name_y := plate.position.y + (33.5 if not part_numeral.is_empty() else 22.0)
	draw_tracked_string(c, f_bold, Vector2(dcx - inw * 0.5 + 0.6, name_y + 0.8), inst_name, fs_i, Color(0.74, 0.54, 0.20, 0.34), trk_i)
	draw_tracked_string(c, f_bold, Vector2(dcx - inw * 0.5, name_y), inst_name, fs_i, Color(0.10, 0.045, 0.015, 1.0), trk_i)

	# Lower high-contrast engraved band directly on the dark mahogany desk back (cleanly above the pole!)
	var sub_cy := dcy + 19.0
	if not sub_caption.is_empty():
		var ltw := tracked_width(f_bold, sub_caption, 13, 2.8)
		draw_tracked_string(c, f_bold, Vector2(dcx - ltw * 0.5 + 1.0, sub_cy + 5.5), sub_caption, 13, Color(0.03, 0.01, 0.0, 0.92), 2.8)
		draw_tracked_string(c, f_bold, Vector2(dcx - ltw * 0.5, sub_cy + 4.5), sub_caption, 13, Color(1.0, 0.94, 0.72, 1.0), 2.8)
	elif unlocked:
		for s in range(3):
			draw_star(c, Vector2(dcx - 21.0 + float(s) * 21.0, sub_cy), 6.6, s < stars)
	else:
		var ltw := tracked_width(f_bold, locked_caption, 13, 5.4)
		c.draw_line(Vector2(dcx - 42.0, sub_cy - 0.8), Vector2(dcx - ltw * 0.5 - 6.0, sub_cy - 0.8), Color(0.94, 0.76, 0.42, 0.84), 1.0, true)
		c.draw_line(Vector2(dcx - 36.0, sub_cy + 1.6), Vector2(dcx - ltw * 0.5 - 8.0, sub_cy + 1.6), Color(0.94, 0.76, 0.42, 0.42), 0.65, true)
		c.draw_line(Vector2(dcx + ltw * 0.5 + 6.0, sub_cy - 0.8), Vector2(dcx + 42.0, sub_cy - 0.8), Color(0.94, 0.76, 0.42, 0.84), 1.0, true)
		c.draw_line(Vector2(dcx + ltw * 0.5 + 8.0, sub_cy + 1.6), Vector2(dcx + 36.0, sub_cy + 1.6), Color(0.94, 0.76, 0.42, 0.42), 0.65, true)
		draw_tracked_string(c, f_bold, Vector2(dcx - ltw * 0.5 + 1.0, sub_cy + 5.2), locked_caption, 13, Color(0.02, 0.008, 0.0, 0.96), 5.4)
		draw_tracked_string(c, f_bold, Vector2(dcx - ltw * 0.5, sub_cy + 4.2), locked_caption, 13, Color(1.0, 0.94, 0.74, 1.0), 5.4)

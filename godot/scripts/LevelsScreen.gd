extends Control

# Levels Screen (节目单) — NO game title, NO card grid, NO gray/black penguin silhouettes!
# Presented as a luxury printed symphony concert program booklet resting in the concert hall:
# - Left page: 上半场 (Pieces I..VI) with crisp LXGW WenKai concert typography & full-color elegant penguin miniatures
# - Right page: 下半场 (Pieces VII..XI) + printed colophon & crimson silk bookmark ribbon to return to hall
# - Locked pieces keep full-color elegant penguin art and crisp legible warm-sepia ink (NEVER gray silhouettes!).

signal level_selected(level_idx: int)
signal back_requested()

const ROMAN := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]

var _hover_idx: int = -1
var _hover_back: bool = false
var _t: float = 0.0
var _canvas: Control
var _entry_rects: Array[Rect2] = []
var _back_rect := Rect2(944, 580, 214, 74) # Curled bottom-right page corner + colophon return link

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()

	var bg := TextureRect.new()
	bg.texture = ConcertUI.get_tex("res://assets/bg/hall_stage.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_layout_program_lines()

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_draw)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

func _layout_program_lines() -> void:
	_entry_rects.clear()
	# Left page: Pieces 1..6 (indices 0..5)
	var left_x := 150.0
	var line_w := 462.0
	var start_y := 162.0
	var step_y := 77.0
	for i in range(6):
		_entry_rects.append(Rect2(left_x, start_y + float(i) * step_y, line_w, 69.0))

	# Right page: Pieces 7..11 (indices 6..10)
	var right_x := 668.0
	for i in range(GameData.LEVELS.size() - 6):
		_entry_rects.append(Rect2(right_x, start_y + float(i) * step_y, line_w, 69.0))

func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		AudioSynth.play_ui_chime(false)
		back_requested.emit()
		get_viewport().set_input_as_handled()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var p: Vector2 = event.position
		var hb := _back_rect.has_point(p)
		var hi := -1
		if not hb:
			for i in range(_entry_rects.size()):
				if _entry_rects[i].has_point(p):
					hi = i
					break
		if hi != _hover_idx or hb != _hover_back:
			_hover_idx = hi
			_hover_back = hb
			var clickable := hb or (hi >= 0 and GameData.is_level_unlocked(hi))
			_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = event.position
		if _back_rect.has_point(p):
			AudioSynth.play_ui_chime(false)
			back_requested.emit()
			return
		for i in range(_entry_rects.size()):
			if _entry_rects[i].has_point(p):
				if GameData.is_level_unlocked(i):
					AudioSynth.play_ui_chime(true)
					level_selected.emit(i)
				else:
					AudioSynth.play_miss_thud()
				return

func _on_draw() -> void:
	var c := _canvas
	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var f_disp := ConcertUI.font_display()
	var prof := GameData.get_profile()
	var equipped: Array = prof.get("equipped_costumes", [])

	# Soft warm hall vignette so the gilded program booklet radiates under stage light
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.02, 0.01, 0.30))
	ConcertUI.draw_stage_spotlight(c, Vector2(640.0, 360.0), 620.0, 340.0, 0.14)

	# ---- Open Double-Page Hardcover Concert Program Booklet ----
	var cover := Rect2(98.0, 40.0, 1084.0, 634.0)
	c.draw_rect(Rect2(cover.position + Vector2(12, 18), cover.size), Color(0.01, 0.005, 0.0, 0.66))
	# Deep crimson-burgundy gilded leather binding
	c.draw_rect(cover, Color(0.28, 0.08, 0.06, 1.0))
	c.draw_rect(cover, Color(0.88, 0.68, 0.30, 0.98), false, 3.2)
	c.draw_rect(cover.grow(-5.0), Color(0.72, 0.50, 0.20, 0.62), false, 1.2)
	# Antique brass corner clasps on cover
	for corner in [
		[cover.position, Vector2(1, 1)],
		[Vector2(cover.end.x, cover.position.y), Vector2(-1, 1)],
		[Vector2(cover.position.x, cover.end.y), Vector2(1, -1)],
		[cover.end, Vector2(-1, -1)],
	]:
		var pt: Vector2 = corner[0]
		var d: Vector2 = corner[1]
		var clasp := PackedVector2Array([pt, pt + Vector2(d.x * 26.0, 0), pt + Vector2(0, d.y * 26.0)])
		c.draw_colored_polygon(clasp, Color(0.84, 0.64, 0.26, 0.90))

	# Layered fanned paper page stack edges on left & right
	for layer in range(3, 0, -1):
		var dx := float(layer) * 4.5
		var dy := float(layer) * 2.0
		var stack_r := Rect2(124.0 - dx, 58.0 + dy, 1032.0 + dx * 2.0, 594.0)
		var shade := 0.88 - float(layer) * 0.05
		c.draw_rect(stack_r, Color(shade, shade * 0.92, shade * 0.77, 1.0))
		c.draw_rect(stack_r, Color(0.56, 0.42, 0.22, 0.44), false, 1.0)

	# Main open fine rag-paper spread (left page + right page)
	var left_page := Rect2(126.0, 56.0, 514.0, 596.0)
	var right_page := Rect2(640.0, 56.0, 514.0, 596.0)
	ConcertUI.draw_parchment_sheet(c, left_page, true)
	ConcertUI.draw_parchment_sheet(c, right_page, true)

	# Realistic center spine fold shadow gradient
	for k in range(14):
		var a := pow(1.0 - float(k) / 14.0, 2.0) * 0.24
		var w := 2.4
		c.draw_rect(Rect2(640.0 - float(k + 1) * w, 56.0, w, 596.0), Color(0.24, 0.14, 0.06, a))
		c.draw_rect(Rect2(640.0 + float(k) * w, 56.0, w, 596.0), Color(0.24, 0.14, 0.06, a * 0.85))
	c.draw_line(Vector2(640.0, 56.0), Vector2(640.0, 652.0), Color(0.32, 0.20, 0.09, 0.65), 1.6)

	# Crimson silk bookmark ribbon draped down the central spine
	var rib_pts := PackedVector2Array([
		Vector2(634.0, 40.0), Vector2(646.0, 40.0),
		Vector2(647.0, 688.0), Vector2(640.0, 675.0), Vector2(633.0, 688.0),
	])
	c.draw_colored_polygon(rib_pts, Color(0.60, 0.11, 0.12, 0.98))
	c.draw_line(Vector2(636.5, 42.0), Vector2(636.5, 678.0), Color(0.92, 0.72, 0.34, 0.72), 1.4)

	# ---- Left Page Header: 节目单 · 上半场 ----
	var lcx := left_page.get_center().x
	var l_kick := "SEASON CONCERT PROGRAMME  ·  PART I"
	var l_kick_w := ConcertUI.tracked_width(f_disp, l_kick, 11, 2.2)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(lcx - l_kick_w * 0.5, 82.0), l_kick, 11, Color(0.56, 0.28, 0.09, 0.94), 2.2)
	ConcertUI.draw_treble_clef(c, Vector2(168.0, 112.0), 46.0, Color(0.48, 0.24, 0.07, 0.96))
	ConcertUI.draw_ink_title(c, Vector2(lcx + 8.0, 118.0), "节 目 单", 42, 8.0)
	var sub_l := "上半场  ·  室内乐与经典序曲"
	var slw := ConcertUI.tracked_width(f_bold, sub_l, 16, 1.2)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(lcx - slw * 0.5, 141.0), sub_l, 16, Color(0.32, 0.16, 0.06, 1.0), 1.2)
	ConcertUI.draw_ornamental_divider(c, lcx, 152.0, 228.0, Color(0.76, 0.52, 0.18, 0.94))

	# ---- Right Page Header: 下半场 + printed dressed player cameo ----
	var rcx := right_page.get_center().x - 32.0
	var r_kick := "PART II  ·  SYMPHONIC REPERTOIRE"
	var r_kick_w := ConcertUI.tracked_width(f_disp, r_kick, 11, 2.2)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(rcx - r_kick_w * 0.5, 82.0), r_kick, 11, Color(0.56, 0.28, 0.09, 0.94), 2.2)
	ConcertUI.draw_ink_title(c, Vector2(rcx, 118.0), "下 半 场", 40, 8.0)
	var sub_r := "交响华章与典藏名曲"
	var srw := ConcertUI.tracked_width(f_bold, sub_r, 16, 1.4)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(rcx - srw * 0.5, 141.0), sub_r, 16, Color(0.32, 0.16, 0.06, 1.0), 1.4)
	ConcertUI.draw_ornamental_divider(c, right_page.get_center().x, 152.0, 228.0, Color(0.76, 0.52, 0.18, 0.94))

	# Printed oval cameo of the player's dressed penguin integrated into the right-page header margin
	var cameo_c := Vector2(1082.0, 108.0)
	c.draw_circle(cameo_c, 28.0, Color(0.24, 0.13, 0.07, 0.96))
	var av_inst: String = str(prof.get("avatar", "flute"))
	var av_tex := ConcertUI.penguin_tex(av_inst)
	if av_tex:
		var ph := 48.0
		var pw := ph * (av_tex.get_size().x / maxf(1.0, av_tex.get_size().y))
		if pw > 48.0:
			pw = 48.0
			ph = pw * (av_tex.get_size().y / maxf(1.0, av_tex.get_size().x))
		var av_r := Rect2(cameo_c.x - pw * 0.5, cameo_c.y - ph * 0.5 + 1.0, pw, ph)
		ConcertUI.draw_dressed_penguin(c, av_r, av_inst, equipped)
	c.draw_arc(cameo_c, 28.0, 0.0, TAU, 32, Color(0.84, 0.64, 0.24, 0.98), 2.4, true)
	c.draw_arc(cameo_c, 31.5, 0.0, TAU, 32, Color(0.64, 0.46, 0.20, 0.50), 1.0, true)

	# ---- Draw All 11 Printed Program Entries (FULL-COLOR elegant penguins everywhere, crisp printed ink!) ----
	var finished_count := 0
	for i in range(GameData.LEVELS.size()):
		var lvl: Dictionary = GameData.LEVELS[i]
		var lid: String = str(lvl["id"])
		if GameData.is_piece_completed(lid):
			finished_count += 1
		var unlocked := GameData.is_level_unlocked(i)
		var hovered := (_hover_idx == i) and unlocked
		var r: Rect2 = _entry_rects[i]

		# Warm candlelight highlight on hover, fine engraved divider otherwise
		if hovered:
			c.draw_rect(r, Color(0.98, 0.82, 0.34, 0.28))
			c.draw_line(Vector2(r.position.x, r.end.y - 1.0), Vector2(r.end.x, r.end.y - 1.0), Color(0.76, 0.24, 0.12, 0.86), 2.0)
		else:
			var is_last_in_col := (i == 5 or i == GameData.LEVELS.size() - 1)
			if not is_last_in_col:
				c.draw_line(Vector2(r.position.x + 8.0, r.end.y + 3.5), Vector2(r.end.x - 8.0, r.end.y + 3.5), Color(0.62, 0.46, 0.24, 0.38), 1.0)

		# Crisp, dark, striking printed typography for BOTH unlocked & locked pieces (never pale gray!)
		var ink_main := Color(0.12, 0.06, 0.02, 1.0)
		var ink_sub := Color(0.32, 0.18, 0.07, 1.0)
		if hovered:
			ink_main = Color(0.52, 0.12, 0.06, 1.0)

		# Right-aligned engraved Roman numeral column (true letterpress concert-program alignment!)
		var rom: String = (ROMAN[i] if i < ROMAN.size() else str(i + 1)) + "."
		if hovered:
			c.draw_circle(Vector2(r.position.x + 2.0, r.position.y + 29.0), 4.0, Color(0.74, 0.18, 0.12, 0.96))
		var rom_col := Color(0.58, 0.14, 0.10, 1.0)
		var rom_w := f_disp.get_string_size(rom, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		c.draw_string(f_disp, Vector2(r.position.x + 54.0 - rom_w, r.position.y + 36.0), rom, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, rom_col)

		# Piece title & composer + tempo line in crisp tracked LXGW WenKai letterpress ink
		var name_x := r.position.x + 64.0
		var title_s := str(lvl["name"])
		var title_trk := 1.4 if title_s.length() <= 4 else 0.8
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(name_x + 0.8, r.position.y + 35.0), title_s, 25, Color(0.78, 0.62, 0.30, 0.34), title_trk)
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(name_x, r.position.y + 34.0), title_s, 25, ink_main, title_trk)
		var comp_line := "%s  ·  %d BPM" % [str(lvl["composer"]), int(lvl.get("bpm", 104))]
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(name_x, r.position.y + 56.0), comp_line, 14, ink_sub, 0.6)

		# Miniature elegant penguin ensemble inline — ALWAYS in full normal color (ZERO gray/black silhouettes!)
		var insts: Array = lvl["instruments"]
		var cnt := insts.size()
		var p_h := 52.0 if cnt <= 4 else 46.0
		var p_step := 28.0 if cnt <= 4 else 22.5
		var p_right := r.end.x - 104.0
		var p_start_x := p_right - float(cnt - 1) * p_step

		# Classic printed concert-program dot leaders bridging title cleanly toward the miniature ensemble
		var title_end_x := name_x + ConcertUI.tracked_width(f_bold, title_s, 25, title_trk) + 10.0
		var lead_end_x := p_start_x - 24.0
		if lead_end_x - title_end_x >= 18.0:
			var dx := title_end_x
			while dx <= lead_end_x:
				c.draw_circle(Vector2(dx, r.position.y + 29.0), 1.25, Color(0.54, 0.38, 0.18, 0.56))
				dx += 8.0

		var cleared_parts := 0
		var total_stars := 0
		for k in range(cnt):
			var inst_id := str(insts[k])
			var p_stars := GameData.get_part_stars(lid, inst_id)
			if p_stars >= 1:
				cleared_parts += 1
				total_stars += p_stars
			var ptex := ConcertUI.penguin_tex(inst_id)
			if ptex:
				var pw := p_h * (ptex.get_size().x / maxf(1.0, ptex.get_size().y))
				var px := p_start_x + float(k) * p_step
				var py := r.position.y + 10.0
				ConcertUI.draw_soft_ellipse_shadow(c, Vector2(px, py + p_h - 2.0), pw * 0.38, 3.5, 0.32)
				# Full natural color elegant gentleman penguin holding its instrument!
				c.draw_texture_rect(ptex, Rect2(px - pw * 0.5, py, pw, p_h), false, Color(1, 1, 1, 1))

		# Right-hand status: gleaming stars + part count OR refined bronze concert seal ("待启幕")
		var stat_cx := r.end.x - 42.0
		if unlocked:
			var piece_stars := mini(3, int(ceil(float(total_stars) / float(maxi(1, cnt)))))
			for s in range(3):
				ConcertUI.draw_star(c, Vector2(stat_cx - 21.0 + float(s) * 21.0, r.position.y + 26.0), 8.2, s < piece_stars)
			var st_s := "%d / %d 声部" % [cleared_parts, cnt]
			var stw := f_bold.get_string_size(st_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			c.draw_string(f_bold, Vector2(stat_cx - stw * 0.5, r.position.y + 55.0), st_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.28, 0.15, 0.05))
		else:
			# Refined antique-bronze concert seal (warm, printed, high contrast — NOT faded gray!)
			var sc := Vector2(stat_cx, r.position.y + 26.0)
			c.draw_circle(sc, 14.5, Color(0.84, 0.68, 0.40, 0.46))
			c.draw_arc(sc, 14.5, 0.0, TAU, 24, Color(0.52, 0.34, 0.12, 0.94), 1.8, true)
			c.draw_string(f_bold, Vector2(sc.x - 6.5, sc.y + 6.0), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.40, 0.22, 0.07, 1.0))
			var lk_s := "前曲后启"
			var lkw := f_bold.get_string_size(lk_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			c.draw_string(f_bold, Vector2(stat_cx - lkw * 0.5, r.position.y + 55.0), lk_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.32, 0.18, 0.07, 1.0))

	# ---- Printed Colophon, Matching Folio Numbers & Curled Page-Turn Corner ----
	var pg1 := "— I —"
	var p1w := f_disp.get_string_size(pg1, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	c.draw_string(f_disp, Vector2(lcx - p1w * 0.5, left_page.end.y - 16.0), pg1, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.46, 0.30, 0.14, 0.84))
	var pg2 := "— II —"
	var p2w := f_disp.get_string_size(pg2, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	c.draw_string(f_disp, Vector2(right_page.get_center().x - p2w * 0.5, right_page.end.y - 16.0), pg2, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.46, 0.30, 0.14, 0.84))

	var col_y := 552.0
	ConcertUI.draw_ornamental_divider(c, right_page.get_center().x, col_y, 218.0, Color(0.68, 0.48, 0.20, 0.78))
	var nick: String = str(prof.get("nickname", ""))
	var col_t1 := "首席乐手 · %s   |   已完奏 %d / %d 首合奏" % [nick, finished_count, GameData.LEVELS.size()]
	c.draw_string(f_bold, Vector2(674.0, col_y + 33.0), col_t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.16, 0.08, 0.03))
	ConcertUI.draw_coin_medallion(c, Vector2(685.0, col_y + 57.0), 10.5)
	var col_t2 := "随身金币 %d  ·  轻点曲目登台演奏" % int(prof.get("coins", 0))
	c.draw_string(f_bold, Vector2(703.0, col_y + 63.0), col_t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.30, 0.18, 0.07))

	# Graceful curled bottom-right page corner + printed crimson colophon link (replaces boxy red rectangle tab!)
	var fold_sz := 58.0 if _hover_back else 48.0
	var corner_br := right_page.end
	var fold_a := Vector2(corner_br.x - fold_sz, corner_br.y)
	var fold_b := Vector2(corner_br.x, corner_br.y - fold_sz)
	var fold_tip := Vector2(corner_br.x - fold_sz * 0.90, corner_br.y - fold_sz * 0.90)
	c.draw_colored_polygon(PackedVector2Array([fold_a, corner_br, fold_b]), Color(0.30, 0.08, 0.06, 0.98))
	c.draw_colored_polygon(PackedVector2Array([fold_a + Vector2(-4, 0), fold_tip + Vector2(-5, -3), fold_b + Vector2(0, -4)]), Color(0.18, 0.10, 0.04, 0.24))
	c.draw_colored_polygon(PackedVector2Array([fold_a, fold_b, fold_tip]), Color(0.92, 0.84, 0.68, 1.0) if not _hover_back else Color(0.98, 0.91, 0.75, 1.0))
	c.draw_polyline(PackedVector2Array([fold_a, fold_tip, fold_b, fold_a]), Color(0.62, 0.44, 0.20, 0.86), 1.3, true)
	var bt := "合上节目单 ›"
	var bw := f_bold.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	c.draw_string(f_bold, Vector2(fold_a.x - bw - 14.0, right_page.end.y - 24.0), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.66, 0.14, 0.08, 1.0) if _hover_back else Color(0.50, 0.16, 0.08, 0.96))

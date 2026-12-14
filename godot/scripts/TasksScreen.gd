extends Control

# Tasks Screen (排练单) — physical Urtext concert score resting on a wooden orchestral conductor's stand!
# - ZERO heavy 4-sided modal panel frame, ZERO red seal column, ZERO floating red back button tab!
# - Layered rag-paper music sheets sit freely on a carved mahogany bottom stand ledge with brass page clips,
#   slender wooden/brass tripod stand below, and a realistic curled bottom-right page corner to turn back ("回大厅").
# - Each task sits cleanly ABOVE its 5-line musical staff (Urtext score engraving with Roman movement numerals & clef).
# - Claimable lines glow warmly with a 3D golden cadence note, fermata, and crimson-ink "♪ 轻点收下" right on the staff.

signal back_requested()

const ROMAN := ["I", "II", "III", "IV", "V", "VI"]

var _t: float = 0.0
var _hover_idx: int = -1
var _hover_back: bool = false
var _toast: String = ""
var _toast_t: float = 0.0
var _canvas: Control

var _staff_rects: Array[Rect2] = []
var _back_rect := Rect2(996, 566, 134, 78) # Curled bottom-right manuscript page corner -> 回大厅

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

	_staff_rects.clear()
	var n := GameData.TASK_DEFS.size()
	var step := 74.0 if n >= 6 else 84.0
	var start_y := 162.0 if n >= 6 else 172.0
	for i in range(n):
		_staff_rects.append(Rect2(346.0, start_y + float(i) * step, 748.0, 66.0))

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_draw)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

func _process(delta: float) -> void:
	_t += delta
	if _toast_t > 0.0:
		_toast_t = maxf(0.0, _toast_t - delta)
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
			for i in range(_staff_rects.size()):
				if _staff_rects[i].has_point(p):
					hi = i
					break
		if hi != _hover_idx or hb != _hover_back:
			_hover_idx = hi
			_hover_back = hb
			_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (hb or hi >= 0) else Control.CURSOR_ARROW
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = event.position
		if _back_rect.has_point(p):
			AudioSynth.play_ui_chime(false)
			back_requested.emit()
			return
		for i in range(_staff_rects.size()):
			if _staff_rects[i].has_point(p):
				var td: Dictionary = GameData.TASK_DEFS[i]
				if GameData.is_task_claimed(td["id"]):
					_toast = "这条乐谱赏金已经收下了"
					_toast_t = 2.0
				elif GameData.claim_task(td["id"]):
					AudioSynth.play_coin_chime()
					_toast = "已收下 %d 枚游戏币！" % int(td["reward"])
					_toast_t = 2.5
				else:
					AudioSynth.play_miss_thud()
					_toast = "完成该条排练目标后，轻点五线谱音符即可收下"
					_toast_t = 2.2
				_canvas.queue_redraw()
				return

func _on_draw() -> void:
	var c := _canvas
	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var f_disp := ConcertUI.font_display()
	var prof := GameData.get_profile()
	var equipped: Array = prof.get("equipped_costumes", [])

	# Warm stage lighting behind the music stand & soloist penguin
	ConcertUI.draw_stage_spotlight(c, Vector2(640.0, 380.0), 580.0, 300.0, 0.16)

	# ---- 1. Physical Wooden & Brass Orchestral Conductor's Music Stand (NO heavy 4-sided modal box!) ----
	var paper := Rect2(318.0, 44.0, 804.0, 598.0)
	var stand_cx := paper.get_center().x

	# Grounded stage shadow + slender mahogany/brass stand column & tripod legs beneath the music ledge
	ConcertUI.draw_soft_ellipse_shadow(c, Vector2(stand_cx, 694.0), 148.0, 18.0, 0.68)
	var col_top := Vector2(stand_cx, paper.end.y + 8.0)
	var col_joint := Vector2(stand_cx, 680.0)
	c.draw_line(col_joint, Vector2(stand_cx - 108.0, 698.0), Color(0.14, 0.07, 0.03, 1.0), 9.0, true)
	c.draw_line(col_joint, Vector2(stand_cx + 108.0, 698.0), Color(0.14, 0.07, 0.03, 1.0), 9.0, true)
	c.draw_line(col_joint, Vector2(stand_cx - 108.0, 698.0), Color(0.76, 0.56, 0.22, 0.78), 2.4, true)
	c.draw_line(col_joint, Vector2(stand_cx + 108.0, 698.0), Color(0.76, 0.56, 0.22, 0.78), 2.4, true)
	c.draw_line(col_top, col_joint, Color(0.16, 0.08, 0.035, 1.0), 16.0, true)
	c.draw_line(col_top, col_joint, Color(0.80, 0.60, 0.24, 0.84), 4.0, true)
	c.draw_circle(col_joint, 7.5, Color(0.86, 0.66, 0.28, 1.0))

	# Soft ambient shadow cast by the loose stack of concert manuscript sheets into the hall air
	c.draw_rect(Rect2(paper.position + Vector2(12.0, 16.0), paper.size), Color(0.02, 0.008, 0.002, 0.52))
	# Two subtle underlying fanned manuscript sheets (reads as real printed music paper, NOT a framed UI panel!)
	var under2 := Rect2(paper.position + Vector2(-8.0, 6.0), paper.size)
	c.draw_rect(under2, Color(0.82, 0.74, 0.58, 0.96))
	c.draw_rect(under2, Color(0.52, 0.38, 0.20, 0.55), false, 1.0)
	var under1 := Rect2(paper.position + Vector2(6.0, -4.0), paper.size)
	c.draw_rect(under1, Color(0.89, 0.82, 0.67, 0.98))
	c.draw_rect(under1, Color(0.56, 0.40, 0.20, 0.55), false, 1.0)

	# Primary engraved ivory rag-paper concert score sheet
	ConcertUI.draw_parchment_sheet(c, paper, true)

	# ---- 2. Printed Urtext Concert-Program Masthead ----
	var pcx := paper.get_center().x
	# Symmetrical engraved sepia treble clef emblem in upper-left margin (matching levels.png!)
	ConcertUI.draw_treble_clef(c, Vector2(paper.position.x + 68.0, paper.position.y + 56.0), 46.0, Color(0.44, 0.22, 0.08, 0.88))

	ConcertUI.draw_flanked_kicker(
		c,
		pcx,
		paper.position.y + 29.0,
		"REHEARSAL SCORE  ·  URTEXT EDITION",
		11,
		4.0,
		Color(0.48, 0.15, 0.07, 0.98),
		64.0,
		false
	)

	ConcertUI.draw_ink_title(c, Vector2(pcx, paper.position.y + 81.0), "排练单", 62, 24.0)
	var sub_l := "每项排练记于一行五线谱"
	var sub_r := "达成后轻点乐行或金色音符收下赏金"
	var slw := ConcertUI.tracked_width(f_reg, sub_l, 13, 2.4)
	var srw := ConcertUI.tracked_width(f_reg, sub_r, 13, 2.4)
	var sub_gap := 24.0
	var sx0 := pcx - (slw + sub_gap + srw) * 0.5
	var sub_y := paper.position.y + 103.0
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(sx0, sub_y), sub_l, 13, Color(0.22, 0.10, 0.03, 0.98), 2.4)
	var dmx := sx0 + slw + sub_gap * 0.5
	var dmy := sub_y - 4.5
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(dmx, dmy - 3.0), Vector2(dmx + 3.4, dmy),
		Vector2(dmx, dmy + 3.0), Vector2(dmx - 3.4, dmy),
	]), Color(0.70, 0.46, 0.14, 0.95))
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(sx0 + slw + sub_gap, sub_y), sub_r, 13, Color(0.22, 0.10, 0.03, 0.98), 2.4)
	ConcertUI.draw_ornamental_divider(c, pcx, paper.position.y + 115.5, 366.0, Color(0.70, 0.46, 0.16, 0.94))

	# Engraved Honorarium Folio Ledger Notation in upper-right sheet margin (consistent with costumes!)
	var led_cx := paper.end.x - 84.0
	var hlbl := "HONORARIUM"
	var hlw := ConcertUI.tracked_width(f_disp, hlbl, 9, 2.0)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(led_cx - hlw * 0.5, paper.position.y + 38.0), hlbl, 9, Color(0.46, 0.16, 0.06, 0.98), 2.0)
	ConcertUI.draw_engraved_double_rule(c, led_cx - 40.0, led_cx + 40.0, paper.position.y + 43.0, Color(0.64, 0.44, 0.16, 0.72), 2.0)
	var c_str := str(int(prof.get("coins", 0)))
	var cvw := ConcertUI.tracked_width(f_disp, c_str, 21, 1.8)
	var coin_x := led_cx - (25.0 + cvw) * 0.5 + 11.0
	ConcertUI.draw_coin_medallion(c, Vector2(coin_x, paper.position.y + 66.0), 11.5)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(coin_x + 18.0, paper.position.y + 73.0), c_str, 21, Color(0.28, 0.15, 0.04), 1.8)

	# ---- 3. Draw Full-Width Engraved Musical Staves (Claims live RIGHT ON THE STAFF!) ----
	var n_eighth := ConcertUI.get_tex("res://assets/notes/note_eighth.png")
	var n_quarter := ConcertUI.get_tex("res://assets/notes/note_quarter.png")
	var cadence_x_offsets := [562.0, 524.0, 588.0, 540.0, 574.0, 548.0]
	var phrase_patterns := [
		[15.0, 10.0, 12.5, 7.5, 5.0],
		[12.5, 15.0, 10.0, 7.5, 10.0],
		[10.0, 7.5, 12.5, 15.0, 7.5],
		[15.0, 12.5, 7.5, 10.0, 5.0],
		[7.5, 10.0, 12.5, 15.0, 10.0],
		[12.5, 10.0, 15.0, 7.5, 12.5],
	]

	for i in range(GameData.TASK_DEFS.size()):
		var td: Dictionary = GameData.TASK_DEFS[i]
		var r: Rect2 = _staff_rects[i]
		var prog := GameData.get_task_progress(td)
		var target := int(td["target"])
		var claimed := GameData.is_task_claimed(td["id"])
		var ready := (not claimed) and (prog >= target)
		var hovered := (_hover_idx == i)

		if ready:
			var pulse := 0.13 + 0.05 * sin(_t * 4.0 + float(i))
			c.draw_rect(Rect2(r.position.x + 8.0, r.position.y + 2.0, r.size.x - 16.0, r.size.y - 2.0), Color(0.98, 0.80, 0.26, pulse + (0.10 if hovered else 0.0)))
		elif hovered:
			c.draw_rect(Rect2(r.position.x + 8.0, r.position.y + 2.0, r.size.x - 16.0, r.size.y - 2.0), Color(0.76, 0.58, 0.30, 0.11))

		# Right-aligned Roman movement numeral + Crisp Urtext Score Heading ABOVE the 5 staff lines
		var text_base_y := r.position.y + 22.0
		var rom: String = (ROMAN[i] if i < ROMAN.size() else str(i + 1)) + "."
		var rom_w := f_disp.get_string_size(rom, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		c.draw_string(f_disp, Vector2(r.position.x + 42.0 - rom_w, text_base_y), rom, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.58, 0.14, 0.10, 0.98))
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(r.position.x + 52.0, text_base_y), str(td["title"]), 19, Color(0.12, 0.06, 0.02, 1.0), 1.6)

		# Right-side Urtext measure marking: progress | coin reward | crisp rubric (engraved vertical hairlines!)
		var p_str := "%d / %d" % [mini(prog, target), target]
		var p_col := Color(0.60, 0.14, 0.09, 1.0) if ready else Color(0.28, 0.14, 0.05, 1.0)
		var rew_str := "+%d" % int(td["reward"])
		var right_anchor := r.end.x - 18.0
		var sep_col := Color(0.58, 0.38, 0.14, 0.62)

		if claimed:
			var fine_s := "Fine · 已收"
			var fw := ConcertUI.tracked_width(f_bold, fine_s, 14, 2.0)
			ConcertUI.draw_tracked_string(c, f_bold, Vector2(right_anchor - fw, text_base_y), fine_s, 14, Color(0.58, 0.15, 0.10, 0.98), 2.0)
			var s1x := right_anchor - fw - 10.0
			c.draw_line(Vector2(s1x, text_base_y - 11.0), Vector2(s1x, text_base_y + 1.5), sep_col, 0.95, true)
			var rw := ConcertUI.tracked_width(f_disp, rew_str, 16, 1.2)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(s1x - 10.0 - rw, text_base_y), rew_str, 16, Color(0.40, 0.22, 0.05), 1.2)
			ConcertUI.draw_coin_medallion(c, Vector2(s1x - 10.0 - rw - 13.5, text_base_y - 5.5), 8.4)
			var s2x := s1x - 10.0 - rw - 29.0
			c.draw_line(Vector2(s2x, text_base_y - 11.0), Vector2(s2x, text_base_y + 1.5), sep_col, 0.95, true)
			var pw2 := ConcertUI.tracked_width(f_disp, p_str, 14, 1.0)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(s2x - 10.0 - pw2, text_base_y), p_str, 14, p_col, 1.0)
		elif ready:
			var rw := ConcertUI.tracked_width(f_disp, rew_str, 17, 1.2)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(right_anchor - rw, text_base_y), rew_str, 17, Color(0.48, 0.24, 0.03), 1.2)
			ConcertUI.draw_coin_medallion(c, Vector2(right_anchor - rw - 15.0, text_base_y - 5.5), 9.2)
			var s2x := right_anchor - rw - 32.0
			c.draw_line(Vector2(s2x, text_base_y - 11.0), Vector2(s2x, text_base_y + 1.5), sep_col, 0.95, true)
			var pw2 := ConcertUI.tracked_width(f_disp, p_str, 14, 1.0)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(s2x - 11.0 - pw2, text_base_y), p_str, 14, p_col, 1.0)
		else:
			var prog_tag := "排练中"
			var tw_p := ConcertUI.tracked_width(f_reg, prog_tag, 14, 2.4)
			ConcertUI.draw_tracked_string(c, f_reg, Vector2(right_anchor - tw_p, text_base_y), prog_tag, 14, Color(0.24, 0.12, 0.04, 0.98), 2.4)
			var s1x := right_anchor - tw_p - 10.0
			c.draw_line(Vector2(s1x, text_base_y - 11.0), Vector2(s1x, text_base_y + 1.5), sep_col, 0.95, true)
			var rw := ConcertUI.tracked_width(f_disp, rew_str, 16, 1.2)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(s1x - 10.0 - rw, text_base_y), rew_str, 16, Color(0.42, 0.22, 0.04), 1.2)
			ConcertUI.draw_coin_medallion(c, Vector2(s1x - 10.0 - rw - 13.5, text_base_y - 5.5), 8.6)
			var s2x := s1x - 10.0 - rw - 29.0
			c.draw_line(Vector2(s2x, text_base_y - 11.0), Vector2(s2x, text_base_y + 1.5), sep_col, 0.95, true)
			var pw2 := ConcertUI.tracked_width(f_disp, p_str, 14, 1.0)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(s2x - 10.0 - pw2, text_base_y), p_str, 14, p_col, 1.0)

		# Five full-width sepia musical staff lines + barlines + treble clef + classical common-time signature
		var staff_top := r.position.y + 39.0
		var staff_h := 20.0
		var staff_l := r.position.x + 10.0
		var staff_r := r.end.x - 12.0
		var mid_bar_x := r.position.x + 372.0 + float((i % 3) - 1) * 18.0
		var line_col := Color(0.56, 0.38, 0.14, 0.78) if ready else Color(0.46, 0.32, 0.16, 0.68)
		for l in range(5):
			var ly := staff_top + float(l) * 5.0
			c.draw_line(Vector2(staff_l, ly), Vector2(staff_r, ly), line_col, 1.15)
		c.draw_line(Vector2(staff_l, staff_top), Vector2(staff_l, staff_top + staff_h), line_col, 2.2)
		c.draw_line(Vector2(mid_bar_x, staff_top), Vector2(mid_bar_x, staff_top + staff_h), Color(line_col.r, line_col.g, line_col.b, 0.56), 1.3)
		c.draw_line(Vector2(staff_r - 6.0, staff_top), Vector2(staff_r - 6.0, staff_top + staff_h), line_col, 1.4)
		c.draw_line(Vector2(staff_r, staff_top), Vector2(staff_r, staff_top + staff_h), line_col, 3.0)

		ConcertUI.draw_treble_clef(c, Vector2(staff_l + 20.0, staff_top + staff_h * 0.5), 30.0, Color(0.32, 0.18, 0.07, 0.92))
		c.draw_string(f_disp, Vector2(staff_l + 37.0, staff_top + 16.0), "C", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.36, 0.20, 0.08, 0.80))

		# Authentic musical phrase across Measure 1 & Measure 2
		var pat: Array = phrase_patterns[i % phrase_patterns.size()]
		var ratio := clampf(float(prog) / float(maxi(1, target)), 0.0, 1.0)
		var phrase_xs := [92.0, 158.0, 228.0, 298.0, 426.0]
		var filled_cnt := int(round(ratio * float(phrase_xs.size())))
		for k in range(phrase_xs.size()):
			var nx := r.position.x + float(phrase_xs[k])
			var ny := staff_top + float(pat[k % pat.size()])
			var is_lit := (k < filled_cnt) or ready or claimed
			var ncol := Color(0.84, 0.54, 0.08, 1.0) if ready else (Color(0.36, 0.20, 0.08, 0.95) if (is_lit and claimed) else (Color(0.28, 0.16, 0.07, 0.94) if is_lit else Color(0.54, 0.40, 0.24, 0.65)))
			if ready:
				ConcertUI.draw_smooth_glow(c, Vector2(nx, ny), 14.0, 10.0, Color(1.0, 0.82, 0.28, 0.36))
			if is_lit:
				c.draw_circle(Vector2(nx, ny), 4.3, ncol)
			else:
				c.draw_arc(Vector2(nx, ny), 4.1, 0.0, TAU, 16, ncol, 1.6, true)
			c.draw_line(Vector2(nx + 3.9, ny), Vector2(nx + 3.9, ny - 12.0), ncol, 1.7)
			if k == 1:
				var px := r.position.x + float(phrase_xs[0])
				var py := staff_top + float(pat[0])
				c.draw_line(Vector2(px + 3.9, py - 12.0), Vector2(nx + 3.9, ny - 12.0), ncol, 2.6, true)

		# Final Cadence Note right inside Measure 2 on the staff:
		var cad_x := r.position.x + float(cadence_x_offsets[i % cadence_x_offsets.size()])
		var cad_y := staff_top + float(pat[(i + 2) % pat.size()])
		if ready:
			var glow_r := 30.0 if hovered else 24.0
			ConcertUI.draw_smooth_glow(c, Vector2(cad_x, cad_y - 4.0), glow_r * 1.35, glow_r, Color(1.0, 0.82, 0.28, 0.66 if hovered else 0.48))
			var cad_tex := n_eighth if (i % 2 == 0) else n_quarter
			if cad_tex:
				var cnh := 35.0 if hovered else 31.0
				var cnw := cnh * (cad_tex.get_size().x / maxf(1.0, cad_tex.get_size().y))
				c.draw_texture_rect(cad_tex, Rect2(cad_x - cnw * 0.42, cad_y - cnh + 7.0, cnw, cnh), false, Color(1.08, 0.98, 0.80, 1.0))
			var ferm_c := Vector2(cad_x, staff_top - 4.0)
			c.draw_arc(ferm_c + Vector2(0.0, 3.0), 11.0, -PI * 0.88, -PI * 0.12, 16, Color(0.68, 0.42, 0.06, 0.96), 2.2, true)
			c.draw_circle(ferm_c + Vector2(0.0, -1.5), 2.0, Color(0.68, 0.42, 0.06, 0.98))
			var rubric := "轻点收下"
			var rcol := Color(0.68, 0.14, 0.08, 1.0) if hovered else Color(0.58, 0.15, 0.10, 0.98)
			var rub_x := clampf(cad_x - 86.0, r.position.x + 412.0, r.end.x - 245.0)
			# Delicate engraved crimson diamond ornament before the Urtext claim rubric
			var rx_d := rub_x - 10.0
			var ry_d := text_base_y - 4.5
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(rx_d, ry_d - 3.2), Vector2(rx_d + 3.6, ry_d),
				Vector2(rx_d, ry_d + 3.2), Vector2(rx_d - 3.6, ry_d),
			]), rcol)
			ConcertUI.draw_tracked_string(c, f_bold, Vector2(rub_x, text_base_y), rubric, 14, rcol, 2.6)
		elif claimed:
			var ccol := Color(0.54, 0.30, 0.08, 0.96)
			c.draw_circle(Vector2(cad_x, cad_y), 4.5, ccol)
			c.draw_line(Vector2(cad_x + 4.0, cad_y), Vector2(cad_x + 4.0, cad_y - 12.5), ccol, 1.8)
			c.draw_circle(Vector2(cad_x + 9.5, cad_y), 1.8, ccol)
		else:
			c.draw_arc(Vector2(cad_x, staff_top + 10.0), 5.0, 0.0, TAU, 16, Color(0.54, 0.40, 0.24, 0.68), 1.6, true)

	# ---- 4. Physical Bottom Mahogany Music-Stand Ledge & Brass Page-Holder Clips ----
	var ledge := Rect2(paper.position.x - 18.0, paper.end.y - 4.0, paper.size.x + 36.0, 15.0)
	c.draw_rect(Rect2(ledge.position + Vector2(4.0, 6.0), ledge.size), Color(0.02, 0.01, 0.0, 0.56))
	c.draw_rect(ledge, Color(0.24, 0.13, 0.06, 1.0))
	c.draw_rect(Rect2(ledge.position.x, ledge.position.y, ledge.size.x, 3.0), Color(0.86, 0.66, 0.28, 0.82))
	c.draw_rect(ledge, Color(0.54, 0.36, 0.14, 0.90), false, 1.4)
	# Two delicate antique brass spring page-holder clips hugging the lower margin of the sheet
	for clip_x in [paper.position.x + 116.0, paper.end.x - 178.0]:
		c.draw_rect(Rect2(clip_x - 4.0, paper.end.y - 18.0, 8.0, 22.0), Color(0.78, 0.58, 0.22, 0.96))
		c.draw_circle(Vector2(clip_x, paper.end.y - 18.0), 4.2, Color(0.96, 0.80, 0.36, 1.0))

	# ---- 5. Graceful Curled Bottom-Right Manuscript Corner -> 回大厅 (NO floating red button tab!) ----
	var fold_sz := 62.0 if _hover_back else 52.0
	var corner_br := paper.end
	var fold_a := Vector2(corner_br.x - fold_sz, corner_br.y)
	var fold_b := Vector2(corner_br.x, corner_br.y - fold_sz)
	var fold_tip := Vector2(corner_br.x - fold_sz * 0.92, corner_br.y - fold_sz * 0.92)
	# Reveal underlying dark mahogany stand/page beneath the turned corner
	c.draw_colored_polygon(PackedVector2Array([fold_a, corner_br, fold_b]), Color(0.22, 0.12, 0.05, 0.98))
	# Soft drop shadow under the curled ivory triangle
	c.draw_colored_polygon(PackedVector2Array([fold_a + Vector2(-4, 0), fold_tip + Vector2(-5, -3), fold_b + Vector2(0, -4)]), Color(0.18, 0.10, 0.04, 0.26))
	# Curled ivory underside of the turned page corner
	c.draw_colored_polygon(PackedVector2Array([fold_a, fold_b, fold_tip]), Color(0.92, 0.84, 0.68, 1.0) if not _hover_back else Color(0.98, 0.91, 0.75, 1.0))
	c.draw_polyline(PackedVector2Array([fold_a, fold_tip, fold_b, fold_a]), Color(0.62, 0.44, 0.20, 0.85), 1.3, true)
	# Printed crimson-sepia folio return label right beside the curled page turn (no button chevron!)
	var btxt := "回大厅"
	var btw := ConcertUI.tracked_width(f_bold, btxt, 15, 4.2)
	var btx := fold_a.x - btw - 14.0
	var bty := paper.end.y - 16.5
	var bcol := Color(0.66, 0.14, 0.08, 1.0) if _hover_back else Color(0.52, 0.15, 0.07, 0.99)
	c.draw_line(Vector2(btx - 24.0, bty - 4.5), Vector2(btx - 8.0, bty - 4.5), Color(bcol.r, bcol.g, bcol.b, 0.76), 1.0, true)
	c.draw_line(Vector2(btx - 18.0, bty - 2.3), Vector2(btx - 10.0, bty - 2.3), Color(bcol.r, bcol.g, bcol.b, 0.38), 0.7, true)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(btx, bty), btxt, 15, bcol, 4.2)

	# Subtle bottom center folio colophon / toast message
	if _toast_t > 0.0 and not _toast.is_empty():
		var tw2 := ConcertUI.tracked_width(f_bold, _toast, 15, 1.6)
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(pcx - tw2 * 0.5, paper.end.y - 21.0), _toast, 15, Color(0.58, 0.16, 0.08), 1.6)
	else:
		ConcertUI.draw_flanked_kicker(
			c,
			pcx,
			paper.end.y - 20.0,
			"PENGUIN ORCHESTRA  ·  REHEARSAL FOLIO",
			11,
			3.0,
			Color(0.38, 0.18, 0.06, 0.98),
			34.0,
			false
		)

	# ---- 6. Elegant gentleman dressed penguin standing on stage to the left of the music stand! ----
	var av_inst: String = str(prof.get("avatar", "flute"))
	var ptex := ConcertUI.penguin_tex(av_inst)
	if ptex:
		var ph := 316.0
		if av_inst == "drum_kit" or av_inst == "piano":
			ph = 276.0
		var pw := ph * (ptex.get_size().x / maxf(1.0, ptex.get_size().y))
		var sx := sin(_t * 2.1) * 2.8
		var px := 166.0 + sx
		var fy := 604.0
		ConcertUI.draw_soft_ellipse_shadow(c, Vector2(px, fy - 4.0), pw * 0.42, 14.0, 0.65)
		var rect := Rect2(px - pw * 0.5, fy - ph, pw, ph)
		ConcertUI.draw_dressed_penguin(c, rect, av_inst, equipped)

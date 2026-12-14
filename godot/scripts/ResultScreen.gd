extends Control

# Result Screen — Concert Hall Curtain Call (谢幕)
# - Deep burgundy velvet proscenium curtains framing the wings + twin overhead golden spotlight beams
# - Center-stage spotlight on the performing soloist & next-part partner taking their curtain call
#   (with tossed stage roses, floating golden notes, and open encore sheet music)
# - All next actions are physical objects on the concert-hall stage (open 节目单 booklet, Soloist 1, Soloist 2)
# - ZERO left-side score sheet, ZERO big scoreboard block, ZERO stat columns or judgment tables!
#   Performance facts sit quietly as one printed-program final-score line along the warm stage apron.

signal retry_requested()
signal next_requested()
signal back_requested()

var _t: float = 0.0
var _res: Dictionary = {}
var _canvas: Control
var _hover_act: String = ""

var _act_rects := {
	"back":  Rect2(98, 498, 244, 126),
	"retry": Rect2(372, 200, 252, 398),
	"next":  Rect2(668, 196, 256, 404),
}

var _motes := [
	{"x": 420.0, "y": 248.0, "r": 2.6, "p": 0.4},
	{"x": 488.0, "y": 196.0, "r": 2.1, "p": 1.3},
	{"x": 586.0, "y": 230.0, "r": 2.8, "p": 2.2},
	{"x": 674.0, "y": 212.0, "r": 2.2, "p": 3.1},
	{"x": 768.0, "y": 244.0, "r": 2.7, "p": 0.9},
	{"x": 884.0, "y": 208.0, "r": 2.3, "p": 1.9},
	{"x": 938.0, "y": 274.0, "r": 2.0, "p": 2.8},
	{"x": 366.0, "y": 298.0, "r": 2.2, "p": 3.7},
]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	_res = GameData.last_result
	if _res.is_empty():
		_res = {
			"level_idx": 0, "level_id": "twinkle", "level_name": "小星星",
			"instrument": "flute", "instrument_name": "长笛",
			"score": 8640, "accuracy": 94.0, "max_combo": 22, "stars": 3,
			"passed": true, "coins_earned": 70,
			"counts": {"perfect": 24, "good": 4, "offset": 1, "miss": 0},
			"newly_unlocked_part": "clarinet", "newly_unlocked_level": "欢乐颂",
			"piece_just_completed": false, "piece_completed": true,
		}

	var bg := TextureRect.new()
	bg.texture = ConcertUI.get_tex("res://assets/bg/hall_stage.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_draw)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

	var lid: String = str(_res.get("level_id", "twinkle"))
	if bool(_res.get("piece_completed", false)) and bool(_res.get("passed", false)):
		var lvl := GameData.get_level_by_id(lid)
		AudioSynth.start_ensemble_preview(lid, float(lvl["bpm"]), lvl["instruments"], 0.42)
	elif bool(_res.get("passed", false)):
		AudioSynth.play_coin_chime()
	else:
		AudioSynth.play_miss_thud()

func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		AudioSynth.stop_ensemble_preview()
		AudioSynth.play_ui_chime(false)
		back_requested.emit()
		get_viewport().set_input_as_handled()

func _get_next_info() -> Dictionary:
	var lvl_idx: int = int(_res.get("level_idx", GameData.selected_level_index))
	var lvl := GameData.get_level(lvl_idx)
	var insts: Array = lvl["instruments"]
	var cur_inst: String = str(_res.get("instrument", GameData.selected_instrument))
	var cur_i := insts.find(cur_inst)
	if cur_i >= 0 and cur_i + 1 < insts.size() and GameData.is_part_unlocked(lvl["id"], str(insts[cur_i + 1])):
		var next_i := str(insts[cur_i + 1])
		return {"title": "下一声部", "sub": GameData.INSTRUMENT_NAMES.get(next_i, next_i), "inst": next_i}
	if lvl_idx + 1 < GameData.LEVELS.size() and GameData.is_level_unlocked(lvl_idx + 1):
		var nl := GameData.get_level(lvl_idx + 1)
		var ni := str(nl["instruments"][0])
		return {"title": "下一曲目", "sub": str(nl["name"]), "inst": ni}
	var partner := str(insts[1]) if (insts.size() > 1 and str(insts[1]) != cur_inst) else str(insts[0])
	return {"title": "返回合奏", "sub": str(lvl["name"]), "inst": partner}

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var p: Vector2 = event.position
		var ha := ""
		for k in _act_rects.keys():
			if (_act_rects[k] as Rect2).has_point(p):
				ha = str(k)
				break
		if ha != _hover_act:
			_hover_act = ha
			_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not ha.is_empty() else Control.CURSOR_ARROW
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = event.position
		for k in _act_rects.keys():
			if (_act_rects[k] as Rect2).has_point(p):
				AudioSynth.stop_ensemble_preview()
				AudioSynth.play_ui_chime(k != "back")
				match str(k):
					"retry": retry_requested.emit()
					"next":  next_requested.emit()
					"back":  back_requested.emit()
				return

func _on_draw() -> void:
	var c := _canvas
	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var f_disp := ConcertUI.font_display()
	var prof := GameData.get_profile()
	var equipped: Array = prof.get("equipped_costumes", [])

	var cur_inst: String = str(_res.get("instrument", "flute"))
	var next_info := _get_next_info()
	var right_inst: String = str(next_info["inst"])
	var passed: bool = bool(_res.get("passed", false))
	var stars: int = int(_res.get("stars", 0))

	# ---- 1. Theatrical Overhead Curtain-Call Spotlight Cones + Warm Center Stage Illumination ----
	_draw_spotlight_beam(c, Vector2(360.0, -20.0), Vector2(496.0, 560.0), 210.0, 0.14)
	_draw_spotlight_beam(c, Vector2(920.0, -20.0), Vector2(796.0, 560.0), 215.0, 0.15)
	ConcertUI.draw_stage_spotlight(c, Vector2(646.0, 444.0), 460.0, 220.0, 0.30 if passed else 0.18)

	# Delicate floating golden ovation motes drifting gently in the spotlight air
	if passed:
		for m in _motes:
			var mx: float = float(m["x"]) + sin(_t * 1.1 + float(m["p"])) * 8.0
			var my: float = float(m["y"]) + cos(_t * 0.9 + float(m["p"])) * 6.0
			var mr: float = float(m["r"])
			ConcertUI.draw_smooth_glow(c, Vector2(mx, my), mr * 4.5, mr * 4.5, Color(1.0, 0.84, 0.34, 0.28))
			c.draw_circle(Vector2(mx, my), mr * 0.65, Color(1.0, 0.96, 0.78, 0.82))

	# ---- 2. Deep Burgundy Velvet Curtain-Call Wings framing left & right proscenium edges ----
	_draw_proscenium_curtains(c)

	# ---- 3. Top-Center Printed Concert-Program Curtain-Call Masthead & Ovation Stars (curtain call ONLY!) ----
	var hcx := 640.0
	ConcertUI.draw_smooth_glow(c, Vector2(hcx, 98.0), 460.0, 98.0, Color(0.016, 0.006, 0.002, 0.72))
	var kicker := "CURTAIN CALL  ·  CONCERT FINALE" if passed else "REHEARSAL INTERMISSION"
	ConcertUI.draw_flanked_kicker(c, hcx, 29.0, kicker, 12, 4.6, Color(1.0, 0.92, 0.62, 0.99), 82.0, true)

	var title := "演出落幕" if passed else "排练未过"
	ConcertUI.draw_gold_title(c, Vector2(hcx, 104.0), title, 78, 22.0, false)
	ConcertUI.draw_ornamental_divider(c, hcx, 127.0, 362.0, Color(0.98, 0.80, 0.40, 0.96))

	const RES_ROMAN := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	var li := int(_res.get("level_idx", 0))
	var r_num: String = "NO. %s" % (RES_ROMAN[li] if (li >= 0 and li < RES_ROMAN.size()) else str(li + 1))
	var sub_rest := "《%s》  ·  %s声部" % [str(_res.get("level_name", "")), str(_res.get("instrument_name", ""))]
	var w_rn := ConcertUI.tracked_width(f_disp, r_num, 14, 3.4)
	var w_sr := ConcertUI.tracked_width(f_reg, sub_rest, 17, 3.8)
	var div_gap := 38.0
	var total_sub := w_rn + div_gap + w_sr
	var sub_x := hcx - total_sub * 0.5
	var y_sub := 154.0
	# Subtle engraved flanking hairlines framing the movement credit above the ovation stars
	c.draw_line(Vector2(sub_x - 58.0, y_sub - 5.2), Vector2(sub_x - 14.0, y_sub - 5.2), Color(0.98, 0.82, 0.44, 0.72), 1.0, true)
	c.draw_line(Vector2(sub_x - 42.0, y_sub - 2.6), Vector2(sub_x - 16.0, y_sub - 2.6), Color(0.98, 0.82, 0.44, 0.36), 0.7, true)
	c.draw_circle(Vector2(sub_x - 14.0, y_sub - 5.2), 1.4, Color(0.98, 0.82, 0.44, 0.88))
	c.draw_line(Vector2(sub_x + total_sub + 14.0, y_sub - 5.2), Vector2(sub_x + total_sub + 58.0, y_sub - 5.2), Color(0.98, 0.82, 0.44, 0.72), 1.0, true)
	c.draw_line(Vector2(sub_x + total_sub + 16.0, y_sub - 2.6), Vector2(sub_x + total_sub + 42.0, y_sub - 2.6), Color(0.98, 0.82, 0.44, 0.36), 0.7, true)
	c.draw_circle(Vector2(sub_x + total_sub + 14.0, y_sub - 5.2), 1.4, Color(0.98, 0.82, 0.44, 0.88))
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(sub_x + 1.2, y_sub + 0.8), r_num, 14, Color(0.02, 0.008, 0.0, 0.96), 3.4)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(sub_x, y_sub - 0.6), r_num, 14, Color(1.0, 0.91, 0.58, 1.0), 3.4)
	var dv_x := sub_x + w_rn + div_gap * 0.5
	c.draw_line(Vector2(dv_x, y_sub - 12.5), Vector2(dv_x, y_sub + 2.5), Color(0.98, 0.82, 0.44, 0.88), 1.15, true)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(sub_x + w_rn + div_gap + 1.2, y_sub + 1.5), sub_rest, 17, Color(0.02, 0.008, 0.0, 0.96), 3.8)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(sub_x + w_rn + div_gap, y_sub), sub_rest, 17, Color(1.0, 0.97, 0.86, 1.0), 3.8)

	# Three sculpted golden ovation stars crowning the curtain call center-stage
	for s in range(3):
		var sx := hcx - 72.0 + float(s) * 72.0
		var sy := 193.0 - (4.0 if s == 1 else 0.0)
		if s < stars:
			ConcertUI.draw_smooth_glow(c, Vector2(sx, sy), 38.0, 38.0, Color(1.0, 0.82, 0.30, 0.34))
		ConcertUI.draw_star(c, Vector2(sx, sy), 23.0 if s == 1 else 20.5, s < stars)

	# ---- 4. CENTER-STAGE CURTAIN CALL PERFORMERS (Stage Objects for Encore & Next Part) ----
	# Soloist 1 (Center-Left): Performer who just played -> 再演一遍
	var hov_retry := (_hover_act == "retry")
	var px1 := 496.0
	var fy1 := 506.0
	ConcertUI.draw_stage_spotlight(c, Vector2(px1, fy1 - 6.0), 152.0, 42.0, 0.38 if hov_retry else 0.24)
	_draw_floor_encore_sheet(c, Vector2(px1 - 118.0, fy1 - 4.0), hov_retry)

	var tex_cur := ConcertUI.penguin_tex_for_costumes(cur_inst, equipped)
	if tex_cur:
		var h1 := 304.0 if (cur_inst != "drum_kit" and cur_inst != "piano") else 272.0
		var w1 := h1 * (tex_cur.get_size().x / maxf(1.0, tex_cur.get_size().y))
		var sx1 := sin(_t * 2.2) * 3.0
		var by1 := absf(sin(_t * 2.9)) * -4.0 + (-7.0 if hov_retry else 0.0)
		ConcertUI.draw_soft_ellipse_shadow(c, Vector2(px1 + sx1, fy1 - 4.0), w1 * 0.44, 14.0, 0.66)
		var r1 := Rect2(px1 + sx1 - w1 * 0.5, fy1 - h1 + by1, w1, h1)
		ConcertUI.draw_dressed_penguin(c, r1, cur_inst, equipped)

	# Celebratory golden note floating left of the soloist during curtain call
	var n_q := ConcertUI.get_tex("res://assets/notes/note_quarter.png")
	if n_q and passed:
		var np1 := Vector2(px1 - 122.0, fy1 - 266.0 + sin(_t * 2.2 + 0.8) * 6.0)
		ConcertUI.draw_smooth_glow(c, np1 + Vector2(14.0, 26.0), 34.0, 34.0, Color(1.0, 0.82, 0.30, 0.28))
		c.draw_texture_rect(n_q, Rect2(np1, Vector2(26.0, 56.0)), false, Color(1.0, 0.92, 0.78, 0.95))

	_draw_stage_floor_cue(
		c,
		Vector2(px1, fy1 + 58.0),
		"ENCORE",
		"再 演 一 遍",
		"%s声部 · 安可重奏" % str(_res.get("instrument_name", "")),
		hov_retry,
		false,
		f_bold,
		f_reg,
		f_disp
	)

	# Soloist 2 (Center-Right): Spotlighted Next-Part / Ensemble Partner -> 下一声部
	var hov_next := (_hover_act == "next")
	var px2 := 796.0
	var fy2 := 512.0
	ConcertUI.draw_stage_spotlight(c, Vector2(px2, fy2 - 6.0), 164.0, 46.0, 0.42 if hov_next else 0.28)

	var tex_next := ConcertUI.penguin_tex_for_costumes(right_inst, equipped)
	if tex_next:
		var h2 := 316.0 if (right_inst != "drum_kit" and right_inst != "piano") else 284.0
		var pw2 := h2 * (tex_next.get_size().x / maxf(1.0, tex_next.get_size().y))
		var sx2 := sin(_t * 2.4 + 1.5) * 3.0
		var by2 := absf(sin(_t * 3.1 + 1.5)) * -4.2 + (-8.0 if hov_next else 0.0)
		ConcertUI.draw_soft_ellipse_shadow(c, Vector2(px2 + sx2, fy2 - 4.0), pw2 * 0.44, 14.0, 0.68)
		var r2 := Rect2(px2 + sx2 - pw2 * 0.5, fy2 - h2 + by2, pw2, h2)
		ConcertUI.draw_dressed_penguin(c, r2, right_inst, equipped)

	var n_tex := ConcertUI.get_tex("res://assets/notes/note_eighth.png")
	if n_tex:
		var np2 := Vector2(px2 + 92.0, fy2 - 284.0 + sin(_t * 2.5) * 6.0)
		ConcertUI.draw_smooth_glow(c, np2 + Vector2(18.0, 28.0), 38.0, 38.0, Color(1.0, 0.82, 0.32, 0.30))
		c.draw_texture_rect(n_tex, Rect2(np2, Vector2(36.0, 56.0)), false, Color(1.0, 0.92, 0.78, 0.98))

	var nt_title := str(next_info["title"])
	var spaced_next := ""
	for ci in range(nt_title.length()):
		spaced_next += nt_title.substr(ci, 1)
		if ci < nt_title.length() - 1:
			spaced_next += " "
	var next_ov := "NEXT PART" if nt_title == "下一声部" else ("NEXT PIECE" if nt_title == "下一曲目" else "ENSEMBLE")
	var next_sub := ("%s声部 · 登台接续" % str(next_info["sub"])) if nt_title == "下一声部" else ("%s · 登台接续" % str(next_info["sub"]))
	_draw_stage_floor_cue(
		c,
		Vector2(px2, fy2 + 52.0),
		next_ov,
		spaced_next,
		next_sub,
		hov_next,
		true,
		f_bold,
		f_reg,
		f_disp
	)

	# Tossed curtain-call rose bouquet resting on the warm wood between the bowing soloists
	if passed:
		_draw_stage_rose_bouquet(c, Vector2(646.0, 502.0))

	# ---- 5. STAGE OBJECT 1 (Lower-Left Stage Floor): Physical Open Concert Program Booklet -> 回舞台 ----
	_draw_floor_program_booklet(c, Vector2(218.0, 554.0), _hover_act == "back", f_bold, f_reg)

	# ---- 6. Printed Concert-Program Colophon along the warm bottom stage apron (no spreadsheet, no boxes!) ----
	_draw_program_score_lines(c, f_reg, f_disp)

func _format_score(val: int) -> String:
	var s := str(maxi(0, val))
	var out := ""
	var n := s.length()
	for i in range(n):
		out += s.substr(i, 1)
		var rem := n - 1 - i
		if rem > 0 and rem % 3 == 0:
			out += ","
	return out

func _draw_inline_program_line(c: CanvasItem, center_x: float, baseline_y: float, segments: Array) -> float:
	var total_w := 0.0
	var widths: Array[float] = []
	for seg in segments:
		if seg.has("gap"):
			var g := float(seg["gap"])
			widths.append(g)
			total_w += g
		elif seg.has("dot"):
			widths.append(12.0)
			total_w += 12.0
		else:
			var f: Font = seg["font"]
			var w := ConcertUI.tracked_width(f, str(seg["text"]), int(seg["size"]), float(seg["track"]))
			widths.append(w)
			total_w += w

	var x := center_x - total_w * 0.5
	for i in range(segments.size()):
		var seg: Dictionary = segments[i]
		var w := widths[i]
		if seg.has("gap"):
			x += w
		elif seg.has("dot"):
			var dcol: Color = seg.get("col", Color(0.98, 0.84, 0.46, 0.88))
			var dy := baseline_y - 5.5
			var dc := Vector2(x + w * 0.5, dy)
			c.draw_colored_polygon(PackedVector2Array([
				dc + Vector2(0.0, -2.8),
				dc + Vector2(2.8, 0.0),
				dc + Vector2(0.0, 2.8),
				dc + Vector2(-2.8, 0.0),
			]), dcol)
			x += w
		else:
			var f: Font = seg["font"]
			var txt := str(seg["text"])
			var sz := int(seg["size"])
			var trk := float(seg["track"])
			var col: Color = seg["col"]
			var yoff := float(seg.get("yoff", 0.0))
			ConcertUI.draw_tracked_string(c, f, Vector2(x + 1.4, baseline_y + yoff + 2.0), txt, sz, Color(0.02, 0.008, 0.0, 0.95), trk)
			if bool(seg.get("gilt", false)):
				ConcertUI.draw_tracked_string(c, f, Vector2(x + 0.6, baseline_y + yoff + 1.0), txt, sz, Color(0.50, 0.28, 0.05, 0.88), trk)
			ConcertUI.draw_tracked_string(c, f, Vector2(x, baseline_y + yoff), txt, sz, col, trk)
			x += w
	return total_w

func _draw_program_score_lines(c: CanvasItem, f_reg: Font, f_disp: Font) -> void:
	var hcx := 640.0
	var score_str := _format_score(int(_res.get("score", 0)))
	var max_combo_str := str(int(_res.get("max_combo", 0)))

	# Quiet dark mahogany warmth behind one printed final-score line (zero panel, zero table!)
	ConcertUI.draw_smooth_glow(c, Vector2(hcx, 672.0), 340.0, 42.0, Color(0.016, 0.006, 0.002, 0.64))
	ConcertUI.draw_ornamental_divider(c, hcx, 638.0, 240.0, Color(0.98, 0.82, 0.44, 0.72))

	# Single printed final-score line flanked by delicate engraved hairlines
	var line1 := [
		{"font": f_reg,  "text": "终场总分", "size": 17, "track": 3.8, "col": Color(0.98, 0.93, 0.80, 0.96), "yoff": -0.5},
		{"gap": 13.0},
		{"font": f_disp, "text": score_str, "size": 26, "track": 1.8, "col": Color(1.0, 0.93, 0.56, 1.0), "gilt": true, "yoff": 1.2},
		{"gap": 24.0},
		{"dot": true, "col": Color(0.98, 0.82, 0.44, 0.86)},
		{"gap": 24.0},
		{"font": f_reg,  "text": "最高连击", "size": 17, "track": 3.8, "col": Color(0.98, 0.93, 0.80, 0.96), "yoff": -0.5},
		{"gap": 13.0},
		{"font": f_disp, "text": max_combo_str, "size": 24, "track": 1.4, "col": Color(1.0, 0.95, 0.76, 1.0), "gilt": true, "yoff": 0.6},
	]
	var w1 := _draw_inline_program_line(c, hcx, 678.0, line1)
	var ry := 672.0
	var lx := hcx - w1 * 0.5
	var rx := hcx + w1 * 0.5
	c.draw_line(Vector2(lx - 54.0, ry), Vector2(lx - 16.0, ry), Color(0.98, 0.82, 0.44, 0.64), 1.0, true)
	c.draw_circle(Vector2(lx - 16.0, ry), 1.35, Color(0.98, 0.82, 0.44, 0.84))
	c.draw_line(Vector2(rx + 16.0, ry), Vector2(rx + 54.0, ry), Color(0.98, 0.82, 0.44, 0.64), 1.0, true)
	c.draw_circle(Vector2(rx + 16.0, ry), 1.35, Color(0.98, 0.82, 0.44, 0.84))

# Soft atmospheric theatrical overhead golden spotlight cone (smooth vertex-color gradient, zero hard edges!)
func _draw_spotlight_beam(c: CanvasItem, top_pos: Vector2, bot_pos: Vector2, bot_half_w: float, alpha: float) -> void:
	var strips := 10
	for i in range(strips):
		var u0 := -1.0 + 2.0 * float(i) / float(strips)
		var u1 := -1.0 + 2.0 * float(i + 1) / float(strips)
		var w0 := pow(maxf(0.0, 1.0 - u0 * u0), 1.65)
		var w1 := pow(maxf(0.0, 1.0 - u1 * u1), 1.65)
		var c_top0 := Color(1.0, 0.88, 0.48, alpha * 0.92 * w0)
		var c_top1 := Color(1.0, 0.88, 0.48, alpha * 0.92 * w1)
		var c_bot0 := Color(1.0, 0.80, 0.34, 0.0)
		var c_bot1 := Color(1.0, 0.80, 0.34, 0.0)
		var poly := PackedVector2Array([
			top_pos + Vector2(u0 * 38.0, 0.0),
			top_pos + Vector2(u1 * 38.0, 0.0),
			bot_pos + Vector2(u1 * bot_half_w, 0.0),
			bot_pos + Vector2(u0 * bot_half_w, 0.0),
		])
		var cols := PackedColorArray([c_top0, c_top1, c_bot1, c_bot0])
		c.draw_polygon(poly, cols)

# Deep crimson-burgundy draped velvet stage curtains framing the left & right proscenium edges
func _draw_proscenium_curtains(c: CanvasItem) -> void:
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var edge_x: float = 0.0 if side < 0.0 else 1280.0
		var dir: float = -side # +1 inward from left, -1 inward from right
		# Main draped curtain silhouette gathered gracefully at mid-height (y = 435)
		var pts := PackedVector2Array([
			Vector2(edge_x, 0.0),
			Vector2(edge_x + dir * 138.0, 0.0),
			Vector2(edge_x + dir * 116.0, 140.0),
			Vector2(edge_x + dir * 88.0, 290.0),
			Vector2(edge_x + dir * 56.0, 428.0), # tie-back waist
			Vector2(edge_x + dir * 82.0, 560.0),
			Vector2(edge_x + dir * 102.0, 720.0),
			Vector2(edge_x, 720.0),
		])
		# Soft shadow behind curtain drape
		var sh_pts := PackedVector2Array()
		for pt in pts:
			sh_pts.append(pt + Vector2(dir * 12.0, 0.0))
		c.draw_colored_polygon(sh_pts, Color(0.02, 0.006, 0.004, 0.48))
		# Rich deep velvet body
		c.draw_colored_polygon(pts, Color(0.24, 0.035, 0.045, 0.96))

		# Velvet vertical pleats & warm candlelight highlights along the drape folds
		for fold in range(3):
			var frac := 0.25 + float(fold) * 0.28
			var fpts := PackedVector2Array([
				Vector2(edge_x + dir * (132.0 * frac), 0.0),
				Vector2(edge_x + dir * (112.0 * frac), 140.0),
				Vector2(edge_x + dir * (84.0 * frac), 290.0),
				Vector2(edge_x + dir * (52.0 * frac), 428.0),
				Vector2(edge_x + dir * (78.0 * frac), 560.0),
				Vector2(edge_x + dir * (96.0 * frac), 720.0),
			])
			c.draw_polyline(fpts, Color(0.11, 0.014, 0.02, 0.65), 11.0, true)
			var hpts := PackedVector2Array()
			for fp in fpts:
				hpts.append(fp + Vector2(dir * 5.0, 0.0))
			c.draw_polyline(hpts, Color(0.46, 0.09, 0.10, 0.42), 5.0, true)

		# Antique-gold fringe trim along the inner curtain sweep
		var trim := PackedVector2Array([
			Vector2(edge_x + dir * 138.0, 0.0),
			Vector2(edge_x + dir * 116.0, 140.0),
			Vector2(edge_x + dir * 88.0, 290.0),
			Vector2(edge_x + dir * 56.0, 428.0),
			Vector2(edge_x + dir * 82.0, 560.0),
			Vector2(edge_x + dir * 102.0, 720.0),
		])
		c.draw_polyline(trim, Color(0.84, 0.64, 0.26, 0.82), 3.0, true)

		# Braided gold silk tie-back cord & tassel at waist
		var tie_a := Vector2(edge_x, 412.0)
		var tie_b := Vector2(edge_x + dir * 60.0, 430.0)
		c.draw_line(tie_a, tie_b, Color(0.42, 0.26, 0.08, 0.95), 7.0, true)
		c.draw_line(tie_a, tie_b, Color(0.96, 0.78, 0.34, 0.96), 3.6, true)
		c.draw_circle(tie_b, 5.5, Color(0.98, 0.82, 0.38, 0.98))
		# Tassel drop
		c.draw_line(tie_b, tie_b + Vector2(dir * 2.0, 28.0), Color(0.92, 0.72, 0.28, 0.92), 4.0, true)
		c.draw_colored_polygon(PackedVector2Array([
			tie_b + Vector2(dir * 2.0, 16.0),
			tie_b + Vector2(dir * 9.0, 38.0),
			tie_b + Vector2(dir * -5.0, 38.0),
		]), Color(0.88, 0.68, 0.26, 0.92))

# Small crimson velvet curtain-call rose bouquet & gold ribbon tossed onto the stage apron
func _draw_stage_rose_bouquet(c: CanvasItem, center: Vector2) -> void:
	ConcertUI.draw_soft_ellipse_shadow(c, center + Vector2(4.0, 12.0), 48.0, 12.0, 0.56)
	# Deep forest-emerald stems & laurel leaves
	for stem in [
		[Vector2(-32, 6), Vector2(18, -4)],
		[Vector2(-28, 10), Vector2(26, 4)],
		[Vector2(-24, 2), Vector2(14, -10)],
	]:
		c.draw_line(center + stem[0], center + stem[1], Color(0.14, 0.26, 0.12, 0.96), 2.8, true)
	# Gold satin ribbon wrap tying the stems
	c.draw_circle(center + Vector2(-8.0, 4.0), 6.0, Color(0.92, 0.72, 0.28, 0.96))
	c.draw_line(center + Vector2(-8.0, 4.0), center + Vector2(-24.0, 14.0), Color(0.94, 0.76, 0.34, 0.92), 2.4, true)
	c.draw_line(center + Vector2(-8.0, 4.0), center + Vector2(-14.0, 18.0), Color(0.88, 0.68, 0.26, 0.92), 2.2, true)
	# Three sculpted crimson roses blooming right-upward
	for rose in [
		{"off": Vector2(14.0, -7.0), "r": 8.5, "col": Color(0.74, 0.12, 0.15)},
		{"off": Vector2(24.0, 2.0),  "r": 8.0, "col": Color(0.64, 0.09, 0.12)},
		{"off": Vector2(7.0, 2.0),   "r": 7.5, "col": Color(0.82, 0.16, 0.18)},
	]:
		var rp: Vector2 = center + rose["off"]
		var rr: float = float(rose["r"])
		c.draw_circle(rp, rr, rose["col"])
		c.draw_arc(rp, rr * 0.55, 0.4, 4.8, 12, Color(0.98, 0.54, 0.52, 0.65), 1.6, true)

# Physical open burgundy-leather Concert Program Booklet resting in perspective on the warm mahogany floor -> 回舞台
# Styled strictly as an authentic printed concert-program folio & inlaid editorial label (NEVER a framed UI button!)
func _draw_floor_program_booklet(c: CanvasItem, center: Vector2, hovered: bool, f_bold: Font, f_reg: Font) -> void:
	var lift := -2.0 if hovered else 0.0
	var p := center + Vector2(0.0, lift)
	if hovered:
		ConcertUI.draw_stage_spotlight(c, center + Vector2(0.0, 6.0), 132.0, 38.0, 0.22)
	ConcertUI.draw_soft_ellipse_shadow(c, center + Vector2(4.0, 22.0), 114.0, 22.0, 0.68)

	# Quiet dark-burgundy clothbound cover resting flush on the wood floor (no bright yellow button border!)
	var cov := PackedVector2Array([
		p + Vector2(-94.0, -34.0),
		p + Vector2(94.0, -34.0),
		p + Vector2(114.0, 30.0),
		p + Vector2(-114.0, 30.0),
	])
	c.draw_colored_polygon(cov, Color(0.24, 0.065, 0.048, 0.98))
	var cov_out := cov.duplicate()
	cov_out.append(cov[0])
	c.draw_polyline(cov_out, Color(0.92, 0.74, 0.36, 0.72) if hovered else Color(0.46, 0.30, 0.14, 0.42), 1.0, true)

	var edge_block := PackedVector2Array([
		p + Vector2(-100.0, 22.0),
		p + Vector2(100.0, 22.0),
		p + Vector2(104.0, 28.0),
		p + Vector2(-104.0, 28.0),
	])
	c.draw_colored_polygon(edge_block, Color(0.76, 0.68, 0.52, 1.0))

	# Left aged ivory rag-paper sheet with gentle spine-gutter shading & engraved staff
	var lp := PackedVector2Array([
		p + Vector2(-84.0, -28.0),
		p + Vector2(-1.5, -26.0),
		p + Vector2(-2.5, 22.0),
		p + Vector2(-100.0, 22.0),
	])
	c.draw_colored_polygon(lp, Color(0.91, 0.85, 0.71, 1.0))
	var lgutter := PackedVector2Array([
		p + Vector2(-16.0, -26.4), p + Vector2(-1.5, -26.0),
		p + Vector2(-2.5, 22.0), p + Vector2(-18.0, 22.0),
	])
	c.draw_polygon(lgutter, PackedColorArray([
		Color(0.36, 0.22, 0.08, 0.0), Color(0.36, 0.22, 0.08, 0.24),
		Color(0.36, 0.22, 0.08, 0.24), Color(0.36, 0.22, 0.08, 0.0),
	]))
	var lp_in := PackedVector2Array([
		p + Vector2(-79.0, -24.0), p + Vector2(-7.0, -22.5),
		p + Vector2(-8.0, 18.0), p + Vector2(-93.5, 18.0), p + Vector2(-79.0, -24.0),
	])
	c.draw_polyline(lp_in, Color(0.62, 0.44, 0.18, 0.34), 0.75, true)
	for k in range(4):
		var t := float(k + 1) / 5.0
		var xl := lerpf(lp[0].x, lp[3].x, t) + 12.0
		var xr := lerpf(lp[1].x, lp[2].x, t) - 10.0
		var ly := lerpf(lp[0].y, lp[3].y, t)
		c.draw_line(Vector2(xl, ly), Vector2(xr, ly), Color(0.46, 0.30, 0.14, 0.34), 0.9)
	ConcertUI.draw_treble_clef(c, p + Vector2(-56.0, -3.0), 26.0, Color(0.38, 0.20, 0.08, 0.80))

	# Right aged ivory rag-paper printed program folio sheet
	var rp := PackedVector2Array([
		p + Vector2(1.5, -26.0),
		p + Vector2(84.0, -28.0),
		p + Vector2(100.0, 22.0),
		p + Vector2(2.5, 22.0),
	])
	c.draw_colored_polygon(rp, Color(0.94, 0.88, 0.75, 1.0))
	var rgutter := PackedVector2Array([
		p + Vector2(1.5, -26.0), p + Vector2(16.0, -26.4),
		p + Vector2(18.0, 22.0), p + Vector2(2.5, 22.0),
	])
	c.draw_polygon(rgutter, PackedColorArray([
		Color(0.36, 0.22, 0.08, 0.22), Color(0.36, 0.22, 0.08, 0.0),
		Color(0.36, 0.22, 0.08, 0.0), Color(0.36, 0.22, 0.08, 0.22),
	]))
	var rp_in := PackedVector2Array([
		p + Vector2(7.0, -22.5),
		p + Vector2(79.0, -24.0),
		p + Vector2(93.5, 18.0),
		p + Vector2(8.0, 18.0),
		p + Vector2(7.0, -22.5),
	])
	c.draw_polyline(rp_in, Color(0.64, 0.46, 0.20, 0.42), 0.8, true)
	c.draw_line(p + Vector2(0.0, -26.0), p + Vector2(0.0, 24.0), Color(0.28, 0.16, 0.07, 0.62), 1.4)
	var bm := PackedVector2Array([
		p + Vector2(-2.5, 22.0), p + Vector2(3.5, 22.0),
		p + Vector2(6.5, 39.0), p + Vector2(1.0, 34.0), p + Vector2(-3.5, 39.0),
	])
	c.draw_colored_polygon(bm, Color(0.56, 0.11, 0.11, 0.92))

	var f_disp := ConcertUI.font_display()
	var plbl := "PROGRAMME"
	var plw := ConcertUI.tracked_width(f_disp, plbl, 8, 1.9)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(p.x + 48.0 - plw * 0.5, p.y - 12.2), plbl, 8, Color(0.54, 0.14, 0.08, 0.98), 1.9)
	ConcertUI.draw_engraved_double_rule(c, p.x + 14.0, p.x + 82.0, p.y - 8.0, Color(0.60, 0.38, 0.14, 0.78), 1.9)
	var bt := "节目单"
	var bw := ConcertUI.tracked_width(f_bold, bt, 21, 5.4)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(p.x + 49.0 - bw * 0.5, p.y + 11.4), bt, 21, Color(0.10, 0.045, 0.015, 1.0), 5.4)
	ConcertUI.draw_engraved_double_rule(c, p.x + 20.0, p.x + 78.0, p.y + 15.0, Color(0.60, 0.38, 0.14, 0.58), 1.7)

	# Quiet inlaid printed-program floor caption beneath the open folio (never a button!)
	var cap := "返回舞台"
	var cw := ConcertUI.tracked_width(f_reg, cap, 13, 5.2)
	var cap_lx := center.x - cw * 0.5
	var cap_y := center.y + 53.0
	ConcertUI.draw_smooth_glow(c, Vector2(center.x, cap_y - 3.0), 96.0, 22.0, Color(0.016, 0.006, 0.002, 0.74))
	c.draw_line(Vector2(cap_lx - 34.0, cap_y - 4.2), Vector2(cap_lx - 9.0, cap_y - 4.2), Color(0.98, 0.82, 0.44, 0.82), 1.05, true)
	c.draw_line(Vector2(cap_lx - 24.0, cap_y - 1.8), Vector2(cap_lx - 11.0, cap_y - 1.8), Color(0.98, 0.82, 0.44, 0.42), 0.7, true)
	c.draw_line(Vector2(cap_lx + cw + 9.0, cap_y - 4.2), Vector2(cap_lx + cw + 34.0, cap_y - 4.2), Color(0.98, 0.82, 0.44, 0.82), 1.05, true)
	c.draw_line(Vector2(cap_lx + cw + 11.0, cap_y - 1.8), Vector2(cap_lx + cw + 24.0, cap_y - 1.8), Color(0.98, 0.82, 0.44, 0.42), 0.7, true)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(cap_lx + 1.1, cap_y + 1.4), cap, 13, Color(0.02, 0.008, 0.0, 0.96), 5.2)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(cap_lx, cap_y), cap, 13, Color(1.0, 0.97, 0.82, 1.0) if hovered else Color(1.0, 0.94, 0.76, 0.99), 5.2)

# Perspective sheet-music folio lying gracefully on the stage floor beside the encore soloist
func _draw_floor_encore_sheet(c: CanvasItem, center: Vector2, hovered: bool) -> void:
	var p := center + Vector2(0.0, -3.0 if hovered else 0.0)
	ConcertUI.draw_soft_ellipse_shadow(c, center + Vector2(3.0, 12.0), 54.0, 12.0, 0.54)
	var pg := PackedVector2Array([
		p + Vector2(-40.0, -14.0),
		p + Vector2(38.0, -18.0),
		p + Vector2(52.0, 12.0),
		p + Vector2(-34.0, 16.0),
	])
	c.draw_colored_polygon(pg, Color(0.97, 0.92, 0.78, 0.96) if hovered else Color(0.92, 0.85, 0.69, 0.92))
	var pg_out := pg.duplicate()
	pg_out.append(pg[0])
	c.draw_polyline(pg_out, Color(0.96, 0.78, 0.34, 0.92) if hovered else Color(0.62, 0.44, 0.20, 0.72), 1.4, true)
	for k in range(4):
		var t := float(k + 1) / 5.0
		var a := pg[0].lerp(pg[3], t) + Vector2(8.0, 0.0)
		var b := pg[1].lerp(pg[2], t) + Vector2(-8.0, 0.0)
		c.draw_line(a, b, Color(0.44, 0.28, 0.12, 0.46), 1.0)

# Pure unboxed printed-program gilded calligraphy inlaid into the stage wood beneath each spotlighted performer
func _draw_stage_floor_cue(c: CanvasItem, pos: Vector2, overline: String, title: String, sub: String, hovered: bool, primary: bool, f_bold: Font, f_reg: Font, _f_disp: Font) -> void:
	var lift := -2.5 if hovered else 0.0
	var p := pos + Vector2(0.0, lift)
	# Silky unboxed warm dark wood vignette right behind the inlaid lettering so small-caps & captions stay razor-sharp
	ConcertUI.draw_smooth_glow(c, p + Vector2(0.0, 4.0), 146.0, 66.0, Color(0.022, 0.009, 0.002, 0.76))
	if hovered:
		ConcertUI.draw_smooth_glow(c, p + Vector2(0.0, 4.0), 124.0, 32.0, Color(1.0, 0.82, 0.32, 0.28))

	ConcertUI.draw_flanked_kicker(c, p.x, p.y - 35.0, overline, 11, 4.6, Color(1.0, 0.92, 0.62, 0.99), 40.0, true)

	var clean_title := title.replace(" ", "")
	var fs := 38 if primary else 36
	var trk := 12.0
	var tw := ConcertUI.tracked_width(f_bold, clean_title, fs, trk)
	var col_main := Color(1.0, 0.98, 0.88, 1.0) if (hovered or primary) else Color(1.0, 0.95, 0.82, 0.99)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(p.x - tw * 0.5 + 2.2, p.y + 4.8), clean_title, fs, Color(0.02, 0.008, 0.0, 0.96), trk)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(p.x - tw * 0.5 + 0.8, p.y + 2.4), clean_title, fs, Color(0.56, 0.32, 0.05, 0.90), trk)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(p.x - tw * 0.5, p.y + 1.4), clean_title, fs, col_main, trk)

	ConcertUI.draw_ornamental_divider(c, p.x, p.y + 18.5, 98.0 if hovered else 90.0, Color(0.98, 0.84, 0.46, 0.96 if hovered else 0.92))

	var sw := ConcertUI.tracked_width(f_reg, sub, 14, 3.6)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(p.x - sw * 0.5 + 1.2, p.y + 43.0), sub, 14, Color(0.02, 0.008, 0.0, 0.96), 3.6)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(p.x - sw * 0.5, p.y + 41.8), sub, 14, Color(1.0, 0.95, 0.82, 0.99), 3.6)

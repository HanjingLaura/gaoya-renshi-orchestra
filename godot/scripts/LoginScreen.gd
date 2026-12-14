extends Control

# Login Screen — Printed Concert Invitation Entrance in the warm wooden concert hall
# (ZERO form boxes, ZERO input underlines, ZERO nickname-field look, ZERO button bars!).
# - Gilded concert-hall masthead 「高雅人士乐团」 beneath the organ pipes
# - Three elegant black-necktie gentleman penguins standing in silky stage light (tap to choose instrument)
# - A refined ivory letterpress Concert Invitation resting gently on the mahogany stage apron:
#   printed salutation (click to type your name directly onto the invitation) & engraved crimson-sepia
#   entrance inscriptions ("受邀登台" · "凭柬再临").

signal login_succeeded()

var _t: float = 0.0
var _is_register: bool = false
var _selected_avatar: String = "flute"
var _avatar_idx: int = 0
var _stage_canvas: Control
var _hover_act: String = ""
var _hover_penguin: int = -1
var _penguin_rects: Array[Rect2] = []

var _le_nick: LineEdit
var _le_pass: LineEdit
var _lbl_error: Label

const CARD_RECT := Rect2(416.0, 528.0, 448.0, 134.0)
const NAME_CENTER := Vector2(640.0, 586.0)
const NAME_HIT := Rect2(456.0, 562.0, 368.0, 46.0)
const REG_HIT := Rect2(458.0, 616.0, 172.0, 38.0)
const LOGIN_HIT := Rect2(650.0, 616.0, 172.0, 38.0)

var _floating_notes := [
	{"x": 208.0, "y": 192.0, "kind": "eighth", "phase": 0.4, "s": 0.22},
	{"x": 558.0, "y": 172.0, "kind": "quarter", "phase": 1.8, "s": 0.20},
	{"x": 782.0, "y": 206.0, "kind": "eighth", "phase": 2.6, "s": 0.19},
]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	_is_register = not GameData.has_any_account()
	_avatar_idx = GameData.AVATAR_CHOICES.find(_selected_avatar)
	if _avatar_idx < 0:
		_avatar_idx = 0

	var bg := TextureRect.new()
	bg.texture = ConcertUI.get_tex("res://assets/bg/hall_stage.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_stage_canvas = Control.new()
	_stage_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_stage_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage_canvas.draw.connect(_on_stage_draw)
	_stage_canvas.gui_input.connect(_on_canvas_input)
	add_child(_stage_canvas)

	_build_invitation_controls()

func _process(delta: float) -> void:
	_t += delta
	_stage_canvas.queue_redraw()

func _trio_indices() -> Array[int]:
	var n := GameData.AVATAR_CHOICES.size()
	var left := (_avatar_idx - 1 + n) % n
	var right := (_avatar_idx + 1) % n
	return [left, _avatar_idx, right]

func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var p: Vector2 = event.position
		var ha := ""
		if REG_HIT.has_point(p):
			ha = "reg"
		elif LOGIN_HIT.has_point(p):
			ha = "login"
		elif NAME_HIT.has_point(p):
			ha = "name"
		var hp := -1
		for i in range(_penguin_rects.size()):
			if _penguin_rects[i].has_point(p):
				hp = i
				break
		if ha != _hover_act or hp != _hover_penguin:
			_hover_act = ha
			_hover_penguin = hp
			_stage_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (ha != "" or hp >= 0) else Control.CURSOR_ARROW
			_stage_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = event.position
		for i in range(_penguin_rects.size()):
			if _penguin_rects[i].has_point(p):
				var trio := _trio_indices()
				_avatar_idx = trio[i]
				_selected_avatar = str(GameData.AVATAR_CHOICES[_avatar_idx])
				AudioSynth.play_ui_chime(true)
				_stage_canvas.queue_redraw()
				return
		if NAME_HIT.has_point(p) and _le_nick != null:
			_le_nick.grab_focus()
			return
		if REG_HIT.has_point(p):
			if _is_register:
				_on_submit()
			else:
				_is_register = true
				AudioSynth.play_ui_chime(true)
				_le_nick.text = ""
				_le_pass.text = ""
				_refresh_hint()
				_stage_canvas.queue_redraw()
			return
		if LOGIN_HIT.has_point(p):
			if _is_register:
				_is_register = false
				AudioSynth.play_ui_chime(true)
				var reg := GameData.get_registered_nicknames()
				if not reg.is_empty() and _le_nick.text.is_empty():
					_le_nick.text = reg[0]
				_le_pass.text = ""
				_refresh_hint()
				_stage_canvas.queue_redraw()
			else:
				_on_submit()
			return

func _on_stage_draw() -> void:
	var c := _stage_canvas
	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var f_disp := ConcertUI.font_display()

	# Editorial printed-concert-program masthead over the organ pipes
	var kicker := "—  GRAND CONCERT HALL  ·  EVENING INVITATION  —"
	var kw := ConcertUI.tracked_width(f_disp, kicker, 12, 2.4)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(640.0 - kw * 0.5 + 1.0, 37.0), kicker, 12, Color(0.04, 0.01, 0.0, 0.85), 2.4)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(640.0 - kw * 0.5, 36.0), kicker, 12, Color(0.98, 0.82, 0.46, 0.90), 2.4)

	ConcertUI.draw_gold_title(c, Vector2(640.0, 94.0), "高雅人士乐团", 54, 13.0, false)
	ConcertUI.draw_ornamental_divider(c, 640.0, 112.0, 256.0, Color(0.94, 0.74, 0.34, 0.92))

	# Silky warm overhead stage spotlight (zero concentric rings!)
	ConcertUI.draw_stage_spotlight(c, Vector2(640.0, 412.0), 460.0, 210.0, 0.28)

	# Gently drifting golden musical notes above the trio
	for fn in _floating_notes:
		var ntex := ConcertUI.get_tex("res://assets/notes/note_%s.png" % fn["kind"])
		if ntex:
			var bob := sin(_t * 2.1 + float(fn["phase"])) * 6.0
			var sz := ntex.get_size() * float(fn["s"])
			var pos := Vector2(float(fn["x"]), float(fn["y"]) + bob)
			ConcertUI.draw_smooth_glow(c, pos + sz * 0.5, sz.y * 0.72, sz.y * 0.72, Color(1.0, 0.82, 0.30, 0.22))
			c.draw_texture_rect(ntex, Rect2(pos, sz), false, Color(0.96, 0.88, 0.76, 1.0))

	# Three elegant black-necktie gentleman penguins: previous, chosen seat, next. Tap to cycle instruments!
	var trio := _trio_indices()
	var layout := [
		{"x": 274.0, "fy": 470.0, "h": 238.0, "p": 0.0},
		{"x": 640.0, "fy": 464.0, "h": 278.0, "p": 1.4},
		{"x": 1006.0, "fy": 470.0, "h": 238.0, "p": 2.5},
	]
	_penguin_rects.clear()
	for i in range(3):
		var inst := str(GameData.AVATAR_CHOICES[trio[i]])
		var tex := ConcertUI.penguin_tex(inst)
		if tex == null:
			_penguin_rects.append(Rect2())
			continue
		var h: float = float(layout[i]["h"])
		var tsz := tex.get_size()
		var w := h * (tsz.x / maxf(1.0, tsz.y))
		var sx := sin(_t * 2.0 + float(layout[i]["p"])) * 3.0
		var by := absf(sin(_t * 2.8 + float(layout[i]["p"]))) * -3.5
		var cx := float(layout[i]["x"]) + sx
		var fy := float(layout[i]["fy"])
		var chosen := (i == 1)
		if chosen:
			ConcertUI.draw_stage_spotlight(c, Vector2(cx, fy - 12.0), 156.0, 44.0, 0.34)
		elif _hover_penguin == i:
			ConcertUI.draw_stage_spotlight(c, Vector2(cx, fy - 12.0), 106.0, 30.0, 0.22)
		ConcertUI.draw_soft_ellipse_shadow(c, Vector2(cx, fy - 4.0), w * 0.42, 13.0, 0.65)
		var rect := Rect2(cx - w * 0.5, fy - h + by, w, h)
		c.draw_texture_rect(tex, rect, false)
		_penguin_rects.append(rect)

		if chosen:
			var iname: String = "‹  %s  ›" % str(GameData.INSTRUMENT_NAMES.get(inst, inst))
			var nw := ConcertUI.tracked_width(f_bold, iname, 18, 2.0)
			ConcertUI.draw_tracked_string(c, f_bold, Vector2(cx - nw * 0.5 + 1.5, fy + 25.0), iname, 18, Color(0.03, 0.01, 0.0, 0.92), 2.0)
			ConcertUI.draw_tracked_string(c, f_bold, Vector2(cx - nw * 0.5, fy + 23.5), iname, 18, Color(1.0, 0.95, 0.74, 0.96), 2.0)

	_draw_printed_concert_invitation(c, f_bold, f_reg, f_disp)

# Printed Viennese letterpress concert invitation resting gracefully on the lower mahogany apron.
# ZERO form box, ZERO input underline, ZERO nickname-field look, ZERO button bars or wax-seal buttons!
func _draw_printed_concert_invitation(c: CanvasItem, f_bold: Font, _f_reg: Font, f_disp: Font) -> void:
	var r := CARD_RECT
	var cx := r.get_center().x
	var is_focused := (_le_nick != null and _le_nick.has_focus()) or (_hover_act == "name")

	# Helper to build an antique beveled/chamfered invitation card polygon (never a plain rectangular UI box!)
	var ch := 11.0
	var card_poly := PackedVector2Array([
		Vector2(r.position.x + ch, r.position.y),
		Vector2(r.end.x - ch, r.position.y),
		Vector2(r.end.x, r.position.y + ch),
		Vector2(r.end.x, r.end.y - ch),
		Vector2(r.end.x - ch, r.end.y),
		Vector2(r.position.x + ch, r.end.y),
		Vector2(r.position.x, r.end.y - ch),
		Vector2(r.position.x, r.position.y + ch),
	])
	var sh_poly := PackedVector2Array()
	for pt in card_poly:
		sh_poly.append(pt + Vector2(5.0, 8.0))

	# Soft warm stage shadow & gilded candlelight cushion under the invitation card
	ConcertUI.draw_soft_ellipse_shadow(c, Vector2(cx, r.end.y + 8.0), r.size.x * 0.54, 18.0, 0.72)
	c.draw_colored_polygon(sh_poly, Color(0.02, 0.008, 0.002, 0.54))
	if is_focused:
		ConcertUI.draw_smooth_glow(c, r.get_center(), r.size.x * 0.62, r.size.y * 0.78, Color(1.0, 0.82, 0.34, 0.16))

	# Heavy ivory rag-paper concert invitation stock with warm letterpress paper gradient
	c.draw_colored_polygon(card_poly, Color(0.968, 0.928, 0.826, 1.0))
	var inner_r := r.grow(-6.5)
	var ich := 8.0
	var inner_poly := PackedVector2Array([
		Vector2(inner_r.position.x + ich, inner_r.position.y),
		Vector2(inner_r.end.x - ich, inner_r.position.y),
		Vector2(inner_r.end.x, inner_r.position.y + ich),
		Vector2(inner_r.end.x, inner_r.end.y - ich),
		Vector2(inner_r.end.x - ich, inner_r.end.y),
		Vector2(inner_r.position.x + ich, inner_r.end.y),
		Vector2(inner_r.position.x, inner_r.end.y - ich),
		Vector2(inner_r.position.x, inner_r.position.y + ich),
	])
	c.draw_colored_polygon(inner_poly, Color(0.980, 0.946, 0.860, 0.96))

	# Crisp double engraved gilt-sepia invitation border + classical corner fleurons
	var card_loop := card_poly.duplicate()
	card_loop.append(card_poly[0])
	c.draw_polyline(card_loop, Color(0.76, 0.56, 0.24, 0.94), 1.9, true)
	var inner_loop := inner_poly.duplicate()
	inner_loop.append(inner_poly[0])
	c.draw_polyline(inner_loop, Color(0.68, 0.48, 0.20, 0.68), 1.1, true)
	for corner_pt in [
		Vector2(r.position.x + 11.0, r.position.y + 11.0),
		Vector2(r.end.x - 11.0, r.position.y + 11.0),
		Vector2(r.position.x + 11.0, r.end.y - 11.0),
		Vector2(r.end.x - 11.0, r.end.y - 11.0),
	]:
		c.draw_circle(corner_pt, 2.0, Color(0.76, 0.54, 0.20, 0.86))

	# Crisp engraved gilt header margin: CONCERT INVITATION  ✦  FIRST SEASON
	var crest_y := r.position.y + 24.5
	var over_l := "CONCERT INVITATION"
	var over_r := "FIRST SEASON"
	var olw := ConcertUI.tracked_width(f_disp, over_l, 9, 1.9)
	var col_ov := Color(0.50, 0.28, 0.10, 0.92)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(cx - 22.0 - olw, crest_y), over_l, 9, col_ov, 1.9)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(cx + 22.0, crest_y), over_r, 9, col_ov, 1.9)
	# Razor-sharp engraved gold rosette diamond crest (never fuzzy!)
	var cr_c := Vector2(cx, crest_y - 3.5)
	c.draw_colored_polygon(PackedVector2Array([
		cr_c + Vector2(0.0, -5.2), cr_c + Vector2(5.2, 0.0),
		cr_c + Vector2(0.0, 5.2), cr_c + Vector2(-5.2, 0.0),
	]), Color(0.76, 0.52, 0.16, 0.95))
	c.draw_circle(cr_c, 1.8, Color(0.98, 0.94, 0.84, 1.0))
	c.draw_circle(cr_c + Vector2(-10.5, 0.0), 1.4, Color(0.68, 0.46, 0.18, 0.82))
	c.draw_circle(cr_c + Vector2(10.5, 0.0), 1.4, Color(0.68, 0.46, 0.18, 0.82))

	# Tiny flanking ornamental diamond pips in the generous margins beside the invitation salutation (NO underline, NO box!)
	for sx in [-156.0, 156.0]:
		var dp := Vector2(cx + sx, NAME_CENTER.y)
		c.draw_colored_polygon(PackedVector2Array([
			dp + Vector2(0.0, -3.5), dp + Vector2(3.5, 0.0),
			dp + Vector2(0.0, 3.5), dp + Vector2(-3.5, 0.0),
		]), Color(0.74, 0.52, 0.18, 0.78))

	# Tiny centered typographic fleuron separating salutation from printed entrance links (NOT a form rule!)
	var fl_y := r.position.y + 88.0
	c.draw_line(Vector2(cx - 48.0, fl_y), Vector2(cx - 12.0, fl_y), Color(0.72, 0.52, 0.22, 0.46), 1.0)
	c.draw_line(Vector2(cx + 12.0, fl_y), Vector2(cx + 48.0, fl_y), Color(0.72, 0.52, 0.22, 0.46), 1.0)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(cx, fl_y - 3.6), Vector2(cx + 5.0, fl_y),
		Vector2(cx, fl_y + 3.6), Vector2(cx - 5.0, fl_y),
	]), Color(0.76, 0.54, 0.20, 0.88))

	# Engraved concert-invitation entrance cues in letterpress crimson & sepia ink (ZERO button chrome!)
	var reg_active := _is_register or (_hover_act == "reg")
	var log_active := (not _is_register) or (_hover_act == "login")
	var reg_center := REG_HIT.get_center()
	var log_center := LOGIN_HIT.get_center()
	var cue_y := r.position.y + 114.0

	var reg_txt := "受 邀 登 台"
	var log_txt := "凭 柬 再 临"
	var rw := ConcertUI.tracked_width(f_bold, reg_txt, 17, 2.8)
	var lw := ConcertUI.tracked_width(f_bold, log_txt, 17, 2.8)
	var reg_col := Color(0.62, 0.13, 0.10, 1.0) if reg_active else Color(0.36, 0.20, 0.09, 0.88)
	var log_col := Color(0.62, 0.13, 0.10, 1.0) if log_active else Color(0.36, 0.20, 0.09, 0.88)
	if _hover_act == "reg":
		reg_col = Color(0.74, 0.15, 0.10, 1.0)
	if _hover_act == "login":
		log_col = Color(0.74, 0.15, 0.10, 1.0)

	ConcertUI.draw_tracked_string(c, f_bold, Vector2(reg_center.x - rw * 0.5, cue_y), reg_txt, 17, reg_col, 2.8)
	c.draw_circle(Vector2(cx, cue_y - 5.5), 2.2, Color(0.64, 0.44, 0.18, 0.84))
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(log_center.x - lw * 0.5, cue_y), log_txt, 17, log_col, 2.8)

	# Show transient error ONLY when a submission fails (zero resting instruction text!)
	var err: String = _lbl_error.text if _lbl_error else ""
	if not err.is_empty():
		var htw := ConcertUI.tracked_width(f_bold, err, 15, 0.8)
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(cx - htw * 0.5 + 1.5, 690.0), err, 15, Color(0.02, 0.008, 0.0, 0.95), 0.8)
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(cx - htw * 0.5, 688.5), err, 15, Color(1.0, 0.78, 0.60, 1.0), 0.8)

func _build_invitation_controls() -> void:
	# Completely transparent LineEdit printed directly onto the ivory concert invitation (NO box, NO underline, NO nickname-field placeholder!)
	_le_nick = LineEdit.new()
	_le_nick.placeholder_text = "诚 邀 阁 下 莅 临"
	_le_nick.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_le_nick.position = Vector2(NAME_CENTER.x - 150.0, NAME_CENTER.y - 21.0)
	_le_nick.size = Vector2(300.0, 42.0)
	_le_nick.add_theme_font_override("font", ConcertUI.font_bold())
	_le_nick.add_theme_font_size_override("font_size", 27)
	_le_nick.add_theme_color_override("font_color", Color(0.14, 0.07, 0.025, 1.0))
	_le_nick.add_theme_color_override("font_placeholder_color", Color(0.20, 0.10, 0.04, 0.96))
	_le_nick.add_theme_color_override("caret_color", Color(0.62, 0.14, 0.10, 1.0))
	var empty_sb := StyleBoxEmpty.new()
	_le_nick.add_theme_stylebox_override("normal", empty_sb)
	_le_nick.add_theme_stylebox_override("focus", empty_sb)
	var reg_nicks := GameData.get_registered_nicknames()
	if not _is_register:
		if not GameData.current_user.is_empty():
			_le_nick.text = GameData.current_user
		elif not reg_nicks.is_empty():
			_le_nick.text = reg_nicks[0]
	_le_nick.text_submitted.connect(func(_s): _on_submit())
	add_child(_le_nick)

	# Optional hidden passphrase input kept for accounts with passwords (invisible, zero form chrome!)
	_le_pass = LineEdit.new()
	_le_pass.placeholder_text = ""
	_le_pass.secret = true
	_le_pass.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_le_pass.position = Vector2(LOGIN_HIT.position.x + 20.0, LOGIN_HIT.position.y + 8.0)
	_le_pass.size = Vector2(40.0, 24.0)
	_le_pass.max_length = 8
	_le_pass.visible = false
	_le_pass.add_theme_stylebox_override("normal", empty_sb)
	_le_pass.add_theme_stylebox_override("focus", empty_sb)
	_le_pass.text_submitted.connect(func(_s): _on_submit())
	add_child(_le_pass)

	_lbl_error = Label.new()
	_lbl_error.visible = false
	_lbl_error.text = ""
	add_child(_lbl_error)
	_refresh_hint()

func _refresh_hint() -> void:
	var reg := GameData.get_registered_nicknames()
	if _is_register:
		_lbl_error.text = ""
	elif reg.is_empty():
		_lbl_error.text = "厅内尚无登记乐手 · 请先题名赴约"
	else:
		_lbl_error.text = ""

func _on_submit() -> void:
	var res: Dictionary
	if _is_register:
		res = GameData.register_account(_le_nick.text, _le_pass.text, _selected_avatar)
	else:
		res = GameData.login_account(_le_nick.text, _le_pass.text)
	if bool(res.get("ok", false)):
		AudioSynth.play_coin_chime()
		login_succeeded.emit()
	else:
		AudioSynth.play_miss_thud()
		_lbl_error.text = str(res.get("error", "操作失败"))
		_stage_canvas.queue_redraw()

extends Control

# Backstage Lounge & Real Musicians' Salon (后台休息室)
# - Warm, richly furnished, occupied Viennese concert-hall green room:
#     * When no real friends have been added yet: ZERO empty "虚位以待" frames and ZERO fake friend portraits!
#       Uses the richly painted backstage_lounge_furnished.jpg featuring a framed classical symphony score,
#       gilded concert-hall chandelier oil painting, Viennese regulator clock over a score shelf & lit brass
#       candelabra, mahogany console credenza with crimson gold-fringed velvet runner, open leather Guestbook
#       with inkwell & quill, glowing amber banker's lamp, metronome, steaming porcelain tea service, crystal
#       vase of roses, potted parlor palm, Persian carpet, and tufted leather Chesterfield armchair.
#     * When real local friends exist: hangs ONLY their real framed portraits under the three gallery lights
#       (each showing the real account's dressed penguin & nickname, clickable to inspect repertoire & attire).
# - Clicking the open leather Guestbook (乐手芳名册) invites real registered local accounts by nickname.

signal back_requested()

const WALL_SLOTS := 6

var _t: float = 0.0
var _hover_idx: int = -1
var _hover_back: bool = false
var _hover_guestbook: bool = false
var _open_friend_idx: int = -1
var _invite_open: bool = false
var _photo_rects: Array[Rect2] = []
var _friend_cards: Array[Dictionary] = []
var _bg: TextureRect
var _canvas: Control

var _le_nick: LineEdit
var _lbl_msg: Label
var _back_rect := Rect2(24, 206, 118, 134)
var _guestbook_rect := Rect2(536, 496, 208, 92)
var _dossier_close_rect := Rect2(812, 134, 42, 42)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()

	_bg = TextureRect.new()
	_bg.texture = ConcertUI.get_tex("res://assets/bg/backstage_lounge_furnished.jpg")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_draw)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

	_le_nick = LineEdit.new()
	_le_nick.placeholder_text = "题写同机乐手昵称"
	_le_nick.visible = false
	_le_nick.position = Vector2(556.0, 488.0)
	_le_nick.size = Vector2(168.0, 30.0)
	ConcertUI.style_parchment_line_edit(_le_nick, 14)
	_le_nick.text_submitted.connect(func(_s): _on_add_friend())
	add_child(_le_nick)

	_lbl_msg = Label.new()
	_lbl_msg.visible = false
	_lbl_msg.text = ""
	add_child(_lbl_msg)

	_refresh_friends()

func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()

# Compute hanging frame rects ONLY for actual real registered friends (zero empty placeholder frames!)
func _layout_friend_frames() -> void:
	_photo_rects.clear()
	var count := mini(_friend_cards.size(), WALL_SLOTS)
	if count <= 0:
		return
	var fw := 172.0
	var fh := 152.0
	if count <= 3:
		var xs: Array[float] = []
		if count == 1:
			xs = [640.0]
		elif count == 2:
			xs = [492.0, 788.0]
		else:
			xs = [346.0, 640.0, 934.0]
		for bx in xs:
			_photo_rects.append(Rect2(bx - fw * 0.5, 212.0, fw, fh))
	else:
		var bay_xs := [346.0, 640.0, 934.0]
		var row_ys := [142.0, 308.0]
		var idx := 0
		for ry in row_ys:
			for bx in bay_xs:
				if idx < count:
					_photo_rects.append(Rect2(bx - fw * 0.5, ry, fw, fh))
					idx += 1

func _close_invite() -> void:
	_invite_open = false
	_le_nick.visible = false
	_le_nick.text = ""
	_le_nick.release_focus()

func _open_invite() -> void:
	_invite_open = true
	_le_nick.position = Vector2(556.0, 488.0)
	_le_nick.size = Vector2(168.0, 30.0)
	_le_nick.visible = true
	_le_nick.grab_focus()
	_lbl_msg.text = ""
	_canvas.queue_redraw()

func _on_add_friend() -> void:
	var res := GameData.add_friend_by_nickname(_le_nick.text)
	_lbl_msg.text = str(res.get("msg", ""))
	if bool(res.get("ok", false)):
		_close_invite()
		AudioSynth.play_coin_chime()
		_refresh_friends()
	else:
		AudioSynth.play_miss_thud()
	_canvas.queue_redraw()

func _refresh_friends() -> void:
	_friend_cards = GameData.get_friend_cards()
	_layout_friend_frames()
	if _bg:
		if _friend_cards.is_empty():
			_bg.texture = ConcertUI.get_tex("res://assets/bg/backstage_lounge_furnished.jpg")
		else:
			_bg.texture = ConcertUI.get_tex("res://assets/bg/backstage_lounge.jpg")
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _open_friend_idx >= 0:
			_open_friend_idx = -1
			_canvas.queue_redraw()
		elif _invite_open:
			_close_invite()
			_canvas.queue_redraw()
		else:
			AudioSynth.play_ui_chime(false)
			back_requested.emit()
		get_viewport().set_input_as_handled()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var p: Vector2 = event.position
		if _open_friend_idx >= 0:
			_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			return
		var hb := _back_rect.has_point(p)
		var hg := (not hb) and _guestbook_rect.has_point(p)
		var hi := -1
		if not hb and not hg:
			for i in range(_photo_rects.size()):
				if _photo_rects[i].has_point(p):
					hi = i
					break
		if hi != _hover_idx or hb != _hover_back or hg != _hover_guestbook:
			_hover_idx = hi
			_hover_back = hb
			_hover_guestbook = hg
			_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (hb or hg or hi >= 0) else Control.CURSOR_ARROW
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = event.position
		if _open_friend_idx >= 0:
			var card := Rect2(390, 124, 500, 464)
			if _dossier_close_rect.has_point(p) or not card.has_point(p):
				_open_friend_idx = -1
				AudioSynth.play_ui_chime(false)
				_canvas.queue_redraw()
			return
		if _back_rect.has_point(p):
			AudioSynth.play_ui_chime(false)
			back_requested.emit()
			return
		if _guestbook_rect.has_point(p):
			_open_invite()
			AudioSynth.play_ui_chime(true)
			return
		for i in range(_photo_rects.size()):
			if _photo_rects[i].has_point(p) and i < _friend_cards.size():
				_close_invite()
				_open_friend_idx = i
				AudioSynth.play_ui_chime(true)
				_canvas.queue_redraw()
				return
		if _invite_open:
			_close_invite()
			_canvas.queue_redraw()

func _on_draw() -> void:
	var c := _canvas
	var f_bold := ConcertUI.font_bold()
	var f_disp := ConcertUI.font_display()
	var pulse := 0.94 + 0.06 * sin(_t * 2.8)

	# ---- 1. Warm Living Candlelight & Ambient Salon Illumination ----
	for bx in [346.0, 640.0, 934.0]:
		ConcertUI.draw_smooth_glow(c, Vector2(bx, 146.0), 152.0, 82.0, Color(1.0, 0.84, 0.42, 0.14 * pulse))
	ConcertUI.draw_smooth_glow(c, Vector2(1182.0, 384.0), 164.0, 146.0, Color(1.0, 0.80, 0.36, 0.16 * pulse))

	# ---- 2. Printed-Concert-Program Salon Header (cleanly nestled in the upper walnut frieze above the gallery lamps) ----
	var top_vig := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1280.0, 0.0),
		Vector2(1280.0, 96.0), Vector2(0.0, 96.0),
	])
	c.draw_polygon(top_vig, PackedColorArray([
		Color(0.04, 0.018, 0.008, 0.62), Color(0.04, 0.018, 0.008, 0.62),
		Color(0.04, 0.018, 0.008, 0.0), Color(0.04, 0.018, 0.008, 0.0),
	]))
	var kicker := "—  BACKSTAGE LOUNGE  ·  MUSICIANS' SALON  —"
	var kw := ConcertUI.tracked_width(f_disp, kicker, 11, 2.4)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(640.0 - kw * 0.5 + 1.0, 26.0), kicker, 11, Color(0.03, 0.01, 0.0, 0.90), 2.4)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(640.0 - kw * 0.5, 25.0), kicker, 11, Color(0.98, 0.82, 0.46, 0.94), 2.4)

	var main_title := "后台休息室 · 乐手墙" if not _friend_cards.is_empty() else "后 台 休 息 室"
	ConcertUI.draw_gold_title(c, Vector2(640.0, 64.0), main_title, 40, 4.8, false)
	ConcertUI.draw_ornamental_divider(c, 640.0, 81.0, 264.0, Color(0.96, 0.78, 0.36, 0.94))

	# Left door hanging exit plaque
	ConcertUI.draw_hanging_plaque(c, Rect2(28.0, 218.0, 108.0, 118.0), "回大厅", "舞台出口", _hover_back, "STAGE")

	# ---- 3. Occupied Salon Furnishings (No Friends) OR Real Friend Portraits Wall ----
	if _friend_cards.is_empty():
		# Living candlelit ambience over the richly painted backstage_lounge_furnished.jpg:
		# Banker's lamp warm halo, brass candelabra flicker, and gentle rising porcelain tea steam!
		ConcertUI.draw_smooth_glow(c, Vector2(442.0, 444.0), 92.0 * pulse, 64.0 * pulse, Color(1.0, 0.78, 0.28, 0.22))
		ConcertUI.draw_smooth_glow(c, Vector2(980.0, 336.0), 62.0 * pulse, 48.0 * pulse, Color(1.0, 0.82, 0.34, 0.20))
		_draw_living_tea_steam(c, Vector2(776.0, 472.0))
		_draw_living_tea_steam(c, Vector2(742.0, 498.0))
		# Gold-embroidered Guestbook inscription directly on the crimson velvet table runner under the open Guestbook
		_draw_guestbook_velvet_embroidery(c, f_bold, f_disp)
	else:
		# Hang ONLY the real registered friends' framed portraits (never line up empty frames!)
		for i in range(_photo_rects.size()):
			_draw_friend_portrait_frame(c, i, _photo_rects[i], f_bold)
		# Minimal carved guestbook console below the portrait wall so player can invite more real friends
		_draw_portrait_wall_guestbook_ledge(c, f_bold, f_disp)

	# ---- 4. Open Guestbook Invitation Slip (when user clicks Guestbook to invite a real local account) ----
	if _invite_open:
		var box := Rect2(538.0, 456.0, 204.0, 74.0)
		c.draw_rect(Rect2(box.position + Vector2(3.0, 5.0), box.size), Color(0.02, 0.008, 0.0, 0.56))
		ConcertUI.draw_parchment_sheet(c, box, false)
		c.draw_rect(box, Color(0.80, 0.60, 0.24, 0.96), false, 2.0)
		var it := "芳名册 · 题邀同机乐手"
		var itw := f_bold.get_string_size(it, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		c.draw_string(f_bold, Vector2(box.get_center().x - itw * 0.5, box.position.y + 21.0), it, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.28, 0.14, 0.05))

	var msg: String = _lbl_msg.text if _lbl_msg else ""
	if not msg.is_empty():
		var mw := f_bold.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		ConcertUI.draw_smooth_glow(c, Vector2(640.0, 696.0), mw * 0.65 + 40.0, 20.0, Color(0.03, 0.01, 0.0, 0.72))
		c.draw_string(f_bold, Vector2(640.0 - mw * 0.5, 700.0), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.92, 0.68, 0.98))

	if _open_friend_idx >= 0 and _open_friend_idx < _friend_cards.size():
		_draw_friend_dossier(c, _friend_cards[_open_friend_idx])

# Delicate drifting wisps of warm steam above the backstage porcelain tea service
func _draw_living_tea_steam(c: CanvasItem, origin: Vector2) -> void:
	for w in range(2):
		var spts := PackedVector2Array()
		var ox := -4.0 + float(w) * 9.0
		for k in range(10):
			var frac := float(k) / 9.0
			var sx := origin.x + ox + sin(frac * TAU * 1.1 + _t * 1.7 + float(w) * 1.4) * 4.2
			var sy := origin.y - frac * 28.0
			spts.append(Vector2(sx, sy))
		c.draw_polyline(spts, Color(1.0, 0.95, 0.84, 0.24), 2.0, true)

# Subtle gold-thread embroidered calligraphy resting naturally on the painted crimson velvet table runner
# beneath the open leather Guestbook (clickable to invite real registered local accounts!)
func _draw_guestbook_velvet_embroidery(c: CanvasItem, f_bold: Font, f_disp: Font) -> void:
	var hovered := _hover_guestbook or _invite_open
	if hovered:
		ConcertUI.draw_smooth_glow(c, Vector2(640.0, 522.0), 112.0, 44.0, Color(1.0, 0.84, 0.36, 0.28))

	var ov := "—  GUESTBOOK  —"
	var ow := ConcertUI.tracked_width(f_disp, ov, 9, 2.2)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(640.0 - ow * 0.5 + 1.0, 553.0), ov, 9, Color(0.04, 0.01, 0.0, 0.88), 2.2)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(640.0 - ow * 0.5, 552.0), ov, 9, Color(0.96, 0.80, 0.42, 0.90), 2.2)

	var txt := "轻 点 题 邀 同 机 乐 手" if hovered else "乐 手 芳 名 册"
	var fs := 15 if hovered else 17
	var trk := 1.8 if hovered else 3.4
	var tw := ConcertUI.tracked_width(f_bold, txt, fs, trk)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(640.0 - tw * 0.5 + 1.2, 575.5), txt, fs, Color(0.04, 0.01, 0.0, 0.94), trk)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(640.0 - tw * 0.5, 574.0), txt, fs, Color(1.0, 0.96, 0.76, 1.0) if hovered else Color(0.99, 0.90, 0.62, 0.98), trk)

# Compact mahogany guestbook table shown below the real-friend portrait wall when friends > 0
func _draw_portrait_wall_guestbook_ledge(c: CanvasItem, f_bold: Font, f_disp: Font) -> void:
	var hovered := _hover_guestbook or _invite_open
	var ledge := Rect2(440.0, 524.0, 400.0, 148.0)
	ConcertUI.draw_soft_ellipse_shadow(c, Vector2(640.0, 678.0), 230.0, 18.0, 0.70)
	c.draw_rect(ledge, Color(0.20, 0.10, 0.045, 0.98))
	c.draw_rect(ledge, Color(0.78, 0.58, 0.24, 0.88), false, 2.0)
	c.draw_rect(Rect2(534.0, 532.0, 212.0, 74.0), Color(0.42, 0.08, 0.08, 0.98))
	c.draw_rect(Rect2(534.0, 532.0, 212.0, 74.0), Color(0.90, 0.72, 0.30, 0.88), false, 1.6)
	_draw_guestbook_velvet_embroidery(c, f_bold, f_disp)
	if hovered:
		ConcertUI.draw_smooth_glow(c, Vector2(640.0, 560.0), 108.0, 36.0, Color(1.0, 0.84, 0.36, 0.20))

# ---- REAL FRIEND PORTRAIT FRAME (only drawn for actual registered local accounts!) ----
func _draw_friend_portrait_frame(c: CanvasItem, idx: int, base_r: Rect2, f_bold: Font) -> void:
	var r := base_r
	var hovered := (_hover_idx == idx) and (_open_friend_idx < 0)
	if hovered:
		r.position.y -= 4.0

	c.draw_rect(Rect2(r.position + Vector2(5.0, 8.0), r.size), Color(0.02, 0.008, 0.002, 0.56))
	if hovered:
		ConcertUI.draw_smooth_glow(c, r.get_center(), r.size.x * 0.75, r.size.y * 0.72, Color(1.0, 0.84, 0.36, 0.24))

	c.draw_rect(r, Color(0.26, 0.15, 0.06, 1.0))
	c.draw_rect(r, Color(0.98, 0.82, 0.38, 1.0) if hovered else Color(0.84, 0.64, 0.26, 0.96), false, 3.2)
	c.draw_rect(r.grow(-4.0), Color(0.56, 0.38, 0.14, 0.85), false, 1.2)
	for corner in [
		r.position + Vector2(4.0, 4.0),
		Vector2(r.end.x - 4.0, r.position.y + 4.0),
		Vector2(r.position.x + 4.0, r.end.y - 4.0),
		r.end - Vector2(4.0, 4.0),
	]:
		c.draw_circle(corner, 2.4, Color(0.96, 0.80, 0.38, 0.94))

	var mat := r.grow(-9.0)
	c.draw_rect(mat, Color(0.95, 0.89, 0.75, 1.0))
	c.draw_rect(mat, Color(0.74, 0.58, 0.28, 0.68), false, 1.2)

	var photo_box := Rect2(mat.position.x + 8.0, mat.position.y + 7.0, mat.size.x - 16.0, mat.size.y - 34.0)
	c.draw_rect(photo_box, Color(0.18, 0.11, 0.06, 1.0))
	ConcertUI.draw_smooth_glow(c, photo_box.get_center() + Vector2(0.0, -6.0), photo_box.size.x * 0.56, photo_box.size.y * 0.54, Color(0.96, 0.76, 0.38, 0.24))
	c.draw_rect(photo_box, Color(0.76, 0.56, 0.24, 0.72), false, 1.2)

	var fr: Dictionary = _friend_cards[idx]
	var av_inst: String = str(fr.get("avatar", "flute"))
	var ptex := ConcertUI.penguin_tex_for_costumes(av_inst, fr.get("costumes", []))
	if ptex:
		var ph := photo_box.size.y - 6.0
		var pw := ph * (ptex.get_size().x / maxf(1.0, ptex.get_size().y))
		if pw > photo_box.size.x - 8.0:
			pw = photo_box.size.x - 8.0
			ph = pw * (ptex.get_size().y / maxf(1.0, ptex.get_size().x))
		var prect := Rect2(photo_box.get_center().x - pw * 0.5, photo_box.end.y - ph - 2.0, pw, ph)
		ConcertUI.draw_dressed_penguin(c, prect, av_inst, fr.get("costumes", []))

	var nick: String = str(fr.get("nickname", ""))
	var nw := f_bold.get_string_size(nick, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	c.draw_string(f_bold, Vector2(r.get_center().x - nw * 0.5, mat.end.y - 7.0), nick, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.18, 0.09, 0.03))

func _draw_friend_dossier(c: CanvasItem, fr: Dictionary) -> void:
	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var f_disp := ConcertUI.font_display()

	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.02, 0.01, 0.68))

	var card := Rect2(390.0, 124.0, 500.0, 464.0)
	c.draw_rect(card, Color(0.22, 0.13, 0.06, 0.98))
	c.draw_rect(card, Color(0.88, 0.68, 0.30, 0.98), false, 3.0)
	var paper := card.grow(-14.0)
	ConcertUI.draw_parchment_sheet(c, paper, true)

	c.draw_rect(_dossier_close_rect, Color(0.24, 0.14, 0.07, 0.94))
	c.draw_rect(_dossier_close_rect, Color(0.84, 0.64, 0.28, 0.95), false, 1.8)
	c.draw_string(f_bold, Vector2(_dossier_close_rect.position.x + 13.0, _dossier_close_rect.position.y + 29.0), "×", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.99, 0.92, 0.76))

	var pbox := Rect2(paper.position.x + 22.0, paper.position.y + 24.0, 152.0, 198.0)
	c.draw_rect(pbox, Color(0.16, 0.10, 0.06, 1.0))
	c.draw_rect(pbox, Color(0.72, 0.54, 0.24, 0.9), false, 2.0)
	var av_inst: String = str(fr.get("avatar", "flute"))
	var worn: Array = fr.get("costumes", [])
	var ptex := ConcertUI.penguin_tex_for_costumes(av_inst, worn)
	if ptex:
		var ph := 180.0
		var pw := ph * (ptex.get_size().x / maxf(1.0, ptex.get_size().y))
		if pw > 136.0:
			pw = 136.0
			ph = pw * (ptex.get_size().y / maxf(1.0, ptex.get_size().x))
		var prect := Rect2(pbox.get_center().x - pw * 0.5, pbox.end.y - ph - 6.0, pw, ph)
		ConcertUI.draw_dressed_penguin(c, prect, av_inst, worn)

	var rx := pbox.end.x + 22.0
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(rx, paper.position.y + 34.0), "MUSICIAN DOSSIER", 9, Color(0.52, 0.30, 0.10, 0.85), 1.8)
	c.draw_string(f_bold, Vector2(rx, paper.position.y + 64.0), str(fr.get("nickname", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.14, 0.07, 0.03))
	var inst_s := "常用声部：%s" % GameData.INSTRUMENT_NAMES.get(av_inst, av_inst)
	c.draw_string(f_reg, Vector2(rx, paper.position.y + 98.0), inst_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.36, 0.22, 0.10))
	var star_s := "累计星级：★ %d" % int(fr.get("stars", 0))
	c.draw_string(f_bold, Vector2(rx, paper.position.y + 130.0), star_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.64, 0.40, 0.06))
	var parts_s := "已通过声部：%d 场" % int(fr.get("cleared_parts", 0))
	c.draw_string(f_reg, Vector2(rx, paper.position.y + 162.0), parts_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.34, 0.22, 0.12))

	var div_y := pbox.end.y + 18.0
	ConcertUI.draw_ornamental_divider(c, paper.get_center().x, div_y, paper.size.x * 0.42, Color(0.66, 0.46, 0.20, 0.68))

	c.draw_string(f_bold, Vector2(paper.position.x + 24, div_y + 32.0), "已完奏曲目（共 %d / %d 首）" % [(fr.get("finished", []) as Array).size(), GameData.LEVELS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.20, 0.11, 0.04))
	var fin: Array = fr.get("finished", [])
	var fin_txt := "尚未完成整首曲目的全部声部" if fin.is_empty() else " · ".join(fin)
	c.draw_multiline_string(f_reg, Vector2(paper.position.x + 24, div_y + 58.0), fin_txt, HORIZONTAL_ALIGNMENT_LEFT, 424.0, 16, 3, Color(0.34, 0.22, 0.11))

	c.draw_string(f_bold, Vector2(paper.position.x + 24, div_y + 124.0), "当前穿戴行头", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.20, 0.11, 0.04))
	var worn_names: Array[String] = []
	for cid in worn:
		for cdef in GameData.COSTUMES:
			if cdef["id"] == cid:
				worn_names.append(str(cdef["name"]))
	var worn_txt := "经典黑礼帽与领带" if worn_names.is_empty() else "、".join(worn_names)
	c.draw_string(f_reg, Vector2(paper.position.x + 24, div_y + 154.0), worn_txt, HORIZONTAL_ALIGNMENT_LEFT, 424.0, 17, Color(0.34, 0.22, 0.11))

extends Control

# Costumes Atelier Screen (行头) — NO game title, NO row of price/action labels under items,
# NO bottom button row, NO floating top-right HUD boxes!
# - Left auditorium pillar: hanging wooden wing sign "回大厅" (returns to Start)
# - Left-center: round mahogany spotlight fitting pedestal with player's penguin LIVE wearing equipped costumes
# - Right side: carved walnut backstage dressing armoire with tiered velvet alcoves (2 upper, 3 lower)
#   * Each costume rests directly on a plush burgundy velvet cushion / brass hook
#   * Unowned items carry a tiny angled ivory string hang-tag; worn items carry a crimson-gold wax seal!
#   * Integrated top vanity mirror shows the live dressed avatar medallion + brass coin-purse clasp
#   * Integrated wooden fitting slip drawer at bottom of armoire displays selected item + single wax-seal action!

signal back_requested()

var _t: float = 0.0
var _selected_idx: int = 0
var _hover_item: int = -1
var _hover_act: String = ""
var _feedback_msg: String = ""
var _feedback_timer: float = 0.0
var _canvas: Control

# Tiered armoire display positions: Upper alcove (bow_tie, scarf) + Lower alcove (monocle, baton, hat)
const ITEM_POS := [
	Vector2(806.0, 228.0),  # 0: bow_tie
	Vector2(1038.0, 228.0), # 1: scarf
	Vector2(764.0, 412.0),  # 2: monocle
	Vector2(924.0, 412.0),  # 3: baton
	Vector2(1086.0, 412.0), # 4: hat
]

var _item_rects: Array[Rect2] = []
var _back_rect := Rect2(26, 206, 118, 134)   # Left hanging wing sign
var _seal_rect := Rect2(1018, 536, 162, 86)  # Printed vermilion-ink atelier seal / tag on the fitting slip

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

	_item_rects.clear()
	for pos in ITEM_POS:
		_item_rects.append(Rect2(pos.x - 68.0, pos.y - 68.0, 136.0, 138.0))

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_draw)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

func _process(delta: float) -> void:
	_t += delta
	if _feedback_timer > 0.0:
		_feedback_timer = maxf(0.0, _feedback_timer - delta)
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		AudioSynth.play_ui_chime(false)
		back_requested.emit()
		get_viewport().set_input_as_handled()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var p: Vector2 = event.position
		var ha := ""
		if _back_rect.has_point(p):
			ha = "back"
		elif _seal_rect.has_point(p):
			ha = "action"
		var hi := -1
		if ha.is_empty():
			for i in range(_item_rects.size()):
				if _item_rects[i].has_point(p):
					hi = i
					break
		if hi != _hover_item or ha != _hover_act:
			_hover_item = hi
			_hover_act = ha
			_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (hi >= 0 or not ha.is_empty()) else Control.CURSOR_ARROW
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = event.position
		if _back_rect.has_point(p):
			AudioSynth.play_ui_chime(false)
			back_requested.emit()
			return
		if _seal_rect.has_point(p):
			_trigger_selected_costume()
			return
		for i in range(_item_rects.size()):
			if _item_rects[i].has_point(p):
				if _selected_idx == i:
					_trigger_selected_costume()
				else:
					_selected_idx = i
					AudioSynth.play_ui_chime(true)
				_canvas.queue_redraw()
				return

func select_costume_by_id(cid: String) -> void:
	for i in range(GameData.COSTUMES.size()):
		if str(GameData.COSTUMES[i]["id"]) == cid:
			_selected_idx = i
			if _canvas != null:
				_canvas.queue_redraw()
			return

func _trigger_selected_costume() -> void:
	var item: Dictionary = GameData.COSTUMES[_selected_idx]
	var res := GameData.buy_or_toggle_costume(str(item["id"]))
	_feedback_msg = str(res.get("msg", ""))
	_feedback_timer = 2.8
	if bool(res.get("ok", false)):
		AudioSynth.play_coin_chime()
	else:
		AudioSynth.play_miss_thud()

func _on_draw() -> void:
	var c := _canvas
	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var prof := GameData.get_profile()
	var owned: Array = prof.get("owned_costumes", [])
	var equipped: Array = prof.get("equipped_costumes", [])
	var av_inst: String = str(prof.get("avatar", "flute"))

	# ---- 1. Left Wing Hanging Backstage Door Plaque: 回大厅 (NO bottom button row!) ----
	ConcertUI.draw_hanging_plaque(c, Rect2(30.0, 218.0, 108.0, 118.0), "回大厅", "舞台出口", _hover_act == "back", "STAGE")

	# ---- 2. Center-Left Round Mahogany Fitting Pedestal + Live Dressed Penguin ----
	var ped_c := Vector2(392.0, 548.0)
	ConcertUI.draw_soft_ellipse_shadow(c, ped_c + Vector2(0, 28), 160.0, 42.0, 0.70)
	for dy in range(26, -1, -2):
		var pts := PackedVector2Array()
		for k in range(36):
			var ang := TAU * float(k) / 36.0
			pts.append(ped_c + Vector2(cos(ang) * 144.0, float(dy) + sin(ang) * 36.0))
		var shade := Color(0.18, 0.10, 0.05, 1.0) if dy > 4 else Color(0.34, 0.20, 0.09, 1.0)
		c.draw_colored_polygon(pts, shade)
	var rim_pts := PackedVector2Array()
	for k in range(37):
		var ang := TAU * float(k) / 36.0
		rim_pts.append(ped_c + Vector2(cos(ang) * 136.0, sin(ang) * 33.0))
	c.draw_polyline(rim_pts, Color(0.80, 0.60, 0.26, 0.85), 2.2, true)

	# Warm silky dressing spotlight halo behind penguin (zero stepped rings!)
	ConcertUI.draw_stage_spotlight(c, Vector2(ped_c.x, ped_c.y - 178.0), 215.0, 235.0, 0.28)

	# Player's penguin LIVE wearing equipped costumes. Tall hat uses the fedora-masked base.
	var ptex := ConcertUI.penguin_tex_for_costumes(av_inst, equipped)
	if ptex:
		var ph := 366.0
		if av_inst == "drum_kit" or av_inst == "piano":
			ph = 326.0
		var pw := ph * (ptex.get_size().x / maxf(1.0, ptex.get_size().y))
		var sway := sin(_t * 2.0) * 2.6
		var prect := Rect2(ped_c.x + sway - pw * 0.5, ped_c.y - ph + 14.0, pw, ph)
		ConcertUI.draw_soft_ellipse_shadow(c, ped_c + Vector2(sway, 4.0), pw * 0.36, 12.0, 0.54)
		ConcertUI.draw_dressed_penguin(c, prect, av_inst, equipped)

	# Subtle printed program attire credit engraved beneath the wooden pedestal
	var f_disp := ConcertUI.font_display()
	var worn_names: Array[String] = []
	for cid in equipped:
		for cdef in GameData.COSTUMES:
			if cdef["id"] == cid:
				worn_names.append(str(cdef["name"]))
	ConcertUI.draw_smooth_glow(c, Vector2(ped_c.x, ped_c.y + 68.0), 192.0, 42.0, Color(0.018, 0.007, 0.002, 0.72))
	ConcertUI.draw_flanked_kicker(c, ped_c.x, ped_c.y + 52.0, "CONCERT ATTIRE", 11, 4.4, Color(1.0, 0.92, 0.60, 0.99), 44.0, true)
	ConcertUI.draw_ornamental_divider(c, ped_c.x, ped_c.y + 63.0, 108.0, Color(0.98, 0.80, 0.42, 0.94))
	var worn_line := "经典黑礼帽与领带" if worn_names.is_empty() else " · ".join(worn_names)
	var fs_w := 16 if worn_line.length() <= 16 else 14
	var trk_w := 4.2 if worn_line.length() <= 16 else 2.6
	var wlw := ConcertUI.tracked_width(f_bold, worn_line, fs_w, trk_w)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(ped_c.x - wlw * 0.5 + 1.4, ped_c.y + 87.0), worn_line, fs_w, Color(0.03, 0.012, 0.004, 0.95), trk_w)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(ped_c.x - wlw * 0.5, ped_c.y + 85.5), worn_line, fs_w, Color(1.0, 0.96, 0.84, 0.99), trk_w)

	# ---- 3. Right Side: Carved Mahogany Backstage Dressing Armoire (行头间) ----
	var cab := Rect2(640.0, 46.0, 586.0, 622.0)
	c.draw_rect(Rect2(cab.position + Vector2(10, 14), cab.size), Color(0.02, 0.01, 0.0, 0.62))
	c.draw_rect(cab, Color(0.19, 0.105, 0.048, 0.98))
	c.draw_rect(cab, Color(0.84, 0.64, 0.28, 0.95), false, 2.2)
	var cab_in := cab.grow(-7.0)
	c.draw_rect(cab_in, Color(0.74, 0.56, 0.24, 0.66), false, 1.1)
	c.draw_rect(cab_in.grow(-3.5), Color(0.68, 0.50, 0.22, 0.34), false, 0.8)
	for entry in [
		[cab_in.position, Vector2(1, 1)],
		[Vector2(cab_in.end.x, cab_in.position.y), Vector2(-1, 1)],
		[Vector2(cab_in.position.x, cab_in.end.y), Vector2(1, -1)],
		[cab_in.end, Vector2(-1, -1)],
	]:
		var cp: Vector2 = entry[0]
		var cd: Vector2 = entry[1]
		c.draw_line(cp + Vector2(cd.x * 2.0, cd.y * 12.0), cp + Vector2(cd.x * 12.0, cd.y * 2.0), Color(0.86, 0.66, 0.28, 0.72), 1.2, true)
		c.draw_circle(cp + Vector2(cd.x * 6.5, cd.y * 6.5), 2.0, Color(0.96, 0.78, 0.38, 0.90))

	# Carved Armoire Crown Header: "行 头 间" + Coin Purse + Live Dressed Vanity Mirror!
	var crown := Rect2(656.0, 60.0, 554.0, 82.0)
	c.draw_rect(crown, Color(0.14, 0.075, 0.036, 0.97))
	c.draw_line(Vector2(crown.position.x, crown.end.y), Vector2(crown.end.x, crown.end.y), Color(0.80, 0.60, 0.26, 0.84), 1.5)
	c.draw_line(Vector2(crown.position.x + 8.0, crown.end.y + 3.0), Vector2(crown.end.x - 8.0, crown.end.y + 3.0), Color(0.76, 0.56, 0.24, 0.38), 0.9)

	# Live dressed avatar in round gilded vanity mirror on left of crown
	var mir_c := Vector2(698.0, 101.0)
	c.draw_circle(mir_c, 25.0, Color(0.28, 0.18, 0.09, 1.0))
	if ptex:
		var mph := 42.0
		var mpw := mph * (ptex.get_size().x / maxf(1.0, ptex.get_size().y))
		if mpw > 42.0:
			mpw = 42.0
			mph = mpw * (ptex.get_size().y / maxf(1.0, ptex.get_size().x))
		var mrect := Rect2(mir_c.x - mpw * 0.5, mir_c.y - mph * 0.5 + 1.0, mpw, mph)
		ConcertUI.draw_dressed_penguin(c, mrect, av_inst, equipped)
	c.draw_arc(mir_c, 25.0, 0.0, TAU, 32, Color(0.92, 0.72, 0.30, 0.96), 2.2, true)
	c.draw_arc(mir_c, 28.0, 0.0, TAU, 32, Color(0.84, 0.64, 0.28, 0.42), 0.9, true)

	var h_cx := cab.get_center().x - 6.0
	ConcertUI.draw_flanked_kicker(c, h_cx, 75.5, "CONCERT ATELIER", 10, 4.0, Color(1.0, 0.90, 0.58, 0.99), 44.0, false)
	ConcertUI.draw_gold_title(c, Vector2(h_cx, 122.0), "行头间", 52, 18.0, false)
	ConcertUI.draw_ornamental_divider(c, h_cx, 135.5, 138.0, Color(0.98, 0.80, 0.40, 0.94))

	# Integrated atelier ledger honorarium readout on right side of armoire crown (NO floating game-HUD box!)
	var led_cx := crown.end.x - 64.0
	var hlbl := "HONORARIUM"
	var hlw := ConcertUI.tracked_width(f_disp, hlbl, 9, 2.0)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(led_cx - hlw * 0.5, 80.5), hlbl, 9, Color(1.0, 0.88, 0.54, 0.98), 2.0)
	ConcertUI.draw_engraved_double_rule(c, led_cx - 40.0, led_cx + 40.0, 85.5, Color(0.86, 0.68, 0.34, 0.60), 2.2)
	var coin_val_str := str(int(prof.get("coins", 0)))
	var cvw := ConcertUI.tracked_width(f_disp, coin_val_str, 22, 1.8)
	var coin_x := led_cx - (26.0 + cvw) * 0.5 + 11.0
	ConcertUI.draw_coin_medallion(c, Vector2(coin_x, 110.0), 11.5)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(coin_x + 19.0, 117.5), coin_val_str, 22, Color(1.0, 0.94, 0.74), 1.8)

	# Two Tiered Burgundy Velvet Display Alcoves inside the Armoire
	var alcove_top := Rect2(664.0, 154.0, 538.0, 156.0)
	var alcove_bot := Rect2(664.0, 322.0, 538.0, 174.0)
	for alc in [alcove_top, alcove_bot]:
		c.draw_rect(alc, Color(0.24, 0.07, 0.07, 0.96)) # Rich burgundy velvet backing
		c.draw_rect(Rect2(alc.position.x, alc.position.y, alc.size.x, 18.0), Color(0.08, 0.02, 0.02, 0.42)) # Upper recess shadow
		c.draw_rect(Rect2(alc.position.x, alc.end.y - 16.0, alc.size.x, 16.0), Color(0.24, 0.13, 0.058, 1.0)) # Carved wooden shelf ledge
		c.draw_line(Vector2(alc.position.x, alc.end.y - 16.0), Vector2(alc.end.x, alc.end.y - 16.0), Color(0.78, 0.58, 0.25, 0.88), 1.5)
		c.draw_rect(alc, Color(0.62, 0.44, 0.20, 0.76), false, 1.6)
		c.draw_rect(alc.grow(-3.0), Color(0.64, 0.46, 0.20, 0.28), false, 0.8)

	# Draw the 5 Costumes naturally resting on velvet cushions & brass pegs (ZERO row of label boxes!)
	const SHELF_ROMAN := ["NO. I", "NO. II", "NO. III", "NO. IV", "NO. V"]
	for i in range(GameData.COSTUMES.size()):
		var item: Dictionary = GameData.COSTUMES[i]
		var cid: String = str(item["id"])
		var pos: Vector2 = ITEM_POS[i]
		var selected := (i == _selected_idx)
		var hovered := (i == _hover_item)
		var is_owned := (cid in owned)
		var is_eq := (cid in equipped)

		# Subtle engraved brass catalog numeral inlaid into the mahogany shelf lip beneath each accessory
		var shelf_y := (alcove_top.end.y - 3.2) if i < 2 else (alcove_bot.end.y - 3.2)
		var srom: String = SHELF_ROMAN[i] if i < SHELF_ROMAN.size() else str(i + 1)
		var srw := ConcertUI.tracked_width(f_disp, srom, 10, 2.4)
		var srx := pos.x - srw * 0.5
		var scol := Color(1.0, 0.94, 0.60, 1.0) if selected else Color(0.96, 0.82, 0.48, 0.94)
		c.draw_line(Vector2(srx - 16.0, shelf_y - 3.2), Vector2(srx - 5.0, shelf_y - 3.2), Color(scol.r, scol.g, scol.b, scol.a * 0.68), 0.9, true)
		c.draw_line(Vector2(srx + srw + 5.0, shelf_y - 3.2), Vector2(srx + srw + 16.0, shelf_y - 3.2), Color(scol.r, scol.g, scol.b, scol.a * 0.68), 0.9, true)
		ConcertUI.draw_tracked_string(c, f_disp, Vector2(srx, shelf_y), srom, 10, scol, 2.4)

		# Silky warm museum showcase spotlight & delicate double engraved brass ring for selected item (not a flat game cursor!)
		if selected or hovered:
			ConcertUI.draw_smooth_glow(c, pos, 76.0, 72.0, Color(1.0, 0.82, 0.34, 0.32 if selected else 0.16))
			c.draw_arc(pos, 60.0, 0.0, TAU, 44, Color(0.96, 0.78, 0.36, 0.82 if selected else 0.40), 1.5, true)
			c.draw_arc(pos, 55.5, 0.0, TAU, 44, Color(0.94, 0.76, 0.34, 0.42 if selected else 0.20), 0.9, true)
			if selected:
				for deg in [0.0, 90.0, 180.0, 270.0]:
					var rad := deg_to_rad(deg)
					c.draw_circle(pos + Vector2(cos(rad) * 60.0, sin(rad) * 60.0), 2.0, Color(1.0, 0.88, 0.46, 0.92))

		# Soft grounded contact shadow & subtle burgundy cushion inside the velvet alcove
		ConcertUI.draw_soft_ellipse_shadow(c, Vector2(pos.x, pos.y + 52.0), 48.0, 9.0, 0.62)

		var ctex := ConcertUI.costume_tex(cid)
		if ctex:
			var max_d := 104.0 if cid != "hat" else 112.0
			var tsz := ctex.get_size()
			var sc := max_d / maxf(1.0, maxf(tsz.x, tsz.y))
			var dw := tsz.x * sc
			var dh := tsz.y * sc
			var lift := -4.0 if (selected or hovered) else 0.0
			c.draw_texture_rect(ctex, Rect2(pos.x - dw * 0.5, pos.y - dh * 0.5 + lift, dw, dh), false)

		# Consistent woven parchment tailor's hang-tag tethered by a gold thread for every item (ZERO game-UI badge icons!)
		var pin := pos + Vector2(34.0, -34.0)
		var tag_c := pos + Vector2(52.0, -14.0 if is_eq else -12.0)
		c.draw_line(pin, tag_c + Vector2(-10.0, -10.0), Color(0.88, 0.72, 0.38, 0.85), 1.2, true)
		var tag_poly := PackedVector2Array([
			tag_c + Vector2(-24.0, -13.0),
			tag_c + Vector2(26.0, -7.0),
			tag_c + Vector2(22.0, 16.0),
			tag_c + Vector2(-28.0, 10.0),
		])
		c.draw_colored_polygon(tag_poly, Color(0.97, 0.93, 0.82, 0.98) if (is_eq or is_owned) else Color(0.96, 0.91, 0.78, 0.98))
		var tp_out := tag_poly.duplicate()
		tp_out.append(tag_poly[0])
		var tp_in := PackedVector2Array([
			tag_c + Vector2(-21.0, -10.2),
			tag_c + Vector2(23.0, -4.6),
			tag_c + Vector2(19.4, 13.0),
			tag_c + Vector2(-24.8, 7.6),
			tag_c + Vector2(-21.0, -10.2),
		])
		if is_eq:
			c.draw_polyline(tp_out, Color(0.64, 0.14, 0.11, 0.95), 1.4, true)
			c.draw_polyline(tp_in, Color(0.64, 0.14, 0.11, 0.36), 0.75, true)
			ConcertUI.draw_tracked_string(c, f_bold, Vector2(tag_c.x - 17.5, tag_c.y + 6.5), "已穿", 13, Color(0.60, 0.12, 0.10), 2.4)
		elif is_owned:
			c.draw_polyline(tp_out, Color(0.72, 0.52, 0.20, 0.94), 1.35, true)
			c.draw_polyline(tp_in, Color(0.72, 0.52, 0.20, 0.36), 0.75, true)
			ConcertUI.draw_tracked_string(c, f_bold, Vector2(tag_c.x - 17.5, tag_c.y + 6.5), "已藏", 13, Color(0.40, 0.22, 0.06), 2.4)
		else:
			c.draw_polyline(tp_out, Color(0.58, 0.42, 0.20, 0.90), 1.3, true)
			c.draw_polyline(tp_in, Color(0.62, 0.44, 0.20, 0.34), 0.75, true)
			c.draw_circle(tag_c + Vector2(-14.5, 0.5), 4.4, Color(0.94, 0.74, 0.22, 1.0))
			c.draw_arc(tag_c + Vector2(-14.5, 0.5), 4.4, 0.0, TAU, 16, Color(0.58, 0.36, 0.08, 0.85), 0.9, true)
			var pr_s := str(int(item["price"]))
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(tag_c.x - 5.5, tag_c.y + 6.2), pr_s, 14, Color(0.22, 0.11, 0.03), 1.2)

	# ---- 4. Integrated Tailor's Parchment Fitting Slip inside Lower Armoire Drawer ----
	const ITEM_ROMAN := ["I", "II", "III", "IV", "V"]
	var slip := Rect2(664.0, 508.0, 538.0, 142.0)
	ConcertUI.draw_parchment_sheet(c, slip, true)
	var r_idx: String = ITEM_ROMAN[_selected_idx] if (_selected_idx >= 0 and _selected_idx < ITEM_ROMAN.size()) else str(_selected_idx + 1)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(slip.position.x + 28.0, slip.position.y + 26.5), "ATELIER  ·  FITTING SLIP", 10, Color(0.46, 0.16, 0.06, 0.98), 2.8)
	var no_lbl := "NO. %s" % r_idx
	var no_w := ConcertUI.tracked_width(f_disp, no_lbl, 10, 2.4)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(slip.end.x - 214.0 - no_w, slip.position.y + 26.5), no_lbl, 10, Color(0.60, 0.14, 0.09, 0.98), 2.4)
	ConcertUI.draw_engraved_double_rule(c, slip.position.x + 28.0, slip.end.x - 214.0, slip.position.y + 33.0, Color(0.62, 0.42, 0.16, 0.82), 2.5)

	var sel_item: Dictionary = GameData.COSTUMES[_selected_idx]
	var sel_id: String = str(sel_item["id"])
	var item_title := str(sel_item["name"])
	var fs_it := 42 if item_title.length() <= 5 else 36
	var trk_it := 6.4 if item_title.length() <= 5 else 3.4
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(slip.position.x + 29.0, slip.position.y + 77.0), item_title, fs_it, Color(0.76, 0.58, 0.24, 0.36), trk_it)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(slip.position.x + 28.0, slip.position.y + 75.5), item_title, fs_it, Color(0.10, 0.045, 0.015), trk_it)
	c.draw_line(Vector2(slip.position.x + 28.0, slip.position.y + 85.5), Vector2(slip.end.x - 224.0, slip.position.y + 85.5), Color(0.60, 0.40, 0.15, 0.56), 0.95)
	c.draw_line(Vector2(slip.position.x + 28.0, slip.position.y + 87.8), Vector2(slip.end.x - 240.0, slip.position.y + 87.8), Color(0.60, 0.40, 0.15, 0.26), 0.65)

	var desc_line: String = str(sel_item["desc"])
	var desc_col := Color(0.16, 0.075, 0.02)
	if _feedback_timer > 0.0 and not _feedback_msg.is_empty():
		desc_line = _feedback_msg
		desc_col = Color(0.58, 0.14, 0.07)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(slip.position.x + 28.0, slip.position.y + 106.0), desc_line, 14, desc_col, 1.8)

	var sub_hint := "已穿戴于舞台与头像" if (sel_id in equipped) else ("已收于衣柜，可随时换上" if (sel_id in owned) else ("需 %d 枚游戏币收下并穿戴" % int(sel_item["price"])))
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(slip.position.x + 28.0, slip.position.y + 126.5), sub_hint, 12, Color(0.46, 0.18, 0.055, 0.99), 2.4)

	# Delicate double vertical sepia divider rule separating the tailor's fitting notes from the stamped vermilion seal
	var sep_x := slip.end.x - 196.0
	c.draw_line(Vector2(sep_x, slip.position.y + 20.0), Vector2(sep_x, slip.end.y - 20.0), Color(0.62, 0.44, 0.20, 0.52), 1.1)
	c.draw_line(Vector2(sep_x + 3.0, slip.position.y + 26.0), Vector2(sep_x + 3.0, slip.end.y - 26.0), Color(0.62, 0.44, 0.20, 0.26), 0.7)

	# Printed Vermilion-Ink Atelier Seal / Chop stamped directly onto the ivory fitting slip (NOT a round red button!)
	var act_txt := "收 下"
	var act_sub := "%d 币" % int(sel_item["price"])
	if sel_id in equipped:
		act_txt = "卸 下"
		act_sub = "收归衣柜"
	elif sel_id in owned:
		act_txt = "换 上"
		act_sub = "登台穿戴"

	_draw_printed_atelier_seal(c, _seal_rect, act_txt, act_sub, _hover_act == "action", f_bold, f_reg)

# Traditional vermilion-ink rectangular atelier seal / printed tailor's chop stamped flush on ivory rag paper
# (ZERO round button disk, ZERO glossy gradient, ZERO raised drop shadow — reads as printed concert typography!)
func _draw_printed_atelier_seal(c: CanvasItem, rect: Rect2, main_txt: String, sub_txt: String, hovered: bool, f_bold: Font, f_reg: Font) -> void:
	var ctr := rect.get_center()
	var hw := rect.size.x * 0.5 - 6.0
	var hh := rect.size.y * 0.5 - 5.0
	var ink := Color(0.68, 0.13, 0.10, 0.99) if hovered else Color(0.58, 0.12, 0.09, 0.96)
	var ink_soft := Color(0.68, 0.13, 0.10, 0.62) if hovered else Color(0.58, 0.12, 0.09, 0.52)

	# Subtle hand-stamped -1.8 deg cant directly on the parchment slip
	c.draw_set_transform(ctr, deg_to_rad(-1.8), Vector2.ONE)
	var outer := Rect2(-hw, -hh, hw * 2.0, hh * 2.0)
	var inner := outer.grow(-4.5)

	# Whisper-light vermilion ink paper tint (no solid red button fill!)
	c.draw_rect(outer, Color(0.74, 0.22, 0.16, 0.12 if hovered else 0.045))

	# Crisp double hand-ruled vermilion ink chop border with classical corner notches
	c.draw_rect(outer, ink, false, 1.8)
	c.draw_rect(inner, ink_soft, false, 0.95)
	var notch := 7.0
	for corner in [
		[outer.position, Vector2(1, 1)],
		[Vector2(outer.end.x, outer.position.y), Vector2(-1, 1)],
		[Vector2(outer.position.x, outer.end.y), Vector2(1, -1)],
		[outer.end, Vector2(-1, -1)],
	]:
		var cp: Vector2 = corner[0]
		var cd: Vector2 = corner[1]
		c.draw_line(cp + Vector2(cd.x * notch, 0.0), cp + Vector2(cd.x * notch, cd.y * notch), ink, 1.2)
		c.draw_line(cp + Vector2(0.0, cd.y * notch), cp + Vector2(cd.x * notch, cd.y * notch), ink, 1.2)

	# Small flanking vermilion pips
	c.draw_circle(Vector2(-hw + 14.0, -5.0), 1.8, ink_soft)
	c.draw_circle(Vector2(hw - 14.0, -5.0), 1.8, ink_soft)

	# Printed vermilion calligraphy main inscription ("收 下" / "卸 下" / "换 上")
	var clean_main := main_txt.replace(" ", "")
	var mw := ConcertUI.tracked_width(f_bold, clean_main, 25, 7.6)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(-mw * 0.5, 2.5), clean_main, 25, ink, 7.6)

	# Fine printed double hairline rule + small serif sub-caption ("30 币" / "收归衣柜" / "登台穿戴")
	c.draw_line(Vector2(-hw + 16.0, 9.5), Vector2(hw - 16.0, 9.5), ink_soft, 0.95)
	c.draw_line(Vector2(-hw + 22.0, 12.0), Vector2(hw - 22.0, 12.0), Color(ink.r, ink.g, ink.b, 0.28), 0.7)
	if sub_txt.ends_with(" 币"):
		var f_disp := ConcertUI.font_display()
		var num_part := sub_txt.substr(0, sub_txt.length() - 2)
		var unit_part := "币"
		var nw := ConcertUI.tracked_width(f_disp, num_part, 13, 1.4)
		var uw := f_reg.get_string_size(unit_part, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var tot_w := nw + 5.0 + uw
		ConcertUI.draw_tracked_string(c, f_disp, Vector2(-tot_w * 0.5, 26.8), num_part, 13, Color(ink.r, ink.g, ink.b, 0.94), 1.4)
		c.draw_string(f_reg, Vector2(-tot_w * 0.5 + nw + 5.0, 26.2), unit_part, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(ink.r, ink.g, ink.b, 0.88))
	else:
		var sw := ConcertUI.tracked_width(f_reg, sub_txt, 11, 3.0)
		ConcertUI.draw_tracked_string(c, f_reg, Vector2(-sw * 0.5, 26.5), sub_txt, 11, Color(ink.r, ink.g, ink.b, 0.92), 3.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

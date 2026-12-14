extends Control

# Piece Stage Screen (stage) — NO game title, NO button rows, NO darkened/black penguins!
# - Shows ONLY the penguins for the selected piece's instruments, all in full normal color holding their instruments.
# - Unlocked parts stand illuminated in warm stage spotlight, wear the player's equipped costumes, gently sway
#   in time with live FluidR3_GM layered music, and open PlayScreen when tapped.
# - Locked parts remain the full-color elegant gentleman holding its instrument — simply still and silent
#   (NEVER tinted dark/black, NEVER a gray silhouette!).
# - Organic angled wooden & brass orchestral music stands staggered along the stage arc (not a row of buttons).

signal part_selected(instrument_id: String)
signal back_requested()

var _t: float = 0.0
var _level_data: Dictionary = {}
var _insts: Array = []
var _positions: Array[Vector2] = []
var _hit_rects: Array[Rect2] = []
var _hover_idx: int = -1
var _audio_playing: bool = true
var _canvas: Control

var _back_rect := Rect2(26, 206, 118, 134)   # Left hanging wing sign: 节目单
var _audio_rect := Rect2(1136, 206, 118, 134) # Right hanging wing sign: 聆听 / 暂停
var _hover_btn: String = ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_level_data = GameData.get_level(GameData.selected_level_index)
	_insts = _level_data["instruments"]

	var bg := TextureRect.new()
	bg.texture = ConcertUI.get_tex("res://assets/bg/hall_stage.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_layout_penguins()

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_draw)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

	_start_layered_audio()

func _layout_penguins() -> void:
	_positions.clear()
	_hit_rects.clear()
	var n := _insts.size()
	var span := minf(840.0, float(n - 1) * 240.0)
	var start_x := 640.0 - span * 0.5
	for i in range(n):
		var frac := 0.5 if n == 1 else float(i) / float(n - 1)
		var x := start_x + frac * span
		# Graceful concert semicircle arc on stage
		var curve := 1.0 - pow((frac - 0.5) * 2.0, 2.0) # 1 at center, 0 at sides
		var fy := 548.0 - curve * 36.0
		_positions.append(Vector2(x, fy))
		_hit_rects.append(Rect2(x - 98.0, fy - 310.0, 196.0, 415.0))

func _start_layered_audio() -> void:
	var lid: String = str(_level_data["id"])
	if GameData.is_piece_completed(lid):
		AudioSynth.start_ensemble_preview(lid, float(_level_data["bpm"]), _insts, 0.44)
		_audio_playing = true
		return
	var unlocked: Array = GameData.get_unlocked_parts(lid)
	if not unlocked.is_empty():
		AudioSynth.start_ensemble_preview(lid, float(_level_data["bpm"]), unlocked, 0.42)
		_audio_playing = true
	else:
		AudioSynth.stop_ensemble_preview()
		_audio_playing = false

func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		AudioSynth.stop_ensemble_preview()
		AudioSynth.play_ui_chime(false)
		back_requested.emit()
		get_viewport().set_input_as_handled()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var p: Vector2 = event.position
		var hb := ""
		if _back_rect.has_point(p):
			hb = "back"
		elif _audio_rect.has_point(p):
			hb = "audio"
		var hi := -1
		if hb.is_empty():
			for i in range(_hit_rects.size()):
				if _hit_rects[i].has_point(p):
					hi = i
					break
		if hi != _hover_idx or hb != _hover_btn:
			_hover_idx = hi
			_hover_btn = hb
			var lid: String = str(_level_data["id"])
			var clickable := (not hb.is_empty()) or (hi >= 0 and GameData.is_part_unlocked(lid, str(_insts[hi])))
			_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = event.position
		if _back_rect.has_point(p):
			AudioSynth.stop_ensemble_preview()
			AudioSynth.play_ui_chime(false)
			back_requested.emit()
			return
		if _audio_rect.has_point(p):
			if _audio_playing:
				AudioSynth.stop_ensemble_preview()
				AudioSynth.stop_all_voices()
				_audio_playing = false
			else:
				_start_layered_audio()
			_canvas.queue_redraw()
			return
		var lid: String = str(_level_data["id"])
		for i in range(_hit_rects.size()):
			if _hit_rects[i].has_point(p):
				var inst_id := str(_insts[i])
				if GameData.is_part_unlocked(lid, inst_id):
					AudioSynth.stop_ensemble_preview()
					AudioSynth.stop_all_voices()
					AudioSynth.play_ui_chime(true)
					part_selected.emit(inst_id)
				else:
					AudioSynth.play_miss_thud()
				return

func _on_draw() -> void:
	var c := _canvas
	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var f_disp := ConcertUI.font_display()
	var lid: String = str(_level_data["id"])
	var prof := GameData.get_profile()
	var equipped: Array = prof.get("equipped_costumes", [])
	var all_done := GameData.is_piece_completed(lid)

	# Warm concert-hall overhead stage center illumination (silky band-free spotlight!)
	ConcertUI.draw_stage_spotlight(c, Vector2(640.0, 445.0), 540.0, 260.0, 0.24)

	# Printed concert-hall wing labels (left: 节目单, right: 暂停 / 聆听 — printed placards, never media buttons!)
	ConcertUI.draw_hanging_plaque(c, Rect2(30.0, 218.0, 108.0, 118.0), "节目单", "更换曲目", _hover_btn == "back", "PROGRAMME")
	var aud_main := ("暂停" if _audio_playing else "聆听")
	var aud_sub := ("全曲合奏" if all_done else "排练合奏")
	ConcertUI.draw_hanging_plaque(c, Rect2(1142.0, 218.0, 108.0, 118.0), aud_main, aud_sub, _hover_btn == "audio", "ENSEMBLE")

	# Subtle band-free velvet vignette behind the printed movement masthead so gold-foil type pops cleanly
	ConcertUI.draw_smooth_glow(c, Vector2(640.0, 102.0), 500.0, 108.0, Color(0.014, 0.005, 0.002, 0.78))

	# Printed concert-program movement header centered cleanly beneath the organ pipes (NO game title!)
	const STAGE_ROMAN := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	var li := int(_level_data["index"]) - 1
	var idx_str: String = STAGE_ROMAN[li] if (li >= 0 and li < STAGE_ROMAN.size()) else str(int(_level_data["index"]))
	ConcertUI.draw_flanked_kicker(
		c,
		640.0,
		27.5,
		"CONCERT PROGRAMME  ·  MOVEMENT %s" % idx_str,
		13,
		4.6,
		Color(1.0, 0.92, 0.62, 0.99),
		78.0,
		true
	)

	var piece_name := str(_level_data["name"])
	var trk_nm := 14.5 if piece_name.length() <= 4 else (11.0 if piece_name.length() <= 5 else 7.6)
	var w_idx := ConcertUI.tracked_width(f_disp, idx_str, 48, 3.2)
	var gap_sep := 46.0
	var w_nm := ConcertUI.tracked_width(f_bold, piece_name, 78, trk_nm)
	var tx := 640.0 - (w_idx + gap_sep + w_nm) * 0.5
	# Antique gold Roman numeral
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(tx + 2.5, 104.0), idx_str, 48, Color(0.04, 0.015, 0.005, 0.94), 3.2)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(tx + 1.0, 100.5), idx_str, 48, Color(0.56, 0.32, 0.05, 0.95), 3.2)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(tx, 98.5), idx_str, 48, Color(1.0, 0.89, 0.48, 1.0), 3.2)
	# Engraved double-layered gilded diamond lozenge between numeral and piece title
	var sep_x := tx + w_idx + gap_sep * 0.48
	var sep_y := 80.0
	var diam := PackedVector2Array([
		Vector2(sep_x, sep_y - 7.0), Vector2(sep_x + 7.0, sep_y),
		Vector2(sep_x, sep_y + 7.0), Vector2(sep_x - 7.0, sep_y),
	])
	c.draw_colored_polygon(diam, Color(0.96, 0.78, 0.36, 0.98))
	var diam_in := PackedVector2Array([
		Vector2(sep_x, sep_y - 3.0), Vector2(sep_x + 3.0, sep_y),
		Vector2(sep_x, sep_y + 3.0), Vector2(sep_x - 3.0, sep_y),
	])
	c.draw_colored_polygon(diam_in, Color(1.0, 0.96, 0.80, 0.94))
	# Commanding luminous ivory-gold piece display title
	var nm_x := tx + w_idx + gap_sep
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(nm_x + 3.2, 108.0), piece_name, 78, Color(0.04, 0.015, 0.005, 0.94), trk_nm)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(nm_x + 1.2, 103.5), piece_name, 78, Color(0.56, 0.32, 0.05, 0.95), trk_nm)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(nm_x, 101.5), piece_name, 78, Color(1.0, 0.97, 0.86, 1.0), trk_nm)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(nm_x, 100.3), piece_name, 78, Color(1.0, 0.99, 0.92, 0.48), trk_nm)
	ConcertUI.draw_ornamental_divider(c, 640.0, 126.5, maxf(340.0, (w_idx + gap_sep + w_nm) * 0.56), Color(0.98, 0.80, 0.40, 0.96))

	# Refined smaller supporting program roster line: Composer  |  Instrument ensemble  |  Tempo (drawn engraved hairlines!)
	var inst_labels: PackedStringArray = []
	for iid in _insts:
		inst_labels.append(str(GameData.INSTRUMENT_NAMES.get(str(iid), str(iid))))
	var roster_str := " · ".join(inst_labels)
	var bpm_str := "%d BPM" % int(_level_data.get("bpm", 104))
	var comp_str := str(_level_data["composer"])
	var mid_str := roster_str if not all_done else "全声部齐鸣合奏"
	var w_comp := ConcertUI.tracked_width(f_bold, comp_str, 17, 4.6)
	var w_mid := ConcertUI.tracked_width(f_reg, mid_str, 16, 2.8)
	var w_bpm := ConcertUI.tracked_width(f_disp, bpm_str, 14, 3.4)
	var div_gap := 40.0
	var rx0 := 640.0 - (w_comp + w_mid + w_bpm + div_gap * 2.0) * 0.5
	var y_sub := 155.0
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(rx0 + 1.2, y_sub + 1.5), comp_str, 17, Color(0.02, 0.01, 0.003, 0.96), 4.6)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(rx0, y_sub), comp_str, 17, Color(1.0, 0.98, 0.88, 1.0), 4.6)
	# Left engraved vertical hairline separator
	var d1x := rx0 + w_comp + div_gap * 0.5
	c.draw_line(Vector2(d1x, y_sub - 13.0), Vector2(d1x, y_sub + 2.5), Color(0.98, 0.82, 0.44, 0.88), 1.2, true)
	var mx0 := rx0 + w_comp + div_gap
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(mx0 + 1.2, y_sub + 1.5), mid_str, 16, Color(0.02, 0.01, 0.003, 0.96), 2.8)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(mx0, y_sub), mid_str, 16, Color(1.0, 0.95, 0.80, 0.99), 2.8)
	# Right engraved vertical hairline separator
	var d2x := mx0 + w_mid + div_gap * 0.5
	c.draw_line(Vector2(d2x, y_sub - 13.0), Vector2(d2x, y_sub + 2.5), Color(0.98, 0.82, 0.44, 0.88), 1.2, true)
	var bx0 := mx0 + w_mid + div_gap
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(bx0 + 1.0, y_sub + 0.7), bpm_str, 14, Color(0.02, 0.01, 0.003, 0.96), 3.4)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(bx0, y_sub - 0.8), bpm_str, 14, Color(1.0, 0.91, 0.58, 1.0), 3.4)

	var cue_txt := "择一乐手席位  ·  登台奏鸣" if not all_done else "各声部皆可独奏  ·  亦享全曲合鸣"
	var cw := ConcertUI.tracked_width(f_reg, cue_txt, 14, 5.2)
	var clx := 640.0 - cw * 0.5
	c.draw_line(Vector2(clx - 62.0, 179.5), Vector2(clx - 14.0, 179.5), Color(0.98, 0.82, 0.44, 0.80), 1.05, true)
	c.draw_line(Vector2(clx - 46.0, 182.0), Vector2(clx - 17.0, 182.0), Color(0.98, 0.82, 0.44, 0.42), 0.7, true)
	c.draw_circle(Vector2(clx - 14.0, 179.5), 1.5, Color(0.98, 0.82, 0.44, 0.90))
	c.draw_line(Vector2(clx + cw + 14.0, 179.5), Vector2(clx + cw + 62.0, 179.5), Color(0.98, 0.82, 0.44, 0.80), 1.05, true)
	c.draw_line(Vector2(clx + cw + 17.0, 182.0), Vector2(clx + cw + 46.0, 182.0), Color(0.98, 0.82, 0.44, 0.42), 0.7, true)
	c.draw_circle(Vector2(clx + cw + 14.0, 179.5), 1.5, Color(0.98, 0.82, 0.44, 0.90))
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(clx + 1.0, 185.2), cue_txt, 14, Color(0.02, 0.01, 0.003, 0.96), 5.2)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(clx, 184.0), cue_txt, 14, Color(1.0, 0.93, 0.72, 0.99), 5.2)

	# Draw ONLY this piece's penguins — ALL in full natural color (NO black/darkened penguins!)
	for i in range(_insts.size()):
		var inst_id := str(_insts[i])
		var pos: Vector2 = _positions[i]
		var unlocked := GameData.is_part_unlocked(lid, inst_id)
		var stars := GameData.get_part_stars(lid, inst_id)
		var hovered := (_hover_idx == i) and unlocked

		var tex := ConcertUI.penguin_tex(inst_id)
		if tex == null:
			continue

		var h := 318.0 if _insts.size() <= 3 else 286.0
		if inst_id == "drum_kit" or inst_id == "piano":
			h -= 18.0
		var w := h * (tex.get_size().x / maxf(1.0, tex.get_size().y))

		# Unlocked parts stand in warm golden spotlight; locked parts stand calmly at rest without spotlight
		if unlocked:
			var spot_a := 0.30 if hovered else 0.18
			ConcertUI.draw_stage_spotlight(c, Vector2(pos.x, pos.y - 4.0), 116.0, 32.0, spot_a)

		ConcertUI.draw_soft_ellipse_shadow(c, Vector2(pos.x, pos.y - 4.0), w * 0.42, 14.0, 0.65)

		# Unlocked parts sway & play; locked parts stay completely STILL and SILENT in normal full color!
		var sx := sin(_t * 2.3 + float(i) * 1.1) * 3.5 if (unlocked and _audio_playing) else 0.0
		var by := (absf(sin(_t * 3.2 + float(i) * 1.1)) * -4.5 if (unlocked and _audio_playing) else 0.0) + (-6.0 if hovered else 0.0)
		var rect := Rect2(pos.x + sx - w * 0.5, pos.y - h + by, w, h)

		# Locked and unlocked penguins share the same elegant gentleman art in full natural color.
		# Locked parts simply stand still and silent — never a silhouette, never a darkened black penguin.
		if unlocked:
			ConcertUI.draw_dressed_penguin(c, rect, inst_id, equipped, Color(1, 1, 1, 1))
		else:
			c.draw_texture_rect(tex, rect, false, Color(1, 1, 1, 1))

		# Thin brass music stand in front of each penguin — pole, tripod, sleek tilted desk, readable nameplate + stars/status.
		var frac := 0.5 if _insts.size() == 1 else float(i) / float(_insts.size() - 1)
		var tilt := (frac - 0.5) * 1.4
		var iname: String = GameData.INSTRUMENT_NAMES.get(inst_id, inst_id)
		var stand_x := pos.x + tilt * 12.0
		var stand_floor := pos.y + 42.0
		var p_num := "PART %s" % (STAGE_ROMAN[i] if i < STAGE_ROMAN.size() else str(i + 1))
		ConcertUI.draw_hall_music_stand(c, stand_x, stand_floor, tilt, iname, unlocked, stars, hovered, "静候", "", p_num)

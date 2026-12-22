extends Control

signal part_selected(instrument_id: String)
signal back_requested()
signal switch_level_requested(level_idx: int)
signal duet_requested(level_idx: int, p1_inst: String, p2_inst: String)
signal relay_requested(level_idx: int, inst: String, relay: Dictionary)

const TEMPO_PRESETS := [1.0, 1.15, 0.85]
var _t := 0.0
var _level: Dictionary
var _insts: Array
var _cleared: Array
var _selected: String
var _canvas: Control
var _preview: Button
var _unmute_all: Button
var _prev_piece: Button
var _next_piece: Button
var _tempo_btn: Button
var _jukebox_btn: Button
var _play: Button
var _parts: Array[Button] = []
var _modes: Array[Button] = []
var _hint := ""
var _mixers := {}
var _duet_backdrop: ColorRect
var _duet_panel: Panel
var _duet_p1 := ""
var _duet_p2 := ""
var _duet_btns_p1: Array[Button] = []
var _duet_btns_p2: Array[Button] = []
var _relay_backdrop: ColorRect
var _relay_panel: Panel
var _relay_input: LineEdit
var _relay_notice: Label
const MODES := ["normal", "practice", "master"]
const MODE_LABELS := ["标准", "排练 0.75×", "大师"]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_level = GameData.get_level(GameData.selected_level_index)
	_insts = _level["instruments"]
	_cleared = GameData.get_cleared_parts(_level["id"])
	_selected = GameData.selected_instrument
	if _selected not in _insts or not GameData.is_part_unlocked(_level["id"], _selected):
		_selected = str(_insts[0])
	ConcertUI.add_concert_backdrop(self)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_contents)
	add_child(_canvas)
	ConcertUI.add_back(self, _leave, "返回曲库")
	ConcertUI.add_mute(self)
	_preview = ConcertUI.action(self, Rect2(981, 16, 198, 44), "", _toggle_preview, "secondary", 18)
	_unmute_all = ConcertUI.action(self, Rect2(842, 16, 128, 44), "恢复全声部", _reset_mixers, "ghost", 16)
	_unmute_all.visible = false
	var unlocked_lvls := _unlocked_level_indices()
	_prev_piece = ConcertUI.action(self, Rect2(458, 18, 38, 40), "‹", _cycle_level.bind(-1), "ghost", 22)
	_next_piece = ConcertUI.action(self, Rect2(784, 18, 38, 40), "›", _cycle_level.bind(1), "ghost", 22)
	_prev_piece.visible = unlocked_lvls.size() >= 2
	_next_piece.visible = unlocked_lvls.size() >= 2
	_prev_piece.tooltip_text = "上一首已解锁曲目"
	_next_piece.tooltip_text = "下一首已解锁曲目"
	_tempo_btn = ConcertUI.action(self, Rect2(981, 86, 108, 34), "", _cycle_tempo, "ghost", 15)
	_jukebox_btn = ConcertUI.action(self, Rect2(1098, 86, 128, 34), "", _toggle_jukebox, "ghost", 15)
	_tempo_btn.visible = not _cleared.is_empty()
	_jukebox_btn.visible = not _cleared.is_empty()
	_sync_tempo_and_jukebox()
	if not AudioSynth.ensemble_cycle_finished.is_connected(_on_ensemble_cycle_finished):
		AudioSynth.ensemble_cycle_finished.connect(_on_ensemble_cycle_finished)
	for i in MODES.size():
		var mbtn := ConcertUI.action(self, Rect2(466 + i * 104, 636, 98, 42), MODE_LABELS[i], _choose_mode.bind(i), "ghost", 15)
		_modes.append(mbtn)
	_sync_mode_buttons()
	_play = ConcertUI.action(self, Rect2(789, 626, 335, 62), "", _start.bind(""), "primary", 22)
	if _insts.size() >= 2:
		ConcertUI.action(self, Rect2(28, 86, 136, 36), "双人同屏合奏", _open_duet_modal, "secondary", 15)
	ConcertUI.action(self, Rect2(174, 86, 118, 36), "导入合奏码", _open_relay_modal, "ghost", 15)
	_build_duet_modal()
	_build_relay_modal()
	_layout_parts()
	_update_selected()
	if not _cleared.is_empty():
		_play_preview()
	_sync_preview()

func _layout_parts() -> void:
	var n := _insts.size()
	var spacing := minf(340.0, 1180.0 / n)
	for i in n:
		var x := 640.0 + (i - (n - 1) * 0.5) * spacing
		var center_dist := absf(x - 640.0) / 500.0
		var feet := Vector2(x, 414.0 + 24.0 * center_dist)
		var inst := str(_insts[i])
		var button := Button.new()
		button.position = feet - Vector2(spacing * 0.5, 310)
		button.size = Vector2(spacing, 424)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.flat = true
		for field in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(field, StyleBoxEmpty.new())
		button.pressed.connect(_start.bind(inst))
		button.draw.connect(_draw_performer.bind(button, inst, i))
		_parts.append(button)
		add_child(button)
		if inst in _cleared:
			var y := feet.y + maxf(65, minf(136, spacing * 0.40) * 0.28 + 40) + 42
			var mute := ConcertUI.action(self, Rect2(x - 87, y, 84, 36), "静音", _mix.bind(inst, false), "ghost", 15)
			var solo := ConcertUI.action(self, Rect2(x + 3, y, 84, 36), "SOLO", _mix.bind(inst, true), "ghost", 15)
			_mixers[inst] = [mute, solo]

func _mix(inst: String, solo: bool) -> void:
	if solo:
		AudioSynth.set_ensemble_solo(inst)
	else:
		AudioSynth.set_ensemble_part_muted(inst, not AudioSynth.is_ensemble_part_muted(inst))
	_sync_mixers()

func _reset_mixers() -> void:
	AudioSynth.clear_ensemble_mute_state()
	_sync_mixers()

func _choose_mode(index: int) -> void:
	GameData.selected_play_mode = MODES[index]
	AudioSynth.play_ui_chime(true)
	_sync_mode_buttons()

func _sync_mode_buttons() -> void:
	var cur := maxi(0, MODES.find(GameData.selected_play_mode))
	for i in _modes.size():
		ConcertUI.style_glass_button(_modes[i], 15, "primary" if i == cur else "ghost")

func _sync_mixers() -> void:
	var active := _cleared.filter(func(part): return not AudioSynth.is_ensemble_part_muted(part))
	if _unmute_all != null:
		_unmute_all.visible = not _cleared.is_empty() and AudioSynth.has_any_muted_part()
	for inst in _mixers:
		var muted: bool = inst not in active
		var mute: Button = _mixers[inst][0]
		var solo: Button = _mixers[inst][1]
		mute.text = "取消静音" if muted else "静音"
		ConcertUI.style_glass_button(mute, 15, "danger" if muted else "secondary")
		ConcertUI.style_glass_button(solo, 15, "primary" if active == [inst] and _cleared.size() > 1 else "ghost")

func _exit_tree() -> void:
	if AudioSynth.ensemble_cycle_finished.is_connected(_on_ensemble_cycle_finished):
		AudioSynth.ensemble_cycle_finished.disconnect(_on_ensemble_cycle_finished)
	AudioSynth.set_ensemble_tempo_scale(1.0)
	AudioSynth.clear_ensemble_mute_state()

func _unlocked_level_indices() -> Array[int]:
	var out: Array[int] = []
	for i in GameData.LEVELS.size():
		if GameData.is_level_unlocked(i):
			out.append(i)
	return out

func _cycle_level(step: int) -> void:
	var pool := _unlocked_level_indices()
	if pool.size() < 2:
		return
	var pos := pool.find(GameData.selected_level_index)
	var next_idx: int = pool[posmod(pos + step, pool.size())]
	AudioSynth.stop_ensemble_preview()
	AudioSynth.play_ui_chime(true)
	switch_level_requested.emit(next_idx)

func _cycle_tempo() -> void:
	var cur := AudioSynth.get_ensemble_tempo_scale()
	var idx := 0
	for i in TEMPO_PRESETS.size():
		if absf(cur - float(TEMPO_PRESETS[i])) < 0.02:
			idx = i
			break
	var next_scale := float(TEMPO_PRESETS[(idx + 1) % TEMPO_PRESETS.size()])
	AudioSynth.set_ensemble_tempo_scale(next_scale)
	AudioSynth.play_ui_chime(true)
	_sync_tempo_and_jukebox()

func _toggle_jukebox() -> void:
	GameData.stage_jukebox = not GameData.stage_jukebox
	AudioSynth.play_ui_chime(GameData.stage_jukebox)
	_sync_tempo_and_jukebox()

func _sync_tempo_and_jukebox() -> void:
	if _tempo_btn != null:
		var s := AudioSynth.get_ensemble_tempo_scale()
		_tempo_btn.text = "变速 %.2f×" % s if absf(s - 1.0) > 0.02 and absf(s - 1.15) < 0.02 else ("变速 %.2f×" % s if absf(s - 0.85) < 0.02 else "变速 1.0×")
		ConcertUI.style_glass_button(_tempo_btn, 15, "primary" if absf(s - 1.0) > 0.02 else "ghost")
	if _jukebox_btn != null:
		_jukebox_btn.text = "连播：开" if GameData.stage_jukebox else "连播：关"
		ConcertUI.style_glass_button(_jukebox_btn, 15, "primary" if GameData.stage_jukebox else "ghost")

func _on_ensemble_cycle_finished() -> void:
	if not GameData.stage_jukebox:
		return
	var playable: Array[int] = []
	for i in GameData.LEVELS.size():
		if not GameData.get_cleared_parts(str(GameData.LEVELS[i]["id"])).is_empty():
			playable.append(i)
	if playable.size() < 2:
		return
	var pos := playable.find(GameData.selected_level_index)
	var next_idx: int = playable[posmod(pos + 1, playable.size())]
	switch_level_requested.emit(next_idx)

func _leave() -> void:
	AudioSynth.stop_ensemble_preview()
	GameData.selected_instrument = _selected
	back_requested.emit()

func _start(inst_id: String) -> void:
	var inst := _selected if inst_id.is_empty() else inst_id
	if not GameData.is_part_unlocked(_level["id"], inst):
		var previous: String = _insts[maxi(0, _insts.find(inst) - 1)]
		_hint = "先通过%s声部，解锁%s" % [GameData.INSTRUMENT_NAMES[previous], GameData.INSTRUMENT_NAMES[inst]]
		AudioSynth.play_ui_chime(false)
		return
	AudioSynth.stop_ensemble_preview()
	part_selected.emit(inst)

func _update_selected() -> void:
	_hint = ""
	_play.text = "开始演奏   /   %s" % GameData.INSTRUMENT_NAMES[_selected]

func _toggle_preview() -> void:
	if _cleared.is_empty():
		return
	if AudioSynth.is_ensemble_playing():
		AudioSynth.stop_ensemble_preview()
	else:
		_play_preview()
	_sync_preview()

func _play_preview() -> void:
	if _cleared.is_empty():
		return
	AudioSynth.start_ensemble_preview(_level["id"], _level["bpm"], _cleared, 0.44)

func _sync_preview() -> void:
	if _cleared.is_empty():
		_preview.disabled = true
		_preview.text = "通关后可听合奏"
		return
	_sync_mixers()
	_preview.disabled = false
	var label := "试听全团合奏" if _cleared.size() == _insts.size() else "试听合奏 (%d/%d)" % [_cleared.size(), _insts.size()]
	_preview.text = "停止试听" if AudioSynth.is_ensemble_playing() else label

func _process(delta: float) -> void:
	_t += clampf(delta, 0.0, 0.05)
	_canvas.queue_redraw()
	for part in _parts:
		part.queue_redraw()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode not in [KEY_ESCAPE, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		return
	var vp := get_viewport()
	if vp:
		vp.set_input_as_handled()
	match event.keycode:
		KEY_ESCAPE:
			if _duet_panel != null and _duet_panel.visible:
				_duet_backdrop.visible = false
				_duet_panel.visible = false
				return
			if _relay_panel != null and _relay_panel.visible:
				_relay_backdrop.visible = false
				_relay_panel.visible = false
				return
			_leave()
		KEY_LEFT, KEY_RIGHT:
			var unlocked := GameData.get_unlocked_parts(_level["id"])
			if not unlocked.is_empty():
				var idx := unlocked.find(_selected) + (-1 if event.keycode == KEY_LEFT else 1)
				_selected = str(unlocked[posmod(idx, unlocked.size())])
				_update_selected()
		KEY_ENTER, KEY_KP_ENTER:
			_start("")
		KEY_SPACE:
			_toggle_preview()

func _draw_performer(button: Button, inst: String, idx: int) -> void:
	var unlocked := GameData.is_part_unlocked(_level["id"], inst)
	var selected := inst == _selected
	var hovering := button.is_hovered() or button.has_focus()
	var muted := inst in _cleared and AudioSynth.is_ensemble_part_muted(inst)
	var performing := inst in _cleared and not muted and AudioSynth.is_ensemble_playing()
	var part_pulse := AudioSynth.get_part_pulse(inst) if performing else 0.0
	var pulse := maxf(part_pulse, AudioSynth.get_beat_pulse() * 0.28) if performing else 0.0
	var radius := minf(136.0, button.size.x * 0.40)
	var feet := Vector2(button.size.x * 0.5, 310)
	var colour := ConcertUI.GOLD if selected or hovering else (ConcertUI.ICE if unlocked else Color("#7394c6"))
	var profile := GameData.get_profile()
	var aura: String = profile["equipped_aura"] if selected else "aura_none"
	var h := 272.0 if _insts.size() < 4 else 244.0
	if hovering:
		h += 6.0
	if selected:
		h += 9.0
	var pmod := Color.WHITE if unlocked else Color(0.68, 0.76, 0.90, 0.86)
	if muted:
		pmod = Color(0.62, 0.67, 0.76, 0.8)
	elif performing:
		colour = colour.lerp(ConcertUI.GOLD, 0.5 + pulse * 0.5)
	ConcertUI.draw_soloist(button, inst, aura, feet, h, radius, colour, pulse, _t + idx * 0.63, pmod)
	if performing and part_pulse > 0.15:
		for k in 3:
			var drift := fposmod(_t * 1.1 + float(k) * 0.37, 1.0)
			var nx := feet.x + (float(k) - 1.0) * 44.0 + sin(_t * 4.5 + float(k) * 2.0) * 8.0
			var ny := feet.y - h * 0.86 - drift * 44.0
			var na := part_pulse * sin(drift * PI)
			button.draw_string(ConcertUI.font_bold(), Vector2(nx - 8.0, ny), "♪", HORIZONTAL_ALIGNMENT_CENTER, 18, 22, Color(ConcertUI.GOLD, na))
	var center := feet + Vector2(0, maxf(65.0, radius * 0.28 + 40.0))
	var bounds := Rect2(center - Vector2(87, 34), Vector2(174, 68))
	button.draw_style_box(ConcertUI.make_glass_stylebox(Color("#142d57ed") if selected else Color("#071632e3"), Color(colour, 0.98 if hovering or selected else 0.43), 8, 1, 0), bounds)
	if GameData.is_part_master_cleared(_level["id"], inst):
		var m_pos := Vector2(bounds.end.x - 14.0, bounds.position.y + 13.0)
		var diamond := PackedVector2Array([m_pos + Vector2(0, -10), m_pos + Vector2(10, 0), m_pos + Vector2(0, 10), m_pos + Vector2(-10, 0)])
		button.draw_colored_polygon(diamond, ConcertUI.GOLD)
		ConcertUI.draw_centered(button, m_pos + Vector2(0, 0.5), "M", ConcertUI.font_score(), 13, ConcertUI.INK)
	ConcertUI.draw_centered(button, center - Vector2(0, 11), GameData.INSTRUMENT_NAMES[inst], ConcertUI.font_bold(), 22, colour if selected else ConcertUI.PAPER, 1.5)
	if unlocked:
		var stars := GameData.get_part_stars(_level["id"], inst)
		for i in 3:
			ConcertUI.draw_star(button, center + Vector2((i - 1) * 24, 15), 8, i < stars)
	else:
		ConcertUI.draw_centered(button, center + Vector2(0, 15), "未解锁", ConcertUI.font_regular(), 15, ConcertUI.DETAIL)
	if hovering or selected:
		ConcertUI.draw_twinkle(button, Vector2(center.x, bounds.position.y), 6.0, colour)

func _build_duet_modal() -> void:
	_duet_p1 = str(_insts[0])
	_duet_p2 = str(_insts[1]) if _insts.size() > 1 else str(_insts[0])
	_duet_backdrop = ColorRect.new()
	_duet_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_duet_backdrop.color = Color("040821cc")
	_duet_backdrop.mouse_filter = MOUSE_FILTER_STOP
	_duet_backdrop.visible = false
	add_child(_duet_backdrop)
	_duet_panel = Panel.new()
	_duet_panel.position = Vector2(280, 152)
	_duet_panel.size = Vector2(720, 416)
	_duet_panel.visible = false
	_duet_panel.add_theme_stylebox_override("panel", ConcertUI.make_glass_stylebox(Color("0b1838fa"), Color(ConcertUI.GOLD, 0.85), 14, 1, 24))
	add_child(_duet_panel)
	var title := Label.new()
	title.position = Vector2(32, 26)
	title.size = Vector2(656, 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "同屏双人实时合奏  ·  《%s》" % str(_level.name)
	title.add_theme_font_override("font", ConcertUI.font_bold())
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", ConcertUI.GOLD)
	_duet_panel.add_child(title)
	for side in 2:
		var lbl := Label.new()
		lbl.position = Vector2(40, 96 + side * 108)
		lbl.size = Vector2(640, 28)
		lbl.text = "P1 声部（左侧 A S D F）：" if side == 0 else "P2 声部（右侧 J K L ; 或方向键）："
		lbl.add_theme_font_override("font", ConcertUI.font_bold())
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color", ConcertUI.ICE if side == 0 else ConcertUI.ROSE)
		_duet_panel.add_child(lbl)
		for i in _insts.size():
			var iid := str(_insts[i])
			var bw := minf(138.0, 620.0 / float(_insts.size()))
			var btn := ConcertUI.action(_duet_panel, Rect2(40 + i * (bw + 10), 130 + side * 108, bw, 46), str(GameData.INSTRUMENT_NAMES.get(iid, iid)), _pick_duet_part.bind(side, iid), "ghost", 16)
			if side == 0:
				_duet_btns_p1.append(btn)
			else:
				_duet_btns_p2.append(btn)
	ConcertUI.action(_duet_panel, Rect2(170, 338, 170, 48), "取消", func(): _duet_backdrop.visible = false; _duet_panel.visible = false, "secondary", 18)
	ConcertUI.action(_duet_panel, Rect2(376, 338, 184, 48), "开启双人合奏", func():
		AudioSynth.stop_ensemble_preview()
		duet_requested.emit(GameData.selected_level_index, _duet_p1, _duet_p2)
	, "primary", 19)
	_sync_duet_btns()

func _open_duet_modal() -> void:
	_duet_backdrop.visible = true
	_duet_panel.visible = true
	_sync_duet_btns()
	AudioSynth.play_ui_chime(true)

func _pick_duet_part(side: int, iid: String) -> void:
	if side == 0:
		if iid == _duet_p2:
			_duet_p2 = _duet_p1
		_duet_p1 = iid
	else:
		if iid == _duet_p1:
			_duet_p1 = _duet_p2
		_duet_p2 = iid
	AudioSynth.play_ui_chime(true)
	_sync_duet_btns()

func _sync_duet_btns() -> void:
	for i in _insts.size():
		var iid := str(_insts[i])
		if i < _duet_btns_p1.size():
			ConcertUI.style_glass_button(_duet_btns_p1[i], 16, "primary" if iid == _duet_p1 else "ghost")
		if i < _duet_btns_p2.size():
			ConcertUI.style_glass_button(_duet_btns_p2[i], 16, "primary" if iid == _duet_p2 else "ghost")

func _build_relay_modal() -> void:
	_relay_backdrop = ColorRect.new()
	_relay_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_relay_backdrop.color = Color("040821cc")
	_relay_backdrop.mouse_filter = MOUSE_FILTER_STOP
	_relay_backdrop.visible = false
	add_child(_relay_backdrop)
	_relay_panel = Panel.new()
	_relay_panel.position = Vector2(310, 198)
	_relay_panel.size = Vector2(660, 324)
	_relay_panel.visible = false
	_relay_panel.add_theme_stylebox_override("panel", ConcertUI.make_glass_stylebox(Color("0b1838fa"), Color(ConcertUI.ICE, 0.82), 14, 1, 24))
	add_child(_relay_panel)
	var title := Label.new()
	title.position = Vector2(32, 24)
	title.size = Vector2(596, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "导入跨设备合奏接力码"
	title.add_theme_font_override("font", ConcertUI.font_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", ConcertUI.GOLD)
	_relay_panel.add_child(title)
	var desc := Label.new()
	desc.position = Vector2(32, 68)
	desc.size = Vector2(596, 26)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.text = "粘贴好友的 GAOYA3: 合奏码，与好友企鹅同台演奏互补声部"
	desc.add_theme_font_override("font", ConcertUI.font_regular())
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", ConcertUI.DETAIL)
	_relay_panel.add_child(desc)
	_relay_input = LineEdit.new()
	_relay_input.position = Vector2(40, 110)
	_relay_input.size = Vector2(580, 48)
	_relay_input.placeholder_text = "粘贴 GAOYA3:... 分享码"
	ConcertUI.style_glass_input(_relay_input, 15)
	_relay_panel.add_child(_relay_input)
	_relay_notice = Label.new()
	_relay_notice.position = Vector2(40, 170)
	_relay_notice.size = Vector2(580, 42)
	_relay_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_relay_notice.add_theme_font_override("font", ConcertUI.font_bold())
	_relay_notice.add_theme_font_size_override("font_size", 15)
	_relay_notice.add_theme_color_override("font_color", ConcertUI.ROSE)
	_relay_panel.add_child(_relay_notice)
	ConcertUI.action(_relay_panel, Rect2(140, 238, 170, 48), "取消", func(): _relay_backdrop.visible = false; _relay_panel.visible = false, "secondary", 18)
	ConcertUI.action(_relay_panel, Rect2(342, 238, 180, 48), "解析并合奏", _submit_relay_code, "primary", 18)

func _open_relay_modal() -> void:
	_relay_notice.text = ""
	_relay_input.clear()
	_relay_backdrop.visible = true
	_relay_panel.visible = true
	AudioSynth.play_ui_chime(true)

func _submit_relay_code() -> void:
	var parsed := GameData.decode_share_code(_relay_input.text)
	if not bool(parsed.get("ok", false)):
		_relay_notice.text = str(parsed.get("msg", "分享码无效"))
		AudioSynth.play_ui_chime(false)
		return
	if str(parsed.get("type", "")) != "relay":
		_relay_notice.text = "这是名片码，请前往「乐友」页导入；此处需使用合奏接力码"
		AudioSynth.play_ui_chime(false)
		return
	var relay: Dictionary = parsed.relay
	GameData.import_remote_friend(parsed.card)
	var lvl_idx := 0
	for i in GameData.LEVELS.size():
		if str(GameData.LEVELS[i].id) == str(relay.pid):
			lvl_idx = i
			break
	var lvl := GameData.get_level(lvl_idx)
	var partner_inst := str(relay.inst)
	var my_inst := str(_selected) if (_selected in lvl.instruments and _selected != partner_inst) else ""
	if my_inst.is_empty():
		for cand in lvl.instruments:
			if str(cand) != partner_inst:
				my_inst = str(cand)
				break
	if my_inst.is_empty():
		my_inst = partner_inst
	AudioSynth.stop_ensemble_preview()
	relay_requested.emit(lvl_idx, my_inst, relay)

func _draw_contents() -> void:
	var c := _canvas
	ConcertUI.draw_fade(c, Rect2(0, 0, 1280, 219), Color("#061233ce"), Color("#06123300"), false)
	ConcertUI.draw_top_bar_bg(c, 1280, 76)
	if AudioSynth.is_ensemble_playing():
		var ep := AudioSynth.get_ensemble_progress()
		c.draw_line(Vector2(0, 75), Vector2(1280.0 * ep, 75), ConcertUI.GOLD, 3.0, true)
		ConcertUI.draw_twinkle(c, Vector2(1280.0 * ep, 75), 7.5, ConcertUI.PAPER)
	c.draw_string(ConcertUI.font_bold(), Vector2(177, 48), "合奏舞台", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, ConcertUI.PAPER)
	ConcertUI.draw_centered(c, Vector2(640, 37), _level["name"], ConcertUI.font_bold(), 33, ConcertUI.GOLD, 4.0)
	var composer := "%s   ·   %d BPM" % [_level["composer"], int(_level["bpm"])]
	ConcertUI.draw_centered(c, Vector2(640, 106), composer, ConcertUI.font_regular(), 19, ConcertUI.PAPER)
	var beat := AudioSynth.get_beat_pulse() if AudioSynth.is_ensemble_playing() else 0.0
	var skin := ConcertUI.skin_tex(GameData.get_equipped_skin().id)
	var size_px := Vector2(skin.get_size().aspect(), 1) * 78
	var cond_pos := Vector2(85, 646 - 4 * beat)
	var sway_ang := sin(_t * 4.6) * 0.055 if AudioSynth.is_ensemble_playing() else 0.0
	c.draw_set_transform(cond_pos, sway_ang, Vector2.ONE)
	c.draw_texture_rect(skin, Rect2(-size_px * 0.5, size_px), false)
	if AudioSynth.is_ensemble_playing():
		var baton_ang := -0.65 + sin(_t * 5.2) * 0.42 - beat * 0.35
		var hilt := Vector2(20, -6)
		var tip := hilt + Vector2.from_angle(baton_ang) * 32.0
		c.draw_line(hilt, tip, ConcertUI.GOLD, 2.2, true)
		ConcertUI.draw_twinkle(c, tip, 5.5 + beat * 4.5, ConcertUI.PAPER)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ConcertUI.draw_centered(c, Vector2(85, 699), "首席指挥", ConcertUI.font_bold(), 15, ConcertUI.GOLD)
	if _hint.is_empty():
		var label := "已通过   %d / %d   声部" % [_cleared.size(), _insts.size()]
		c.draw_string(ConcertUI.font_bold(), Vector2(168, 649), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ConcertUI.PAPER)
		var detail := "通关 1 个声部后即可试听乐团合奏" if _cleared.is_empty() else "仅播放已通关声部，点击乐手重奏"
		c.draw_string(ConcertUI.font_regular(), Vector2(169, 679), detail, HORIZONTAL_ALIGNMENT_LEFT, 290, 15, ConcertUI.DETAIL)
	else:
		c.draw_string(ConcertUI.font_bold(), Vector2(168, 666), _hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ConcertUI.GOLD)

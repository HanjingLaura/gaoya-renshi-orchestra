extends Control

signal level_selected(level_idx: int)
signal quick_play_requested(level_idx: int, inst_id: String)
signal demo_requested(level_idx: int, inst_id: String, difficulty: int)
signal back_requested()

var _selected_idx := -1
var _selected_inst := ""
var _diff_filter := 0
var _t := 0.0
var _arrival := 0.0
var _focus: Control
var _scroll: ScrollContainer
var _deck: VBoxContainer
var _cards: Array[Button] = []
var _filters: Array[Button] = []
const MODES := ["normal", "practice", "master"]
const MODE_HINTS := ["按原速演奏，通关可解锁新声部", "0.75× 慢速练习 · +10 金币 · 不解锁声部", "1.15× 流速 · 严格判定 · 1.5× 金币"]
var _modes: Array[Button] = []
var _mod_mirror_btn: Button
var _mod_hidden_btn: Button
var _random_btn: Button
var _part_row: HBoxContainer
var _play: Button
var _stage: Button
var _preview: Button
var _toast: Label
var _stars: Dictionary
var _coins: int

func setup(idx: int, inst: String, difficulty: int) -> void:
	_selected_idx = idx
	_selected_inst = inst
	_diff_filter = difficulty

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if _selected_idx < 0:
		_selected_idx = clampi(GameData.selected_level_index, 0, GameData.LEVELS.size() - 1)
	_stars = GameData.get_total_stars()
	_coins = int(GameData.get_profile()["coins"])
	ConcertUI.add_concert_backdrop(self, 912.0, 0.89)
	_focus = Control.new()
	_focus.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus.draw.connect(_draw_stage)
	add_child(_focus)
	ConcertUI.add_back(self, _leave)
	ConcertUI.add_mute(self)
	_build_deck()
	_build_actions()
	_filter(_diff_filter)

func _leave() -> void:
	AudioSynth.stop_ensemble_preview()
	if not _play.disabled:
		GameData.selected_level_index = _selected_idx
		GameData.selected_instrument = _selected_inst
	back_requested.emit()

func _pick_default_part(index: int) -> String:
	var level := GameData.get_level(index)
	var unlocked := GameData.get_unlocked_parts(level["id"])
	if index == GameData.selected_level_index and GameData.selected_instrument in unlocked:
		return GameData.selected_instrument
	for inst in unlocked:
		if GameData.get_part_stars(level["id"], inst) == 0:
			return str(inst)
	return str(level["instruments"][0])

func _build_deck() -> void:
	var labels := ["全部", "入门", "进阶", "大师"]
	for i in labels.size():
		var item := ConcertUI.action(self, Rect2(397.0 + i * 103.0, 17, 92, 42), labels[i], _filter.bind(i), "ghost", 18)
		_filters.append(item)

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(30, 98)
	_scroll.size = Vector2(498, 596)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	var bar := _scroll.get_v_scroll_bar()
	for state in ["grabber", "grabber_highlight", "grabber_pressed", "scroll"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#759bd87a") if state == "grabber" else (Color("#3750854a") if state == "scroll" else ConcertUI.ICE)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 3
		sb.content_margin_right = 3
		bar.add_theme_stylebox_override(state, sb)
	_deck = VBoxContainer.new()
	_deck.custom_minimum_size.x = 478.0
	_deck.add_theme_constant_override("separation", 10)
	_scroll.add_child(_deck)

func _filter(filter: int) -> void:
	_diff_filter = filter
	for i in _filters.size():
		ConcertUI.style_glass_button(_filters[i], 18, "primary" if i == filter else "ghost")
	for old in _deck.get_children():
		_deck.remove_child(old)
		old.queue_free()
	_cards.clear()
	for i in GameData.LEVELS.size():
		var level := GameData.get_level(i)
		if filter != 0 and int(level["difficulty"]) != filter:
			continue
		var card := Button.new()
		card.custom_minimum_size = Vector2(476, 91)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.set_meta("level_idx", i)
		card.flat = true
		for field in ["normal", "hover", "pressed", "focus"]:
			card.add_theme_stylebox_override(field, StyleBoxEmpty.new())
		card.draw.connect(_draw_song.bind(card, i))
		card.pressed.connect(_select.bind(i))
		card.gui_input.connect(_card_input.bind(i))
		_deck.add_child(card)
		_cards.append(card)
	var keep := filter == 0 or int(GameData.get_level(_selected_idx)["difficulty"]) == filter
	_select(_selected_idx if keep else int(_cards[0].get_meta("level_idx")))
	# The scroll bar's range is updated after the VBox has laid out the new rows.
	await get_tree().process_frame
	if is_inside_tree():
		_reveal_selection()

func _card_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click and idx == _selected_idx:
		_play_selected()

func _select(idx: int) -> void:
	if idx != _selected_idx or _selected_inst.is_empty():
		_selected_inst = _pick_default_part(idx)
	_selected_idx = idx
	for card in _cards:
		card.queue_redraw()
	_reveal_selection()
	_update_selection(GameData.is_level_unlocked(idx))

func _reveal_selection() -> void:
	for card in _cards:
		if int(card.get_meta("level_idx")) == _selected_idx:
			_scroll.ensure_control_visible(card)
			return

func _draw_song(card: Button, idx: int) -> void:
	var level := GameData.get_level(idx)
	var selected := idx == _selected_idx
	var lit := card.is_hovered() or card.has_focus()
	var unlocked := GameData.is_level_unlocked(idx)
	var accent: Color = level["theme_primary"]
	var tint := accent.lerp(Color.WHITE, 0.18) if unlocked else ConcertUI.DETAIL
	var bg := Color("#142951ed") if lit else Color("#06132adf")
	var border := Color("#9ebfee66") if lit else Color("#9ebfee27")
	if selected:
		bg = Color("#203865f8")
		border = ConcertUI.GOLD
	var r := Rect2(Vector2.ONE, card.size - Vector2.ONE * 2)
	card.draw_style_box(ConcertUI.make_glass_stylebox(bg, border, 6, 1, 0), r)
	if selected or lit:
		ConcertUI.draw_fade(card, Rect2(5, 3, 306, 85), Color(tint, 0.16 if selected else 0.08), Color(tint, 0.0))
		card.draw_line(Vector2(3, 13), Vector2(3, 78), ConcertUI.GOLD if selected else tint, 3.0, true)
	var cover := ConcertUI.get_tex("res://assets/art/track-%d.webp" % int(level["index"]))
	var label_tint := Color.WHITE if selected or unlocked else Color("#8798bd")
	card.draw_texture_rect(cover, Rect2(12, 9, 73, 73), false, label_tint)
	card.draw_rect(Rect2(12, 9, 73, 73), Color(tint, 0.64), false, 1.0)
	card.draw_rect(Rect2(12, 59, 31, 23), Color("#04102be0"))
	ConcertUI.draw_centered(card, Vector2(27, 71), "%02d" % int(level["index"]), ConcertUI.font_score(), 16, ConcertUI.PAPER, 0.5)
	var title_col := ConcertUI.PAPER if unlocked or selected else ConcertUI.DETAIL
	card.draw_string(ConcertUI.font_bold(), Vector2(104, 39), level["name"], HORIZONTAL_ALIGNMENT_LEFT, 244, 24, title_col)
	var meta := "%s   /   %d BPM" % [str(level["composer"]), int(level["bpm"])]
	card.draw_string(ConcertUI.font_regular(), Vector2(104, 66), meta, HORIZONTAL_ALIGNMENT_LEFT, 255, 16, ConcertUI.DETAIL)
	var diff := int(level["difficulty"])
	var diff_tint: Color = [ConcertUI.ICE, ConcertUI.GOLD, ConcertUI.ROSE][diff - 1]
	ConcertUI.draw_difficulty_pips(card, Vector2(376, 30), diff, diff_tint)
	card.draw_string(ConcertUI.font_bold(), Vector2(421, 36), level["difficulty_label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, diff_tint)
	if unlocked:
		var earned := 0
		for inst in level["instruments"]:
			earned += GameData.get_part_stars(level["id"], inst)
		ConcertUI.draw_star(card, Vector2(389, 60), 8.2, earned > 0)
		var stats := "%d / %d" % [earned, level["instruments"].size() * 3]
		ConcertUI.draw_centered(card, Vector2(431, 60), stats, ConcertUI.font_score(), 18, ConcertUI.GOLD)
	else:
		_draw_lock(card, Vector2(389, 60))
		card.draw_string(ConcertUI.font_regular(), Vector2(407, 66), "未解锁", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ConcertUI.DETAIL)

func _draw_lock(c: CanvasItem, pos: Vector2) -> void:
	c.draw_arc(pos - Vector2(0, 2), 4.4, PI, TAU, 16, ConcertUI.DETAIL, 1.6, true)
	c.draw_rect(Rect2(pos - Vector2(6.5, 2.5), Vector2(13, 10)), ConcertUI.DETAIL)
	c.draw_circle(pos + Vector2(0, 2), 1.4, ConcertUI.INK)

func _build_actions() -> void:
	var demo := ConcertUI.action(self, Rect2(906, 102, 157, 46), "   演奏示范", _demo_selected, "secondary", 17)
	demo.tooltip_text = "自动演奏，不计入成绩"
	demo.draw.connect(func():
		demo.draw_colored_polygon(PackedVector2Array([Vector2(26, 16), Vector2(37, 23), Vector2(26, 30)]), ConcertUI.ICE)
	)
	_preview = ConcertUI.action(self, Rect2(1078, 102, 150, 46), "试听", _toggle_preview, "secondary", 17)
	_mod_mirror_btn = ConcertUI.action(self, Rect2(578, 194, 78, 32), "镜像", _toggle_mirror, "ghost", 15)
	_mod_mirror_btn.tooltip_text = "镜像轨道：左右翻转 4 条轨道"
	_mod_hidden_btn = ConcertUI.action(self, Rect2(664, 194, 78, 32), "渐隐", _toggle_hidden, "ghost", 15)
	_mod_hidden_btn.tooltip_text = "渐隐挑战：音符临近判定线时渐隐"
	_random_btn = ConcertUI.action(self, Rect2(1118, 194, 110, 32), "随机安可", _pick_random_encore, "secondary", 15)
	_random_btn.tooltip_text = "随机选择一首已解锁曲目与声部 (X)"
	_sync_modifiers()
	_part_row = HBoxContainer.new()
	_part_row.position = Vector2(568.0, 482.0)
	_part_row.size = Vector2(666.0, 48.0)
	_part_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_part_row.add_theme_constant_override("separation", 10)
	add_child(_part_row)
	for i in MODES.size():
		var label: String = ["标准演奏", "排练 0.75×", "大师挑战"][i]
		var btn := ConcertUI.action(self, Rect2(578 + 219 * i, 540, 211, 41), label, _choose_mode.bind(i), "ghost", 17)
		btn.tooltip_text = MODE_HINTS[i]
		_modes.append(btn)
	_choose_mode(maxi(0, MODES.find(GameData.selected_play_mode)))
	_stage = ConcertUI.action(self, Rect2(578, 624, 235, 60), "合奏舞台", _open_stage, "secondary", 21)
	_play = ConcertUI.action(self, Rect2(829, 624, 398, 60), "开始演奏", _play_selected, "primary", 24)
	_toast = Label.new()
	_toast.position = Vector2(566.0, 584.0)
	_toast.size = Vector2(670, 30)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.add_theme_font_override("font", ConcertUI.font_bold())
	_toast.add_theme_font_size_override("font_size", 17)
	_toast.add_theme_color_override("font_color", ConcertUI.GOLD)
	add_child(_toast)

func _choose_mode(index: int) -> void:
	GameData.selected_play_mode = MODES[index]
	for i in _modes.size():
		ConcertUI.style_glass_button(_modes[i], 17, "primary" if index == i else "ghost")
	_focus.queue_redraw()

func _toggle_mirror() -> void:
	GameData.mod_mirror = not GameData.mod_mirror
	AudioSynth.play_ui_chime(GameData.mod_mirror)
	_sync_modifiers()

func _toggle_hidden() -> void:
	GameData.mod_hidden = not GameData.mod_hidden
	AudioSynth.play_ui_chime(GameData.mod_hidden)
	_sync_modifiers()

func _sync_modifiers() -> void:
	if _mod_mirror_btn != null:
		ConcertUI.style_glass_button(_mod_mirror_btn, 15, "primary" if GameData.mod_mirror else "ghost")
	if _mod_hidden_btn != null:
		ConcertUI.style_glass_button(_mod_hidden_btn, 15, "primary" if GameData.mod_hidden else "ghost")

func _pick_random_encore() -> void:
	var pool: Array[Dictionary] = []
	for i in GameData.LEVELS.size():
		if not GameData.is_level_unlocked(i):
			continue
		var lvl := GameData.get_level(i)
		var lid := str(lvl["id"])
		for inst_raw in lvl["instruments"]:
			var inst := str(inst_raw)
			if GameData.is_part_unlocked(lid, inst):
				pool.append({"idx": i, "inst": inst})
	if pool.is_empty():
		return
	var candidates: Array[Dictionary] = pool
	if pool.size() > 1:
		var filtered: Array[Dictionary] = []
		for item in pool:
			if int(item["idx"]) != _selected_idx or str(item["inst"]) != _selected_inst:
				filtered.append(item)
		if not filtered.is_empty():
			candidates = filtered
	var pick: Dictionary = candidates[randi() % candidates.size()]
	var target_idx := int(pick["idx"])
	var target_inst := str(pick["inst"])
	var target_diff := int(GameData.get_level(target_idx)["difficulty"])
	AudioSynth.play_ui_chime(true)
	_selected_idx = target_idx
	_selected_inst = target_inst
	if _diff_filter != 0 and _diff_filter != target_diff:
		_filter(0)
	else:
		_select(target_idx)

func _open_stage() -> void:
	if _stage.disabled:
		return
	AudioSynth.stop_ensemble_preview()
	if not _play.disabled:
		GameData.selected_instrument = _selected_inst
	level_selected.emit(_selected_idx)

func _play_selected() -> void:
	if _play.disabled:
		AudioSynth.play_ui_chime(false)
		return
	AudioSynth.stop_ensemble_preview()
	quick_play_requested.emit(_selected_idx, _selected_inst)

func _demo_selected() -> void:
	AudioSynth.stop_ensemble_preview()
	demo_requested.emit(_selected_idx, _selected_inst, _diff_filter)

func _toggle_preview() -> void:
	if AudioSynth.is_ensemble_playing():
		AudioSynth.stop_ensemble_preview()
	else:
		_preview_selected()
	_sync_preview()

func _preview_selected() -> void:
	var level := GameData.get_level(_selected_idx)
	AudioSynth.start_ensemble_preview(level["id"], level["bpm"], [_selected_inst], 0.35)

func _sync_preview() -> void:
	_preview.text = "停止试听" if AudioSynth.is_ensemble_playing() else "试听声部"

func _choose_inst(inst: String) -> void:
	if _selected_inst == inst:
		return
	_selected_inst = inst
	_update_selection(AudioSynth.is_ensemble_playing())

func _update_selection(preview: bool) -> void:
	_arrival = 0.0
	var level := GameData.get_level(_selected_idx)
	var lid: String = level["id"]
	var open := GameData.is_level_unlocked(_selected_idx)
	var available := open and GameData.is_part_unlocked(lid, _selected_inst)
	_stage.disabled = not open
	_play.disabled = not available
	_toast.text = ""
	if not open:
		_toast.text = "通过《%s》的任意声部后解锁" % GameData.get_level(_selected_idx - 1)["name"]
	elif not available:
		var prev_inst: String = level["instruments"][level["instruments"].find(_selected_inst) - 1]
		_toast.text = "先通过本曲的%s声部" % GameData.INSTRUMENT_NAMES[prev_inst]
	_play.text = "开始演奏   /   %s" % GameData.INSTRUMENT_NAMES[_selected_inst] if available else "尚未解锁"
	for child in _part_row.get_children():
		_part_row.remove_child(child)
		child.queue_free()
	for instrument in level["instruments"]:
		var inst := str(instrument)
		var can_play := open and GameData.is_part_unlocked(lid, inst)
		var stars := GameData.get_part_stars(lid, inst)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(122.0, 48.0)
		btn.text = str(GameData.INSTRUMENT_NAMES[inst])
		if stars:
			btn.text += " ★%d" % stars
		if GameData.is_part_master_cleared(lid, inst):
			btn.text += " M"
		if not can_play:
			btn.text = "    " + btn.text
			btn.draw.connect(_draw_lock.bind(btn, Vector2(16, 23)))
		var variant := ("primary" if can_play else "secondary") if _selected_inst == inst else "ghost"
		ConcertUI.style_glass_button(btn, 16 if level.instruments.size() == 5 else 18, variant)
		btn.pressed.connect(_choose_inst.bind(inst))
		_part_row.add_child(btn)
	if preview:
		_preview_selected()
	else:
		AudioSynth.stop_ensemble_preview()
	_sync_preview()
	_focus.queue_redraw()

func _process(delta: float) -> void:
	var dt := minf(delta, 0.06)
	_t += dt
	if _arrival < 1.0 or AudioSynth.is_ensemble_playing():
		_arrival = minf(1.0, _arrival + 4.0 * dt)
		_focus.queue_redraw()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode not in [KEY_ESCAPE, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_V, KEY_X]:
		return
	var vp := get_viewport()
	if vp:
		vp.set_input_as_handled()
	match event.keycode:
		KEY_ESCAPE:
			_leave()
		KEY_UP, KEY_DOWN:
			var i := 0
			while i < _cards.size() - 1 and int(_cards[i].get_meta("level_idx")) != _selected_idx:
				i += 1
			i = clampi(i + (-1 if event.keycode == KEY_UP else 1), 0, _cards.size() - 1)
			_select(int(_cards[i].get_meta("level_idx")))
		KEY_LEFT, KEY_RIGHT:
			var parts: Array = GameData.get_level(_selected_idx)["instruments"]
			var idx := parts.find(_selected_inst) + (-1 if event.keycode == KEY_LEFT else 1)
			_choose_inst(str(parts[posmod(idx, parts.size())]))
		KEY_SPACE:
			_toggle_preview()
		KEY_V:
			_demo_selected()
		KEY_X:
			_pick_random_encore()
		KEY_ENTER, KEY_KP_ENTER:
			_play_selected()

func _draw_stage() -> void:
	var c := _focus
	var level := GameData.get_level(_selected_idx)
	var tint: Color = level["theme_primary"]
	var prof := GameData.get_profile()
	var pulse := AudioSynth.get_beat_pulse()
	ConcertUI.draw_fade(c, Rect2(0, 0, 720, 720), Color("#020922eb"), Color("#02092200"))
	ConcertUI.draw_fade(c, Rect2(0, 0, 1280, 276), Color("#04112be0"), Color("#04112b00"), false)
	ConcertUI.draw_fade(c, Rect2(0, 459, 1280, 261), Color("#02092200"), Color("#020922e8"), false)
	ConcertUI.draw_header(c, "曲库", _coins, _stars)
	c.draw_string(ConcertUI.font_bold(), Vector2(578, 141), level["name"], HORIZONTAL_ALIGNMENT_LEFT, 319, 43, ConcertUI.PAPER)
	var subtitle := "%s   ·   %d BPM" % [level["composer"], int(level["bpm"])]
	c.draw_string(ConcertUI.font_regular(), Vector2(580, 174), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ConcertUI.DETAIL)
	var best := int(prof.get("part_best_score", {}).get("%s:%s" % [level["id"], _selected_inst], 0))
	c.draw_string(ConcertUI.font_regular(), Vector2(1055, 180), "最高分", HORIZONTAL_ALIGNMENT_RIGHT, 77, 16, ConcertUI.DETAIL)
	c.draw_string(ConcertUI.font_score(), Vector2(1138, 183), "%06d" % best, HORIZONTAL_ALIGNMENT_RIGHT, 89, 24, ConcertUI.GOLD)
	var lift := pow(1.0 - _arrival, 3.0) * 18.0
	ConcertUI.draw_soloist(c, _selected_inst, prof["equipped_aura"], Vector2(908, 414 + lift), 206, 133, tint, pulse, _t)
	if AudioSynth.is_ensemble_playing():
		for i in 9:
			var h := (10.0 + 7.0 * sin(_t * 8.0 + i * 3.0) + pulse * 15.0) * (1.0 + cos(i * 0.35) * 0.60)
			for sign_x in [-1, 1]:
				var x := 908 + int(sign_x) * (187 + i * 9)
				c.draw_line(Vector2(x, 343 - h * 0.5), Vector2(x, 347 + h * 0.5), Color(tint, 0.8 - 0.06 * i), 3.0, true)
	if _toast.text.is_empty():
		var mode := MODES.find(GameData.selected_play_mode)
		var hint: String = MODE_HINTS[mode]
		var chart := GameData.get_score(level["id"], _selected_inst)
		var has_accent := false
		var has_chord := false
		var prev_beat := -999.0
		for rn in chart:
			if bool(rn.get("accent", false)):
				has_accent = true
			if absf(float(rn.beat) - prev_beat) < 0.001:
				has_chord = true
			prev_beat = float(rn.beat)
		if mode == 0:
			var features := ""
			if has_chord and has_accent:
				features = " · 含和弦/重音"
			elif has_chord:
				features = " · 含和弦"
			elif has_accent:
				features = " · 含重音"
			var best_acc := GameData.get_part_best_accuracy(level["id"], _selected_inst)
			var acc_str := " · 最佳 %d%%" % best_acc if best_acc > 0 else ""
			hint = "%d 个音符%s%s · 已通过 %d 声部" % [chart.size(), features, acc_str, GameData.get_cleared_parts(level["id"]).size()]
		ConcertUI.draw_centered(c, Vector2(902, 598), hint, ConcertUI.font_regular(), 16, ConcertUI.GOLD if mode == 2 else ConcertUI.ICE)

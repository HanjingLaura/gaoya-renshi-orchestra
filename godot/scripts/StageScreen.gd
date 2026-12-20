extends Control

signal part_selected(instrument_id: String)
signal back_requested()

var _t := 0.0
var _level: Dictionary
var _insts: Array
var _cleared: Array
var _selected: String
var _canvas: Control
var _preview: Button
var _play: Button
var _parts: Array[Button] = []
var _hint := ""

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
	_play = ConcertUI.action(self, Rect2(789, 626, 335, 62), "", _start.bind(""), "primary", 22)
	_layout_parts()
	_update_selected()
	if not _cleared.is_empty():
		_play_preview()
	_sync_preview()

func _layout_parts() -> void:
	var n := _insts.size()
	var spacing := minf(340.0, 1140.0 / n)
	for i in n:
		var x := 640.0 + (i - (n - 1) * 0.5) * spacing
		var center_dist := absf(x - 640.0) / 500.0
		var feet := Vector2(x, 464.0 + 29.0 * center_dist)
		var inst := str(_insts[i])
		var button := Button.new()
		button.position = feet - Vector2(spacing * 0.5, 310)
		button.size = Vector2(spacing, 414)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.flat = true
		for field in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(field, StyleBoxEmpty.new())
		button.pressed.connect(_start.bind(inst))
		button.draw.connect(_draw_performer.bind(button, inst, i))
		_parts.append(button)
		add_child(button)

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
	match event.keycode:
		KEY_ESCAPE:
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
		_:
			return
	var vp := get_viewport()
	if vp:
		vp.set_input_as_handled()

func _draw_performer(button: Button, inst: String, idx: int) -> void:
	var unlocked := GameData.is_part_unlocked(_level["id"], inst)
	var selected := inst == _selected
	var hovering := button.is_hovered() or button.has_focus()
	var performing := inst in _cleared and AudioSynth.is_ensemble_playing()
	var pulse := AudioSynth.get_beat_pulse() if performing else 0.0
	var radius := minf(136.0, button.size.x * 0.40)
	var feet := Vector2(button.size.x * 0.5, 310)
	var colour := ConcertUI.GOLD if selected or hovering else (ConcertUI.ICE if unlocked else Color("#7394c6"))
	var profile := GameData.get_profile()
	var costume: Array = profile["equipped_costumes"] if unlocked else []
	var aura: String = profile["equipped_aura"] if selected else "aura_none"
	var h := 288.0 if _insts.size() < 4 else 259.0
	if hovering:
		h += 6.0
	if selected:
		h += 9.0
	ConcertUI.draw_soloist(button, inst, costume, aura, feet, h, radius, colour, pulse, _t + idx * 0.63)
	var center := feet + Vector2(0, maxf(65.0, radius * 0.28 + 40.0))
	var bounds := Rect2(center - Vector2(87, 34), Vector2(174, 68))
	button.draw_style_box(ConcertUI.make_glass_stylebox(Color("#142d57ed") if selected else Color("#071632e3"), Color(colour, 0.98 if hovering or selected else 0.43), 8, 1, 0), bounds)
	ConcertUI.draw_centered(button, center - Vector2(0, 11), GameData.INSTRUMENT_NAMES[inst], ConcertUI.font_bold(), 22, colour if selected else ConcertUI.PAPER, 1.5)
	if unlocked:
		var stars := GameData.get_part_stars(_level["id"], inst)
		for i in 3:
			ConcertUI.draw_star(button, center + Vector2((i - 1) * 24, 15), 8, i < stars)
	else:
		ConcertUI.draw_centered(button, center + Vector2(0, 15), "未解锁", ConcertUI.font_regular(), 15, ConcertUI.DETAIL)
	if hovering or selected:
		ConcertUI.draw_twinkle(button, Vector2(center.x, bounds.position.y), 6.0, colour)

func _draw_contents() -> void:
	var c := _canvas
	ConcertUI.draw_fade(c, Rect2(0, 0, 1280, 219), Color("#061233ce"), Color("#06123300"), false)
	ConcertUI.draw_top_bar_bg(c, 1280, 76)
	c.draw_string(ConcertUI.font_bold(), Vector2(177, 48), "合奏舞台", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, ConcertUI.PAPER)
	ConcertUI.draw_centered(c, Vector2(640, 37), _level["name"], ConcertUI.font_bold(), 33, ConcertUI.GOLD, 4.0)
	var composer := "%s   ·   %d BPM" % [_level["composer"], int(_level["bpm"])]
	ConcertUI.draw_centered(c, Vector2(640, 106), composer, ConcertUI.font_regular(), 19, ConcertUI.PAPER)
	if _hint.is_empty():
		var label := "已通过   %d / %d   声部" % [_cleared.size(), _insts.size()]
		c.draw_string(ConcertUI.font_bold(), Vector2(168, 649), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ConcertUI.PAPER)
		var detail := "通关至少 1 个声部后，即可在此试听乐团合奏" if _cleared.is_empty() else "试听仅播放你已通关的声部，点击乐手可单独重奏"
		c.draw_string(ConcertUI.font_regular(), Vector2(169, 679), detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ConcertUI.DETAIL)
	else:
		c.draw_string(ConcertUI.font_bold(), Vector2(168, 666), _hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ConcertUI.GOLD)

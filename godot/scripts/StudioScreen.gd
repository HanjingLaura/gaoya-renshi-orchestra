extends Control

# Free Jam Studio: Play all 16 real-sampled FluidR3_GM instruments with keyboard or mouse/touch,
# octave shift, sustain toggle, signature motif demo, and woodblock metronome (60-160 BPM).

signal back_requested()

const WHITE_NOTES := [
	{"key": KEY_A, "label": "A", "semi": 0, "name": "C"},
	{"key": KEY_S, "label": "S", "semi": 2, "name": "D"},
	{"key": KEY_D, "label": "D", "semi": 4, "name": "E"},
	{"key": KEY_F, "label": "F", "semi": 5, "name": "F"},
	{"key": KEY_G, "label": "G", "semi": 7, "name": "G"},
	{"key": KEY_H, "label": "H", "semi": 9, "name": "A"},
	{"key": KEY_J, "label": "J", "semi": 11, "name": "B"},
	{"key": KEY_K, "label": "K", "semi": 12, "name": "C"},
	{"key": KEY_L, "label": "L", "semi": 14, "name": "D"},
]
const BLACK_NOTES := [
	{"key": KEY_W, "label": "W", "semi": 1, "pos": 0.68},
	{"key": KEY_E, "label": "E", "semi": 3, "pos": 1.68},
	{"key": KEY_T, "label": "T", "semi": 6, "pos": 3.68},
	{"key": KEY_Y, "label": "Y", "semi": 8, "pos": 4.68},
	{"key": KEY_U, "label": "U", "semi": 10, "pos": 5.68},
	{"key": KEY_O, "label": "O", "semi": 13, "pos": 7.68},
]
const KB_RECT := Rect2(190, 514, 900, 178)

var _inst := "piano"
var _octave := 0
var _sustain := true
var _metro_on := false
var _metro_bpm := 100
var _metro_acc := 0.0
var _metro_pulse := 0.0
var _bounce := 0.0
var _t := 0.0
var _last_note_lbl := "按 A–L / W–O 或点击琴键演奏"
var _active_keys := {}
var _active_tokens := {}
var _floats: Array[Dictionary] = []
var _canvas: Control
var _inst_btns: Array[Button] = []
var _oct_btn: Button
var _sus_btn: Button
var _metro_btn: Button
var _bpm_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	AudioSynth.preload_instrument("ui_fx")
	AudioSynth.preload_instrument(_inst)
	ConcertUI.add_concert_backdrop(self, 640.0, 0.86)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_studio)
	_canvas.gui_input.connect(_on_pointer)
	add_child(_canvas)
	ConcertUI.add_back(self, _exit_studio)
	ConcertUI.add_mute(self)
	_build_controls()

func _build_controls() -> void:
	# 16 instrument buttons (2 rows x 8 cols)
	for i in GameData.AVATAR_CHOICES.size():
		var iid := str(GameData.AVATAR_CHOICES[i])
		var col := i % 8
		var row := i / 8
		var btn := ConcertUI.action(self, Rect2(130 + col * 128, 378 + row * 38, 120, 32), str(GameData.INSTRUMENT_NAMES.get(iid, iid)), _select_inst.bind(iid), "primary" if iid == _inst else "ghost", 14)
		_inst_btns.append(btn)
	_oct_btn = ConcertUI.action(self, Rect2(190, 464, 150, 36), "八度：C4", _cycle_octave, "secondary", 15)
	_sus_btn = ConcertUI.action(self, Rect2(354, 464, 140, 36), "延音：开", _toggle_sustain, "primary", 15)
	ConcertUI.action(self, Rect2(508, 464, 150, 36), "示范乐句 ♪", _play_motif, "secondary", 15)
	_metro_btn = ConcertUI.action(self, Rect2(692, 464, 154, 36), "节拍器：关", _toggle_metro, "ghost", 15)
	ConcertUI.action(self, Rect2(858, 464, 46, 36), "−", _adjust_bpm.bind(-10), "ghost", 18)
	_bpm_lbl = Label.new()
	_bpm_lbl.position = Vector2(910, 466)
	_bpm_lbl.size = Vector2(124, 32)
	_bpm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bpm_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bpm_lbl.text = "%d BPM" % _metro_bpm
	_bpm_lbl.add_theme_font_override("font", ConcertUI.font_score())
	_bpm_lbl.add_theme_font_size_override("font_size", 19)
	_bpm_lbl.add_theme_color_override("font_color", ConcertUI.GOLD)
	add_child(_bpm_lbl)
	ConcertUI.action(self, Rect2(1040, 464, 46, 36), "+", _adjust_bpm.bind(10), "ghost", 18)

func _select_inst(iid: String) -> void:
	_inst = iid
	AudioSynth.preload_instrument(iid)
	AudioSynth.play_instrument_motif(iid, 0.36)
	_bounce = 1.0
	for i in GameData.AVATAR_CHOICES.size():
		var active := str(GameData.AVATAR_CHOICES[i]) == _inst
		ConcertUI.style_glass_button(_inst_btns[i], 14, "primary" if active else "ghost")

func _cycle_octave() -> void:
	_octave = -1 if _octave == 1 else _octave + 1
	_oct_btn.text = "八度：C%d" % (4 + _octave)
	AudioSynth.play_ui_chime(true)

func _toggle_sustain() -> void:
	_sustain = not _sustain
	_sus_btn.text = "延音：开" if _sustain else "延音：关"
	ConcertUI.style_glass_button(_sus_btn, 15, "primary" if _sustain else "ghost")

func _play_motif() -> void:
	AudioSynth.play_instrument_motif(_inst, 0.45)
	_bounce = 1.0

func _toggle_metro() -> void:
	_metro_on = not _metro_on
	_metro_acc = 0.0
	_metro_btn.text = "节拍器：开" if _metro_on else "节拍器：关"
	ConcertUI.style_glass_button(_metro_btn, 15, "primary" if _metro_on else "ghost")

func _adjust_bpm(delta: int) -> void:
	_metro_bpm = clampi(_metro_bpm + delta, 60, 160)
	_bpm_lbl.text = "%d BPM" % _metro_bpm

func _note_on(semi: int, label_name: String) -> void:
	var midi := 60 + _octave * 12 + semi
	if _active_keys.has(semi):
		return
	_active_keys[semi] = true
	var tok := AudioSynth.play_note(_inst, midi, 1.4 if _sustain else 0.35, 0.72)
	_active_tokens[semi] = tok
	_bounce = 1.0
	var names := ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
	var oct := (midi / 12) - 1
	_last_note_lbl = "%s · %s%d" % [str(GameData.INSTRUMENT_NAMES.get(_inst, _inst)), names[midi % 12], oct]
	_floats.append({"x": 640.0 + (float(semi) - 6.5) * 34.0, "y": 124.0, "t": 0.0, "txt": "♪ " + names[midi % 12]})

func _note_off(semi: int) -> void:
	_active_keys.erase(semi)
	if not _sustain and _active_tokens.has(semi):
		AudioSynth.stop_voice(int(_active_tokens[semi]), 0.14)
	_active_tokens.erase(semi)

func _hit_key(pos: Vector2) -> Dictionary:
	if not KB_RECT.has_point(pos):
		return {}
	var ww := KB_RECT.size.x / float(WHITE_NOTES.size())
	var bw := ww * 0.58
	var bh := KB_RECT.size.y * 0.60
	if pos.y <= KB_RECT.position.y + bh:
		for bn in BLACK_NOTES:
			var bx := KB_RECT.position.x + float(bn.pos) * ww
			if pos.x >= bx and pos.x <= bx + bw:
				return bn
	var idx := clampi(floori((pos.x - KB_RECT.position.x) / ww), 0, WHITE_NOTES.size() - 1)
	return WHITE_NOTES[idx]

func _on_pointer(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var k := _hit_key(ev.position)
		if not k.is_empty():
			if ev.pressed:
				_note_on(int(k.semi), str(k.label))
			else:
				_note_off(int(k.semi))
	elif ev is InputEventScreenTouch:
		var k := _hit_key(ev.position)
		if not k.is_empty():
			if ev.pressed:
				_note_on(int(k.semi), str(k.label))
			else:
				_note_off(int(k.semi))

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or event.echo:
		return
	var code := int(event.keycode)
	if code == KEY_ESCAPE and event.pressed:
		get_viewport().set_input_as_handled()
		_exit_studio()
		return
	for list in [BLACK_NOTES, WHITE_NOTES]:
		for item in list:
			if int(item.key) == code:
				get_viewport().set_input_as_handled()
				if event.pressed:
					_note_on(int(item.semi), str(item.label))
				else:
					_note_off(int(item.semi))
				return

func _exit_studio() -> void:
	AudioSynth.stop_motif()
	AudioSynth.stop_all_voices()
	back_requested.emit()

func _process(raw_delta: float) -> void:
	var dt := clampf(raw_delta, 0.0, 0.05)
	_t += dt
	_bounce = maxf(0.0, _bounce - dt * 3.8)
	_metro_pulse = maxf(0.0, _metro_pulse - dt * 4.5)
	if _metro_on:
		var interval := 60.0 / float(_metro_bpm)
		_metro_acc += dt
		if _metro_acc >= interval:
			_metro_acc -= interval
			_metro_pulse = 1.0
			AudioSynth.play_note("ui_fx", 77, 0.08, 0.24)
	for i in range(_floats.size() - 1, -1, -1):
		_floats[i].t = float(_floats[i].t) + dt
		if float(_floats[i].t) > 0.9:
			_floats.remove_at(i)
	_canvas.queue_redraw()

func _draw_studio() -> void:
	var c := _canvas
	ConcertUI.draw_menu_shade(c, 0.0)
	ConcertUI.draw_header(c, "自由弹奏琴房", int(GameData.get_profile().coins))
	var prof := GameData.get_profile()
	ConcertUI.draw_soloist(c, _inst, str(prof.equipped_aura), Vector2(640, 312), 204, 114, ConcertUI.GOLD, maxf(_bounce, _metro_pulse * 0.35), _t)
	ConcertUI.draw_centered(c, Vector2(640, 356), _last_note_lbl, ConcertUI.font_bold(), 19, ConcertUI.GOLD)
	if _metro_on:
		c.draw_circle(Vector2(674, 482), 8.0 + _metro_pulse * 4.0, Color(ConcertUI.GOLD, 0.4 + _metro_pulse * 0.6), true, -1, true)
	for fl in _floats:
		var k := float(fl.t) / 0.9
		ConcertUI.draw_centered(c, Vector2(float(fl.x), float(fl.y) - k * 54.0), str(fl.txt), ConcertUI.font_bold(), 24, Color(ConcertUI.GOLD, 1.0 - k))
	# Draw 15-key piano
	var ww := KB_RECT.size.x / float(WHITE_NOTES.size())
	for i in WHITE_NOTES.size():
		var wn: Dictionary = WHITE_NOTES[i]
		var pressed := _active_keys.has(int(wn.semi))
		var r := Rect2(KB_RECT.position.x + i * ww + 2, KB_RECT.position.y + (3 if pressed else 0), ww - 4, KB_RECT.size.y - (3 if pressed else 0))
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#ffdf88") if pressed else Color("#f7f4eb"), Color("#8ca2c8"), 8, 1, 0), r)
		ConcertUI.draw_centered(c, Vector2(r.get_center().x, r.end.y - 44), str(wn.name), ConcertUI.font_score(), 20, Color("#1a2648"))
		ConcertUI.draw_centered(c, Vector2(r.get_center().x, r.end.y - 18), str(wn.label), ConcertUI.font_score(), 15, Color("#566c96"))
	var bw := ww * 0.58
	var bh := KB_RECT.size.y * 0.60
	for bn in BLACK_NOTES:
		var pressed := _active_keys.has(int(bn.semi))
		var r := Rect2(KB_RECT.position.x + float(bn.pos) * ww, KB_RECT.position.y + (2 if pressed else 0), bw, bh)
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#ffbb5e") if pressed else Color("#101b36"), Color("#5674b0"), 6, 1, 0), r)
		ConcertUI.draw_centered(c, Vector2(r.get_center().x, r.end.y - 20), str(bn.label), ConcertUI.font_score(), 14, Color("#101b36") if pressed else ConcertUI.GOLD)

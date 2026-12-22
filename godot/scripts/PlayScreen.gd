extends Control

# Note projection, touch hit testing and the shader all share this logical viewport.
signal finish_requested()
signal back_requested()

const StageEffects = preload("res://scripts/StageEffects.gd")
const CENTER := 640.0
const Y_FAR := 194.0
const Y_JUDGE := 586.0
const HALF_FAR := 108.0
const HALF_JUDGE := 460.0
const LANE_KEYS := [KEY_D, KEY_F, KEY_J, KEY_K]
const KEY_LANES := {
	KEY_D: 0, KEY_1: 0, KEY_A: 0, KEY_LEFT: 0,
	KEY_F: 1, KEY_2: 1, KEY_S: 1, KEY_DOWN: 1,
	KEY_J: 2, KEY_3: 2, KEY_UP: 2,
	KEY_K: 3, KEY_4: 3, KEY_L: 3, KEY_SEMICOLON: 3, KEY_RIGHT: 3,
}
const LANE_LABELS := ["D", "F", "J", "K"]
const LEAD_IN := 0.9
const APPROACH := 2.12
const CURVE := 1.2
const WIN_PERFECT := 0.095
const WIN_GOOD := 0.175
const WIN_OFFSET := 0.265
const TAIL_PERFECT := 0.150
const TAIL_EARLY := 0.220
const TAIL_LATE := 0.300
const FEVER_AT := 12
const RESUME_TIME := 1.2
const GOLD := Color("ffdb76")
const ICE := Color("55deff")
const ROSE := Color("ff70be")
const INK := Color("07102d")
const CREAM := Color("fff9e4")
const GRADE_COLORS := {
	"perfect": Color("ffe189"), "good": Color("79edff"), "offset": Color("ffab62"),
	"miss": Color("ff647f"), "break": Color("ff7587"), "hold": Color("ffd76b"),
}
const GRADE_LABELS := {
	"perfect": "PERFECT", "good": "GOOD", "offset": "OFF",
	"miss": "MISS", "break": "BREAK", "hold": "HOLD",
}

var level_idx := 0
var instrument := "flute"
var level_data: Dictionary = {}
var sec_per_beat := 0.5769
var notes: Array[Dictionary] = []
var _next_beat := 0
var _beat_pulse := 0.0
var _audio_time := 0.0
var song_time := 0.0
var song_end_time := 20.0
var finished := false
var paused := false
var _start_usec := 0
var _resume_until := 0
var _audio_offset_ms := 0
var _scroll_speed := 1.0
var _theme_tint := GOLD
var _left := ICE
var _right := ROSE
var _hold := GOLD
var _aura_id := "aura_none"
var _hit_fx_id := "fx_prism"
var _demo := false
var _play_mode := "normal"
var _mirror := false
var _hidden := false
var chord_groups: Array[Dictionary] = []
var _chord_bursts: Array[Dictionary] = []
var _recent_offsets: Array[Dictionary] = []
var _accent_total := 0
var _accent_hits := 0
var _fever_bonus_charge := 0
var _relay_partner: Dictionary = {}
var _relay_notes: Array[Dictionary] = []
var _relay_cursor := 0
var _relay_pulse := 0.0
var _tour_ctx: Dictionary = {}
var _active_trills: Array[Dictionary] = []
var _active_gliss: Array[Dictionary] = []
var _gliss_bursts: Array[Dictionary] = []
var _gliss_arps: Array[Dictionary] = []
var _trill_bonus_total := 0
var _gliss_bonus_total := 0
var _back_id := "back_none"
var _podium_id := "podium_star"
var qa_freeze_mode := false

# A held lane stays down until its last physical input is released.
var _lane_sources: Array[Array] = [[], [], [], []]
var _pointer_lanes: Dictionary = {}
var lane_down := [false, false, false, false]
var lane_glow := Vector4.ZERO
var lane_flash := Vector4.ZERO
var lane_hold_glow := Vector4.ZERO
var lane_miss_dim := Vector4.ZERO
var _lane_recoil := Vector4.ZERO
var _hit_shake := 0.0
var _milestone_t := 0.0
var _milestone_label := ""
var active_holds := [-1, -1, -1, -1]

var score := 0
var combo := 0
var max_combo := 0
var counts := {"perfect": 0, "good": 0, "offset": 0, "miss": 0}
var total_judged := 0
var weighted_hits := 0.0
var fever_hits := 0
var fever_bonus := 0
var broken_holds := 0
var _nonperfect_tails := 0
var _timings: Array[Dictionary] = []
var _combo_pulse := 0.0
var _combo_tier_vis := 0.0
var _chord_flash := 0.0
var _fever_light := 0.0
var _fever_entry := 0.0
var _gain := 0
var _gain_pulse := 0.0
var _sway := 0.0
var _effects := StageEffects.new()
var _bounce := 0.0
var _lean := 0.0
var _recoil := 0.0
var hit_bursts: Array[Dictionary] = []
var _judgments: Array[Dictionary] = []
var _visible: Array[Dictionary] = []

var _background: TextureRect
var _stage: ShaderMaterial
var _track_layer: Control
var _note_layer: Control
var _hud: Control
var _pause_btn: Button
var _mute_btn: Button
var _demo_exit: Button
var _pause_detail: Label
var _pause_backdrop: ColorRect
var _pause_modal: PanelContainer
var _offset_val_lbl: Label
var _speed_val_lbl: Label
var _modal_mute_btn: Button
const CAL_INTERVAL := 0.600
const CAL_MAX_TAPS := 8
var _cal_modal: PanelContainer
var _cal_ring: Control
var _cal_status_lbl: Label
var _cal_apply_btn: Button
var _cal_active := false
var _cal_clock := 0.0
var _cal_last_beat := -1
var _cal_pulse := 0.0
var _cal_taps_ms: Array[int] = []
var _cal_last_err_text := ""
var _cal_suggested_ms := 0

static func compute_calibration_offset_ms(samples_ms: Array) -> int:
	if samples_ms.is_empty():
		return 0
	var sorted: Array[int] = []
	for s in samples_ms:
		sorted.append(int(s))
	sorted.sort()
	var n := sorted.size()
	var median := float(sorted[n / 2]) if n % 2 == 1 else (float(sorted[n / 2 - 1]) + float(sorted[n / 2])) * 0.5
	return clampi(roundi(median / 5.0) * 5, -120, 120)

func setup(p_level_idx: int, p_instrument: String, demo := false, play_mode := "", mirror := false, hidden := false, p_relay_partner: Dictionary = {}, p_tour_ctx: Dictionary = {}) -> void:
	if play_mode.is_empty():
		play_mode = GameData.selected_play_mode
	if play_mode not in ["practice", "master"]:
		play_mode = "normal"
	var eff_mirror: bool = mirror and not demo
	var eff_hidden: bool = hidden and not demo
	var changed := _play_mode != play_mode or level_idx != p_level_idx or instrument != p_instrument or _demo != demo or _mirror != eff_mirror or _hidden != eff_hidden or _relay_partner != p_relay_partner or _tour_ctx != p_tour_ctx
	level_idx = p_level_idx
	instrument = p_instrument
	_demo = demo
	_play_mode = play_mode
	_mirror = eff_mirror
	_hidden = eff_hidden
	_relay_partner = p_relay_partner.duplicate(true)
	_tour_ctx = p_tour_ctx.duplicate(true)
	level_data = GameData.get_level(level_idx)
	sec_per_beat = 60.0 / maxf(30.0, float(level_data.bpm))
	if _play_mode == "practice":
		sec_per_beat /= 0.75
	if is_node_ready() and changed:
		_restart_song()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	if level_data.is_empty():
		setup(GameData.selected_level_index, GameData.selected_instrument)
	_build_scene_layers()
	_build_pause_ui()
	_restart_song()

func _load_preferences() -> void:
	var st := GameData.get_settings()
	_audio_offset_ms = int(st.get("audio_offset_ms", 0))
	_scroll_speed = clampf(float(st.get("scroll_speed", 1.0)), 0.75, 1.6)
	var theme := GameData.get_equipped_theme()
	_theme_tint = theme.get("accent", GOLD)
	_background.texture = ConcertUI.stage_texture(str(theme.id))
	_left = ICE
	_right = ROSE
	_hold = GOLD
	if str(theme.id) != "theme_classic":
		_left = ICE.lerp(theme.get("secondary", ICE), 0.58)
		_right = ROSE.lerp(theme.get("hold", ROSE), 0.54)
		_hold = GOLD.lerp(_theme_tint, 0.30)
	_back_id = str(GameData.get_equipped_back().id)
	_podium_id = str(GameData.get_equipped_podium().id)
	_aura_id = str(GameData.get_equipped_aura().get("id", "aura_none"))
	_hit_fx_id = str(GameData.get_equipped_hit_fx().get("id", "fx_prism"))
	_stage.set_shader_parameter("theme_tint", _rgb(_theme_tint))
	_stage.set_shader_parameter("left_tint", _rgb(_left))
	_stage.set_shader_parameter("right_tint", _rgb(_right))

func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)

static func _note_notation(dur_beats: float) -> String:
	if dur_beats <= 0.35:
		return "sixteenth"
	if dur_beats <= 0.65:
		return "eighth"
	if dur_beats <= 0.85:
		return "dotted_eighth"
	if dur_beats < 1.45:
		return "quarter"
	if dur_beats < 1.85:
		return "dotted_quarter"
	if dur_beats < 2.75:
		return "half"
	if dur_beats < 3.5:
		return "dotted_half"
	return "whole"

func _build_chart() -> void:
	notes.clear()
	chord_groups.clear()
	_accent_total = 0
	_accent_hits = 0
	_fever_bonus_charge = 0
	var group := {}
	var lid := str(level_data.id)
	var raw := GameData.get_score(lid, instrument)
	var max_t := 0.0
	var last_hold := [-1, -1, -1, -1]
	for rn in raw:
		var dur_beats := float(rn.dur)
		var hit_t := LEAD_IN + float(rn.beat) * sec_per_beat
		var dur := dur_beats * sec_per_beat
		var lane := (3 - int(rn.lane)) if _mirror else int(rn.lane)
		var special := str(rn.get("special", ""))
		var kind := special if special in ["trill", "gliss"] else ("half" if dur_beats >= 1.5 else "tap")
		var prev := int(last_hold[lane])
		if prev >= 0 and is_equal_approx(float(notes[prev].end_time), hit_t):
			# A new tap can be due on the exact beat of a release.
			notes[prev].joined_tail = true
		last_hold[lane] = notes.size() if kind == "half" else -1
		var accent := bool(rn.get("accent", false))
		if accent:
			_accent_total += 1
		var chord_group_idx := -1
		# Scores are in beat order. Keep references to the actual heads for bridge visibility.
		if group.is_empty() or absf(hit_t - float(group.hit_time)) >= 0.001:
			group = {"hit_time": hit_t, "lanes": [], "indices": []}
		if lane not in group.lanes:
			group.lanes.append(lane)
			group.indices.append(notes.size())
			if group.lanes.size() == 2:
				chord_group_idx = chord_groups.size()
				notes[group.indices[0]].chord_group_idx = chord_group_idx
				chord_groups.append(group)
		var gliss_to := clampi(int(rn.get("gliss_to", 3)), 0, 3)
		if _mirror and kind == "gliss":
			gliss_to = 3 - gliss_to
		notes.append({
			"accent": accent,
			"chord_group_idx": chord_group_idx,
			"hit_time": hit_t, "dur_sec": dur, "end_time": hit_t + dur,
			"kind": kind, "notation": _note_notation(dur_beats), "lane": lane,
			"midi": int(rn.midi), "voice_token": 0,
			"state": "pending", "joined_tail": false,
			"trill_hits": maxi(2, int(rn.get("trill_hits", 3))) if kind == "trill" else 0,
			"trill_done": 0,
			"gliss_to": gliss_to,
			"judge_code": "M",
		})
		max_t = maxf(max_t, hit_t + dur)
	song_end_time = max_t + 1.4
	# Strict solo gameplay unless explicitly running a cross-device friend relay duet.
	AudioSynth.preload_piece(lid, instrument)
	_relay_notes.clear()
	_relay_cursor = 0
	if not _relay_partner.is_empty() and not _demo:
		var p_inst := str(_relay_partner.get("inst", "")).replace("-", "_")
		if not p_inst.is_empty() and p_inst != instrument:
			AudioSynth.preload_instrument(p_inst)
			var mask := str(_relay_partner.get("mask", ""))
			if mask.is_empty() and _relay_partner.has("hm"):
				mask = GameData.decode_rle_hit_mask(str(_relay_partner.get("hm", "")), 1024)
			var p_raw := GameData.get_score(lid, p_inst)
			for i in p_raw.size():
				var prn: Dictionary = p_raw[i]
				var hit_ok := true
				if i < mask.length() and mask[i] == "M":
					hit_ok = false
				_relay_notes.append({
					"hit_time": LEAD_IN + float(prn.beat) * sec_per_beat,
					"dur_sec": float(prn.dur) * sec_per_beat,
					"midi": int(prn.midi),
					"inst": p_inst,
					"play": hit_ok,
				})
			_relay_notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.hit_time) < float(b.hit_time))

func _restart_song() -> void:
	AudioSynth.stop_all_voices()
	_load_preferences()
	_build_chart()
	_demo_exit.visible = _demo
	_pause_detail.text = "%s  ·  %s  ·  %d BPM" % [level_data.name, GameData.INSTRUMENT_NAMES[instrument], level_data.bpm]
	_clear_inputs()
	_next_beat = -1
	score = 0
	combo = int(_tour_ctx.get("initial_combo", 0)) if not _tour_ctx.is_empty() else 0
	max_combo = combo
	_active_trills.clear()
	_active_gliss.clear()
	_gliss_bursts.clear()
	_gliss_arps.clear()
	_trill_bonus_total = 0
	_gliss_bonus_total = 0
	_relay_pulse = 0.0
	counts = {"perfect": 0, "good": 0, "offset": 0, "miss": 0}
	total_judged = 0
	weighted_hits = 0.0
	fever_hits = 0
	fever_bonus = 0
	broken_holds = 0
	_nonperfect_tails = 0
	_timings.clear()
	_effects.hits.clear()
	hit_bursts.clear()
	_chord_bursts.clear()
	_recent_offsets.clear()
	_judgments.clear()
	active_holds = [-1, -1, -1, -1]
	lane_glow = Vector4.ZERO
	lane_flash = Vector4.ZERO
	lane_hold_glow = Vector4.ZERO
	lane_miss_dim = Vector4.ZERO
	_lane_recoil = Vector4.ZERO
	_hit_shake = 0.0
	_milestone_t = 0.0
	_milestone_label = ""
	_combo_pulse = 0.0
	_combo_tier_vis = 0.0
	_chord_flash = 0.0
	_fever_light = 0.0
	_fever_entry = 0.0
	_gain_pulse = 0.0
	_sway = 0.0
	_bounce = 0.0
	_lean = 0.0
	_recoil = 0.0
	_beat_pulse = 0.0
	_resume_until = 0
	finished = false
	paused = false
	_cal_close()
	_pause_backdrop.visible = false
	_pause_modal.visible = false
	_audio_time = 0.0
	song_time = 0.0 if _demo else -float(_audio_offset_ms) / 1000.0
	_redraw_layers()
	_start_usec = Time.get_ticks_usec()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if is_node_ready() and not is_queued_for_deletion():
			_set_paused(true)

func _build_scene_layers() -> void:
	_background = TextureRect.new()
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	_background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_background.mouse_filter = MOUSE_FILTER_IGNORE
	_stage = ShaderMaterial.new()
	_stage.shader = preload("res://shaders/perspective_lane.gdshader")
	_stage.set_shader_parameter("track", Vector4(Y_FAR, Y_JUDGE, HALF_FAR, HALF_JUDGE))
	_stage.set_shader_parameter("curve", CURVE)
	_background.material = _stage
	add_child(_background)
	_track_layer = _make_layer(_draw_track)
	_track_layer.mouse_filter = MOUSE_FILTER_STOP
	_track_layer.gui_input.connect(_on_track_input)
	_note_layer = _make_layer(_draw_notes)
	_hud = _make_layer(_draw_hud)
	_pause_btn = _icon_button(Vector2(26, 26), "暂停演奏  Esc", true)
	_pause_btn.pressed.connect(func(): _set_paused(true))
	_mute_btn = _icon_button(Vector2(88, 26), "静音", false)
	_mute_btn.pressed.connect(_toggle_mute)
	_demo_exit = ConcertUI.action(self, Rect2(1096, 27, 148, 48), "退出示范", _exit_performance, "secondary", 19)
	_demo_exit.tooltip_text = "退出示范  Esc"

func _make_layer(paint: Callable) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.draw.connect(paint)
	add_child(layer)
	return layer

func _icon_button(pos: Vector2, tip: String, pause_icon: bool) -> Button:
	var btn := Button.new()
	btn.tooltip_text = tip
	btn.flat = true
	btn.focus_mode = FOCUS_NONE
	btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	btn.position = pos
	btn.size = Vector2(50, 50)
	for state in ["normal", "hover", "pressed"]:
		btn.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	btn.draw.connect(_draw_action.bind(btn, pause_icon))
	add_child(btn)
	return btn

func _draw_action(btn: Button, pause_icon: bool) -> void:
	var hot := btn.is_hovered()
	var col := Color.WHITE if hot else Color("d5e8ff")
	var center := Vector2(25, 25)
	btn.draw_circle(center, 23.5, Color("203353eb") if hot else Color("08152bc0"), true, -1.0, true)
	btn.draw_arc(center, 23, 0.0, TAU, 48, Color(col, 0.85 if hot else 0.44), 1.4, true)
	if pause_icon:
		for dx in [-4, 4]:
			btn.draw_line(center + Vector2(dx, -9), center + Vector2(dx, 9), col, 4.8, true)
	else:
		btn.draw_colored_polygon(PackedVector2Array([Vector2(14, 21), Vector2(19, 21), Vector2(25, 15), Vector2(25, 35), Vector2(19, 29), Vector2(14, 29)]), col)
		if AudioSynth.is_muted():
			btn.draw_line(Vector2(29, 21), Vector2(37, 29), col, 2.3, true)
			btn.draw_line(Vector2(29, 29), Vector2(37, 21), col, 2.3, true)
		else:
			for r in [7.0, 11.0]:
				btn.draw_arc(center, r, -0.80, 0.80, 14, col, 2.1, true)

# Pause, calibration and input.
func _build_pause_ui() -> void:
	_pause_backdrop = ColorRect.new()
	_pause_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pause_backdrop.color = Color("040821d1")
	_pause_backdrop.mouse_filter = MOUSE_FILTER_STOP
	add_child(_pause_backdrop)
	_pause_modal = PanelContainer.new()
	_pause_modal.position = Vector2(354, 128)
	_pause_modal.size = Vector2(572, 464)
	var panel := ConcertUI.make_glass_stylebox(Color("0d1736fa"), Color("accaf58c"), 12, 1, 24)
	panel.set_content_margin_all(28)
	_pause_modal.add_theme_stylebox_override("panel", panel)
	add_child(_pause_modal)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 15)
	_pause_modal.add_child(list)
	var title := _label(list, "示范暂停" if _demo else "演出暂停", 30, CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_detail = _label(list, "", 17, Color("b1cdec"))
	_pause_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_offset_val_lbl = _stepper(list, "音频延迟", "10 ms", _adjust_offset)
	var off_row: HBoxContainer = list.get_child(-1)
	var cal_btn := _button(off_row, "节拍校准", "secondary", _cal_open, 15)
	cal_btn.custom_minimum_size.x = 98
	_speed_val_lbl = _stepper(list, "音符流速", "0.05x", _adjust_speed)
	var vol_row := _row(list)
	_label(vol_row, "演奏音量", 19, CREAM)
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = AudioSynth.get_master_volume()
	volume.size_flags_horizontal = SIZE_EXPAND_FILL
	volume.size_flags_vertical = SIZE_SHRINK_CENTER
	var track := StyleBoxFlat.new()
	track.set_corner_radius_all(3)
	track.bg_color = Color("283c64")
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	volume.add_theme_stylebox_override("slider", track)
	var filled := track.duplicate() as StyleBoxFlat
	filled.bg_color = GOLD
	volume.add_theme_stylebox_override("grabber_area", filled)
	volume.add_theme_stylebox_override("grabber_area_highlight", filled)
	volume.value_changed.connect(func(v: float): AudioSynth.set_master_volume(v, true))
	vol_row.add_child(volume)
	_modal_mute_btn = _button(vol_row, "", "secondary", _toggle_mute, 16)
	var resume := _button(list, "继续示范" if _demo else "继续演奏", "primary", _set_paused.bind(false), 21)
	resume.custom_minimum_size.y = 52
	var actions := _row(list)
	_button(actions, "退出示范" if _demo else "退出演奏", "secondary", _exit_performance, 18).size_flags_horizontal = SIZE_EXPAND_FILL
	var restart_btn := _button(actions, "重新示范 (R)" if _demo else "重新演奏 (R)", "secondary", _restart_song, 18)
	restart_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	restart_btn.tooltip_text = "快捷键 R"
	_sync_mute_ui()
	_sync_calibration_labels()
	_build_calibration_ui(panel)

func _build_calibration_ui(panel: StyleBoxFlat) -> void:
	_cal_modal = PanelContainer.new()
	_cal_modal.position = Vector2(354, 122)
	_cal_modal.size = Vector2(572, 476)
	_cal_modal.visible = false
	_cal_modal.add_theme_stylebox_override("panel", panel.duplicate())
	add_child(_cal_modal)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_cal_modal.add_child(col)
	var heading := _label(col, "8 拍节拍延迟校准", 28, GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tip := _label(col, "听木鱼节拍，按 空格 / D F J K 或点击圆环 8 次", 16, Color("b1cdec"))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cal_ring = Control.new()
	_cal_ring.custom_minimum_size = Vector2(510, 196)
	_cal_ring.mouse_filter = MOUSE_FILTER_STOP
	_cal_ring.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_cal_ring.draw.connect(_draw_cal_ring)
	_cal_ring.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_cal_tap()
		elif ev is InputEventScreenTouch and ev.pressed:
			_cal_tap()
	)
	col.add_child(_cal_ring)
	_cal_status_lbl = _label(col, "准备就绪，跟随木鱼节奏敲击", 17, CREAM)
	_cal_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var btns := _row(col)
	_button(btns, "重测", "secondary", _cal_restart, 18).size_flags_horizontal = SIZE_EXPAND_FILL
	_cal_apply_btn = _button(btns, "应用偏移", "primary", _cal_apply, 19)
	_cal_apply_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	_cal_apply_btn.disabled = true
	_button(btns, "返回", "ghost", _cal_close, 18).size_flags_horizontal = SIZE_EXPAND_FILL

func _cal_open() -> void:
	_cal_active = true
	_pause_modal.visible = false
	if _cal_modal != null:
		_cal_modal.visible = true
	_cal_restart()

func _cal_close() -> void:
	_cal_active = false
	if _cal_modal != null:
		_cal_modal.visible = false
	if paused and _pause_modal != null:
		_pause_modal.visible = true

func _cal_restart() -> void:
	_cal_clock = 0.0
	_cal_last_beat = -1
	_cal_pulse = 0.0
	_cal_taps_ms.clear()
	_cal_last_err_text = ""
	_cal_suggested_ms = _audio_offset_ms
	if _cal_apply_btn != null:
		_cal_apply_btn.disabled = true
		_cal_apply_btn.text = "应用偏移"
	if _cal_status_lbl != null:
		_cal_status_lbl.text = "跟随木鱼敲击 8 次（当前 %+d ms）" % _audio_offset_ms
	if _cal_ring != null:
		_cal_ring.queue_redraw()

func _cal_tap() -> void:
	if not _cal_active or _cal_taps_ms.size() >= CAL_MAX_TAPS:
		return
	var nearest_beat := roundf(_cal_clock / CAL_INTERVAL)
	var err_ms := clampi(roundi((_cal_clock - nearest_beat * CAL_INTERVAL) * 1000.0), -250, 250)
	_cal_taps_ms.append(err_ms)
	_cal_last_err_text = "节奏精准" if absi(err_ms) < 5 else (("偏早 %d ms" % absi(err_ms)) if err_ms < 0 else ("偏晚 %d ms" % err_ms))
	if _cal_taps_ms.size() >= 4:
		_cal_suggested_ms = compute_calibration_offset_ms(_cal_taps_ms)
		if _cal_apply_btn != null:
			_cal_apply_btn.disabled = false
			_cal_apply_btn.text = "应用 %+d ms" % _cal_suggested_ms
		if _cal_status_lbl != null:
			_cal_status_lbl.text = "已采样 %d / %d · 建议偏移 %+d ms（%s）" % [_cal_taps_ms.size(), CAL_MAX_TAPS, _cal_suggested_ms, _cal_last_err_text]
	elif _cal_status_lbl != null:
		_cal_status_lbl.text = "已采样 %d / %d · 最近一次：%s" % [_cal_taps_ms.size(), CAL_MAX_TAPS, _cal_last_err_text]
	if _cal_ring != null:
		_cal_ring.queue_redraw()

func _cal_apply() -> void:
	if _cal_taps_ms.size() < 4:
		return
	var next_off := compute_calibration_offset_ms(_cal_taps_ms)
	var st := GameData.update_settings({"audio_offset_ms": next_off})
	_audio_offset_ms = int(st.audio_offset_ms)
	AudioSynth.play_ui_chime(true)
	_sync_calibration_labels()
	_cal_close()

func _draw_cal_ring() -> void:
	var c := _cal_ring
	var center := Vector2(c.size.x * 0.5, 86.0)
	var beat_phase := fposmod(_cal_clock / CAL_INTERVAL, 1.0)
	var approach_r := lerpf(78.0, 38.0, beat_phase)
	ConcertUI.draw_smooth_glow(c, center, 92, 92, Color(GOLD if _cal_pulse > 0.35 else ICE, 0.24 + _cal_pulse * 0.45))
	c.draw_circle(center, 44.0, Color("0b1c40e8"), true, -1.0, true)
	c.draw_arc(center, approach_r, 0.0, TAU, 48, Color(ICE, 0.35 + (1.0 - beat_phase) * 0.4), 2.5, true)
	c.draw_arc(center, 44.0, 0.0, TAU, 48, GOLD.lerp(CREAM, _cal_pulse), 3.6 + _cal_pulse * 2.0, true)
	var display := "%d / %d" % [_cal_taps_ms.size(), CAL_MAX_TAPS]
	_center(c, ConcertUI.font_score(), display, center + Vector2(0, 10), 28, GOLD if _cal_taps_ms.size() >= CAL_MAX_TAPS else CREAM)
	if not _cal_last_err_text.is_empty():
		_center(c, ConcertUI.font_bold(), _cal_last_err_text, Vector2(center.x, 152.0), 15, ICE)
	for i in CAL_MAX_TAPS:
		var dx := center.x + (float(i) - 3.5) * 26.0
		var filled := i < _cal_taps_ms.size()
		c.draw_circle(Vector2(dx, 178.0), 6.5, GOLD if filled else Color("2a3e6b"), true, -1.0, true)
		c.draw_arc(Vector2(dx, 178.0), 6.5, 0.0, TAU, 16, CREAM if filled else Color("607aa8"), 1.2, true)

func _label(host: Container, text: String, px: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", ConcertUI.font_bold())
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", color)
	host.add_child(lbl)
	return lbl

func _row(host: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	host.add_child(row)
	return row

func _button(host: Container, text: String, style: String, action: Callable, px: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = 43
	ConcertUI.style_glass_button(btn, px, style)
	btn.pressed.connect(action)
	host.add_child(btn)
	return btn

func _stepper(host: Container, caption: String, step_text: String, adjust: Callable) -> Label:
	var row := _row(host)
	_label(row, caption, 19, CREAM).size_flags_horizontal = SIZE_EXPAND_FILL
	_button(row, "-" + step_text, "ghost", adjust.bind(-1), 16).custom_minimum_size.x = 86
	var value := _label(row, "", 18, GOLD)
	value.custom_minimum_size.x = 82
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(row, "+" + step_text, "ghost", adjust.bind(1), 16).custom_minimum_size.x = 86
	return value

func _adjust_offset(direction: int) -> void:
	var st := GameData.update_settings({"audio_offset_ms": _audio_offset_ms + direction * 10})
	_audio_offset_ms = int(st.audio_offset_ms)
	_sync_calibration_labels()

func _adjust_speed(direction: int) -> void:
	var st := GameData.update_settings({"scroll_speed": _scroll_speed + float(direction) * 0.05})
	_scroll_speed = float(st.scroll_speed)
	_sync_calibration_labels()

func _sync_calibration_labels() -> void:
	_offset_val_lbl.text = "%+d ms" % _audio_offset_ms
	_speed_val_lbl.text = "%.2fx" % _scroll_speed

func _toggle_mute() -> void:
	AudioSynth.toggle_mute()
	_sync_mute_ui()

func _sync_mute_ui() -> void:
	var label := "取消静音" if AudioSynth.is_muted() else "静音"
	_mute_btn.tooltip_text = label
	_mute_btn.queue_redraw()
	_modal_mute_btn.text = label

func _exit_performance() -> void:
	finished = true
	_cal_close()
	AudioSynth.stop_all_voices()
	back_requested.emit()

func _clear_inputs() -> void:
	_lane_sources = [[], [], [], []]
	_pointer_lanes.clear()
	lane_down = [false, false, false, false]

func _set_paused(p: bool) -> void:
	if p == paused or qa_freeze_mode or finished:
		return
	paused = p
	_pause_backdrop.visible = p
	_pause_modal.visible = p
	if paused:
		_resume_until = 0
		AudioSynth.stop_all_voices()
		_clear_inputs()
		_sync_calibration_labels()
		_sync_mute_ui()
		_hud.queue_redraw()
	else:
		_cal_close()
		_resume_until = Time.get_ticks_usec() + int(RESUME_TIME * 1000000.0)
		for key in KEY_LANES:
			var lane := int(KEY_LANES[key])
			if active_holds[lane] >= 0 and Input.is_key_pressed(key):
				_add_lane_source(lane, "key_%d" % key)

func _end_countdown() -> void:
	_resume_until = 0
	_start_usec = Time.get_ticks_usec() - roundi(_audio_time * 1000000.0)
	for lane in range(4):
		var idx := int(active_holds[lane])
		if idx < 0:
			continue
		if _demo or lane_down[lane]:
			lane_down[lane] = true
			var n := notes[idx]
			var remaining := float(n.end_time) - song_time
			if remaining > 0.0:
				n.voice_token = AudioSynth.play_note(instrument, int(n.midi), remaining, 0.78)
		else:
			_on_lane_release(lane)

func _approach() -> float:
	return APPROACH / (_scroll_speed * (1.15 if _play_mode == "master" else 1.0))

func _win_perfect() -> float:
	return 0.065 if _play_mode == "master" else WIN_PERFECT

func _win_good() -> float:
	return 0.125 if _play_mode == "master" else WIN_GOOD

func _win_offset() -> float:
	return 0.195 if _play_mode == "master" else WIN_OFFSET

func _note_y(dt: float) -> float:
	# A softened pinhole curve keeps the full late-hit window inside the viewport.
	var t := dt / _approach()
	if t < 0.0:
		return Y_JUDGE + minf(62.0, -t * 460.0)
	return lerpf(Y_FAR, Y_JUDGE, (1.0 - t) / (1.0 + CURVE * t))

func _width_at(y: float) -> float:
	return lerpf(HALF_FAR, HALF_JUDGE, (y - Y_FAR) / (Y_JUDGE - Y_FAR))

func _lane_at(lane: int, y: float) -> Vector2:
	return Vector2(CENTER + (float(lane) - 1.5) * _width_at(y) * 0.5, y)

func _screen_pos_to_lane(p: Vector2) -> int:
	if p.y < Y_FAR - 10.0 or p.y > 720.0 or p.x < 0.0 or p.x > 1280.0:
		return -1
	var w := _width_at(clampf(p.y, Y_FAR, Y_JUDGE + 68.0))
	if p.y < Y_JUDGE - 44.0 and absf(p.x - CENTER) > w * 1.11:
		return -1
	return clampi(floori((p.x - CENTER) * 2.0 / w + 2.0), 0, 3)

func _add_lane_source(lane: int, id: String) -> void:
	if _demo or lane < 0 or lane > 3 or paused or (_resume_until > 0 and active_holds[lane] < 0):
		return
	var inputs := _lane_sources[lane]
	if id not in inputs:
		inputs.append(id)
		if inputs.size() == 1:
			_on_lane_press(lane)

func _remove_lane_source(lane: int, id: String) -> void:
	if lane < 0 or lane > 3:
		return
	var inputs := _lane_sources[lane]
	if id in inputs:
		inputs.erase(id)
		if inputs.is_empty():
			_on_lane_release(lane)

func _input(event: InputEvent) -> void:
	if finished or qa_freeze_mode or is_queued_for_deletion():
		return
	if event is InputEventKey and not event.echo:
		var key := int(event.keycode)
		if event.pressed and (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):
			return
		if _cal_active and event.pressed:
			if key == KEY_ESCAPE:
				_cal_close()
				get_viewport().set_input_as_handled()
			elif key in [KEY_SPACE, KEY_D, KEY_F, KEY_J, KEY_K]:
				_cal_tap()
				get_viewport().set_input_as_handled()
			return
		if _demo and key == KEY_ESCAPE and event.pressed and not paused:
			var vp := get_viewport()
			if vp:
				vp.set_input_as_handled()
			_exit_performance()
			return
		if (key == KEY_ESCAPE or key == KEY_P) and event.pressed:
			_set_paused(not paused)
			get_viewport().set_input_as_handled()
			return
		if paused and key == KEY_R and event.pressed:
			get_viewport().set_input_as_handled()
			_restart_song()
			return
		if paused or _demo:
			return
		if KEY_LANES.has(key):
			var lane := int(KEY_LANES[key])
			_sample_input_time()
			var id := "key_%d" % key
			if event.pressed:
				_add_lane_source(lane, id)
			else:
				_remove_lane_source(lane, id)
			get_viewport().set_input_as_handled()
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0):
		if not paused and not _demo and _resume_until == 0:
			var drag_lane := _screen_pos_to_lane(event.position)
			if drag_lane >= 0:
				_sample_input_time()
				_check_gliss_sweep(drag_lane)
		return
	elif not paused and (event is InputEventScreenTouch or event is InputEventMouseButton):
		if event.device == InputEvent.DEVICE_ID_EMULATION or event.pressed or (event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT):
			return
		# Release anywhere, even if the pointer moved outside the track.
		var id := "touch_%d" % event.index if event is InputEventScreenTouch else "mouse"
		if _pointer_lanes.has(id):
			_sample_input_time()
			_remove_lane_source(int(_pointer_lanes[id]), id)
			_pointer_lanes.erase(id)

func _on_track_input(event: InputEvent) -> void:
	if finished or paused or qa_freeze_mode or _demo or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if not event.pressed:
			return
		var lane := _screen_pos_to_lane(event.position)
		if lane >= 0:
			_sample_input_time()
			var id := "touch_%d" % event.index if event is InputEventScreenTouch else "mouse"
			_pointer_lanes[id] = lane
			_add_lane_source(lane, id)

# Time, judgments and scoring. A ribbon is one note, its tail awards points only.
func _sample_clock() -> void:
	if _resume_until > 0 or paused or qa_freeze_mode:
		return
	_audio_time = float(Time.get_ticks_usec() - _start_usec) / 1000000.0
	song_time = _audio_time if _demo else _audio_time - float(_audio_offset_ms) / 1000.0

func _sample_input_time() -> void:
	if _resume_until == 0:
		_sample_clock()
		# If the previous miss expired between rendered frames it must break the
		# streak before awarding this hit, even on a slow device.
		_advance_chart()

func _classify_delta(dt: float) -> String:
	if dt <= _win_perfect() + 0.000001:
		return "perfect"
	return "good" if dt <= _win_good() + 0.000001 else "offset"

func _check_gliss_sweep(lane: int) -> bool:
	for i in range(_active_gliss.size() - 1, -1, -1):
		var g: Dictionary = _active_gliss[i]
		if not bool(g.done) and int(g.gliss_to) == lane and song_time <= float(g.end_time) + 0.16:
			g.done = true
			var bonus := 0 if _demo else 180
			_gliss_bonus_total += bonus
			score += bonus
			_gain = bonus
			_gain_pulse = 1.0
			_hit_shake = maxf(_hit_shake, 3.6)
			_gliss_bursts.append({"l1": int(g.from_lane), "l2": lane, "t": 0.0, "dur": 0.44})
			_judgments.append({
				"lane": lane, "accent": true, "grade": "perfect", "ms": 0, "tail": false,
				"points": bonus, "t": 0.0, "dur": 0.44, "y": Y_JUDGE - 76.0, "custom_label": "GLISS ★",
			})
			_active_gliss.remove_at(i)
			return true
	return false

func _on_lane_press(lane: int) -> void:
	if lane_down[lane]:
		return
	lane_down[lane] = true
	lane_glow[lane] = 1.0
	if _resume_until > 0 or active_holds[lane] >= 0:
		return
	_check_gliss_sweep(lane)
	var best := -1
	var nearest := _win_offset() + 0.000001
	for i in range(notes.size()):
		var n := notes[i]
		if n.state != "pending" or int(n.lane) != lane:
			continue
		var d := absf(float(n.hit_time) - song_time)
		if d < nearest:
			nearest = d
			best = i
	if best < 0:
		# Extra rapid tap inside an active Trill crystal ribbon awards joyful bonus points.
		for i in range(_active_trills.size() - 1, -1, -1):
			var tr: Dictionary = _active_trills[i]
			if int(tr.lane) == lane and song_time <= float(tr.end_time) + 0.08:
				var done := int(tr.hits_done) + 1
				tr.hits_done = done
				notes[int(tr.note_idx)].trill_done = done
				var alt_midi := int(tr.midi) + (2 if done % 2 == 0 else 0)
				if not _demo and not qa_freeze_mode:
					AudioSynth.play_note(instrument, alt_midi, 0.14, 0.62)
				var pts := 120
				var lbl := "TRILL +120"
				if not bool(tr.bonus_awarded) and done >= int(tr.target_hits):
					tr.bonus_awarded = true
					pts += 150
					lbl = "TRILL ★"
				if _demo:
					pts = 0
				_trill_bonus_total += pts
				score += pts
				_gain = pts
				_gain_pulse = 1.0
				lane_flash[lane] = 1.0
				_lane_recoil[lane] = 0.85
				hit_bursts.append({"lane": lane, "accent": true, "grade": "perfect", "failed": false, "strength": 0.9, "t": 0.0, "dur": 0.36})
				_judgments.append({
					"lane": lane, "accent": true, "grade": "perfect", "ms": 0, "tail": false,
					"points": pts, "t": 0.0, "dur": 0.36, "y": Y_JUDGE - 72.0, "custom_label": lbl,
				})
				return
		return
	_hit_note(best, song_time - float(notes[best].hit_time))

func _hit_note(idx: int, delta: float) -> void:
	var note := notes[idx]
	var lane := int(note.lane)
	var grade := _classify_delta(absf(delta))
	var duration := float(note.end_time) - song_time if note.kind == "half" else float(note.dur_sec)
	note.voice_token = AudioSynth.play_note(instrument, int(note.midi), maxf(0.10, duration), 0.78)
	note["judge_code"] = "P" if grade == "perfect" else ("G" if grade == "good" else "O")
	if note.kind == "half":
		note.state = "holding"
		active_holds[lane] = idx
		lane_hold_glow[lane] = 1.0
	else:
		note.state = "done"
		if note.kind == "trill":
			note.trill_done = 1
			_active_trills.append({
				"note_idx": idx, "lane": lane, "midi": int(note.midi),
				"end_time": float(note.end_time), "hits_done": 1,
				"target_hits": int(note.get("trill_hits", 3)), "bonus_awarded": false,
			})
		elif note.kind == "gliss":
			var dir_step := 2 if int(note.gliss_to) >= lane else -2
			if not _demo and not qa_freeze_mode:
				for k in range(1, 4):
					_gliss_arps.append({
						"time": song_time + float(k) * 0.048,
						"midi": int(note.midi) + dir_step * k,
					})
			_active_gliss.append({
				"note_idx": idx, "from_lane": lane, "gliss_to": int(note.gliss_to),
				"end_time": float(note.end_time), "midi": int(note.midi), "done": false,
			})
	_apply_judgment(grade, lane, delta, note.accent)
	if grade in ["perfect", "good"]:
		var cg_idx := int(note.get("chord_group_idx", -1))
		if cg_idx >= 0 and cg_idx < chord_groups.size():
			var grp := chord_groups[cg_idx]
			var both_hit := true
			var any_accent := false
			for ni in grp.indices:
				var member := notes[ni]
				if member.state not in ["done", "holding"]:
					both_hit = false
					break
				any_accent = any_accent or bool(member.accent)
			if both_hit:
				_chord_bursts.append({
					"l1": mini(int(grp.lanes[0]), int(grp.lanes[1])),
					"l2": maxi(int(grp.lanes[0]), int(grp.lanes[1])),
					"t": 0.0,
					"dur": 0.42,
					"accent": any_accent,
				})
				_chord_flash = 1.0
				_hit_shake = maxf(_hit_shake, 3.8)

func _on_lane_release(lane: int) -> void:
	lane_down[lane] = false
	if _resume_until > 0 or active_holds[lane] < 0:
		return
	_score_tail(lane, song_time)

func _score_tail(lane: int, released_at: float) -> void:
	var idx := int(active_holds[lane])
	if idx < 0:
		return
	var note := notes[idx]
	active_holds[lane] = -1
	note.state = "done"
	var dt := released_at - float(note.end_time)
	var grade := "perfect"
	var points := 180
	if dt < 0.0:
		AudioSynth.stop_voice(int(note.voice_token), 0.055 if dt < -TAIL_EARLY else 0.115)
	if dt < -TAIL_EARLY - 0.000001:
		var fraction := (released_at - float(note.hit_time)) / float(note.dur_sec)
		points = 60 if fraction >= 0.6 - 0.000001 else 0
		grade = "break"
		combo = 0
		_fever_bonus_charge = 0
		broken_holds += 1
		weighted_hits = maxf(0.0, weighted_hits - 0.35)
	elif dt > TAIL_LATE + 0.000001:
		points = 100
		grade = "hold"
	elif absf(dt) > TAIL_PERFECT + 0.000001:
		points = 140
		grade = "good"
	if grade != "perfect":
		_nonperfect_tails += 1
	_award(points, grade, lane, dt, true)

func _fever_charge() -> int:
	return combo + _fever_bonus_charge

func _apply_judgment(grade: String, lane: int, dt: float, accent := false) -> void:
	total_judged += 1
	counts[grade] += 1
	var points := 0
	if grade == "perfect" or grade == "good":
		weighted_hits += 1.0 if grade == "perfect" else 0.82
		var was_active := _fever_charge() >= FEVER_AT
		combo += 1
		max_combo = maxi(max_combo, combo)
		points = (300 if grade == "perfect" else 200) + mini(combo * 12, 180)
		if accent:
			_accent_hits += 1
			_fever_bonus_charge += 1
			points *= 2
		var entering := not was_active and _fever_charge() >= FEVER_AT
		if _fever_charge() >= FEVER_AT:
			fever_hits += 1
			if not _demo:
				fever_bonus += roundi(float(points) * 0.5)
			points = roundi(float(points) * 1.5)
			if entering:
				_fever_entry = 1.0
				_hit_shake = maxf(_hit_shake, 5.0)
		if entering or combo in [20, 24, 30, 40, 50]:
			_milestone_t = 0.85
			if entering:
				_milestone_label = "FEVER  ×1.5"
			elif combo == 24:
				_milestone_label = "VIRTUOSO  24"
			elif combo == 40:
				_milestone_label = "MAESTRO  40"
			else:
				_milestone_label = "%d  COMBO!" % combo
		_combo_pulse = 1.0
	else:
		combo = 0
		_fever_bonus_charge = 0
		if grade == "offset":
			weighted_hits += 0.42
			points = 80
	_timings.append({"grade": grade, "ms": roundi(dt * 1000.0)})
	if grade != "miss":
		_recent_offsets.append({"ms": roundi(dt * 1000.0), "grade": grade, "age": 0.0})
		if _recent_offsets.size() > 6:
			_recent_offsets.pop_front()
	_award(points, grade, lane, dt, false, accent and grade in ["perfect", "good"])

func _award(points: int, grade: String, lane: int, dt: float, tail: bool, accent := false) -> void:
	if combo == 0:
		_effects.hits.clear()
	elif not tail:
		_effects.record(_lane_at(lane, Y_JUDGE), song_time)
	if _demo:
		points = 0
	score += points
	_gain = points
	_gain_pulse = 1.0
	_lean = (float(lane) - 1.5) / 1.5
	var failed := grade == "miss" or grade == "break"
	var strength := 1.0 if grade == "perfect" else (0.74 if grade == "good" else 0.48)
	if failed:
		_recoil = 1.0
		_bounce = 0.0
		lane_miss_dim[lane] = 1.0
		lane_flash[lane] = 0.0
		if not _demo and not qa_freeze_mode:
			AudioSynth.play_note("ui_fx", 77, 0.08, 0.12)
	else:
		_bounce = strength
		_recoil = 0.0
		lane_flash[lane] = strength
		lane_miss_dim[lane] = 0.0
		_lane_recoil[lane] = 1.0 if grade == "perfect" else 0.65
		if grade == "perfect" and not tail:
			_hit_shake = maxf(_hit_shake, 2.8)
	hit_bursts.append({
		"lane": lane, "accent": accent, "grade": grade, "failed": failed, "strength": strength,
		"t": 0.0, "dur": 0.43 if failed else 0.48,
	})
	for i in range(_judgments.size() - 1, -1, -1):
		if int(_judgments[i].lane) == lane or float(_judgments[i].t) > 0.12:
			_judgments.remove_at(i)
	# On closely spaced runs, place the popup above the next approaching head.
	var popup_y := Y_JUDGE - (40.0 if failed else 66.0)
	for n in notes:
		if n.state == "pending" and int(n.lane) == lane:
			var next_y := _note_y(float(n.hit_time) - song_time)
			if next_y > Y_JUDGE - 163.0:
				popup_y = minf(popup_y, next_y - 46.0)
			break
	_judgments.append({
		"lane": lane, "accent": accent, "grade": grade, "ms": roundi(dt * 1000.0), "tail": tail,
		"points": points, "t": 0.0, "dur": 0.42, "y": popup_y,
	})

func _get_accuracy() -> float:
	if total_judged == 0:
		return 100.0
	return clampf(weighted_hits * 100.0 / float(total_judged), 0.0, 100.0)

func _advance_chart() -> void:
	for i in range(notes.size()):
		var n := notes[i]
		var lane := int(n.lane)
		if _demo:
			if n.state == "pending" and song_time >= float(n.hit_time):
				lane_glow[lane] = 1.0
				lane_down[lane] = n.kind == "half"
				_hit_note(i, 0.0)
			if n.state == "holding" and song_time >= float(n.end_time):
				_score_tail(lane, float(n.end_time))
				lane_down[lane] = false
			continue
		if n.state == "pending" and song_time > float(n.hit_time) + _win_offset() + 0.000001:
			n.state = "missed"
			_apply_judgment("miss", lane, 0.0)
		elif n.state == "holding" and song_time > float(n.end_time) + TAIL_LATE + 0.000001:
			_score_tail(lane, song_time)

func _play_count_in() -> void:
	# Strict solo performance: play ONLY the quiet woodblock count-in before note 1.
	var phase := (_audio_time - LEAD_IN) / sec_per_beat
	var current := floori(phase)
	if current >= _next_beat and _audio_time < song_end_time - 1.4:
		_next_beat = current + 1
		var first_beat := int(round((float(notes[0].hit_time) - LEAD_IN) / sec_per_beat)) if not notes.is_empty() else 2
		if current < first_beat:
			AudioSynth.play_note("ui_fx", 77, 0.09, 0.11)
	_beat_pulse = pow(maxf(0.0, 1.0 - (phase - floor(phase)) * 1.45), 2.0)

func _is_full_combo() -> bool:
	return total_judged == notes.size() and total_judged > 0 and counts.offset == 0 and counts.miss == 0 and broken_holds == 0

func _complete_song() -> void:
	if finished:
		return
	finished = true
	AudioSynth.stop_all_voices()
	if _demo:
		back_requested.emit()
		return
	var full: bool = _is_full_combo()
	var ap: bool = full and int(counts.good) == 0 and _nonperfect_tails == 0
	var res := GameData.record_play_result(level_idx, instrument, score, roundf(_get_accuracy()), max_combo, counts.duplicate(), _play_mode, {
		"full_combo": full,
		"all_perfect": ap,
		"accent_hits": _accent_hits,
	})
	var hit_mask := ""
	for n in notes:
		hit_mask += str(n.get("judge_code", "M"))
	var relay_bonus := 0
	if not _relay_partner.is_empty() and _play_mode != "practice" and roundf(_get_accuracy()) >= 60.0:
		relay_bonus = 25
		var prof := GameData.get_profile()
		prof["coins"] = int(prof.get("coins", 0)) + relay_bonus
		var st_d: Dictionary = prof.get("stats", {})
		st_d["duet_clears"] = int(st_d.get("duet_clears", 0)) + 1
		prof["stats"] = st_d
		if GameData.is_logged_in():
			GameData.save_data()
	res["accent_hits"] = _accent_hits
	res["accent_total"] = _accent_total
	res["trill_bonus"] = _trill_bonus_total
	res["gliss_bonus"] = _gliss_bonus_total
	res["hit_mask"] = hit_mask
	res["relay_bonus"] = relay_bonus
	if not _relay_partner.is_empty():
		res["relay_partner"] = _relay_partner.duplicate(true)
	if not _tour_ctx.is_empty():
		res["tour_ctx"] = _tour_ctx.duplicate(true)
	# This performance's detail is transient, so existing profiles stay compatible.
	res["mirror"] = _mirror
	res["hidden"] = _hidden
	res["full_combo"] = full
	res["all_perfect"] = ap
	res["fever_hits"] = fever_hits
	res["fever_bonus"] = fever_bonus
	res["broken_holds"] = broken_holds
	res["timings"] = _timings.duplicate()
	finish_requested.emit()

func _process(raw_delta: float) -> void:
	if _cal_active:
		var dt := clampf(raw_delta, 0.0, 0.05)
		_cal_clock += dt
		_cal_pulse = maxf(0.0, _cal_pulse - dt * 4.2)
		var beat_idx := floori(_cal_clock / CAL_INTERVAL)
		if beat_idx > _cal_last_beat:
			_cal_last_beat = beat_idx
			_cal_pulse = 1.0
			AudioSynth.play_note("ui_fx", 77, 0.08, 0.26)
		if _cal_ring != null:
			_cal_ring.queue_redraw()
		return
	if paused or qa_freeze_mode or finished:
		return
	if _resume_until > 0:
		var remaining := float(_resume_until - Time.get_ticks_usec()) / 1000000.0
		if remaining > 0.0:
			_hud.queue_redraw()
			return
		_end_countdown()
	_sample_clock()
	_play_count_in()
	while _relay_cursor < _relay_notes.size() and song_time >= float(_relay_notes[_relay_cursor].hit_time):
		var rn: Dictionary = _relay_notes[_relay_cursor]
		_relay_cursor += 1
		if bool(rn.play):
			AudioSynth.play_note(str(rn.inst), int(rn.midi), maxf(0.10, float(rn.dur_sec)), 0.58)
			_relay_pulse = 1.0
	for i in range(_gliss_arps.size() - 1, -1, -1):
		if song_time >= float(_gliss_arps[i].time):
			AudioSynth.play_note(instrument, int(_gliss_arps[i].midi), 0.16, 0.45)
			_gliss_arps.remove_at(i)
	for i in range(_active_trills.size() - 1, -1, -1):
		if song_time > float(_active_trills[i].end_time) + 0.08:
			_active_trills.remove_at(i)
	for i in range(_active_gliss.size() - 1, -1, -1):
		if song_time > float(_active_gliss[i].end_time) + 0.16:
			_active_gliss.remove_at(i)
	_advance_chart()
	if _audio_time >= song_end_time:
		_complete_song()
		return
	_update_effects(clampf(raw_delta, 0.0, 0.05))
	_redraw_layers()

func _update_effects(delta: float) -> void:
	_sway += delta
	_bounce = maxf(0.0, _bounce - 3.1 * delta)
	_recoil = maxf(0.0, _recoil - 2.6 * delta)
	_combo_pulse = maxf(0.0, _combo_pulse - 4.6 * delta)
	_combo_tier_vis = move_toward(_combo_tier_vis, 1.0 if combo >= 40 else (0.5 if combo >= 24 else 0.0), 2.5 * delta)
	_chord_flash = maxf(0.0, _chord_flash - 3.8 * delta)
	_gain_pulse = maxf(0.0, _gain_pulse - 2.1 * delta)
	_fever_light = move_toward(_fever_light, 1.0 if _fever_charge() >= FEVER_AT else 0.0, 3.8 * delta)
	_fever_entry = maxf(0.0, _fever_entry - 1.6 * delta)
	_hit_shake = maxf(0.0, _hit_shake - 18.0 * delta)
	_milestone_t = maxf(0.0, _milestone_t - delta)
	_relay_pulse = maxf(0.0, _relay_pulse - 3.6 * delta)
	for i in range(4):
		lane_glow[i] = move_toward(lane_glow[i], 0.67 if lane_down[i] else 0.0, delta * 6.0)
		lane_flash[i] = maxf(0.0, lane_flash[i] - delta * 3.2)
		lane_hold_glow[i] = move_toward(lane_hold_glow[i], 1.0 if active_holds[i] >= 0 else 0.0, delta * 7.0)
		lane_miss_dim[i] = maxf(0.0, lane_miss_dim[i] - delta * 2.8)
		_lane_recoil[i] = maxf(0.0, _lane_recoil[i] - delta * 7.5)
	for effects in [hit_bursts, _chord_bursts, _gliss_bursts, _judgments]:
		for i in range(effects.size() - 1, -1, -1):
			effects[i].t += delta
			if effects[i].t >= effects[i].dur:
				effects.remove_at(i)
	for i in range(_recent_offsets.size() - 1, -1, -1):
		_recent_offsets[i].age += delta
		if _recent_offsets[i].age > 2.2:
			_recent_offsets.remove_at(i)

func _redraw_layers() -> void:
	_stage.set_shader_parameter("clock", _sway)
	_stage.set_shader_parameter("travel", (song_time - LEAD_IN) / sec_per_beat)
	_stage.set_shader_parameter("beat_interval", _approach() / sec_per_beat)
	_stage.set_shader_parameter("pulse", _beat_pulse)
	_stage.set_shader_parameter("key_power", lane_flash + lane_glow * 0.45)
	_stage.set_shader_parameter("key_hold", lane_hold_glow)
	_stage.set_shader_parameter("key_miss", lane_miss_dim)
	_stage.set_shader_parameter("fever", _fever_light)
	_stage.set_shader_parameter("entrance", _fever_entry)
	_stage.set_shader_parameter("combo_tier", _combo_tier_vis)
	_stage.set_shader_parameter("chord_flash", _chord_flash)
	_visible.clear()
	var app := _approach()
	for i in range(notes.size() - 1, -1, -1):
		var note := notes[i]
		if note.state == "holding" or (note.state == "pending" and float(note.hit_time) - song_time <= app):
			_visible.append(note)
	# Also keep active trill/gliss ribbons visible right after their head is struck.
	for tr in _active_trills:
		var tn := notes[int(tr.note_idx)]
		if not (tn in _visible):
			_visible.append(tn)
	for gl in _active_gliss:
		var gn := notes[int(gl.note_idx)]
		if not (gn in _visible):
			_visible.append(gn)
	_track_layer.queue_redraw()
	# Move the complete layer so a note's internal transforms cannot detach its bridge.
	_note_layer.position = _shake_offset()
	_note_layer.queue_redraw()
	_hud.queue_redraw()

# Stage and receptor geometry.
func _lane_color(lane: int) -> Color:
	return _left if lane < 2 else _right

func _ellipse(c: CanvasItem, pos: Vector2, rx: float, ry: float, color: Color, weight: float, start: float = 0.0, end: float = TAU) -> void:
	var points := PackedVector2Array()
	var segments := maxi(6, ceili(absf(end - start) * 8.0))
	for k in range(segments + 1):
		var a := lerpf(start, end, float(k) / float(segments))
		points.append(pos + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_polyline(points, color, weight, true)

func _spark(c: CanvasItem, pos: Vector2, radius: float, color: Color) -> void:
	if radius < 1.35:
		return
	var shape := PackedVector2Array()
	for i in range(8):
		var angle := PI * float(i) * 0.25
		var r := radius * (1.0 if i % 2 == 0 else 0.21)
		shape.append(pos + Vector2(cos(angle) * 0.75, sin(angle)) * r)
	c.draw_colored_polygon(shape, color)

func _shake_offset() -> Vector2:
	if _hit_shake <= 0.05 or qa_freeze_mode:
		return Vector2.ZERO
	return Vector2(sin(_sway * 110.0) * _hit_shake * 0.45, cos(_sway * 135.0) * _hit_shake * 0.85)

func _draw_track() -> void:
	var c := _track_layer
	var shake := _shake_offset()
	if shake != Vector2.ZERO:
		c.draw_set_transform(shake)
	_effects.draw_fever(c, (song_time - LEAD_IN) / sec_per_beat, _fever_light, _beat_pulse, _left, _right)
	var combo_tier := 2 if combo >= 40 else (1 if combo >= 24 else 0)
	# Only the wings carry drifting stars. The playable surface stays quiet.
	for i in range(42):
		var side := -1.0 if i % 2 == 0 else 1.0
		var y := 116.0 + fposmod(i * 76.46 - _sway * (11.0 + float(i % 7) * 7.0 + 32.0 * _fever_light + 18.0 * float(combo_tier)), 526.0)
		var from_center := lerpf(_width_at(y) + 68.0, 638.0, fposmod(float(i) * 0.738, 1.0))
		var star := Vector2(CENTER + side * from_center, y)
		var k := 0.55 + 0.38 * sin(_sway * 2.1 + i * 11.8)
		var color := GOLD if i % 3 == 0 else Color.WHITE
		_spark(c, star, (2.3 + float(i % 4) + _fever_light * 2.0) * k, Color(color, k))
	_draw_performer(c)
	if not _relay_partner.is_empty():
		_draw_relay_partner(c)
	_draw_rail(c)
	_effects.draw_chain(c, song_time, _fever_charge() >= FEVER_AT)
	for n in _visible:
		if n.kind == "half":
			_draw_ribbon(c, n)
		elif n.kind == "trill":
			var tr_dt := maxf(0.0, float(n.hit_time) - song_time)
			var tr_end_dt := float(n.end_time) - song_time
			if tr_end_dt > 0.0:
				var hy := _note_y(tr_dt)
				var ty := _note_y(minf(_approach(), tr_end_dt))
				var rem_hits := maxi(0, int(n.get("trill_hits", 3)) - int(n.get("trill_done", 0)))
				StageEffects.draw_trill_span(c, _lane_at(int(n.lane), hy), _lane_at(int(n.lane), ty), _width_at(hy) / HALF_JUDGE, _width_at(ty) / HALF_JUDGE, 1.0 if n.state == "done" else _note_alpha(tr_dt), _sway, rem_hits, n.state == "done")
		elif n.kind == "gliss":
			var gl_dt := maxf(0.0, float(n.hit_time) - song_time)
			var gl_end_dt := float(n.end_time) - song_time
			if gl_end_dt > -0.1:
				var ghy := _note_y(gl_dt)
				var gty := _note_y(minf(_approach(), maxf(0.0, gl_end_dt)))
				StageEffects.draw_gliss_ribbon(c, _lane_at(int(n.lane), ghy), _lane_at(int(n.gliss_to), gty), _width_at(ghy) / HALF_JUDGE, _width_at(gty) / HALF_JUDGE, 1.0 if n.state == "done" else _note_alpha(gl_dt), _sway, n.state == "done")
	if shake != Vector2.ZERO:
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_performer(c: CanvasItem) -> void:
	var foot := Vector2(157, 429)
	var accent := _left.lerp(_theme_tint, _fever_light)
	var pulse := maxf(_bounce, _beat_pulse * 0.45)
	ConcertUI.draw_smooth_glow(c, foot - Vector2(0, 94), 177, 172, Color(INK, 0.8))
	ConcertUI.draw_podium(c, foot, 111, accent, pulse, _sway, _podium_id)
	var tex := ConcertUI.penguin_tex(instrument)
	if tex == null:
		return
	var asp := tex.get_size().aspect()
	var draw_h := 248.0
	var draw_w := draw_h * asp
	if draw_w > 245.0:
		var k := 245.0 / draw_w
		draw_w *= k
		draw_h *= k
	var grounded := instrument in ["piano", "snare_drum", "drum_kit", "cello", "guzheng", "marimba"]
	var v := 0.0 if grounded else -pulse * 12.0 + _recoil * 4.0
	var angle := 0.0 if grounded else 0.024 * sin(_sway * 3.3) + _lean * (_bounce * 0.12 - _recoil * 0.10)
	var shift := 0.0 if grounded else _recoil * sin(_sway * 54.0) * 4.0
	var transform := Transform2D(angle, foot + Vector2(shift, v))
	c.draw_set_transform_matrix(transform)
	ConcertUI.draw_stage_aura(c, Vector2(0.0, -draw_h * 0.50), draw_h * 0.58, _aura_id, pulse)
	ConcertUI.draw_back_ornament(c, _back_id, Vector2(0, -draw_h * 0.50), 266, pulse, _sway)
	var mod := Color.WHITE.lerp(Color("ff91a2"), _recoil * 0.65)
	c.draw_texture_rect(tex, Rect2(-draw_w * 0.5, -draw_h * 0.97, draw_w, draw_h), false, mod)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _bounce > 0.03:
		var p := foot + Vector2(82, -195.0 + 42.0 * _bounce - 14.0)
		ConcertUI.draw_smooth_glow(c, p, 24, 24, Color(GOLD, _bounce * 0.7))
		_spark(c, p, 16.0 * _bounce, Color(CREAM, _bounce))

func _draw_relay_partner(c: CanvasItem) -> void:
	var foot := Vector2(1162, 466)
	var p_inst := str(_relay_partner.get("inst", "flute")).replace("-", "_")
	var p_name := str(_relay_partner.get("nickname", "乐友"))
	if p_name.length() > 7:
		p_name = p_name.left(6) + "…"
	var pulse := maxf(_relay_pulse, _beat_pulse * 0.3)
	ConcertUI.draw_soloist(c, p_inst, str(_relay_partner.get("aura", "aura_none")), foot, 172, 78, ROSE, pulse, _sway + 1.2, Color.WHITE, str(_relay_partner.get("back", "back_none")), str(_relay_partner.get("podium", "podium_star")))
	if _relay_pulse > 0.15:
		c.draw_string(ConcertUI.font_bold(), foot + Vector2(-42, -168.0 - (1.0 - _relay_pulse) * 24.0), "♪", HORIZONTAL_ALIGNMENT_CENTER, 24, 24, Color(GOLD, _relay_pulse))
	var tag := Rect2(1090, 496, 168, 42)
	c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#12234ae8"), Color(ROSE, 0.8), 8, 1, 0), tag)
	_center(c, ConcertUI.font_bold(), "搭档 · " + p_name, Vector2(1174, 512), 14, CREAM)
	_center(c, ConcertUI.font_regular(), str(GameData.INSTRUMENT_NAMES.get(p_inst, p_inst)) + " 接力中", Vector2(1174, 529), 12, ROSE)

func _draw_rail(c: CanvasItem) -> void:
	var y := Y_JUDGE
	var lx := CENTER - HALF_JUDGE - 23.0
	var rx := CENTER + HALF_JUDGE + 23.0
	var cue := CREAM.lerp(GOLD, _fever_light)
	ConcertUI.draw_smooth_glow(c, Vector2(CENTER, y), 772, 24, Color(_theme_tint, 0.54 + _beat_pulse * 0.16))
	c.draw_line(Vector2(lx, y), Vector2(rx, y), Color(_theme_tint, 0.36), 10.0, true)
	if combo >= 40:
		var shimmer := 0.45 + 0.35 * sin(_sway * 7.0)
		c.draw_line(Vector2(lx, y), Vector2(CENTER, y), Color(_left, shimmer), 6.5, true)
		c.draw_line(Vector2(CENTER, y), Vector2(rx, y), Color(_right, shimmer), 6.5, true)
	c.draw_line(Vector2(lx, y), Vector2(rx, y), cue, 2.9, true)
	c.draw_line(Vector2(lx, y + 8), Vector2(rx, y + 8), Color(cue, 0.46), 1.2, true)
	for x in [lx, rx]:
		var pt := Vector2(x, y)
		ConcertUI.draw_smooth_glow(c, pt, 45, 37, Color(GOLD, 0.82))
		_spark(c, pt, 22, CREAM)
	for lane in range(4):
		var rec := float(_lane_recoil[lane])
		var at := _lane_at(lane, y) + Vector2(0.0, rec * 5.0)
		var tint := _lane_color(lane).lerp(_hold, lane_hold_glow[lane]).lerp(GRADE_COLORS.miss, lane_miss_dim[lane])
		var activity := maxf(lane_glow[lane], lane_flash[lane])
		var rx_scale := 1.0 + rec * 0.08
		var ry_scale := 1.0 - rec * 0.14
		ConcertUI.draw_smooth_glow(c, at, 135 * rx_scale, 46, Color(tint, 0.4 + 0.48 * activity))
		c.draw_set_transform(at, 0.0, Vector2(rx_scale, 0.33 * ry_scale))
		c.draw_circle(Vector2.ZERO, 79.0, Color("0a1638e8"), true, -1.0, true)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		_ellipse(c, at, 84 * rx_scale, 27 * ry_scale, Color(tint, 0.58), 1.6)
		_ellipse(c, at, 76 * rx_scale, 24 * ry_scale, tint, 3.0 + rec * 1.4)
		_ellipse(c, at, 70 * rx_scale, 21 * ry_scale, Color(Color.WHITE, 0.80 + activity * 0.20), 1.4)
		c.draw_line(at - Vector2(54 * rx_scale, 0), at + Vector2(54 * rx_scale, 0), Color(tint, 0.85), 2.0, true)
		for side in [-1, 1]:
			var p := at + Vector2(side * 91 * rx_scale, 0)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(side * 11, 0), p + Vector2(0, 7)]), CREAM)
		_spark(c, at, 10 + 6.5 * _beat_pulse + rec * 6.0, Color.WHITE)
		StageEffects.draw_key(c, Vector2(at.x, 657), str(LANE_LABELS[lane]), tint, activity)

func _note_alpha(dt: float) -> float:
	var app := _approach()
	var base := clampf((app - dt) / 0.12, 0.0, 1.0) * clampf((dt + _win_offset()) / 0.15, 0.0, 1.0)
	if _hidden:
		base *= clampf((dt - app * 0.14) / (app * 0.28), 0.0, 1.0)
	return base

func _draw_ribbon(c: CanvasItem, note: Dictionary) -> void:
	var lane := int(note.lane)
	var held: bool = note.state == "holding"
	var dt := 0.0 if held else float(note.hit_time) - song_time
	var end_dt := float(note.end_time) - song_time
	if end_dt <= dt + 0.01:
		return
	var tail_y := _note_y(minf(_approach(), end_dt))
	var head_y := _note_y(dt)
	if head_y - tail_y < 0.5:
		return
	var head := _lane_at(lane, head_y)
	var tail := _lane_at(lane, tail_y)
	var a := 0.28 if (held and _hidden) else _note_alpha(dt)
	var glow := 0.34 + lane_hold_glow[lane] * 0.28
	var fill := _hold.lerp(_lane_color(lane), 0.34)
	var top := _width_at(tail_y) * 0.11
	var bottom := _width_at(head_y) * 0.11
	var l := Vector2.LEFT
	var r := Vector2.RIGHT
	var points := PackedVector2Array([tail + l * top, tail + r * top, head + r * bottom, head + l * bottom])
	var base := Color(_hold, a * glow)
	var tip := Color(fill, a * (glow - 0.11))
	c.draw_polygon(points, PackedColorArray([tip, tip, base, base]))
	for side in [l, r]:
		var start: Vector2 = tail + side * top
		var end: Vector2 = head + side * bottom
		c.draw_line(start, end, Color(_hold, a * 0.4), 7.0, true)
		c.draw_line(start, end, Color(_hold, a), 2.6, true)
		c.draw_line(tail + side * top * 0.84, head + side * bottom * 0.84, Color(CREAM, 0.62 * a), 1.1, true)
	# Moving chevrons point towards the strike. Each one scales with the lane.
	var step := sec_per_beat * 0.48
	var t := dt + fposmod(float(note.hit_time) - song_time - dt, step)
	while t < minf(end_dt, _approach()):
		var y := _note_y(t)
		if y > tail_y + 12 and y < head_y - 18:
			var p := _lane_at(lane, y)
			var s := _width_at(y) / HALF_JUDGE
			c.draw_polyline(PackedVector2Array([p + Vector2(-19, -5) * s, p + Vector2(0, 5) * s, p + Vector2(19, -5) * s]), Color(CREAM, a * 0.84), 2.6 * s, true)
		t += step
	if bool(note.joined_tail) and end_dt <= _approach():
		c.draw_line(tail + l * top, tail + r * top, Color(CREAM, a), 3.8, true)

func _draw_notes() -> void:
	for group in chord_groups:
		var dt := float(group.hit_time) - song_time
		var alpha := _note_alpha(dt)
		if alpha <= 0.01:
			continue
		var first := 4
		var last := -1
		for idx in group.indices:
			var head := notes[idx]
			if head.state == "pending":
				first = mini(first, head.lane)
				last = maxi(last, head.lane)
		if first < last:
			var y := _note_y(dt)
			StageEffects.draw_chord_bridge(_note_layer, _lane_at(first, y), _lane_at(last, y), _width_at(y) / HALF_JUDGE, ICE, alpha, _sway)
	for note in _visible:
		if note.state == "done":
			continue
		var lane := int(note.lane)
		var held: bool = note.state == "holding"
		var dt := 0.0 if held else float(note.hit_time) - song_time
		var alpha := 1.0 if held else _note_alpha(dt)
		var color := _lane_color(lane)
		if note.kind == "half":
			var tail_dt := float(note.end_time) - song_time
			color = _hold
			if not note.joined_tail and tail_dt < _approach() and tail_dt - dt > 0.06:
				var tail_y := _note_y(tail_dt)
				var tail_sc := _width_at(tail_y) / HALF_JUDGE
				StageEffects.draw_tail_ring(_note_layer, _lane_at(lane, tail_y), tail_sc, _hold, alpha * _note_alpha(tail_dt))
		var head_y := _note_y(dt)
		var head_sc := _width_at(head_y) / HALF_JUDGE
		var notation := str(note.get("notation", "half" if note.kind == "half" else "quarter"))
		var bloom := 1.0 if held else clampf(1.0 - absf(dt) / 0.16, 0.0, 1.0)
		StageEffects.draw_musical_note(_note_layer, _lane_at(lane, head_y), head_sc, color, notation, alpha, held, _sway, bloom, note.accent)

# Feedback stays at the struck lane. Short-lived light and shards leave the next head readable.
func _draw_hud() -> void:
	var c := _hud
	for burst in hit_bursts:
		_draw_impact(c, burst)
	for cb in _chord_bursts:
		var cprog := clampf(float(cb.t) / float(cb.dur), 0.0, 1.0)
		StageEffects.draw_chord_burst(c, _lane_at(int(cb.l1), Y_JUDGE), _lane_at(int(cb.l2), Y_JUDGE), cprog, GOLD if bool(cb.accent) else ICE)
	for gb in _gliss_bursts:
		var gprog := clampf(float(gb.t) / float(gb.dur), 0.0, 1.0)
		StageEffects.draw_chord_burst(c, _lane_at(int(gb.l1), Y_JUDGE), _lane_at(int(gb.l2), Y_JUDGE), gprog, Color("62ffd4"))
	for i in range(4):
		if active_holds[i] >= 0:
			_draw_charge(c, i, notes[active_holds[i]])
	for pop in _judgments:
		_draw_judgment(c, pop)
	_draw_header(c)
	_draw_fever(c)
	if _resume_until > 0:
		_draw_countdown(c)
	else:
		_draw_combo(c)
		if _milestone_t > 0.01 and not _demo:
			var ma := clampf(_milestone_t / 0.25, 0.0, 1.0) * clampf((0.85 - _milestone_t) / 0.10, 0.0, 1.0)
			var my := 230.0 - (0.85 - _milestone_t) * 28.0
			ConcertUI.draw_smooth_glow(c, Vector2(CENTER, my - 10.0), 196, 40, Color(GOLD, 0.28 * ma))
			_center(c, ConcertUI.font_score(), _milestone_label, Vector2(CENTER, my), 34, Color(GOLD, ma), 3)
		if not _demo and _is_full_combo() and song_end_time - _audio_time < 1.08 and active_holds == [-1, -1, -1, -1]:
			_draw_finale(c)
	if not _demo and _resume_until == 0 and not paused:
		if _audio_time < 3.4:
			var alpha := clampf((3.4 - _audio_time) / 0.45, 0.0, 1.0)
			_center(c, ConcertUI.font_bold(), "音符到达光圈时按下，金色长音按住至尾端", Vector2(CENTER, 706), 17, Color(CREAM, alpha))
		else:
			_draw_timing_bar(c)

func _is_live_ap() -> bool:
	return counts.good == 0 and counts.offset == 0 and counts.miss == 0 and broken_holds == 0 and _nonperfect_tails == 0

func _is_live_fc() -> bool:
	return counts.offset == 0 and counts.miss == 0 and broken_holds == 0

func _live_rank() -> String:
	if total_judged > 0 and _is_live_ap():
		return "SSS"
	var acc := roundi(_get_accuracy())
	if acc >= 95:
		return "SS"
	if acc >= 90:
		return "S"
	if acc >= 80:
		return "A"
	if acc >= 75:
		return "B"
	return "C" if acc >= 60 else "D"

func _draw_timing_bar(c: CanvasItem) -> void:
	var bar_w := 160.0
	var cy := 702.0
	var lx := CENTER - bar_w * 0.5
	var rx := CENTER + bar_w * 0.5
	var win_off := _win_offset()
	var pw := bar_w * 0.5 * (_win_perfect() / win_off)
	var gw := bar_w * 0.5 * (_win_good() / win_off)
	c.draw_line(Vector2(lx, cy), Vector2(rx, cy), Color("3c558290"), 3.0, true)
	c.draw_line(Vector2(CENTER - gw, cy), Vector2(CENTER + gw, cy), Color(ICE, 0.42), 3.0, true)
	c.draw_line(Vector2(CENTER - pw, cy), Vector2(CENTER + pw, cy), Color(GOLD, 0.65), 3.0, true)
	c.draw_line(Vector2(CENTER, cy - 6.0), Vector2(CENTER, cy + 6.0), Color(CREAM, 0.72), 1.6, true)
	var f := ConcertUI.font_score()
	c.draw_string(f, Vector2(lx - 46, cy + 4), "EARLY", HORIZONTAL_ALIGNMENT_RIGHT, 40, 12, Color("a5bee088"))
	c.draw_string(f, Vector2(rx + 6, cy + 4), "LATE", HORIZONTAL_ALIGNMENT_LEFT, 40, 12, Color("a5bee088"))
	for rec in _recent_offsets:
		var a := clampf(1.0 - float(rec.age) / 2.2, 0.0, 1.0)
		var ox := CENTER + clampf(float(rec.ms) / (win_off * 1000.0), -1.0, 1.0) * (bar_w * 0.5)
		var col: Color = GRADE_COLORS.get(str(rec.grade), CREAM)
		c.draw_line(Vector2(ox, cy - 6.5), Vector2(ox, cy + 6.5), Color(col, a), 2.2, true)

func _draw_finale(c: CanvasItem) -> void:
	var t := clampf(1.08 - (song_end_time - _audio_time), 0.0, 1.08)
	var alpha := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.9, 1.08, t))
	var center := Vector2(CENTER, 345.0 + 22.0 * exp(-16.0 * t))
	var perfect: bool = counts.good == 0 and _nonperfect_tails == 0
	var tint := GOLD if perfect else ICE
	var reach := 306.0 - 78.0 * exp(-6.0 * t)
	ConcertUI.draw_smooth_glow(c, center, 450, 108, Color(INK, 0.96 * alpha))
	ConcertUI.draw_smooth_glow(c, center, reach, 70, Color(tint, 0.30 * alpha))
	for side in [-1, 1]:
		var p := center + Vector2(side * reach, 0)
		_spark(c, p, 21.0 * alpha, Color(tint, alpha))
		for dy in [-7, 7]:
			c.draw_line(p, p + Vector2(side * 85, dy), Color(tint, alpha), 2.0, true)
	_center(c, ConcertUI.font_score(), "ALL PERFECT" if perfect else "FULL COMBO", center + Vector2(0, 22), 76, Color(tint, alpha), 6)

func _draw_charge(c: CanvasItem, lane: int, note: Dictionary) -> void:
	var p := _lane_at(lane, Y_JUDGE)
	var fraction := clampf((song_time - float(note.hit_time)) / float(note.dur_sec), 0.0, 1.0)
	var wave := sin(_sway * 10.0) * 0.5 + 0.5
	ConcertUI.draw_smooth_glow(c, p, 135, 48, Color(_hold, 0.30 + 0.22 * wave))
	_ellipse(c, p, 94, 33, Color(_hold, 0.55), 1.8)
	_ellipse(c, p, 94, 33, CREAM, 3.6, -PI * 0.5, -PI * 0.5 + TAU * maxf(0.01, fraction))
	for i in range(8):
		var life := fposmod(float(i) / 8.0 + _sway * 1.5, 1.0)
		var side := (-1 if i % 2 == 0 else 1)
		var dot_pos := p + Vector2(side * (60.0 + 23.0 * sin(i * 1.5 + _sway)), -life * 60.0)
		_spark(c, dot_pos, 6.0 * (1.0 - life), CREAM)
	var release_cue := float(note.end_time) - song_time <= TAIL_PERFECT
	_center(c, ConcertUI.font_score(), "RELEASE" if release_cue else "HOLD", p + Vector2(0, 7), 25, INK)

func _draw_impact(c: CanvasItem, burst: Dictionary) -> void:
	var lane := int(burst.lane)
	var center := _lane_at(lane, Y_JUDGE)
	var progress := float(burst.t) / float(burst.dur)
	var k := 1.0 - pow(1.0 - progress, 2.3)
	var fade := pow(1.0 - progress, 1.45)
	var col: Color = GRADE_COLORS[burst.grade]
	if burst.failed:
		ConcertUI.draw_smooth_glow(c, center, 123, 48, Color(col, 0.76 * fade))
		for side in [-1, 1]:
			var start := center + Vector2(side * (6.0 + k * 42), 4 + k * 16)
			var end := center + Vector2(side * (88.0 + k * 24), k * 27)
			c.draw_line(start, end, Color(col, fade), 4.0, true)
			c.draw_line(center + Vector2(side * 13, -13), center - Vector2(side * 13, -13), Color(col, fade), 4.0, true)
		return
	if burst.accent:
		ConcertUI.draw_smooth_glow(c, center, 165, 104, Color(GOLD, fade))
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8.0 - 0.2)
			_spark(c, center + ray * (32 + 92 * k), 15 * fade, Color(GOLD, fade))
	var strength := float(burst.strength)
	ConcertUI.draw_hit_fx_burst(c, center, _hit_fx_id, _lane_color(lane), col, progress, strength)

func _draw_judgment(c: CanvasItem, event: Dictionary) -> void:
	var grade := str(event.grade)
	var lane := int(event.lane)
	var progress := float(event.t) / float(event.dur)
	var fade := clampf((1.0 - progress) / 0.56, 0.0, 1.0)
	var lift := (1.0 - pow(1.0 - progress, 2.0)) * 30.0
	var fail := grade == "miss" or grade == "break"
	var base_y := float(event.y) - lift
	var pos := _lane_at(lane, base_y)
	var color: Color = GRADE_COLORS[grade]
	var px := 38 if grade == "perfect" else (31 if grade == "good" else 28)
	var label := str(event.get("custom_label", GRADE_LABELS[grade]))
	if event.accent and not event.has("custom_label"):
		label += " ★"
		color = GOLD
	if _judgments.size() > 1:
		px = mini(px, 26)
	var popup := 1.0 + 0.13 * maxf(0.0, 1.0 - progress * 4.0)
	ConcertUI.draw_smooth_glow(c, pos - Vector2(0, 8), 115, 53, Color(INK, 0.95 * fade))
	var basis := Transform2D(Vector2(popup, 0), Vector2(-0.16, popup), pos)
	c.draw_set_transform_matrix(basis)
	_center(c, ConcertUI.font_score(), label, Vector2(0, 0), px, Color(color, fade), 3)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _demo or grade == "miss" or (fail and _play_mode != "practice"):
		return
	var sub := "+%d" % int(event.points)
	if _play_mode == "practice" or (not event.tail and grade in ["good", "offset"]):
		var ms := int(event.ms)
		sub = "%s %d ms" % ["EARLY" if ms < 0 else "LATE", absi(ms)]
	elif event.tail:
		sub = "TAIL  " + sub
	_center(c, ConcertUI.font_score(), sub, pos + Vector2(0, 19), 20, Color(CREAM, fade), 2)

func _center(c: CanvasItem, font: Font, text: String, baseline: Vector2, px: int, col: Color, outline := 0) -> void:
	var x := roundf(baseline.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5)
	var origin := Vector2(x, roundf(baseline.y))
	if outline > 0:
		c.draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(INK, col.a * 0.84))
	c.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _draw_header(c: CanvasItem) -> void:
	var font := ConcertUI.font_score()
	var progress := clampf(_audio_time / song_end_time, 0.0, 1.0)
	var px := 1280.0 * progress
	c.draw_line(Vector2(0, 4), Vector2(1280, 4), Color("324667c4"), 4.0)
	c.draw_line(Vector2(0, 4), Vector2(px, 4), _theme_tint, 4.0)
	ConcertUI.draw_smooth_glow(c, Vector2(px, 5), 60, 18, Color(_theme_tint, 0.84))
	_spark(c, Vector2(px, 5), 11, CREAM)
	c.draw_string(ConcertUI.font_bold(), Vector2(160, 49), level_data.name, HORIZONTAL_ALIGNMENT_LEFT, 328, 28, Color.WHITE)
	var details := "%s  ·  %s  ·  %d BPM" % [GameData.INSTRUMENT_NAMES[instrument], level_data.difficulty_label, int(level_data.bpm)]
	c.draw_string(ConcertUI.font_bold(), Vector2(161, 76), details, HORIZONTAL_ALIGNMENT_LEFT, 326, 17, Color("c4defa"))
	if _demo:
		_center(c, ConcertUI.font_bold(), "演奏示范", Vector2(998, 48), 25, GOLD, 2)
		_center(c, ConcertUI.font_regular(), "本次不计分", Vector2(998, 73), 16, CREAM, 2)
		return
	if not _tour_ctx.is_empty():
		var t_pill := Rect2(442, 24, 108, 30)
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#192a54ee"), Color(GOLD, 0.9), 15, 1, 0), t_pill)
		_center(c, ConcertUI.font_bold(), "巡演 %d/%d" % [int(_tour_ctx.get("stage", 1)), int(_tour_ctx.get("total", 3))], t_pill.get_center() + Vector2(0, 1), 15, GOLD)
	if _play_mode != "normal":
		var master := _play_mode == "master"
		_center(c, ConcertUI.font_bold(), "大师挑战 MASTER" if master else "排练 0.75×", Vector2(255, 106), 18, GOLD if master else ICE, 2)
	if _mirror or _hidden:
		var m_parts := PackedStringArray()
		if _mirror:
			m_parts.append("镜像")
		if _hidden:
			m_parts.append("渐隐")
		var mod_y := 130.0 if _play_mode != "normal" else 106.0
		_center(c, ConcertUI.font_bold(), " · ".join(m_parts), Vector2(255, mod_y), 16, ICE, 2)
	var digits := "%06d" % score
	var muted := maxi(0, digits.length() - str(score).length())
	var x := 1246.0
	var nudge := _gain_pulse * 2.0
	for i in range(digits.length() - 1, -1, -1):
		var col := Color("8199bf") if i < muted else Color.WHITE.lerp(GOLD, _gain_pulse * 0.65)
		_center(c, font, digits[i], Vector2(x - 14, 65 - nudge), 56, col, 2)
		x -= 29.0
	c.draw_string(font, Vector2(x - 134, 62), "SCORE", HORIZONTAL_ALIGNMENT_RIGHT, 118, 21, Color("bed3ee"))
	c.draw_string(font, Vector2(1006, 92), "ACCURACY   %d%%" % roundi(_get_accuracy()), HORIZONTAL_ALIGNMENT_RIGHT, 240, 22, Color("d0e2f8"))
	if total_judged > 0:
		var r_txt := _live_rank()
		var r_col := GOLD if r_txt.begins_with("S") else ICE
		var badge_x := 1196.0
		var badge_rect := Rect2(badge_x, 102, 50, 22)
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#0c1c3ee8"), Color(r_col, 0.85), 5, 1, 0), badge_rect)
		_center(c, font, r_txt, Vector2(badge_x + 25.0, 119.0), 17, r_col)
		var ap := _is_live_ap()
		var fc := _is_live_fc()
		if ap or fc:
			var g_col := GOLD if ap else ICE
			var g_txt := "AP" if ap else "FC"
			var gem_rect := Rect2(badge_x - 48.0, 102, 42, 22)
			c.draw_style_box(ConcertUI.make_glass_stylebox(Color(g_col, 0.22), Color(g_col, 0.92), 5, 1, 0), gem_rect)
			_center(c, font, g_txt, Vector2(badge_x - 27.0, 119.0), 16, g_col)
	if _gain > 0 and _gain_pulse > 0.0:
		var rise := (1.0 - _gain_pulse) * 12
		c.draw_string(font, Vector2(x - 160, 99 - rise), "+%d" % _gain, HORIZONTAL_ALIGNMENT_RIGHT, 144, 26, Color(GOLD, minf(1.0, _gain_pulse * 2.0)))

func _draw_fever(c: CanvasItem) -> void:
	var compact := not _relay_partner.is_empty()
	var p := Vector2(1162, 204) if compact else Vector2(1116, 321)
	var s := 0.68 if compact else 1.0
	var font := ConcertUI.font_score()
	var active := _fever_charge() >= FEVER_AT
	var col := ROSE.lerp(GOLD, _fever_light)
	var rim := Color("ffd977") if active else Color("dddaf9")
	var count := mini(_fever_charge(), FEVER_AT)
	ConcertUI.draw_smooth_glow(c, p, 169 * s, 163 * s, Color(col, 0.25 + _fever_light * 0.39 + 0.12 * _beat_pulse))
	c.draw_circle(p, 80 * s, Color("09112edb"), true, -1, true)
	c.draw_arc(p, 83 * s, 0, TAU, 100, Color(rim, 0.46), 1.0, true)
	c.draw_arc(p, 65 * s, 0, TAU, 100, Color(rim, 0.54), 1.0, true)
	var first := -PI * 0.5
	for i in range(FEVER_AT):
		var angle := first + TAU * float(i) / float(FEVER_AT)
		var tint := _left.lerp(_right, float(i) / float(FEVER_AT - 1)).lerp(GOLD, _fever_light)
		var earned := i < count
		var end := angle + TAU / float(FEVER_AT) - 0.033
		c.draw_arc(p, 74 * s, angle + 0.033, end, 15, tint if earned else Color("485377"), 8.0 * s, true)
		if earned:
			c.draw_arc(p, 74 * s, angle + 0.033, end, 15, Color(Color.WHITE, 0.66), 1.7 * s, true)
	var phase := _sway * (0.4 + _fever_light)
	for k in range(2):
		var start := phase + PI * float(k)
		c.draw_arc(p, 92 * s, start, start + 1.25, 30, Color(rim, 0.75), 1.5, true)
		_spark(c, p + Vector2.from_angle(start + 1.25) * (92 * s), (8.5 + 3.0 * _beat_pulse) * s, CREAM)
	_center(c, font, "FEVER", p - Vector2(0, 13 * s), int(round(25 * s)), rim)
	var multiplier := "ON" if _demo else "x1.5"
	_center(c, font, multiplier if active else "%d / %d" % [count, FEVER_AT], p + Vector2(0, 21 * s), int(round((40 if active else 32) * s)), CREAM)
	var sub := "加成 +%d" % fever_bonus if active else "蓄满 12 格加分"
	if _demo:
		sub = "已蓄满" if active else "蓄满 12 格开启"
	if not compact:
		_center(c, ConcertUI.font_bold(), sub, p + Vector2(0, 129), 18, CREAM, 2)

func _draw_combo(c: CanvasItem) -> void:
	var font := ConcertUI.font_score()
	var number := str(combo)
	var label := "COMBO"
	var first := float(notes[0].hit_time) if not notes.is_empty() else 0.0
	if song_time < first and total_judged == 0:
		var tick := clampi(ceili((first - song_time) / sec_per_beat), 1, 3)
		number = str(tick)
		label = "READY"
	var active := _fever_charge() >= FEVER_AT
	var tint := GOLD if active else Color("cce7ff")
	var burst := _combo_pulse * _combo_pulse
	var n := 81 + roundi(10.0 * burst)
	ConcertUI.draw_smooth_glow(c, Vector2(CENTER, 108), 150, 93, Color(INK, 0.80))
	if active:
		ConcertUI.draw_smooth_glow(c, Vector2(CENTER, 128), 134, 65, Color(GOLD, 0.16 + 0.26 * burst))
	elif combo >= 24:
		ConcertUI.draw_smooth_glow(c, Vector2(CENTER, 122), 146, 68, Color(ICE, 0.18 + 0.20 * burst))
	_center(c, font, label, Vector2(CENTER, 67), 25, tint, 3)
	_center(c, font, number, Vector2(CENTER, 131 + 3.0 * burst), n, CREAM if active else Color.WHITE, 4)
	for side in [-1, 1]:
		var pt := Vector2(CENTER + side * 82, 102)
		var end := pt + Vector2(side * (38.0 + 24.0 * burst), 0.0)
		c.draw_line(pt, end, Color(tint, 0.72), 1.5, true)
		_spark(c, pt, 8 + _beat_pulse * 3, tint)
	if active and not _demo:
		_center(c, font, "FEVER   x1.5", Vector2(CENTER, 166), 24, GOLD, 2)
	if not _demo and combo >= 24:
		var tier_txt := "MAESTRO" if combo >= 40 else "VIRTUOSO"
		var tier_col := Color("ffcb67") if combo >= 40 else ICE
		var tier_y := 188.0 if active else 166.0
		_center(c, font, tier_txt, Vector2(CENTER, tier_y), 19, tier_col, 2)

func _draw_countdown(c: CanvasItem) -> void:
	var remaining := maxf(0.0, float(_resume_until - Time.get_ticks_usec()) / 1000000.0)
	var number := str(clampi(ceili(remaining * 3.0 / RESUME_TIME), 1, 3))
	var pos := Vector2(CENTER, 360)
	ConcertUI.draw_smooth_glow(c, pos, 260, 185, Color(INK, 0.98))
	_center(c, ConcertUI.font_score(), number, pos + Vector2(0, 23), 92, CREAM, 3)
	var prompt := "准备继续"
	for lane in range(4):
		if not _demo and active_holds[lane] >= 0:
			prompt = "请按住 " + str(LANE_LABELS[lane]) if not lane_down[lane] else "保持长按"
	_center(c, ConcertUI.font_bold(), prompt, pos + Vector2(0, 63), 22, GOLD, 2)

# The QA runner seeks through the same chart and scoring code as normal input.
func _qa_seek(index: int, delta: float, press: bool, miss := false) -> void:
	qa_freeze_mode = true
	for i in range(index):
		var n := notes[i]
		song_time = float(n.hit_time) + (0.11 if i == 3 or i == 8 else 0.0)
		_on_lane_press(int(n.lane))
		if n.kind == "half":
			song_time = float(n.end_time)
		_on_lane_release(int(n.lane))
		_update_effects(1.0)
	var now := notes[index]
	song_time = float(now.hit_time)
	if press:
		_on_lane_press(int(now.lane))
		if now.kind != "half":
			_on_lane_release(int(now.lane))
	song_time += delta
	if miss:
		_advance_chart()
	_update_effects(0.11 if miss else maxf(delta, 0.0))
	_audio_time = song_time
	_sway = song_time
	_beat_pulse = 0.6
	_combo_tier_vis = 1.0 if combo >= 40 else (0.5 if combo >= 24 else 0.0)
	_chord_flash = 0.0
	_fever_light = 1.0 if _fever_charge() >= FEVER_AT else 0.0
	AudioSynth.stop_all_voices()
	_redraw_layers()

func setup_qa_showcase_frame() -> void:
	_qa_seek(12, -0.11, false)

func setup_qa_hit_frame() -> void:
	_qa_seek(11, 0.112, true)

func setup_qa_hold_frame() -> void:
	_qa_seek(14, 0.49, true)

func setup_qa_miss_frame() -> void:
	_qa_seek(12, _win_offset() + 0.11, false, true)

extends Control

# Local 2-Player Simultaneous Co-op Duet (Twin 4-lane perspective highways on 1280x720)
# P1: A S D F (left highway, x=338)  |  P2: J K L ; or Arrows (right highway, x=942)
# Both players hear their own real sampled instrument simultaneously on a shared clock.

signal back_requested()

const StageEffects = preload("res://scripts/StageEffects.gd")
const Y_FAR := 204.0
const Y_JUDGE := 588.0
const HALF_FAR := 64.0
const HALF_JUDGE := 224.0
const HW_CX := [338.0, 942.0]
const P1_KEYS := {KEY_A: 0, KEY_S: 1, KEY_D: 2, KEY_F: 3}
const P2_KEYS := {KEY_J: 0, KEY_K: 1, KEY_L: 2, KEY_SEMICOLON: 3, KEY_LEFT: 0, KEY_DOWN: 1, KEY_UP: 2, KEY_RIGHT: 3}
const LANE_LABELS := [["A", "S", "D", "F"], ["J", "K", "L", ";"]]
const LEAD_IN := 1.0
const APPROACH := 2.05
const CURVE := 1.15
const WIN_PERFECT := 0.10
const WIN_GOOD := 0.185
const WIN_OFFSET := 0.275
const FEVER_AT := 16
const GOLD := Color("ffdb76")
const ICE := Color("55deff")
const ROSE := Color("ff70be")
const INK := Color("07102d")
const CREAM := Color("fff9e4")

var level_idx := 0
var insts := ["flute", "clarinet"]
var level_data: Dictionary = {}
var sec_per_beat := 0.55
var charts: Array[Array] = [[], []]
var lane_down := [[false, false, false, false], [false, false, false, false]]
var lane_flash := [[0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0]]
var player_stats := [
	{"score": 0, "perfect": 0, "good": 0, "offset": 0, "miss": 0, "weighted": 0.0, "judged": 0, "pulse": 0.0, "holds": [-1, -1, -1, -1]},
	{"score": 0, "perfect": 0, "good": 0, "offset": 0, "miss": 0, "weighted": 0.0, "judged": 0, "pulse": 0.0, "holds": [-1, -1, -1, -1]},
]
var team_score := 0
var team_combo := 0
var team_max_combo := 0
var song_time := 0.0
var song_end_time := 20.0
var _start_usec := 0
var _next_beat := -1
var _sway := 0.0
var _beat_pulse := 0.0
var _finished := false
var _qa_frozen := false
var _judgments: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _canvas: Control
var _result_backdrop: ColorRect
var _result_panel: Panel
var _result_canvas: Control
var _result_data: Dictionary = {}

func setup(p_level_idx: int, p1_inst: String, p2_inst: String) -> void:
	level_idx = clampi(p_level_idx, 0, GameData.LEVELS.size() - 1)
	level_data = GameData.get_level(level_idx)
	var avail: Array = level_data.instruments
	var i1 := p1_inst if p1_inst in avail else str(avail[0])
	var i2 := p2_inst if (p2_inst in avail and p2_inst != i1) else (str(avail[1]) if avail.size() > 1 and str(avail[1]) != i1 else str(avail[0]))
	insts = [i1, i2]
	sec_per_beat = 60.0 / maxf(30.0, float(level_data.bpm))

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	if level_data.is_empty():
		var lv := GameData.get_level(GameData.selected_level_index)
		var arr: Array = lv.instruments
		setup(GameData.selected_level_index, str(arr[0]), str(arr[1]) if arr.size() > 1 else str(arr[0]))
	ConcertUI.add_concert_backdrop(self, 640.0, 0.72)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_duet)
	_canvas.gui_input.connect(_on_pointer)
	add_child(_canvas)
	ConcertUI.add_back(self, _exit_duet, "返回舞台")
	ConcertUI.add_mute(self)
	_build_result_modal()
	_start_duet()

func _build_result_modal() -> void:
	_result_backdrop = ColorRect.new()
	_result_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_result_backdrop.color = Color("040821d8")
	_result_backdrop.mouse_filter = MOUSE_FILTER_STOP
	_result_backdrop.visible = false
	add_child(_result_backdrop)
	_result_panel = Panel.new()
	_result_panel.position = Vector2(220, 96)
	_result_panel.size = Vector2(840, 528)
	_result_panel.visible = false
	_result_panel.add_theme_stylebox_override("panel", ConcertUI.make_glass_stylebox(Color("0b1838fa"), Color(GOLD, 0.85), 14, 1, 24))
	add_child(_result_panel)
	_result_canvas = Control.new()
	_result_canvas.position = Vector2.ZERO
	_result_canvas.size = Vector2(840, 528)
	_result_canvas.mouse_filter = MOUSE_FILTER_IGNORE
	_result_canvas.draw.connect(_draw_result_panel)
	_result_panel.add_child(_result_canvas)
	ConcertUI.action(_result_panel, Rect2(204, 456, 200, 50), "返回舞台", _exit_duet, "secondary", 19)
	ConcertUI.action(_result_panel, Rect2(436, 456, 200, 50), "再演一局", _start_duet, "primary", 19)

func _start_duet() -> void:
	AudioSynth.stop_all_voices()
	var lid := str(level_data.id)
	AudioSynth.preload_instrument("ui_fx")
	AudioSynth.preload_instrument(insts[0])
	AudioSynth.preload_instrument(insts[1])
	charts = [[], []]
	var max_t := 0.0
	for p in 2:
		var raw := GameData.get_score(lid, insts[p])
		for rn in raw:
			var dur_b := float(rn.dur)
			var ht := LEAD_IN + float(rn.beat) * sec_per_beat
			var d := dur_b * sec_per_beat
			var sp := str(rn.get("special", ""))
			var kind := sp if sp in ["trill", "gliss"] else ("half" if dur_b >= 1.5 else "tap")
			charts[p].append({
				"hit_time": ht, "dur_sec": d, "end_time": ht + d, "lane": int(rn.lane),
				"midi": int(rn.midi), "kind": kind, "accent": bool(rn.get("accent", false)),
				"gliss_to": int(rn.get("gliss_to", 3)), "trill_hits": int(rn.get("trill_hits", 3)),
				"state": "pending", "voice_token": 0,
			})
			max_t = maxf(max_t, ht + d)
	song_end_time = max_t + 1.4
	team_score = 0
	team_combo = 0
	team_max_combo = 0
	for p in 2:
		player_stats[p] = {"score": 0, "perfect": 0, "good": 0, "offset": 0, "miss": 0, "weighted": 0.0, "judged": 0, "pulse": 0.0, "holds": [-1, -1, -1, -1]}
		lane_down[p] = [false, false, false, false]
		lane_flash[p] = [0.0, 0.0, 0.0, 0.0]
	_judgments.clear()
	_bursts.clear()
	_next_beat = -1
	_finished = false
	_qa_frozen = false
	_result_backdrop.visible = false
	_result_panel.visible = false
	song_time = 0.0
	_start_usec = Time.get_ticks_usec()
	_canvas.queue_redraw()

func _exit_duet() -> void:
	_finished = true
	AudioSynth.stop_all_voices()
	back_requested.emit()

func _note_y(dt: float) -> float:
	var t := dt / APPROACH
	if t < 0.0:
		return Y_JUDGE + minf(52.0, -t * 420.0)
	return lerpf(Y_FAR, Y_JUDGE, (1.0 - t) / (1.0 + CURVE * t))

func _width_at(y: float) -> float:
	return lerpf(HALF_FAR, HALF_JUDGE, (y - Y_FAR) / (Y_JUDGE - Y_FAR))

func _lane_at(player: int, lane: int, y: float) -> Vector2:
	return Vector2(float(HW_CX[player]) + (float(lane) - 1.5) * _width_at(y) * 0.5, y)

func _player_acc(p: int) -> float:
	var st: Dictionary = player_stats[p]
	var j := int(st.judged)
	return 100.0 if j == 0 else clampf(float(st.weighted) * 100.0 / float(j), 0.0, 100.0)

func _team_acc() -> float:
	var j := int(player_stats[0].judged) + int(player_stats[1].judged)
	if j == 0:
		return 100.0
	return clampf((float(player_stats[0].weighted) + float(player_stats[1].weighted)) * 100.0 / float(j), 0.0, 100.0)

func _on_pointer(ev: InputEvent) -> void:
	if _finished or _qa_frozen:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var p := 0 if ev.position.x < 640.0 else 1
		var cx := float(HW_CX[p])
		var w := _width_at(clampf(ev.position.y, Y_FAR, Y_JUDGE + 60.0))
		var lane := clampi(floori((ev.position.x - cx) * 2.0 / w + 2.0), 0, 3)
		if ev.pressed:
			_press(p, lane)
		else:
			_release(p, lane)
	elif ev is InputEventScreenTouch:
		var p := 0 if ev.position.x < 640.0 else 1
		var cx := float(HW_CX[p])
		var w := _width_at(clampf(ev.position.y, Y_FAR, Y_JUDGE + 60.0))
		var lane := clampi(floori((ev.position.x - cx) * 2.0 / w + 2.0), 0, 3)
		if ev.pressed:
			_press(p, lane)
		else:
			_release(p, lane)

func _input(event: InputEvent) -> void:
	if _finished or _qa_frozen or not (event is InputEventKey) or event.echo:
		return
	var k := int(event.keycode)
	if k == KEY_ESCAPE and event.pressed:
		get_viewport().set_input_as_handled()
		_exit_duet()
		return
	if P1_KEYS.has(k):
		get_viewport().set_input_as_handled()
		if event.pressed:
			_press(0, int(P1_KEYS[k]))
		else:
			_release(0, int(P1_KEYS[k]))
	elif P2_KEYS.has(k):
		get_viewport().set_input_as_handled()
		if event.pressed:
			_press(1, int(P2_KEYS[k]))
		else:
			_release(1, int(P2_KEYS[k]))

func _press(p: int, lane: int) -> void:
	lane_down[p][lane] = true
	lane_flash[p][lane] = 0.85
	var st: Dictionary = player_stats[p]
	if int(st.holds[lane]) >= 0:
		return
	var list: Array = charts[p]
	var best := -1
	var nearest := WIN_OFFSET + 0.0001
	for i in list.size():
		var n: Dictionary = list[i]
		if n.state != "pending" or int(n.lane) != lane:
			continue
		var d := absf(float(n.hit_time) - song_time)
		if d < nearest:
			nearest = d
			best = i
	if best < 0:
		return
	var note: Dictionary = list[best]
	var grade := "perfect" if nearest <= WIN_PERFECT else ("good" if nearest <= WIN_GOOD else "offset")
	var dur := float(note.end_time) - song_time if note.kind == "half" else float(note.dur_sec)
	if not _qa_frozen:
		note.voice_token = AudioSynth.play_note(insts[p], int(note.midi), maxf(0.10, dur), 0.72)
	if note.kind == "half":
		note.state = "holding"
		st.holds[lane] = best
	else:
		note.state = "done"
	_record_hit(p, lane, grade, bool(note.accent))

func _release(p: int, lane: int) -> void:
	lane_down[p][lane] = false
	var st: Dictionary = player_stats[p]
	var idx := int(st.holds[lane])
	if idx < 0:
		return
	var note: Dictionary = charts[p][idx]
	st.holds[lane] = -1
	note.state = "done"
	var dt := song_time - float(note.end_time)
	if dt < 0.0:
		AudioSynth.stop_voice(int(note.voice_token), 0.08)
	var pts := 150 if absf(dt) <= 0.22 else 80
	st.score = int(st.score) + pts
	team_score += pts

func _record_hit(p: int, lane: int, grade: String, accent: bool) -> void:
	var st: Dictionary = player_stats[p]
	st.judged = int(st.judged) + 1
	st[grade] = int(st[grade]) + 1
	var pts := 0
	if grade in ["perfect", "good"]:
		st.weighted = float(st.weighted) + (1.0 if grade == "perfect" else 0.82)
		team_combo += 1
		team_max_combo = maxi(team_max_combo, team_combo)
		pts = (300 if grade == "perfect" else 200) + mini(team_combo * 10, 160)
		if accent:
			pts *= 2
		if team_combo >= FEVER_AT:
			pts = roundi(float(pts) * 1.5)
		st.pulse = 1.0
		lane_flash[p][lane] = 1.0
	else:
		team_combo = 0
		if grade == "offset":
			st.weighted = float(st.weighted) + 0.42
			pts = 80
	st.score = int(st.score) + pts
	team_score += pts
	_bursts.append({"p": p, "lane": lane, "col": GOLD if grade == "perfect" else (ICE if grade == "good" else Color("ff647f")), "t": 0.0, "dur": 0.36})
	_judgments.append({"p": p, "lane": lane, "label": grade.to_upper() if grade != "offset" else "OFF", "col": GOLD if grade == "perfect" else (ICE if grade == "good" else Color("ff819a")), "t": 0.0, "dur": 0.38})

func _process(raw_delta: float) -> void:
	if _finished or _qa_frozen:
		return
	var dt := clampf(raw_delta, 0.0, 0.05)
	_sway += dt
	song_time = float(Time.get_ticks_usec() - _start_usec) / 1000000.0
	var phase := (song_time - LEAD_IN) / sec_per_beat
	var cur := floori(phase)
	if cur >= _next_beat and song_time < song_end_time - 1.4:
		_next_beat = cur + 1
		if cur < 2:
			AudioSynth.play_note("ui_fx", 77, 0.08, 0.12)
	_beat_pulse = pow(maxf(0.0, 1.0 - (phase - floor(phase)) * 1.4), 2.0)
	for p in 2:
		player_stats[p].pulse = maxf(0.0, float(player_stats[p].pulse) - dt * 3.4)
		for l in 4:
			lane_flash[p][l] = maxf(0.0, float(lane_flash[p][l]) - dt * 3.2)
		var list: Array = charts[p]
		for n in list:
			if n.state == "pending" and song_time > float(n.hit_time) + WIN_OFFSET:
				n.state = "missed"
				_record_hit(p, int(n.lane), "miss", false)
			elif n.state == "holding" and song_time > float(n.end_time) + 0.3:
				_release(p, int(n.lane))
	for arr in [_bursts, _judgments]:
		for i in range(arr.size() - 1, -1, -1):
			arr[i].t = float(arr[i].t) + dt
			if float(arr[i].t) >= float(arr[i].dur):
				arr.remove_at(i)
	if song_time >= song_end_time:
		_finish()
		return
	_canvas.queue_redraw()

func _finish() -> void:
	_finished = true
	AudioSynth.stop_all_voices()
	var p1s := {"score": int(player_stats[0].score), "accuracy": _player_acc(0)}
	var p2s := {"score": int(player_stats[1].score), "accuracy": _player_acc(1)}
	_result_data = GameData.record_duet_result(level_idx, insts[0], insts[1], team_score, _team_acc(), team_max_combo, p1s, p2s)
	_result_backdrop.visible = true
	_result_panel.visible = true
	_result_canvas.queue_redraw()

func setup_qa_duet_frame() -> void:
	_qa_frozen = true
	song_time = float(charts[0][0].hit_time) + 0.08 if not charts[0].is_empty() else 2.2
	for p in 2:
		var list: Array = charts[p]
		for i in mini(4, list.size()):
			var n: Dictionary = list[i]
			n.state = "done"
			_record_hit(p, int(n.lane), "perfect", bool(n.accent))
	_beat_pulse = 0.72
	_sway = 1.6
	_canvas.queue_redraw()

func _draw_duet() -> void:
	var c := _canvas
	ConcertUI.draw_top_bar_bg(c, 1280.0, 76.0)
	ConcertUI.draw_centered(c, Vector2(640, 38), "双人同屏合奏  ·  %s" % str(level_data.get("name", "")), ConcertUI.font_bold(), 24, GOLD)
	var prog := clampf(song_time / maxf(1.0, song_end_time), 0.0, 1.0)
	c.draw_line(Vector2(0, 75), Vector2(1280 * prog, 75), GOLD, 3.0, true)

	# Both dressed wing soloists high above the narrow lane tops — zero clipping or overlap!
	var wing_xs := [112.0, 1168.0]
	var wing_cols := [ICE, ROSE]
	var prof := GameData.get_profile()
	for p in 2:
		var wx := float(wing_xs[p])
		var col: Color = wing_cols[p]
		var inst_name := str(GameData.INSTRUMENT_NAMES.get(insts[p], insts[p]))
		var pulse := maxf(float(player_stats[p].pulse), _beat_pulse * 0.25)
		ConcertUI.draw_soloist(c, insts[p], str(prof.equipped_aura) if p == 0 else "aura_none", Vector2(wx, 240), 132, 66, col, pulse, _sway + p * 0.8)
		var tag := Rect2(wx - 80, 272, 160, 48)
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#0c1c40ea"), Color(col, 0.88), 8, 1, 0), tag)
		ConcertUI.draw_centered(c, Vector2(wx, 288), "P%d · %s" % [p + 1, inst_name], ConcertUI.font_bold(), 15, col)
		ConcertUI.draw_centered(c, Vector2(wx, 307), "%05d · %d%%" % [int(player_stats[p].score), roundi(_player_acc(p))], ConcertUI.font_score(), 15, CREAM)
		_draw_highway(c, p, col)

	# Center Harmony Hub (x=640, safely in 156px gap between highways)
	var fever_on := team_combo >= FEVER_AT
	var hub := Vector2(640, 370)
	ConcertUI.draw_smooth_glow(c, hub, 84, 110, Color(GOLD if fever_on else ICE, 0.22 + (0.28 if fever_on else 0.0)))
	var hub_box := Rect2(576, 266, 128, 206)
	c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#0a183be8"), Color(GOLD if fever_on else Color("#6f95d4"), 0.85), 14, 1, 0), hub_box)
	ConcertUI.draw_centered(c, Vector2(640, 294), "TEAM COMBO", ConcertUI.font_score(), 14, GOLD if fever_on else ICE)
	ConcertUI.draw_centered(c, Vector2(640, 344), str(team_combo), ConcertUI.font_score(), 54, CREAM)
	ConcertUI.draw_centered(c, Vector2(640, 392), "HARMONY ×1.5" if fever_on else "协同蓄力 %d/%d" % [mini(team_combo, FEVER_AT), FEVER_AT], ConcertUI.font_bold(), 13, GOLD if fever_on else ConcertUI.DETAIL)
	ConcertUI.draw_centered(c, Vector2(640, 428), "总分 %06d" % team_score, ConcertUI.font_score(), 17, ConcertUI.PAPER)
	ConcertUI.draw_centered(c, Vector2(640, 452), "准度 %d%%" % roundi(_team_acc()), ConcertUI.font_score(), 16, ICE)

	for b in _bursts:
		var k := float(b.t) / float(b.dur)
		var pt := _lane_at(int(b.p), int(b.lane), Y_JUDGE)
		ConcertUI.draw_smooth_glow(c, pt, 56 + k * 42, 24 + k * 14, Color(b.col, 1.0 - k))
	for j in _judgments:
		var k := float(j.t) / float(j.dur)
		var pt := _lane_at(int(j.p), int(j.lane), Y_JUDGE - 54.0 - k * 24.0)
		ConcertUI.draw_centered(c, pt, str(j.label), ConcertUI.font_score(), 20, Color(j.col, 1.0 - k))

func _draw_highway(c: CanvasItem, p: int, col: Color) -> void:
	var cx := float(HW_CX[p])
	var deck := PackedVector2Array([
		Vector2(cx - HALF_FAR, Y_FAR), Vector2(cx + HALF_FAR, Y_FAR),
		Vector2(cx + HALF_JUDGE, Y_JUDGE + 22), Vector2(cx - HALF_JUDGE, Y_JUDGE + 22),
	])
	c.draw_colored_polygon(deck, Color("#081433dd"))
	for i in 5:
		var fx := cx + (float(i) - 2.0) * HALF_FAR * 0.5
		var jx := cx + (float(i) - 2.0) * HALF_JUDGE * 0.5
		c.draw_line(Vector2(fx, Y_FAR), Vector2(jx, Y_JUDGE + 22), Color(col, 0.85 if i in [0, 4] else 0.34), 2.4 if i in [0, 4] else 1.2, true)
	c.draw_line(Vector2(cx - HALF_JUDGE - 10, Y_JUDGE), Vector2(cx + HALF_JUDGE + 10, Y_JUDGE), CREAM, 3.0, true)
	for lane in 4:
		var pt := _lane_at(p, lane, Y_JUDGE)
		var act := maxf(float(lane_flash[p][lane]), 0.65 if lane_down[p][lane] else 0.0)
		ConcertUI.draw_smooth_glow(c, pt, 56, 22, Color(col, 0.28 + act * 0.52))
		c.draw_arc(pt, 30, 0, TAU, 24, col.lerp(CREAM, act), 2.4, true)
		ConcertUI.draw_centered(c, Vector2(pt.x, 646), str(LANE_LABELS[p][lane]), ConcertUI.font_score(), 24, CREAM if act < 0.4 else GOLD)
	var list: Array = charts[p]
	for n in list:
		var held := str(n.state) == "holding"
		if str(n.state) != "pending" and not held:
			continue
		var dt := 0.0 if held else float(n.hit_time) - song_time
		if dt > APPROACH:
			continue
		var hy := _note_y(dt)
		var pos := _lane_at(p, int(n.lane), hy)
		var sc := _width_at(hy) / HALF_JUDGE * 0.56
		if n.kind == "half":
			var end_dt := float(n.end_time) - song_time
			var ty := _note_y(minf(APPROACH, maxf(0.0, end_dt)))
			var tpos := _lane_at(p, int(n.lane), ty)
			c.draw_line(pos, tpos, Color(GOLD, 0.7), maxf(4.0, 22.0 * sc), true)
		var ncol := GOLD if bool(n.accent) else (Color("62ffd4") if n.kind == "trill" else col)
		StageEffects.draw_musical_note(c, pos, sc, ncol, "half" if n.kind == "half" else "quarter", 1.0, held, _sway, clampf(1.0 - absf(dt) / 0.16, 0.0, 1.0), bool(n.accent))

func _draw_result_panel() -> void:
	var c := _result_canvas
	if _result_data.is_empty():
		return
	var passed := bool(_result_data.get("passed", false))
	var stars := int(_result_data.get("stars", 0))
	ConcertUI.draw_centered(c, Vector2(420, 48), "双人同屏合奏 · 谢幕" if passed else "差一点点 · 再接再厉", ConcertUI.font_bold(), 30, GOLD if passed else ICE)
	ConcertUI.draw_centered(c, Vector2(420, 88), "《%s》  ·  团队总分 %06d  ·  团队准度 %d%%" % [str(_result_data.level_name), int(_result_data.team_score), int(_result_data.team_acc)], ConcertUI.font_bold(), 19, CREAM)
	for i in 3:
		ConcertUI.draw_star(c, Vector2(420 + (i - 1) * 56, 134), 22, i < stars)
	for p in 2:
		var px := 215.0 + p * 410.0
		ConcertUI.draw_soloist(c, insts[p], "aura_staff" if passed else "aura_none", Vector2(px, 316), 156, 78, ICE if p == 0 else ROSE, 0.4, 0.0)
		var p_name := str(GameData.INSTRUMENT_NAMES.get(insts[p], insts[p]))
		ConcertUI.draw_centered(c, Vector2(px, 378), "P%d · %s" % [p + 1, p_name], ConcertUI.font_bold(), 20, ICE if p == 0 else ROSE)
		ConcertUI.draw_centered(c, Vector2(px, 408), "得分 %d  ·  准度 %d%%" % [int(player_stats[p].score), roundi(_player_acc(p))], ConcertUI.font_score(), 18, CREAM)
	ConcertUI.draw_centered(c, Vector2(420, 274), "最高连击", ConcertUI.font_bold(), 17, ConcertUI.DETAIL)
	ConcertUI.draw_centered(c, Vector2(420, 308), str(int(_result_data.team_max_combo)), ConcertUI.font_score(), 34, GOLD)
	ConcertUI.draw_centered(c, Vector2(420, 396), "+%d 演出币%s" % [int(_result_data.coins_earned), " · 双方声部已点亮！" if passed else ""], ConcertUI.font_bold(), 18, GOLD)

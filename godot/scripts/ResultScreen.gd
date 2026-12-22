extends Control

signal retry_requested()
signal next_requested()
signal back_requested()

const LEFT := 584.0
const RIGHT := 1220.0
const HERO_X := 279.0
const STAR_TIME := 0.18
const GOLD := Color("ffe295")
const PAPER := Color("fffaf0")
const BLUE := Color("c5d9ff")
const MINT := Color("83ebff")
const COLORS := {
	"perfect": Color("ffe189"), "good": Color("79edff"), "offset": Color("ffae72"), "miss": Color("ff819a"),
}
const JUDGMENTS := ["perfect", "good", "offset", "miss"]

var _canvas: Control
var _res: Dictionary
var _piece: Dictionary
var _cover: Texture2D
var _medal: Texture2D
var _aura: String
var _rank: String
var _passed := false
var _timings: Array
var _mean_error := 0
var _signed_mean_ms := 0
var _count_played := 0
var _calibrate_btn: Button
var _relay_btn: Button
var _suggested_offset := 0
var _feedback := ""
var _next_label := ""
var _t := 0.0
var _stars_sounded := 0
var _qa_frozen := false
var _leaving := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_res = GameData.last_result
	_piece = GameData.get_level(int(_res.get("level_idx", GameData.selected_level_index)))
	_cover = ConcertUI.get_tex("res://assets/art/track-%d.webp" % int(_piece.index))
	_medal = ConcertUI.get_tex("res://assets/art/medal.webp")
	_passed = bool(_res.get("passed", false))
	_rank = _grade(roundi(float(_res.get("accuracy", 0.0))), bool(_res.get("all_perfect", false)))
	var profile := GameData.get_profile()
	_aura = str(profile.get("equipped_aura", "aura_none"))
	_timings = _res.get("timings", [])
	var signed_sum := 0
	for event in _timings:
		if event.grade != "miss":
			_count_played += 1
			_mean_error += absi(int(event.ms))
			signed_sum += int(event.ms)
	if _count_played > 0:
		_mean_error = roundi(float(_mean_error) / float(_count_played))
		_signed_mean_ms = roundi(float(signed_sum) / float(_count_played))
	_feedback = _summary()
	_next_label = _next_action()
	ConcertUI.add_concert_backdrop(self, HERO_X, 0.92)
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.draw.connect(_draw_results.bind(layer))
	add_child(layer)
	_canvas = layer
	_build_controls()
	AudioSynth.stop_ensemble_preview()
	if bool(_res.get("piece_completed", false)):
		AudioSynth.start_ensemble_preview(str(_piece.id), float(_piece.bpm), _piece.instruments, 0.42)


func _grade(accuracy: int, all_perfect: bool) -> String:
	if all_perfect:
		return "SSS"
	if accuracy >= 95:
		return "SS"
	if accuracy >= 90:
		return "S"
	if accuracy >= 80:
		return "A"
	if accuracy >= 75:
		return "B"
	return "C" if accuracy >= 60 else "D"

func _summary() -> String:
	if _res.get("play_mode") == "practice":
		return "排练完成，获得 10 金币。正式演奏可解锁声部"
	var unlocks := PackedStringArray()
	var new_part := str(_res.get("newly_unlocked_part", ""))
	var new_piece := str(_res.get("newly_unlocked_level", ""))
	if not new_part.is_empty():
		unlocks.append("已解锁%s声部" % str(GameData.INSTRUMENT_NAMES.get(new_part, new_part)))
	if not new_piece.is_empty():
		unlocks.append("已解锁《%s》" % new_piece)
	if bool(_res.get("piece_just_completed", false)):
		unlocks.append("全声部合奏已开启")
	if not unlocks.is_empty():
		return "   ·   ".join(unlocks)
	if not _passed:
		return "准确率达到 60% 即可通过"
	var broken := int(_res.get("broken_holds", 0))
	if broken > 0:
		return "%d 次长音提前松开，下次按到尾端再松手" % broken
	if bool(_res.get("all_perfect", false)):
		return "所有音符和长音收尾都获得了完美判定"
	if bool(_res.get("full_combo", false)):
		return "全程连击，挑战所有音符完美命中"
	if int(_res.get("stars", 0)) < 3:
		return "准确率达到 90% 可获得三星"
	return "保持连击，挑战全连"

func _next_action() -> String:
	var parts: Array = _piece.instruments
	var index := parts.find(_res.get("instrument", GameData.selected_instrument))
	if index >= 0 and index + 1 < parts.size() and GameData.is_part_unlocked(_piece.id, str(parts[index + 1])):
		return "演奏下一声部"
	var next := int(_res.get("level_idx", GameData.selected_level_index)) + 1
	if next < GameData.LEVELS.size() and GameData.is_level_unlocked(next):
		return "下一首"
	return ""

func _build_controls() -> void:
	ConcertUI.add_mute(self, Vector2(1204, 20))
	var w := 186.0 if not _next_label.is_empty() else 303.0
	ConcertUI.action(self, Rect2(LEFT, 618, w, 58), "返回舞台", _leave.bind(back_requested), "secondary", 19)
	ConcertUI.action(self, Rect2(LEFT + w + 15, 618, w, 58), "再演一次", _leave.bind(retry_requested), "primary" if not _passed or _next_label.is_empty() else "secondary", 19)
	if not _next_label.is_empty():
		var x := LEFT + 2.0 * (w + 15.0)
		ConcertUI.action(self, Rect2(x, 618, RIGHT - x, 58), _next_label, _leave.bind(next_requested), "primary" if _passed else "secondary", 20)
	var cur_off := int(GameData.get_settings().audio_offset_ms)
	_suggested_offset = clampi(cur_off + roundi(float(_signed_mean_ms) / 5.0) * 5, -120, 120)
	var has_relay := _passed and str(_res.get("play_mode", "normal")) != "practice" and not bool(_res.get("demo", false))
	if abs(_signed_mean_ms) >= 15 and _count_played >= 8 and str(_res.get("play_mode", "normal")) != "practice" and _suggested_offset != cur_off:
		var cal_x := 802.0 if has_relay else 968.0
		var cal_w := 204.0 if has_relay else 252.0
		var cal_txt := ("一键校准 (%+d ms)" if has_relay else "一键校准延迟 (%+d ms)") % _suggested_offset
		_calibrate_btn = ConcertUI.action(self, Rect2(cal_x, 434, cal_w, 34), cal_txt, _apply_calibration, "ghost", 14)
	if has_relay:
		_relay_btn = ConcertUI.action(self, Rect2(1016, 434, 204, 34), "复制合奏接力码", _copy_relay_code, "secondary", 14)

func _copy_relay_code() -> void:
	var code := GameData.build_relay_code(_res, str(_res.get("hit_mask", "")))
	DisplayServer.clipboard_set(code)
	AudioSynth.play_coin_chime()
	if _relay_btn != null:
		_relay_btn.text = "已复制接力码 ✓"
		ConcertUI.style_glass_button(_relay_btn, 14, "primary")

func _apply_calibration() -> void:
	GameData.update_settings({"audio_offset_ms": _suggested_offset})
	AudioSynth.play_ui_chime(true)
	if _calibrate_btn != null:
		_calibrate_btn.disabled = true
		_calibrate_btn.text = "已校准至 %+d ms" % _suggested_offset

func _leave(action: Signal) -> void:
	if _leaving:
		return
	_leaving = true
	AudioSynth.stop_ensemble_preview()
	AudioSynth.stop_all_voices()
	action.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode not in [KEY_ESCAPE, KEY_R, KEY_ENTER, KEY_KP_ENTER]:
			return
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
		if event.keycode == KEY_ESCAPE:
			_leave(back_requested)
		elif event.keycode == KEY_R:
			_leave(retry_requested)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_leave(next_requested if _passed and not _next_label.is_empty() else retry_requested)

func _process(delta: float) -> void:
	if _qa_frozen or _leaving:
		return
	_t += minf(0.05, delta)
	var earned := int(_res.get("stars", 0))
	var revealed := mini(earned, floori(_t / STAR_TIME))
	while _stars_sounded < revealed:
		var pitch := int([72, 76, 79][_stars_sounded])
		AudioSynth.play_note("piano", pitch, 0.33, 0.18)
		_stars_sounded += 1
	_canvas.queue_redraw()

func setup_qa_result_frame() -> void:
	_t = 1.65
	_qa_frozen = true
	_canvas.queue_redraw()

func _draw_results(c: CanvasItem) -> void:
	var col := Color("050e29f4")
	ConcertUI.draw_fade(c, Rect2(335, 0, 315, 720), Color(col, 0), col)
	ConcertUI.draw_fade(c, Rect2(650, 0, 630, 720), col, Color("061337df"))
	ConcertUI.draw_fade(c, Rect2(0, 495, 1280, 225), Color("04092100"), Color("020822aa"), false)
	_draw_soloist(c)
	_draw_title(c)
	_draw_medal(c)
	_draw_summary(c)
	_draw_accuracy(c)
	ConcertUI.draw_centered(c, Vector2((LEFT + RIGHT) * 0.5, 575), _feedback, ConcertUI.font_bold(), 19, GOLD if _passed else BLUE)

func _draw_soloist(c: CanvasItem) -> void:
	var pulse := maxf(AudioSynth.get_beat_pulse(), 0.36 + sin(_t * 2.6) * 0.15)
	var tint := GOLD if _passed else MINT
	var earned := int(_res.get("stars", 0))
	var root := Vector2(HERO_X, 531)
	# Slivers of foil orbit the musician, outside the results text.
	for k in range(40 if _passed else 16):
		var phase := fposmod(float(k) * 0.773 + _t * 0.13, 1.0)
		var x := float(k * 103 % 496) + 28 + 19 * sin(_t * 1.9 + k)
		var p := Vector2(x, phase * 580)
		var fade := sin(phase * PI)
		var color: Color = [GOLD, MINT, Color("ff99cb"), PAPER][k % 4] if _passed else MINT
		if k % 3 == 0:
			ConcertUI.draw_twinkle(c, p, 3 + fade * 6.0, Color(color, 0.82 * fade))
		elif _passed:
			var d := Vector2.from_angle(_t * 3.0 + k * 4.1) * (4.8 + 1.2 * sin(float(k) + _t))
			c.draw_line(p - d, p + d, Color(color, 0.86 * fade), 1.8 + absf(sin(_t * 3.5 + k)) * 3.4, true)
	var inst := str(_res.get("instrument", "flute"))
	ConcertUI.draw_soloist(c, inst, _aura, root, 355, 192, tint, pulse, _t)
	for i in range(3):
		var pos := Vector2(HERO_X + (i - 1) * 87, 110 if i == 1 else 134)
		var age := _t - float(i + 1) * STAR_TIME
		var fill := i < earned and age >= 0.0
		var radius := 40.0 if i == 1 else 30.0
		if fill:
			radius *= 1.0 + 0.39 * pow(maxf(0.0, 1.0 - age / 0.29), 2.0)
			ConcertUI.draw_smooth_glow(c, pos, 75, 75, Color(GOLD, 0.74))
		_draw_faceted_star(c, pos, radius, fill)
		if fill:
			var glint := 9.0 + 4.0 * sin(_t * 2.0 + i)
			ConcertUI.draw_twinkle(c, pos + Vector2(0.5, -0.25) * radius, glint, PAPER)
	var caption := "演奏完成" if _passed else "未通过"
	var face := ConcertUI.font_bold()
	var px := 40
	if bool(_res.get("full_combo", false)):
		caption = "ALL PERFECT" if bool(_res.get("all_perfect", false)) else "FULL COMBO"
		face = ConcertUI.font_score()
		px = 55
	ConcertUI.draw_smooth_glow(c, Vector2(HERO_X, 616), 241, 82, Color(tint, 0.16))
	ConcertUI.draw_centered(c, Vector2(HERO_X, 614), caption, face, px, tint, 2.0)
	ConcertUI.draw_ornamental_divider(c, HERO_X, 661, 141, Color(tint, 0.74))

func _draw_faceted_star(c: CanvasItem, pos: Vector2, radius: float, filled: bool) -> void:
	# Ten alternating facets catch the moving highlight as each star is awarded.
	var tips := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		var r := radius if i % 2 == 0 else radius * 0.47
		tips.append(pos + Vector2.from_angle(a) * r)
	var shadow := PackedVector2Array()
	for p in tips:
		shadow.append(p + Vector2(0, 4))
	c.draw_colored_polygon(shadow, Color("986125") if filled else Color("06112b"))
	if filled:
		for i in 10:
			var a := tips[i]
			var b := tips[(i + 1) % 10]
			var gleam := pow(maxf(0.0, sin(_t * 2.2 - i * 0.63)), 3)
			var edge := Color("d18320") if i % 2 == 0 else Color("ffdb71")
			edge = edge.lerp(PAPER, gleam * 0.65)
			var middle := Color("ffd851") if i % 2 == 0 else PAPER
			c.draw_polygon(PackedVector2Array([a, b, pos]), PackedColorArray([edge, edge, middle]))
	else:
		c.draw_colored_polygon(tips, Color("26345b"))
	tips.append(tips[0])
	c.draw_polyline(tips, GOLD if filled else Color("7086b1"), 2.0, true)

func _draw_title(c: CanvasItem) -> void:
	var bold := ConcertUI.font_bold()
	var numerals := ConcertUI.font_score()
	var art := Rect2(LEFT, 45, 83, 83)
	c.draw_texture_rect(_cover, art, false)
	c.draw_rect(art, Color("fce7adbe"), false, 1.2, true)
	c.draw_string(bold, Vector2(686, 84), str(_piece.name), HORIZONTAL_ALIGNMENT_LEFT, 298, 35, PAPER)
	var line := "%s   ·   %s   ·   %d BPM" % [_res.get("instrument_name", ""), _piece.difficulty_label, int(_piece.bpm)]
	if bool(_res.get("mirror", false)):
		line += " · 镜像"
	if bool(_res.get("hidden", false)):
		line += " · 渐隐"
	c.draw_string(bold, Vector2(688, 117), line, HORIZONTAL_ALIGNMENT_LEFT, 320, 17, BLUE)
	var mode := str(_res.get("play_mode", "normal"))
	if mode != "normal":
		ConcertUI.draw_centered(c, Vector2(HERO_X, 32), "MASTER" if mode == "master" else "排练 0.75×", bold, 18, GOLD if mode == "master" else BLUE)
	if int(_res.get("accent_total", 0)) > 0:
		ConcertUI.draw_centered(c, Vector2(HERO_X, 688), "重音 ★ %d / %d" % [_res.accent_hits, _res.accent_total], bold, 16, GOLD)
	if _res.has("relay_partner") and not (_res.get("relay_partner", {}) as Dictionary).is_empty():
		var rp: Dictionary = _res.get("relay_partner", {})
		var rb := int(_res.get("relay_bonus", 0))
		ConcertUI.draw_centered(c, Vector2(HERO_X, 58), "跨设备合奏通关 · 搭档 %s%s" % [str(rp.get("nickname", "")), (" (+%d♪)" % rb) if rb > 0 else ""], bold, 15, MINT)
	ConcertUI.draw_coin_pill(c, Rect2(1055, 21, 138, 40), int(GameData.get_profile().get("coins", 0)))
	var progress := 1.0 - pow(1.0 - clampf(_t / 0.86, 0.0, 1.0), 3.0)
	var display := roundi(float(_res.get("score", 0)) * progress)
	var label := "演奏得分"
	c.draw_string(bold, Vector2(LEFT, 170), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, BLUE)
	if bool(_res.get("is_new_best", false)):
		c.draw_string(numerals, Vector2(LEFT + 97, 172), "NEW BEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, GOLD)
	var text := "%06d" % display
	var point := Vector2(LEFT - 2, 244)
	c.draw_string(numerals, point + Vector2(0, 3.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 87, Color("a57839"))
	c.draw_string(numerals, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 87, PAPER)
	var bonus := int(_res.get("fever_bonus", 0))
	if bonus > 0:
		c.draw_string(numerals, Vector2(LEFT + 296, 218), "FEVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD)
		c.draw_string(numerals, Vector2(LEFT + 296, 245), "+%d" % bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, GOLD)

func _draw_medal(c: CanvasItem) -> void:
	var pos := Vector2(1094, 166)
	var tint := GOLD if _passed else MINT
	var edge := Color("ae672a") if _passed else Color("426aa4")
	var intro := clampf((_t - 0.19) / 0.55, 0.0, 1.0)
	var scale_in := 1.0 - pow(1.0 - intro, 3.0) + 0.10 * sin(PI * intro)
	if scale_in <= 0.01:
		return
	c.draw_set_transform(pos, 0.0, Vector2.ONE * scale_in)
	ConcertUI.draw_smooth_glow(c, Vector2.ZERO, 165, 138, Color(tint, 0.24 + 0.06 * sin(_t * 3.1)))
	var mod := Color.WHITE if _passed else Color("7e99c9")
	c.draw_texture_rect(_medal, Rect2(-142, -95, 284, 190), false, mod)
	var px := 85 if _rank.length() == 1 else (63 if _rank.length() == 2 else 48)
	var font := ConcertUI.font_display()
	var width := font.get_string_size(_rank, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var baseline := Vector2(-width * 0.5, float(px) * 0.33 - 4.0)
	c.draw_string(font, baseline + Vector2(1.0, 3.0), _rank, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge)
	c.draw_string(font, baseline, _rank, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
	ConcertUI.draw_twinkle(c, Vector2(0, -82), 10.0 + 5.0 * sin(_t * 4.0), PAPER)
	ConcertUI.draw_twinkle(c, Vector2(0, 74), 5.0 + 2.0 * cos(_t * 4.0), PAPER)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_summary(c: CanvasItem) -> void:
	var num := ConcertUI.font_score()
	var bold := ConcertUI.font_bold()
	var rule := Color("89bcfc63")
	c.draw_line(Vector2(LEFT, 274), Vector2(RIGHT, 274), rule, 1.0, true)
	c.draw_line(Vector2(LEFT, 339), Vector2(RIGHT, 339), rule, 1.0, true)
	var labels := ["准确率", "最高连击", "演出币"]
	var values := ["%d%%" % int(_res.get("accuracy", 0)), str(_res.get("max_combo", 0)), "+%d" % int(_res.get("coins_earned", 0))]
	for i in range(3):
		var x := LEFT + i * 223.0
		c.draw_string(bold, Vector2(x, 314), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, BLUE)
		c.draw_string(num, Vector2(x + 87, 319), values[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 35, GOLD if i == 2 else PAPER)
	var counts: Dictionary = _res.get("counts", {})
	for i in range(4):
		var grade := str(JUDGMENTS[i])
		var x := LEFT + i * 160.0
		c.draw_string(num, Vector2(x, 378), grade.to_upper() if grade != "offset" else "OFF", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, COLORS[grade])
		c.draw_string(num, Vector2(x, 417), "%02d" % int(counts.get(grade, 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 41, PAPER)

func _draw_accuracy(c: CanvasItem) -> void:
	var font := ConcertUI.font_bold()
	var n := _timings.size()
	var rule := Color("8ebeff55")
	if n == 0:
		# Legacy results only have aggregate counts, never invent a timing history.
		c.draw_string(font, Vector2(LEFT, 465), "判定分布", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, BLUE)
		var counts: Dictionary = _res.get("counts", {})
		var total := 0
		for key in JUDGMENTS:
			total += int(counts.get(key, 0))
		var x := LEFT
		for key in JUDGMENTS:
			var width := (RIGHT - LEFT) * float(counts.get(key, 0)) / float(maxi(total, 1))
			if width > 0.0:
				c.draw_line(Vector2(x, 502), Vector2(x + width, 502), COLORS[key], 10.0)
			x += width
		return
	c.draw_string(font, Vector2(LEFT, 459), "击打偏差", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, BLUE)
	if _count_played > 0:
		var bias := "节奏精准" if abs(_signed_mean_ms) < 8 else (("偏早 %d ms" % absi(_signed_mean_ms)) if _signed_mean_ms < 0 else ("偏晚 %d ms" % _signed_mean_ms))
		var caption := ("±%d ms · %s" % [_mean_error, bias]) if (_calibrate_btn != null and _relay_btn != null) else ("平均 ±%d ms · %s" % [_mean_error, bias])
		var right_edge := (790.0 if _calibrate_btn != null and _relay_btn != null else (954.0 if _calibrate_btn != null else (1002.0 if _relay_btn != null else RIGHT))) - LEFT
		c.draw_string(font, Vector2(LEFT, 459), caption, HORIZONTAL_ALIGNMENT_RIGHT, right_edge, 14 if (_calibrate_btn != null and _relay_btn != null) else 16, BLUE)
	var start := LEFT + 36
	var mid := 505.0
	c.draw_string(font, Vector2(LEFT, 490), "早", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BLUE)
	c.draw_string(font, Vector2(LEFT, 533), "晚", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BLUE)
	for offset in [-27, 0, 27]:
		c.draw_line(Vector2(start, mid + offset), Vector2(RIGHT, mid + offset), rule if offset else Color("b4cdfb99"), 1.2, true)
	var step := (RIGHT - start) / float(n)
	var revealed := clampi(ceili((_t - 0.25) * 1.45 * float(n)), 0, n)
	for i in range(revealed):
		var event: Dictionary = _timings[i]
		var x := start + (float(i) + 0.5) * step
		var pos := Vector2(x, mid)
		var col: Color = COLORS[event.grade]
		if event.grade == "miss":
			c.draw_line(pos - Vector2(0, 26), pos + Vector2(0, 26), Color(col, 0.76), minf(3.0, step * 0.5), true)
			continue
		var dot := Vector2(x, mid + 27.0 * clampf(float(event.ms) / 265.0, -1.0, 1.0))
		if absf(pos.y - dot.y) > 1.0:
			c.draw_line(pos, dot, Color(col, 0.67), 1.8, true)
		c.draw_circle(dot, minf(3.4, step * 0.39), col, true, -1.0, true)

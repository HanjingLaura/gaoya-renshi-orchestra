extends Control

# Concert Tour Medley Hub (3 curated 3-piece consecutive marathons with Trophy Badges).

signal tour_started(tour_id: String, part_picks: Array)
signal next_leg_requested()
signal back_requested()

var _mode := "hub" # "hub" | "intermission" | "finale"
var _picks := {} # tour_id -> Array[String] of 3 instrument IDs
var _canvas: Control
var _intermission_data: Dictionary = {}
var _finale_data: Dictionary = {}
var _pick_btns: Array[Button] = []

func setup(p_mode: String = "hub", p_data: Dictionary = {}) -> void:
	_mode = p_mode
	if p_mode == "intermission":
		_intermission_data = p_data.duplicate(true)
	elif p_mode == "finale":
		_finale_data = p_data.duplicate(true)

func setup_intermission(data: Dictionary) -> void:
	setup("intermission", data)

func setup_finale(data: Dictionary) -> void:
	setup("finale", data)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	ConcertUI.add_concert_backdrop(self, 640.0, 0.85)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_view)
	add_child(_canvas)
	ConcertUI.add_back(self, func(): back_requested.emit())
	ConcertUI.add_mute(self)
	if _mode == "hub":
		_build_hub()
	elif _mode == "intermission":
		ConcertUI.action(self, Rect2(470, 560, 340, 58), "奏响下一乐章  ›", func(): next_leg_requested.emit(), "primary", 22)
	else:
		ConcertUI.action(self, Rect2(470, 566, 340, 58), "返回巡演厅", func(): back_requested.emit(), "primary", 22)

func _build_hub() -> void:
	for ti in GameData.CONCERT_TOURS.size():
		var tour: Dictionary = GameData.CONCERT_TOURS[ti]
		var tid := str(tour.id)
		var arr: Array = []
		for pid in tour.pieces:
			var lvl := GameData.get_level_by_id(str(pid))
			arr.append(str(lvl.instruments[0]))
		_picks[tid] = arr
		var x0 := 42.0 + ti * 408.0
		var piece_ids: Array = tour.pieces
		for pi in piece_ids.size():
			var pid := str(piece_ids[pi])
			var lvl := GameData.get_level_by_id(pid)
			var py := 268.0 + pi * 88.0
			var btn := ConcertUI.action(self, Rect2(x0 + 252, py + 22, 106, 34), "", _cycle_pick.bind(tid, pi, pid), "ghost", 14)
			btn.text = str(GameData.INSTRUMENT_NAMES.get(arr[pi], arr[pi])) + " ↻"
			_pick_btns.append(btn)
		ConcertUI.action(self, Rect2(x0 + 26, 562, 328, 52), "启程巡演", _launch.bind(tid), "primary", 20)

func _cycle_pick(tid: String, leg_idx: int, pid: String) -> void:
	var lvl := GameData.get_level_by_id(pid)
	var insts: Array = lvl.instruments
	var arr: Array = _picks[tid]
	var cur := insts.find(str(arr[leg_idx]))
	arr[leg_idx] = str(insts[(cur + 1) % insts.size()])
	_picks[tid] = arr
	AudioSynth.play_ui_chime(true)
	var btn_idx := 0
	for t in GameData.CONCERT_TOURS:
		if str(t.id) == tid:
			btn_idx += leg_idx
			break
		btn_idx += (t.pieces as Array).size()
	if btn_idx < _pick_btns.size():
		_pick_btns[btn_idx].text = str(GameData.INSTRUMENT_NAMES.get(arr[leg_idx], arr[leg_idx])) + " ↻"

func _launch(tid: String) -> void:
	AudioSynth.play_ui_chime(true)
	tour_started.emit(tid, (_picks[tid] as Array).duplicate())

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back_requested.emit()

func _draw_view() -> void:
	var c := _canvas
	ConcertUI.draw_menu_shade(c, 0.0)
	ConcertUI.draw_header(c, "音乐会巡演", int(GameData.get_profile().coins), GameData.get_total_stars())
	if _mode == "hub":
		ConcertUI.draw_centered(c, Vector2(640, 100), "连演三首传世名篇 · 延续连击 · 赢得专属巡演徽章", ConcertUI.font_regular(), 17, ConcertUI.DETAIL)
		for ti in GameData.CONCERT_TOURS.size():
			var tour: Dictionary = GameData.CONCERT_TOURS[ti]
			var tid := str(tour.id)
			var accent: Color = tour.accent
			var rec := GameData.get_tour_record(tid)
			var cleared := bool(rec.get("cleared", false))
			var x0 := 42.0 + ti * 408.0
			var card := Rect2(x0, 126, 380, 506)
			c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#0c1a3ae8"), Color(accent, 0.85 if cleared else 0.45), 14, 1, 12), card)
			c.draw_string(ConcertUI.font_bold(), Vector2(x0 + 26, 166), str(tour.name), HORIZONTAL_ALIGNMENT_LEFT, 330, 22, accent)
			c.draw_string(ConcertUI.font_regular(), Vector2(x0 + 26, 194), str(tour.subtitle), HORIZONTAL_ALIGNMENT_LEFT, 330, 15, ConcertUI.DETAIL)
			var badge_txt := ("✓ " + str(tour.badge)) if cleared else ("徽章：" + str(tour.badge))
			c.draw_style_box(ConcertUI.make_glass_stylebox(Color(accent, 0.16), Color(accent, 0.72), 6, 1, 0), Rect2(x0 + 26, 208, 174, 28))
			ConcertUI.draw_centered(c, Vector2(x0 + 113, 222), badge_txt, ConcertUI.font_bold(), 13, accent)
			c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#13284eee"), Color(ConcertUI.GOLD, 0.55), 6, 1, 0), Rect2(x0 + 210, 208, 144, 28))
			ConcertUI.draw_centered(c, Vector2(x0 + 282, 222), "首通 +%d ♪" % int(tour.reward), ConcertUI.font_score(), 14, ConcertUI.GOLD)
			var piece_ids: Array = tour.pieces
			for pi in piece_ids.size():
				var lvl := GameData.get_level_by_id(str(piece_ids[pi]))
				var py := 268.0 + pi * 88.0
				var cov := ConcertUI.get_tex("res://assets/art/track-%d.webp" % int(lvl.index))
				if cov != null:
					c.draw_texture_rect(cov, Rect2(x0 + 26, py, 64, 64), false)
				c.draw_rect(Rect2(x0 + 26, py, 64, 64), Color(accent, 0.5), false, 1.0)
				var title_str := "%d. %s" % [pi + 1, str(lvl.name)]
				c.draw_string(ConcertUI.font_bold(), Vector2(x0 + 98, py + 24), title_str, HORIZONTAL_ALIGNMENT_LEFT, 150, 14 if title_str.length() > 9 else 16, ConcertUI.PAPER)
				c.draw_string(ConcertUI.font_regular(), Vector2(x0 + 98, py + 50), "%s · %d BPM" % [str(lvl.difficulty_label), int(lvl.bpm)], HORIZONTAL_ALIGNMENT_LEFT, 150, 13, ConcertUI.DETAIL)
			if cleared:
				ConcertUI.draw_centered(c, Vector2(x0 + 190, 540), "最佳 %06d · 准度 %d%% · ★%d" % [int(rec.get("best_score", 0)), int(rec.get("best_acc", 0)), int(rec.get("stars", 0))], ConcertUI.font_score(), 15, ConcertUI.GOLD)
			else:
				ConcertUI.draw_centered(c, Vector2(x0 + 190, 540), "难度：%s  ·  3 首连续挑战" % str(tour.difficulty_label), ConcertUI.font_regular(), 14, ConcertUI.DETAIL)
	elif _mode == "intermission":
		var box := Rect2(260, 150, 760, 380)
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#0c1a3afa"), Color(ConcertUI.GOLD, 0.8), 16, 1, 20), box)
		ConcertUI.draw_centered(c, Vector2(640, 212), "乐章 %d / 3 完成" % int(_intermission_data.get("completed_stage", 1)), ConcertUI.font_bold(), 30, ConcertUI.GOLD)
		ConcertUI.draw_centered(c, Vector2(640, 268), "《%s》  ·  本曲得分 %d  ·  准度 %d%%" % [str(_intermission_data.get("last_piece", "")), int(_intermission_data.get("last_score", 0)), int(_intermission_data.get("last_acc", 0))], ConcertUI.font_bold(), 20, ConcertUI.PAPER)
		ConcertUI.draw_centered(c, Vector2(640, 336), "累计总分 %06d    ·    继承连击 %d" % [int(_intermission_data.get("total_score", 0)), int(_intermission_data.get("carry_combo", 0))], ConcertUI.font_score(), 28, ConcertUI.ICE)
		ConcertUI.draw_centered(c, Vector2(640, 412), "下一乐章：《%s》 · %s" % [str(_intermission_data.get("next_piece", "")), str(_intermission_data.get("next_inst_name", ""))], ConcertUI.font_bold(), 22, ConcertUI.GOLD)
	else:
		var box := Rect2(240, 130, 800, 410)
		var passed := bool(_finale_data.get("passed", false))
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#0c1a3afa"), Color(ConcertUI.GOLD if passed else ConcertUI.ICE, 0.88), 16, 1, 24), box)
		ConcertUI.draw_centered(c, Vector2(640, 186), "巡演凯旋颁奖台" if passed else "巡演谢幕", ConcertUI.font_bold(), 34, ConcertUI.GOLD if passed else ConcertUI.ICE)
		ConcertUI.draw_centered(c, Vector2(640, 232), str(_finale_data.get("tour_name", "")), ConcertUI.font_bold(), 22, ConcertUI.PAPER)
		var stars := int(_finale_data.get("stars", 0))
		for i in 3:
			ConcertUI.draw_star(c, Vector2(640 + (i - 1) * 64, 286), 26, i < stars)
		ConcertUI.draw_centered(c, Vector2(640, 356), "%06d" % int(_finale_data.get("total_score", 0)), ConcertUI.font_score(), 56, ConcertUI.PAPER)
		ConcertUI.draw_centered(c, Vector2(640, 408), "平均准度 %d%%  ·  最高连击 %d  ·  +%d 演出币" % [int(_finale_data.get("avg_acc", 0)), int(_finale_data.get("max_combo", 0)), int(_finale_data.get("coins_earned", 0))], ConcertUI.font_bold(), 19, ConcertUI.GOLD)
		if passed:
			ConcertUI.draw_centered(c, Vector2(640, 466), "已授予荣誉徽章：【%s】%s" % [str(_finale_data.get("badge", "")), "（首次获得！）" if bool(_finale_data.get("first_clear", false)) else ""], ConcertUI.font_bold(), 20, ConcertUI.ICE)

extends Control

signal back_requested()

var _t := 0.0
var _canvas: Control
var _claims: Array[Button] = []
var _all: Button
var _unclaimed := 0
var _completed := 0
var _rewarded := 0
var _reward_time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	ConcertUI.add_concert_backdrop(self, 243.0, 0.92)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_contents)
	add_child(_canvas)
	ConcertUI.add_back(self, func(): back_requested.emit())
	ConcertUI.add_mute(self)
	for i in GameData.TASK_DEFS.size():
		var task: Dictionary = GameData.TASK_DEFS[i]
		var button := ConcertUI.action(self, Rect2(1066, 123 + i * 97, 151, 46), "领取", _claim.bind(task["id"]), "primary", 18)
		_claims.append(button)
	_all = ConcertUI.action(self, Rect2(114, 598, 258, 56), "全部领取", _claim.bind(""), "primary", 21)
	_refresh()

func _refresh() -> void:
	_unclaimed = 0
	_completed = 0
	for i in GameData.TASK_DEFS.size():
		var task: Dictionary = GameData.TASK_DEFS[i]
		var complete := GameData.get_task_progress(task) >= int(task["target"])
		var claimed := GameData.is_task_claimed(task["id"])
		if complete:
			_completed += 1
		var button := _claims[i]
		button.disabled = not complete or claimed
		button.text = "已领取" if claimed else ("领取" if complete else "进行中")
		if not button.disabled:
			_unclaimed += int(task["reward"])
		ConcertUI.style_glass_button(button, 18, "primary" if not button.disabled else "ghost")
	_all.disabled = _unclaimed == 0
	_all.text = "全部领取   +%d" % _unclaimed if _unclaimed > 0 else ("已全部领取" if _completed == GameData.TASK_DEFS.size() else "暂无可领奖励")
	_canvas.queue_redraw()

func _claim(id: String) -> void:
	var amount := 0
	for task in GameData.TASK_DEFS:
		if (id.is_empty() or id == task["id"]) and GameData.claim_task(task["id"]):
			amount += int(task["reward"])
	if amount == 0:
		return
	_rewarded = amount
	_reward_time = _t
	AudioSynth.play_coin_chime()
	_refresh()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		back_requested.emit()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_t += minf(0.05, delta)
	_canvas.queue_redraw()

func _draw_contents() -> void:
	var c := _canvas
	var profile := GameData.get_profile()
	ConcertUI.draw_menu_shade(c, 553.0)
	ConcertUI.draw_header(c, "任务", int(profile["coins"]))
	var pulse := 0.5 + 0.5 * sin(_t * 2.0)
	ConcertUI.draw_soloist(c, profile["avatar"], profile["equipped_costumes"], profile["equipped_aura"], Vector2(243, 467), 322, 164, ConcertUI.GOLD, pulse, _t)
	var progress := "已完成   %d / %d" % [_completed, GameData.TASK_DEFS.size()]
	ConcertUI.draw_centered(c, Vector2(243, 547), progress, ConcertUI.font_bold(), 24, ConcertUI.PAPER, 1.0)
	for i in GameData.TASK_DEFS.size():
		_draw_task(c, GameData.TASK_DEFS[i], 146.0 + i * 97.0)
	var age := _t - _reward_time
	if _rewarded > 0 and age < 2.4:
		var alpha := clampf((2.4 - age) * 2, 0.0, 1.0)
		ConcertUI.draw_centered(c, Vector2(995.0, 43 - 6 * minf(1.0, age * 3)), "+%d" % _rewarded, ConcertUI.font_score(), 28, Color(ConcertUI.GOLD, alpha))
		for i in 8:
			var pos := Vector2(1076.0, 38) + Vector2.from_angle(i * PI / 4.0) * (17.0 + age * 66.0)
			ConcertUI.draw_twinkle(c, pos, maxf(0.0, 1.0 - age * 1.8) * 6.0, ConcertUI.GOLD)

func _draw_task(c: CanvasItem, task: Dictionary, y: float) -> void:
	var goal := int(task["target"])
	var done := mini(GameData.get_task_progress(task), goal)
	var claimed := GameData.is_task_claimed(task["id"])
	var ready := done == goal and not claimed
	var accent := ConcertUI.GOLD if ready else (ConcertUI.ICE if claimed else Color("#75baff"))
	if ready:
		ConcertUI.draw_fade(c, Rect2(488, y - 42, 584, 84), Color("#ffce682d"), Color("#ffce6800"))
	c.draw_line(Vector2(487, y + 48), Vector2(1232, y + 48), Color("#7398ca4a"), 1.0, true)
	var cover := ConcertUI.get_tex("res://assets/art/tasks.webp")
	var modulation := Color.WHITE if ready else (Color("#8396bb") if claimed else Color("#c2d5f2"))
	c.draw_texture_rect(cover, Rect2(507, y - 29, 56, 56), false, modulation)
	var title_col := ConcertUI.PAPER if not claimed else ConcertUI.DETAIL
	c.draw_string(ConcertUI.font_bold(), Vector2(589, y - 3), task["title"], HORIZONTAL_ALIGNMENT_LEFT, 349, 21, title_col)
	ConcertUI.draw_coin_medallion(c, Vector2(955, y), 12)
	c.draw_string(ConcertUI.font_score(), Vector2(974, y + 8), "+%d" % int(task["reward"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, ConcertUI.GOLD)
	c.draw_line(Vector2(590, y + 19), Vector2(825, y + 19), Color("#6a91c555"), 5.0, true)
	if done > 0:
		c.draw_line(Vector2(590, y + 19), Vector2(590.0 + 235.0 * done / goal, y + 19), accent, 5.0, true)
	ConcertUI.draw_centered(c, Vector2(866.0, y + 19), "%d / %d" % [done, goal], ConcertUI.font_score(), 19, accent)

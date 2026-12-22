extends Control

signal login_succeeded()
signal back_requested()

var _t := 0.0
var _register := false
var _avatar_idx := 0
var _canvas: Control
var _tabs: Array[Button] = []
var _nickname: LineEdit
var _password: LineEdit
var _error: Label
var _submit: Button
var _quick: ScrollContainer
var _prev: Button
var _next: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	ConcertUI.add_concert_backdrop(self, 321.0, 0.93)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_contents)
	add_child(_canvas)
	if GameData.is_logged_in():
		ConcertUI.add_back(self, func(): back_requested.emit())
	ConcertUI.add_mute(self)
	_prev = ConcertUI.action(self, Rect2(142, 593, 49, 46), "‹", _cycle_avatar.bind(-1), "ghost", 24)
	_next = ConcertUI.action(self, Rect2(451, 593, 49, 46), "›", _cycle_avatar.bind(1), "ghost", 24)
	_tabs.append(ConcertUI.action(self, Rect2(698, 159, 222, 49), "已有乐手", _set_mode.bind(false)))
	_tabs.append(ConcertUI.action(self, Rect2(934, 159, 222, 49), "新建乐手", _set_mode.bind(true)))
	_nickname = _field(268.0, "输入昵称，最多 14 个字", 14)
	_nickname.text_submitted.connect(func(_text): _submit_form())
	_nickname.text_changed.connect(func(_text):
		_password.clear()
		_error.text = ""
	)
	_password = _field(375.0, "未设置密码可留空", 32)
	_password.secret = true
	_password.text_submitted.connect(func(_text): _submit_form())
	_quick = ScrollContainer.new()
	_quick.position = Vector2(698, 457)
	_quick.size = Vector2(458, 58)
	_quick.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_quick.follow_focus = true
	add_child(_quick)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	_quick.add_child(row)
	for nick in GameData.get_registered_nicknames():
		var entry := ConcertUI.action(row, Rect2(), nick, _pick.bind(nick), "secondary", 16)
		entry.custom_minimum_size = Vector2(88, 39)
	_error = Label.new()
	_error.position = Vector2(698, 524)
	_error.size = Vector2(458, 30)
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error.add_theme_font_override("font", ConcertUI.font_bold())
	_error.add_theme_font_size_override("font_size", 17)
	_error.add_theme_color_override("font_color", ConcertUI.ROSE)
	add_child(_error)
	_submit = ConcertUI.action(self, Rect2(698, 566, 458, 58), "", _submit_form, "primary", 23)
	_set_mode(not GameData.has_any_account())

func _field(y: float, placeholder: String, limit: int) -> LineEdit:
	var input := LineEdit.new()
	input.position = Vector2(698, y)
	input.size = Vector2(458, 51)
	input.placeholder_text = placeholder
	input.max_length = limit
	ConcertUI.style_glass_input(input, 19)
	add_child(input)
	return input

func _set_mode(registering: bool) -> void:
	_register = registering
	_error.text = ""
	_password.clear()
	_nickname.text = "" if registering else GameData.current_user
	_prev.visible = registering
	_next.visible = registering
	_quick.visible = not registering
	_password.placeholder_text = "可留空，设置时至少输入两位" if registering else "未设置密码可留空"
	_submit.text = "创建并进入大厅" if registering else "进入大厅"
	for i in 2:
		ConcertUI.style_glass_button(_tabs[i], 19, "primary" if i == int(registering) else "ghost")
	_tabs[0].disabled = not GameData.has_any_account()
	_avatar_idx = maxi(0, GameData.AVATAR_CHOICES.find(GameData.get_profile()["avatar"]))

func _pick(nickname: String) -> void:
	_nickname.text = nickname
	_password.clear()
	_error.text = ""
	if str(GameData.accounts[nickname].get("password", "")).is_empty():
		_submit_form()
	else:
		_password.grab_focus()

func _cycle_avatar(step: int) -> void:
	_avatar_idx = posmod(_avatar_idx + step, GameData.AVATAR_CHOICES.size())
	AudioSynth.play_instrument_motif(GameData.AVATAR_CHOICES[_avatar_idx], 0.35)

func _submit_form() -> void:
	var result := {}
	if _register:
		result = GameData.register_account(_nickname.text, _password.text, GameData.AVATAR_CHOICES[_avatar_idx])
	else:
		result = GameData.login_account(_nickname.text, _password.text)
	if not result.get("ok", false):
		_error.text = str(result.get("error", "请检查昵称和密码"))
		AudioSynth.play_ui_chime(false)
		return
	AudioSynth.sync_from_settings()
	AudioSynth.play_coin_chime()
	login_succeeded.emit()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and GameData.is_logged_in():
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
		back_requested.emit()

func _process(delta: float) -> void:
	_t += minf(0.05, delta)
	_canvas.queue_redraw()

func _draw_contents() -> void:
	var c := _canvas
	ConcertUI.draw_menu_shade(c, 772.0)
	ConcertUI.draw_top_bar_bg(c, 1280, 76)
	c.draw_string(ConcertUI.font_bold(), Vector2(177 if GameData.is_logged_in() else 44, 48), "切换乐手" if GameData.is_logged_in() else "乐手档案", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, ConcertUI.PAPER)
	var prof: Dictionary = GameData.accounts.get(_nickname.text, {}) if not _register else {}
	var inst: String = prof.get("avatar", GameData.AVATAR_CHOICES[_avatar_idx])
	var pulse := 0.5 + 0.5 * sin(_t * 2.1)
	ConcertUI.draw_soloist(c, inst, prof.get("equipped_aura", "aura_none"), Vector2(321, 520), 372, 195, ConcertUI.GOLD, pulse, _t, Color.WHITE, prof.get("equipped_back", "back_none"), prof.get("equipped_podium", "podium_star"))
	var caption: String = GameData.INSTRUMENT_NAMES.get(inst, "长笛")
	if _register:
		caption += "   %d / %d" % [_avatar_idx + 1, GameData.AVATAR_CHOICES.size()]
	ConcertUI.draw_centered(c, Vector2(321, 616), caption, ConcertUI.font_bold(), 21, ConcertUI.PAPER, 1.0)
	c.draw_string(ConcertUI.font_bold(), Vector2(698, 252), "昵称", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ConcertUI.DETAIL)
	c.draw_string(ConcertUI.font_bold(), Vector2(698, 360), "密码", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ConcertUI.DETAIL)
	if _register:
		ConcertUI.draw_coin_medallion(c, Vector2(713, 480), 13.5)
		c.draw_string(ConcertUI.font_regular(), Vector2(739, 487), "创建乐手可获得 80 枚金币", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ConcertUI.GOLD)

extends Control

signal back_requested()

const PAGE_SIZE := 6

var _cards: Array[Dictionary] = []
var _page := 0
var _canvas: Control
var _grid: GridContainer
var _nickname: LineEdit
var _notice: Label
var _prev: Button
var _next: Button
var _available: VBoxContainer
var _suggestions: ScrollContainer
var _folio_backdrop: ColorRect
var _folio_modal: Panel
var _folio_friend: Dictionary = {}
var _folio_canvas: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	ConcertUI.add_concert_backdrop(self, 424.0, 0.91)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_contents)
	add_child(_canvas)
	ConcertUI.add_back(self, func(): back_requested.emit())
	ConcertUI.add_mute(self)
	_grid = GridContainer.new()
	_grid.position = Vector2(36, 111)
	_grid.size = Vector2(790, 492)
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	add_child(_grid)
	_prev = ConcertUI.action(self, Rect2(238, 633, 120, 45), "上一页", _turn.bind(-1), "secondary", 17)
	_next = ConcertUI.action(self, Rect2(490, 633, 120, 45), "下一页", _turn.bind(1), "secondary", 17)

	_nickname = LineEdit.new()
	_nickname.position = Vector2(875, 210)
	_nickname.size = Vector2(338, 48)
	_nickname.max_length = 14
	_nickname.placeholder_text = "输入乐手昵称"
	_nickname.text_submitted.connect(_add_friend)
	ConcertUI.style_glass_input(_nickname, 18)
	add_child(_nickname)
	ConcertUI.action(self, Rect2(875, 276, 338, 52), "添加乐友", func(): _add_friend(_nickname.text), "primary", 21)
	_notice = Label.new()
	_notice.position = Vector2(875, 341)
	_notice.size = Vector2(338, 57)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.add_theme_font_override("font", ConcertUI.font_bold())
	_notice.add_theme_font_size_override("font_size", 16)
	add_child(_notice)
	_suggestions = ScrollContainer.new()
	_suggestions.position = Vector2(875, 458)
	_suggestions.size = Vector2(338, 212)
	_suggestions.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_suggestions.follow_focus = true
	add_child(_suggestions)
	_available = VBoxContainer.new()
	_available.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_available.add_theme_constant_override("separation", 10)
	_suggestions.add_child(_available)
	_build_folio_modal()
	_refresh()

func _build_folio_modal() -> void:
	_folio_backdrop = ColorRect.new()
	_folio_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_folio_backdrop.color = Color("040821cc")
	_folio_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_folio_backdrop.visible = false
	_folio_backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_close_folio()
	)
	add_child(_folio_backdrop)
	_folio_modal = Panel.new()
	_folio_modal.position = Vector2(260, 104)
	_folio_modal.size = Vector2(760, 512)
	_folio_modal.visible = false
	_folio_modal.add_theme_stylebox_override("panel", ConcertUI.make_glass_stylebox(Color("0b1838fa"), Color("f4c96bcc"), 12, 1, 22))
	add_child(_folio_modal)
	_folio_canvas = Control.new()
	_folio_canvas.position = Vector2.ZERO
	_folio_canvas.size = Vector2(760, 512)
	_folio_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folio_canvas.draw.connect(_draw_folio)
	_folio_modal.add_child(_folio_canvas)
	var close_btn := ConcertUI.action(_folio_modal, Rect2(616, 444, 114, 42), "关闭", _close_folio, "secondary", 17)
	close_btn.tooltip_text = "Esc"

func _open_folio(friend: Dictionary) -> void:
	_folio_friend = friend
	_folio_backdrop.visible = true
	_folio_modal.visible = true
	_folio_canvas.queue_redraw()
	AudioSynth.play_ui_chime(true)

func _close_folio() -> void:
	_folio_friend = {}
	if _folio_backdrop != null:
		_folio_backdrop.visible = false
	if _folio_modal != null:
		_folio_modal.visible = false

func _add_friend(nickname: String) -> void:
	var result := GameData.add_friend_by_nickname(nickname)
	_notice.text = result["msg"]
	if result["ok"]:
		_notice.add_theme_color_override("font_color", ConcertUI.ICE)
		_nickname.clear()
		AudioSynth.play_coin_chime()
		_page = _cards.size() / PAGE_SIZE
		_refresh()
	else:
		_notice.add_theme_color_override("font_color", ConcertUI.ROSE)
		AudioSynth.play_ui_chime(false)

func _remove(nickname: String) -> void:
	if GameData.remove_friend(nickname):
		_notice.text = "已移除「%s」" % nickname
		_notice.add_theme_color_override("font_color", ConcertUI.DETAIL)
		AudioSynth.play_ui_chime(false)
		_refresh()

func _refresh() -> void:
	_cards = GameData.get_friend_cards()
	_cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a.get("stars", 0))
		var sb := int(b.get("stars", 0))
		return sa > sb if sa != sb else str(a.get("nickname", "")) < str(b.get("nickname", ""))
	)
	for item in _available.get_children():
		_available.remove_child(item)
		item.queue_free()
	var profile := GameData.get_profile()
	for nick in GameData.get_registered_nicknames():
		if nick == GameData.current_user or nick in profile["friends"]:
			continue
		var button := ConcertUI.action(_available, Rect2(), "+   " + nick, _add_friend.bind(nick), "secondary", 17)
		button.custom_minimum_size.y = 43
		button.clip_text = true
	_turn(0)

func _page_count() -> int:
	return maxi(1, ceili(float(_cards.size()) / PAGE_SIZE))

func _turn(delta: int) -> void:
	_page = clampi(_page + delta, 0, _page_count() - 1)
	_prev.visible = _page_count() > 1
	_next.visible = _prev.visible
	_prev.disabled = _page == 0
	_next.disabled = _page == _page_count() - 1
	for item in _grid.get_children():
		_grid.remove_child(item)
		item.queue_free()
	var start := _page * PAGE_SIZE
	for i in range(start, mini(start + PAGE_SIZE, _cards.size())):
		var friend := _cards[i]
		var tile := Control.new()
		tile.custom_minimum_size = Vector2(252, 239)
		tile.draw.connect(_draw_card.bind(tile, friend, i))
		var open_btn := Button.new()
		open_btn.position = Vector2.ZERO
		open_btn.size = Vector2(252, 239)
		open_btn.flat = true
		open_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal", "hover", "pressed", "focus"]:
			open_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		open_btn.pressed.connect(_open_folio.bind(friend))
		tile.add_child(open_btn)
		var remove := ConcertUI.action(tile, Rect2(207, 10, 34, 34), "×", _remove.bind(friend["nickname"]), "ghost", 17)
		remove.tooltip_text = "移除乐友"
		_grid.add_child(tile)
	_canvas.queue_redraw()

func _draw_card(c: Control, friend: Dictionary, rank_idx: int) -> void:
	ConcertUI.draw_glass_panel(c, Rect2(Vector2.ZERO, c.size), 8, false, ConcertUI.DETAIL, 0.89)
	ConcertUI.draw_conductor(c, friend.skin, friend.aura, friend.back, friend.podium, Vector2(126, 141), 112, 67, ConcertUI.ICE, 0.18, 0.0)
	var nick: String = friend["nickname"]
	if nick.length() > 10:
		nick = nick.left(9) + "…"
	c.tooltip_text = friend["nickname"]
	ConcertUI.draw_centered(c, Vector2(126, 179), nick, ConcertUI.font_bold(), 20, ConcertUI.PAPER)
	ConcertUI.draw_star(c, Vector2(22, 26), 8, int(friend["stars"]) > 0)
	c.draw_string(ConcertUI.font_score(), Vector2(37, 32), str(friend["stars"]), HORIZONTAL_ALIGNMENT_LEFT, 61, 18, ConcertUI.GOLD)
	if rank_idx < 3:
		var rcol: Color = [ConcertUI.GOLD, Color("d4e2ff"), Color("e8a36c")][rank_idx]
		var rbox := Rect2(146, 14, 48, 24)
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color(rcol, 0.18), Color(rcol, 0.85), 6, 1, 0), rbox)
		ConcertUI.draw_centered(c, rbox.get_center(), "#%d" % (rank_idx + 1), ConcertUI.font_score(), 15, rcol)
	var stats := "完奏 %d 首    /    通过 %d 声部" % [friend["finished"].size(), friend["cleared_parts"]]
	ConcertUI.draw_centered(c, Vector2(126, 213), stats, ConcertUI.font_regular(), 15, ConcertUI.DETAIL)

func _draw_folio() -> void:
	if _folio_friend.is_empty():
		return
	var c := _folio_canvas
	var f := _folio_friend
	ConcertUI.draw_conductor(c, f.skin, f.aura, f.back, f.podium, Vector2(158, 368), 268, 134, ConcertUI.GOLD, 0.35, 0.0)
	ConcertUI.draw_centered(c, Vector2(158, 434), str(f.get("nickname", "")), ConcertUI.font_bold(), 24, ConcertUI.GOLD)
	ConcertUI.draw_centered(c, Vector2(158, 466), "主修乐器：%s" % str(GameData.INSTRUMENT_NAMES.get(str(f.get("avatar", "flute")), "长笛")), ConcertUI.font_regular(), 16, ConcertUI.DETAIL)
	c.draw_line(Vector2(308, 34), Vector2(308, 478), Color(ConcertUI.LINE, 0.45), 1.0, true)
	c.draw_string(ConcertUI.font_bold(), Vector2(336, 62), "生涯荣誉档案", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ConcertUI.PAPER)
	var career_pairs := [
		["总星数", "★ %d / %d" % [int(f.get("stars", 0)), int(GameData.get_total_stars().max)]],
		["通过声部", "%d" % int(f.get("cleared_parts", 0))],
		["大师通关", "%d" % int(f.get("master_clears", 0))],
		["FC 全连", "%d" % int(f.get("fc_clears", 0))],
		["AP 全完美", "%d" % int(f.get("ap_clears", 0))],
		["收藏装扮", "%d" % int(f.get("owned_customs", 0))],
	]
	for i in career_pairs.size():
		var col := i % 3
		var row := i / 3
		var r := Rect2(336 + col * 134, 84 + row * 62, 122, 52)
		c.draw_style_box(ConcertUI.make_glass_stylebox(Color("#12244a"), Color("#6d91cf55"), 8, 1, 0), r)
		ConcertUI.draw_centered(c, Vector2(r.get_center().x, r.position.y + 18), career_pairs[i][0], ConcertUI.font_regular(), 13, ConcertUI.DETAIL)
		ConcertUI.draw_centered(c, Vector2(r.get_center().x, r.position.y + 39), career_pairs[i][1], ConcertUI.font_score(), 17, ConcertUI.GOLD if i == 0 else ConcertUI.PAPER)
	c.draw_string(ConcertUI.font_bold(), Vector2(336, 240), "已完奏曲目（%d）" % (f.get("finished", []) as Array).size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ConcertUI.GOLD)
	var fin_list: Array = f.get("finished", [])
	var fin_txt := "尚未演完任意曲目全部声部" if fin_list.is_empty() else " · ".join(PackedStringArray(fin_list))
	c.draw_multiline_string(ConcertUI.font_regular(), Vector2(336, 268), fin_txt, HORIZONTAL_ALIGNMENT_LEFT, 396, 15, 2, ConcertUI.PAPER)
	c.draw_string(ConcertUI.font_bold(), Vector2(336, 332), "舞台定制（全 6 项）", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ConcertUI.GOLD)
	var outfits := [
		"礼服：%s" % str(f.get("skin_name", "")),
		"背饰：%s" % str(f.get("back_name", "")),
		"台座：%s" % str(f.get("podium_name", "")),
		"特效：%s" % str(f.get("hit_fx_name", "")),
		"皮肤：%s" % str(f.get("theme_name", "")),
		"光环：%s" % str(f.get("aura_name", "")),
	]
	for i in outfits.size():
		var ox := 336 + (i % 2) * 204
		var oy := 360 + (i / 2) * 28
		c.draw_string(ConcertUI.font_regular(), Vector2(ox, oy), outfits[i], HORIZONTAL_ALIGNMENT_LEFT, 196, 15, ConcertUI.ICE)

func _draw_contents() -> void:
	var c := _canvas
	ConcertUI.draw_menu_shade(c, 907.0)
	ConcertUI.draw_header(c, "乐友", int(GameData.get_profile()["coins"]))
	if _cards.is_empty():
		ConcertUI.draw_podium(c, Vector2(424, 439), 164.0, ConcertUI.ICE, 0.17, 0.0)
		c.draw_texture_rect(ConcertUI.get_tex("res://assets/art/friends.webp"), Rect2(291, 194, 266, 266), false)
		ConcertUI.draw_centered(c, Vector2(424, 526), "还没有乐友", ConcertUI.font_bold(), 26, ConcertUI.PAPER)
		ConcertUI.draw_centered(c, Vector2(424, 568), "添加后可以查看对方的演奏记录和舞台风格", ConcertUI.font_regular(), 18, ConcertUI.DETAIL)
	elif _page_count() > 1:
		ConcertUI.draw_centered(c, Vector2(424, 655), "%d / %d" % [_page + 1, _page_count()], ConcertUI.font_score(), 24, ConcertUI.GOLD)
	c.draw_string(ConcertUI.font_bold(), Vector2(875, 143), "邀请乐友", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, ConcertUI.PAPER)
	var me := GameData._build_account_card(GameData.get_profile())
	var my_career := "我的生涯：★%d · 大师%d · FC%d · AP%d" % [int(me.stars), int(me.master_clears), int(me.fc_clears), int(me.ap_clears)]
	c.draw_string(ConcertUI.font_regular(), Vector2(875, 110), my_career, HORIZONTAL_ALIGNMENT_LEFT, 360, 14, ConcertUI.GOLD)
	c.draw_string(ConcertUI.font_regular(), Vector2(875, 181), "可以添加同一台设备上的其他乐手", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ConcertUI.DETAIL)
	ConcertUI.draw_fade(c, Rect2(875, 392, 338, 1), ConcertUI.LINE, Color(ConcertUI.LINE, 0.05))
	c.draw_string(ConcertUI.font_bold(), Vector2(875, 435), "本机乐手", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ConcertUI.PAPER)
	if _available.get_child_count() == 0:
		var hint := "切换乐手时可以新建档案" if GameData.accounts.size() == 1 else "已添加全部本机乐手"
		c.draw_string(ConcertUI.font_regular(), Vector2(875, 484), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ConcertUI.DETAIL)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
		if _folio_modal != null and _folio_modal.visible:
			_close_folio()
			return
		back_requested.emit()

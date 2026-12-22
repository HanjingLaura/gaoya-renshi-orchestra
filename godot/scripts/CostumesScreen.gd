extends Control

signal back_requested()

var _t := 0.0
var _tab := 0
var _conductor := true
var _showcase: Array[Button] = []
var _arrows: Array[Button] = []
var _motif_btn: Button
const OWNED := ["owned_skins", "owned_backs", "owned_podiums", "owned_hit_fx", "owned_themes", "owned_auras"]
const EQUIPPED := ["equipped_skin", "equipped_back", "equipped_podium", "equipped_hit_fx", "equipped_theme", "equipped_aura"]
var _selection: Dictionary
var _previewing := false
var _inst_index := 0
var _canvas: Control
var _backdrop: TextureRect
var _tabs: Array[Button] = []
var _items: Array[Button] = []
var _action: Button
var _notice := ""
var _notice_color := ConcertUI.ICE

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()
	_inst_index = maxi(0, GameData.AVATAR_CHOICES.find(GameData.get_profile()["avatar"]))
	_backdrop = ConcertUI.add_concert_backdrop(self, 293.0, 0.93)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_shop)
	add_child(_canvas)
	ConcertUI.add_back(self, func(): back_requested.emit())
	ConcertUI.add_mute(self)
	for i in 2:
		_showcase.append(ConcertUI.action(self, Rect2(157 + i * 141, 562, 133, 36), ["指挥家穿搭", "乐团试穿"][i], _set_showcase.bind(i == 0), "ghost", 16))
		_arrows.append(ConcertUI.action(self, Rect2(95 + i * 344, 604, 54, 50), ["‹", "›"][i], _cycle_inst.bind(i * 2 - 1), "ghost", 24))
	_motif_btn = ConcertUI.action(self, Rect2(442, 562, 108, 36), "♪ 试听音色", _play_current_motif, "secondary", 14)
	_motif_btn.visible = false
	var labels := ["指挥礼服", "荣耀背饰", "专属台座", "打击特效", "演出皮肤", "舞台光环"]
	for i in labels.size():
		var button := ConcertUI.action(self, Rect2(586 + 218 * (i % 3), 92 + 48 * floori(i / 3.0), 206, 40), labels[i], _switch_tab.bind(i))
		_tabs.append(button)
	_action = ConcertUI.action(self, Rect2(586, 623, 640, 60), "", _equip, "primary", 22)
	_switch_tab(0)

func _set_showcase(conductor: bool) -> void:
	_conductor = conductor
	for i in 2:
		_arrows[i].visible = not conductor
		ConcertUI.style_glass_button(_showcase[i], 16, "primary" if (i == 0) == conductor else "ghost")
	if _motif_btn != null:
		_motif_btn.visible = not conductor

func _play_current_motif() -> void:
	AudioSynth.play_instrument_motif(GameData.AVATAR_CHOICES[_inst_index], 0.34)

func _cycle_inst(step: int) -> void:
	_set_showcase(false)
	_inst_index = posmod(_inst_index + step, GameData.AVATAR_CHOICES.size())
	AudioSynth.play_instrument_motif(GameData.AVATAR_CHOICES[_inst_index], 0.34)

func _owned(id: String) -> bool:
	return id in GameData.get_profile()[OWNED[_tab]]

func _equipped(id: String) -> bool:
	return id == GameData.get_profile()[EQUIPPED[_tab]]

func _switch_tab(tab: int) -> void:
	_tab = tab
	_set_showcase(_conductor or tab == 0)
	for i in _tabs.size():
		ConcertUI.style_glass_button(_tabs[i], 19, "primary" if i == _tab else "ghost")
	_rebuild_items()

func _visible_options() -> Array:
	return [GameData.CONDUCTOR_SKINS, GameData.BACK_ORNAMENTS, GameData.STAGE_PODIUMS, GameData.HIT_FX, GameData.THEMES, GameData.AURAS][_tab]

func _rebuild_items() -> void:
	for old in _items:
		old.hide()
		old.queue_free()
	_items.clear()
	var options := _visible_options()
	var columns := 3 if _tab < 2 else 2
	var width := (640.0 - (columns - 1) * 12.0) / columns
	var gap := 12.0
	var top_y := 190.0
	var height := 148.0
	var current: Dictionary = options[0]
	for i in options.size():
		var item: Dictionary = options[i]
		var button := Button.new()
		button.position = Vector2(586.0 + (width + gap) * (i % columns), top_y + (height + gap) * floorf(float(i) / columns))
		button.size = Vector2(width, height)
		button.flat = true
		button.clip_contents = true
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "pressed", "hover", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.draw.connect(_draw_item.bind(button, item, i))
		button.pressed.connect(_choose.bind(item))
		_items.append(button)
		add_child(button)
		if _equipped(item["id"]):
			current = item
	_select(current, false)

func _choose(item: Dictionary) -> void:
	AudioSynth.play_ui_chime(true)
	_select(item, not _equipped(item["id"]))

func _select(item: Dictionary, preview: bool) -> void:
	if _tab == 0:
		_set_showcase(true)
	_selection = item
	_previewing = preview
	_notice = ""
	_sync_controls()

func _sync_controls() -> void:
	var id: String = _selection["id"]
	_backdrop.texture = ConcertUI.stage_texture(id if _tab == 4 and _previewing else "")
	_action.disabled = false
	var variant := "primary"
	if not _owned(id):
		_action.text = "购买并启用   ·   %d 金币" % int(_selection["price"])
	elif _equipped(id):
		variant = "secondary"
		_action.text = "已启用"
		_action.disabled = true
	else:
		_action.text = "启用"
	ConcertUI.style_glass_button(_action, 22, variant)
	for item in _items:
		item.queue_redraw()

func _equip() -> void:
	var id: String = _selection["id"]
	var result := {}
	match _tab:
		0: result = GameData.buy_or_equip_skin(id)
		1: result = GameData.buy_or_equip_back(id)
		2: result = GameData.buy_or_equip_podium(id)
		3: result = GameData.buy_or_equip_hit_fx(id)
		4: result = GameData.buy_or_equip_theme(id)
		5: result = GameData.buy_or_equip_aura(id)
	_notice = str(result.get("msg", ""))
	if result.get("ok", false):
		_previewing = false
		_notice_color = ConcertUI.ICE
		AudioSynth.play_coin_chime()
	else:
		_notice_color = ConcertUI.ROSE
		AudioSynth.play_ui_chime(false)
	_sync_controls()

func _draw_item(button: Button, item: Dictionary, idx: int) -> void:
	var id: String = item["id"]
	var selected: bool = id == _selection["id"]
	var equipped := _equipped(id)
	var tint: Color = item.get("accent", item.get("color", ConcertUI.GOLD))
	var secondary: Color = item.get("secondary", tint)
	var lit := button.is_hovered() or button.has_focus()
	var rect := Rect2(Vector2.ZERO, button.size)
	var focus_color := tint if selected or lit else ConcertUI.DETAIL
	ConcertUI.draw_glass_panel(button, rect, 7, selected or lit, focus_color, 0.9)
	var center := Vector2(rect.size.x * 0.5, 49.0)
	ConcertUI.draw_smooth_glow(button, center, rect.size.x * 0.52, rect.size.y * 0.50, Color(tint, 0.22 if selected else 0.11))
	var pulse := 0.5 + 0.4 * sin(_t * 2.5)
	if _tab < 2:
		var skin := id if _tab == 0 else str(GameData.get_equipped_skin().id)
		var tex := ConcertUI.skin_tex(skin)
		var h := 77.0 if _tab == 0 else 62.0
		var size := Vector2(tex.get_size().aspect() * h, h)
		var pos := center - Vector2(0, 2 + pulse * 2)
		if _tab == 1:
			ConcertUI.draw_back_ornament(button, id, pos, 106, pulse, _t)
		button.draw_texture_rect(tex, Rect2(pos - size * 0.5, size), false)
	elif _tab == 2:
		ConcertUI.draw_podium(button, center - Vector2(0, 9), 95, tint, pulse, _t, id)
	elif _tab == 3:
		var preview_rect := Rect2(8, 8, button.size.x - 16, 78)
		button.draw_rect(preview_rect, Color("#051029c4"), true)
		var ring_pos := Vector2(center.x, 68.0)
		button.draw_set_transform(ring_pos, 0.0, Vector2(1.0, 0.34))
		button.draw_circle(Vector2.ZERO, 34.0, Color("#0d1f49e8"), true, -1.0, true)
		button.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 28, Color(tint, 0.85), 2.2, true)
		button.draw_set_transform_matrix(Transform2D.IDENTITY)
		var phase := 0.16 + fposmod(_t * 0.55 + float(idx) * 0.14, 0.50)
		button.draw_set_transform(ring_pos, 0.0, Vector2(0.36, 0.34))
		ConcertUI.draw_hit_fx_burst(button, Vector2.ZERO, id, tint, secondary, phase, 0.92)
		button.draw_set_transform_matrix(Transform2D.IDENTITY)
	elif _tab == 4:
		_draw_theme(button, center, item)
	else:
		var preview_inst: String = GameData.AVATAR_CHOICES[_inst_index]
		ConcertUI.draw_stage_spotlight(button, center, 56, 48, 0.42, tint)
		ConcertUI.draw_stage_aura(button, center - Vector2(0, 4), 40.0, id, 0.45 + 0.35 * sin(_t * 2.5))
		var tex := ConcertUI.penguin_tex(preview_inst)
		if tex != null:
			var asp := tex.get_size().aspect()
			var dh := 72.0
			var dw := dh * asp
			if dw > 86.0:
				var sc := 86.0 / dw
				dw *= sc
				dh *= sc
			button.draw_texture_rect(tex, Rect2(center.x - dw * 0.5, 86.0 - dh, dw, dh), false)
	ConcertUI.draw_centered(button, Vector2(center.x, 105), item["name"], ConcertUI.font_bold(), 19, ConcertUI.PAPER)
	if equipped or _owned(id):
		var label := "已启用" if equipped else "已拥有"
		ConcertUI.draw_centered(button, Vector2(center.x, 130), label, ConcertUI.font_bold(), 15, ConcertUI.ICE if equipped else ConcertUI.DETAIL)
	else:
		ConcertUI.draw_coin_medallion(button, Vector2(center.x - 16, 130), 8.7)
		ConcertUI.draw_centered(button, Vector2(center.x + 9, 130), str(item["price"]), ConcertUI.font_score(), 19, ConcertUI.GOLD)

func _draw_theme(button: Button, center: Vector2, item: Dictionary) -> void:
	var tint: Color = item["accent"]
	var texture := ConcertUI.stage_texture(item["id"])
	var image_rect := Rect2(7, 6, button.size.x - 14, 82)
	var region := Rect2(Vector2(0, 0.26), Vector2(1.0, 0.474))
	button.draw_texture_rect_region(texture, image_rect, Rect2(region.position * texture.get_size(), region.size * texture.get_size()))
	ConcertUI.draw_fade(button, image_rect, Color("#01062400"), Color("#0106249a"), false)
	var left := Color("#55deff")
	var right := Color("#ff70be")
	if item["id"] != "theme_classic":
		left = left.lerp(item["secondary"], 0.58)
		right = right.lerp(item["hold"], 0.54)
	var highway := PackedVector2Array([center + Vector2(-42, -34), center + Vector2(42, -34), center + Vector2(104, 30), center + Vector2(-104, 30)])
	button.draw_colored_polygon(highway, Color("#05112ced"))
	for i in 5:
		button.draw_line(center + Vector2((i - 2) * 21, -34), center + Vector2((i - 2) * 52, 30), Color(tint, 0.82 if i == 0 or i == 4 else 0.36), 1.2, true)
	button.draw_line(center + Vector2(-104, 30), center + Vector2(104, 30), tint, 2.0, true)
	for lane in 4:
		var depth := 0.16 + 0.68 * fposmod(_t * 0.36 + lane * 0.61, 1.0)
		var width := lerpf(21.0, 52.0, depth)
		var pos := center + Vector2((lane - 1.5) * width, lerpf(-30.0, 28.0, depth))
		var tone := left if lane < 2 else right
		var ns := lerpf(0.55, 1.0, depth)
		ConcertUI.draw_smooth_glow(button, pos, width * 0.72, 11 * ns, Color(tone, 0.65))
		button.draw_line(pos + Vector2(6 * ns, 0), pos + Vector2(6 * ns, -18 * ns), tone.lerp(Color.WHITE, 0.5), 2.0 * ns, true)
		button.draw_set_transform(pos, -0.32, Vector2(1.0, 0.72))
		button.draw_circle(Vector2.ZERO, 6.2 * ns, Color("07102e") if lane == 2 else tone, true, -1.0, true)
		button.draw_arc(Vector2.ZERO, 6.2 * ns, 0.0, TAU, 16, Color.WHITE, 1.4 * ns, true)
		button.draw_set_transform_matrix(Transform2D.IDENTITY)
		if lane == 1:
			button.draw_polyline(PackedVector2Array([pos + Vector2(6 * ns, -18 * ns), pos + Vector2(13 * ns, -13 * ns), pos + Vector2(12 * ns, -7 * ns)]), Color.WHITE, 1.8 * ns, true)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			var vp := get_viewport()
			if vp:
				vp.set_input_as_handled()
			back_requested.emit()
			return
		KEY_LEFT: _cycle_inst(-1)
		KEY_RIGHT: _cycle_inst(1)
		_: return
	var vp2 := get_viewport()
	if vp2:
		vp2.set_input_as_handled()

func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	_canvas.queue_redraw()
	for item in _items:
		item.queue_redraw()

func _draw_shop() -> void:
	var c := _canvas
	var profile := GameData.get_profile()
	var skin: String = _selection.id if _tab == 0 else profile.equipped_skin
	var back: String = _selection.id if _tab == 1 else profile.equipped_back
	var podium: String = _selection.id if _tab == 2 else profile.equipped_podium
	var fx_data := _selection if _tab == 3 else GameData.get_equipped_hit_fx()
	var theme_data := _selection if _tab == 4 else GameData.get_equipped_theme()
	var aura: String = _selection.id if _tab == 5 else profile.equipped_aura
	var tint: Color = theme_data["accent"]
	ConcertUI.draw_menu_shade(c, 666.0)
	ConcertUI.draw_header(c, "高雅装扮工坊", int(profile["coins"]))
	var inst: String = GameData.AVATAR_CHOICES[_inst_index]
	var pulse := 0.45 + 0.40 * sin(_t * 2.5)
	var feet := Vector2(294, 483)
	if _conductor:
		ConcertUI.draw_conductor(c, skin, aura, back, podium, feet, 314, 176, tint, pulse, _t)
	else:
		ConcertUI.draw_soloist(c, inst, aura, feet, 314, 176, tint, pulse, _t, Color.WHITE, back, podium)
	if _tab == 3:
		# Live animated receptor & hit-FX showcase right over the podium foreground.
		var fx_pos := Vector2(294, 516)
		var fx_col: Color = fx_data["color"]
		var fx_sec: Color = fx_data.get("secondary", fx_col)
		var phase := fposmod(_t / 0.85, 1.0)
		c.draw_set_transform(fx_pos, 0.0, Vector2(1.0, 0.34))
		c.draw_circle(Vector2.ZERO, 88.0, Color("#0a1638d8"), true, -1.0, true)
		c.draw_arc(Vector2.ZERO, 88.0, 0.0, TAU, 40, fx_col, 3.0, true)
		c.draw_arc(Vector2.ZERO, 76.0, 0.0, TAU, 36, Color(Color.WHITE, 0.72), 1.4, true)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		ConcertUI.draw_hit_fx_burst(c, fx_pos, str(fx_data["id"]), fx_col, fx_sec, phase, 1.0)
	var label := "%s   %d / %d" % [GameData.INSTRUMENT_NAMES[inst], _inst_index + 1, GameData.AVATAR_CHOICES.size()]
	if _conductor:
		label = str(_selection.name if _tab == 0 else GameData.get_equipped_skin().name)
	ConcertUI.draw_centered(c, Vector2(294, 628), label, ConcertUI.font_bold(), 20, ConcertUI.PAPER, 1.0)
	if _previewing:
		ConcertUI.draw_centered(c, Vector2(294, 109), "预览中", ConcertUI.font_bold(), 18, ConcertUI.GOLD, 2.0)
	ConcertUI.draw_fade(c, Rect2(586, 508, 640, 1), Color(tint, 0.88), Color(tint, 0.07))
	c.draw_string(ConcertUI.font_bold(), Vector2(586, 543), _selection["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, ConcertUI.PAPER)
	c.draw_string(ConcertUI.font_regular(), Vector2(586, 574), _selection["desc"], HORIZONTAL_ALIGNMENT_LEFT, 635, 17, ConcertUI.DETAIL)
	c.draw_string(ConcertUI.font_bold(), Vector2(586, 604), _notice, HORIZONTAL_ALIGNMENT_LEFT, 635, 17, _notice_color)

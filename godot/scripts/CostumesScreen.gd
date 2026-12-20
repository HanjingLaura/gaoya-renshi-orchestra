extends Control

signal back_requested()

var _t := 0.0
var _tab := 0
var _slot_idx := 0
var _selection: Dictionary
var _trying_on := false
var _inst_index := 0
var _canvas: Control
var _backdrop: TextureRect
var _tabs: Array[Button] = []
var _slot_tabs: Array[Button] = []
var _items: Array[Button] = []
var _action: Button
var _unequip_all: Button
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
	ConcertUI.action(self, Rect2(95, 604, 54, 50), "‹", _cycle_inst.bind(-1), "ghost", 24)
	ConcertUI.action(self, Rect2(439, 604, 54, 50), "›", _cycle_inst.bind(1), "ghost", 24)
	var labels := ["配饰", "演出皮肤", "舞台光环"]
	for i in labels.size():
		var button := ConcertUI.action(self, Rect2(586 + 218 * i, 107, 204, 48), labels[i], _switch_tab.bind(i))
		_tabs.append(button)
	_action = ConcertUI.action(self, Rect2(586, 623, 640, 60), "", _equip, "primary", 22)
	_unequip_all = ConcertUI.action(self, Rect2(1070, 514, 156, 38), "恢复经典", _clear_all, "ghost", 16)
	for si in GameData.COSTUME_SLOTS.size():
		var slot_def: Dictionary = GameData.COSTUME_SLOTS[si]
		var sbtn := ConcertUI.action(self, Rect2(586 + 163 * si, 165, 151, 34), str(slot_def["label"]), _switch_slot.bind(si), "ghost", 15)
		_slot_tabs.append(sbtn)
	_switch_tab(0)

func _switch_slot(slot_i: int) -> void:
	_slot_idx = clampi(slot_i, 0, GameData.COSTUME_SLOTS.size() - 1)
	if _tab == 0:
		_rebuild_items()

func _clear_all() -> void:
	GameData.unequip_all_costumes()
	_trying_on = false
	_notice = "已恢复经典高雅装扮"
	_notice_color = ConcertUI.ICE
	AudioSynth.play_ui_chime(false)
	_sync_controls()

func _cycle_inst(step: int) -> void:
	_inst_index = posmod(_inst_index + step, GameData.AVATAR_CHOICES.size())
	AudioSynth.play_note(GameData.AVATAR_CHOICES[_inst_index], 72, 0.30, 0.31)

func _owned(id: String) -> bool:
	var property: String = ["owned_costumes", "owned_themes", "owned_auras"][_tab]
	return id in GameData.get_profile()[property]

func _equipped(id: String) -> bool:
	var profile := GameData.get_profile()
	match _tab:
		0: return id in profile["equipped_costumes"]
		1: return id == profile["equipped_theme"]
		_: return id == profile["equipped_aura"]

func _switch_tab(tab: int) -> void:
	_tab = tab
	for i in _tabs.size():
		ConcertUI.style_glass_button(_tabs[i], 19, "primary" if i == _tab else "ghost")
	for i in _slot_tabs.size():
		_slot_tabs[i].visible = (_tab == 0)
	_rebuild_items()

func _visible_options() -> Array:
	if _tab == 0:
		var slot_id := str(GameData.COSTUME_SLOTS[_slot_idx]["id"])
		var filtered := []
		for item in GameData.COSTUMES:
			if str(item["slot"]) == slot_id:
				filtered.append(item)
		return filtered
	return [GameData.THEMES, GameData.AURAS][_tab - 1]

func _rebuild_items() -> void:
	for old in _items:
		old.hide()
		old.queue_free()
	_items.clear()
	for i in _slot_tabs.size():
		_slot_tabs[i].visible = (_tab == 0)
		ConcertUI.style_glass_button(_slot_tabs[i], 15, "secondary" if i == _slot_idx else "ghost")
	var options := _visible_options()
	var columns := 2 if _tab != 2 else 3
	var width := 314.0 if columns == 2 else 204.0
	var gap := 12.0 if columns == 2 else 14.0
	var top_y := 210.0 if _tab == 0 else 181.0
	var height := 296.0 if _tab == 2 else (136.0 if _tab == 0 else 142.0)
	var current: Dictionary = options[0]
	for i in options.size():
		var item: Dictionary = options[i]
		var button := Button.new()
		button.position = Vector2(586.0 + (width + gap) * (i % columns), top_y + (height + 12.0) * floorf(float(i) / columns))
		button.size = Vector2(width, height)
		button.flat = true
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "pressed", "hover", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.draw.connect(_draw_item.bind(button, item))
		button.pressed.connect(_choose.bind(item))
		_items.append(button)
		add_child(button)
		if _equipped(item["id"]):
			current = item
	_select(current, false)

func select_costume_by_id(cid: String) -> void:
	for item in GameData.COSTUMES:
		if item["id"] == cid:
			for si in GameData.COSTUME_SLOTS.size():
				if GameData.COSTUME_SLOTS[si]["id"] == item["slot"]:
					_slot_idx = si
					break
			_tab = 0
			for i in _tabs.size():
				ConcertUI.style_glass_button(_tabs[i], 19, "primary" if i == 0 else "ghost")
			_rebuild_items()
			_select(item, not _equipped(cid))
			return

func _choose(item: Dictionary) -> void:
	AudioSynth.play_ui_chime(true)
	_select(item, not _equipped(item["id"]))

func _select(item: Dictionary, preview: bool) -> void:
	_selection = item
	_trying_on = preview
	_notice = ""
	_sync_controls()

func _sync_controls() -> void:
	var id: String = _selection["id"]
	_backdrop.texture = ConcertUI.stage_texture(id if _tab == 1 and _trying_on else "")
	_action.disabled = false
	var variant := "primary"
	if not _owned(id):
		_action.text = "购买并%s   ·   %d 金币" % ["穿戴" if _tab == 0 else "启用", int(_selection["price"])]
	elif _equipped(id):
		variant = "secondary"
		if _tab == 0:
			var is_def := bool(_selection.get("is_default", false))
			if is_def:
				_action.text = "默认穿戴中"
				_action.disabled = true
			elif str(_selection.get("slot", "")) == "back":
				_action.text = "卸下背饰"
			else:
				_action.text = "切回经典默认"
		else:
			_action.text = "已启用"
			_action.disabled = true
	else:
		_action.text = "穿戴装扮" if _tab == 0 else "启用"
	ConcertUI.style_glass_button(_action, 22, variant)
	var eq_list: Array = GameData.get_profile().get("equipped_costumes", [])
	_unequip_all.visible = (_tab == 0 and not GameData.is_default_costumes(eq_list))
	for item in _items:
		item.queue_redraw()

func _equip() -> void:
	var id: String = _selection["id"]
	var result := {}
	match _tab:
		0: result = GameData.buy_or_toggle_costume(id)
		1: result = GameData.buy_or_equip_theme(id)
		2: result = GameData.buy_or_equip_aura(id)
	_notice = str(result.get("msg", ""))
	if result.get("ok", false):
		_trying_on = false
		_notice_color = ConcertUI.ICE
		AudioSynth.play_coin_chime()
	else:
		_notice_color = ConcertUI.ROSE
		AudioSynth.play_ui_chime(false)
	_sync_controls()

func _draw_item(button: Button, item: Dictionary) -> void:
	var id: String = item["id"]
	var selected: bool = id == _selection["id"]
	var equipped := _equipped(id)
	var tint: Color = item.get("accent", item.get("color", ConcertUI.GOLD))
	var lit := button.is_hovered() or button.has_focus()
	var rect := Rect2(Vector2.ZERO, button.size)
	var focus_color := tint if selected or lit else ConcertUI.DETAIL
	ConcertUI.draw_glass_panel(button, rect, 7, selected or lit, focus_color, 0.9)
	var center := Vector2(rect.size.x * 0.5, 46.0 if _tab != 2 else 119.0)
	ConcertUI.draw_smooth_glow(button, center, rect.size.x * 0.57, rect.size.y * 0.54, Color(tint, 0.21 if selected else 0.11))
	if _tab == 0:
		var icon := ConcertUI.costume_icon_tex(id)
		if icon != null:
			var side := 74.0 if lit else 68.0
			button.draw_texture_rect(icon, Rect2(center - Vector2(side * 0.5, side * 0.52), Vector2(side, side)), false)
	elif _tab == 1:
		_draw_skin(button, center, item)
	else:
		var preview_inst: String = GameData.AVATAR_CHOICES[_inst_index]
		var eq_arr: Array = GameData.get_profile().get("equipped_costumes", GameData.DEFAULT_COSTUMES)
		ConcertUI.draw_stage_spotlight(button, center, 80, 95, 0.46, tint)
		ConcertUI.draw_dressed_penguin(button, Rect2(center - Vector2(82, 84), Vector2(164, 164)), preview_inst, eq_arr, Color.WHITE, id, 0.45)
	var ty := 98 if _tab == 0 else (100 if _tab == 1 else 216)
	var sy := 121 if _tab == 0 else (125 if _tab == 1 else 252)
	ConcertUI.draw_centered(button, Vector2(center.x, ty), item["name"], ConcertUI.font_bold(), 18, ConcertUI.PAPER)
	if equipped or _owned(id):
		var label := ("已穿戴" if _tab == 0 else "已启用") if equipped else "已拥有"
		ConcertUI.draw_centered(button, Vector2(center.x, sy), label, ConcertUI.font_bold(), 15, ConcertUI.ICE if equipped else ConcertUI.DETAIL)
	else:
		ConcertUI.draw_coin_medallion(button, Vector2(center.x - 16, sy), 8.7)
		ConcertUI.draw_centered(button, Vector2(center.x + 9, sy), str(item["price"]), ConcertUI.font_score(), 19, ConcertUI.GOLD)

func _draw_skin(button: Button, center: Vector2, item: Dictionary) -> void:
	var tint: Color = item["accent"]
	var texture := ConcertUI.stage_texture(item["id"])
	var image_rect := Rect2(7, 6, button.size.x - 14, 80)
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
		var depth: float = [0.78, 0.40, 0.24, 0.64][lane]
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

func _draw_shop() -> void:
	var c := _canvas
	var profile := GameData.get_profile()
	var equipped: Array = profile["equipped_costumes"]
	var aura: String = profile["equipped_aura"]
	var theme_data := GameData.get_equipped_theme()
	if _trying_on:
		match _tab:
			0:
				var eq_copy := equipped.duplicate()
				var target_slot := str(_selection.get("slot", ""))
				for cd in GameData.COSTUMES:
					if str(cd["slot"]) == target_slot and cd["id"] in eq_copy:
						eq_copy.erase(cd["id"])
				eq_copy.append(_selection["id"])
				equipped = eq_copy
			1: theme_data = _selection
			2: aura = _selection["id"]
	var tint: Color = theme_data["accent"]
	ConcertUI.draw_menu_shade(c, 666.0)
	ConcertUI.draw_header(c, "装扮", int(profile["coins"]))
	var inst: String = GameData.AVATAR_CHOICES[_inst_index]
	ConcertUI.draw_soloist(c, inst, equipped, aura, Vector2(294, 522), 383, 183, tint, 0.45 + 0.40 * sin(_t * 2.5), _t)
	var label := "%s   %d / %d" % [GameData.INSTRUMENT_NAMES[inst], _inst_index + 1, GameData.AVATAR_CHOICES.size()]
	ConcertUI.draw_centered(c, Vector2(294, 628), label, ConcertUI.font_bold(), 20, ConcertUI.PAPER, 1.0)
	if _trying_on:
		ConcertUI.draw_centered(c, Vector2(294, 109), "试穿中" if _tab == 0 else "预览中", ConcertUI.font_bold(), 18, ConcertUI.GOLD, 2.0)
	ConcertUI.draw_fade(c, Rect2(586, 501, 640, 1), Color(tint, 0.88), Color(tint, 0.07))
	c.draw_string(ConcertUI.font_bold(), Vector2(586, 539), _selection["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, ConcertUI.PAPER)
	c.draw_string(ConcertUI.font_regular(), Vector2(586, 570), _selection["desc"], HORIZONTAL_ALIGNMENT_LEFT, 635, 17, ConcertUI.DETAIL)
	c.draw_string(ConcertUI.font_bold(), Vector2(586, 602), _notice, HORIZONTAL_ALIGNMENT_LEFT, 635, 17, _notice_color)

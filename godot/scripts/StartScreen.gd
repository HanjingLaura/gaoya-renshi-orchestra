extends Control

signal open_levels()
signal quick_play_requested()
signal open_tasks()
signal open_costumes()
signal open_friends()
signal open_login()
signal open_tour()
signal open_studio()

const CENTER_X := 988.0
const TITLE_RECT := Rect2(719, 117, 538, 178)
const GLOW_POINTS := [
	Vector2(764, 26), Vector2(438, 154), Vector2(287, 204), Vector2(395, 73),
	Vector2(145, 155), Vector2(717, 556), Vector2(99, 643), Vector2(476, 636),
]

var _t := 0.0
var _pulse := 0.0
var _canvas: Control
var _play_button: Button
var _current_song: Button
var _programme: Dictionary
var _stars: Dictionary
var _claimable := false
var _menu: Array[Button] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_stars = GameData.get_total_stars()
	_programme = GameData.get_level(GameData.selected_level_index)
	for task in GameData.TASK_DEFS:
		if not GameData.is_task_claimed(task["id"]) and GameData.get_task_progress(task) >= int(task["target"]):
			_claimable = true
			break
	var bg := TextureRect.new()
	bg.texture = ConcertUI.get_tex("res://assets/art/lobby.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_atmosphere)
	add_child(_canvas)

	var profile := _hotspot(Rect2(28, 20, 229, 64), open_login)
	profile.tooltip_text = "切换乐手"
	profile.draw.connect(_draw_player.bind(profile))
	ConcertUI.add_mute(self, Vector2(1202, 21))
	_play_button = _hotspot(Rect2(CENTER_X - 214, 325, 428, 110), quick_play_requested)
	_play_button.draw.connect(_draw_play)
	_current_song = _hotspot(Rect2(CENTER_X - 153, 452, 306, 50), open_levels)
	_current_song.tooltip_text = "更换曲目"
	_current_song.draw.connect(_draw_current_song)
	var links := [
		["levels", "曲库", open_levels], ["costumes", "装扮", open_costumes],
		["tasks", "任务", open_tasks], ["friends", "乐友", open_friends],
	]
	for i in links.size():
		var item: Array = links[i]
		var button := _hotspot(Rect2(CENTER_X + (i - 1.5) * 118 - 55, 530, 110, 134), item[2])
		var texture := ConcertUI.get_tex("res://assets/art/%s.webp" % item[0])
		button.draw.connect(_draw_icon.bind(button, texture, item[1], i))
		_menu.append(button)
	var tour_btn := _hotspot(Rect2(28, 636, 152, 52), open_tour)
	tour_btn.tooltip_text = "音乐会巡演连演 (T)"
	tour_btn.draw.connect(_draw_side_pill.bind(tour_btn, "巡演连演", "T", ConcertUI.GOLD))
	var studio_btn := _hotspot(Rect2(192, 636, 152, 52), open_studio)
	studio_btn.tooltip_text = "自由弹奏琴房 (J)"
	studio_btn.draw.connect(_draw_side_pill.bind(studio_btn, "自由琴房", "J", ConcertUI.ICE))
	var cleared := GameData.get_cleared_parts(_programme["id"])
	var instruments := cleared if not cleared.is_empty() else [GameData.selected_instrument]
	AudioSynth.start_ensemble_preview(_programme["id"], _programme["bpm"], instruments, 0.29)

func _hotspot(area: Rect2, destination: Signal) -> Button:
	var btn := Button.new()
	btn.position = area.position
	btn.size = area.size
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for key in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	btn.pressed.connect(_go.bind(destination))
	add_child(btn)
	return btn

func _go(destination: Signal) -> void:
	AudioSynth.stop_ensemble_preview()
	if destination != quick_play_requested:
		AudioSynth.play_ui_chime(true)
	destination.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var vp := get_viewport()
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if vp:
					vp.set_input_as_handled()
				_go(quick_play_requested)
			KEY_L:
				if vp:
					vp.set_input_as_handled()
				_go(open_levels)
			KEY_T:
				if vp:
					vp.set_input_as_handled()
				_go(open_tour)
			KEY_J:
				if vp:
					vp.set_input_as_handled()
				_go(open_studio)
			_:
				return

func _process(delta: float) -> void:
	_t += minf(0.05, delta)
	_pulse = AudioSynth.get_beat_pulse()
	_canvas.queue_redraw()
	_play_button.queue_redraw()
	_current_song.queue_redraw()
	for item in _menu:
		item.queue_redraw()

func _draw_atmosphere() -> void:
	var c := _canvas
	var prof := GameData.get_profile()
	ConcertUI.draw_fade(c, Rect2(0, 0, 1280, 125), Color("#01051f66"), Color("#01051f00"), false)
	ConcertUI.draw_fade(c, Rect2(0, 520, 1280, 200), Color("#04092a00"), Color("#04092a3d"), false)
	for i in GLOW_POINTS.size():
		var center: Vector2 = GLOW_POINTS[i]
		var shimmer := pow(0.5 + 0.5 * sin(_t * 1.7 + i * 1.9), 3.0)
		var amount := shimmer * 0.62 + _pulse * (0.65 if i == 0 else 0.30)
		var radius := (34.0 if i == 0 else 15.0) + 12.0 * amount
		ConcertUI.draw_smooth_glow(c, center, radius, radius, Color(ConcertUI.GOLD, 0.46 * amount))
		ConcertUI.draw_twinkle(c, center, radius * 0.46 * amount + 1.0, Color(ConcertUI.PAPER, amount))
	# Tiny illuminated dust motes over the orchestra, leaving the menu quiet.
	for i in 27:
		var age := fposmod(_t * (0.11 + (i % 5) * 0.01) + i * 0.241, 1.0)
		var point := Vector2(fposmod(77.0 + i * 413.0, 738) + sin(4 * age + i) * 24, 736.0 - age * 580.0)
		var alpha := sin(PI * age) * 0.69
		c.draw_circle(point, 0.8 + (i % 4) * 0.4, Color(ConcertUI.GOLD, alpha), true, -1, true)

	ConcertUI.draw_star(c, Vector2(927, 43), 12.5, true)
	ConcertUI.draw_centered(c, Vector2(986, 43), "%d / %d" % [_stars["earned"], _stars["max"]], ConcertUI.font_score(), 23, ConcertUI.PAPER, 0.8)
	c.draw_line(Vector2(1055, 33), Vector2(1055, 53), ConcertUI.LINE, 1.2)
	ConcertUI.draw_coin_pill(c, Rect2(1073, 23, 114, 40), int(prof["coins"]))
	c.draw_texture_rect(ConcertUI.get_tex("res://assets/art/title.webp"), TITLE_RECT, false)
	var sparkle := pow(maxf(0.0, sin(_t * 1.4)), 6)
	ConcertUI.draw_twinkle(c, Vector2(1229, 134), 9.0 + 8.0 * sparkle, Color(Color.WHITE, sparkle))
	ConcertUI.draw_twinkle(c, Vector2(751, 161), 14.0 - 10.0 * sparkle, Color(ConcertUI.PAPER, 0.9 - sparkle * 0.7))

func _draw_player(button: Button) -> void:
	var prof := GameData.get_profile()
	var hover := button.is_hovered() or button.has_focus()
	var accent := ConcertUI.GOLD if hover else Color("#ebd098")
	var box := ConcertUI.make_glass_stylebox(Color("#0a1a3be8"), Color(accent, 0.92 if hover else 0.42), 11, 1, 0)
	button.draw_style_box(box, Rect2(0, 0, 228, 64))
	var ctr := Vector2(32, 32)
	button.draw_circle(ctr, 25.0, Color("#28477f"), true, -1, true)
	var av_tex := ConcertUI.skin_tex(prof["equipped_skin"])
	if av_tex != null:
		var asp := av_tex.get_size().aspect()
		var max_side := 44.0
		var av_w := max_side if asp >= 1.0 else max_side * asp
		var av_h := max_side / asp if asp >= 1.0 else max_side
		button.draw_texture_rect(av_tex, Rect2(ctr.x - av_w * 0.5, ctr.y - av_h * 0.5 + 1.0, av_w, av_h), false)
	button.draw_arc(ctr, 25.0, 0, TAU, 64, accent, 1.6, true)
	var nick := str(prof["nickname"])
	if nick.length() > 6:
		nick = nick.left(5) + "…"
	button.draw_string(ConcertUI.font_bold(), Vector2(68, 29), nick, HORIZONTAL_ALIGNMENT_LEFT, 134, 20, ConcertUI.PAPER)
	button.draw_string(ConcertUI.font_regular(), Vector2(69, 50), "切换乐手", HORIZONTAL_ALIGNMENT_LEFT, 134, 14, ConcertUI.DETAIL)
	button.draw_polyline(PackedVector2Array([Vector2(201, 30), Vector2(206, 35), Vector2(211, 30)]), accent, 2.0, true)

func _draw_play() -> void:
	var c := _play_button
	var hovered := c.is_hovered() or c.has_focus()
	var offset := 2.5 if c.button_pressed else (-2.0 if hovered else 0.0)
	var center := c.size * 0.5 + Vector2(0, offset)
	var intensity := 0.26 + _pulse * 0.19 + (0.25 if hovered else 0.0)
	ConcertUI.draw_smooth_glow(c, center, 310, 118, Color("#f7a535", intensity))
	var texture := ConcertUI.get_tex("res://assets/art/play.webp")
	var width := 439.0 if hovered else 428.0
	var size := Vector2(width, width / texture.get_size().aspect())
	c.draw_texture_rect(texture, Rect2(center - size * 0.5, size), false)
	ConcertUI.draw_centered(c, center + Vector2(0.0, 2.5), "开始演奏", ConcertUI.font_bold(), 35, Color("#fff0a1"), 6)
	ConcertUI.draw_centered(c, center + Vector2(0.0, 1.0), "开始演奏", ConcertUI.font_bold(), 35, Color("#451e18"), 6)
	var glint := fposmod(_t * 0.27, 1.0)
	var strength := sin(PI * glint)
	ConcertUI.draw_twinkle(c, center + Vector2(-143.0 + glint * 286.0, -37.0), 15.0 * strength + 0.01, Color(Color.WHITE, strength))

func _draw_current_song() -> void:
	var c := _current_song
	var center := c.size * 0.5
	var hover := c.is_hovered() or c.has_focus()
	var title := "%s  ·  %s" % [_programme["name"], GameData.INSTRUMENT_NAMES[GameData.selected_instrument]]
	if GameData.selected_play_mode == "master":
		title += "  [大师]"
	elif GameData.selected_play_mode == "practice":
		title += "  [排练]"
	var font := ConcertUI.font_bold()
	var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var col := ConcertUI.GOLD if hover else ConcertUI.PAPER
	ConcertUI.draw_centered(c, center, title, font, 19, col)
	for i in 4:
		var x := center.x - w * 0.5 - 36.0 + 5.0 * i
		var h := (4.0 + 2.0 * sin(_t * 7.0 + i * 2.0) + 4.0 * _pulse)
		c.draw_line(Vector2(x, center.y - h), Vector2(x, center.y + h), ConcertUI.ICE, 2.5, true)
	var arrow := center + Vector2(w * 0.5 + (23 if hover else 19), 0)
	var points := PackedVector2Array([arrow - Vector2(4, 6), arrow + Vector2(2, 0), arrow + Vector2(-4, 6)])
	c.draw_polyline(points, col, 2.1, true)

func _draw_icon(button: Button, texture: Texture2D, caption: String, idx: int) -> void:
	var hovered := button.has_focus() or button.is_hovered()
	var center := Vector2(55, 53)
	center.y += -6.0 if hovered else sin(_t * 2.0 + idx * 1.2) * 1.8
	if button.button_pressed:
		center.y += 4.0
	var size := Vector2.ONE * (96.0 if hovered else 86.0)
	ConcertUI.draw_smooth_glow(button, center, 78, 76, Color("#73bfff", 0.55 if hovered else 0.20))
	button.draw_texture_rect(texture, Rect2(center - size * 0.5, size), false)
	var label_at := Vector2(55, 113)
	ConcertUI.draw_centered(button, label_at + Vector2(1, 2), caption, ConcertUI.font_bold(), 21, Color("#04072c"), 1.6)
	ConcertUI.draw_centered(button, label_at, caption, ConcertUI.font_bold(), 21, ConcertUI.GOLD if hovered else ConcertUI.PAPER, 1.6)
	if idx == 2 and _claimable:
		var dot := center + Vector2(29, -31)
		button.draw_circle(dot, 7.3, Color("#fff1c3"), true, -1, true)
		button.draw_circle(dot, 6.0, Color("#ff315f"), true, -1, true)

func _draw_side_pill(button: Button, caption: String, hotkey: String, accent: Color) -> void:
	var hover := button.is_hovered() or button.has_focus()
	var bg := Color("#122a54f2") if hover else Color("#081736e6")
	button.draw_style_box(ConcertUI.make_glass_stylebox(bg, Color(accent, 0.95 if hover else 0.56), 12, 1, 0), Rect2(Vector2.ZERO, button.size))
	ConcertUI.draw_twinkle(button, Vector2(24, 26), 8.0 if hover else 6.0, accent)
	button.draw_string(ConcertUI.font_bold(), Vector2(40, 33), caption, HORIZONTAL_ALIGNMENT_LEFT, 90, 17, accent if hover else ConcertUI.PAPER)
	ConcertUI.draw_centered(button, Vector2(132, 26), hotkey, ConcertUI.font_score(), 14, Color(accent, 0.8))

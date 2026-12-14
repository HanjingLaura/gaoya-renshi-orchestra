extends Control

# Start Screen matching start-fixed.jpg + FINAL.md:
# - 「高雅人士乐团」 title in warm cream-gold printed concert-program lettering over the organ pipes
# - Full orchestra of penguins, each actively holding & playing its own instrument (zero idle penguins, zero loose props!)
# - Player's chosen penguin ALWAYS appears on stage wearing the player's equipped costumes!
# - Stage-integrated entrances (NO button rows, NO loose costume items, NO bottom hint line, NO corner HUD boxes!):
#     * Front-center wooden music stand: 开演 -> Levels (节目单)
#     * Front-left open score on wooden stand: 排练单 -> Tasks
#     * Left auditorium wing hanging door plaque: 休息室 · 乐手墙 -> Friends backstage lounge
#     * Right auditorium wing hanging door plaque: 行头 · 试衣间 -> Costumes atelier
#     * Clicking player's own dressed soloist penguin (or Esc) -> Switch account / Login

signal open_levels()
signal open_tasks()
signal open_costumes()
signal open_friends()
signal open_login()

var _t: float = 0.0
var _hover_id: String = ""
var _canvas: Control
var _player_penguin_rect := Rect2()

var _hotspots := {
	"play_stand": Rect2(548, 508, 184, 174),
	"tasks_stand": Rect2(226, 486, 152, 166),
	"lounge_sign": Rect2(26, 206, 118, 134),
	"costume_sign": Rect2(1136, 206, 118, 134),
}

# Full orchestra formation (back to front for natural depth sorting, balanced concert semicircle)
const ORCHESTRA := [
	{"inst": "clarinet",    "x": 276.0, "feet_y": 494.0, "h": 244.0, "phase": 0.4},
	{"inst": "oboe",        "x": 406.0, "feet_y": 456.0, "h": 236.0, "phase": 1.1},
	{"inst": "drum_kit",    "x": 640.0, "feet_y": 496.0, "h": 274.0, "phase": 0.0},
	{"inst": "trombone",    "x": 866.0, "feet_y": 462.0, "h": 242.0, "phase": 2.0},
	{"inst": "french_horn", "x": 1038.0, "feet_y": 574.0, "h": 274.0, "phase": 2.7},
	{"inst": "flute",       "x": 162.0, "feet_y": 584.0, "h": 276.0, "phase": 1.7},
	{"inst": "violin",      "x": 468.0, "feet_y": 612.0, "h": 284.0, "phase": 0.8},
	{"inst": "cello",       "x": 814.0, "feet_y": 612.0, "h": 288.0, "phase": 2.3},
]

var _floating_notes := [
	{"x": 498.0, "y": 212.0, "kind": "eighth", "phase": 0.2, "s": 0.24},
	{"x": 742.0, "y": 228.0, "kind": "quarter", "phase": 1.4, "s": 0.22},
	{"x": 796.0, "y": 176.0, "kind": "eighth", "phase": 2.6, "s": 0.26},
]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var bg := TextureRect.new()
	bg.texture = ConcertUI.get_tex("res://assets/bg/hall_stage.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_draw)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

	# Play warm FluidR3_GM ensemble ambiance on Start screen (prefer highest completed piece, else Twinkle)
	var chosen_lvl := GameData.LEVELS[0]
	for i in range(GameData.LEVELS.size() - 1, -1, -1):
		if GameData.is_piece_completed(GameData.LEVELS[i]["id"]):
			chosen_lvl = GameData.LEVELS[i]
			break
	AudioSynth.start_ensemble_preview(chosen_lvl["id"], float(chosen_lvl["bpm"]), chosen_lvl["instruments"], 0.34)

func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		AudioSynth.play_ui_chime(false)
		open_login.emit()
		get_viewport().set_input_as_handled()

func _hit_test(pos: Vector2) -> String:
	for key in _hotspots.keys():
		if (_hotspots[key] as Rect2).has_point(pos):
			return str(key)
	if _player_penguin_rect.has_point(pos):
		return "player_penguin"
	return ""

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var found := _hit_test(event.position)
		if found != _hover_id:
			_hover_id = found
			_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not found.is_empty() else Control.CURSOR_ARROW
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var hit := _hit_test(event.position)
		if hit.is_empty():
			return
		AudioSynth.play_ui_chime(true)
		match hit:
			"play_stand":
				open_levels.emit()
			"tasks_stand":
				open_tasks.emit()
			"costume_sign":
				open_costumes.emit()
			"lounge_sign":
				open_friends.emit()
			"player_penguin":
				open_login.emit()

func _on_draw() -> void:
	var c := _canvas

	# 0. Warm silky center overhead concert spotlight illuminating the full orchestra
	ConcertUI.draw_stage_spotlight(c, Vector2(640.0, 456.0), 540.0, 240.0, 0.22)

	# 1. Balanced hanging mahogany & brass wing door plaques (left: 休息室, right: 行头 — zero loose props!)
	ConcertUI.draw_hanging_plaque(c, Rect2(30.0, 218.0, 108.0, 118.0), "休息室", "乐手墙", _hover_id == "lounge_sign", "SALON")
	ConcertUI.draw_hanging_plaque(c, Rect2(1142.0, 218.0, 108.0, 118.0), "行头", "试衣间", _hover_id == "costume_sign", "ATELIER")

	# 2. Title 「高雅人士乐团」 in printed concert-program gilded lettering over the organ pipes
	ConcertUI.draw_smooth_glow(c, Vector2(640.0, 98.0), 495.0, 98.0, Color(0.014, 0.006, 0.002, 0.74))
	ConcertUI.draw_flanked_kicker(
		c,
		640.0,
		37.5,
		"GRAND SYMPHONY HALL  ·  EVENING CONCERT",
		12,
		4.8,
		Color(1.0, 0.92, 0.62, 0.99),
		78.0,
		true
	)
	ConcertUI.draw_gold_title(c, Vector2(640.0, 121.0), "高雅人士乐团", 84, 18.0, false)
	ConcertUI.draw_ornamental_divider(c, 640.0, 146.5, 386.0, Color(0.98, 0.82, 0.42, 0.96))
	ConcertUI.draw_flanked_kicker(
		c,
		640.0,
		174.0,
		"FIRST SEASON  ·  XI MOVEMENTS",
		12,
		5.2,
		Color(1.0, 0.94, 0.70, 0.99),
		64.0,
		true
	)

	# 3. Floating golden musical notes above orchestra
	for fn in _floating_notes:
		var tex_path := "res://assets/notes/note_%s.png" % fn["kind"]
		var ntex := ConcertUI.get_tex(tex_path)
		if ntex:
			var bob := sin(_t * 2.2 + float(fn["phase"])) * 7.0
			var sz := ntex.get_size() * float(fn["s"])
			var pos := Vector2(float(fn["x"]), float(fn["y"]) + bob)
			var glow_c := pos + sz * 0.5
			ConcertUI.draw_smooth_glow(c, glow_c, sz.y * 0.72, sz.y * 0.72, Color(1.0, 0.80, 0.28, 0.26))
			c.draw_texture_rect(ntex, Rect2(pos, sz), false, Color(0.96, 0.88, 0.76, 1.0))

	# 4. Draw full orchestra — ensure player's chosen avatar is on stage wearing their equipped costumes!
	var prof := GameData.get_profile()
	var player_av: String = str(prof.get("avatar", "flute"))
	var equipped: Array = prof.get("equipped_costumes", [])

	var roster: Array[Dictionary] = []
	var has_player := false
	for p in ORCHESTRA:
		var entry: Dictionary = p.duplicate()
		if str(entry["inst"]) == player_av:
			has_player = true
		roster.append(entry)
	if not has_player:
		roster[5]["inst"] = player_av
		if player_av == "piano":
			roster[5]["h"] = 256.0
			roster[5]["x"] = 186.0

	_player_penguin_rect = Rect2()
	for p in roster:
		var inst: String = str(p["inst"])
		var tex := ConcertUI.penguin_tex(inst)
		if tex == null:
			continue
		var phase: float = float(p["phase"])
		var sway_x := sin(_t * 2.1 + phase) * 3.2
		var bob_y := absf(sin(_t * 3.1 + phase)) * -4.0
		var h: float = float(p["h"])
		var tsz := tex.get_size()
		var w := h * (tsz.x / maxf(1.0, tsz.y))
		var cx := float(p["x"]) + sway_x
		var fy := float(p["feet_y"])

		var is_player := (inst == player_av)
		if is_player and _hover_id == "player_penguin":
			var spot_pts := PackedVector2Array()
			for k in range(28):
				var ang := TAU * float(k) / 28.0
				spot_pts.append(Vector2(cx + cos(ang) * 84.0, fy - 4.0 + sin(ang) * 22.0))
			c.draw_colored_polygon(spot_pts, Color(1.0, 0.84, 0.36, 0.24))

		ConcertUI.draw_soft_ellipse_shadow(c, Vector2(cx, fy - 4.0), w * 0.42, 13.0, 0.62)
		var rect := Rect2(cx - w * 0.5, fy - h + bob_y, w, h)
		if is_player:
			_player_penguin_rect = rect
			ConcertUI.draw_dressed_penguin(c, rect, inst, equipped)
		else:
			c.draw_texture_rect(tex, rect, false)

	# 5. Front-left wooden music stand with open score: 排练单 (Tasks)
	_draw_tasks_stand(c, _hover_id == "tasks_stand")

	# 6. Front-center wooden music stand: 开演 (Levels / 节目单)
	_draw_main_play_stand(c, _hover_id == "play_stand")

	# Subtle hover-only nameplate above player's own penguin for switching account (zero permanent HUD clutter!)
	if _hover_id == "player_penguin" and _player_penguin_rect.size.x > 1.0:
		var f_reg := ConcertUI.font_regular()
		var nlbl := "%s · 切换乐手" % str(prof.get("nickname", ""))
		var nw := f_reg.get_string_size(nlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var nx := _player_penguin_rect.get_center().x - nw * 0.5
		var ny := _player_penguin_rect.position.y - 12.0
		c.draw_string(f_reg, Vector2(nx + 1, ny + 2), nlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.05, 0.02, 0.01, 0.85))
		c.draw_string(f_reg, Vector2(nx, ny), nlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.90, 0.62, 0.96))

func _draw_main_play_stand(c: CanvasItem, hovered: bool) -> void:
	var cx := 640.0
	var lift := -4.0 if hovered else 0.0
	var desk_rect := Rect2(cx - 95.0, 518.0 + lift, 190.0, 116.0)

	ConcertUI.draw_soft_ellipse_shadow(c, Vector2(cx, 678.0), 50.0, 11.0, 0.68)
	var wood_dark := Color(0.14, 0.08, 0.04, 1.0)
	var wood_mid := Color(0.32, 0.18, 0.09, 1.0)
	var brass := Color(0.88, 0.68, 0.30, 1.0)
	c.draw_line(Vector2(cx, 632.0 + lift), Vector2(cx, 676.0), wood_dark, 11.0, true)
	c.draw_line(Vector2(cx, 632.0 + lift), Vector2(cx, 676.0), wood_mid, 6.0, true)
	c.draw_line(Vector2(cx, 664.0), Vector2(cx - 38.0, 682.0), wood_dark, 8.0, true)
	c.draw_line(Vector2(cx, 664.0), Vector2(cx + 38.0, 682.0), wood_dark, 8.0, true)

	if hovered:
		c.draw_rect(desk_rect.grow(8.0), Color(1.0, 0.82, 0.32, 0.22))

	c.draw_rect(desk_rect, Color(0.24, 0.13, 0.06, 1.0))
	c.draw_rect(desk_rect, brass if hovered else Color(0.55, 0.36, 0.16, 1.0), false, 3.0)

	var paper := desk_rect.grow(-10.0)
	ConcertUI.draw_parchment_sheet(c, paper, false)
	c.draw_rect(paper, Color(0.68, 0.50, 0.24, 0.90), false, 1.3)
	var p_in := paper.grow(-4.0)
	c.draw_rect(p_in, Color(0.72, 0.52, 0.20, 0.56), false, 0.85)
	# Engraved mitered corner ticks & pips matching levels.png folio
	for entry in [
		[p_in.position, Vector2(1, 1)],
		[Vector2(p_in.end.x, p_in.position.y), Vector2(-1, 1)],
		[Vector2(p_in.position.x, p_in.end.y), Vector2(1, -1)],
		[p_in.end, Vector2(-1, -1)],
	]:
		var pt: Vector2 = entry[0]
		var d: Vector2 = entry[1]
		c.draw_line(pt + Vector2(d.x * 1.5, d.y * 8.0), pt + Vector2(d.x * 8.0, d.y * 1.5), Color(0.72, 0.50, 0.18, 0.72), 1.0, true)
		c.draw_circle(pt + Vector2(d.x * 4.5, d.y * 4.5), 1.4, Color(0.78, 0.56, 0.20, 0.88))

	var f_disp := ConcertUI.font_display()
	var f_reg := ConcertUI.font_regular()
	var plbl := "CONCERT PROGRAMME"
	var plw := ConcertUI.tracked_width(f_disp, plbl, 9, 1.9)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(cx - plw * 0.5, paper.position.y + 16.5), plbl, 9, Color(0.52, 0.14, 0.08, 0.98), 1.9)
	ConcertUI.draw_ornamental_divider(c, cx, paper.position.y + 23.5, 66.0, Color(0.64, 0.42, 0.14, 0.90))
	ConcertUI.draw_ink_title(c, Vector2(cx, paper.position.y + 65.5), "开演", 52, 22.0)
	ConcertUI.draw_engraved_double_rule(c, paper.position.x + 15.0, paper.end.x - 15.0, paper.position.y + 73.5, Color(0.62, 0.40, 0.14, 0.80), 2.4)
	var sub_p := "十一乐章 · 节目单"
	var spw := ConcertUI.tracked_width(f_reg, sub_p, 12, 3.0)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(cx - spw * 0.5, paper.position.y + 89.5), sub_p, 12, Color(0.20, 0.09, 0.024, 0.98), 3.0)
	c.draw_rect(Rect2(desk_rect.position.x - 4, desk_rect.end.y - 7, desk_rect.size.x + 8, 10), Color(0.28, 0.16, 0.08, 1.0))

func _draw_tasks_stand(c: CanvasItem, hovered: bool) -> void:
	var cx := 294.0
	var lift := -4.0 if hovered else 0.0
	ConcertUI.draw_soft_ellipse_shadow(c, Vector2(cx, 646.0), 42.0, 10.0, 0.62)

	c.draw_line(Vector2(cx, 566.0 + lift), Vector2(cx, 640.0), Color(0.12, 0.07, 0.04, 1.0), 7.0, true)
	c.draw_line(Vector2(cx, 626.0), Vector2(cx - 34.0, 650.0), Color(0.12, 0.07, 0.04, 1.0), 6.0, true)
	c.draw_line(Vector2(cx, 626.0), Vector2(cx + 34.0, 648.0), Color(0.12, 0.07, 0.04, 1.0), 6.0, true)

	var p := PackedVector2Array([
		Vector2(cx - 70, 498 + lift),
		Vector2(cx + 72, 486 + lift),
		Vector2(cx + 64, 574 + lift),
		Vector2(cx - 76, 588 + lift),
	])
	if hovered:
		c.draw_colored_polygon(PackedVector2Array([
			p[0] + Vector2(-6, -6), p[1] + Vector2(6, -6), p[2] + Vector2(6, 6), p[3] + Vector2(-6, 6)
		]), Color(1.0, 0.82, 0.34, 0.24))
	c.draw_colored_polygon(p, Color(0.22, 0.13, 0.06, 1.0))
	var p_close := p.duplicate()
	p_close.append(p[0])
	c.draw_polyline(p_close, Color(0.90, 0.72, 0.34, 1.0) if hovered else Color(0.55, 0.38, 0.18, 0.9), 2.5, true)

	var pg := PackedVector2Array([
		Vector2(cx - 61, 506 + lift),
		Vector2(cx + 61, 495 + lift),
		Vector2(cx + 54, 566 + lift),
		Vector2(cx - 66, 578 + lift),
	])
	c.draw_colored_polygon(pg, Color(0.95, 0.89, 0.74, 1.0))
	var pg_in := PackedVector2Array([
		pg[0] + Vector2(5.0, 4.5),
		pg[1] + Vector2(-5.0, 4.5),
		pg[2] + Vector2(-5.0, -4.5),
		pg[3] + Vector2(5.0, -4.5),
		pg[0] + Vector2(5.0, 4.5),
	])
	c.draw_polyline(pg_in, Color(0.68, 0.48, 0.20, 0.54), 0.95, true)
	c.draw_line(Vector2(cx - 2, 501 + lift), Vector2(cx - 6, 571 + lift), Color(0.58, 0.44, 0.26, 0.42), 1.2)

	# Align printed Urtext score typography to the perspective slant of the manuscript sheet (clean ivory legibility!)
	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var f_disp := ConcertUI.font_display()
	c.draw_set_transform(Vector2(cx - 3.0, 535.0 + lift), -0.095, Vector2.ONE)
	var utxt := "URTEXT · SCORE"
	var uw := ConcertUI.tracked_width(f_disp, utxt, 9, 1.9)
	ConcertUI.draw_tracked_string(c, f_disp, Vector2(-uw * 0.5, -19.5), utxt, 9, Color(0.52, 0.14, 0.08, 0.98), 1.9)
	ConcertUI.draw_engraved_double_rule(c, -45.0, 45.0, -14.5, Color(0.62, 0.40, 0.14, 0.76), 2.1)
	var txt := "排练单"
	var tw := ConcertUI.tracked_width(f_bold, txt, 30, 6.2)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(-tw * 0.5 + 0.8, 11.5), txt, 30, Color(0.72, 0.52, 0.18, 0.36), 6.2)
	ConcertUI.draw_tracked_string(c, f_bold, Vector2(-tw * 0.5, 10.5), txt, 30, Color(0.10, 0.045, 0.015, 1.0), 6.2)
	ConcertUI.draw_engraved_double_rule(c, -44.0, 44.0, 16.5, Color(0.62, 0.40, 0.14, 0.74), 2.1)
	var sub_u := "乐行 · 赏金"
	var suw := ConcertUI.tracked_width(f_reg, sub_u, 11, 3.0)
	ConcertUI.draw_tracked_string(c, f_reg, Vector2(-suw * 0.5, 29.0), sub_u, 11, Color(0.20, 0.09, 0.024, 0.98), 3.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var has_claimable := false
	for td in GameData.TASK_DEFS:
		if not GameData.is_task_claimed(td["id"]) and GameData.get_task_progress(td) >= int(td["target"]):
			has_claimable = true
			break
	if has_claimable:
		var pulse := 0.85 + 0.15 * sin(_t * 5.0)
		c.draw_circle(Vector2(cx + 52, 498 + lift), 8.5 * pulse, Color(1.0, 0.78, 0.22, 0.98))

func _draw_wing_sign(c: CanvasItem, r: Rect2, main_txt: String, sub_txt: String, hovered: bool) -> void:
	if hovered:
		c.draw_rect(r.grow(6.0), Color(1.0, 0.80, 0.30, 0.22))
	c.draw_line(Vector2(r.position.x + 18, r.position.y), Vector2(r.get_center().x, r.position.y - 22), Color(0.80, 0.62, 0.28, 0.9), 2.0, true)
	c.draw_line(Vector2(r.end.x - 18, r.position.y), Vector2(r.get_center().x, r.position.y - 22), Color(0.80, 0.62, 0.28, 0.9), 2.0, true)
	c.draw_circle(Vector2(r.get_center().x, r.position.y - 22), 4.0, Color(0.92, 0.74, 0.34, 1.0))

	c.draw_rect(r, Color(0.16, 0.09, 0.04, 0.94))
	c.draw_rect(r, Color(0.96, 0.78, 0.36, 1.0) if hovered else Color(0.68, 0.50, 0.24, 0.88), false, 2.5)
	var inner := r.grow(-8.0)
	c.draw_rect(inner, Color(0.24, 0.14, 0.07, 0.94))
	c.draw_rect(inner, Color(0.62, 0.46, 0.22, 0.55), false, 1.0)

	var f_bold := ConcertUI.font_bold()
	var f_reg := ConcertUI.font_regular()
	var w1 := f_bold.get_string_size(main_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	c.draw_string(f_bold, Vector2(r.get_center().x - w1 * 0.5, inner.position.y + 38.0), main_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.98, 0.90, 0.72, 1.0))
	c.draw_line(Vector2(inner.position.x + 12, inner.position.y + 52), Vector2(inner.end.x - 12, inner.position.y + 52), Color(0.76, 0.58, 0.28, 0.6), 1.2)
	var w2 := f_reg.get_string_size(sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	c.draw_string(f_reg, Vector2(r.get_center().x - w2 * 0.5, inner.position.y + 76.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.86, 0.74, 0.52, 0.95))

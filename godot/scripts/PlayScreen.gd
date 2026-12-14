extends Control

# Play Screen matching play-approved.jpg:
# - Warm wooden concert hall stage background with radiant center spotlight
# - Active instrument elegant gentleman penguin standing behind the 4 perspective sheet-music lanes
#   (wearing player's equipped costumes; tall hat cleanly replaces fedora!)
# - Four rich warm honey-parchment sheet-music lanes receding in exact 3D pinhole perspective
# - Glowing gold judgment bar with concentric floor ripples, luminous hit bursts & sustained hold aura
# - Dimensional 3D golden notes: all SOLID filled gold. Long notes add a filled gold tail along the lane.
# - Plays ONLY this single instrument part (chart + sound), ZERO corner HUD boxes, ZERO D/F/J/K labels!

signal finish_requested()
signal back_requested()

# Exact 3D pinhole camera parameters matched to play-approved.jpg (1280x720)
const VP_X := 640.0
const VP_Y := 8.0
const CAM_FOCAL := 604.0 # screen_y = VP_Y + CAM_FOCAL / z; at z=1.0 -> y=612.0 (gold line)
const Y_FAR := 376.0
const Y_EDGE := 626.0
const Y_JUDGE := 612.0
const Z_FAR := 604.0 / (Y_FAR - VP_Y)   # ~1.6413
const Z_EDGE := 604.0 / (Y_EDGE - VP_Y) # ~0.9773
const Z_JUDGE := 1.0

# 4 lane world X boundaries at z = 1.0 (total span -504..+504 -> 1008px at gold line)
const LANE_CENTERS_W := [-375.0, -125.0, 125.0, 375.0]
const LANE_HALF_W := 112.0
# Silent keyboard shortcuts (D/F/J/K & 1/2/3/4) supported alongside tapping/clicking lanes directly — NO HUD badges!
const LANE_KEYS := [KEY_D, KEY_F, KEY_J, KEY_K]
const LANE_ALT_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4]

# Timing windows (seconds)
const WIN_PERFECT := 0.095
const WIN_GOOD := 0.175
const WIN_OFFSET := 0.255
const APPROACH_SEC := 2.15 # travel time from far edge to gold judgment line

var level_idx: int = 0
var instrument: String = "flute"
var level_data: Dictionary = {}
var bpm: float = 104.0
var sec_per_beat: float = 0.5769

var song_time: float = -0.75
var song_end_time: float = 20.0
var finished: bool = false
var paused: bool = false

# Single-part runtime notes (ONLY this instrument's part!)
var notes: Array[Dictionary] = []

# Input & hold tracking per lane
var lane_down := [false, false, false, false]
var lane_glow := [0.0, 0.0, 0.0, 0.0]
var lane_flash := [0.0, 0.0, 0.0, 0.0]
var lane_hold_glow := [0.0, 0.0, 0.0, 0.0]
var lane_miss_dim := [0.0, 0.0, 0.0, 0.0]
var active_holds := [-1, -1, -1, -1] # note index currently held per lane

# Scoring
var score: int = 0
var combo: int = 0
var max_combo: int = 0
var counts := {"perfect": 0, "good": 0, "offset": 0, "miss": 0}
var total_judged: int = 0
var weighted_hits: float = 0.0

# Visual FX (musical golden resonance — never neon, never obstructing lanes!)
var ripples: Array[Dictionary] = []
var sparkles: Array[Dictionary] = []
var hit_bursts: Array[Dictionary] = []
var miss_pulses: Array[Dictionary] = []
var judge_popups: Array[Dictionary] = []
var penguin_bounce: float = 0.0
var penguin_miss_shake: float = 0.0
var penguin_miss_pose: float = 0.0 # 1 at peak of a miss recoil; decays to 0
var penguin_miss_lean: float = 0.0 # -1 left lane … +1 right lane (penguin recoils away from it)
var penguin_hold_pose: float = 0.0 # sustained playing lean while holding a long note
var penguin_hold_lean: float = 0.0
var penguin_sway_t: float = 0.0
var penguin_hit_pose: float = 0.0 # 1 at the peak of a hit flourish; decays to 0
var penguin_hit_lean: float = 0.0 # -1 left lane … +1 right lane
var qa_hit_lane: int = -1 # highlights the struck note during QA hit frame

# Nodes
var _bg: TextureRect
var _lane_rects: Array[ColorRect] = []
var _lane_mats: Array[ShaderMaterial] = []
var _overlay_draw: Control
var _top_fx_draw: Control
var _hover_exit: bool = false
var _exit_zone := Rect2(0, 0, 132, 68)

# Textures
var _tex_eighth: Texture2D
var _tex_quarter: Texture2D
var _tex_half: Texture2D
var _tex_long_head: Texture2D
var _tex_long_stem: Texture2D
var _tex_long_flag: Texture2D
var _tex_sheet: Texture2D

# QA deterministic screenshot showcase flag
var qa_freeze_mode: bool = false

func setup(p_level_idx: int, p_instrument: String) -> void:
	level_idx = p_level_idx
	instrument = p_instrument
	level_data = GameData.get_level(level_idx)
	bpm = float(level_data["bpm"])
	sec_per_beat = 60.0 / bpm

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	AudioSynth.stop_ensemble_preview()

	if level_data.is_empty():
		setup(GameData.selected_level_index, GameData.selected_instrument)

	_tex_eighth = ConcertUI.get_tex("res://assets/notes/note_eighth.png")
	_tex_quarter = ConcertUI.get_tex("res://assets/notes/note_quarter.png")
	_tex_half = ConcertUI.get_tex("res://assets/notes/note_half.png")
	_tex_long_head = ConcertUI.get_tex("res://assets/notes/note_long_head.png")
	_tex_long_stem = ConcertUI.get_tex("res://assets/notes/note_long_stem.png")
	_tex_long_flag = ConcertUI.get_tex("res://assets/notes/note_long_flag.png")
	_tex_sheet = ConcertUI.get_tex("res://assets/notes/sheet_lane_tex.jpg")

	_build_single_part_notes()
	_build_scene_layers()
	set_process_input(true)

func _build_single_part_notes() -> void:
	notes.clear()
	var lid: String = str(level_data["id"])
	var raw_notes: Array = GameData.get_score(lid, instrument)
	var max_t := 4.0

	for i in range(raw_notes.size()):
		var rn: Dictionary = raw_notes[i]
		var hit_t := float(rn["beat"]) * sec_per_beat
		var dur_beats := float(rn["dur"])
		var dur_sec := dur_beats * sec_per_beat
		var kind := "quarter"
		if dur_beats <= 0.65:
			kind = "eighth"
		elif dur_beats >= 1.45:
			kind = "half"
		notes.append({
			"idx": i,
			"hit_time": hit_t,
			"dur_sec": dur_sec,
			"end_time": hit_t + dur_sec,
			"midi": int(rn["midi"]),
			"lane": int(rn["lane"]),
			"kind": kind, # "eighth" | "quarter" | "half"
			"state": "pending", # "pending" | "holding" | "done" | "missed"
		})
		max_t = maxf(max_t, hit_t + dur_sec)

	song_end_time = max_t + 1.6

func _build_scene_layers() -> void:
	# 1. Warm concert hall background matching play-approved.jpg
	_bg = TextureRect.new()
	_bg.texture = ConcertUI.get_tex("res://assets/bg/hall_stage.jpg")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	# 2. Four perspective-correct sheet-music strips on the stage floor
	var lane_shader: Shader = load("res://shaders/perspective_lane.gdshader")
	_lane_rects.clear()
	_lane_mats.clear()
	for i in range(4):
		var cw: float = LANE_CENTERS_W[i]
		var top_l_x := VP_X + (cw - LANE_HALF_W) / Z_FAR
		var top_r_x := VP_X + (cw + LANE_HALF_W) / Z_FAR
		var bot_l_x := VP_X + (cw - LANE_HALF_W) / Z_EDGE
		var bot_r_x := VP_X + (cw + LANE_HALF_W) / Z_EDGE

		var box_l := minf(top_l_x, bot_l_x) - 18.0
		var box_r := maxf(top_r_x, bot_r_x) + 18.0
		var box_w := box_r - box_l

		var cr := ColorRect.new()
		cr.position = Vector2(box_l, Y_FAR)
		cr.size = Vector2(box_w, Y_EDGE - Y_FAR)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var mat := ShaderMaterial.new()
		mat.shader = lane_shader
		mat.set_shader_parameter("sheet_tex", _tex_sheet)
		mat.set_shader_parameter("top_left", (top_l_x - box_l) / box_w)
		mat.set_shader_parameter("top_right", (top_r_x - box_l) / box_w)
		mat.set_shader_parameter("bot_left", (bot_l_x - box_l) / box_w)
		mat.set_shader_parameter("bot_right", (bot_r_x - box_l) / box_w)
		mat.set_shader_parameter("z_far", Z_FAR)
		mat.set_shader_parameter("z_near", Z_EDGE)
		mat.set_shader_parameter("uv_tiles", 1.38)
		mat.set_shader_parameter("lane_index", float(i))
		cr.material = mat
		add_child(cr)
		_lane_rects.append(cr)
		_lane_mats.append(mat)

	# 3. Main foreground custom canvas (warm stage spotlight + penguin + gold line + ripples + ALL dimensional golden 3D notes + hit/miss FX)
	_overlay_draw = Control.new()
	_overlay_draw.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_overlay_draw.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_draw.draw.connect(_on_overlay_draw)
	_overlay_draw.gui_input.connect(_on_overlay_gui_input)
	add_child(_overlay_draw)

	# 4. Top foreground FX layer (rising golden hit/hold sparkles, transient judgment callout, hover exit whisper)
	_top_fx_draw = Control.new()
	_top_fx_draw.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_top_fx_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_fx_draw.draw.connect(_on_top_fx_draw)
	add_child(_top_fx_draw)

# Project a floor point on lane `lane` at world depth `z` -> {pos: Vector2, scale: float}
func _project(lane: int, z: float) -> Dictionary:
	var sx: float = VP_X + float(LANE_CENTERS_W[lane]) / z
	var sy: float = VP_Y + CAM_FOCAL / z
	return {"pos": Vector2(sx, sy), "scale": 1.0 / z}

func _time_to_z(time_until: float) -> float:
	var frac := clampf(time_until / APPROACH_SEC, -0.35, 1.25)
	return lerpf(Z_JUDGE, Z_FAR, frac)

func _input(event: InputEvent) -> void:
	if finished or paused or qa_freeze_mode:
		return
	if event is InputEventKey and not event.echo:
		var kc: int = event.keycode
		if kc == KEY_ESCAPE and event.pressed:
			AudioSynth.stop_all_voices()
			back_requested.emit()
			get_viewport().set_input_as_handled()
			return
		for i in range(4):
			if kc == LANE_KEYS[i] or kc == LANE_ALT_KEYS[i]:
				if event.pressed:
					_on_lane_press(i)
				else:
					_on_lane_release(i)
				get_viewport().set_input_as_handled()
				return

func _on_overlay_gui_input(event: InputEvent) -> void:
	if finished or paused or qa_freeze_mode:
		return
	if event is InputEventMouseMotion:
		var he := _exit_zone.has_point(event.position)
		if he != _hover_exit:
			_hover_exit = he
			_overlay_draw.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if he else Control.CURSOR_ARROW
			_overlay_draw.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _exit_zone.has_point(event.position):
			AudioSynth.stop_all_voices()
			back_requested.emit()
			return
		var lane := _screen_pos_to_lane(event.position)
		if event.pressed:
			if lane >= 0:
				_on_lane_press(lane)
		else:
			for i in range(4):
				if lane_down[i]:
					_on_lane_release(i)

func _screen_pos_to_lane(p: Vector2) -> int:
	if p.y < Y_FAR - 10.0 or p.y > 700.0:
		return -1
	var z_est := CAM_FOCAL / maxf(40.0, p.y - VP_Y)
	var wx := (p.x - VP_X) * z_est
	var best_lane := -1
	var best_dist := 145.0
	for i in range(4):
		var d := absf(wx - LANE_CENTERS_W[i])
		if d < best_dist:
			best_dist = d
			best_lane = i
	return best_lane

func _on_lane_press(lane: int) -> void:
	if lane_down[lane]:
		return
	lane_down[lane] = true
	lane_glow[lane] = 1.0

	var best_idx := -1
	var best_abs := WIN_OFFSET
	for i in range(notes.size()):
		var n := notes[i]
		if n["state"] != "pending" or int(n["lane"]) != lane:
			continue
		var dt := absf(float(n["hit_time"]) - song_time)
		if dt <= best_abs:
			best_abs = dt
			best_idx = i

	if best_idx < 0:
		_spawn_ripple(lane, Color(0.95, 0.78, 0.42, 0.48), 0.75)
		return

	var note := notes[best_idx]
	var grade := _classify_delta(best_abs)

	# Play ONLY this penguin's instrument note audibly!
	AudioSynth.play_note(instrument, int(note["midi"]), maxf(0.24, float(note["dur_sec"])), 0.72)
	penguin_bounce = 1.0
	penguin_hit_pose = 1.0
	penguin_hit_lean = (float(lane) - 1.5) / 1.5
	penguin_miss_pose = 0.0
	lane_flash[lane] = 1.0
	_spawn_ripple(lane, Color(1.0, 0.90, 0.46, 1.0), 1.32)
	_spawn_hit_burst(lane, 1.0)
	_spawn_sparkles(lane, 14)

	if note["kind"] == "half":
		note["state"] = "holding"
		note["head_grade"] = grade
		active_holds[lane] = best_idx
		lane_hold_glow[lane] = 1.0
		penguin_hold_pose = 1.0
		penguin_hold_lean = (float(lane) - 1.5) / 1.5
		_apply_judgment(grade, lane, true)
	else:
		note["state"] = "done"
		_apply_judgment(grade, lane, false)

func _on_lane_release(lane: int) -> void:
	lane_down[lane] = false
	var hold_idx: int = active_holds[lane]
	if hold_idx < 0:
		return
	active_holds[lane] = -1
	var note := notes[hold_idx]
	if note["state"] != "holding":
		return
	note["state"] = "done"

	var rel_dt := absf(float(note["end_time"]) - song_time)
	if rel_dt <= WIN_GOOD + 0.08:
		_spawn_ripple(lane, Color(1.0, 0.94, 0.58, 1.0), 1.24)
		_spawn_hit_burst(lane, 0.95)
		_spawn_sparkles(lane, 14)
		penguin_bounce = 1.0
		penguin_hit_pose = 1.0
		penguin_hit_lean = (float(lane) - 1.5) / 1.5
		lane_flash[lane] = 0.98
		score += 180
		_spawn_judge_popup(lane, "完美", Color(1.0, 0.94, 0.58), combo)
		_update_hud()
	elif song_time < float(note["end_time"]) - WIN_OFFSET:
		_spawn_ripple(lane, Color(0.92, 0.54, 0.34, 0.75), 0.85)
		_apply_judgment("offset", lane, false)
	else:
		_spawn_ripple(lane, Color(1.0, 0.86, 0.48, 0.95), 0.95)
		score += 100
		_spawn_judge_popup(lane, "良好", Color(0.98, 0.88, 0.68), combo)
		_update_hud()

func _classify_delta(dt: float) -> String:
	if dt <= WIN_PERFECT:
		return "perfect"
	elif dt <= WIN_GOOD:
		return "good"
	return "offset"

func _apply_judgment(grade: String, lane: int, _is_hold_start: bool) -> void:
	total_judged += 1
	match grade:
		"perfect":
			counts["perfect"] += 1
			weighted_hits += 1.0
			combo += 1
			score += 300 + mini(combo * 12, 240)
			_spawn_judge_popup(lane, "完美", Color(1.0, 0.94, 0.58), combo)
		"good":
			counts["good"] += 1
			weighted_hits += 0.82
			combo += 1
			score += 200 + mini(combo * 8, 160)
			_spawn_judge_popup(lane, "良好", Color(0.98, 0.88, 0.68), combo)
		"offset":
			counts["offset"] += 1
			weighted_hits += 0.42
			combo = 0
			score += 80
			_spawn_judge_popup(lane, "偏差", Color(0.94, 0.70, 0.46), 0)
		"miss":
			counts["miss"] += 1
			combo = 0
			penguin_miss_shake = 1.0
			_spawn_judge_popup(lane, "漏掉", Color(0.94, 0.58, 0.44), 0)
	max_combo = maxi(max_combo, combo)
	_update_hud()

func _spawn_judge_popup(lane: int, text: String, col: Color, combo_val: int) -> void:
	# Replace any active popup on the same lane so rapid notes on one lane never overlap unreadably
	for i in range(judge_popups.size() - 1, -1, -1):
		if int(judge_popups[i]["lane"]) == lane:
			judge_popups.remove_at(i)
	var pt := _project(lane, Z_JUDGE)["pos"] as Vector2
	judge_popups.append({
		"pos": pt,
		"lane": lane,
		"text": text,
		"combo": combo_val,
		"col": col,
		"t": 0.0,
		"dur": 0.78,
	})

func _spawn_ripple(lane: int, col: Color, strength: float) -> void:
	var pt := _project(lane, Z_JUDGE)["pos"] as Vector2
	ripples.append({
		"pos": pt,
		"t": 0.0,
		"dur": 0.62,
		"col": col,
		"strength": strength,
	})

func _spawn_hit_burst(lane: int, strength: float) -> void:
	var pt := _project(lane, Z_JUDGE)["pos"] as Vector2
	hit_bursts.append({
		"pos": pt,
		"lane": lane,
		"t": 0.0,
		"dur": 0.42,
		"strength": strength,
	})

func _spawn_miss_pulse(lane: int) -> void:
	var pt := _project(lane, Z_JUDGE)["pos"] as Vector2
	lane_miss_dim[lane] = 1.0
	penguin_miss_pose = 1.0
	penguin_miss_lean = (float(lane) - 1.5) / 1.5
	penguin_hit_pose = 0.0
	miss_pulses.append({
		"pos": pt,
		"lane": lane,
		"t": 0.0,
		"dur": 0.52,
	})

func _spawn_sparkles(lane: int, count: int) -> void:
	var pt := _project(lane, Z_JUDGE)["pos"] as Vector2
	for _k in range(count):
		sparkles.append({
			"pos": pt + Vector2(randf_range(-34.0, 34.0), randf_range(-14.0, 6.0)),
			"vel": Vector2(randf_range(-62.0, 62.0), randf_range(-155.0, -62.0)),
			"t": 0.0,
			"dur": randf_range(0.45, 0.88),
			"size": randf_range(2.6, 5.8),
		})

func _update_hud() -> void:
	# Play screen has zero corner HUD boxes (faithful to play-approved.jpg);
	# score, accuracy, and max combo are recorded continuously and presented on ResultScreen!
	pass

func _get_accuracy() -> float:
	if total_judged <= 0:
		return 100.0
	return clampf((weighted_hits / float(total_judged)) * 100.0, 0.0, 100.0)

func _process(delta: float) -> void:
	if paused:
		return
	penguin_sway_t += delta
	if not qa_freeze_mode:
		penguin_bounce = maxf(0.0, penguin_bounce - delta * 3.4)
		penguin_hit_pose = maxf(0.0, penguin_hit_pose - delta * 2.8)
		penguin_hit_lean = lerpf(penguin_hit_lean, 0.0, minf(1.0, delta * 3.6))
		penguin_miss_shake = maxf(0.0, penguin_miss_shake - delta * 3.2)
		penguin_miss_pose = maxf(0.0, penguin_miss_pose - delta * 2.4)
		var any_hold := false
		for h_i in range(4):
			if active_holds[h_i] >= 0:
				any_hold = true
				penguin_hold_lean = lerpf(penguin_hold_lean, (float(h_i) - 1.5) / 1.5, minf(1.0, delta * 6.0))
				break
		penguin_hold_pose = lerpf(penguin_hold_pose, 1.0 if any_hold else 0.0, minf(1.0, delta * 7.0))

	if not qa_freeze_mode and not finished:
		song_time += delta

		# Check holds & missed notes (single instrument part ONLY!)
		for i in range(notes.size()):
			var n := notes[i]
			if n["state"] == "pending":
				if song_time - float(n["hit_time"]) > WIN_OFFSET:
					n["state"] = "missed"
					var mlane := int(n["lane"])
					_spawn_miss_pulse(mlane)
					_apply_judgment("miss", mlane, false)
			elif n["state"] == "holding":
				var lane := int(n["lane"])
				penguin_bounce = maxf(penguin_bounce, 0.30 + 0.14 * sin(penguin_sway_t * 9.0))
				if randf() < delta * 22.0:
					_spawn_sparkles(lane, 1)
				if song_time >= float(n["end_time"]) + 0.06:
					n["state"] = "done"
					if active_holds[lane] == i:
						active_holds[lane] = -1
					_spawn_ripple(lane, Color(1.0, 0.92, 0.50, 1.0), 1.2)
					_spawn_hit_burst(lane, 0.95)
					lane_flash[lane] = 0.95
					score += 180
					_spawn_judge_popup(lane, "完美", Color(1.0, 0.94, 0.58), combo)
					_update_hud()

		if song_time >= song_end_time:
			_complete_song()

	# Update lane shaders (sheet scroll + press/hit/hold glow)
	for i in range(4):
		if not qa_freeze_mode:
			var is_holding_lane: bool = active_holds[i] >= 0
			var target_g := 0.85 if lane_down[i] else 0.0
			var target_hg := 1.0 if is_holding_lane else 0.0
			lane_glow[i] = lerpf(lane_glow[i], target_g, minf(1.0, delta * 12.0))
			lane_hold_glow[i] = lerpf(lane_hold_glow[i], target_hg, minf(1.0, delta * 10.0))
			lane_flash[i] = maxf(0.0, lane_flash[i] - delta * 3.0)
			lane_miss_dim[i] = maxf(0.0, lane_miss_dim[i] - delta * 2.2)
		_lane_mats[i].set_shader_parameter("press_glow", lane_glow[i])
		_lane_mats[i].set_shader_parameter("hit_flash", lane_flash[i])
		_lane_mats[i].set_shader_parameter("hold_glow", lane_hold_glow[i])
		_lane_mats[i].set_shader_parameter("miss_dim", lane_miss_dim[i])
		_lane_mats[i].set_shader_parameter("scroll_v", maxf(0.0, song_time) * 0.06)

	# Update ripples, hit bursts, miss pulses & sparkles (frozen during deterministic QA capture)
	if not qa_freeze_mode:
		for i in range(ripples.size() - 1, -1, -1):
			ripples[i]["t"] += delta
			if ripples[i]["t"] >= ripples[i]["dur"]:
				ripples.remove_at(i)

		for i in range(hit_bursts.size() - 1, -1, -1):
			hit_bursts[i]["t"] += delta
			if hit_bursts[i]["t"] >= hit_bursts[i]["dur"]:
				hit_bursts.remove_at(i)

		for i in range(miss_pulses.size() - 1, -1, -1):
			miss_pulses[i]["t"] += delta
			if miss_pulses[i]["t"] >= miss_pulses[i]["dur"]:
				miss_pulses.remove_at(i)

		for i in range(sparkles.size() - 1, -1, -1):
			var sp := sparkles[i]
			sp["t"] += delta
			sp["pos"] += sp["vel"] * delta
			sp["vel"].y += 120.0 * delta
			if sp["t"] >= sp["dur"]:
				sparkles.remove_at(i)

		for i in range(judge_popups.size() - 1, -1, -1):
			judge_popups[i]["t"] += delta
			if judge_popups[i]["t"] >= judge_popups[i]["dur"]:
				judge_popups.remove_at(i)

	_overlay_draw.queue_redraw()
	if _top_fx_draw:
		_top_fx_draw.queue_redraw()

func _complete_song() -> void:
	finished = true
	for n in notes:
		if n["state"] == "pending":
			n["state"] = "missed"
			total_judged += 1
			counts["miss"] += 1
	GameData.record_play_result(level_idx, instrument, score, _get_accuracy(), max_combo, counts.duplicate())
	finish_requested.emit()

# Deterministic QA showcase frame strictly matching play-approved.jpg:
# - Dimensional golden eighth, quarter, and sculpted long notes sitting on perspective lanes
# - Warm antique parchment, smooth overhead center spotlight, glowing gold judgment line & ripples
func setup_qa_showcase_frame() -> void:
	qa_freeze_mode = true
	qa_hit_lane = -1
	song_time = 2.65
	score = 3240
	combo = 12
	total_judged = 12
	weighted_hits = 11.6
	notes.clear()
	ripples.clear()
	sparkles.clear()
	hit_bursts.clear()
	miss_pulses.clear()
	judge_popups.clear()
	active_holds = [-1, -1, -1, -1]
	lane_down = [false, false, false, false]
	lane_glow = [0.0, 0.0, 0.0, 0.0]
	lane_flash = [0.0, 0.35, 0.0, 0.0]
	lane_hold_glow = [0.0, 0.0, 0.0, 0.0]
	lane_miss_dim = [0.0, 0.0, 0.0, 0.0]
	# Lane 0: eighth note mid-far (matches play-approved.jpg left note)
	notes.append({"idx": 0, "hit_time": song_time + 1.18, "dur_sec": 0.3, "end_time": song_time + 1.48, "midi": 72, "lane": 0, "kind": "eighth", "state": "pending"})
	# Lane 1: eighth note right on the gold judgment line with warm concentric ripples
	notes.append({"idx": 1, "hit_time": song_time + 0.01, "dur_sec": 0.3, "end_time": song_time + 0.31, "midi": 76, "lane": 1, "kind": "eighth", "state": "pending"})
	# Lane 2: quarter note approaching mid-near
	notes.append({"idx": 2, "hit_time": song_time + 0.62, "dur_sec": 0.6, "end_time": song_time + 1.22, "midi": 79, "lane": 2, "kind": "quarter", "state": "pending"})
	# Lane 3: ONE solid dimensional golden long note proportional to the short notes & play-approved.jpg
	notes.append({"idx": 3, "hit_time": song_time + 0.30, "dur_sec": 1.22, "end_time": song_time + 1.52, "midi": 81, "lane": 3, "kind": "half", "state": "pending"})
	penguin_bounce = 0.0
	penguin_hit_pose = 0.0
	penguin_hit_lean = 0.0
	penguin_hold_pose = 0.0
	penguin_hold_lean = 0.0
	penguin_miss_pose = 0.0
	penguin_miss_lean = 0.0
	penguin_miss_shake = 0.0
	_spawn_ripple(1, Color(1.0, 0.88, 0.42, 1.0), 1.18)
	ripples[0]["t"] = 0.22
	judge_popups.clear()
	_overlay_draw.queue_redraw()
	if _top_fx_draw:
		_top_fx_draw.queue_redraw()

# Dedicated QA screenshot taken AT THE EXACT MOMENT OF A HIT (non-neon, musical & unmistakable!)
func setup_qa_hit_frame() -> void:
	setup_qa_showcase_frame()
	qa_hit_lane = 1
	penguin_bounce = 1.0
	penguin_hit_pose = 1.0
	penguin_hit_lean = -0.82
	lane_flash = [0.0, 1.0, 0.0, 0.0]
	lane_glow = [0.0, 0.95, 0.0, 0.0]
	lane_hold_glow = [0.0, 0.0, 0.0, 0.0]
	ripples.clear()
	hit_bursts.clear()
	sparkles.clear()

	# Fresh radiant golden impact ripples + orchestral flare rays on Lane 1 right at hit moment!
	_spawn_ripple(1, Color(1.0, 0.92, 0.52, 1.0), 1.48)
	ripples[0]["t"] = 0.12
	_spawn_hit_burst(1, 1.18)
	hit_bursts[0]["t"] = 0.06
	# Exuberant hit pose directed boldly toward Lane 1 so the penguin's reaction reads at a glance
	penguin_hit_pose = 1.0
	penguin_hit_lean = -0.95

	var p1 := _project(1, Z_JUDGE)["pos"] as Vector2
	var hit_sparks := [
		Vector2(-48, -24), Vector2(-32, -64), Vector2(-12, -104), Vector2(12, -82),
		Vector2(34, -52), Vector2(50, -20), Vector2(-20, -40), Vector2(26, -118),
		Vector2(6, -60), Vector2(-56, -12), Vector2(40, -94), Vector2(-38, -86),
		Vector2(18, -32), Vector2(-4, -132), Vector2(58, -42), Vector2(-22, -118),
	]
	for k in range(hit_sparks.size()):
		sparkles.append({
			"pos": p1 + hit_sparks[k],
			"vel": Vector2.ZERO,
			"t": 0.08 + float(k % 3) * 0.07,
			"dur": 0.72,
			"size": 3.4 + float(k % 4) * 1.2,
		})
	# Float the judgment word and current combo number right at the Lane 1 hit position
	combo = 13
	judge_popups.clear()
	_spawn_judge_popup(1, "完美", Color(1.0, 0.94, 0.58), combo)
	judge_popups[0]["t"] = 0.14
	_overlay_draw.queue_redraw()
	if _top_fx_draw:
		_top_fx_draw.queue_redraw()

# Dedicated QA screenshot of a HELD long note: ONE solid dimensional golden note (head + straight stem + flag)
# locked & glowing incandescently on the judgment bar, its own stem + flag showing remaining duration up the lane!
func setup_qa_hold_frame() -> void:
	qa_freeze_mode = true
	qa_hit_lane = -1
	song_time = 2.80
	notes.clear()
	ripples.clear()
	sparkles.clear()
	hit_bursts.clear()
	miss_pulses.clear()
	judge_popups.clear()
	active_holds = [-1, -1, -1, -1]
	lane_down = [false, false, false, false]
	lane_glow = [0.0, 0.0, 0.0, 0.96]
	lane_flash = [0.0, 0.0, 0.0, 0.56]
	lane_hold_glow = [0.0, 0.0, 0.0, 1.0]
	lane_miss_dim = [0.0, 0.0, 0.0, 0.0]
	# Quiet context notes so the held long note on Lane 3 is the unmistakable focus
	notes.append({"idx": 0, "hit_time": song_time + 1.24, "dur_sec": 0.3, "end_time": song_time + 1.54, "midi": 72, "lane": 0, "kind": "eighth", "state": "pending"})
	notes.append({"idx": 1, "hit_time": song_time + 0.78, "dur_sec": 0.55, "end_time": song_time + 1.33, "midi": 76, "lane": 1, "kind": "quarter", "state": "pending"})
	notes.append({"idx": 2, "hit_time": song_time + 0.58, "dur_sec": 0.3, "end_time": song_time + 0.88, "midi": 79, "lane": 2, "kind": "eighth", "state": "pending"})
	# Mid-hold long note: started 0.60s ago, 1.18s of remaining duration shown directly by its own shaded stem & untouched open flag!
	notes.append({"idx": 3, "hit_time": song_time - 0.60, "dur_sec": 1.78, "end_time": song_time + 1.18, "midi": 81, "lane": 3, "kind": "half", "state": "holding"})
	active_holds[3] = 3
	lane_down[3] = true
	penguin_bounce = 0.42
	penguin_hit_pose = 0.0
	penguin_hit_lean = 0.0
	penguin_hold_pose = 1.0
	penguin_hold_lean = 0.92
	penguin_miss_pose = 0.0
	penguin_miss_lean = 0.0
	penguin_miss_shake = 0.0
	_spawn_ripple(3, Color(1.0, 0.90, 0.44, 1.0), 1.54)
	ripples[0]["t"] = 0.14
	# Luminous golden harmonic motes blooming around the held notehead right on the judgment bar (never a trail of copies!)
	var p3 := _project(3, Z_JUDGE)["pos"] as Vector2
	var hold_sparks := [
		Vector2(-60, -14), Vector2(-42, -48), Vector2(-22, -26), Vector2(22, -56),
		Vector2(48, -20), Vector2(64, -8), Vector2(-48, -74), Vector2(36, -38),
		Vector2(-10, -76), Vector2(56, -46), Vector2(-66, -36), Vector2(12, -32),
	]
	for k in range(hold_sparks.size()):
		sparkles.append({
			"pos": p3 + hold_sparks[k],
			"vel": Vector2.ZERO,
			"t": 0.08 + float(k % 3) * 0.06,
			"dur": 0.86,
			"size": 3.4 + float(k % 3) * 1.25,
		})
	combo = 14
	judge_popups.clear()
	_overlay_draw.queue_redraw()
	if _top_fx_draw:
		_top_fx_draw.queue_redraw()

# Dedicated QA screenshot of a MISSED note: shows tarnished slipped note, muted dissonance pulse on
# the judgment bar, and unmistakable penguin recoil / startled musical reaction (zero neon!).
func setup_qa_miss_frame() -> void:
	qa_freeze_mode = true
	qa_hit_lane = -1
	song_time = 2.65
	notes.clear()
	ripples.clear()
	sparkles.clear()
	hit_bursts.clear()
	miss_pulses.clear()
	judge_popups.clear()
	active_holds = [-1, -1, -1, -1]
	lane_down = [false, false, false, false]
	lane_glow = [0.0, 0.0, 0.0, 0.0]
	lane_flash = [0.0, 0.0, 0.0, 0.0]
	lane_hold_glow = [0.0, 0.0, 0.0, 0.0]
	lane_miss_dim = [0.0, 0.92, 0.0, 0.0]
	# Context notes + the missed note slipping tarnished past the gold bar on Lane 1
	notes.append({"idx": 0, "hit_time": song_time + 1.18, "dur_sec": 0.3, "end_time": song_time + 1.48, "midi": 72, "lane": 0, "kind": "eighth", "state": "pending"})
	notes.append({"idx": 1, "hit_time": song_time - 0.10, "dur_sec": 0.3, "end_time": song_time + 0.20, "midi": 76, "lane": 1, "kind": "eighth", "state": "missed"})
	notes.append({"idx": 2, "hit_time": song_time + 0.64, "dur_sec": 0.6, "end_time": song_time + 1.24, "midi": 79, "lane": 2, "kind": "quarter", "state": "pending"})
	notes.append({"idx": 3, "hit_time": song_time + 0.34, "dur_sec": 1.20, "end_time": song_time + 1.54, "midi": 81, "lane": 3, "kind": "half", "state": "pending"})
	penguin_bounce = 0.0
	penguin_hit_pose = 0.0
	penguin_hit_lean = 0.0
	penguin_hold_pose = 0.0
	penguin_hold_lean = 0.0
	_spawn_miss_pulse(1)
	miss_pulses[0]["t"] = 0.12
	# Keep a clear, expressive recoil lean away from missed Lane 1 (set after _spawn_miss_pulse)
	penguin_miss_pose = 1.0
	penguin_miss_lean = -1.0
	penguin_miss_shake = 0.72
	combo = 0
	judge_popups.clear()
	_spawn_judge_popup(1, "漏掉", Color(0.94, 0.58, 0.44), 0)
	judge_popups[0]["t"] = 0.14
	_overlay_draw.queue_redraw()
	if _top_fx_draw:
		_top_fx_draw.queue_redraw()

func _on_overlay_draw() -> void:
	var c := _overlay_draw

	# 0. Warm silky band-free overhead concert spotlight matching play-approved.jpg
	# Centered warmly around the penguin and upper stage floor so inner score lanes stay warm tan without clipping
	var spot_alpha := 0.15 + penguin_hit_pose * 0.16 + penguin_hold_pose * 0.09 - penguin_miss_pose * 0.10
	ConcertUI.draw_stage_spotlight(c, Vector2(VP_X, 344.0), 390.0, 195.0, clampf(spot_alpha, 0.06, 0.36))

	# 1. Performing elegant gentleman penguin standing behind the 4 perspective lanes (wearing player's costumes!)
	_draw_stage_penguin(c)

	# 2. Glowing gold judgment bar across all 4 lanes near the front edge
	_draw_gold_judgment_line(c)

	# 3. Concentric golden floor ripples, active hold resonance, hit flares & miss pulses
	_draw_ripples(c)
	_draw_active_hold_nodes(c)
	_draw_hit_bursts(c)
	_draw_miss_pulses(c)

	# 4. Depth-sort and draw ALL solid 3D golden notes (short & long) from far to near!
	# Long notes reuse the exact dimensional note_quarter.png head & thick shaded stem + sculpted non-hook flag.
	var draw_list: Array[Dictionary] = []
	for n in notes:
		var st: String = str(n["state"])
		if st == "done":
			continue
		var dt := float(n["hit_time"]) - song_time
		if st == "holding":
			dt = 0.0
		elif st == "missed":
			if dt < -0.22 or dt > 0.05:
				continue
		else:
			if dt > APPROACH_SEC + 0.08 or dt < -0.26:
				continue
		var z := _time_to_z(dt)
		draw_list.append({"note": n, "z": z, "dt": dt})

	draw_list.sort_custom(func(a, b): return a["z"] > b["z"])
	for item in draw_list:
		var n: Dictionary = item["note"]
		if str(n["kind"]) == "half":
			_draw_golden_long_note(c, n, float(item["z"]), float(item["dt"]))
		else:
			_draw_golden_note(c, n, float(item["z"]), float(item["dt"]))

func _on_top_fx_draw() -> void:
	var c := _top_fx_draw
	# 4b. Foreground acoustic resonance vibration arcs cradling actively HELD long notes (clearly visible over illuminated lanes!)
	for i in range(4):
		if active_holds[i] < 0 and lane_hold_glow[i] < 0.15:
			continue
		var strength: float = maxf(lane_hold_glow[i], 1.0 if active_holds[i] >= 0 else 0.0)
		var center := _project(i, Z_JUDGE)["pos"] as Vector2
		var pulse := 0.94 + 0.06 * sin(penguin_sway_t * 10.0)
		var head_mid := center + Vector2(-8.0, -21.0)
		for side in [-1.0, 1.0]:
			var base_a := PI if side < 0.0 else 0.0
			for arc_i in range(2):
				var rr := (46.0 + float(arc_i) * 19.0) * pulse
				var aa := (0.96 - float(arc_i) * 0.24) * strength
				c.draw_arc(head_mid, rr, base_a - 0.58, base_a + 0.58, 22, Color(0.28, 0.14, 0.02, aa * 0.52), 7.0, true)
				c.draw_arc(head_mid, rr, base_a - 0.58, base_a + 0.58, 22, Color(1.0, 0.80, 0.22, aa * 0.85), 4.4, true)
				c.draw_arc(head_mid, rr, base_a - 0.58, base_a + 0.58, 22, Color(1.0, 0.99, 0.86, aa), 2.2, true)

	# 5. Rising golden hit & hold sparkles (soft warm motes, never neon)
	for sp in sparkles:
		var prog: float = clampf(float(sp["t"]) / maxf(0.01, float(sp["dur"])), 0.0, 1.0)
		var alpha := (1.0 - prog) * 0.94
		var sz := float(sp["size"]) * (1.0 - prog * 0.30)
		ConcertUI.draw_smooth_glow(c, sp["pos"], sz * 3.2, sz * 3.2, Color(1.0, 0.80, 0.28, alpha * 0.55))
		c.draw_circle(sp["pos"], sz * 0.72, Color(1.0, 0.97, 0.82, alpha))

	# 6. Transient floating judgment word & combo number at each hit position (no fixed side display!)
	_draw_floating_judgments(c)

	# 7. Hover-only whisper exit in upper-left curtain shadow (invisible during normal play!)
	if _hover_exit:
		var f_reg := ConcertUI.font_regular()
		c.draw_string(f_reg, Vector2(26.0, 42.0), "‹ 退场", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.88, 0.64, 0.88))

# Briefly float the judgment word (完美/良好/偏差/漏掉) and current combo number directly at the hit position,
# then gently rise and fade (unboxed warm concert-program lettering, zero fixed side HUD, zero neon).
func _draw_floating_judgments(c: CanvasItem) -> void:
	if judge_popups.is_empty():
		return
	var f_disp := ConcertUI.font_display()
	var f_bold := ConcertUI.font_bold()

	for jp in judge_popups:
		var dur := maxf(0.01, float(jp["dur"]))
		var prog := clampf(float(jp["t"]) / dur, 0.0, 1.0)
		var rise := (1.0 - pow(1.0 - prog, 2.2)) * 46.0
		var alpha := 1.0 if prog < 0.45 else clampf(1.0 - (prog - 0.45) / 0.55, 0.0, 1.0)
		alpha = pow(alpha, 1.25)
		if alpha <= 0.01:
			continue

		var pt: Vector2 = jp["pos"]
		var lane_idx: int = int(jp["lane"])
		var text: String = str(jp["text"])
		var col: Color = jp["col"]
		var cval: int = int(jp["combo"])

		# Anchor directly over the struck lane's hit position, tracking the lane's perspective centerline as it rises
		var jy := pt.y - 178.0 - rise
		var z_at_y := CAM_FOCAL / maxf(80.0, jy - VP_Y)
		var cx := VP_X + float(LANE_CENTERS_W[lane_idx]) / z_at_y

		# Soft unboxed dark-mahogany shadow cushion so gilt lettering stays crystal-clear over sunlit parchment
		var glow_y := jy + (5.0 if cval > 0 else -11.0)
		var glow_ry := 44.0 if cval > 0 else 28.0
		ConcertUI.draw_smooth_glow(c, Vector2(cx, glow_y), 84.0, glow_ry, Color(0.04, 0.016, 0.003, alpha * 0.78))

		# Judgment word (完美 / 良好 / 偏差 / 漏掉) with crisp espresso letterpress halo & warm gilt face
		var jfs := 36
		var jtrk := 5.0
		var jw := ConcertUI.tracked_width(f_bold, text, jfs, jtrk)
		var jx := cx - jw * 0.5

		# Delicate engraved flanking hairlines framing the floating judgment word cleanly inside the lane
		var ry := jy - 11.5
		var rule_col := Color(col.r, col.g, col.b, alpha * 0.82)
		var rule_sh := Color(0.04, 0.015, 0.004, alpha * 0.78)
		for side_v in [-1.0, 1.0]:
			var side_dir: float = float(side_v)
			var x_in: float = (jx - 8.0) if side_dir < 0.0 else (jx + jw + 8.0)
			var x_out: float = x_in + side_dir * 14.0
			c.draw_line(Vector2(x_in, ry + 1.4), Vector2(x_out, ry + 1.4), rule_sh, 2.8, true)
			c.draw_line(Vector2(x_in, ry), Vector2(x_out, ry), rule_col, 1.15, true)
			c.draw_circle(Vector2(x_in, ry), 1.45, Color(col.r, col.g, col.b, alpha * 0.96))

		# Crisp espresso outline halo + drop shadow + gilded highlight
		var halo_col := Color(0.045, 0.018, 0.004, alpha * 0.88)
		for off in [Vector2(-1.5, 0.0), Vector2(1.5, 0.0), Vector2(0.0, -1.5), Vector2(0.0, 1.5), Vector2(1.8, 2.8)]:
			ConcertUI.draw_tracked_string(c, f_bold, Vector2(jx, jy) + off, text, jfs, halo_col, jtrk)
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(jx + 0.6, jy + 1.1), text, jfs, Color(0.42, 0.22, 0.04, alpha * 0.90), jtrk)
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(jx, jy), text, jfs, Color(col.r, col.g, col.b, alpha), jtrk)
		ConcertUI.draw_tracked_string(c, f_bold, Vector2(jx, jy - 0.8), text, jfs, Color(1.0, 0.99, 0.90, alpha * 0.45), jtrk)

		# Current combo number floating right beneath the judgment word at the hit position
		if cval > 0:
			var num_str := str(cval)
			var num_fs := 30
			var num_trk := 1.8
			var lbl := "连击"
			var lbl_fs := 15
			var lbl_trk := 2.6
			var nw := ConcertUI.tracked_width(f_disp, num_str, num_fs, num_trk)
			var lw := ConcertUI.tracked_width(f_bold, lbl, lbl_fs, lbl_trk)
			var gap := 7.0
			var total_w := nw + gap + lw
			var sx := cx - total_w * 0.5
			var cy := jy + 31.0

			for off in [Vector2(-1.4, 0.0), Vector2(1.4, 0.0), Vector2(0.0, -1.4), Vector2(0.0, 1.4), Vector2(1.6, 2.6)]:
				ConcertUI.draw_tracked_string(c, f_disp, Vector2(sx, cy) + off, num_str, num_fs, halo_col, num_trk)
				ConcertUI.draw_tracked_string(c, f_bold, Vector2(sx + nw + gap, cy - 2.0) + off, lbl, lbl_fs, halo_col, lbl_trk)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(sx + 0.6, cy + 1.0), num_str, num_fs, Color(0.46, 0.25, 0.04, alpha * 0.92), num_trk)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(sx, cy), num_str, num_fs, Color(1.0, 0.95, 0.58, alpha), num_trk)
			ConcertUI.draw_tracked_string(c, f_disp, Vector2(sx, cy - 0.7), num_str, num_fs, Color(1.0, 0.99, 0.90, alpha * 0.40), num_trk)
			ConcertUI.draw_tracked_string(c, f_bold, Vector2(sx + nw + gap, cy - 2.0), lbl, lbl_fs, Color(1.0, 0.97, 0.84, alpha * 0.98), lbl_trk)

# Draw a dimensional 3D golden long note directly from the real note_quarter.png artwork
# (note_long_head.png + perspective-sliced note_long_stem.png + sculpted non-hook note_long_flag.png):
# - Plump tilted 3D oval head at the near (judgment-line) end
# - Stem as thick and shaded as the short-note stems (with crisp dark-bronze 3D right side edge!)
#   running up the perspective lane so its length clearly shows duration
# - Sculpted 3D cast-gold flag at the far end sweeping cleanly outward-right (never curling into a hook!)
# - When held: ONE dimensional note glowing warmly on the judgment bar while its own thick shaded stem
#   still runs up the lane showing remaining duration.
func _draw_golden_long_note(c: CanvasItem, note: Dictionary, z_near: float, dt: float) -> void:
	if _tex_long_head == null or _tex_long_stem == null or _tex_long_flag == null:
		_draw_golden_note(c, note, z_near, dt)
		return

	var lane := int(note["lane"])
	var st: String = str(note["state"])
	var is_holding: bool = (st == "holding")
	var is_missed: bool = (st == "missed")

	var proj_near := _project(lane, z_near)
	var base_near: Vector2 = proj_near["pos"]
	var sc_near: float = float(proj_near["scale"])

	var dt_end := clampf(float(note["end_time"]) - song_time, dt + 0.14, APPROACH_SEC + 0.04)
	var z_far := _time_to_z(dt_end)
	var proj_far := _project(lane, z_far)
	var base_far: Vector2 = proj_far["pos"]
	var sc_far: float = float(proj_far["scale"])

	var alpha := 1.0
	if is_missed:
		alpha = clampf(1.0 - maxf(0.0, -dt - 0.08) / 0.24, 0.78, 0.96)
	elif dt > APPROACH_SEC - 0.10:
		alpha = clampf((APPROACH_SEC + 0.04 - dt) / 0.14, 0.0, 1.0)
	elif dt < -0.14:
		alpha = clampf(1.0 - (-dt - 0.14) / 0.12, 0.0, 1.0)

	# Scale long note cleanly to the short-note scale and stand it strictly UPRIGHT (zero slant, no shrinking short notes!)
	var hold_scale := (1.03 + 0.012 * sin(penguin_sway_t * 10.0)) if is_holding else 1.0
	var px_near := (94.0 / 280.0) * sc_near * hold_scale
	var lift_y := (-5.0 * sc_near) if is_holding else 0.0

	# Exact rect for note_long_head.png (123 x 106, real note_quarter.png plump tilted 3D oval head)
	# Positioned slightly left inside the lane so the entire upright stem + open flag sit cleanly inside the sheet paper.
	var head_w := 123.0 * px_near
	var head_h := 106.0 * px_near
	var head_rect := Rect2(
		base_near.x - head_w * 0.68,
		base_near.y + 9.0 * sc_near + lift_y - head_h,
		head_w,
		head_h
	)

	# Strictly upright, parallel-edged dimensional stem anchored flush inside the right shoulder of the oval head
	# (never widened; narrower than quarter-note stem and matching short-note scale).
	var hw_bot := 17.5 * px_near
	var hw_top := 17.5 * px_near
	var stem_bot := Vector2(head_rect.position.x + 100.0 * px_near, head_rect.position.y + 38.0 * px_near)

	# Upright stem height reflects remaining duration while staying firmly at the short-note scale
	var rem_dur := clampf(float(note["end_time"]) - maxf(song_time, float(note["hit_time"])), 0.12, 2.0)
	var total_h := (110.0 + rem_dur * 16.0) * sc_near * hold_scale
	var head_bottom_y := head_rect.end.y
	var stem_top := Vector2(stem_bot.x, head_bottom_y - total_h)

	# Match untouched open downward-curving flag collar (x=3..41, half-width=19.0px) seamlessly to stem top
	var collar_px := hw_top / 19.0
	var flag_px_y := collar_px * 0.92

	# Guarantee clean readable upright stem even in the final 0.15s of a hold
	var u_dir := Vector2(0.0, -1.0) # strictly upright
	var n_dir := Vector2(1.0, 0.0)  # horizontal right across stem
	var min_stem_len := maxf(48.0 * sc_near, 96.0 * flag_px_y)
	if (stem_bot.y - stem_top.y) < min_stem_len:
		stem_top.y = stem_bot.y - min_stem_len

	# 1. Grounded dark contact shadow on the parchment floor beneath the plump oval head
	var head_foot_x := head_rect.position.x + head_w * 0.48
	ConcertUI.draw_soft_ellipse_shadow(c, Vector2(head_foot_x, base_near.y + 5.0 * sc_near), 30.0 * sc_near, 9.5 * sc_near, 0.82 * alpha)

	# 2. Warm golden acoustic halo behind the plump head & upright stem when near or actively HELD!
	var near_factor := 0.0 if is_missed else clampf(1.0 - absf(dt) / 0.34, 0.0, 1.0)
	if is_holding:
		near_factor = 1.0
	if near_factor > 0.05 and not is_missed:
		var pulse := 0.90 + 0.10 * sin(penguin_sway_t * 10.0)
		var head_ctr := Vector2(head_rect.position.x + head_w * 0.48, head_rect.position.y + head_h * 0.62)
		var hr := (84.0 if is_holding else 50.0) * sc_near * pulse
		ConcertUI.draw_smooth_glow(
			c,
			head_ctr,
			hr,
			hr * 0.74,
			Color(1.0, 0.84, 0.30, near_factor * (0.76 if is_holding else 0.34) * alpha)
		)
		if is_holding:
			for gi in range(5):
				var gt := float(gi + 1) / 6.5
				var gp := stem_bot.lerp(stem_top, gt)
				var gr := lerpf(32.0 * sc_near, 20.0 * sc_near, gt) * pulse
				ConcertUI.draw_smooth_glow(c, gp, gr, gr * 0.82, Color(1.0, 0.78, 0.22, (0.30 - gt * 0.12) * alpha))

	# 3. Exact burnished gold modulation matched to short notes (Color(0.96, 0.88, 0.76))!
	# Missed notes stay the exact same golden note (never dark copper!).
	var mod := Color(0.96, 0.88, 0.76, alpha)
	if is_holding:
		var shimmer := 0.5 + 0.5 * sin(penguin_sway_t * 10.0)
		mod = Color(1.06 + 0.04 * shimmer, 0.96 + 0.04 * shimmer, 0.78 + 0.03 * shimmer, alpha)

	# 4. Draw ruler-straight UPRIGHT dimensional 3D golden stem matching short-note thickness & rounded side shading
	var segs := 12
	var stem_start := stem_bot - u_dir * (3.5 * px_near)
	var stem_end := stem_top - u_dir * (84.0 * flag_px_y)
	for k in range(segs):
		var t0 := float(k) / float(segs)
		var t1 := float(k + 1) / float(segs)
		var p0 := stem_start.lerp(stem_end, t0)
		var p1 := stem_start.lerp(stem_end, t1)
		var w0 := lerpf(hw_bot, hw_top, t0)
		var w1 := lerpf(hw_bot, hw_top, t1)
		var pad_u := u_dir * 0.65
		var pts := PackedVector2Array([
			p0 - n_dir * w0 - pad_u,
			p0 + n_dir * w0 - pad_u,
			p1 + n_dir * w1 + pad_u,
			p1 - n_dir * w1 + pad_u,
		])
		var v0 := 1.0 - t0
		var v1 := 1.0 - t1
		var uvs := PackedVector2Array([
			Vector2(0.0, v0),
			Vector2(1.0, v0),
			Vector2(1.0, v1),
			Vector2(0.0, v1),
		])
		var cols := PackedColorArray([mod, mod, mod, mod])
		c.draw_polygon(pts, cols, uvs, _tex_long_stem)

	# 5. Draw the untouched downward-curving open rounded-tip flag (note_long_flag.png, 180 x 250) purely UPRIGHT (zero shear!)
	var flag_x_ax := Vector2(collar_px, 0.0)
	var flag_y_ax := Vector2(0.0, flag_px_y)
	c.draw_set_transform_matrix(Transform2D(flag_x_ax, flag_y_ax, stem_top))
	c.draw_texture_rect(_tex_long_flag, Rect2(-22.0, -4.0, 180.0, 250.0), false, mod)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

	# 6. Draw plump tilted 3D oval head (exact note_quarter.png artwork!) fused cleanly over stem base
	c.draw_texture_rect(_tex_long_head, head_rect, false, mod)

func _draw_stage_penguin(c: CanvasItem) -> void:
	var base_tex := ConcertUI.penguin_tex(instrument)
	if base_tex == null:
		return
	var tex_sz := base_tex.get_size()
	var target_h := 340.0
	if instrument == "drum_kit" or instrument == "piano":
		target_h = 312.0
	var aspect := tex_sz.x / maxf(1.0, tex_sz.y)
	var target_w := target_h * aspect

	var hpose := clampf(penguin_hit_pose, 0.0, 1.0)
	var holdp := clampf(penguin_hold_pose, 0.0, 1.0)
	var mpose := clampf(penguin_miss_pose, 0.0, 1.0)

	var sway_x := sin(penguin_sway_t * 2.4) * 3.0
	sway_x += penguin_hit_lean * hpose * 86.0
	sway_x += penguin_hold_lean * holdp * 52.0
	# On miss: dramatic unmistakable recoil stagger off-center away from missed lane (clear of Lane 3's long note!)
	sway_x += (-penguin_miss_lean * 72.0 + sin(penguin_miss_shake * TAU * 2.5) * 9.0) * mpose

	# Big joyful airborne musical leap on hit, poised sustained lift on hold, deep startled squash-stumble on miss!
	var bounce_y := -hpose * 38.0 - holdp * 18.0 - mpose * 42.0
	var stretch_x := 1.0 - hpose * 0.04 + mpose * 0.24
	var stretch_y := 1.0 + hpose * 0.08 + holdp * 0.05 - mpose * 0.30

	var draw_w := target_w * stretch_x
	var draw_h := target_h * stretch_y
	var feet_y := 406.0
	var cx := VP_X + sway_x

	ConcertUI.draw_soft_ellipse_shadow(
		c,
		Vector2(VP_X + sway_x * 0.68, feet_y - 4.0),
		draw_w * 0.44 * (1.0 - hpose * 0.34 + mpose * 0.14),
		16.0 * (1.0 - hpose * 0.38),
		0.72 * (1.0 - hpose * 0.38)
	)

	# Delicate warm golden musical leap-air arcs beneath the penguin's airborne feet on a hit (cleanly above the score!)
	if hpose > 0.25:
		var leap_base := Vector2(cx - 4.0, feet_y - 34.0)
		for li in range(2):
			var lrx := 42.0 + float(li) * 20.0
			var lry := 9.0 + float(li) * 3.5
			var la := hpose * (0.70 - float(li) * 0.26)
			var lpts := PackedVector2Array()
			for k in range(21):
				var ang := deg_to_rad(18.0 + 144.0 * float(k) / 20.0)
				lpts.append(leap_base + Vector2(cos(ang) * lrx, sin(ang) * lry))
			c.draw_polyline(lpts, Color(1.0, 0.88, 0.44, la), 3.0 - float(li) * 0.8, true)

	# Silky warm golden rim light behind the penguin on a hit or sustained hold (never neon, never covers score!)
	var play_glow := maxf(hpose, holdp * 0.85)
	if play_glow > 0.06:
		var body := Vector2(cx, feet_y - draw_h * 0.54 + bounce_y)
		ConcertUI.draw_smooth_glow(c, body, 235.0, 225.0, Color(1.0, 0.84, 0.34, play_glow * 0.54))
		ConcertUI.draw_smooth_glow(c, body + Vector2(0, -22.0), 146.0, 148.0, Color(1.0, 0.96, 0.70, play_glow * 0.48))

	var origin := Vector2(cx, feet_y)
	var rot := penguin_hit_lean * hpose * 0.35 + penguin_hold_lean * holdp * 0.24 - penguin_miss_lean * mpose * 0.42
	c.draw_set_transform(origin, rot, Vector2.ONE)
	var rect := Rect2(-draw_w * 0.5, -draw_h + bounce_y, draw_w, draw_h)
	var prof := GameData.get_profile()
	var equipped: Array = prof.get("equipped_costumes", [])
	var pmod := Color(0.76, 0.68, 0.65, 1.0) if mpose > 0.2 else Color(1.0, 1.0, 1.0, 1.0)
	ConcertUI.draw_dressed_penguin(c, rect, instrument, equipped, pmod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Expressive musical cues radiating directly from the penguin's instrument / head (cleanly above the score!)
	var inst_tip := Vector2(cx - draw_w * 0.46, feet_y - draw_h * 0.68 + bounce_y)
	if instrument == "clarinet" or instrument == "cello" or instrument == "trombone" or instrument == "french_horn":
		inst_tip = Vector2(cx + draw_w * 0.44, feet_y - draw_h * 0.60 + bounce_y)

	# 1. HIT / HOLD musical sound-waves & gleaming golden notes blooming boldly out of the instrument
	if hpose > 0.08 or holdp > 0.08:
		var strength := maxf(hpose, holdp * 0.90)
		var wave_dir := -1.0 if inst_tip.x < cx else 1.0
		var base_ang := PI if wave_dir < 0.0 else 0.0
		# Soft golden acoustic glow right at instrument embouchure / bell
		ConcertUI.draw_smooth_glow(c, inst_tip, 68.0, 56.0, Color(1.0, 0.88, 0.44, strength * 0.56))
		# 4 crisp concentric golden acoustic sound-wave arcs
		var wave_cnt := 4 if hpose > 0.15 else 3
		for w_i in range(wave_cnt):
			var r_arc := 24.0 + float(w_i) * 22.0 + (1.0 - strength) * 10.0
			var a_arc := (0.96 - float(w_i) * 0.16) * strength
			c.draw_arc(inst_tip, r_arc, base_ang - 0.78, base_ang + 0.78, 24, Color(1.0, 0.78, 0.24, a_arc * 0.60), 5.6, true)
			c.draw_arc(inst_tip, r_arc, base_ang - 0.78, base_ang + 0.78, 24, Color(1.0, 0.97, 0.80, a_arc), 2.7, true)
		# Expressive triumphant leap-flourish motion arcs on the lifted side on a hit!
		if hpose > 0.2:
			var side_flourish := Vector2(cx + (146.0 if penguin_hit_lean < 0.0 else -146.0), feet_y - draw_h * 0.76 + bounce_y)
			var fdir := 1.0 if penguin_hit_lean < 0.0 else -1.0
			for fi in range(3):
				var fr := 20.0 + float(fi) * 16.0
				var fa := -0.40 if fdir > 0.0 else (PI - 0.40)
				c.draw_arc(side_flourish, fr, fa - 0.60, fa + 0.60, 18, Color(1.0, 0.88, 0.46, hpose * (0.86 - float(fi) * 0.20)), 3.0, true)
		# Gleaming golden musical notes blooming cleanly into the open concert air (never clipped at top, never over face!)
		if _tex_eighth and _tex_quarter:
			var note_Specs := [
				{"tex": _tex_eighth,  "off": Vector2(wave_dir * 62.0, -34.0), "h": 60.0, "rot": wave_dir * 0.18},
				{"tex": _tex_quarter, "off": Vector2(wave_dir * 124.0, -68.0), "h": 52.0, "rot": wave_dir * 0.26},
				{"tex": _tex_eighth,  "off": Vector2(wave_dir * 170.0, -14.0), "h": 46.0, "rot": wave_dir * 0.14},
			]
			var show_cnt := 3 if hpose > 0.15 else 2
			for k in range(show_cnt):
				var ns: Dictionary = note_Specs[k]
				var ntex: Texture2D = ns["tex"]
				var npos: Vector2 = inst_tip + ns["off"]
				var nh2: float = float(ns["h"]) * (0.90 + 0.16 * strength)
				var nw2: float = nh2 * (ntex.get_size().x / maxf(1.0, ntex.get_size().y))
				ConcertUI.draw_smooth_glow(c, npos, nh2 * 0.86, nh2 * 0.86, Color(1.0, 0.86, 0.36, strength * 0.46))
				c.draw_set_transform(npos, float(ns["rot"]), Vector2.ONE)
				c.draw_texture_rect(ntex, Rect2(-nw2 * 0.5, -nh2 * 0.5, nw2, nh2), false, Color(1.10, 1.0, 0.82, strength * 0.99))
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 2. MISS startled musical dissonance cue cleanly OUTSIDE the penguin's fedora & instrument (refined, unmistakable!)
	if mpose > 0.08:
		var recoil_side := 1.0 if penguin_miss_lean < 0.0 else -1.0
		var head_cue := Vector2(cx + recoil_side * 138.0, feet_y - draw_h * 0.94 + bounce_y)
		var dcol := Color(0.95, 0.52, 0.34, mpose * 0.99)
		var dglow := Color(0.76, 0.32, 0.18, mpose * 0.42)
		ConcertUI.draw_smooth_glow(c, head_cue + Vector2(recoil_side * 18.0, 4.0), 72.0, 58.0, dglow)
		# Crisp enlarged startled shock-burst rays outside the tilted fedora brim
		for tk in range(4):
			var tang := deg_to_rad(-68.0 + float(tk) * 26.0)
			var td := Vector2(cos(tang) * recoil_side, sin(tang))
			var p_a := head_cue + td * 12.0
			var p_b := head_cue + td * (56.0 if tk == 1 or tk == 2 else 46.0)
			c.draw_line(p_a, p_b, Color(0.12, 0.03, 0.01, mpose * 0.86), 7.4, true)
			c.draw_line(p_a, p_b, Color(1.0, 0.82, 0.62, mpose * 0.99), 3.8, true)
		# Bold triple stagger-recoil motion arcs cleanly OUTSIDE the recoiling shoulder so the flinch reads at a glance
		var sh_cue := Vector2(cx + recoil_side * 168.0, feet_y - draw_h * 0.50 + bounce_y)
		for ri in range(3):
			var rr := 22.0 + float(ri) * 16.0
			var ra := 0.0 if recoil_side > 0.0 else PI
			c.draw_arc(sh_cue, rr, ra - 0.56, ra + 0.56, 18, Color(0.14, 0.04, 0.02, mpose * 0.65), 5.6, true)
			c.draw_arc(sh_cue, rr, ra - 0.56, ra + 0.56, 18, Color(0.98, 0.74, 0.52, mpose * (0.90 - float(ri) * 0.18)), 3.0, true)
		# Bold wobbly dissonant sour-note wave (~) + crooked tarnished eighth-note tumbling off-pitch above the flute
		var wpts := PackedVector2Array()
		for k in range(25):
			var frac := float(k) / 24.0
			wpts.append(inst_tip + Vector2(-18.0 - frac * 116.0, -18.0 + frac * 16.0 + sin(frac * TAU * 2.5) * 12.5))
		c.draw_polyline(wpts, Color(0.14, 0.05, 0.02, mpose * 0.86), 7.6, true)
		c.draw_polyline(wpts, dcol, 4.0, true)
		if _tex_eighth:
			var mnote_pos := inst_tip + Vector2(-82.0, -76.0)
			ConcertUI.draw_smooth_glow(c, mnote_pos, 48.0, 48.0, Color(0.84, 0.56, 0.24, mpose * 0.36))
			c.draw_set_transform(mnote_pos, -0.32, Vector2.ONE)
			c.draw_texture_rect(_tex_eighth, Rect2(-26.0, -40.0, 52.0, 80.0), false, Color(0.96, 0.88, 0.76, mpose * 0.98))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_gold_judgment_line(c: CanvasItem) -> void:
	var lx := 118.0
	var rx := 1162.0
	var y := Y_JUDGE

	# Soft multi-layer rounded capsule golden floor reflection glow (matching play-approved.jpg)
	for layer in [[34.0, 0.13], [20.0, 0.28], [11.5, 0.54]]:
		var w: float = layer[0]
		var a: float = layer[1]
		var col := Color(1.0, 0.74, 0.20, a)
		c.draw_line(Vector2(lx, y), Vector2(rx, y), col, w, true)
		c.draw_circle(Vector2(lx, y), w * 0.5, col)
		c.draw_circle(Vector2(rx, y), w * 0.5, col)

	# Solid metallic gold bar with rounded capsule ends
	c.draw_line(Vector2(lx, y), Vector2(rx, y), Color(0.97, 0.76, 0.24, 0.98), 7.6, true)
	c.draw_circle(Vector2(lx, y), 3.8, Color(0.98, 0.80, 0.30, 0.98))
	c.draw_circle(Vector2(rx, y), 3.8, Color(0.98, 0.80, 0.30, 0.98))
	# Bright warm incandescent cream-gold core highlight
	c.draw_line(Vector2(lx + 1, y - 0.6), Vector2(rx - 1, y - 0.6), Color(1.0, 0.98, 0.86, 0.99), 2.8, true)

	# Luminous gold segment feedback on pressed / hit / held lanes, or muted dim segment on miss
	for i in range(4):
		var p_l: float = VP_X + (float(LANE_CENTERS_W[i]) - LANE_HALF_W) / Z_JUDGE
		var p_r: float = VP_X + (float(LANE_CENTERS_W[i]) + LANE_HALF_W) / Z_JUDGE
		var g: float = maxf(maxf(lane_glow[i], lane_flash[i]), lane_hold_glow[i])
		if g > 0.04:
			c.draw_line(Vector2(p_l, y), Vector2(p_r, y), Color(1.0, 0.88, 0.42, g * 0.58), 20.0, true)
			c.draw_line(Vector2(p_l, y), Vector2(p_r, y), Color(1.0, 0.99, 0.88, g * 0.96), 5.6, true)
		var md: float = lane_miss_dim[i]
		if md > 0.04:
			c.draw_line(Vector2(p_l + 8.0, y), Vector2(p_r - 8.0, y), Color(0.46, 0.19, 0.13, md * 0.76), 9.0, true)

func _draw_active_hold_nodes(c: CanvasItem) -> void:
	for i in range(4):
		if active_holds[i] < 0 and lane_hold_glow[i] < 0.08:
			continue
		var strength: float = maxf(lane_hold_glow[i], 1.0 if active_holds[i] >= 0 else 0.0)
		var center := _project(i, Z_JUDGE)["pos"] as Vector2
		var pulse := 0.92 + 0.08 * sin(penguin_sway_t * 10.0)

		# 1. Silky warm golden acoustic energy pool on the judgment bar (perspective ellipse, zero hard edges!)
		ConcertUI.draw_smooth_glow(c, center, 118.0 * pulse, 42.0 * pulse, Color(1.0, 0.82, 0.30, 0.62 * strength))
		ConcertUI.draw_smooth_glow(c, center, 64.0 * pulse, 24.0 * pulse, Color(1.0, 0.96, 0.74, 0.78 * strength))

		# 2. Concentric expanding golden acoustic hold rings on the floor (unmistakably HELD!)
		for ring in range(4):
			var phase := fmod(penguin_sway_t * 1.1 + float(ring) * 0.25, 1.0)
			var rx := 24.0 + phase * 94.0
			var ry := rx * 0.33
			var alpha := (1.0 - phase * 0.78) * 0.94 * strength
			var rpts := PackedVector2Array()
			for k in range(41):
				var ang := TAU * float(k) / 40.0
				rpts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
			c.draw_polyline(rpts, Color(1.0, 0.78, 0.24, alpha * 0.50), 5.2, true)
			c.draw_polyline(rpts, Color(1.0, 0.96, 0.74, alpha), 2.4, true)

		# 3. Warm incandescent horizontal resonance glint anchored on the gold judgment bar right under the held head
		var gw := 124.0 * pulse
		c.draw_line(center - Vector2(gw, 0.0), center + Vector2(gw, 0.0), Color(1.0, 0.84, 0.30, 0.62 * strength), 13.0, true)
		c.draw_line(center - Vector2(gw * 0.90, 0.0), center + Vector2(gw * 0.90, 0.0), Color(1.0, 0.99, 0.88, 0.98 * strength), 4.2, true)

func _draw_hit_bursts(c: CanvasItem) -> void:
	for hb in hit_bursts:
		var prog: float = clampf(float(hb["t"]) / maxf(0.01, float(hb["dur"])), 0.0, 1.0)
		var center: Vector2 = hb["pos"]
		var str_v: float = float(hb["strength"])
		var fade := pow(1.0 - prog, 1.3)

		# Silky perspective-squashed golden floor bloom right on the judgment bar (NEVER a flat round sticker!)
		ConcertUI.draw_smooth_glow(c, center, (132.0 + prog * 48.0) * str_v, (46.0 + prog * 18.0) * str_v, Color(1.0, 0.80, 0.28, 0.68 * fade))
		ConcertUI.draw_smooth_glow(c, center + Vector2(0, -14.0), (62.0 + prog * 24.0) * str_v, (44.0 + prog * 18.0) * str_v, Color(1.0, 0.96, 0.76, 0.86 * fade))

		# Delicate sculpted golden orchestral flare rays fanning UPWARD above the judgment bar (NOT arcade neon)
		var ray_len := (84.0 + prog * 88.0) * str_v
		for ang_deg in [-164.0, -144.0, -122.0, -104.0, -90.0, -76.0, -58.0, -36.0, -16.0]:
			var ang := deg_to_rad(ang_deg)
			var dir := Vector2(cos(ang), sin(ang) * 0.90)
			var len_mul := 1.18 if absf(ang_deg + 90.0) < 20.0 else 0.90
			var r_inner := center + dir * (12.0 + prog * 14.0)
			var r_outer := center + dir * (ray_len * len_mul)
			c.draw_line(r_inner, r_outer, Color(1.0, 0.80, 0.26, 0.56 * fade), 6.0, true)
			c.draw_line(r_inner, r_outer, Color(1.0, 0.98, 0.86, 0.96 * fade), 2.4, true)

		# Crisp incandescent horizontal glint racing along the brass judgment bar
		var glint_w := (118.0 + prog * 68.0) * str_v
		c.draw_line(center - Vector2(glint_w, 0), center + Vector2(glint_w, 0), Color(1.0, 0.86, 0.36, 0.62 * fade), 9.0, true)
		c.draw_line(center - Vector2(glint_w * 0.92, 0), center + Vector2(glint_w * 0.92, 0), Color(1.0, 0.99, 0.88, 0.98 * fade), 3.6, true)

func _draw_miss_pulses(c: CanvasItem) -> void:
	for mp in miss_pulses:
		var prog: float = clampf(float(mp["t"]) / maxf(0.01, float(mp["dur"])), 0.0, 1.0)
		var center: Vector2 = mp["pos"]
		var fade := pow(1.0 - prog, 1.15)
		# Muted warm-terracotta dissonance pool & dual ripples on the floor (refined, never neon red!)
		ConcertUI.draw_smooth_glow(c, center, 86.0, 30.0, Color(0.64, 0.24, 0.16, 0.42 * fade))
		for ring in range(2):
			var rx := 26.0 + prog * 54.0 + float(ring) * 26.0
			var ry := rx * 0.33
			var pts := PackedVector2Array()
			for k in range(37):
				var ang := TAU * float(k) / 36.0
				# Slight jagged dissonance perturbation in the ring
				var wob := 1.0 + 0.035 * sin(ang * 7.0)
				pts.append(center + Vector2(cos(ang) * rx * wob, sin(ang) * ry * wob))
			c.draw_polyline(pts, Color(0.24, 0.08, 0.05, 0.55 * fade), 4.8, true)
			c.draw_polyline(pts, Color(0.84, 0.38, 0.26, 0.86 * fade * (1.0 - float(ring) * 0.25)), 2.4, true)

func _draw_ripples(c: CanvasItem) -> void:
	for rp in ripples:
		var prog: float = clampf(float(rp["t"]) / maxf(0.01, float(rp["dur"])), 0.0, 1.0)
		var center: Vector2 = rp["pos"]
		var col: Color = rp["col"]
		var str_v: float = float(rp["strength"])
		ConcertUI.draw_smooth_glow(c, center, 92.0 * str_v, 32.0 * str_v, Color(1.0, 0.84, 0.32, (1.0 - prog) * 0.48 * col.a))

		for ring in range(5):
			var r_prog := clampf(prog * 1.25 - float(ring) * 0.13, 0.0, 1.0)
			if r_prog <= 0.01:
				continue
			var rx := (22.0 + r_prog * 102.0) * str_v
			var ry := rx * 0.33
			var alpha := (1.0 - r_prog * 0.72) * (1.0 - float(ring) * 0.12) * col.a
			var pts := PackedVector2Array()
			for k in range(41):
				var ang := TAU * float(k) / 40.0
				pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
			c.draw_polyline(pts, Color(1.0, 0.78, 0.24, alpha * 0.52), 5.6, true)
			c.draw_polyline(pts, Color(1.0, 0.96, 0.70, alpha * 0.98), 2.3, true)

func _draw_golden_note(c: CanvasItem, note: Dictionary, z: float, dt: float) -> void:
	var lane := int(note["lane"])
	var proj := _project(lane, z)
	var base_pos: Vector2 = proj["pos"]
	var sc: float = float(proj["scale"])

	var st: String = str(note["state"])
	var is_missed: bool = (st == "missed")
	var is_qa_hit: bool = (qa_hit_lane == lane and absf(dt) < 0.08)

	var tex: Texture2D = _tex_quarter
	var base_h := 138.0
	var head_offset_x := 0.06
	match note["kind"]:
		"eighth":
			tex = _tex_eighth
			base_h = 144.0
			head_offset_x = 0.12
		"quarter":
			tex = _tex_quarter
			base_h = 138.0
			head_offset_x = 0.06

	if tex == null:
		return

	# Keep notes 100% SOLID opaque as they travel (brief 0.10s fade-in only right at far horizon!)
	var alpha := 1.0
	if is_missed:
		alpha = clampf(1.0 - maxf(0.0, -dt - 0.14) / 0.14, 0.88, 1.0)
	elif dt > APPROACH_SEC - 0.10:
		alpha = clampf((APPROACH_SEC + 0.04 - dt) / 0.14, 0.0, 1.0)
	elif dt < -0.14:
		alpha = clampf(1.0 - (-dt - 0.14) / 0.12, 0.0, 1.0)

	var tsz := tex.get_size()
	var hit_scale := 1.14 if is_qa_hit else 1.0
	var nh := base_h * sc * hit_scale
	var nw := nh * (tsz.x / maxf(1.0, tsz.y))
	var lift_y := (-4.0 * sc) if is_qa_hit else 0.0

	var draw_rect := Rect2(
		base_pos.x - nw * (0.5 - head_offset_x),
		base_pos.y - nh + 10.0 * sc + lift_y,
		nw,
		nh
	)

	# Grounded dark contact shadow on the parchment floor right beneath the notehead!
	ConcertUI.draw_soft_ellipse_shadow(c, base_pos + Vector2(2.0 * sc, 5.0 * sc), 36.0 * sc, 11.5 * sc, 0.82 * alpha)

	# Silky warm golden halo when close to or hit on the gold judgment line
	if not is_missed:
		var near_factor := clampf(1.0 - absf(dt) / 0.34, 0.0, 1.0)
		if is_qa_hit:
			near_factor = 1.0
		if near_factor > 0.05:
			var hr := (78.0 if is_qa_hit else 52.0) * sc
			ConcertUI.draw_smooth_glow(
				c,
				base_pos + Vector2(0, -nh * 0.20 + lift_y),
				hr,
				hr * 0.74,
				Color(1.0, 0.86, 0.34, near_factor * (0.68 if is_qa_hit else 0.32) * alpha)
			)

	# Rich burnished gold tint matched to play-approved.jpg; luminous incandescent gold on hit;
	# missed notes stay the exact same golden note and shape (never dark copper or tilted into a hook!).
	var mod := Color(0.96, 0.88, 0.76, alpha)
	if is_qa_hit:
		mod = Color(1.26, 1.15, 0.92, alpha)

	c.draw_texture_rect(tex, draw_rect, false, mod)

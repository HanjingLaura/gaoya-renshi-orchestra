extends Node

# godot --headless --path godot res://tests/play_screen_test.tscn
# Use the same chart, judgment, input and result code as a live performance.
var play
var failures := 0
var check_count := 0

func check(condition: bool, detail: String) -> void:
	check_count += 1
	if not condition:
		failures += 1
		push_error("Rhythm regression: " + detail)

func _ready() -> void:
	var save_path := "user://play-test-%d.json" % OS.get_process_id()
	GameData.set_save_path_override(save_path)
	GameData.accounts.clear()
	GameData.current_user = ""
	GameData.register_account("节奏测试", "", "flute")
	AudioSynth.set_muted(true, false)
	play = load("res://scripts/PlayScreen.gd").new()
	play.setup(0, "flute")
	add_child(play)
	play.set_process(false)

	_test_geometry()
	_test_combo()
	_test_holds()
	_test_pause()
	await _test_events()
	_test_modes_and_chords()
	_test_v22_modifiers_and_cal()
	_test_tracks()
	await _test_results()
	_test_v30_trill_gliss_and_relay()
	await _test_demo()
	await _test_themes()

	AudioSynth.stop_all_voices()
	# Let the native audio mixer drain the last rapid sequence of test notes.
	for frame in 12:
		await get_tree().process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Rhythm checks: %d, failures: %d" % [check_count, failures])
	get_tree().quit(1 if failures else 0)

func _test_geometry() -> void:
	check(play._classify_delta(0.095) == "perfect", "perfect upper edge")
	check(play._classify_delta(0.096) == "good", "good lower edge")
	check(play._classify_delta(0.175) == "good", "good upper edge")
	check(play._classify_delta(0.176) == "offset", "off lower edge")
	play._restart_song()
	_tap(0, -0.266)
	check(play.total_judged == 0 and play.notes[0].state == "pending", "early input outside the window leaves note playable")
	_tap(0, 0.265)
	check(play.counts.offset == 1 and play.notes[0].state == "done", "last millisecond of OFF window")
	for speed in [0.75, 1.0, 1.6]:
		play._scroll_speed = speed
		for lane in range(4):
			var center: Vector2 = play._lane_at(lane, play._note_y(0.0))
			check(is_equal_approx(center.y, play.Y_JUDGE), "hit at the judgment line")
			for dt in [-0.25, 0.0, 0.35, 1.0]:
				var pos: Vector2 = play._lane_at(lane, play._note_y(dt))
				check(play._screen_pos_to_lane(pos) == lane, "touch matches projected lane")
			check(play._note_y(0.35) < center.y and play._note_y(-0.09) > center.y, "approach direction")
	check(play._screen_pos_to_lane(Vector2(5, 5)) == -1, "HUD is outside the track")
	check(play._screen_pos_to_lane(Vector2(12, 665)) == 0, "left thumb margin")
	check(play._screen_pos_to_lane(Vector2(1270, 665)) == 3, "right thumb margin")
	play._scroll_speed = 1.0

func _tap(i: int, dt: float = 0.0, tail_dt: float = 0.0) -> void:
	var n: Dictionary = play.notes[i]
	var lane := int(n.lane)
	play.song_time = float(n.hit_time) + dt
	play._add_lane_source(lane, "finger")
	if n.kind == "half":
		play.song_time = float(n.end_time) + tail_dt
	play._remove_lane_source(lane, "finger")

func _test_combo() -> void:
	play._restart_song()
	for i in range(11):
		_tap(i)
	check(play.combo == 11 and play.fever_hits == 0, "before FEVER")
	check(play._effects.hits.size() == 4, "successful heads retain at most three links")
	var last := Vector2(play._effects.hits[-1].x, play._effects.hits[-1].y)
	check(last.is_equal_approx(play._lane_at(play.notes[10].lane, play.Y_JUDGE)), "chain ends on the exact receptor")
	var before: int = play.score
	_tap(11)
	check(play.score == before + (300 + 12 * 12) * 1.5, "12th hit receives FEVER bonus")
	check(play.fever_hits == 1 and play.fever_bonus == 222, "FEVER attribution")
	before = play.score
	_tap(12, -0.11)
	check(play.score == before + (200 + 13 * 12) * 1.5, "good keeps FEVER active")
	_tap(13, 0.24)
	check(play.combo == 0 and play.counts.offset == 1, "off breaks FEVER")
	check(play._effects.hits.is_empty(), "off clears the hit trace")
	check(play.total_judged == 14 and play.max_combo == 13, "no additional tail judgments")
	play.song_time = float(play.notes[14].hit_time) + 0.266
	play._advance_chart()
	check(play.counts.miss == 1 and play.total_judged == 15, "miss once at end of window")
	play._advance_chart()
	check(play.counts.miss == 1, "a missed note stays missed")

func _test_holds() -> void:
	for pair in [[-0.7, 0], [-0.30, 60], [-0.22, 140], [-0.15, 180], [0.0, 180], [0.15, 180], [0.30, 140], [0.31, 100]]:
		play._restart_song()
		var n: Dictionary = play.notes[6]
		play.song_time = n.hit_time
		play._add_lane_source(2, "key")
		play._add_lane_source(2, "touch")
		play._remove_lane_source(2, "key")
		check(n.state == "holding" and play.total_judged == 1, "separate inputs do not steal a held note")
		play.song_time = float(n.end_time) + float(pair[0])
		play._remove_lane_source(2, "touch")
		check(play.score == 312 + int(pair[1]), "hold tail score %.2f" % pair[0])
		check(n.state == "done" and play.total_judged == 1, "tail does not increment the count")
		var broken: bool = pair[0] < -0.22
		check(play.broken_holds == int(broken) and play.combo == int(not broken), "early release state")
		check(is_equal_approx(play._get_accuracy(), 65.0 if broken else 100.0), "hold accuracy")
		check(play._effects.hits.size() == int(not broken), "a tail never creates an extra link")

func _test_pause() -> void:
	play._restart_song()
	var n: Dictionary = play.notes[6]
	play.song_time = n.hit_time
	play._add_lane_source(2, "finger")
	play._set_paused(true)
	check(play.paused and play.active_holds[2] == 6 and not play.lane_down[2], "pause suspends the active note")
	play._set_paused(false)
	play._add_lane_source(2, "finger")
	play._end_countdown()
	check(play.lane_down[2] and play.total_judged == 1, "re-grab during resume countdown")
	play.song_time = n.end_time
	play._remove_lane_source(2, "finger")
	check(play.score == 492, "resume cannot award a second head")
	play._restart_song()
	play.song_time = play.notes[6].hit_time
	play._add_lane_source(2, "finger")
	play._set_paused(true)
	play._set_paused(false)
	play._end_countdown()
	check(play.broken_holds == 1 and play.combo == 0, "resuming without re-grabbing the hold breaks the streak")
	play._restart_song()
	check(play.total_judged == 0 and play.score == 0 and play.fever_hits == 0, "restart resets the score")
	check(play.active_holds == [-1, -1, -1, -1] and play.hit_bursts.is_empty(), "restart resets visual state")

func _send_key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = down
	get_viewport().push_input(event, true)

func _send_touch(id: int, pos: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = pos
	event.pressed = down
	get_viewport().push_input(event, true)

func _capture(name: String) -> void:
	if "--capture-play" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://qa")
	DirAccess.make_dir_recursive_absolute(folder)
	var img := get_viewport().get_texture().get_image()
	img.save_png(folder + "/" + name + ".png")

func _test_events() -> void:
	play._restart_song()
	await get_tree().process_frame
	play._audio_offset_ms = 120
	play._start_usec = Time.get_ticks_usec() - roundi((float(play.notes[0].hit_time) + 0.12) * 1000000.0)
	_send_key(KEY_D, true)
	_send_key(KEY_1, true)
	_send_key(KEY_1, false)
	check(play.lane_down[0] and play.counts.perfect == 1, "keyboard events apply calibration once")
	_send_key(KEY_D, false)
	check(not play.lane_down[0], "final key release")
	play._start_usec = Time.get_ticks_usec() - roundi((float(play.notes[1].hit_time) + 0.12) * 1000000.0)
	_send_touch(0, play._lane_at(0, play.Y_JUDGE), true)
	_send_touch(1, play._lane_at(1, play.Y_JUDGE), true)
	check(play.lane_down[0] and play.lane_down[1] and play.counts.perfect == 2, "multitouch enters the correct lanes")
	_send_touch(0, Vector2(20, 60), false)
	check(not play.lane_down[0] and play.lane_down[1], "touch released over HUD")
	_send_touch(1, Vector2(40, 10), false)
	var fourth: Dictionary = play.notes[3]
	var key := int(play.LANE_KEYS[int(fourth.lane)])
	play._start_usec = Time.get_ticks_usec() - roundi((float(fourth.hit_time) + 0.12) * 1000000.0)
	_send_key(key, true)
	check(play.counts.miss == 1 and play.combo == 1, "a skipped frame resolves the expired miss before a new hit")
	_send_key(key, false)
	play._restart_song()
	play._start_usec = Time.get_ticks_usec() - 1020000
	play._process(0.016)
	await _capture("ready")
	_send_key(KEY_ESCAPE, true)
	_send_key(KEY_ESCAPE, false)
	check(play.paused and play._pause_modal.visible, "Esc pauses via viewport")
	await _capture("pause")
	_send_key(KEY_ESCAPE, true)
	_send_key(KEY_ESCAPE, false)
	check(not play.paused and play._resume_until > 0, "Esc starts countdown")
	play._process(0.016)
	await _capture("resume")
	play._restart_song()
	play._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(play.paused, "focus loss pauses the game")
	play._restart_song()

func _test_modes_and_chords() -> void:
	play.setup(0, "flute", false, "practice")
	check(is_equal_approx(play.sec_per_beat, 60.0 / 104.0 / 0.75), "practice tempo")
	check(play._win_perfect() == 0.095 and play._win_good() == 0.175 and play._win_offset() == 0.265, "practice windows")
	_tap(0, -0.03)
	check(play._judgments.back().ms == -30, "practice perfect timing")
	play._complete_song()
	check(GameData.last_result.play_mode == "practice" and GameData.last_result.coins_earned == 10, "practice result")
	play.setup(0, "flute", false, "master")
	check(is_equal_approx(play._approach(), play.APPROACH / (play._scroll_speed * 1.15)), "master speed")
	for pair in [[0.065, "perfect"], [0.066, "good"], [0.125, "good"], [0.126, "offset"]]:
		check(play._classify_delta(pair[0]) == pair[1], "master boundary " + str(pair[0]))
	_tap(0, -0.196)
	check(play.total_judged == 0 and play._note_alpha(-0.196) == 0, "master window and visibility")
	_tap(0, 0.195)
	play.song_time = play.notes[1].hit_time + 0.196
	play._advance_chart()
	check(play.counts.offset == 1 and play.counts.miss == 1, "master expiry")
	play._complete_song()
	check(GameData.last_result.play_mode == "master", "master result")
	play.setup(11, "guzheng", false, "invalid")
	check(play._play_mode == "normal" and play.chord_groups[0].lanes == [3, 1], "opening chord and mode fallback")
	for touch in [false, true]:
		play._restart_song()
		play._start_usec = Time.get_ticks_usec() - roundi(play.notes[0].hit_time * 1000000)
		for lane in [3, 1]:
			if touch:
				_send_touch(lane, play._lane_at(lane, play.Y_JUDGE), true)
			else:
				_send_key(play.LANE_KEYS[lane], true)
		check(play.counts.perfect == 2 and play.active_holds == [-1, 1, -1, 0], "independent chord presses, touch=" + str(touch))
		check(play._chord_bursts.size() == 1, "chord resonance burst triggers once both chord notes hit")
		check(play._is_live_ap() and play._is_live_fc() and play._live_rank() == "SSS", "live AP/FC/SSS flags after perfect chord")
		check(play._recent_offsets.size() == 2, "recent timing offsets populated on head hits")
		check(play.score == 312 * 2 + 324 and play._accent_hits == 1 and play._fever_bonus_charge == 1, "accent perfect doubles points and charges")
		play._start_usec = Time.get_ticks_usec() - roundi(play.notes[0].end_time * 1000000)
		for lane in [1, 3]:
			if touch:
				_send_touch(lane, Vector2.ZERO, false)
			else:
				_send_key(play.LANE_KEYS[lane], false)
		check(play.score == 1308 and play.broken_holds == 0, "both chord tails score independently")
	play._set_paused(true)
	_send_key(KEY_R, true)
	_send_key(KEY_R, false)
	check(not play.paused and play.total_judged == 0 and play._chord_bursts.is_empty() and play._recent_offsets.is_empty(), "pause R quick restart clears state")
	play._restart_song()
	play.combo = 10
	play._apply_judgment("good", 3, -0.12, true)
	check(play.score == (200 + 132) * 3 and play.fever_hits == 1 and play._fever_entry == 1, "accent GOOD crosses FEVER at 11 combo")
	play._apply_judgment("offset", 0, 0.2, true)
	check(play._fever_charge() == 0 and play._accent_hits == 1, "offset resets charge without awarding accent")

func _test_v22_modifiers_and_cal() -> void:
	play.setup(11, "guzheng", false, "normal", true, false)
	check(play._mirror and not play._hidden and play.chord_groups[0].lanes == [0, 2], "mirror flips chord lanes 3,1 to 0,2")
	play._restart_song()
	play.song_time = float(play.notes[0].hit_time)
	play._add_lane_source(0, "k0")
	play._add_lane_source(2, "k2")
	check(play.counts.perfect == 2 and play._chord_bursts.size() == 1, "mirrored chord hits on flipped lanes")
	play._complete_song()
	check(bool(GameData.last_result.mirror) and not bool(GameData.last_result.hidden), "result records mirror flag")
	play.setup(11, "guzheng", false, "normal", false, true)
	check(play._hidden and play._note_alpha(play._approach() * 0.6) > 0.9, "hidden keeps distant notes visible")
	check(play._note_alpha(0.0) == 0.0, "hidden fades notes completely before receptor")
	check(play.compute_calibration_offset_ms([18, 22, 20, 19, 250]) == 20, "calibration median ignores outlier and rounds to 5ms")
	check(play.compute_calibration_offset_ms([180, 190, 200, 210]) == 120, "calibration clamps high")
	check(play.compute_calibration_offset_ms([-180, -190, -200, -210]) == -120, "calibration clamps low")
	check(play.compute_calibration_offset_ms([]) == 0, "calibration empty safe")
	play.setup(0, "flute", false, "normal", false, false)

func _test_tracks() -> void:
	check(play._note_notation(0.25) == "sixteenth", "sixteenth notation")
	check(play._note_notation(0.5) == "eighth", "eighth notation")
	check(play._note_notation(0.75) == "dotted_eighth", "dotted eighth notation")
	check(play._note_notation(1.0) == "quarter", "quarter notation")
	check(play._note_notation(1.5) == "dotted_quarter", "dotted quarter notation")
	check(play._note_notation(2.0) == "half", "half notation")
	check(play._note_notation(3.0) == "dotted_half", "dotted half notation")
	check(play._note_notation(4.0) == "whole", "whole notation")
	var seen_notations := {}
	var tested := 0
	for li in range(GameData.LEVELS.size()):
		var lvl: Dictionary = GameData.LEVELS[li]
		for inst in lvl.instruments:
			play.setup(li, inst)
			play._restart_song()
			var expected := 0
			var accents := 0
			var events: Array[Dictionary] = []
			for i in range(play.notes.size()):
				var n: Dictionary = play.notes[i]
				seen_notations[str(n.get("notation", ""))] = true
				events.append({"time": n.hit_time, "lane": n.lane, "down": true, "idx": i})
				events.append({"time": n.end_time if n.kind == "half" else n.hit_time + 0.01, "lane": n.lane, "down": false, "idx": i})
				var base := 300 + mini((i + 1) * 12, 180)
				if n.accent:
					accents += 1
					base *= 2
				expected += int(base * 1.5) if i + 1 + accents >= 12 else base
				if n.kind == "half":
					expected += 180
			# Release joined tails before pressing the next head; tie-break chord heads by chart index.
			events.sort_custom(func(a, b):
				if is_equal_approx(a.time, b.time):
					if a.down != b.down:
						return not a.down and b.down
					return int(a.idx) < int(b.idx)
				return a.time < b.time
			)
			for event in events:
				play.song_time = event.time
				play._advance_chart()
				if event.down:
					play._add_lane_source(event.lane, "finger")
				else:
					play._remove_lane_source(event.lane, "finger")
			play._complete_song()
			var label := "%s / %s" % [lvl.id, inst]
			var expected_total: int = expected + int(play._gliss_bonus_total) + int(play._trill_bonus_total)
			check(play.counts.perfect == play.notes.size(), "all notes playable in " + label)
			check(play.max_combo == play.notes.size() and play.score == expected_total, "score in %s (got=%d exp=%d gliss=%d trill=%d)" % [label, play.score, expected_total, play._gliss_bonus_total, play._trill_bonus_total])
			check(play._get_accuracy() == 100.0, "accuracy in " + label)
			check(GameData.last_result.all_perfect and GameData.last_result.accent_hits == accents and GameData.last_result.accent_total == accents, "ALL PERFECT and accents in " + label)
			tested += 1
	check(tested == 76 and GameData.LEVELS.size() == 20, "20 songs with 76 parts")
	for expected_notation in ["eighth", "quarter", "dotted_quarter", "half"]:
		check(seen_notations.has(expected_notation), "chart uses notation " + expected_notation)
	print("Verified %d instrument charts" % tested)

func _test_v30_trill_gliss_and_relay() -> void:
	# #19 Butterfly guzheng starts with a Glissando (lane 0 -> 3)
	play.setup(18, "guzheng", false, "normal", false, false)
	play._restart_song()
	check(play.notes[0].kind == "gliss" and int(play.notes[0].gliss_to) == 3, "butterfly guzheng opens with gliss 0->3")
	play.song_time = float(play.notes[0].hit_time)
	play._add_lane_source(0, "g0")
	play._remove_lane_source(0, "g0")
	var pre_gliss: int = int(play.score)
	play.song_time = float(play.notes[0].hit_time) + 0.12
	play._add_lane_source(3, "g3")
	play._remove_lane_source(3, "g3")
	check(play.score == pre_gliss + 180 and play._gliss_bonus_total == 180, "glissando sweep awards +180 bonus")
	# Mirror flips gliss_to
	play.setup(18, "guzheng", false, "normal", true, false)
	play._restart_song()
	check(int(play.notes[0].lane) == 3 and int(play.notes[0].gliss_to) == 0, "mirror flips glissando lanes")
	# #17 Fate violin has a Trill note
	play.setup(16, "violin", false, "normal", false, false)
	play._restart_song()
	var t_idx := -1
	for i in play.notes.size():
		if play.notes[i].kind == "trill":
			t_idx = i
			break
	check(t_idx >= 0, "fate violin includes trill note")
	if t_idx >= 0:
		var tn: Dictionary = play.notes[t_idx]
		play.song_time = float(tn.hit_time)
		play._add_lane_source(int(tn.lane), "tr")
		play._remove_lane_source(int(tn.lane), "tr")
		var before_tr: int = int(play.score)
		play.song_time = float(tn.hit_time) + 0.08
		play._add_lane_source(int(tn.lane), "tr")
		play._remove_lane_source(int(tn.lane), "tr")
		check(play.score > before_tr and play._trill_bonus_total >= 120, "trill rapid tap awards bonus points")
	# Cross-device relay partner loads partner track without affecting solo mode
	play.setup(16, "violin", false, "normal", false, false, {"nickname": "远方乐友", "inst": "cello", "mask": "PPM"})
	play._restart_song()
	check(play._relay_notes.size() == GameData.get_score("fate", "cello").size() and not bool(play._relay_notes[2].play), "relay partner restores hit mask accurately")
	play.setup(16, "violin", false, "normal", false, false, {}, {"tour_id": "tour_vienna", "stage": 3, "total": 3, "initial_combo": 15})
	play._restart_song()
	check(play.combo == 15 and play._relay_notes.is_empty(), "tour carries combo and solo mode has empty relay notes")
	play.setup(0, "flute", false, "normal", false, false)

func _test_results() -> void:
	play._complete_song()
	var res := GameData.last_result
	check(res.all_perfect and res.full_combo and res.stars == 3, "ALL PERFECT unlocks three stars")
	check(res.fever_hits == play.fever_hits and res.fever_hits >= play.notes.size() - 11, "result includes FEVER")
	check(res.score == play.score, "result matches HUD")
	var profile := GameData.get_profile().duplicate(true)
	play._complete_song()
	check(GameData.get_profile() == profile, "duplicate song completion cannot award twice")
	play.setup(0, "flute")
	for tail_delta in [-0.30, -0.2, 0.33]:
		play._restart_song()
		for i in range(play.notes.size()):
			_tap(i, 0.0, tail_delta if i == 6 else 0.0)
		play._complete_song()
		var round_result := GameData.last_result
		check(not round_result.all_perfect, "imperfect release rules out ALL PERFECT")
		check(round_result.full_combo == (tail_delta > -0.22), "only broken holds disrupt FULL COMBO")
		check(round_result.timings.size() == play.notes.size(), "one timing sample per note head")
	play._restart_song()
	play.song_time = play.song_end_time
	play._advance_chart()
	play._complete_song()
	check(play.counts.miss == play.notes.size() and play.total_judged == play.notes.size(), "all missed once")
	check(not GameData.last_result.full_combo and GameData.last_result.stars == 0, "failed result")
	var results = load("res://scripts/ResultScreen.gd").new()
	add_child(results)
	results.setup_qa_result_frame()
	check(results._count_played == 0 and results._rank == "D", "no average is shown on an all-miss run")
	for pair in [[59, "D"], [60, "C"], [75, "B"], [80, "A"], [90, "S"], [95, "SS"], [100, "SS"]]:
		check(results._grade(pair[0], false) == pair[1], "grade at %d%%" % pair[0])
	check(results._grade(100, true) == "SSS", "SSS requires head and tail perfection")
	await _capture("failed")
	results.free()

func _test_demo() -> void:
	var previous := GameData.last_result.duplicate(true)
	var profile := GameData.get_profile().duplicate(true)
	var returns := {"count": 0}
	var on_back := func(): returns.count += 1
	play.back_requested.connect(on_back)
	check(not ("_backing" in play) and not ("_accompanist" in play) and not ("_chimes" in play), "solo performance has no backing track fields")
	play.setup(8, "flute", true)
	_send_key(KEY_D, true)
	check(not play.lane_down[0], "demo ignores gameplay keys")
	_send_key(KEY_D, false)
	for i in range(play.notes.size()):
		var n: Dictionary = play.notes[i]
		play._audio_time = n.hit_time
		play.song_time = n.hit_time
		play._advance_chart()
		if i == 4:
			play._set_paused(true)
			play._set_paused(false)
			play._end_countdown()
			check(play.active_holds[2] == i and play.broken_holds == 0, "demo re-grabs a suspended hold")
		if i == 12:
			play._update_effects(0.08)
			play._redraw_layers()
			await _capture("demo")
		play._update_effects(1.0)
	play.song_time = play.song_end_time
	play._advance_chart()
	check(play.score == 0 and play.fever_bonus == 0, "demo awards no points")
	check(play.counts.perfect == play.notes.size() and play.broken_holds == 0 and play.active_holds == [-1, -1, -1, -1], "demo plays the complete part")
	play._complete_song()
	check(returns.count == 1, "demo finish returns to song selection")
	play._restart_song()
	_send_key(KEY_ESCAPE, true)
	check(returns.count == 2, "Esc leaves the demo")
	_send_key(KEY_ESCAPE, false)
	play.back_requested.disconnect(on_back)
	check(GameData.last_result == previous and GameData.get_profile() == profile, "demo preserves results and progression")

func _test_themes() -> void:
	var profile := GameData.get_profile()
	var original := str(profile.equipped_theme)
	play.setup(8, "flute")
	for key in ["swan", "crimson", "jade"]:
		var path := "res://assets/art/%s.webp" % key
		profile.equipped_theme = "theme_" + key
		play._restart_song()
		check(play._background.texture.resource_path == path, "equipped backdrop " + key)
		play._start_usec = Time.get_ticks_usec() - 1450000
		play._process(0.016)
		await _capture("play-" + key)
	profile.equipped_theme = original

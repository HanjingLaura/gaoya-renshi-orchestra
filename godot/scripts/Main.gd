extends Control

# Main scene router + QA screenshot runner (--qa-capture=...) + audio sample exporter (--export-samples)
# + automated systems self-test (--self-test).

var _current_screen: Node = null
var _qa_mode: bool = false
var _qa_queue: Array[String] = []
var _qa_wait_frames: int = 0
var _qa_current_name: String = ""
var _closing := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	get_window().title = "高雅人士乐团"
	get_tree().auto_accept_quit = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	theme = Theme.new()
	theme.default_font = ConcertUI.font_regular()
	var args := OS.get_cmdline_user_args()
	var do_samples := false
	var do_selftest := false
	for a in args:
		if a.begins_with("--qa-capture="):
			var list_str := a.substr("--qa-capture=".length())
			for s in list_str.split(",", false):
				_qa_queue.append(s.strip_edges())
			_qa_mode = not _qa_queue.is_empty()
		elif a == "--export-samples":
			do_samples = true
		elif a == "--self-test":
			do_selftest = true

	if do_selftest:
		_run_self_test()
		if not do_samples and not _qa_mode:
			get_tree().quit(0)
			return

	if do_samples:
		_export_listening_samples()
		if not _qa_mode:
			get_tree().quit(0)
			return

	if _qa_mode:
		GameData.set_save_path_override("user://penguin_orchestra_capture.json")
		_run_next_qa_screen()
	elif GameData.resume_or_create_guest():
		AudioSynth.sync_from_settings()
		show_start()
	else:
		show_login()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_gracefully()

func _quit_gracefully() -> void:
	if _closing:
		return
	_closing = true
	_qa_mode = false
	AudioSynth.stop_ensemble_preview()
	AudioSynth.stop_all_voices()
	_clear_screen()
	# Let the mix thread release its playback objects, including under fixed-fps QA.
	var audio_until := Time.get_ticks_msec() + 240
	while Time.get_ticks_msec() < audio_until:
		await get_tree().process_frame
	get_tree().quit()

func _clear_screen() -> void:
	if _current_screen != null and is_instance_valid(_current_screen):
		_current_screen.set_process(false)
		_current_screen.set_physics_process(false)
		_current_screen.set_process_input(false)
		_current_screen.set_process_unhandled_input(false)
		_current_screen.set_process_unhandled_key_input(false)
		if _current_screen is CanvasItem:
			(_current_screen as CanvasItem).hide()
		if _current_screen.get_parent() == self:
			remove_child(_current_screen)
		_current_screen.queue_free()
		_current_screen = null

func _mount(script_path: String, setup_args: Array = []) -> Control:
	_clear_screen()
	var scr: GDScript = load(script_path)
	var inst := scr.new() as Control
	# Screens that start timers or build a chart need their context before _ready.
	if not setup_args.is_empty():
		inst.callv("setup", setup_args)
	add_child(inst)
	_current_screen = inst
	return inst

func show_login() -> void:
	var s := _mount("res://scripts/LoginScreen.gd")
	s.back_requested.connect(show_start)
	s.login_succeeded.connect(func():
		AudioSynth.sync_from_settings()
		show_start()
	)

func show_start() -> void:
	var s := _mount("res://scripts/StartScreen.gd")
	s.quick_play_requested.connect(show_play)
	s.open_levels.connect(show_levels)
	s.open_tasks.connect(show_tasks)
	s.open_costumes.connect(show_costumes)
	s.open_friends.connect(show_friends)
	s.open_login.connect(show_login)

func show_levels(index: int = -1, inst: String = "", difficulty: int = 0) -> void:
	var s := _mount("res://scripts/LevelsScreen.gd", [index, inst, difficulty])
	s.demo_requested.connect(_show_demo)
	s.level_selected.connect(func(idx: int):
		GameData.selected_level_index = idx
		show_stage()
	)
	s.quick_play_requested.connect(func(idx: int, inst_id: String):
		GameData.selected_level_index = idx
		GameData.selected_instrument = inst_id
		show_play()
	)
	s.back_requested.connect(show_start)

func _show_demo(index: int, inst: String, difficulty: int) -> void:
	# A preview can include a locked part. Never promote it to the player's selection.
	var s := _mount("res://scripts/PlayScreen.gd", [index, inst, true])
	s.back_requested.connect(show_levels.bind(index, inst, difficulty))

func show_stage() -> void:
	var s := _mount("res://scripts/StageScreen.gd")
	s.part_selected.connect(func(inst_id: String):
		GameData.selected_instrument = inst_id
		show_play()
	)
	s.back_requested.connect(show_levels)

func show_play() -> void:
	var lvl := GameData.get_level(GameData.selected_level_index)
	if not GameData.is_level_unlocked(GameData.selected_level_index) or GameData.selected_instrument not in lvl["instruments"] or not GameData.is_part_unlocked(lvl["id"], GameData.selected_instrument):
		show_levels()
		return
	var s := _mount("res://scripts/PlayScreen.gd", [GameData.selected_level_index, GameData.selected_instrument])
	s.finish_requested.connect(show_result)
	s.back_requested.connect(show_stage)

func show_result() -> void:
	var s := _mount("res://scripts/ResultScreen.gd")
	s.retry_requested.connect(show_play)
	s.next_requested.connect(func():
		var lvl := GameData.get_level(GameData.selected_level_index)
		var insts: Array = lvl["instruments"]
		var cur_i := insts.find(GameData.selected_instrument)
		if cur_i >= 0 and cur_i + 1 < insts.size() and GameData.is_part_unlocked(lvl["id"], str(insts[cur_i + 1])):
			GameData.selected_instrument = str(insts[cur_i + 1])
			show_play()
		elif GameData.selected_level_index + 1 < GameData.LEVELS.size() and GameData.is_level_unlocked(GameData.selected_level_index + 1):
			GameData.selected_level_index += 1
			var next_lvl := GameData.get_level(GameData.selected_level_index)
			GameData.selected_instrument = str(next_lvl["instruments"][0])
			show_stage()
		else:
			show_stage()
	)
	s.back_requested.connect(show_stage)

func show_costumes() -> void:
	var s := _mount("res://scripts/CostumesScreen.gd")
	s.back_requested.connect(show_start)

func show_tasks() -> void:
	var s := _mount("res://scripts/TasksScreen.gd")
	s.back_requested.connect(show_start)

func show_friends() -> void:
	var s := _mount("res://scripts/FriendsScreen.gd")
	s.back_requested.connect(show_start)

# ---- Listening Samples Exporter (single part + full ensemble of the same piece) ----
func _export_listening_samples() -> void:
	var base := ProjectSettings.globalize_path("res://samples")
	DirAccess.make_dir_recursive_absolute(base)
	var jobs := [
		["canon", ["violin"], base + "/canon_violin_solo.wav"],
		["canon", ["violin", "cello", "flute"], base + "/canon_full_ensemble.wav"],
		["turkish_march", ["flute"], base + "/turkish_march_flute_solo.wav"],
		["turkish_march", ["piano", "flute", "clarinet", "snare_drum"], base + "/turkish_march_full_ensemble.wav"],
		["fur_elise", ["piano"], base + "/fur_elise_piano_solo.wav"],
		["fur_elise", ["piano", "flute", "violin"], base + "/fur_elise_full_ensemble.wav"],
	]
	for job in jobs:
		var ok := AudioSynth.render_piece_to_wav(str(job[0]), job[1], str(job[2]))
		print("SAMPLE_EXPORT:", job[2], " ok=", ok)

# ---- Automated Systems & Persistence Verification (--self-test) ----
func _run_self_test() -> void:
	print("=== SELF-TEST START ===")
	# 1. Verify all 11 pieces exist with non-empty aligned scores & distinct durations
	assert(GameData.LEVELS.size() == 11, "Expected 11 pieces!")
	for lvl in GameData.LEVELS:
		var lid: String = str(lvl["id"])
		var insts: Array = lvl["instruments"]
		var end_beats: Array[float] = []
		for inst in insts:
			var sc: Array = GameData.get_score(lid, str(inst))
			assert(sc.size() >= 10, "Score too short for %s:%s" % [lid, inst])
			var last_end := 0.0
			for n in sc:
				last_end = maxf(last_end, float(n["beat"]) + float(n["dur"]))
			end_beats.append(last_end)
		var ref_end := end_beats[0]
		for eb in end_beats:
			assert(absf(eb - ref_end) < 0.01, "Misaligned part end beat in %s: %s" % [lid, str(end_beats)])
		print("  OK Piece %d %s (%s) end_beat=%.1f" % [int(lvl["index"]), lvl["name"], ",".join(insts), ref_end])

	# 2. Isolate self-test onto temporary save path so user's real SAVE_PATH is never touched!
	var test_save_path := "user://penguin_orchestra_selftest.json"
	var test_global := ProjectSettings.globalize_path(test_save_path)
	if FileAccess.file_exists(test_save_path):
		DirAccess.remove_absolute(test_global)
	GameData.set_save_path_override(test_save_path)
	GameData.load_save()
	assert(GameData.accounts.is_empty(), "Clean save must have 0 preloaded accounts!")
	assert(GameData.resume_or_create_guest(), "First run should create a guest")
	GameData.record_play_result(0, "flute", 8400, 94.0, 20, {})
	GameData.record_play_result(1, "flute", 9200, 93.0, 22, {})
	GameData.load_save()
	assert(GameData.resume_or_create_guest(), "Guest should persist")
	assert(GameData.selected_level_index == 1 and GameData.accounts.size() == 1, "Guest selection changed on reload")

	# 3. Verify optional-password registration, costume buying/wearing, reload persistence, part unlock, and real-only friends!
	var r0 := GameData.register_account("免密首席", "", "violin")
	assert(r0["ok"], "Empty password registration failed")
	assert(GameData.login_account("免密首席", "")["ok"], "Empty password login failed")

	var r1 := GameData.register_account("测试乐手甲", "1234", "flute")
	assert(r1["ok"], "Register user 1 failed")
	assert(GameData.selected_level_index == 0 and GameData.last_result.is_empty(), "Selection leaked between accounts")
	GameData.load_save()
	assert(not GameData.resume_or_create_guest() and not GameData.is_logged_in(), "Protected profile must require login")
	assert(GameData.login_account("测试乐手甲", "1234")["ok"], "Protected login failed")
	assert(GameData.get_friend_cards().is_empty(), "New account must have 0 preloaded fake friends!")

	# Adding nonexistent friend must FAIL (no fake guests!)
	var bad_f := GameData.add_friend_by_nickname("不存在的假好友")
	assert(not bad_f["ok"], "Must reject non-existent friend nickname!")

	# Buy & wear outfit_tuxedo (40 coins) + face_monocle (40 coins) = 80 starting coins total
	var c1 := GameData.buy_or_toggle_costume("outfit_tuxedo")
	var c2 := GameData.buy_or_toggle_costume("face_monocle")
	assert(c1["ok"] and c2["ok"], "Costume purchase failed")
	assert("outfit_tuxedo" in GameData.get_profile()["equipped_costumes"], "outfit_tuxedo not equipped")
	assert("face_monocle" in GameData.get_profile()["equipped_costumes"], "face_monocle not equipped")

	# Play & pass Twinkle flute -> unlocks clarinet & piece 2
	var res := GameData.record_play_result(0, "flute", 8400, 94.0, 20, {"perfect": 20, "good": 2, "offset": 0, "miss": 0})
	assert(res["passed"] and res["stars"] == 3, "Play result failed")
	assert(GameData.is_part_unlocked("twinkle", "clarinet"), "Clarinet should unlock")
	assert(GameData.is_level_unlocked(1), "Ode to Joy should unlock")

	# Register second real local account & add first user as real friend, then test remove_friend!
	var r2 := GameData.register_account("钢琴伙伴乙", "5678", "piano")
	assert(r2["ok"], "Register user 2 failed")
	var ok_f := GameData.add_friend_by_nickname("测试乐手甲")
	assert(ok_f["ok"], "Adding real local account as friend failed")
	var cards := GameData.get_friend_cards()
	assert(cards.size() == 1 and cards[0]["nickname"] == "测试乐手甲", "Friend card mismatch")
	assert("outfit_tuxedo" in cards[0]["costumes"], "Friend live costumes not reflected!")

	# Reload from disk and confirm costumes + unlocks + friends persisted!
	GameData.load_save()
	assert(GameData.login_account("测试乐手甲", "1234")["ok"], "Re-login failed after reload")
	assert("outfit_tuxedo" in GameData.get_profile()["equipped_costumes"], "Costume did not persist across reload!")
	assert("face_monocle" in GameData.get_profile()["equipped_costumes"], "Monocle did not persist across reload!")
	assert(GameData.is_part_unlocked("twinkle", "clarinet"), "Unlock did not persist!")

	# Clean up temporary self-test file and restore user's real save!
	if FileAccess.file_exists(test_save_path):
		DirAccess.remove_absolute(test_global)
	GameData.set_save_path_override("")
	GameData.load_save()
	print("=== SELF-TEST PASSED ===")

# ---- QA Capture Sequencer (uses in-memory state only, never pollutes shipped save!) ----
func _prepare_ephemeral_qa_state() -> void:
	# Build clean in-memory demonstration profiles ONLY for visual QA screenshots (never saved to disk).
	GameData.accounts.clear()
	GameData.selected_level_index = 0
	GameData.selected_instrument = "flute"
	var p1 := GameData._make_default_profile("乐手小雪", "1234", "flute")
	p1["coins"] = 145
	p1["owned_costumes"] = []
	p1["equipped_costumes"] = []
	p1["unlocked_parts"] = {
		"twinkle": ["flute", "clarinet"],
		"ode_to_joy": ["flute", "clarinet", "trombone"],
		"jingle_bells": ["flute"],
	}
	p1["part_stars"] = {
		"twinkle:flute": 3,
		"twinkle:clarinet": 3,
		"ode_to_joy:flute": 2,
	}
	p1["part_best_score"] = {"twinkle:flute": 38400, "twinkle:clarinet": 25800, "ode_to_joy:flute": 18300}
	p1["stats"] = {"plays_passed": 3, "costumes_equipped_count": 1, "three_star_clears": 2}
	p1["claimed_tasks"] = ["task_first_play"]
	p1["friends"] = []

	GameData.accounts["乐手小雪"] = p1
	GameData.current_user = "乐手小雪"

func _prepare_fresh_qa_account() -> void:
	GameData.accounts.clear()
	GameData.selected_level_index = 0
	GameData.selected_instrument = "flute"
	var fresh := GameData._make_default_profile("新晋乐手", "", "flute")
	GameData.accounts["新晋乐手"] = fresh
	GameData.current_user = "新晋乐手"

func _ensure_qa_state() -> void:
	if not GameData.accounts.has("乐手小雪") or GameData.current_user != "乐手小雪":
		_prepare_ephemeral_qa_state()

func _run_next_qa_screen() -> void:
	if _qa_queue.is_empty():
		_quit_gracefully()
		return
	_qa_current_name = _qa_queue.pop_front()
	match _qa_current_name:
		"login":
			GameData.accounts.clear()
			GameData.current_user = ""
			show_login()
		"switch":
			_prepare_fresh_qa_account()
			show_login()
		"default-look":
			_prepare_fresh_qa_account()
			show_costumes()
		"start", "start-default":
			_prepare_fresh_qa_account()
			show_start()
		"levels":
			_ensure_qa_state()
			GameData.selected_level_index = 0
			GameData.selected_instrument = "flute"
			GameData.accounts["乐手小雪"]["equipped_costumes"] = []
			show_levels()
		"levels-five", "stage-five":
			_prepare_fresh_qa_account()
			var prof := GameData.get_profile()
			prof["unlocked_parts"]["new_world"] = GameData.LEVELS[5]["instruments"].duplicate()
			prof["part_stars"]["spring:flute"] = 3
			prof["equipped_costumes"] = ["outfit_cape", "hat_plume", "face_monocle", "back_crest"]
			GameData.selected_level_index = 5
			GameData.selected_instrument = "clarinet"
			if _qa_current_name == "levels-five":
				show_levels()
			else:
				show_stage()
		"stage-hats-three", "stage-hats-four":
			_prepare_fresh_qa_account()
			var idx := 7 if _qa_current_name == "stage-hats-three" else 8
			var level := GameData.get_level(idx)
			var prof := GameData.get_profile()
			prof["unlocked_parts"][level["id"]] = level["instruments"].duplicate()
			prof["equipped_costumes"] = ["outfit_cape", "hat_plume", "face_monocle", "back_crest"]
			GameData.selected_level_index = idx
			GameData.selected_instrument = "piano"
			show_stage()
		"stage":
			_prepare_fresh_qa_account()
			GameData.accounts["新晋乐手"]["unlocked_parts"]["turkish_march"] = ["piano", "flute", "clarinet"]
			GameData.selected_level_index = 8 # Turkish March (piano, flute, clarinet, snare_drum!)
			show_stage()
		"play":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 0
			GameData.selected_instrument = "flute"
			show_play()
			if _current_screen.has_method("setup_qa_showcase_frame"):
				_current_screen.setup_qa_showcase_frame()
		"hit":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 0
			GameData.selected_instrument = "flute"
			show_play()
			if _current_screen.has_method("setup_qa_hit_frame"):
				_current_screen.setup_qa_hit_frame()
		"hold":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 0
			GameData.selected_instrument = "flute"
			show_play()
			if _current_screen.has_method("setup_qa_hold_frame"):
				_current_screen.setup_qa_hold_frame()
		"miss":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 0
			GameData.selected_instrument = "flute"
			show_play()
			if _current_screen.has_method("setup_qa_miss_frame"):
				_current_screen.setup_qa_miss_frame()
		"result":
			_prepare_fresh_qa_account()
			GameData.accounts["新晋乐手"]["unlocked_parts"]["twinkle"] = ["flute", "clarinet"]
			GameData.last_result = {
				"level_idx": 0,
				"level_id": "twinkle",
				"level_name": "小星星",
				"instrument": "flute",
				"instrument_name": "长笛",
				"score": 8640,
				"accuracy": 94.0,
				"max_combo": 22,
				"stars": 3,
				"passed": true,
				"coins_earned": 70,
				"counts": {"perfect": 24, "good": 4, "offset": 1, "miss": 0},
				"newly_unlocked_part": "clarinet",
				"newly_unlocked_level": "欢乐颂",
				"piece_just_completed": false,
				"piece_completed": true,
			}
			show_result()
			if _current_screen.has_method("setup_qa_result_frame"):
				_current_screen.setup_qa_result_frame()
		"costumes":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["owned_costumes"] = GameData.DEFAULT_COSTUMES.duplicate()
			GameData.accounts["乐手小雪"]["equipped_costumes"] = GameData.DEFAULT_COSTUMES.duplicate()
			show_costumes()
		"costumes_cape":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["owned_costumes"] = GameData.DEFAULT_COSTUMES + ["outfit_cape", "outfit_tuxedo", "outfit_royal", "hat_plume", "hat_tophat", "hat_crown", "face_monocle", "face_gold_glasses", "back_crest", "back_wings"]
			GameData.accounts["乐手小雪"]["equipped_costumes"] = ["outfit_cape", "hat_plume", "face_monocle", "back_crest"]
			show_costumes()
			if _current_screen.has_method("select_costume_by_id"):
				_current_screen.select_costume_by_id("outfit_cape")
		"costumes_hats":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["owned_costumes"] = GameData.DEFAULT_COSTUMES + ["outfit_cape", "hat_plume", "hat_tophat", "hat_crown", "face_monocle"]
			GameData.accounts["乐手小雪"]["equipped_costumes"] = ["outfit_cape", "hat_tophat", "face_monocle"]
			show_costumes()
			if _current_screen.has_method("select_costume_by_id"):
				_current_screen.select_costume_by_id("hat_tophat")
		"costumes_face":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["owned_costumes"] = GameData.DEFAULT_COSTUMES + ["outfit_tuxedo", "hat_crown", "face_monocle", "face_gold_glasses"]
			GameData.accounts["乐手小雪"]["equipped_costumes"] = ["outfit_tuxedo", "hat_crown", "face_monocle"]
			show_costumes()
			if _current_screen.has_method("select_costume_by_id"):
				_current_screen.select_costume_by_id("face_monocle")
		"costumes_back":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["owned_costumes"] = GameData.DEFAULT_COSTUMES + ["outfit_royal", "hat_crown", "face_gold_glasses", "back_crest", "back_wings"]
			GameData.accounts["乐手小雪"]["equipped_costumes"] = ["outfit_royal", "hat_crown", "face_gold_glasses", "back_wings"]
			show_costumes()
			if _current_screen.has_method("select_costume_by_id"):
				_current_screen.select_costume_by_id("back_wings")
		"themes", "auras":
			_ensure_qa_state()
			show_costumes()
			_current_screen._switch_tab(1 if _qa_current_name == "themes" else 2)
		"theme-swan", "theme-crimson", "theme-jade":
			_prepare_fresh_qa_account()
			show_costumes()
			_current_screen._switch_tab(1)
			_current_screen._choose(GameData.get_theme_by_id(_qa_current_name.replace("-", "_")))
		"levels-locked":
			_prepare_fresh_qa_account()
			show_levels(10, "cello", 0)
		"tasks":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["equipped_costumes"] = []
			show_tasks()
		"friends":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["equipped_costumes"] = []
			show_friends()
		"friends-page":
			_prepare_fresh_qa_account()
			for i in 8:
				var nick := "乐手 %02d" % (i + 1)
				var profile := GameData._make_default_profile(nick, "", GameData.AVATAR_CHOICES[i])
				profile["equipped_costumes"] = ["outfit_cape", "hat_plume", "face_monocle"] if (i % 2 == 0) else ["outfit_tuxedo", "hat_tophat", "face_gold_glasses", "back_wings"]
				GameData.accounts[nick] = profile
				if i < 7:
					GameData.get_profile()["friends"].append(nick)
			show_friends()
		_:
			_run_next_qa_screen()
			return
	_qa_wait_frames = 18

func _process(_delta: float) -> void:
	if not _qa_mode or _qa_current_name.is_empty():
		return
	if _qa_wait_frames > 0:
		_qa_wait_frames -= 1
		return
	var img := get_viewport().get_texture().get_image()
	if img:
		var qa_dir := ProjectSettings.globalize_path("res://qa")
		DirAccess.make_dir_recursive_absolute(qa_dir)
		var out_path := qa_dir + "/%s.png" % _qa_current_name
		img.save_png(out_path)
		print("QA_SAVED:", out_path)
	_qa_current_name = ""
	_run_next_qa_screen()

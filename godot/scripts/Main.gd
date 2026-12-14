extends Control

# Main scene router + QA screenshot runner (--qa-capture=...) + audio sample exporter (--export-samples)
# + automated systems self-test (--self-test).

var _current_screen: Node = null
var _qa_mode: bool = false
var _qa_queue: Array[String] = []
var _qa_wait_frames: int = 0
var _qa_current_name: String = ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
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
		_run_next_qa_screen()
	else:
		show_login()

func _clear_screen() -> void:
	if _current_screen != null and is_instance_valid(_current_screen):
		_current_screen.queue_free()
		_current_screen = null

func _mount(script_path: String) -> Control:
	_clear_screen()
	var scr: GDScript = load(script_path)
	var inst := scr.new() as Control
	add_child(inst)
	_current_screen = inst
	return inst

func show_login() -> void:
	var s := _mount("res://scripts/LoginScreen.gd")
	s.login_succeeded.connect(show_start)

func show_start() -> void:
	var s := _mount("res://scripts/StartScreen.gd")
	s.open_levels.connect(show_levels)
	s.open_tasks.connect(show_tasks)
	s.open_costumes.connect(show_costumes)
	s.open_friends.connect(show_friends)
	s.open_login.connect(show_login)

func show_levels() -> void:
	var s := _mount("res://scripts/LevelsScreen.gd")
	s.level_selected.connect(func(idx: int):
		GameData.selected_level_index = idx
		show_stage()
	)
	s.back_requested.connect(show_start)

func show_stage() -> void:
	var s := _mount("res://scripts/StageScreen.gd")
	s.part_selected.connect(func(inst_id: String):
		GameData.selected_instrument = inst_id
		show_play()
	)
	s.back_requested.connect(show_levels)

func show_play() -> void:
	var s := _mount("res://scripts/PlayScreen.gd")
	s.setup(GameData.selected_level_index, GameData.selected_instrument)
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

	# 2. Verify clean save has ZERO fake accounts and ZERO fake friends!
	var orig_save := ""
	if FileAccess.file_exists(GameData.SAVE_PATH):
		orig_save = FileAccess.open(GameData.SAVE_PATH, FileAccess.READ).get_as_text()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameData.SAVE_PATH))
	GameData.load_save()
	assert(GameData.accounts.is_empty(), "Clean save must have 0 preloaded accounts!")

	# 3. Verify registration, costume buying/wearing, reload persistence, part unlock, and real-only friends!
	var r1 := GameData.register_account("测试乐手甲", "1234", "flute")
	assert(r1["ok"], "Register user 1 failed")
	assert(GameData.get_friend_cards().is_empty(), "New account must have 0 preloaded fake friends!")

	# Adding nonexistent friend must FAIL (no fake guests!)
	var bad_f := GameData.add_friend_by_nickname("不存在的假好友")
	assert(not bad_f["ok"], "Must reject non-existent friend nickname!")

	# Buy & wear bow_tie (30 coins) + monocle (50 coins) = 80 coins total
	var c1 := GameData.buy_or_toggle_costume("bow_tie")
	var c2 := GameData.buy_or_toggle_costume("monocle")
	assert(c1["ok"] and c2["ok"], "Costume purchase failed")
	assert("bow_tie" in GameData.get_profile()["equipped_costumes"], "bow_tie not equipped")
	assert("monocle" in GameData.get_profile()["equipped_costumes"], "monocle not equipped")

	# Play & pass Twinkle flute -> unlocks clarinet & piece 2
	var res := GameData.record_play_result(0, "flute", 8400, 94.0, 20, {"perfect": 20, "good": 2, "offset": 0, "miss": 0})
	assert(res["passed"] and res["stars"] == 3, "Play result failed")
	assert(GameData.is_part_unlocked("twinkle", "clarinet"), "Clarinet should unlock")
	assert(GameData.is_level_unlocked(1), "Ode to Joy should unlock")

	# Register second real local account & add first user as real friend!
	var r2 := GameData.register_account("钢琴伙伴乙", "5678", "piano")
	assert(r2["ok"], "Register user 2 failed")
	var ok_f := GameData.add_friend_by_nickname("测试乐手甲")
	assert(ok_f["ok"], "Adding real local account as friend failed")
	var cards := GameData.get_friend_cards()
	assert(cards.size() == 1 and cards[0]["nickname"] == "测试乐手甲", "Friend card mismatch")
	assert("bow_tie" in cards[0]["costumes"], "Friend live costumes not reflected!")

	# Reload from disk and confirm costumes + unlocks + friends persisted!
	GameData.load_save()
	assert(GameData.login_account("测试乐手甲", "1234")["ok"], "Re-login failed after reload")
	assert("bow_tie" in GameData.get_profile()["equipped_costumes"], "Costume did not persist across reload!")
	assert("monocle" in GameData.get_profile()["equipped_costumes"], "Monocle did not persist across reload!")
	assert(GameData.is_part_unlocked("twinkle", "clarinet"), "Unlock did not persist!")

	# Restore clean state (leave zero test accounts behind!)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameData.SAVE_PATH))
	if not orig_save.is_empty():
		var f := FileAccess.open(GameData.SAVE_PATH, FileAccess.WRITE)
		f.store_string(orig_save)
	GameData.load_save()
	print("=== SELF-TEST PASSED ===")

# ---- QA Capture Sequencer (uses in-memory state only, never pollutes shipped save!) ----
func _prepare_ephemeral_qa_state() -> void:
	# Build clean in-memory demonstration profiles ONLY for visual QA screenshots (never saved to disk).
	# Default gentleman look (black necktie, zero added accessories) is kept everywhere except the
	# dedicated costumes / costumes_monocle showcase shots!
	GameData.accounts.clear()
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
	p1["stats"] = {"plays_passed": 3, "costumes_equipped_count": 1, "three_star_clears": 2}
	p1["claimed_tasks"] = ["task_first_play"]
	p1["friends"] = []

	GameData.accounts["乐手小雪"] = p1
	GameData.current_user = "乐手小雪"

func _prepare_fresh_qa_account() -> void:
	# Completely fresh account with zero owned or equipped accessories (proves default black-necktie gentleman)
	GameData.accounts.clear()
	var fresh := GameData._make_default_profile("新晋乐手", "", "flute")
	GameData.accounts["新晋乐手"] = fresh
	GameData.current_user = "新晋乐手"

func _ensure_qa_state() -> void:
	if not GameData.accounts.has("乐手小雪") or GameData.current_user != "乐手小雪":
		_prepare_ephemeral_qa_state()

func _run_next_qa_screen() -> void:
	if _qa_queue.is_empty():
		get_tree().quit(0)
		return
	_qa_current_name = _qa_queue.pop_front()
	match _qa_current_name:
		"login":
			GameData.accounts.clear()
			GameData.current_user = ""
			show_login()
		"default-look":
			# Fresh account with zero purchased or equipped costumes: proves default is ONLY the black-necktie gentleman!
			_prepare_fresh_qa_account()
			show_costumes()
		"start", "start-default":
			# Fresh account with zero purchased or equipped costumes: confirms start screen default has NO red bow tie!
			_prepare_fresh_qa_account()
			show_start()
		"levels":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["equipped_costumes"] = []
			show_levels()
		"stage":
			# Fresh account with zero costumes equipped, showcasing Turkish March (unlocked piano/flute/clarinet + full-color locked snare)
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
		"costumes":
			_ensure_qa_state()
			# Dedicated costume-shop showcase: wear tall hat + bow tie so the fedora is replaced and accessories sit on the elegant base.
			GameData.accounts["乐手小雪"]["owned_costumes"] = ["bow_tie", "monocle", "hat"]
			GameData.accounts["乐手小雪"]["equipped_costumes"] = ["bow_tie", "hat"]
			show_costumes()
		"costumes_monocle":
			_ensure_qa_state()
			# Dedicated QA shot with monocle equipped beside the sunglasses (never a ring on the lenses!) + tall hat + bow tie.
			GameData.accounts["乐手小雪"]["owned_costumes"] = ["bow_tie", "monocle", "hat"]
			GameData.accounts["乐手小雪"]["equipped_costumes"] = ["bow_tie", "hat", "monocle"]
			show_costumes()
			if _current_screen.has_method("select_costume_by_id"):
				_current_screen.select_costume_by_id("monocle")
		"tasks":
			_ensure_qa_state()
			# Default gentleman look on the rehearsal score stand
			GameData.accounts["乐手小雪"]["equipped_costumes"] = []
			show_tasks()
		"friends":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["equipped_costumes"] = []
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
		var out_path := ProjectSettings.globalize_path("res://qa/%s.png" % _qa_current_name)
		img.save_png(out_path)
		print("QA_SAVED:", out_path)
	_qa_current_name = ""
	_run_next_qa_screen()

extends Control

# Main scene router + QA screenshot runner (--qa-capture=...) + audio sample exporter (--export-samples)
# + automated systems self-test (--self-test).

var _current_screen: Node = null
var _qa_mode: bool = false
var _qa_queue: Array[String] = []
var _qa_wait_frames: int = 0
var _qa_current_name: String = ""
var _closing := false
var _tour_state: Dictionary = {}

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
	s.open_tour.connect(show_tour)
	s.open_studio.connect(show_studio)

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
	var s := _mount("res://scripts/PlayScreen.gd", [index, inst, true, "normal", false, false])
	s.back_requested.connect(show_levels.bind(index, inst, difficulty))

func show_stage() -> void:
	var s := _mount("res://scripts/StageScreen.gd")
	s.part_selected.connect(func(inst_id: String):
		GameData.selected_instrument = inst_id
		show_play()
	)
	s.switch_level_requested.connect(func(idx: int):
		GameData.selected_level_index = idx
		show_stage()
	)
	s.duet_requested.connect(show_duet)
	s.relay_requested.connect(show_play_relay)
	s.back_requested.connect(show_levels)

func show_play_relay(level_idx: int, inst_id: String, relay: Dictionary) -> void:
	GameData.selected_level_index = level_idx
	GameData.selected_instrument = inst_id
	var s := _mount("res://scripts/PlayScreen.gd", [level_idx, inst_id, false, GameData.selected_play_mode, GameData.mod_mirror, GameData.mod_hidden, relay, {}])
	s.finish_requested.connect(show_result)
	s.back_requested.connect(show_stage)

func show_duet(level_idx: int, p1_inst: String, p2_inst: String) -> void:
	var s := _mount("res://scripts/DuetPlayScreen.gd", [level_idx, p1_inst, p2_inst])
	s.back_requested.connect(show_stage)

func show_studio() -> void:
	var s := _mount("res://scripts/StudioScreen.gd")
	s.back_requested.connect(show_start)

func show_tour() -> void:
	_tour_state = {}
	var s := _mount("res://scripts/TourScreen.gd")
	s.tour_started.connect(_start_tour)
	s.back_requested.connect(show_start)

func _start_tour(tour_id: String, picks: Array) -> void:
	var tour := GameData.get_tour_by_id(tour_id)
	_tour_state = {
		"tour_id": tour_id,
		"tour_name": str(tour.name),
		"pieces": (tour.pieces as Array).duplicate(),
		"picks": picks.duplicate(),
		"stage": 0,
		"total_score": 0,
		"acc_sum": 0.0,
		"max_combo": 0,
		"carry_combo": 0,
		"passed_all": true,
	}
	_run_tour_leg()

func _run_tour_leg() -> void:
	var idx := int(_tour_state.get("stage", 0))
	var piece_ids: Array = _tour_state.get("pieces", [])
	if idx >= piece_ids.size():
		show_tour()
		return
	var lvl := GameData.get_level_by_id(str(piece_ids[idx]))
	var lvl_idx := int(lvl.index) - 1
	var inst_id := str(_tour_state.picks[idx])
	var ctx := {
		"tour_id": str(_tour_state.tour_id),
		"stage": idx + 1,
		"total": piece_ids.size(),
		"initial_combo": int(_tour_state.carry_combo),
	}
	GameData.selected_level_index = lvl_idx
	GameData.selected_instrument = inst_id
	var s := _mount("res://scripts/PlayScreen.gd", [lvl_idx, inst_id, false, "normal", false, false, {}, ctx])
	s.finish_requested.connect(_on_tour_leg_finished)
	s.back_requested.connect(show_tour)

func _on_tour_leg_finished() -> void:
	var res := GameData.last_result
	var passed := bool(res.get("passed", false))
	_tour_state.total_score = int(_tour_state.total_score) + int(res.get("score", 0))
	_tour_state.acc_sum = float(_tour_state.acc_sum) + float(res.get("accuracy", 0.0))
	_tour_state.max_combo = maxi(int(_tour_state.max_combo), int(res.get("max_combo", 0)))
	_tour_state.carry_combo = int(res.get("max_combo", 0)) if passed else 0
	_tour_state.passed_all = bool(_tour_state.passed_all) and passed
	var next_stage := int(_tour_state.stage) + 1
	var piece_ids: Array = _tour_state.pieces
	if next_stage < piece_ids.size():
		_tour_state.stage = next_stage
		var next_lvl := GameData.get_level_by_id(str(piece_ids[next_stage]))
		var next_inst := str(_tour_state.picks[next_stage])
		var scr := _mount("res://scripts/TourScreen.gd", ["intermission", {
			"completed_stage": next_stage,
			"last_piece": str(res.get("level_name", "")),
			"last_score": int(res.get("score", 0)),
			"last_acc": roundi(float(res.get("accuracy", 0.0))),
			"total_score": int(_tour_state.total_score),
			"carry_combo": int(_tour_state.carry_combo),
			"next_piece": str(next_lvl.name),
			"next_inst_name": str(GameData.INSTRUMENT_NAMES.get(next_inst, next_inst)),
		}])
		scr.next_leg_requested.connect(_run_tour_leg)
		scr.back_requested.connect(show_tour)
	else:
		var avg_acc := float(_tour_state.acc_sum) / float(maxi(1, piece_ids.size()))
		var fin := GameData.record_tour_result(str(_tour_state.tour_id), int(_tour_state.total_score), avg_acc, int(_tour_state.max_combo), bool(_tour_state.passed_all))
		var scr := _mount("res://scripts/TourScreen.gd", ["finale", fin])
		scr.back_requested.connect(show_tour)

func show_play() -> void:
	var lvl := GameData.get_level(GameData.selected_level_index)
	if not GameData.is_level_unlocked(GameData.selected_level_index) or GameData.selected_instrument not in lvl["instruments"] or not GameData.is_part_unlocked(lvl["id"], GameData.selected_instrument):
		show_levels()
		return
	var s := _mount("res://scripts/PlayScreen.gd", [GameData.selected_level_index, GameData.selected_instrument, false, "", GameData.mod_mirror, GameData.mod_hidden])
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
	s.relay_duet_requested.connect(show_play_relay)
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
	for id in ["clouds", "carmen", "ambush"]:
		jobs.append([id, GameData.get_level_by_id(id).instruments, base + "/%s_full_ensemble.wav" % id])
	for job in jobs:
		var ok := AudioSynth.render_piece_to_wav(str(job[0]), job[1], str(job[2]))
		print("SAMPLE_EXPORT:", job[2], " ok=", ok)

# ---- Automated Systems & Persistence Verification (--self-test) ----
func _run_self_test() -> void:
	print("=== SELF-TEST START ===")
	assert(GameData.LEVELS.size() == 20)
	assert(GameData.AVATAR_CHOICES.size() == 16)
	assert(GameData.TASK_DEFS.size() == 12)
	assert(GameData.CONCERT_TOURS.size() == 3)
	var parts := 0
	for lvl in GameData.LEVELS:
		var lid: String = str(lvl["id"])
		var insts: Array = lvl["instruments"]
		parts += insts.size()
		assert(ResourceLoader.exists("res://assets/art/track-%d.webp" % lvl.index))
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

	assert(parts == 76)
	print("  OK 20 pieces / 76 aligned parts")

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

	# Buy & equip hit FX (fx_gold_notes = 50 coins -> 30 left)
	var c1 := GameData.buy_or_equip_hit_fx("fx_gold_notes")
	assert(c1["ok"], "Hit FX purchase failed")
	assert(GameData.get_profile()["equipped_hit_fx"] == "fx_gold_notes", "fx_gold_notes not equipped")
	assert(int(GameData.get_profile()["coins"]) == 30, "Unexpected coin balance after buying hit FX")

	# Play & pass Twinkle flute -> unlocks clarinet & piece 2 (+70 coins -> 100 total)
	var res := GameData.record_play_result(0, "flute", 8400, 94.0, 20, {"perfect": 20, "good": 2, "offset": 0, "miss": 0})
	assert(res["passed"] and res["stars"] == 3, "Play result failed")
	assert(GameData.is_part_unlocked("twinkle", "clarinet"), "Clarinet should unlock")
	assert(GameData.is_level_unlocked(1), "Ode to Joy should unlock")

	# Buy & equip aura_staff (45 coins -> 55 left)
	var c2 := GameData.buy_or_equip_aura("aura_staff")
	assert(c2["ok"] and GameData.get_profile()["equipped_aura"] == "aura_staff", "Aura purchase failed")

	# Register second real local account & add first user as real friend, then test remove_friend!
	var r2 := GameData.register_account("钢琴伙伴乙", "5678", "piano")
	assert(r2["ok"], "Register user 2 failed")
	var ok_f := GameData.add_friend_by_nickname("测试乐手甲")
	assert(ok_f["ok"], "Adding real local account as friend failed")
	var cards := GameData.get_friend_cards()
	assert(cards.size() == 1 and cards[0]["nickname"] == "测试乐手甲", "Friend card mismatch")
	assert(cards[0]["hit_fx"] == "fx_gold_notes" and cards[0]["aura"] == "aura_staff", "Friend live stage customization not reflected!")

	# Reload from disk and confirm hit FX + aura + unlocks + friends persisted!
	GameData.load_save()
	assert(GameData.login_account("测试乐手甲", "1234")["ok"], "Re-login failed after reload")
	assert(GameData.get_profile()["equipped_hit_fx"] == "fx_gold_notes", "Hit FX did not persist across reload!")
	assert(GameData.get_profile()["equipped_aura"] == "aura_staff", "Aura did not persist across reload!")
	assert(GameData.is_part_unlocked("twinkle", "clarinet"), "Unlock did not persist!")

	var prof := GameData.get_profile()
	prof.coins = 500
	assert(GameData.buy_or_equip_skin("skin_guofeng").ok)
	assert(GameData.buy_or_equip_back("back_wings").ok)
	assert(GameData.buy_or_equip_podium("podium_celadon").ok)
	assert(prof.coins == 205)
	GameData.load_save()
	assert(GameData.login_account("测试乐手甲", "1234").ok)
	assert(GameData.get_equipped_skin().id == "skin_guofeng")
	assert(GameData.get_equipped_back().id == "back_wings")
	assert(GameData.get_equipped_podium().id == "podium_celadon")
	GameData.accounts["旧档"] = {"coins": 41, "owned_costumes": ["hat"], "equipped_costumes": ["hat"]}
	GameData.current_user = "旧档"
	GameData.save_data()
	GameData.load_save()
	assert(GameData.resume_or_create_guest())
	prof = GameData.get_profile()
	assert(prof.coins == 41 and not prof.has("owned_costumes") and not prof.has("equipped_costumes"))
	assert(prof.equipped_skin == "skin_classic" and prof.equipped_back == "back_none" and prof.equipped_podium == "podium_star")
	var practice := GameData.record_play_result(0, "flute", 8400, 100, 20, {}, "practice")
	assert(practice.coins_earned == 10 and prof.coins == 51 and not GameData.is_level_unlocked(1))
	assert(GameData.get_part_stars("twinkle", "flute") == 0 and not GameData.is_part_unlocked("twinkle", "clarinet"))
	var master := GameData.record_play_result(0, "flute", 8400, 100, 20, {}, "master", {"full_combo": true, "all_perfect": true, "accent_hits": 4})
	assert(master.coins_earned == 125 and prof.coins == 176 and prof.part_master_cleared["twinkle:flute"])
	assert(GameData.is_part_master_cleared("twinkle", "flute") and GameData.get_part_best_accuracy("twinkle", "flute") == 100)
	assert(int(prof.stats.full_combo_clears) == 1 and int(prof.stats.all_perfect_clears) == 1 and int(prof.stats.accent_hits_total) == 4)
	assert(GameData.count_owned_custom_items() == 0)
	assert(GameData.is_level_unlocked(1) and GameData.is_part_unlocked("twinkle", "clarinet"))
	assert(GameData.record_play_result(0, "flute", 8400, 100, 20, {}, "master").coins_earned == 105)
	assert(not GameData.mod_mirror and not GameData.mod_hidden)
	var card := GameData._build_account_card(prof)
	assert(card.has("master_clears") and card.has("fc_clears") and card.has("ap_clears") and card.has("skin_name") and card.has("aura_name"))
	assert(int(card.master_clears) == 1 and int(card.fc_clears) == 1 and int(card.ap_clears) == 1)
	AudioSynth.set_ensemble_tempo_scale(2.0)
	assert(is_equal_approx(AudioSynth.get_ensemble_tempo_scale(), 1.35))
	AudioSynth.set_ensemble_tempo_scale(0.5)
	assert(is_equal_approx(AudioSynth.get_ensemble_tempo_scale(), 0.75))
	AudioSynth.set_ensemble_tempo_scale(1.0)
	var was_ens := AudioSynth.is_ensemble_playing()
	AudioSynth.play_instrument_motif("guzheng", 0.0)
	assert(AudioSynth.is_ensemble_playing() == was_ens)
	AudioSynth.stop_motif()
	AudioSynth.stop_all_voices()
	# v3.0: share code codec, cross-device remote friends, duet & tour records
	assert(GameData.is_level_unlocked(16), "v3 chapter #17 fate must start unlocked")
	var my_card_code := GameData.build_friend_card_code()
	assert(my_card_code.begins_with(GameData.SHARE_PREFIX))
	var dec_card := GameData.decode_share_code(my_card_code)
	assert(bool(dec_card.ok) and str(dec_card.type) == "card")
	assert(not bool(GameData.decode_share_code("INVALID").ok))
	var remote_card: Dictionary = (dec_card.card as Dictionary).duplicate(true)
	remote_card["nickname"] = "远方钢琴师"
	assert(bool(GameData.import_remote_friend(remote_card).ok))
	GameData.load_save()
	assert(GameData.resume_or_create_guest())
	var fcards := GameData.get_friend_cards()
	var found_remote := false
	for fc in fcards:
		if str(fc.nickname) == "远方钢琴师" and bool(fc.get("imported", false)):
			found_remote = true
	assert(found_remote, "Remote friend must persist across reload")
	var rcode := GameData.build_relay_code({"level_id": "fate", "instrument": "violin", "accuracy": 95, "score": 21000, "stars": 3}, "PPPGMMP")
	var dec_relay := GameData.decode_share_code(rcode)
	assert(bool(dec_relay.ok) and str(dec_relay.type) == "relay" and str(dec_relay.relay.mask) == "PPPGMMP")
	assert(GameData.remove_friend("远方钢琴师"))
	var d_res := GameData.record_duet_result(16, "violin", "cello", 24000, 92.0, 28, {"score": 12000, "accuracy": 91.0}, {"score": 12000, "accuracy": 93.0})
	assert(bool(d_res.passed) and int(d_res.stars) == 3 and GameData.get_part_stars("fate", "violin") == 3 and GameData.get_part_stars("fate", "cello") == 3)
	var t_res := GameData.record_tour_result("tour_vienna", 48000, 94.0, 40, true)
	assert(bool(t_res.passed) and bool(t_res.first_clear) and bool(GameData.get_tour_record("tour_vienna").get("cleared", false)))
	print("  OK workshop, migration, practice, master rewards, 12 tasks and v3.0 systems")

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
	p1["owned_hit_fx"] = ["fx_prism", "fx_gold_notes", "fx_petal", "fx_celestial"]
	p1["equipped_hit_fx"] = "fx_prism"
	p1["owned_auras"] = ["aura_none", "aura_staff", "aura_starlight", "aura_baroque"]
	p1["equipped_aura"] = "aura_staff"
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
	p1["stats"] = {"plays_passed": 3, "customizations_equipped_count": 1, "three_star_clears": 2}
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
			show_levels()
		"levels_v22":
			_ensure_qa_state()
			GameData.mod_mirror = true
			GameData.mod_hidden = true
			GameData.selected_level_index = 11
			GameData.selected_instrument = "guzheng"
			show_levels()
		"play_hidden":
			_prepare_fresh_qa_account()
			GameData.mod_mirror = false
			GameData.mod_hidden = true
			GameData.selected_level_index = 11
			GameData.selected_instrument = "guzheng"
			show_play()
			_current_screen._qa_seek(26, -0.05, false)
		"pause_cal":
			_prepare_fresh_qa_account()
			GameData.mod_mirror = false
			GameData.mod_hidden = false
			GameData.selected_level_index = 0
			GameData.selected_instrument = "flute"
			show_play()
			_current_screen._set_paused(true)
			_current_screen._cal_open()
			_current_screen._cal_clock = 1.812
			for k in 5:
				_current_screen._cal_clock = float(k) * 0.600 + 0.018
				_current_screen._cal_tap()
		"stage_v22":
			_prepare_fresh_qa_account()
			var prof := GameData.get_profile()
			prof.unlocked_parts["twinkle"] = ["flute", "clarinet"]
			prof.part_stars["twinkle:flute"] = 3
			prof.part_stars["twinkle:clarinet"] = 3
			prof.unlocked_parts["clouds"] = ["guzheng", "flute", "erhu"]
			prof.part_stars["clouds:guzheng"] = 3
			prof.part_stars["clouds:flute"] = 2
			GameData.stage_jukebox = true
			GameData.selected_level_index = 11
			GameData.selected_instrument = "guzheng"
			AudioSynth.set_ensemble_tempo_scale(1.15)
			show_stage()
		"friends_folio":
			_prepare_fresh_qa_account()
			var f1 := GameData._make_default_profile("指挥小星", "", "violin")
			f1.equipped_skin = "skin_royal_gold"
			f1.equipped_back = "back_wings"
			f1.equipped_podium = "podium_vienna"
			f1.equipped_aura = "aura_baroque"
			f1.part_stars = {"twinkle:flute": 3, "twinkle:clarinet": 3, "clouds:guzheng": 3}
			f1.part_master_cleared = {"twinkle:flute": true, "clouds:guzheng": true}
			f1.stats = {"plays_passed": 3, "three_star_clears": 3, "full_combo_clears": 2, "all_perfect_clears": 1, "accent_hits_total": 18, "customizations_equipped_count": 3}
			f1.owned_skins = ["skin_classic", "skin_royal_gold"]
			f1.owned_backs = ["back_none", "back_wings"]
			GameData.accounts["指挥小星"] = f1
			var f2 := GameData._make_default_profile("古筝雅客", "", "guzheng")
			f2.part_stars = {"clouds:guzheng": 2}
			GameData.accounts["古筝雅客"] = f2
			GameData.get_profile()["friends"] = ["古筝雅客", "指挥小星"]
			show_friends()
			_current_screen._open_folio(_current_screen._cards[0])
		"costumes_v22":
			_prepare_ephemeral_qa_state()
			show_costumes()
			_current_screen._switch_tab(1)
			_current_screen._inst_index = GameData.AVATAR_CHOICES.find("guzheng")
			_current_screen._set_showcase(false)
		"levels_guofeng", "play_chord_accent":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 11
			GameData.selected_instrument = "guzheng"
			if _qa_current_name == "levels_guofeng":
				show_levels()
			else:
				show_play()
				_current_screen._qa_seek(0, -0.23, false)
		"stage_mixer":
			_prepare_fresh_qa_account()
			var lvl := GameData.get_level(15)
			var prof := GameData.get_profile()
			prof.unlocked_parts[lvl.id] = lvl.instruments.duplicate()
			for inst in lvl.instruments:
				prof.part_stars["%s:%s" % [lvl.id, inst]] = 3
			prof.part_master_cleared["%s:violin" % lvl.id] = true
			prof.equipped_skin = "skin_royal_gold"
			GameData.selected_level_index = 15
			GameData.selected_instrument = "marimba"
			show_stage()
			_current_screen._mix("flute", false)
		"levels-five", "stage-five":
			_prepare_fresh_qa_account()
			var prof := GameData.get_profile()
			prof["unlocked_parts"]["new_world"] = GameData.LEVELS[5]["instruments"].duplicate()
			prof["part_stars"]["spring:flute"] = 3
			prof["equipped_aura"] = "aura_baroque"
			GameData.selected_level_index = 5
			GameData.selected_instrument = "clarinet"
			if _qa_current_name == "levels-five":
				show_levels()
			else:
				show_stage()
		"stage-three", "stage-hats-three", "stage-hats-four":
			_prepare_fresh_qa_account()
			var idx := 8 if _qa_current_name == "stage-hats-four" else 7
			var level := GameData.get_level(idx)
			var prof := GameData.get_profile()
			prof["unlocked_parts"][level["id"]] = level["instruments"].duplicate()
			prof["equipped_aura"] = "aura_baroque"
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
		"hit", "hit-gold", "hit-petal", "hit-celestial":
			_prepare_fresh_qa_account()
			var fx_map := {"hit": "fx_prism", "hit-gold": "fx_gold_notes", "hit-petal": "fx_petal", "hit-celestial": "fx_celestial"}
			var fid: String = fx_map[_qa_current_name]
			var prof := GameData.get_profile()
			if not (fid in prof["owned_hit_fx"]):
				prof["owned_hit_fx"].append(fid)
			prof["equipped_hit_fx"] = fid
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
		"result", "result_calibrate":
			_prepare_fresh_qa_account()
			var prof := GameData.get_profile()
			GameData.selected_level_index = 11
			GameData.selected_instrument = "guzheng"
			prof.unlocked_parts.clouds = ["guzheng", "flute"]
			prof.equipped_podium = "podium_celadon"
			prof.equipped_back = "back_ink_fan"
			prof.equipped_aura = "aura_staff"
			prof.coins += 125
			var sample_timings: Array = []
			if _qa_current_name == "result_calibrate":
				for i in 24:
					sample_timings.append({"grade": "perfect" if i % 3 != 0 else "good", "ms": 22 + (i % 5) * 4})
			GameData.last_result = {
				"level_idx": 11, "level_id": "clouds", "level_name": "彩云追月",
				"instrument": "guzheng", "instrument_name": "古筝",
				"play_mode": "master", "accent_hits": 6, "accent_total": 6,
				"score": 32640, "accuracy": 94.0, "max_combo": 32, "stars": 3,
				"passed": true, "coins_earned": 125,
				"counts": {"perfect": 43, "good": 5, "offset": 0, "miss": 2},
				"timings": sample_timings,
				"newly_unlocked_part": "flute", "newly_unlocked_level": "蓝色多瑙河",
			}
			show_result()
			if _current_screen.has_method("setup_qa_result_frame"):
				_current_screen.setup_qa_result_frame()
		"costumes_skins", "costumes_back", "costumes_back_guzheng", "costumes_podium":
			_prepare_ephemeral_qa_state()
			show_costumes()
			var tab := 0 if _qa_current_name == "costumes_skins" else (2 if _qa_current_name == "costumes_podium" else 1)
			_current_screen._switch_tab(tab)
			_current_screen._choose(_current_screen._visible_options()[3 if tab == 0 else 2])
			if _qa_current_name == "costumes_back_guzheng":
				_current_screen._inst_index = GameData.AVATAR_CHOICES.find("guzheng")
				_current_screen._set_showcase(false)
		"costumes", "studio-fx":
			_ensure_qa_state()
			GameData.accounts["乐手小雪"]["equipped_hit_fx"] = "fx_gold_notes"
			show_costumes()
			_current_screen._switch_tab(3)
			_current_screen._choose(GameData.get_hit_fx_by_id("fx_gold_notes"))
		"themes", "auras":
			_ensure_qa_state()
			show_costumes()
			_current_screen._switch_tab(4 if _qa_current_name == "themes" else 5)
			if _qa_current_name == "auras":
				_current_screen._choose(GameData.get_aura_by_id("aura_baroque"))
		"theme-swan", "theme-crimson", "theme-jade":
			_prepare_fresh_qa_account()
			show_costumes()
			_current_screen._switch_tab(4)
			_current_screen._choose(GameData.get_theme_by_id(_qa_current_name.replace("-", "_")))
		"levels-locked":
			_prepare_fresh_qa_account()
			show_levels(10, "cello", 0)
		"tasks", "tasks_page2":
			_ensure_qa_state()
			show_tasks()
			if _qa_current_name == "tasks_page2":
				_current_screen._switch_page(1)
		"friends":
			_ensure_qa_state()
			show_friends()
		"friends-page":
			_prepare_fresh_qa_account()
			var aura_cycle := ["aura_none", "aura_staff", "aura_starlight", "aura_baroque"]
			for i in 8:
				var nick := "乐手 %02d" % (i + 1)
				var profile := GameData._make_default_profile(nick, "", GameData.AVATAR_CHOICES[i])
				profile.equipped_skin = GameData.CONDUCTOR_SKINS[i % 6].id
				profile.equipped_back = GameData.BACK_ORNAMENTS[i % 5].id
				profile.equipped_podium = GameData.STAGE_PODIUMS[i % 4].id
				profile["equipped_aura"] = aura_cycle[i % aura_cycle.size()]
				GameData.accounts[nick] = profile
				if i < 7:
					GameData.get_profile()["friends"].append(nick)
			show_friends()
		"start_v3":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 16
			GameData.selected_instrument = "violin"
			show_start()
		"stage_v3":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 18 # 梁祝 (4 parts)
			GameData.selected_instrument = "guzheng"
			show_stage()
		"play_trill_gliss":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 18 # 梁祝 guzheng starts with glissando!
			GameData.selected_instrument = "guzheng"
			var ps := _mount("res://scripts/PlayScreen.gd", [18, "guzheng", false, "normal", false, false])
			ps.finish_requested.connect(show_result)
			ps.back_requested.connect(show_stage)
			ps._qa_seek(0, -0.35, false)
		"play_trill":
			_prepare_fresh_qa_account()
			GameData.selected_level_index = 16 # 命运交响曲 violin includes trill!
			GameData.selected_instrument = "violin"
			show_play()
			var t_idx := 0
			for i in _current_screen.notes.size():
				if _current_screen.notes[i].kind == "trill":
					t_idx = i
					break
			_current_screen._qa_seek(t_idx, -0.35, false)
		"play_relay":
			_prepare_fresh_qa_account()
			show_play_relay(18, "guzheng", {"nickname": "杭州二胡手", "inst": "erhu", "skin": "skin_guofeng", "back": "back_ink_fan", "podium": "podium_celadon", "mask": "20P"})
			_current_screen._qa_seek(1, -0.25, true)
		"duet_coop":
			_prepare_fresh_qa_account()
			show_duet(16, "violin", "cello")
			_current_screen.setup_qa_duet_frame()
		"tour_hub":
			_prepare_fresh_qa_account()
			GameData.get_profile()["tour_records"] = {"tour_vienna": {"cleared": true, "best_score": 52400, "best_acc": 96, "stars": 3}}
			show_tour()
		"studio_jam":
			_prepare_fresh_qa_account()
			show_studio()
			_current_screen._select_inst("guzheng")
			_current_screen._note_on(4, "D")
		"friends_share":
			_prepare_fresh_qa_account()
			var rcode_qa := GameData.build_relay_code({"level_id": "butterfly", "instrument": "erhu", "accuracy": 96, "score": 18240, "stars": 3}, "12P2G")
			var dec_qa := GameData.decode_share_code(rcode_qa)
			if bool(dec_qa.ok):
				var card_qa: Dictionary = (dec_qa.card as Dictionary).duplicate(true)
				card_qa["nickname"] = "杭州古筝手"
				card_qa["skin"] = "skin_guofeng"
				card_qa["back"] = "back_ink_fan"
				card_qa["podium"] = "podium_celadon"
				card_qa["stars"] = 48
				GameData.import_remote_friend(card_qa)
			show_friends()
		"result_relay":
			_prepare_fresh_qa_account()
			var prof := GameData.get_profile()
			GameData.selected_level_index = 18
			GameData.selected_instrument = "guzheng"
			GameData.last_result = {
				"level_idx": 18, "level_id": "butterfly", "level_name": "梁祝",
				"instrument": "guzheng", "instrument_name": "古筝",
				"play_mode": "normal", "accent_hits": 4, "accent_total": 4,
				"score": 28450, "accuracy": 96.0, "max_combo": 26, "stars": 3,
				"passed": true, "coins_earned": 70, "relay_bonus": 25,
				"relay_partner": {"nickname": "杭州二胡手", "inst": "erhu"},
				"hit_mask": "26P",
				"counts": {"perfect": 26, "good": 2, "offset": 0, "miss": 0},
				"timings": [],
			}
			show_result()
			if _current_screen.has_method("setup_qa_result_frame"):
				_current_screen.setup_qa_result_frame()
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

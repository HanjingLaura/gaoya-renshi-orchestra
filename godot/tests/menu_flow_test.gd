extends Node

const MAIN := preload("res://scenes/Main.tscn")

var _main
var _checks := 0
var _failures := 0
var _path := "user://menu-test-%d.json" % OS.get_process_id()

func _ready() -> void:
	GameData.set_save_path_override(_path)
	GameData.load_save()
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await _test_performance()
	await _test_shop()
	await _test_claims()
	await _test_mixer()
	await _test_accounts()
	await _test_v30_screens()
	_main.queue_free()
	await get_tree().process_frame
	_test_legacy_profile()
	_test_damaged_profile()
	AudioSynth.stop_ensemble_preview()
	AudioSynth.stop_all_voices()
	var release := Time.get_ticks_msec() + 240
	while Time.get_ticks_msec() < release:
		await get_tree().process_frame
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))
	print("MENU FLOW TEST: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)

func _check(ok: bool, description: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(description)

func _screen(name: String) -> bool:
	var file: String = _main._current_screen.get_script().resource_path.get_file()
	var ok := file == name + "Screen.gd"
	_check(ok, "Expected %s, got %s" % [name, file])
	return ok

func _click(x: float, y: float) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(x, y)
	get_viewport().push_input(motion, true)
	for down in [true, false]:
		var button := InputEventMouseButton.new()
		button.position = motion.position
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = down
		get_viewport().push_input(button, true)
	await get_tree().process_frame

func _key(code: Key) -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.pressed = down
		key.keycode = code
		get_viewport().push_input(key, true)
	await get_tree().process_frame

func _test_performance() -> void:
	_check(GameData.current_user == "游客", "First run should enter as guest")
	if not _screen("Start"):
		return
	await _click(987, 376)
	if not _screen("Play"):
		return
	var play = _main._current_screen
	_check(not play._demo and play.instrument == "flute", "Quick play must start a scored performance")
	await _key(KEY_ESCAPE)
	_check(play.paused, "Escape should pause manual play")
	play._exit_performance()
	await get_tree().process_frame
	if not _screen("Stage"):
		return
	_check(_main._current_screen._preview.disabled, "Stage preview must stay disabled until a part is cleared")
	await _key(KEY_ESCAPE)
	if not _screen("Levels"):
		return
	var levels = _main._current_screen
	_check(AudioSynth.is_ensemble_playing(), "Selecting an available song should preview it")
	await _key(KEY_SPACE)
	_check(not AudioSynth.is_ensemble_playing(), "Stopping preview should silence it")
	_check(levels._cards.size() == 20 and levels._stars.max == 228, "Expected 20 songs and 76 three-star parts")
	await _click(900, 560)
	_check(GameData.selected_play_mode == "practice", "Practice selection")
	await _click(1100, 560)
	_check(GameData.selected_play_mode == "master", "Master selection")
	await _click(751, 38)
	await _click(226, 339)
	await _key(KEY_LEFT)
	_check(levels._selected_idx == 10 and levels._selected_inst == "cello", "Wrong song or part")
	_check(levels._play.disabled and levels._stage.disabled, "Locked performance is accessible")
	await _key(KEY_ENTER)
	if not _screen("Levels"):
		return
	var save := FileAccess.get_file_as_string(_path)
	var profile := GameData.get_profile().duplicate(true)
	await _click(975, 120)
	if not _screen("Play"):
		return
	play = _main._current_screen
	_check(play._demo and play._play_mode == "normal" and play.instrument == "cello" and play.level_idx == 10, "Demo selection changed")
	await _key(KEY_ESCAPE)
	if not _screen("Levels"):
		return
	levels = _main._current_screen
	_check(levels._selected_idx == 10 and levels._selected_inst == "cello" and levels._diff_filter == 3, "Demo lost song, part or difficulty")
	_check(save == FileAccess.get_file_as_string(_path) and profile == GameData.get_profile(), "Demo changed saved progress")
	_check(GameData.selected_level_index == 0 and GameData.selected_instrument == "flute", "Demo became the default song")
	await _click(438, 39)
	await get_tree().process_frame
	levels._select(19)
	await get_tree().process_frame
	_check(levels._part_row.get_child_count() == 5 and levels._part_row.get_global_rect().end.x <= 1280, "Five-part layout")
	var card: Button = levels._cards.back()
	var visible: Rect2 = levels._scroll.get_global_rect()
	_check(visible.encloses(card.get_global_rect()), "Selected song %s outside %s" % [card.get_global_rect(), visible])
	await _key(KEY_ESCAPE)
	if not _screen("Start"):
		return
	await _click(979, 473)
	if not _screen("Levels"):
		return
	_check(_main._current_screen._selected_idx == 0, "Locked selection should be discarded on return")
	await _click(998, 650)
	if not _screen("Play"):
		return
	_check(_main._current_screen._play_mode == "master", "Mode did not reach scored play")
	_main._current_screen._exit_performance()
	await get_tree().process_frame
	await _key(KEY_ESCAPE)
	await _click(690, 560)
	_check(GameData.selected_play_mode == "normal", "Reset to normal")
	levels = _main._current_screen
	levels._toggle_mirror()
	levels._toggle_hidden()
	_check(GameData.mod_mirror and GameData.mod_hidden, "Mirror and Hidden modifier toggles")
	levels._toggle_mirror()
	levels._toggle_hidden()
	_check(not GameData.mod_mirror and not GameData.mod_hidden, "Modifiers reset cleanly")
	var prev_idx := int(levels._selected_idx)
	var prev_inst := str(levels._selected_inst)
	await _key(KEY_X)
	_check(int(levels._selected_idx) != prev_idx or str(levels._selected_inst) != prev_inst or GameData.is_level_unlocked(int(levels._selected_idx)), "Random encore selects an unlocked part")
	levels._select(0)
	levels._selected_inst = "flute"
	GameData.record_play_result(0, "flute", 8500, 94.0, 22, {})
	await _key(KEY_DOWN)
	await _key(KEY_ESCAPE)
	_check(GameData.selected_level_index == 1, "Lobby did not retain the new playable song")

func _test_shop() -> void:
	_main.show_costumes()
	await get_tree().process_frame
	if not _screen("Costumes"):
		return
	var shop = _main._current_screen
	var profile := GameData.get_profile()
	var balance := int(profile.coins)
	var labels := ["指挥礼服", "荣耀背饰", "专属台座", "打击特效", "演出皮肤", "舞台光环"]
	var before := profile.duplicate(true)
	for i in 6:
		var tab: Button = shop._tabs[i]
		var center := tab.get_global_rect().get_center()
		await _click(center.x, center.y)
		_check(tab.text == labels[i] and shop._items.size() == [6, 5, 4, 4, 4, 4][i], "Workshop tab " + labels[i])
		for card in shop._items:
			_check(card.position.y >= 188 and card.get_rect().end.y <= 502, "Card bounds " + labels[i])
		_check(not shop._previewing, "Preview discarded on tab change")
		await _click(903 if i < 2 else 1069, 254)
		_check(shop._previewing and profile == before, "Preview must not modify profile")
		if i == 1:
			await _click(368, 581)
			for j in 16:
				await _click(464, 627)
				_check(not shop._conductor and shop._inst_index == (j + 1) % 16, "Musician cycle")
	await _click(688, 112)
	_check(shop._conductor, "Skin tab returns to conductor")
	await _click(688, 160)
	await _click(1069, 254)
	_check(shop._previewing and profile.coins == balance and profile.equipped_hit_fx == "fx_prism", "Hit FX preview should not buy an item")
	await _click(906, 653)
	_check(profile.equipped_hit_fx == "fx_gold_notes" and profile.coins == balance - 50, "Failed to purchase hit FX")
	await _click(906, 160)
	await _click(1069, 254)
	_check(shop._backdrop.texture == ConcertUI.stage_texture("theme_swan") and profile.equipped_theme == "theme_classic", "Theme preview changed saved stage")
	await _click(906, 653)
	_check(profile.equipped_theme == "theme_swan" and profile.coins == balance - 110, "Theme purchase failed")
	# Preview theme_jade (card 3) then switch to Tab 5 (Auras) to discard preview
	await _click(1069, 414)
	_check(shop._backdrop.texture == ConcertUI.stage_texture("theme_jade"), "Theme did not preview")
	await _click(1124, 160)
	_check(shop._backdrop.texture == ConcertUI.stage_texture("theme_swan"), "Theme preview was not discarded on tab change")
	profile.coins = 500
	for i in 3:
		await _click(688 + i * 218, 112)
		await _click(903 if i < 2 else 1069, 254)
		var price := int(shop._selection.price)
		var prior := int(profile.coins)
		await _click(906, 653)
		_check(profile[shop.EQUIPPED[i]] == shop._selection.id and profile.coins == prior - price, "Purchase " + labels[i])
		await _click(906, 653)
		_check(profile.coins == prior - price, "No duplicate purchase")
	await _key(KEY_ESCAPE)
	_screen("Start")

func _test_claims() -> void:
	_main.show_tasks()
	await get_tree().process_frame
	var tasks = _main._current_screen
	var balance := int(GameData.get_profile().coins)
	var available := int(tasks._unclaimed)
	_check(available >= 30, "No reward for completing a part")
	await _click(1152, 142)
	_check(GameData.get_profile().coins == balance + 30, "Claimed the wrong reward")
	await _click(1152, 142)
	_check(GameData.get_profile().coins == balance + 30, "Reward could be claimed twice")
	await _click(239, 625)
	_check(GameData.get_profile().coins == balance + available and tasks._all.disabled, "Claim-all left a reward outstanding")
	_check(GameData.TASK_DEFS.size() == 12 and tasks._tab_btns.size() == 2, "Expected 12 tasks across 2 pages")
	await _click(728, 38)
	_check(tasks._page == 1 and tasks._claims.size() == 6, "Switch to tasks page 2")

func _test_mixer() -> void:
	var before := GameData.get_profile().duplicate(true)
	var profile := GameData.get_profile()
	var lvl := GameData.get_level(15)
	profile.unlocked_parts[lvl.id] = lvl.instruments.duplicate()
	for inst in lvl.instruments:
		profile.part_stars["%s:%s" % [lvl.id, inst]] = 3
	GameData.selected_level_index = 15
	_main.show_stage()
	await get_tree().process_frame
	var stage = _main._current_screen
	_check(stage._mixers.size() == 5 and AudioSynth.is_ensemble_playing(), "Five mixer columns")
	var events: Array = AudioSynth._seq_events
	for button in stage._mixers.violin:
		var point: Vector2 = button.get_global_rect().get_center()
		await _click(point.x, point.y)
		if not _screen("Stage"):
			return
		_check(is_same(events, AudioSynth._seq_events), "Mixer restarted playback")
		if button.text == "SOLO":
			_check(not AudioSynth.is_ensemble_part_muted("violin") and AudioSynth.is_ensemble_part_muted("flute"), "Solo isolates violin")
			await _click(point.x, point.y)
			_check(not AudioSynth.is_ensemble_part_muted("flute"), "Solo releases")
		else:
			_check(AudioSynth.is_ensemble_part_muted("violin"), "Mute toggles")
			_check(stage._unmute_all.visible, "Unmute-all button appears when a part is muted")
	stage._reset_mixers()
	_check(not AudioSynth.has_any_muted_part() and not stage._unmute_all.visible, "Unmute-all resets mute state")
	stage._cycle_tempo()
	_check(is_equal_approx(AudioSynth.get_ensemble_tempo_scale(), 1.15), "Stage tempo cycles to 1.15x")
	_check(is_same(events, AudioSynth._seq_events), "Tempo change must not rebuild sequence events")
	stage._toggle_jukebox()
	_check(GameData.stage_jukebox, "Stage jukebox enables")
	stage._toggle_jukebox()
	stage._choose_mode(2)
	_check(GameData.selected_play_mode == "master", "Stage mode switcher sets master")
	GameData.selected_play_mode = "normal"
	GameData.accounts[GameData.current_user] = before
	GameData.selected_level_index = 1
	AudioSynth.stop_ensemble_preview()

func _test_accounts() -> void:
	_main.show_start()
	await get_tree().process_frame
	await _click(117, 51)
	if not _screen("Login"):
		return
	var login = _main._current_screen
	await _click(1057, 182)
	for i in 16:
		login._cycle_avatar(1)
		_check(login._avatar_idx == (i + 1) % 16, "Login avatar cycling")
	await _click(476, 613)
	login._nickname.text = "试奏乐手"
	login._password.text = "1234"
	await _click(920, 588)
	_check(GameData.current_user == "试奏乐手" and GameData.get_profile().avatar == GameData.AVATAR_CHOICES[1], "New player or avatar was not saved")
	_check(GameData.selected_level_index == 0 and not GameData.is_level_unlocked(1), "Progress leaked across accounts")
	GameData.load_save()
	_check(not GameData.resume_or_create_guest(), "Protected profile auto-login")
	_main.show_login()
	await get_tree().process_frame
	await _key(KEY_ESCAPE)
	if not _screen("Login"):
		return
	_main._current_screen._pick("游客")
	await get_tree().process_frame
	_check(GameData.current_user == "游客" and GameData.get_profile().equipped_theme == "theme_swan", "Guest progress not restored")
	for i in 6:
		var nick := "合奏%d" % i
		GameData.accounts[nick] = GameData._make_default_profile(nick, "", "flute")
	_main.show_friends()
	await get_tree().process_frame
	var friends = _main._current_screen
	friends._add_friend("试奏乐手")
	for i in 6:
		friends._add_friend("合奏%d" % i)
	await get_tree().process_frame
	_check(friends._page == 1 and friends._grid.get_child_count() == 1, "Seventh friend did not open a new page")
	friends._remove("合奏5")
	await get_tree().process_frame
	_check(friends._page == 0 and friends._grid.get_child_count() == 6, "Last friend removal left an empty page")
	friends._open_folio(friends._cards[0])
	_check(friends._folio_modal.visible and not friends._folio_friend.is_empty(), "Friend folio modal opens")
	await _key(KEY_ESCAPE)
	_check(not friends._folio_modal.visible, "Esc closes friend folio before leaving screen")

func _test_v30_screens() -> void:
	_main.show_start()
	await get_tree().process_frame
	var menu: Array = _main._current_screen._menu
	_check(menu.size() == 6, "Lobby has six icon buttons")
	for i in menu.size() - 1:
		_check(not menu[i].get_rect().intersects(menu[i + 1].get_rect()), "Lobby buttons must not overlap")
	for item in [[879, "Tour"], [961, "Studio"]]:
		await _click(item[0], 583)
		if not _screen(item[1]):
			return
		await _key(KEY_ESCAPE)
		if not _screen("Start"):
			return
	await _key(KEY_T)
	if not _screen("Tour"):
		return
	await _key(KEY_ESCAPE)
	if not _screen("Start"):
		return
	await _key(KEY_J)
	if not _screen("Studio"):
		return
	var studio = _main._current_screen
	studio._select_inst("guzheng")
	studio._note_on(0, "A")
	studio._note_off(0)
	await _key(KEY_ESCAPE)
	if not _screen("Start"):
		return
	_main.show_duet(16, "violin", "cello")
	await get_tree().process_frame
	if not _screen("DuetPlay"):
		return
	var duet = _main._current_screen
	_check(duet.insts == ["violin", "cello"], "Duet binds both parts")
	await _key(KEY_ESCAPE)
	_screen("Stage")
	_main.show_friends()
	await get_tree().process_frame
	var fr = _main._current_screen
	var code := GameData.build_relay_code({"level_id": "butterfly", "instrument": "erhu", "accuracy": 95, "score": 19000, "stars": 3}, "10P")
	# Simulate a code sent by a remote friend (not the current account itself)
	var b64 := code.substr(GameData.SHARE_PREFIX.length()).replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var payload: Dictionary = JSON.parse_string(Marshalls.base64_to_raw(b64).get_string_from_utf8())
	payload["n"] = "远方二胡手"
	var friend_b64 := Marshalls.raw_to_base64(JSON.stringify(payload).to_utf8_buffer()).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")
	fr._add_friend(GameData.SHARE_PREFIX + friend_b64)
	_check(fr._relay_modal.visible, "Importing relay code opens invite modal")
	await _key(KEY_ESCAPE)
	_check(not fr._relay_modal.visible, "Esc closes relay invite modal")

func _test_legacy_profile() -> void:
	GameData.accounts = {"旧档": {
		"coins": 525,
		"avatar": "discontinued",
		"owned_costumes": ["hat", "baton", "cape", "monocle"],
		"equipped_costumes": ["bow_tie", "baton", "cape", "monocle"],
		"owned_themes": ["theme_jade"],
		"equipped_theme": "theme_jade",
		"owned_auras": ["aura_staff"],
		"friends": [{"nickname": "missing"}]
	}}
	GameData.current_user = "旧档"
	GameData.save_data()
	GameData.load_save()
	_check(GameData.resume_or_create_guest(), "Cannot resume an older local profile")
	var profile := GameData.get_profile()
	_check(profile.coins == 525 and profile.avatar == "flute", "Old profile fields missing")
	_check(not profile.has("owned_costumes") and not profile.has("equipped_costumes"), "Obsolete costume fields were not removed cleanly")
	_check(profile.equipped_hit_fx == "fx_prism" and "fx_prism" in profile.owned_hit_fx, "Default hit FX missing after migration")
	_check(profile.equipped_theme == "theme_jade" and "theme_classic" in profile.owned_themes and "aura_staff" in profile.owned_auras, "Migrating profiles removed owned items")
	_check(profile.friends.is_empty(), "Stale friend survived migration")

func _test_damaged_profile() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	var damaged := '{"accounts":{"previous":'
	file.store_string(damaged)
	file.close()
	GameData.load_save()
	_check(GameData.resume_or_create_guest(), "Could not recover from an unreadable save")
	_check(FileAccess.get_file_as_string(_path + ".bak") == damaged, "Guest creation overwrote the old save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path + ".bak"))
	GameData.load_save()
	_check(GameData.resume_or_create_guest() and GameData.current_user == "游客", "New profile did not survive restart")

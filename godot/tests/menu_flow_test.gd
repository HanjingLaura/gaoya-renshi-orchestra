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
	await _test_accounts()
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
	_check(play._demo and play.instrument == "cello" and play.level_idx == 10, "Demo selection changed")
	await _key(KEY_ESCAPE)
	if not _screen("Levels"):
		return
	levels = _main._current_screen
	_check(levels._selected_idx == 10 and levels._selected_inst == "cello" and levels._diff_filter == 3, "Demo lost song, part or difficulty")
	_check(save == FileAccess.get_file_as_string(_path) and profile == GameData.get_profile(), "Demo changed saved progress")
	_check(GameData.selected_level_index == 0 and GameData.selected_instrument == "flute", "Demo became the default song")
	await _click(438, 39)
	await get_tree().process_frame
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
	await _click(1069, 278)
	_check(shop._trying_on and profile.coins == balance and "outfit_classic" in profile.equipped_costumes, "Preview should not buy an item")
	await _click(906, 653)
	_check("outfit_tuxedo" in profile.equipped_costumes and profile.coins == balance - 40, "Failed to purchase outfit")
	await _click(906, 653)
	_check(not shop._trying_on and "outfit_classic" in profile.equipped_costumes and "outfit_tuxedo" not in profile.equipped_costumes and profile.coins == balance - 40, "Reverting outfit did not restore classic default or cost coins")
	await _click(908, 124)
	await _click(1071, 256)
	_check(shop._backdrop.texture == ConcertUI.stage_texture("theme_swan") and profile.equipped_theme == "theme_classic", "Theme preview changed saved stage")
	await _click(846, 645)
	_check(profile.equipped_theme == "theme_swan" and profile.coins == balance - 100, "Theme purchase failed")
	await _click(1013, 403)
	_check(shop._backdrop.texture == ConcertUI.stage_texture("theme_jade"), "Theme did not switch")
	await _click(1127, 130)
	_check(shop._backdrop.texture == ConcertUI.stage_texture("theme_swan"), "Theme preview was not discarded on tab change")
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

func _test_accounts() -> void:
	_main.show_start()
	await get_tree().process_frame
	await _click(117, 51)
	if not _screen("Login"):
		return
	var login = _main._current_screen
	await _click(1057, 182)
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
	_check("back_crest" in profile.owned_costumes and "outfit_cape" in profile.owned_costumes and "face_monocle" in profile.owned_costumes and "hat" not in profile.owned_costumes, "Old costume ownership did not migrate cleanly")
	_check("outfit_cape" in profile.equipped_costumes and "hat_fedora" in profile.equipped_costumes and "face_monocle" in profile.equipped_costumes and "back_crest" in profile.equipped_costumes, "Old equipped costumes did not migrate cleanly")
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

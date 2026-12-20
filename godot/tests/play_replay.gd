extends Node

# One deterministic end-to-end performance, suitable for Godot Movie Maker.
# --path godot --fixed-fps 60 --write-movie /tmp/orchestra.avi res://tests/play_replay.tscn
# Add -- --tour to exercise the real lobby, song selection and stage first.
# Input is injected only in this test scene, never in the live game.
const LEVEL := 8
const INSTRUMENT := "flute"

var _play
var _router
var _intro_frame := 0
var _results
var _clock := 1.12
var _events: Array[Dictionary] = []
var _next := 0
var _save_path := ""
var _finished_at := 0.0
var _passed := false

func _ready() -> void:
	_save_path = "user://replay-test-%d.json" % OS.get_process_id()
	GameData.set_save_path_override(_save_path)
	GameData.accounts.clear()
	GameData.current_user = ""
	GameData.register_account("演奏回放", "", INSTRUMENT)
	var profile := GameData.get_profile()
	# Isolated progression fixture for the ninth song's second instrument.
	for idx in range(LEVEL + 1):
		var level := GameData.get_level(idx)
		var first := str(level.instruments[0])
		profile.part_stars["%s:%s" % [level.id, first]] = 3
		profile.unlocked_parts[level.id] = [first, level.instruments[1]]
	profile.last_level = LEVEL
	profile.last_instrument = INSTRUMENT
	GameData.selected_level_index = LEVEL
	GameData.selected_instrument = INSTRUMENT
	profile.owned_costumes = GameData.DEFAULT_COSTUMES + ["outfit_cape", "hat_plume", "face_monocle"]
	profile.equipped_costumes = ["outfit_cape", "hat_plume", "face_monocle"]
	profile.owned_auras.append("aura_starlight")
	profile.equipped_aura = "aura_starlight"
	AudioSynth.sync_from_settings()
	if "--tour" in OS.get_cmdline_user_args():
		_router = load("res://scenes/Main.tscn").instantiate()
		add_child(_router)
		return
	_play = load("res://scripts/PlayScreen.gd").new()
	_play.setup(LEVEL, INSTRUMENT)
	add_child(_play)
	_start_part()

func _key(code: Key) -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = down
		get_viewport().push_input(key, true)

func _tour_intro() -> void:
	_intro_frame += 1
	if _intro_frame == 156:
		_key(KEY_L)
	elif _intro_frame == 270:
		if not _router._current_screen.has_signal("level_selected"):
			push_error("Could not open the concert library")
			get_tree().quit(1)
			return
		_router._current_screen._stage.pressed.emit()
	elif _intro_frame == 390:
		_key(KEY_ENTER)
		_play = _router._current_screen
		if not _play.has_signal("finish_requested") or _play.instrument != INSTRUMENT or _play.level_idx != LEVEL:
			push_error("Wrong part after navigating through the stage")
			get_tree().quit(1)
			return
		_clock = 0.0
		_start_part()

func _start_part() -> void:
	_play.set_process(false)
	_play.finish_requested.connect(_show_results)
	for i in range(_play.notes.size()):
		var n: Dictionary = _play.notes[i]
		var time := float(n.hit_time) + 0.042 * sin(float(i) * 1.92)
		var key := int(_play.LANE_KEYS[int(n.lane)])
		_events.append({"time": time, "key": key, "down": true})
		var release := float(n.end_time) - 0.058 if n.kind == "half" else time + 0.080
		_events.append({"time": release, "key": key, "down": false})
	_events.sort_custom(func(a, b): return a.time < b.time)
	_play._start_usec = Time.get_ticks_usec() - roundi(_clock * 1000000.0)
	_play._process(0.0)

func _show_results() -> void:
	_finished_at = _clock
	var r := GameData.last_result
	_passed = r.all_perfect and r.full_combo and int(r.max_combo) == _play.notes.size() and int(r.fever_hits) == _play.notes.size() - 11 and r.broken_holds == 0
	print("Replay points %d, combo %d, FEVER +%d, ALL PERFECT %s" % [r.score, r.max_combo, r.fever_bonus, r.all_perfect])
	if _router:
		_results = _router._current_screen
		_passed = _passed and _results.has_signal("retry_requested")
	else:
		_play.queue_free()
		_results = load("res://scripts/ResultScreen.gd").new()
		add_child(_results)

func _process(delta: float) -> void:
	if _router and _intro_frame < 390:
		_tour_intro()
		return
	_clock += delta
	if _finished_at > 0.0:
		if _clock - _finished_at >= 1.95:
			AudioSynth.stop_all_voices()
			print("Replay %s" % ("passed" if _passed else "failed"))
			get_tree().quit(0 if _passed else 1)
		return
	if _clock > 21.0 or _play.paused:
		push_error("Replay interrupted before the last note")
		get_tree().quit(1)
		return
	# Pin wall time to the current movie frame before dispatching real viewport events.
	while _next < _events.size() and float(_events[_next].time) <= _clock:
		var ev := InputEventKey.new()
		ev.keycode = _events[_next].key
		ev.pressed = _events[_next].down
		_play._start_usec = Time.get_ticks_usec() - roundi(_clock * 1000000.0)
		get_viewport().push_input(ev, true)
		_next += 1
	_play._start_usec = Time.get_ticks_usec() - roundi(_clock * 1000000.0)
	_play._process(delta)

func _exit_tree() -> void:
	if not _save_path.is_empty() and FileAccess.file_exists(_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_save_path))

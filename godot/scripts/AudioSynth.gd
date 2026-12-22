extends Node

# Real multi-sampled orchestral audio engine for Godot 4 powered by FluidR3_GM SoundFont samples!
# 16 playable instruments, including koto, fiddle and shamisen as guofeng stand-ins.
# - Real-time playback: 48-voice native AudioStreamPlayer pool with orchestral stereo seating,
#   duration-accurate articulation envelopes, and warm wooden concert-hall Master reverb.
# - Offline WAV renderer: mixes the EXACT same FluidR3_GM samples with stereo Schroeder hall reverb
#   for listening samples (single-part solo & full aligned ensemble).

signal ensemble_cycle_finished()

const SAMPLE_ROOT := "res://assets/audio/samples"
const EXPORT_RATE := 24000.0
const VOICE_POOL_SIZE := 48
const INSTRUMENT_MOTIFS := {
	"flute": [[0.0, 76, 0.16], [0.16, 79, 0.16], [0.32, 84, 0.34]],
	"clarinet": [[0.0, 67, 0.17], [0.17, 72, 0.17], [0.34, 76, 0.32]],
	"trombone": [[0.0, 52, 0.18], [0.18, 55, 0.18], [0.36, 59, 0.36]],
	"french_horn": [[0.0, 55, 0.20], [0.20, 62, 0.18], [0.38, 67, 0.36]],
	"drum_kit": [[0.0, 36, 0.14], [0.18, 38, 0.12], [0.34, 42, 0.12], [0.46, 36, 0.18]],
	"oboe": [[0.0, 69, 0.18], [0.18, 72, 0.18], [0.36, 74, 0.32]],
	"violin": [[0.0, 67, 0.15], [0.15, 71, 0.15], [0.30, 74, 0.15], [0.45, 79, 0.30]],
	"cello": [[0.0, 48, 0.20], [0.20, 55, 0.20], [0.40, 60, 0.36]],
	"piano": [[0.0, 60, 0.16], [0.12, 64, 0.16], [0.24, 67, 0.16], [0.36, 72, 0.42]],
	"snare_drum": [[0.0, 40, 0.11], [0.14, 38, 0.11], [0.26, 38, 0.11], [0.38, 40, 0.18]],
	"guzheng": [[0.0, 60, 0.18], [0.12, 62, 0.18], [0.24, 64, 0.18], [0.36, 67, 0.42]],
	"erhu": [[0.0, 62, 0.20], [0.20, 64, 0.18], [0.38, 69, 0.40]],
	"pipa": [[0.0, 69, 0.11], [0.10, 69, 0.11], [0.20, 72, 0.14], [0.34, 76, 0.30]],
	"saxophone": [[0.0, 60, 0.18], [0.18, 63, 0.16], [0.34, 67, 0.36]],
	"trumpet": [[0.0, 67, 0.14], [0.14, 72, 0.14], [0.28, 76, 0.36]],
	"marimba": [[0.0, 67, 0.14], [0.13, 72, 0.14], [0.26, 76, 0.14], [0.39, 79, 0.26]],
}

# Sample cache:
# _streams[inst][midi] -> AudioStreamWAV
# _pcm_cache[inst][midi] -> {"samples": PackedFloat32Array, "rate": float}
# _inst_midis[inst] -> PackedInt32Array (sorted)
var _streams: Dictionary = {}
var _pcm_cache: Dictionary = {}
var _inst_midis: Dictionary = {}

# Real-time AudioStreamPlayer voice pool
var _pool: Array[Dictionary] = []
var _buses_ready: bool = false
var _muted: bool = false
var _master_volume: float = 0.85
var _next_voice_token: int = 1

# Background aligned ensemble sequencer (Start screen, Stage screen, Completed Piece celebration)
var _seq_muted_parts: Dictionary = {}
var _seq_part_pulse: Dictionary = {}
var _seq_level_id := ""
var _seq_parts: Array = []
var _seq_active: bool = false
var _seq_bpm: float = 104.0
var _seq_tempo_scale: float = 1.0
var _seq_time: float = 0.0
var _seq_loop_beats: float = 32.0
var _seq_events: Array[Dictionary] = []
var _seq_cursor: int = 0
var _seq_gain: float = 0.42
var _motif_events: Array = []
var _motif_time: float = 0.0
var _motif_cursor: int = 0
var _motif_inst: String = ""
var _motif_gain: float = 0.34
var _motif_tokens: Array[int] = []

func _ready() -> void:
	_setup_audio_buses()
	_load_manifest()
	_init_voice_pool()
	sync_from_settings()

func sync_from_settings() -> void:
	var settings := GameData.get_settings()
	_muted = bool(settings.get("muted", false))
	_master_volume = clampf(float(settings.get("volume", 0.85)), 0.0, 1.0)
	_apply_master_bus_gain()

func _apply_master_bus_gain() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx < 0:
		return
	AudioServer.set_bus_mute(master_idx, _muted)
	var v := clampf(_master_volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(master_idx, -80.0 if v <= 0.001 else linear_to_db(v))

func set_muted(muted: bool, persist: bool = true) -> void:
	_muted = muted
	_apply_master_bus_gain()
	if persist:
		GameData.update_settings({"muted": _muted})

func is_muted() -> bool:
	return _muted

func toggle_mute() -> bool:
	set_muted(not _muted, true)
	return _muted

func set_master_volume(vol: float, persist: bool = true) -> void:
	_master_volume = clampf(vol, 0.0, 1.0)
	_apply_master_bus_gain()
	if persist:
		GameData.update_settings({"volume": _master_volume})

func get_master_volume() -> float:
	return _master_volume

func _setup_audio_buses() -> void:
	if _buses_ready:
		return
	_buses_ready = true

	# Intimate wooden chamber recital acoustics + subtle HF smoothing EQ + gentle limiter
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		var has_rev := false
		var has_eq := false
		var has_lim := false
		for i in range(AudioServer.get_bus_effect_count(master_idx)):
			var eff := AudioServer.get_bus_effect(master_idx, i)
			if eff is AudioEffectReverb:
				has_rev = true
			elif eff is AudioEffectEQ6:
				has_eq = true
			elif eff is AudioEffectLimiter:
				has_lim = true
		if not has_eq:
			var eq := AudioEffectEQ6.new()
			eq.set_band_gain_db(1, 0.6)
			eq.set_band_gain_db(2, 1.4)   # 320 Hz warm wooden body
			eq.set_band_gain_db(4, -1.2)  # 3.2 kHz soften edge
			eq.set_band_gain_db(5, -2.6)  # 10 kHz soften SoundFont glassiness
			AudioServer.add_bus_effect(master_idx, eq)
		if not has_rev:
			var rev := AudioEffectReverb.new()
			rev.room_size = 0.28
			rev.damping = 0.68
			rev.spread = 0.56
			rev.hipass = 0.15
			rev.dry = 0.96
			rev.wet = 0.12
			AudioServer.add_bus_effect(master_idx, rev)
		if not has_lim:
			var lim := AudioEffectLimiter.new()
			lim.ceiling_db = -1.0
			lim.threshold_db = -3.0
			AudioServer.add_bus_effect(master_idx, lim)

	# Create orchestral seating stereo buses: OrchLeft, OrchCenter, OrchRight
	var seating := [
		["OrchLeft", -0.28],
		["OrchCenter", 0.0],
		["OrchRight", 0.28],
	]
	for entry in seating:
		var bname: String = str(entry[0])
		var pan_val: float = float(entry[1])
		if AudioServer.get_bus_index(bname) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bname)
			AudioServer.set_bus_send(idx, "Master")
			if absf(pan_val) > 0.01:
				var panner := AudioEffectPanner.new()
				panner.pan = pan_val
				AudioServer.add_bus_effect(idx, panner)

func _load_manifest() -> void:
	var mpath := SAMPLE_ROOT + "/manifest.json"
	if not FileAccess.file_exists(mpath):
		push_warning("AudioSynth: sample manifest missing at " + mpath)
		return
	var f := FileAccess.open(mpath, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for inst in parsed.keys():
		var arr: Array = parsed[inst]
		var midis := PackedInt32Array()
		for m in arr:
			midis.append(int(m))
		midis.sort()
		_inst_midis[str(inst)] = midis
		_streams[str(inst)] = {}
		_pcm_cache[str(inst)] = {}

func _init_voice_pool() -> void:
	_pool.clear()
	for _i in range(VOICE_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "OrchCenter"
		add_child(p)
		_pool.append({
			"player": p,
			"token": 0,
			"active": false,
			"elapsed": 0.0,
			"dur": 0.5,
			"release": 0.16,
			"base_db": -4.0,
			"is_perc": false,
			"inst": "",
		})

func _instrument_bus(inst: String) -> String:
	match inst:
		"violin", "piano", "flute", "guzheng", "marimba":
			return "OrchLeft"
		"cello", "french_horn", "trombone", "pipa", "trumpet":
			return "OrchRight"
		_:
			return "OrchCenter"

func _instrument_pan(inst: String) -> float:
	match inst:
		"violin": return -0.34
		"piano": return -0.22
		"flute": return -0.18
		"clarinet": return -0.06
		"oboe": return 0.12
		"snare_drum": return 0.08
		"drum_kit": return 0.0
		"french_horn": return 0.24
		"cello": return 0.28
		"guzheng": return -0.26
		"erhu": return -0.08
		"pipa": return 0.16
		"saxophone": return -0.12
		"trumpet": return 0.22
		"marimba": return -0.14
		"trombone": return 0.32
		_: return 0.0

func _instrument_gain_scale(inst: String) -> float:
	match inst:
		"flute": return 0.96
		"clarinet": return 0.92
		"oboe": return 0.88
		"violin": return 1.00
		"cello": return 1.04
		"french_horn": return 0.94
		"trombone": return 0.92
		"guzheng": return 0.96
		"erhu": return 0.94
		"pipa": return 0.92
		"saxophone": return 0.90
		"trumpet": return 0.86
		"marimba": return 0.96
		"piano": return 1.04
		"drum_kit": return 0.86
		"snare_drum": return 0.84
		_: return 0.95

# Attack and release in seconds, shared by playback and offline export.
func _envelope(inst: String) -> Vector2:
	match inst:
		"violin", "cello", "erhu": return Vector2(0.020, 0.24)
		"piano": return Vector2(0.005, 0.58)
		"guzheng": return Vector2(0.004, 0.72)
		"marimba": return Vector2(0.003, 0.48)
		"pipa": return Vector2(0.003, 0.28)
		"drum_kit", "snare_drum", "ui_fx": return Vector2(0.0, 0.22)
		_: return Vector2(0.012, 0.18)

func _find_nearest_midi(inst: String, midi: int) -> int:
	if not _inst_midis.has(inst):
		return -1
	var midis: PackedInt32Array = _inst_midis[inst]
	if midis.is_empty():
		return -1
	var best := midis[0]
	var best_d := absi(midi - best)
	for m in midis:
		var d := absi(midi - m)
		if d < best_d:
			best_d = d
			best = m
			if d == 0:
				break
	return best

# Parse a mono 16-bit WAV file directly from disk or resource into AudioStreamWAV + float PCM
func _get_stream(inst: String, root_midi: int) -> AudioStreamWAV:
	if not _streams.has(inst):
		_streams[inst] = {}
	var cache: Dictionary = _streams[inst]
	if cache.has(root_midi):
		return cache[root_midi]

	var path := "%s/%s/%d.wav" % [SAMPLE_ROOT, inst, root_midi]
	var stream: AudioStreamWAV = null
	if ResourceLoader.exists(path):
		var loaded := ResourceLoader.load(path)
		if loaded is AudioStreamWAV:
			stream = loaded
	if stream == null:
		stream = _load_wav_from_file(path)
	cache[root_midi] = stream
	return stream

func _load_wav_from_file(path: String) -> AudioStreamWAV:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var raw := f.get_buffer(f.get_length())
	if raw.size() < 44:
		return null
	var rate := raw.decode_u32(24)
	var channels := raw.decode_u16(22)
	var bits := raw.decode_u16(34)
	# Locate "data" subchunk cleanly
	var pos := 12
	var data_offset := 44
	var data_size := raw.size() - 44
	while pos + 8 <= raw.size():
		var cid := raw.slice(pos, pos + 4).get_string_from_ascii()
		var csz := raw.decode_u32(pos + 4)
		if cid == "data":
			data_offset = pos + 8
			data_size = mini(csz, raw.size() - data_offset)
			break
		pos += 8 + csz + (csz & 1)

	var wav := AudioStreamWAV.new()
	wav.mix_rate = rate
	wav.stereo = (channels == 2)
	wav.format = AudioStreamWAV.FORMAT_16_BITS if bits == 16 else AudioStreamWAV.FORMAT_8_BITS
	wav.data = raw.slice(data_offset, data_offset + data_size)
	return wav

func _get_pcm(inst: String, root_midi: int) -> Dictionary:
	if not _pcm_cache.has(inst):
		_pcm_cache[inst] = {}
	var cache: Dictionary = _pcm_cache[inst]
	if cache.has(root_midi):
		return cache[root_midi]

	var path := "%s/%s/%d.wav" % [SAMPLE_ROOT, inst, root_midi]
	var stream := _load_wav_from_file(path)
	if stream == null:
		stream = _get_stream(inst, root_midi)
	if stream == null or stream.data.is_empty():
		var empty_entry := {"samples": PackedFloat32Array(), "rate": EXPORT_RATE}
		cache[root_midi] = empty_entry
		return empty_entry

	var raw := stream.data
	var n_samples := raw.size() / 2
	var out := PackedFloat32Array()
	out.resize(n_samples)
	for i in range(n_samples):
		out[i] = float(raw.decode_s16(i * 2)) / 32768.0
	var entry := {"samples": out, "rate": float(stream.mix_rate)}
	cache[root_midi] = entry
	return entry

func _acquire_voice() -> Dictionary:
	for v in _pool:
		if not v["active"] or not (v["player"] as AudioStreamPlayer).playing:
			return v
	# Steal oldest playing voice
	var oldest := _pool[0]
	for v in _pool:
		if float(v["elapsed"]) > float(oldest["elapsed"]):
			oldest = v
	return oldest

func preload_instrument(inst: String) -> void:
	if not _inst_midis.has(inst):
		return
	var midis: PackedInt32Array = _inst_midis[inst]
	for m in midis:
		_get_stream(inst, int(m))

func preload_piece(level_id: String, focus_inst: String = "") -> void:
	preload_instrument("ui_fx")
	if not focus_inst.is_empty():
		preload_instrument(focus_inst)
		return
	var piece: Dictionary = GameData.piece_scores.get(level_id, {})
	for inst_key in piece.keys():
		preload_instrument(str(inst_key))

func play_note(inst: String, midi: int, duration: float, volume: float = 0.60, from_preview: bool = false) -> int:
	var root_midi := _find_nearest_midi(inst, midi)
	if root_midi < 0:
		return 0
	var stream := _get_stream(inst, root_midi)
	if stream == null:
		return 0

	var v := _acquire_voice()
	var p: AudioStreamPlayer = v["player"]
	p.stop()
	p.stream = stream
	p.bus = _instrument_bus(inst)

	var is_perc := (inst == "drum_kit" or inst == "snare_drum" or inst == "ui_fx")
	if is_perc:
		p.pitch_scale = 1.0
	else:
		p.pitch_scale = pow(2.0, float(midi - root_midi) / 12.0)

	var lin_gain := clampf(volume * _instrument_gain_scale(inst), 0.01, 1.35)
	var db := linear_to_db(lin_gain)
	p.volume_db = db if is_perc else -80.0

	var token := _next_voice_token
	_next_voice_token += 1
	v["token"] = token
	v["active"] = true
	v["elapsed"] = 0.0
	v["dur"] = maxf(0.10, duration)
	var envelope := _envelope(inst)
	v["attack"] = envelope.x
	v["release"] = envelope.y
	v["base_db"] = db
	v["is_perc"] = is_perc and not (inst == "snare_drum" and midi == 41)
	v["inst"] = inst
	v["preview"] = from_preview
	p.play()
	return token

func stop_voice(token: int, fade_sec: float = 0.08) -> void:
	if token <= 0:
		return
	for v in _pool:
		if bool(v["active"]) and int(v["token"]) == token:
			_release_voice(v, fade_sec)
			return

func _release_voice(voice: Dictionary, fade_sec: float) -> void:
	voice["preview"] = false
	voice["is_perc"] = false
	voice["attack"] = 0.0
	voice["dur"] = voice["elapsed"]
	voice["release"] = maxf(0.02, fade_sec)
	voice["base_db"] = (voice["player"] as AudioStreamPlayer).volume_db

func play_ui_chime(bright: bool = true) -> void:
	play_note("piano", 76 if bright else 69, 0.18, 0.16)

func play_coin_chime() -> void:
	play_note("piano", 79, 0.20, 0.18)
	play_note("piano", 84, 0.24, 0.16)

func play_miss_thud() -> void:
	# Subtle muted wooden tap — non-melodic so single-part gameplay never leaks another instrument!
	play_note("ui_fx", 77, 0.13, 0.18)

func stop_motif() -> void:
	_motif_events.clear()
	_motif_cursor = 0
	for tok in _motif_tokens:
		stop_voice(tok, 0.05)
	_motif_tokens.clear()

func play_instrument_motif(inst: String, gain: float = 0.34) -> void:
	stop_motif()
	if not INSTRUMENT_MOTIFS.has(inst):
		play_note(inst, 72, 0.30, gain)
		return
	_motif_inst = inst
	_motif_gain = gain
	_motif_events = (INSTRUMENT_MOTIFS[inst] as Array).duplicate(true)
	_motif_time = 0.0
	_motif_cursor = 0
	while _motif_cursor < _motif_events.size() and float(_motif_events[_motif_cursor][0]) <= 0.001:
		var ev: Array = _motif_events[_motif_cursor]
		_motif_tokens.append(play_note(_motif_inst, int(ev[1]), float(ev[2]), _motif_gain, false))
		_motif_cursor += 1

func set_ensemble_tempo_scale(scale: float) -> void:
	var next_scale := clampf(scale, 0.75, 1.35)
	if is_equal_approx(next_scale, _seq_tempo_scale):
		return
	if _seq_active:
		var old_eff_bpm := maxf(30.0, _seq_bpm * _seq_tempo_scale)
		var new_eff_bpm := maxf(30.0, _seq_bpm * next_scale)
		_seq_time = _seq_time * (old_eff_bpm / new_eff_bpm)
	_seq_tempo_scale = next_scale

func get_ensemble_tempo_scale() -> float:
	return _seq_tempo_scale

# Aligned multi-instrument ensemble sequencer: all instruments share tempo, start beat, and length!
func set_ensemble_part_muted(inst: String, muted: bool) -> void:
	if not muted:
		_seq_muted_parts.erase(inst)
		return
	_seq_muted_parts[inst] = true
	for voice in _pool:
		if voice["active"] and voice.get("preview", false) and voice["inst"] == inst:
			_release_voice(voice, 0.06)

func is_ensemble_part_muted(inst: String) -> bool:
	return _seq_muted_parts.has(inst)

func clear_ensemble_mute_state() -> void:
	_seq_muted_parts.clear()

func set_ensemble_solo(inst: String) -> void:
	if inst.is_empty():
		clear_ensemble_mute_state()
		return
	if not inst in _seq_parts:
		return
	var active := _seq_parts.filter(func(part): return not is_ensemble_part_muted(part))
	if active == [inst]:
		clear_ensemble_mute_state()
		return
	for part in _seq_parts:
		set_ensemble_part_muted(part, part != inst)

func start_ensemble_preview(level_id: String, bpm: float, active_instruments: Array, gain: float = 0.56) -> void:
	stop_ensemble_preview()
	if level_id != _seq_level_id:
		clear_ensemble_mute_state()
	_seq_level_id = level_id
	_seq_parts = active_instruments.duplicate()
	if active_instruments.is_empty():
		return
	var piece: Dictionary = GameData.piece_scores.get(level_id, {})
	var events: Array[Dictionary] = []
	var min_beat := 9999.0
	var max_beat := 16.0
	for inst in active_instruments:
		var track: Array = piece.get(str(inst), [])
		for n in track:
			min_beat = minf(min_beat, float(n["beat"]))
			max_beat = maxf(max_beat, float(n["beat"]) + float(n["dur"]))
	if min_beat > 9000.0:
		return
	for inst in active_instruments:
		var track: Array = piece.get(str(inst), [])
		for n in track:
			events.append({
				"beat": float(n["beat"]) - min_beat + 0.25,
				"midi": int(n["midi"]),
				"dur": float(n["dur"]),
				"inst": str(inst),
			})
	events.sort_custom(func(a, b): return a["beat"] < b["beat"])
	_seq_events = events
	_seq_bpm = bpm
	_seq_loop_beats = (max_beat - min_beat) + 2.2
	_seq_time = 0.0
	_seq_cursor = 0
	_seq_part_pulse.clear()
	var n_inst := maxf(1.0, float(active_instruments.size()))
	_seq_gain = gain / sqrt(n_inst * 0.55 + 0.45)
	_seq_active = true

func stop_ensemble_preview() -> void:
	_seq_active = false
	_seq_events.clear()
	_seq_cursor = 0
	# Release long notes from the old selection without silencing menu cues.
	for voice in _pool:
		if voice["active"] and voice.get("preview", false):
			_release_voice(voice, 0.06)

func is_ensemble_playing() -> bool:
	return _seq_active

func get_part_pulse(inst: String) -> float:
	if not _seq_active or is_ensemble_part_muted(inst):
		return 0.0
	return float(_seq_part_pulse.get(inst, 0.0))

func get_ensemble_progress() -> float:
	if not _seq_active or _seq_loop_beats <= 0.01:
		return 0.0
	var sec_per_beat := 60.0 / maxf(30.0, _seq_bpm * _seq_tempo_scale)
	return clampf(_seq_time / maxf(0.01, _seq_loop_beats * sec_per_beat), 0.0, 1.0)

func has_any_muted_part() -> bool:
	return not _seq_muted_parts.is_empty()

func get_beat_pulse() -> float:
	if not _seq_active:
		return 0.0
	var sec_per_beat := 60.0 / maxf(30.0, _seq_bpm * _seq_tempo_scale)
	var frac := fposmod(_seq_time / sec_per_beat - 0.25, 1.0)
	var decay := maxf(0.0, 1.0 - frac * 1.65)
	return decay * decay

func stop_all_voices() -> void:
	for v in _pool:
		v["active"] = false
		var player := v["player"] as AudioStreamPlayer
		player.stop()
		player.stream = null

func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.08)
	for pk in _seq_part_pulse.keys():
		var next_p := maxf(0.0, float(_seq_part_pulse[pk]) - dt * 3.8)
		if next_p <= 0.005:
			_seq_part_pulse.erase(pk)
		else:
			_seq_part_pulse[pk] = next_p
	if _motif_cursor < _motif_events.size():
		_motif_time += dt
		while _motif_cursor < _motif_events.size() and float(_motif_events[_motif_cursor][0]) <= _motif_time:
			var mev: Array = _motif_events[_motif_cursor]
			_motif_tokens.append(play_note(_motif_inst, int(mev[1]), float(mev[2]), _motif_gain, false))
			_motif_cursor += 1
	if _seq_active and not _seq_events.is_empty():
		var sec_per_beat := 60.0 / maxf(30.0, _seq_bpm * _seq_tempo_scale)
		_seq_time += dt
		var cur_beat := _seq_time / sec_per_beat
		while _seq_cursor < _seq_events.size() and _seq_events[_seq_cursor]["beat"] <= cur_beat:
			var ev := _seq_events[_seq_cursor]
			if not is_ensemble_part_muted(ev["inst"]):
				_seq_part_pulse[ev["inst"]] = 1.0
				play_note(ev["inst"], ev["midi"], float(ev["dur"]) * sec_per_beat, _seq_gain, true)
			_seq_cursor += 1
		if cur_beat >= _seq_loop_beats:
			_seq_time = fmod(_seq_time, maxf(0.01, _seq_loop_beats * sec_per_beat))
			_seq_cursor = 0
			ensemble_cycle_finished.emit()

	# Duration-accurate smooth acoustic release envelopes on active voices
	for v in _pool:
		if not v["active"]:
			continue
		var p: AudioStreamPlayer = v["player"]
		if not p.playing:
			v["active"] = false
			continue
		v["elapsed"] = float(v["elapsed"]) + dt
		if bool(v["is_perc"]):
			continue
		var el: float = float(v["elapsed"])
		var dur: float = float(v["dur"])
		var rel: float = float(v["release"])
		var attack: float = v["attack"]
		if el < attack:
			var att := clampf(el / attack, 0.001, 1.0)
			p.volume_db = float(v["base_db"]) + linear_to_db(att)
		elif el >= dur:
			var prog := (el - dur) / maxf(0.02, rel)
			if prog >= 1.0:
				p.stop()
				v["active"] = false
			else:
				var fade := (1.0 - prog) * (1.0 - prog)
				p.volume_db = float(v["base_db"]) + linear_to_db(maxf(0.001, fade))
		else:
			p.volume_db = float(v["base_db"])

# Offline WAV renderer mixing the EXACT SAME FluidR3_GM instrument samples + concert-hall reverb!
func render_piece_to_wav(level_id: String, instruments: Array, out_path: String) -> bool:
	var lvl := GameData.get_level_by_id(level_id)
	var bpm: float = float(lvl["bpm"])
	var sec_per_beat := 60.0 / bpm
	var piece: Dictionary = GameData.piece_scores.get(level_id, {})

	var min_beat := 9999.0
	var max_beat := 0.0
	for inst in instruments:
		for n in piece.get(str(inst), []):
			min_beat = minf(min_beat, float(n["beat"]))
			max_beat = maxf(max_beat, float(n["beat"]) + float(n["dur"]))
	if min_beat > 9000.0:
		return false

	var events: Array[Dictionary] = []
	for inst in instruments:
		for n in piece.get(str(inst), []):
			events.append({
				"time": (float(n["beat"]) - min_beat + 0.30) * sec_per_beat,
				"midi": int(n["midi"]),
				"dur": float(n["dur"]) * sec_per_beat,
				"inst": str(inst),
			})
	events.sort_custom(func(a, b): return a["time"] < b["time"])

	var total_sec := (max_beat - min_beat + 2.2) * sec_per_beat
	var total_frames := int(ceil(total_sec * EXPORT_RATE))
	var mix_l := PackedFloat32Array()
	var mix_r := PackedFloat32Array()
	mix_l.resize(total_frames)
	mix_r.resize(total_frames)
	mix_l.fill(0.0)
	mix_r.fill(0.0)

	var per_gain := 0.72 / sqrt(float(instruments.size()) * 0.55 + 0.45)

	# Mix every event directly from FluidR3_GM PCM samples with duration-accurate envelopes!
	for ev in events:
		var inst: String = str(ev["inst"])
		var midi: int = int(ev["midi"])
		var root := _find_nearest_midi(inst, midi)
		if root < 0:
			continue
		var entry := _get_pcm(inst, root)
		var samples: PackedFloat32Array = entry["samples"]
		var srate: float = float(entry["rate"])
		if samples.is_empty():
			continue

		var is_perc := (inst == "drum_kit" or (inst == "snare_drum" and midi != 41))
		var pitch := 1.0 if is_perc else pow(2.0, float(midi - root) / 12.0)
		var step := (srate / EXPORT_RATE) * pitch
		var start_i := int(round(float(ev["time"]) * EXPORT_RATE))
		var dur_s := float(ev["dur"])
		var envelope := _envelope(inst)
		var attack_frames := int(round(envelope.x * EXPORT_RATE))
		var rel_s := envelope.y
		var max_note_frames := samples.size() if is_perc else int(ceil((dur_s + rel_s) * EXPORT_RATE))
		var dur_frames := int(round(dur_s * EXPORT_RATE))
		var rel_frames := maxi(1, int(round(rel_s * EXPORT_RATE)))

		var g := per_gain * _instrument_gain_scale(inst)
		var pan := _instrument_pan(inst)
		var gl := g * (0.74 - pan * 0.42)
		var gr := g * (0.74 + pan * 0.42)

		var pos := 0.0
		var slen := samples.size()
		for k in range(max_note_frames):
			var dst := start_i + k
			if dst >= total_frames:
				break
			var idx0 := int(pos)
			if idx0 + 1 >= slen:
				break
			var frac := pos - float(idx0)
			var s := samples[idx0] + (samples[idx0 + 1] - samples[idx0]) * frac
			if k < attack_frames:
				s *= float(k) / attack_frames
			elif not is_perc and k > dur_frames:
				var rp := float(k - dur_frames) / float(rel_frames)
				if rp >= 1.0:
					break
				var env := (1.0 - rp) * (1.0 - rp)
				s *= env
			mix_l[dst] += s * gl
			mix_r[dst] += s * gr
			pos += step

	# Warm wooden concert-hall stereo reverb (4-tap cross-coupled Schroeder reflections)
	const REV_LEN := 8192
	var rev_l := PackedFloat32Array()
	var rev_r := PackedFloat32Array()
	rev_l.resize(REV_LEN)
	rev_r.resize(REV_LEN)
	rev_l.fill(0.0)
	rev_r.fill(0.0)
	var ri := 0
	var lp_l := 0.0
	var lp_r := 0.0

	var pcm := PackedByteArray()
	pcm.resize(total_frames * 4)
	for i in range(total_frames):
		var dl := mix_l[i]
		var dr := mix_r[i]
		var t1 := (ri - 1153 + REV_LEN) % REV_LEN
		var t2 := (ri - 2399 + REV_LEN) % REV_LEN
		var t3 := (ri - 3761 + REV_LEN) % REV_LEN
		var t4 := (ri - 5113 + REV_LEN) % REV_LEN
		var wl := rev_l[t1] * 0.24 + rev_r[t2] * 0.18 + rev_l[t3] * 0.14 + rev_r[t4] * 0.10
		var wr := rev_r[t1] * 0.24 + rev_l[t2] * 0.18 + rev_r[t3] * 0.14 + rev_l[t4] * 0.10
		lp_l = lp_l + 0.45 * (wl - lp_l)
		lp_r = lp_r + 0.45 * (wr - lp_r)
		rev_l[ri] = dl + lp_r * 0.42
		rev_r[ri] = dr + lp_l * 0.42
		ri = (ri + 1) % REV_LEN

		var tail := minf(1.0, (total_frames - 1 - i) / (0.03 * EXPORT_RATE))
		var out_l := 0.891 * tail * tanh(dl * 0.96 + lp_l * 0.12)
		var out_r := 0.891 * tail * tanh(dr * 0.96 + lp_r * 0.12)
		pcm.encode_s16(i * 4, clampi(int(round(out_l * 32767.0)), -32768, 32767))
		pcm.encode_s16(i * 4 + 2, clampi(int(round(out_r * 32767.0)), -32768, 32767))

	var dir_path := out_path.get_base_dir()
	if not dir_path.is_empty():
		DirAccess.make_dir_recursive_absolute(dir_path)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		return false
	var data_size := pcm.size()
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + data_size)
	f.store_buffer("WAVE".to_ascii_buffer())
	f.store_buffer("fmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(2)
	f.store_32(int(EXPORT_RATE))
	f.store_32(int(EXPORT_RATE) * 4)
	f.store_16(4)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data_size)
	f.store_buffer(pcm)
	f.close()
	return true

extends Node

# Persistent game state, 11-piece concert repertoire, synchronized multi-instrument scores,
# real local accounts, costumes, tasks, and live local-account friends (NO mocks!).

const SAVE_PATH := "user://penguin_orchestra_save.json"
var save_path_override: String = ""
var _damaged_save_path := ""

const DEFAULT_SETTINGS := {
	"audio_offset_ms": 0,
	"scroll_speed": 1.0,
	"volume": 0.85,
	"muted": false,
}

# Eleven concert pieces and their programme colours.
const LEVELS := [
	{
		"id": "twinkle",
		"index": 1,
		"name": "小星星",
		"composer": "莫扎特变奏主题",
		"bpm": 104.0,
		"difficulty": 1,
		"difficulty_label": "入门",
		"theme_primary": Color(0.957, 0.788, 0.420),
		"theme_bg": Color(0.137, 0.090, 0.043),
		"instruments": ["flute", "clarinet"],
	},
	{
		"id": "ode_to_joy",
		"index": 2,
		"name": "欢乐颂",
		"composer": "贝多芬",
		"bpm": 112.0,
		"difficulty": 1,
		"difficulty_label": "入门",
		"theme_primary": Color(0.910, 0.647, 0.298),
		"theme_bg": Color(0.145, 0.082, 0.039),
		"instruments": ["flute", "clarinet", "trombone"],
	},
	{
		"id": "jingle_bells",
		"index": 3,
		"name": "铃儿响叮当",
		"composer": "传统乐曲",
		"bpm": 120.0,
		"difficulty": 1,
		"difficulty_label": "入门",
		"theme_primary": Color(0.408, 0.784, 0.612),
		"theme_bg": Color(0.047, 0.125, 0.094),
		"instruments": ["flute", "french_horn", "trombone"],
	},
	{
		"id": "radetzky",
		"index": 4,
		"name": "拉德茨基进行曲",
		"composer": "老约翰·施特劳斯",
		"bpm": 118.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color(0.910, 0.408, 0.361),
		"theme_bg": Color(0.153, 0.055, 0.063),
		"instruments": ["flute", "clarinet", "trombone", "drum_kit"],
	},
	{
		"id": "spring",
		"index": 5,
		"name": "四季·春",
		"composer": "维瓦尔第",
		"bpm": 116.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color(0.545, 0.839, 0.455),
		"theme_bg": Color(0.063, 0.129, 0.067),
		"instruments": ["flute", "oboe", "violin", "trombone"],
	},
	{
		"id": "new_world",
		"index": 6,
		"name": "自新大陆",
		"composer": "德沃夏克",
		"bpm": 102.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color(0.851, 0.549, 0.290),
		"theme_bg": Color(0.133, 0.075, 0.047),
		"instruments": ["flute", "clarinet", "french_horn", "trombone", "drum_kit"],
	},
	{
		"id": "canon",
		"index": 7,
		"name": "卡农",
		"composer": "帕赫贝尔",
		"bpm": 92.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color(0.886, 0.714, 0.424),
		"theme_bg": Color(0.129, 0.094, 0.051),
		"instruments": ["violin", "cello", "flute"],
	},
	{
		"id": "fur_elise",
		"index": 8,
		"name": "致爱丽丝",
		"composer": "贝多芬",
		"bpm": 106.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color(0.722, 0.588, 0.910),
		"theme_bg": Color(0.094, 0.067, 0.141),
		"instruments": ["piano", "flute", "violin"],
	},
	{
		"id": "turkish_march",
		"index": 9,
		"name": "土耳其进行曲",
		"composer": "莫扎特",
		"bpm": 122.0,
		"difficulty": 3,
		"difficulty_label": "大师",
		"theme_primary": Color(0.941, 0.502, 0.314),
		"theme_bg": Color(0.149, 0.067, 0.043),
		"instruments": ["piano", "flute", "clarinet", "snare_drum"],
	},
	{
		"id": "swan_lake",
		"index": 10,
		"name": "天鹅湖",
		"composer": "柴可夫斯基",
		"bpm": 96.0,
		"difficulty": 3,
		"difficulty_label": "大师",
		"theme_primary": Color(0.478, 0.722, 0.961),
		"theme_bg": Color(0.047, 0.086, 0.149),
		"instruments": ["violin", "cello", "flute", "french_horn"],
	},
	{
		"id": "jasmine_flower",
		"index": 11,
		"name": "茉莉花",
		"composer": "中国传统民歌",
		"bpm": 94.0,
		"difficulty": 3,
		"difficulty_label": "大师",
		"theme_primary": Color(0.435, 0.839, 0.714),
		"theme_bg": Color(0.043, 0.118, 0.102),
		"instruments": ["flute", "oboe", "violin", "cello"],
	},
]

const INSTRUMENT_NAMES := {
	"flute": "长笛",
	"clarinet": "单簧管",
	"trombone": "长号",
	"french_horn": "圆号",
	"drum_kit": "爵士鼓",
	"oboe": "双簧管",
	"violin": "小提琴",
	"cello": "大提琴",
	"piano": "钢琴",
	"snare_drum": "小军鼓",
}

const AVATAR_CHOICES := [
	"flute", "clarinet", "trombone", "french_horn", "drum_kit",
	"oboe", "violin", "cello", "piano", "snare_drum",
]

# Unified 4-slot 2D Paper-Doll wardrobe (identical IDs & prices across Godot & Web).
const DEFAULT_COSTUMES := ["outfit_classic", "hat_fedora", "face_shades"]

const COSTUME_SLOTS := [
	{"id": "outfit", "label": "礼服披风", "default": "outfit_classic"},
	{"id": "head", "label": "礼帽头饰", "default": "hat_fedora"},
	{"id": "face", "label": "眼镜面饰", "default": "face_shades"},
	{"id": "back", "label": "荣耀背饰", "default": ""},
]

const COSTUMES := [
	{"id": "outfit_classic", "name": "经典白领领带", "price": 0, "slot": "outfit", "has_back": false, "is_default": true, "desc": "笔挺白衬衫领与丝绸黑领带，高雅人士经典标志"},
	{"id": "outfit_tuxedo", "name": "绯红玫瑰燕尾服", "price": 40, "slot": "outfit", "has_back": true, "is_default": false, "desc": "缎面翻领无袖燕尾马甲，配白褶衬衫与绯红胸花"},
	{"id": "outfit_cape", "name": "交响大师披风", "price": 60, "slot": "outfit", "has_back": true, "is_default": false, "desc": "藏蓝丝绒金纹披肩搭深红里衬，贴合双肩随演奏舒展"},
	{"id": "outfit_royal", "name": "皇家金色指挥服", "price": 80, "slot": "outfit", "has_back": true, "is_default": false, "desc": "象牙白双排扣鎏金指挥礼服，斜佩绯红礼仪绶带"},
	{"id": "hat_fedora", "name": "经典黑礼帽", "price": 0, "slot": "head", "has_back": false, "is_default": true, "desc": "哑光羊毛呢绅士礼帽配深缎帽带，经典造型标配"},
	{"id": "hat_plume", "name": "孔雀翎羽礼帽", "price": 35, "slot": "head", "has_back": false, "is_default": false, "desc": "黑礼帽帽带斜插翡翠孔雀翎羽与金色高音谱号别针"},
	{"id": "hat_tophat", "name": "维也纳高顶礼帽", "price": 55, "slot": "head", "has_back": false, "is_default": false, "desc": "丝光黑高顶礼帽配香槟金缎带与精致竖琴扣"},
	{"id": "hat_crown", "name": "首席金桂冠冕", "price": 75, "slot": "head", "has_back": false, "is_default": false, "desc": "绯红丝绒穹顶与古金雕花冠冕，镶嵌蓝宝与珍珠"},
	{"id": "face_shades", "name": "经典黑墨镜", "price": 0, "slot": "face", "has_back": false, "is_default": true, "desc": "高光黑框墨镜配柔和反光镜片，淡定绅士气场"},
	{"id": "face_monocle", "name": "维也纳单片镜", "price": 40, "slot": "face", "has_back": false, "is_default": false, "desc": "古金圆框单片镜配细金垂链，典雅学院派风范"},
	{"id": "face_gold_glasses", "name": "金丝演奏眼镜", "price": 50, "slot": "face", "has_back": false, "is_default": false, "desc": "纤细香槟金圆框平光镜，清晰映出灵动双眸"},
	{"id": "back_crest", "name": "金桂乐章背环", "price": 70, "slot": "back", "has_back": true, "is_default": false, "desc": "金桂高音谱号与指挥棒荣耀背饰，环映于乐手身后"},
	{"id": "back_wings", "name": "星辉交响音翼", "price": 90, "slot": "back", "has_back": true, "is_default": false, "desc": "藏蓝丝绒与鎏金羽翼对称绽放，随节拍熠熠生辉"},
]

const THEMES := [
	{
		"id": "theme_classic",
		"name": "金色大厅",
		"price": 0,
		"accent": Color(0.957, 0.788, 0.420),
		"secondary": Color(0.624, 0.831, 1.0),
		"hold": Color(0.949, 0.447, 0.545),
		"lane_tint": Vector3(0.957, 0.788, 0.420),
		"desc": "冰蓝与玫粉音符，暖金长音",
	},
	{
		"id": "theme_swan",
		"name": "月光天鹅",
		"price": 60,
		"accent": Color(0.565, 0.847, 1.0),
		"secondary": Color(0.878, 0.949, 1.0),
		"hold": Color(0.765, 0.643, 1.0),
		"lane_tint": Vector3(0.565, 0.847, 1.0),
		"desc": "银蓝与浅紫音符，月光蓝轨道",
	},
	{
		"id": "theme_crimson",
		"name": "绯红歌剧",
		"price": 80,
		"accent": Color(1.0, 0.545, 0.471),
		"secondary": Color(1.0, 0.820, 0.541),
		"hold": Color(1.0, 0.302, 0.427),
		"lane_tint": Vector3(1.0, 0.545, 0.471),
		"desc": "浅金与绯红音符，珊瑚红轨道",
	},
	{
		"id": "theme_jade",
		"name": "青瓷茉莉",
		"price": 100,
		"accent": Color(0.494, 0.910, 0.769),
		"secondary": Color(0.902, 0.969, 0.690),
		"hold": Color(1.0, 0.824, 0.459),
		"lane_tint": Vector3(0.494, 0.910, 0.769),
		"desc": "薄荷与暖橙音符，青瓷绿轨道",
	},
]

const AURAS := [
	{"id": "aura_none", "name": "素雅聚光", "price": 0, "color": Color(0.957, 0.788, 0.420), "desc": "经典暖金舞台顶光柔和烘托"},
	{"id": "aura_staff", "name": "金色音符环", "price": 45, "color": Color(0.961, 0.808, 0.455), "desc": "金色五线乐环与律动音符环绕企鹅"},
	{"id": "aura_starlight", "name": "星辉礼赞", "price": 75, "color": Color(0.608, 0.847, 1.0), "desc": "璀璨星辰光束随演奏节拍绽放"},
]

const TASK_DEFS := [
	{
		"id": "task_first_play",
		"title": "通过任意声部",
		"reward": 30,
		"target": 1,
		"metric": "plays_passed",
	},
	{
		"id": "task_unlock_part",
		"title": "解锁一个新声部",
		"reward": 35,
		"target": 2,
		"metric": "unlocked_parts",
	},
	{
		"id": "task_complete_piece",
		"title": "通过一首曲子的全部声部",
		"reward": 50,
		"target": 1,
		"metric": "pieces_completed",
	},
	{
		"id": "task_dress_up",
		"title": "为乐手换一次装扮",
		"reward": 30,
		"target": 1,
		"metric": "costumes_equipped_count",
	},
	{
		"id": "task_three_star",
		"title": "获得一次三星评价",
		"reward": 60,
		"target": 1,
		"metric": "three_star_clears",
	},
	{
		"id": "task_three_pieces",
		"title": "通过三首曲子的全部声部",
		"reward": 90,
		"target": 3,
		"metric": "pieces_completed",
	},
]

var accounts: Dictionary = {}
var current_user: String = ""

# Runtime navigation context
var selected_level_index: int = 0
var selected_instrument: String = "flute"
var last_result: Dictionary = {}

# Melody definitions: piece_scores[level_id][instrument] = Array of {"beat", "midi", "dur", "lane"}
# dur <= 0.65 -> eighth note (short tap)
# 0.65 < dur < 1.45 -> quarter note (tap)
# dur >= 1.45 -> half/long note (hold & release)
var piece_scores: Dictionary = {}

func _ready() -> void:
	_build_piece_scores()
	load_save()

func set_save_path_override(p: String) -> void:
	save_path_override = p

func _active_save_path() -> String:
	return save_path_override if not save_path_override.is_empty() else SAVE_PATH

func _make_default_profile(nickname: String, password: String, avatar: String) -> Dictionary:
	return {
		"nickname": nickname,
		"password": password,
		"avatar": avatar,
		"coins": 80,
		"owned_costumes": DEFAULT_COSTUMES.duplicate(),
		"equipped_costumes": DEFAULT_COSTUMES.duplicate(),
		"owned_themes": ["theme_classic"],
		"equipped_theme": "theme_classic",
		"owned_auras": ["aura_none"],
		"equipped_aura": "aura_none",
		"settings": DEFAULT_SETTINGS.duplicate(),
		"unlocked_parts": {
			"twinkle": ["flute"],
		},
		"part_stars": {}, # "level_id:instrument" -> int (1..3)
		"part_best_score": {},
		"claimed_tasks": [],
		"stats": {
			"plays_passed": 0,
			"costumes_equipped_count": 0,
			"three_star_clears": 0,
		},
		"friends": [], # Array of real local account nicknames ONLY (no mocks!)
	}

func load_save() -> void:
	accounts.clear()
	current_user = ""
	var sp := _active_save_path()
	_damaged_save_path = ""
	if FileAccess.file_exists(sp):
		_damaged_save_path = sp
		var f := FileAccess.open(sp, FileAccess.READ)
		if f:
			var doc := JSON.new()
			if doc.parse(f.get_as_text()) == OK and doc.data is Dictionary and doc.data.get("accounts") is Dictionary:
				accounts = doc.data["accounts"]
				current_user = str(doc.data.get("last_user", ""))
				_damaged_save_path = ""
	# Preserve earned items when a save predates avatars, themes or local friends.
	for nick in accounts.keys():
		if not accounts[nick] is Dictionary:
			_damaged_save_path = sp
			accounts.erase(nick)
			continue
		var prof: Dictionary = accounts[nick]
		var defaults := _make_default_profile(str(nick), "", "flute")
		prof.merge(defaults)
		for field in defaults:
			if typeof(defaults[field]) in [TYPE_ARRAY, TYPE_DICTIONARY] and typeof(prof[field]) != typeof(defaults[field]):
				prof[field] = defaults[field]
		if not prof["avatar"] in AVATAR_CHOICES:
			prof["avatar"] = "flute"
		var legacy_map := {
			"baton": "back_crest",
			"crest": "back_crest",
			"cape": "outfit_cape",
			"feather": "hat_plume",
			"monocle": "face_monocle",
			"rose": "outfit_tuxedo",
		}
		var valid_ids := {}
		for c in COSTUMES:
			valid_ids[c["id"]] = true
		var owned_migrated: Array = DEFAULT_COSTUMES.duplicate()
		for raw_cid in prof.get("owned_costumes", []):
			var cid := str(raw_cid)
			cid = str(legacy_map.get(cid, cid))
			if valid_ids.has(cid) and not (cid in owned_migrated):
				owned_migrated.append(cid)
		prof["owned_costumes"] = owned_migrated
		var eq_slots := {"outfit": "outfit_classic", "head": "hat_fedora", "face": "face_shades", "back": ""}
		for raw_cid in prof.get("equipped_costumes", []):
			var cid := str(raw_cid)
			cid = str(legacy_map.get(cid, cid))
			if cid in owned_migrated:
				var cdef := get_costume_by_id(cid)
				if not cdef.is_empty():
					eq_slots[str(cdef["slot"])] = cid
		var eq_clean: Array = [eq_slots["outfit"], eq_slots["head"], eq_slots["face"]]
		if not str(eq_slots["back"]).is_empty():
			eq_clean.append(eq_slots["back"])
		prof["equipped_costumes"] = eq_clean
		if not "theme_classic" in prof["owned_themes"]:
			prof["owned_themes"].append("theme_classic")
		if not str(prof["equipped_theme"]) in prof["owned_themes"]:
			prof["equipped_theme"] = "theme_classic"
		if not "aura_none" in prof["owned_auras"]:
			prof["owned_auras"].append("aura_none")
		if not str(prof["equipped_aura"]) in prof["owned_auras"]:
			prof["equipped_aura"] = "aura_none"
		var raw_friends = prof.get("friends", [])
		var clean_friends: Array = []
		if typeof(raw_friends) == TYPE_ARRAY:
			for entry in raw_friends:
				var fnick := ""
				if typeof(entry) == TYPE_STRING:
					fnick = entry
				elif typeof(entry) == TYPE_DICTIONARY:
					fnick = str(entry.get("nickname", ""))
				if not fnick.is_empty() and fnick != str(nick) and accounts.has(fnick) and not (fnick in clean_friends):
					clean_friends.append(fnick)
		prof["friends"] = clean_friends
	if not accounts.has(current_user):
		current_user = ""

func save_data() -> void:
	# First launch may create a guest automatically. Keep the original damaged
	# file available for recovery before the first write to that same path.
	if _damaged_save_path == _active_save_path():
		var source := ProjectSettings.globalize_path(_damaged_save_path)
		var backup := source + ".bak"
		var suffix := 1
		while FileAccess.file_exists(backup):
			backup = source + ".bak.%d" % suffix
			suffix += 1
		if DirAccess.copy_absolute(source, backup) != OK:
			push_warning("存档备份失败，已保留原文件")
			return
		_damaged_save_path = ""
	var payload := {
		"accounts": accounts,
		"last_user": current_user,
	}
	var f := FileAccess.open(_active_save_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))

func has_any_account() -> bool:
	return not accounts.is_empty()

# Continue an unprotected local profile. Password-protected profiles still require
# a login after restart and can never be reached through the guest shortcut.
func resume_or_create_guest() -> bool:
	if accounts.is_empty():
		return register_account("游客", "", "flute")["ok"]
	if not is_logged_in() or not str(get_profile().get("password", "")).is_empty():
		current_user = ""
		return false
	_restore_selection()
	return true

func _restore_selection() -> void:
	last_result = {}
	var prof := get_profile()
	var idx := clampi(int(prof.get("last_level", 0)), 0, LEVELS.size() - 1)
	selected_level_index = idx if is_level_unlocked(idx) else 0
	var lvl := get_level(selected_level_index)
	var inst := str(prof.get("last_instrument", ""))
	selected_instrument = inst if inst in lvl["instruments"] and is_part_unlocked(lvl["id"], inst) else str(lvl["instruments"][0])

func is_logged_in() -> bool:
	return not current_user.is_empty() and accounts.has(current_user)

func get_registered_nicknames() -> Array[String]:
	var out: Array[String] = []
	for k in accounts.keys():
		out.append(str(k))
	out.sort()
	return out

func get_profile() -> Dictionary:
	if is_logged_in():
		return accounts[current_user]
	# Return a safe ephemeral read-only template if queried before login (never persisted)
	return _make_default_profile("未登台乐手", "", "flute")

func register_account(nickname: String, password: String, avatar: String) -> Dictionary:
	var nick := nickname.strip_edges()
	var pwd := password.strip_edges()
	if nick.is_empty():
		return {"ok": false, "error": "请先填写您的演出昵称"}
	if nick.length() > 14:
		return {"ok": false, "error": "昵称请控制在 14 个字符以内"}
	if not pwd.is_empty() and pwd.length() < 2:
		return {"ok": false, "error": "若设置密码请至少输入两位字符（或留空免密）"}
	if accounts.has(nick):
		return {"ok": false, "error": "这位乐手已经登记过了，请直接登录"}
	var valid_av := avatar if (avatar in AVATAR_CHOICES) else "flute"
	accounts[nick] = _make_default_profile(nick, pwd, valid_av)
	current_user = nick
	_restore_selection()
	save_data()
	return {"ok": true}

func login_account(nickname: String, password: String) -> Dictionary:
	var nick := nickname.strip_edges()
	var pwd := password.strip_edges()
	if nick.is_empty():
		return {"ok": false, "error": "请输入乐手昵称"}
	if not accounts.has(nick):
		return {"ok": false, "error": "未找到该乐手，请先注册登记"}
	var stored_pwd := str(accounts[nick].get("password", ""))
	if not stored_pwd.is_empty() and stored_pwd != pwd:
		return {"ok": false, "error": "密码不匹配，请再核对一次"}
	current_user = nick
	_restore_selection()
	save_data()
	return {"ok": true}

func get_level(idx: int) -> Dictionary:
	return LEVELS[clampi(idx, 0, LEVELS.size() - 1)]

func get_level_by_id(level_id: String) -> Dictionary:
	for lvl in LEVELS:
		if lvl["id"] == level_id:
			return lvl
	return LEVELS[0]

func is_level_unlocked(idx: int) -> bool:
	if idx == 0:
		return true
	var prev_lvl: Dictionary = LEVELS[idx - 1]
	var prof := get_profile()
	var part_stars: Dictionary = prof.get("part_stars", {})
	for inst in prev_lvl["instruments"]:
		if int(part_stars.get("%s:%s" % [prev_lvl["id"], inst], 0)) >= 1:
			return true
	return false

func get_unlocked_parts(level_id: String) -> Array:
	var prof := get_profile()
	var up: Dictionary = prof.get("unlocked_parts", {})
	if not up.has(level_id):
		for i in range(LEVELS.size()):
			if LEVELS[i]["id"] == level_id and is_level_unlocked(i):
				up[level_id] = [LEVELS[i]["instruments"][0]]
				prof["unlocked_parts"] = up
				return up[level_id]
		return []
	return up[level_id]

func is_part_unlocked(level_id: String, inst: String) -> bool:
	return inst in get_unlocked_parts(level_id)

func get_part_stars(level_id: String, inst: String) -> int:
	var prof := get_profile()
	var ps: Dictionary = prof.get("part_stars", {})
	return int(ps.get("%s:%s" % [level_id, inst], 0))

func get_cleared_parts(level_id: String) -> Array:
	var lvl := get_level_by_id(level_id)
	var out := []
	for inst in lvl["instruments"]:
		if get_part_stars(level_id, str(inst)) >= 1:
			out.append(str(inst))
	return out

func get_total_stars() -> Dictionary:
	var earned := 0
	var max_s := 0
	for lvl in LEVELS:
		var lid: String = str(lvl["id"])
		var insts: Array = lvl["instruments"]
		max_s += insts.size() * 3
		for inst in insts:
			earned += get_part_stars(lid, str(inst))
	return {"earned": earned, "max": max_s}

func get_theme_by_id(tid: String) -> Dictionary:
	for th in THEMES:
		if th["id"] == tid:
			return th
	return THEMES[0]

func get_aura_by_id(aid: String) -> Dictionary:
	for au in AURAS:
		if au["id"] == aid:
			return au
	return AURAS[0]

func get_equipped_theme() -> Dictionary:
	var prof := get_profile()
	return get_theme_by_id(str(prof.get("equipped_theme", "theme_classic")))

func get_equipped_aura() -> Dictionary:
	var prof := get_profile()
	return get_aura_by_id(str(prof.get("equipped_aura", "aura_none")))

func get_settings() -> Dictionary:
	var prof := get_profile()
	var raw = prof.get("settings", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return DEFAULT_SETTINGS.duplicate()
	return {
		"audio_offset_ms": clampi(int(raw.get("audio_offset_ms", 0)), -120, 120),
		"scroll_speed": clampf(float(raw.get("scroll_speed", 1.0)), 0.75, 1.6),
		"volume": clampf(float(raw.get("volume", 0.85)), 0.0, 1.0),
		"muted": bool(raw.get("muted", false)),
	}

func update_settings(partial: Dictionary) -> Dictionary:
	var prof := get_profile()
	var cur := get_settings()
	for k in partial.keys():
		cur[k] = partial[k]
	cur["audio_offset_ms"] = clampi(int(cur.get("audio_offset_ms", 0)), -120, 120)
	cur["scroll_speed"] = snappedf(clampf(float(cur.get("scroll_speed", 1.0)), 0.75, 1.6), 0.05)
	cur["volume"] = clampf(float(cur.get("volume", 0.85)), 0.0, 1.0)
	cur["muted"] = bool(cur.get("muted", false))
	prof["settings"] = cur
	if is_logged_in():
		save_data()
	return cur

func buy_or_equip_theme(tid: String) -> Dictionary:
	var prof := get_profile()
	var owned: Array = prof.get("owned_themes", ["theme_classic"])
	var th := get_theme_by_id(tid)
	if th["id"] != tid:
		return {"ok": false, "msg": "未找到该演出皮肤"}
	if not (tid in owned):
		var price := int(th["price"])
		var coins := int(prof.get("coins", 0))
		if coins < price:
			return {"ok": false, "msg": "游戏币不足，还差 %d 枚" % (price - coins)}
		prof["coins"] = coins - price
		owned.append(tid)
		prof["owned_themes"] = owned
	prof["equipped_theme"] = tid
	if tid != "theme_classic":
		var stats: Dictionary = prof.get("stats", {})
		stats["costumes_equipped_count"] = maxi(1, int(stats.get("costumes_equipped_count", 0)))
		prof["stats"] = stats
	if is_logged_in():
		save_data()
	return {"ok": true, "msg": "已启用演出皮肤「%s」" % th["name"]}

func buy_or_equip_aura(aid: String) -> Dictionary:
	var prof := get_profile()
	var owned: Array = prof.get("owned_auras", ["aura_none"])
	var au := get_aura_by_id(aid)
	if au["id"] != aid:
		return {"ok": false, "msg": "未找到该舞台光环"}
	if not (aid in owned):
		var price := int(au["price"])
		var coins := int(prof.get("coins", 0))
		if coins < price:
			return {"ok": false, "msg": "游戏币不足，还差 %d 枚" % (price - coins)}
		prof["coins"] = coins - price
		owned.append(aid)
		prof["owned_auras"] = owned
	prof["equipped_aura"] = aid
	if aid != "aura_none":
		var stats: Dictionary = prof.get("stats", {})
		stats["costumes_equipped_count"] = maxi(1, int(stats.get("costumes_equipped_count", 0)))
		prof["stats"] = stats
	if is_logged_in():
		save_data()
	return {"ok": true, "msg": "已装备舞台光环「%s」" % au["name"]}

func is_piece_completed(level_id: String) -> bool:
	return _is_piece_completed_for_profile(get_profile(), level_id)

func _is_piece_completed_for_profile(prof: Dictionary, level_id: String) -> bool:
	var ps: Dictionary = prof.get("part_stars", {})
	for lvl in LEVELS:
		if lvl["id"] == level_id:
			for inst in lvl["instruments"]:
				if int(ps.get("%s:%s" % [level_id, inst], 0)) < 1:
					return false
			return true
	return false

func record_play_result(level_idx: int, inst: String, score: int, accuracy: float, max_combo: int, counts: Dictionary) -> Dictionary:
	var lvl := get_level(level_idx)
	var lid: String = lvl["id"]
	var stars := 0
	if accuracy >= 90.0:
		stars = 3
	elif accuracy >= 75.0:
		stars = 2
	elif accuracy >= 60.0:
		stars = 1

	var passed := stars >= 1
	var coins_earned := 0
	if stars == 1:
		coins_earned = 25
	elif stars == 2:
		coins_earned = 45
	elif stars == 3:
		coins_earned = 70
	else:
		coins_earned = 5

	var prof := get_profile()
	var was_completed := is_piece_completed(lid)
	var newly_unlocked_part := ""
	var newly_unlocked_level := ""
	var is_new_best := false

	prof["coins"] = int(prof.get("coins", 0)) + coins_earned
	prof["last_level"] = level_idx
	prof["last_instrument"] = inst
	var stats: Dictionary = prof.get("stats", {})

	if passed:
		stats["plays_passed"] = int(stats.get("plays_passed", 0)) + 1
		if stars == 3:
			stats["three_star_clears"] = int(stats.get("three_star_clears", 0)) + 1
		var key := "%s:%s" % [lid, inst]
		var ps: Dictionary = prof.get("part_stars", {})
		ps[key] = maxi(int(ps.get(key, 0)), stars)
		prof["part_stars"] = ps

		var bs: Dictionary = prof.get("part_best_score", {})
		var prev_best := int(bs.get(key, 0))
		is_new_best = score > prev_best
		bs[key] = maxi(prev_best, score)
		prof["part_best_score"] = bs

		# Unlock next instrument in this piece
		var up: Dictionary = prof.get("unlocked_parts", {})
		var arr: Array = up.get(lid, [lvl["instruments"][0]])
		var inst_idx: int = lvl["instruments"].find(inst)
		if inst_idx >= 0 and inst_idx + 1 < lvl["instruments"].size():
			var next_inst: String = lvl["instruments"][inst_idx + 1]
			if not (next_inst in arr):
				arr.append(next_inst)
				newly_unlocked_part = next_inst
		up[lid] = arr

		# Unlock next piece's first instrument once this piece has at least 1 star
		if level_idx + 1 < LEVELS.size():
			var next_lvl: Dictionary = LEVELS[level_idx + 1]
			var next_lid: String = next_lvl["id"]
			if not up.has(next_lid) or (up[next_lid] as Array).is_empty():
				up[next_lid] = [next_lvl["instruments"][0]]
				newly_unlocked_level = next_lvl["name"]
		prof["unlocked_parts"] = up

	prof["stats"] = stats
	var piece_just_completed := (not was_completed) and is_piece_completed(lid)
	var piece_completed := is_piece_completed(lid)
	if is_logged_in():
		save_data()

	last_result = {
		"level_idx": level_idx,
		"level_id": lid,
		"level_name": lvl["name"],
		"instrument": inst,
		"instrument_name": INSTRUMENT_NAMES.get(inst, inst),
		"score": score,
		"accuracy": accuracy,
		"max_combo": max_combo,
		"stars": stars,
		"passed": passed,
		"is_new_best": is_new_best,
		"coins_earned": coins_earned,
		"counts": counts,
		"newly_unlocked_part": newly_unlocked_part,
		"newly_unlocked_level": newly_unlocked_level,
		"piece_just_completed": piece_just_completed,
		"piece_completed": piece_completed,
	}
	return last_result

func get_task_progress(task_def: Dictionary) -> int:
	var prof := get_profile()
	var stats: Dictionary = prof.get("stats", {})
	var metric: String = task_def["metric"]
	match metric:
		"plays_passed":
			return int(stats.get("plays_passed", 0))
		"costumes_equipped_count":
			return int(stats.get("costumes_equipped_count", 0))
		"three_star_clears":
			return int(stats.get("three_star_clears", 0))
		"unlocked_parts":
			var total := 0
			var up: Dictionary = prof.get("unlocked_parts", {})
			for k in up.keys():
				total += (up[k] as Array).size()
			return total
		"pieces_completed":
			var cnt := 0
			for lvl in LEVELS:
				if is_piece_completed(lvl["id"]):
					cnt += 1
			return cnt
	return 0

func is_task_claimed(task_id: String) -> bool:
	var prof := get_profile()
	return task_id in (prof.get("claimed_tasks", []) as Array)

func claim_task(task_id: String) -> bool:
	if is_task_claimed(task_id):
		return false
	for td in TASK_DEFS:
		if td["id"] == task_id:
			if get_task_progress(td) >= int(td["target"]):
				var prof := get_profile()
				var claimed: Array = prof.get("claimed_tasks", [])
				claimed.append(task_id)
				prof["claimed_tasks"] = claimed
				prof["coins"] = int(prof.get("coins", 0)) + int(td["reward"])
				if is_logged_in():
					save_data()
				return true
	return false

func get_costume_by_id(costume_id: String) -> Dictionary:
	for c in COSTUMES:
		if c["id"] == costume_id:
			return c
	return {}

func get_default_for_slot(slot_id: String) -> String:
	for s in COSTUME_SLOTS:
		if s["id"] == slot_id:
			return str(s["default"])
	return ""

func resolve_equipped_slots(equipped: Array) -> Dictionary:
	var slots := {"outfit": "outfit_classic", "head": "hat_fedora", "face": "face_shades", "back": ""}
	for raw_cid in equipped:
		var item := get_costume_by_id(str(raw_cid))
		if not item.is_empty():
			slots[str(item["slot"])] = str(item["id"])
	return slots

func is_default_costumes(equipped: Array) -> bool:
	var s := resolve_equipped_slots(equipped)
	return s["outfit"] == "outfit_classic" and s["head"] == "hat_fedora" and s["face"] == "face_shades" and str(s["back"]).is_empty()

func buy_or_toggle_costume(costume_id: String) -> Dictionary:
	var prof := get_profile()
	var owned: Array = prof.get("owned_costumes", DEFAULT_COSTUMES.duplicate())
	var equipped: Array = prof.get("equipped_costumes", DEFAULT_COSTUMES.duplicate())
	var item := get_costume_by_id(costume_id)
	if item.is_empty():
		return {"ok": false, "msg": "未找到该装扮"}

	if not (costume_id in owned):
		var price := int(item["price"])
		var coins := int(prof.get("coins", 0))
		if coins < price:
			return {"ok": false, "msg": "游戏币不足，还差 %d 枚" % (price - coins)}
		prof["coins"] = coins - price
		owned.append(costume_id)
		prof["owned_costumes"] = owned
		_equip_slot(equipped, item)
		prof["equipped_costumes"] = equipped
		var stats: Dictionary = prof.get("stats", {})
		stats["costumes_equipped_count"] = int(stats.get("costumes_equipped_count", 0)) + 1
		prof["stats"] = stats
		if is_logged_in():
			save_data()
		return {"ok": true, "action": "bought", "msg": "已收下并穿戴「%s」" % item["name"]}
	else:
		if costume_id in equipped:
			var slot := str(item["slot"])
			var fallback := get_default_for_slot(slot)
			if costume_id == fallback and not fallback.is_empty():
				return {"ok": true, "action": "kept", "msg": "已是默认经典装扮"}
			equipped.erase(costume_id)
			if not fallback.is_empty() and not (fallback in equipped):
				equipped.append(fallback)
			prof["equipped_costumes"] = equipped
			if is_logged_in():
				save_data()
			var tip := "已卸下「%s」" % item["name"] if fallback.is_empty() else "已切回经典默认装扮"
			return {"ok": true, "action": "unequipped", "msg": tip}
		else:
			_equip_slot(equipped, item)
			prof["equipped_costumes"] = equipped
			var stats: Dictionary = prof.get("stats", {})
			stats["costumes_equipped_count"] = int(stats.get("costumes_equipped_count", 0)) + 1
			prof["stats"] = stats
			if is_logged_in():
				save_data()
			return {"ok": true, "action": "equipped", "msg": "已穿戴「%s」" % item["name"]}

func unequip_all_costumes() -> void:
	var prof := get_profile()
	prof["equipped_costumes"] = DEFAULT_COSTUMES.duplicate()
	if is_logged_in():
		save_data()

func _equip_slot(equipped: Array, item: Dictionary) -> void:
	var slot: String = item["slot"]
	for c in COSTUMES:
		if c["slot"] == slot and c["id"] in equipped:
			equipped.erase(c["id"])
	equipped.append(item["id"])

# Live friend card resolution from REAL registered local accounts ONLY (NO fake guests!).
func get_friend_cards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var prof := get_profile()
	var friend_nicks: Array = prof.get("friends", [])
	for entry in friend_nicks:
		var nick := str(entry)
		if not accounts.has(nick):
			continue
		result.append(_build_account_card(accounts[nick]))
	return result

func _build_account_card(acc: Dictionary) -> Dictionary:
	var ps: Dictionary = acc.get("part_stars", {})
	var total_stars := 0
	var cleared_parts := 0
	for k in ps.keys():
		var st := int(ps[k])
		if st >= 1:
			total_stars += st
			cleared_parts += 1
	var fin: Array[String] = []
	for lvl in LEVELS:
		if _is_piece_completed_for_profile(acc, lvl["id"]):
			fin.append(str(lvl["name"]))
	return {
		"nickname": str(acc.get("nickname", "")),
		"avatar": str(acc.get("avatar", "flute")),
		"costumes": (acc.get("equipped_costumes", []) as Array).duplicate(),
		"aura": str(acc.get("equipped_aura", "aura_none")),
		"finished": fin,
		"stars": total_stars,
		"cleared_parts": cleared_parts,
	}

func remove_friend(nick: String) -> bool:
	var prof := get_profile()
	var friends: Array = prof.get("friends", [])
	if nick in friends:
		friends.erase(nick)
		prof["friends"] = friends
		if is_logged_in():
			save_data()
		return true
	return false

func add_friend_by_nickname(nick_raw: String) -> Dictionary:
	var nick := nick_raw.strip_edges()
	if nick.is_empty():
		return {"ok": false, "msg": "请输入本机乐手的昵称"}
	var prof := get_profile()
	if nick == str(prof.get("nickname", "")):
		return {"ok": false, "msg": "不能添加自己"}
	if not accounts.has(nick):
		return {"ok": false, "msg": "本机没有这位乐手，请检查昵称"}
	var friends: Array = prof.get("friends", [])
	if nick in friends:
		return {"ok": false, "msg": "已经添加过这位乐友"}
	friends.append(nick)
	prof["friends"] = friends
	if is_logged_in():
		save_data()
	return {
		"ok": true,
		"msg": "已添加「%s」" % nick,
		"friend": _build_account_card(accounts[nick]),
	}

func get_player_finished_pieces() -> Array:
	var fin := []
	for lvl in LEVELS:
		if is_piece_completed(lvl["id"]):
			fin.append(lvl["name"])
	return fin

# Build rich, authentic, recognizable public-domain multi-instrument scores for ALL 11 pieces!
# Every part of a piece shares the exact same tempo, key, start beat (2.0), and total length!
# Each note: {"beat": float, "midi": int, "dur": float, "lane": int}
# dur <= 0.65 -> eighth note (short tap)
# 0.65 < dur < 1.45 -> quarter note (tap)
# dur >= 1.45 -> half/long note (hold & release)
func _build_piece_scores() -> void:
	piece_scores["twinkle"] = _build_twinkle()
	piece_scores["ode_to_joy"] = _build_ode_to_joy()
	piece_scores["jingle_bells"] = _build_jingle_bells()
	piece_scores["radetzky"] = _build_radetzky()
	piece_scores["spring"] = _build_spring()
	piece_scores["new_world"] = _build_new_world()
	piece_scores["canon"] = _build_canon()
	piece_scores["fur_elise"] = _build_fur_elise()
	piece_scores["turkish_march"] = _build_turkish_march()
	piece_scores["swan_lake"] = _build_swan_lake()
	piece_scores["jasmine_flower"] = _build_jasmine_flower()

func _n(beat: float, midi: int, dur: float, lane: int) -> Dictionary:
	return {"beat": beat, "midi": midi, "dur": dur, "lane": clampi(lane, 0, 3)}

# 1. 小星星 (C major, total end beat = 40.0)
func _build_twinkle() -> Dictionary:
	var flute := [
		_n(2.0, 72, 1.0, 0), _n(3.0, 72, 1.0, 0), _n(4.0, 79, 1.0, 2), _n(5.0, 79, 1.0, 2),
		_n(6.0, 81, 1.0, 3), _n(7.0, 81, 1.0, 3), _n(8.0, 79, 2.0, 2),
		_n(10.0, 77, 1.0, 1), _n(11.0, 77, 1.0, 1), _n(12.0, 76, 0.5, 2), _n(12.5, 76, 0.5, 1), _n(13.0, 76, 1.0, 1),
		_n(14.0, 74, 1.0, 0), _n(15.0, 74, 1.0, 1), _n(16.0, 72, 2.0, 0),
		_n(18.0, 79, 1.0, 3), _n(19.0, 79, 0.5, 2), _n(19.5, 77, 0.5, 1), _n(20.0, 77, 1.0, 1), _n(21.0, 77, 1.0, 2),
		_n(22.0, 76, 1.0, 1), _n(23.0, 76, 1.0, 2), _n(24.0, 74, 2.0, 0),
		_n(26.0, 72, 1.0, 0), _n(27.0, 72, 0.5, 1), _n(27.5, 74, 0.5, 2), _n(28.0, 79, 1.0, 3), _n(29.0, 79, 1.0, 2),
		_n(30.0, 81, 1.0, 3), _n(31.0, 81, 1.0, 2), _n(32.0, 79, 2.0, 1),
		_n(34.0, 77, 1.0, 2), _n(35.0, 76, 1.0, 1), _n(36.0, 74, 1.0, 0), _n(37.0, 74, 1.0, 1), _n(38.0, 72, 2.0, 2),
	]
	var clarinet := [
		_n(2.0, 60, 2.0, 0), _n(4.0, 64, 1.0, 1), _n(5.0, 67, 1.0, 2),
		_n(6.0, 65, 1.0, 1), _n(7.0, 69, 1.0, 3), _n(8.0, 67, 2.0, 2),
		_n(10.0, 62, 1.0, 0), _n(11.0, 65, 1.0, 1), _n(12.0, 64, 1.0, 2), _n(13.0, 60, 1.0, 0),
		_n(14.0, 62, 0.5, 1), _n(14.5, 65, 0.5, 2), _n(15.0, 67, 1.0, 3), _n(16.0, 64, 2.0, 1),
		_n(18.0, 64, 1.0, 2), _n(19.0, 67, 1.0, 3), _n(20.0, 62, 1.0, 1), _n(21.0, 65, 1.0, 2),
		_n(22.0, 60, 1.0, 0), _n(23.0, 64, 1.0, 1), _n(24.0, 62, 2.0, 0),
		_n(26.0, 60, 1.0, 0), _n(27.0, 64, 1.0, 1), _n(28.0, 67, 1.0, 2), _n(29.0, 64, 1.0, 1),
		_n(30.0, 65, 1.0, 2), _n(31.0, 69, 1.0, 3), _n(32.0, 67, 2.0, 2),
		_n(34.0, 65, 1.0, 1), _n(35.0, 64, 1.0, 2), _n(36.0, 62, 1.0, 0), _n(37.0, 67, 1.0, 3), _n(38.0, 60, 2.0, 1),
	]
	return {"flute": flute, "clarinet": clarinet}

# 2. 欢乐颂 (C major, total end beat = 34.0)
func _build_ode_to_joy() -> Dictionary:
	var flute := [
		_n(2.0, 76, 1.0, 1), _n(3.0, 76, 1.0, 2), _n(4.0, 77, 1.0, 2), _n(5.0, 79, 1.0, 3),
		_n(6.0, 79, 1.0, 3), _n(7.0, 77, 1.0, 2), _n(8.0, 76, 1.0, 1), _n(9.0, 74, 1.0, 0),
		_n(10.0, 72, 1.0, 0), _n(11.0, 72, 1.0, 1), _n(12.0, 74, 1.0, 1), _n(13.0, 76, 1.0, 2),
		_n(14.0, 76, 1.5, 2), _n(15.5, 74, 0.5, 1), _n(16.0, 74, 2.0, 0),
		_n(18.0, 76, 1.0, 1), _n(19.0, 76, 1.0, 2), _n(20.0, 77, 1.0, 2), _n(21.0, 79, 1.0, 3),
		_n(22.0, 79, 1.0, 3), _n(23.0, 77, 1.0, 2), _n(24.0, 76, 1.0, 1), _n(25.0, 74, 1.0, 0),
		_n(26.0, 72, 1.0, 0), _n(27.0, 72, 1.0, 1), _n(28.0, 74, 1.0, 2), _n(29.0, 76, 1.0, 3),
		_n(30.0, 74, 1.5, 1), _n(31.5, 72, 0.5, 0), _n(32.0, 72, 2.0, 1),
	]
	var clarinet := [
		_n(2.0, 64, 2.0, 0), _n(4.0, 65, 1.0, 1), _n(5.0, 67, 1.0, 2),
		_n(6.0, 67, 1.0, 3), _n(7.0, 65, 1.0, 2), _n(8.0, 64, 1.0, 1), _n(9.0, 62, 1.0, 0),
		_n(10.0, 60, 1.0, 0), _n(11.0, 64, 0.5, 1), _n(11.5, 67, 0.5, 2), _n(12.0, 62, 1.0, 1), _n(13.0, 64, 1.0, 2),
		_n(14.0, 64, 1.5, 2), _n(15.5, 62, 0.5, 1), _n(16.0, 62, 2.0, 0),
		_n(18.0, 64, 1.0, 1), _n(19.0, 67, 1.0, 2), _n(20.0, 65, 1.0, 2), _n(21.0, 67, 1.0, 3),
		_n(22.0, 67, 1.0, 3), _n(23.0, 65, 1.0, 2), _n(24.0, 64, 1.0, 1), _n(25.0, 62, 1.0, 0),
		_n(26.0, 60, 2.0, 0), _n(28.0, 62, 1.0, 1), _n(29.0, 64, 1.0, 2),
		_n(30.0, 62, 1.5, 1), _n(31.5, 60, 0.5, 0), _n(32.0, 60, 2.0, 2),
	]
	var trombone := [
		_n(2.0, 48, 2.0, 0), _n(4.0, 55, 2.0, 2), _n(6.0, 48, 2.0, 1), _n(8.0, 55, 2.0, 3),
		_n(10.0, 48, 1.0, 0), _n(11.0, 52, 1.0, 1), _n(12.0, 55, 1.0, 2), _n(13.0, 52, 1.0, 1),
		_n(14.0, 55, 2.0, 3), _n(16.0, 50, 2.0, 0),
		_n(18.0, 48, 2.0, 0), _n(20.0, 55, 2.0, 2), _n(22.0, 53, 1.0, 2), _n(23.0, 55, 1.0, 3),
		_n(24.0, 52, 1.0, 1), _n(25.0, 50, 1.0, 0), _n(26.0, 48, 2.0, 0),
		_n(28.0, 50, 1.0, 1), _n(29.0, 55, 1.0, 3), _n(30.0, 55, 2.0, 2), _n(32.0, 48, 2.0, 1),
	]
	return {"flute": flute, "clarinet": clarinet, "trombone": trombone}

# 3. 铃儿响叮当 (C major, total end beat = 29.0)
func _build_jingle_bells() -> Dictionary:
	var flute := [
		_n(2.0, 76, 1.0, 1), _n(3.0, 76, 1.0, 2), _n(4.0, 76, 2.0, 2),
		_n(6.0, 76, 1.0, 1), _n(7.0, 76, 1.0, 2), _n(8.0, 76, 2.0, 3),
		_n(10.0, 76, 1.0, 2), _n(11.0, 79, 1.0, 3), _n(12.0, 72, 1.5, 0), _n(13.5, 74, 0.5, 1), _n(14.0, 76, 2.0, 2),
		_n(16.0, 77, 1.0, 2), _n(17.0, 77, 1.0, 3), _n(18.0, 77, 1.0, 2), _n(19.0, 77, 0.5, 2), _n(19.5, 77, 0.5, 1),
		_n(20.0, 76, 1.0, 1), _n(21.0, 76, 1.0, 2), _n(22.0, 76, 0.5, 2), _n(22.5, 76, 0.5, 1),
		_n(23.0, 79, 1.0, 3), _n(24.0, 79, 1.0, 3), _n(25.0, 77, 1.0, 2), _n(26.0, 74, 1.0, 1), _n(27.0, 72, 2.0, 0),
	]
	var french_horn := [
		_n(2.0, 60, 1.0, 0), _n(3.0, 64, 1.0, 1), _n(4.0, 67, 2.0, 2),
		_n(6.0, 60, 1.0, 0), _n(7.0, 64, 1.0, 1), _n(8.0, 67, 2.0, 3),
		_n(10.0, 64, 1.0, 1), _n(11.0, 67, 1.0, 2), _n(12.0, 60, 2.0, 0), _n(14.0, 64, 2.0, 1),
		_n(16.0, 65, 1.0, 2), _n(17.0, 69, 1.0, 3), _n(18.0, 65, 2.0, 2),
		_n(20.0, 64, 1.0, 1), _n(21.0, 67, 1.0, 2), _n(22.0, 64, 1.0, 1),
		_n(23.0, 67, 1.0, 3), _n(24.0, 67, 1.0, 2), _n(25.0, 65, 1.0, 1), _n(26.0, 62, 1.0, 0), _n(27.0, 60, 2.0, 1),
	]
	var trombone := [
		_n(2.0, 48, 2.0, 0), _n(4.0, 55, 2.0, 2), _n(6.0, 48, 2.0, 1), _n(8.0, 55, 2.0, 3),
		_n(10.0, 48, 1.0, 0), _n(11.0, 52, 1.0, 1), _n(12.0, 55, 2.0, 2), _n(14.0, 48, 2.0, 0),
		_n(16.0, 53, 2.0, 2), _n(18.0, 53, 2.0, 3), _n(20.0, 48, 2.0, 1),
		_n(22.0, 55, 1.0, 2), _n(23.0, 55, 1.0, 3), _n(24.0, 55, 1.0, 2), _n(25.0, 53, 1.0, 1),
		_n(26.0, 50, 1.0, 0), _n(27.0, 48, 2.0, 1),
	]
	return {"flute": flute, "french_horn": french_horn, "trombone": trombone}

# 4. 拉德茨基进行曲 (D major, total end beat = 30.0)
func _build_radetzky() -> Dictionary:
	var flute := [
		_n(2.0, 74, 0.5, 0), _n(2.5, 74, 0.5, 1), _n(3.0, 74, 0.5, 2), _n(3.5, 76, 0.5, 3),
		_n(4.0, 78, 1.0, 2), _n(5.0, 74, 1.0, 1), _n(6.0, 78, 1.0, 2), _n(7.0, 81, 1.0, 3),
		_n(8.0, 79, 0.5, 2), _n(8.5, 78, 0.5, 1), _n(9.0, 76, 1.0, 0), _n(10.0, 74, 2.0, 1),
		_n(12.0, 76, 0.5, 1), _n(12.5, 76, 0.5, 2), _n(13.0, 76, 0.5, 2), _n(13.5, 78, 0.5, 3),
		_n(14.0, 79, 1.0, 3), _n(15.0, 76, 1.0, 1), _n(16.0, 79, 1.0, 2), _n(17.0, 83, 1.0, 3),
		_n(18.0, 81, 1.5, 2), _n(19.5, 79, 0.5, 1), _n(20.0, 78, 2.0, 2),
		_n(22.0, 74, 0.5, 0), _n(22.5, 76, 0.5, 1), _n(23.0, 78, 1.0, 2), _n(24.0, 81, 1.0, 3),
		_n(25.0, 86, 1.5, 3), _n(26.5, 81, 0.5, 2), _n(27.0, 78, 1.0, 1), _n(28.0, 74, 2.0, 0),
	]
	var clarinet := [
		_n(2.0, 62, 1.0, 0), _n(3.0, 66, 1.0, 1), _n(4.0, 69, 1.0, 2), _n(5.0, 66, 1.0, 1),
		_n(6.0, 69, 1.0, 3), _n(7.0, 66, 1.0, 2), _n(8.0, 67, 1.0, 2), _n(9.0, 64, 1.0, 1), _n(10.0, 62, 2.0, 0),
		_n(12.0, 64, 1.0, 1), _n(13.0, 67, 1.0, 2), _n(14.0, 71, 1.0, 3), _n(15.0, 67, 1.0, 2),
		_n(16.0, 71, 1.0, 3), _n(17.0, 69, 1.0, 2), _n(18.0, 69, 2.0, 2), _n(20.0, 66, 2.0, 1),
		_n(22.0, 62, 1.0, 0), _n(23.0, 66, 1.0, 1), _n(24.0, 69, 1.0, 2), _n(25.0, 74, 1.0, 3),
		_n(26.0, 69, 1.0, 2), _n(27.0, 66, 1.0, 1), _n(28.0, 62, 2.0, 0),
	]
	var trombone := [
		_n(2.0, 50, 1.0, 0), _n(3.0, 57, 1.0, 2), _n(4.0, 50, 1.0, 0), _n(5.0, 57, 1.0, 2),
		_n(6.0, 50, 1.0, 1), _n(7.0, 57, 1.0, 3), _n(8.0, 55, 1.0, 2), _n(9.0, 52, 1.0, 1), _n(10.0, 50, 2.0, 0),
		_n(12.0, 52, 1.0, 1), _n(13.0, 57, 1.0, 3), _n(14.0, 55, 1.0, 2), _n(15.0, 52, 1.0, 1),
		_n(16.0, 55, 1.0, 2), _n(17.0, 57, 1.0, 3), _n(18.0, 57, 2.0, 3), _n(20.0, 50, 2.0, 0),
		_n(22.0, 50, 1.0, 0), _n(23.0, 54, 1.0, 1), _n(24.0, 57, 1.0, 2), _n(25.0, 62, 2.0, 3),
		_n(27.0, 57, 1.0, 2), _n(28.0, 50, 2.0, 0),
	]
	var drum_kit := [
		_n(2.0, 36, 0.5, 0), _n(2.5, 42, 0.5, 2), _n(3.0, 38, 0.5, 1), _n(3.5, 42, 0.5, 3),
		_n(4.0, 36, 1.0, 0), _n(5.0, 38, 1.0, 1), _n(6.0, 36, 1.0, 0), _n(7.0, 38, 1.0, 2),
		_n(8.0, 36, 0.5, 0), _n(8.5, 38, 0.5, 1), _n(9.0, 38, 1.0, 2), _n(10.0, 49, 2.0, 3),
		_n(12.0, 36, 0.5, 0), _n(12.5, 42, 0.5, 2), _n(13.0, 38, 0.5, 1), _n(13.5, 42, 0.5, 3),
		_n(14.0, 36, 1.0, 0), _n(15.0, 38, 1.0, 2), _n(16.0, 36, 1.0, 1), _n(17.0, 38, 1.0, 3),
		_n(18.0, 49, 1.5, 3), _n(19.5, 38, 0.5, 1), _n(20.0, 36, 2.0, 0),
		_n(22.0, 36, 0.5, 0), _n(22.5, 38, 0.5, 1), _n(23.0, 36, 1.0, 0), _n(24.0, 38, 1.0, 2),
		_n(25.0, 49, 1.5, 3), _n(26.5, 38, 0.5, 1), _n(27.0, 38, 1.0, 2), _n(28.0, 49, 2.0, 3),
	]
	return {"flute": flute, "clarinet": clarinet, "trombone": trombone, "drum_kit": drum_kit}

# 5. 四季·春 (E major, total end beat = 29.0)
func _build_spring() -> Dictionary:
	var violin := [
		_n(2.0, 76, 1.0, 0), _n(3.0, 80, 1.0, 2), _n(4.0, 80, 1.0, 2), _n(5.0, 80, 1.0, 3),
		_n(6.0, 78, 0.5, 2), _n(6.5, 76, 0.5, 1), _n(7.0, 83, 2.0, 3),
		_n(9.0, 83, 0.5, 3), _n(9.5, 81, 0.5, 2), _n(10.0, 80, 1.0, 1), _n(11.0, 80, 1.0, 2), _n(12.0, 80, 1.0, 3),
		_n(13.0, 78, 0.5, 2), _n(13.5, 76, 0.5, 1), _n(14.0, 83, 2.0, 3),
		_n(16.0, 83, 0.5, 3), _n(16.5, 81, 0.5, 2), _n(17.0, 80, 1.0, 2), _n(18.0, 81, 0.5, 3), _n(18.5, 83, 0.5, 3),
		_n(19.0, 81, 1.0, 2), _n(20.0, 80, 1.0, 1), _n(21.0, 78, 1.5, 0), _n(22.5, 76, 0.5, 1),
		_n(23.0, 80, 1.0, 2), _n(24.0, 83, 1.0, 3), _n(25.0, 80, 1.0, 2), _n(26.0, 78, 1.0, 1), _n(27.0, 76, 2.0, 0),
	]
	var flute := [
		_n(2.0, 76, 1.0, 1), _n(3.0, 80, 1.0, 2), _n(4.0, 83, 1.0, 3), _n(5.0, 80, 1.0, 2),
		_n(6.0, 78, 1.0, 1), _n(7.0, 83, 2.0, 3),
		_n(9.0, 80, 1.0, 2), _n(10.0, 76, 1.0, 0), _n(11.0, 80, 1.0, 2), _n(12.0, 83, 1.0, 3),
		_n(13.0, 78, 1.0, 1), _n(14.0, 83, 2.0, 3),
		_n(16.0, 80, 1.0, 2), _n(17.0, 81, 1.0, 3), _n(18.0, 80, 1.0, 2), _n(19.0, 78, 1.0, 1),
		_n(20.0, 76, 1.0, 0), _n(21.0, 78, 2.0, 1), _n(23.0, 80, 1.0, 2), _n(24.0, 83, 1.0, 3),
		_n(25.0, 80, 1.0, 2), _n(26.0, 78, 1.0, 1), _n(27.0, 76, 2.0, 0),
	]
	var oboe := [
		_n(2.0, 68, 2.0, 1), _n(4.0, 71, 2.0, 2), _n(6.0, 71, 1.0, 2), _n(7.0, 75, 2.0, 3),
		_n(9.0, 71, 1.0, 2), _n(10.0, 68, 2.0, 1), _n(12.0, 71, 1.0, 2), _n(13.0, 69, 1.0, 1), _n(14.0, 75, 2.0, 3),
		_n(16.0, 73, 1.0, 2), _n(17.0, 71, 1.0, 1), _n(18.0, 73, 1.0, 2), _n(19.0, 71, 1.0, 1),
		_n(20.0, 68, 1.0, 0), _n(21.0, 71, 2.0, 2), _n(23.0, 71, 2.0, 2), _n(25.0, 68, 1.0, 1),
		_n(26.0, 71, 1.0, 2), _n(27.0, 68, 2.0, 0),
	]
	var trombone := [
		_n(2.0, 52, 2.0, 0), _n(4.0, 52, 2.0, 1), _n(6.0, 59, 1.0, 2), _n(7.0, 59, 2.0, 3),
		_n(9.0, 56, 1.0, 1), _n(10.0, 52, 2.0, 0), _n(12.0, 56, 2.0, 2), _n(14.0, 59, 2.0, 3),
		_n(16.0, 57, 2.0, 2), _n(18.0, 56, 2.0, 1), _n(20.0, 52, 1.0, 0), _n(21.0, 59, 2.0, 3),
		_n(23.0, 56, 2.0, 1), _n(25.0, 59, 2.0, 2), _n(27.0, 52, 2.0, 0),
	]
	return {"flute": flute, "oboe": oboe, "violin": violin, "trombone": trombone}

# 6. 自新大陆 (C major Largo, total end beat = 30.0)
func _build_new_world() -> Dictionary:
	var flute := [
		_n(2.0, 76, 1.5, 1), _n(3.5, 79, 0.5, 2), _n(4.0, 79, 2.0, 3),
		_n(6.0, 76, 1.5, 1), _n(7.5, 74, 0.5, 0), _n(8.0, 72, 2.0, 0),
		_n(10.0, 74, 1.0, 1), _n(11.0, 76, 1.0, 2), _n(12.0, 79, 1.5, 3), _n(13.5, 76, 0.5, 2), _n(14.0, 74, 2.0, 1),
		_n(16.0, 76, 1.5, 1), _n(17.5, 79, 0.5, 2), _n(18.0, 79, 2.0, 3),
		_n(20.0, 76, 1.5, 2), _n(21.5, 74, 0.5, 1), _n(22.0, 72, 2.0, 0),
		_n(24.0, 74, 1.0, 1), _n(25.0, 76, 1.0, 2), _n(26.0, 74, 1.5, 1), _n(27.5, 72, 0.5, 0), _n(28.0, 72, 2.0, 1),
	]
	var clarinet := [
		_n(2.0, 64, 2.0, 0), _n(4.0, 67, 2.0, 2), _n(6.0, 64, 2.0, 1), _n(8.0, 60, 2.0, 0),
		_n(10.0, 62, 1.0, 1), _n(11.0, 64, 1.0, 2), _n(12.0, 67, 2.0, 3), _n(14.0, 62, 2.0, 1),
		_n(16.0, 64, 2.0, 1), _n(18.0, 67, 2.0, 2), _n(20.0, 64, 2.0, 1), _n(22.0, 60, 2.0, 0),
		_n(24.0, 62, 1.0, 1), _n(25.0, 64, 1.0, 2), _n(26.0, 62, 2.0, 1), _n(28.0, 60, 2.0, 0),
	]
	var french_horn := [
		_n(2.0, 60, 2.0, 0), _n(4.0, 64, 2.0, 1), _n(6.0, 60, 2.0, 0), _n(8.0, 55, 2.0, 2),
		_n(10.0, 57, 2.0, 1), _n(12.0, 60, 2.0, 2), _n(14.0, 59, 2.0, 3),
		_n(16.0, 60, 2.0, 0), _n(18.0, 64, 2.0, 2), _n(20.0, 60, 2.0, 1), _n(22.0, 55, 2.0, 0),
		_n(24.0, 57, 2.0, 1), _n(26.0, 59, 2.0, 2), _n(28.0, 60, 2.0, 3),
	]
	var trombone := [
		_n(2.0, 48, 2.0, 0), _n(4.0, 48, 2.0, 1), _n(6.0, 53, 2.0, 2), _n(8.0, 48, 2.0, 0),
		_n(10.0, 50, 2.0, 1), _n(12.0, 52, 2.0, 2), _n(14.0, 55, 2.0, 3),
		_n(16.0, 48, 2.0, 0), _n(18.0, 52, 2.0, 2), _n(20.0, 53, 2.0, 2), _n(22.0, 48, 2.0, 0),
		_n(24.0, 50, 2.0, 1), _n(26.0, 55, 2.0, 3), _n(28.0, 48, 2.0, 1),
	]
	var drum_kit := [
		_n(2.0, 36, 1.0, 0), _n(4.0, 36, 1.0, 0), _n(5.0, 42, 1.0, 2),
		_n(6.0, 36, 1.0, 0), _n(8.0, 49, 2.0, 3),
		_n(10.0, 36, 1.0, 0), _n(11.0, 38, 1.0, 1), _n(12.0, 36, 1.0, 0), _n(14.0, 49, 2.0, 3),
		_n(16.0, 36, 1.0, 0), _n(18.0, 38, 1.0, 2), _n(20.0, 36, 1.0, 0), _n(22.0, 49, 2.0, 3),
		_n(24.0, 36, 1.0, 0), _n(25.0, 38, 1.0, 1), _n(26.0, 38, 1.0, 2), _n(28.0, 49, 2.0, 3),
	]
	return {
		"flute": flute,
		"clarinet": clarinet,
		"french_horn": french_horn,
		"trombone": trombone,
		"drum_kit": drum_kit,
	}

# 7. 卡农 (Pachelbel Canon in D: D - A - Bm - F#m - G - D - G - A, 2 cycles + cadence, total end beat = 36.0)
# Parts: violin, cello, flute
func _build_canon() -> Dictionary:
	# D major: D4=62, E4=64, F#4=66, G4=67, A4=69, B4=71, C#5=73, D5=74, E5=76, F#5=78, G5=79, A5=81
	var violin := [
		# Cycle 1: iconic stately canon descending line (2 beats per harmony)
		_n(2.0, 78, 2.0, 3), _n(4.0, 76, 2.0, 2), _n(6.0, 74, 2.0, 1), _n(8.0, 73, 2.0, 0),
		_n(10.0, 71, 2.0, 0), _n(12.0, 69, 2.0, 1), _n(14.0, 71, 2.0, 2), _n(16.0, 73, 2.0, 3),
		# Cycle 2: flowing quarter & eighth Baroque diminutions
		_n(18.0, 74, 1.0, 2), _n(19.0, 78, 1.0, 3), _n(20.0, 81, 1.0, 3), _n(21.0, 79, 0.5, 2), _n(21.5, 78, 0.5, 2),
		_n(22.0, 74, 1.0, 1), _n(23.0, 71, 1.0, 0), _n(24.0, 73, 1.0, 1), _n(25.0, 69, 1.0, 0),
		_n(26.0, 67, 0.5, 0), _n(26.5, 69, 0.5, 1), _n(27.0, 71, 1.0, 2), _n(28.0, 74, 1.0, 2), _n(29.0, 78, 1.0, 3),
		_n(30.0, 79, 0.5, 3), _n(30.5, 78, 0.5, 2), _n(31.0, 76, 1.0, 1), _n(32.0, 73, 1.0, 1), _n(33.0, 76, 1.0, 2),
		_n(34.0, 74, 2.0, 1),
	]
	var cello := [
		# Ground bass cycle 1: D3(50) A2(45) B2(47) F#2(42) G2(43) D2(38)->D3(50) G2(43) A2(45)
		_n(2.0, 50, 2.0, 2), _n(4.0, 45, 2.0, 0), _n(6.0, 47, 2.0, 1), _n(8.0, 42, 2.0, 0),
		_n(10.0, 43, 2.0, 1), _n(12.0, 50, 2.0, 3), _n(14.0, 43, 2.0, 1), _n(16.0, 45, 2.0, 2),
		# Ground bass cycle 2 with warm Baroque eighth/quarter cello motion
		_n(18.0, 50, 1.0, 2), _n(19.0, 54, 1.0, 3), _n(20.0, 45, 1.0, 0), _n(21.0, 49, 1.0, 1),
		_n(22.0, 47, 1.0, 1), _n(23.0, 50, 1.0, 2), _n(24.0, 42, 1.0, 0), _n(25.0, 45, 1.0, 1),
		_n(26.0, 43, 1.0, 0), _n(27.0, 47, 1.0, 2), _n(28.0, 50, 1.0, 3), _n(29.0, 54, 1.0, 3),
		_n(30.0, 43, 1.0, 1), _n(31.0, 47, 0.5, 2), _n(31.5, 50, 0.5, 3), _n(32.0, 45, 1.0, 1), _n(33.0, 49, 1.0, 2),
		_n(34.0, 50, 2.0, 2),
	]
	var flute := [
		# Canonic upper voice weaving in luminous thirds/sixths over the cello bass!
		_n(2.0, 74, 2.0, 1), _n(4.0, 73, 2.0, 0), _n(6.0, 78, 1.0, 3), _n(7.0, 74, 1.0, 1),
		_n(8.0, 76, 1.0, 2), _n(9.0, 73, 1.0, 1), _n(10.0, 74, 1.0, 2), _n(11.0, 71, 1.0, 0),
		_n(12.0, 74, 1.0, 2), _n(13.0, 78, 1.0, 3), _n(14.0, 79, 1.5, 3), _n(15.5, 78, 0.5, 2), _n(16.0, 76, 2.0, 1),
		# Cycle 2: radiant canon imitation echoing violin's melody!
		_n(18.0, 78, 1.0, 3), _n(19.0, 74, 0.5, 1), _n(19.5, 76, 0.5, 2), _n(20.0, 76, 1.0, 2), _n(21.0, 73, 1.0, 0),
		_n(22.0, 78, 1.0, 3), _n(23.0, 74, 1.0, 1), _n(24.0, 78, 1.0, 2), _n(25.0, 81, 1.0, 3),
		_n(26.0, 79, 1.0, 3), _n(27.0, 74, 1.0, 1), _n(28.0, 78, 1.0, 2), _n(29.0, 81, 1.0, 3),
		_n(30.0, 83, 1.0, 3), _n(31.0, 79, 1.0, 2), _n(32.0, 81, 1.5, 3), _n(33.5, 79, 0.5, 2),
		_n(34.0, 78, 2.0, 2),
	]
	return {"violin": violin, "cello": cello, "flute": flute}

# 8. 致爱丽丝 (Beethoven, Für Elise in A minor, cleanly split across piano, flute, violin; total end beat = 36.0)
# Parts: piano, flute, violin
func _build_fur_elise() -> Dictionary:
	# A minor: A3=57, E4=64, A4=69, B4=71, C5=72, D5=74, D#5=75, E5=76, F5=77, G5=79
	var piano := [
		# Expressive Beethoven arpeggiated harmonic bed (NOT duplicating the flute's solo line!)
		_n(2.0, 57, 1.0, 0), _n(3.0, 64, 1.0, 2), _n(4.0, 57, 1.0, 0), _n(5.0, 64, 1.0, 2),
		_n(6.0, 57, 1.0, 0), _n(7.0, 64, 0.5, 2), _n(7.5, 69, 0.5, 3), _n(8.0, 60, 1.0, 1), _n(9.0, 64, 1.0, 2),
		_n(10.0, 52, 1.0, 0), _n(11.0, 59, 0.5, 1), _n(11.5, 64, 0.5, 2), _n(12.0, 57, 2.0, 1),
		_n(14.0, 57, 1.0, 0), _n(15.0, 64, 1.0, 2), _n(16.0, 57, 1.0, 0), _n(17.0, 64, 1.0, 2),
		_n(18.0, 52, 1.0, 0), _n(19.0, 59, 1.0, 1), _n(20.0, 57, 2.0, 0),
		# C major / G major bright middle phrase accompaniment
		_n(22.0, 60, 1.0, 1), _n(23.0, 67, 1.0, 3), _n(24.0, 55, 1.0, 0), _n(25.0, 62, 1.0, 2),
		_n(26.0, 57, 1.0, 0), _n(27.0, 64, 1.0, 2), _n(28.0, 52, 2.0, 1),
		# Return to A minor cadence
		_n(30.0, 57, 1.0, 0), _n(31.0, 64, 1.0, 2), _n(32.0, 52, 1.0, 0), _n(33.0, 59, 1.0, 1),
		_n(34.0, 57, 2.0, 0),
	]
	var flute := [
		# Iconic Für Elise E5-D#5-E5-D#5-E5-B4-D5-C5-A4 theme!
		_n(2.0, 76, 0.5, 3), _n(2.5, 75, 0.5, 2), _n(3.0, 76, 0.5, 3), _n(3.5, 75, 0.5, 2),
		_n(4.0, 76, 0.5, 3), _n(4.5, 71, 0.5, 1), _n(5.0, 74, 0.5, 2), _n(5.5, 72, 0.5, 1),
		_n(6.0, 69, 2.0, 0),
		_n(8.0, 72, 0.5, 1), _n(8.5, 76, 0.5, 3), _n(9.0, 69, 1.0, 0),
		_n(10.0, 71, 1.0, 1), _n(11.0, 68, 0.5, 0), _n(11.5, 71, 0.5, 1), _n(12.0, 72, 2.0, 2),
		# Second statement
		_n(14.0, 76, 0.5, 3), _n(14.5, 75, 0.5, 2), _n(15.0, 76, 0.5, 3), _n(15.5, 75, 0.5, 2),
		_n(16.0, 76, 0.5, 3), _n(16.5, 71, 0.5, 1), _n(17.0, 74, 0.5, 2), _n(17.5, 72, 0.5, 1),
		_n(18.0, 71, 1.0, 1), _n(19.0, 72, 0.5, 2), _n(19.5, 71, 0.5, 1), _n(20.0, 69, 2.0, 0),
		# Lyrical C-major episode
		_n(22.0, 71, 0.5, 1), _n(22.5, 72, 0.5, 2), _n(23.0, 74, 1.0, 2), _n(24.0, 76, 1.5, 3), _n(25.5, 77, 0.5, 3),
		_n(26.0, 76, 1.0, 2), _n(27.0, 74, 1.0, 1), _n(28.0, 76, 2.0, 3),
		# Closing Für Elise reprise
		_n(30.0, 76, 0.5, 3), _n(30.5, 75, 0.5, 2), _n(31.0, 76, 0.5, 3), _n(31.5, 71, 0.5, 1),
		_n(32.0, 74, 1.0, 2), _n(33.0, 72, 1.0, 1), _n(34.0, 69, 2.0, 0),
	]
	var violin := [
		# Warm singing lyrical inner-string counter-voice & gentle sighs
		_n(2.0, 69, 2.0, 1), _n(4.0, 71, 2.0, 2), _n(6.0, 72, 1.0, 2), _n(7.0, 69, 1.0, 0),
		_n(8.0, 67, 1.0, 0), _n(9.0, 72, 1.0, 2), _n(10.0, 68, 2.0, 1), _n(12.0, 69, 2.0, 1),
		_n(14.0, 72, 2.0, 2), _n(16.0, 71, 1.0, 2), _n(17.0, 69, 1.0, 1), _n(18.0, 68, 1.0, 0),
		_n(19.0, 71, 1.0, 2), _n(20.0, 72, 2.0, 2),
		_n(22.0, 67, 1.0, 0), _n(23.0, 72, 1.0, 2), _n(24.0, 71, 1.0, 1), _n(25.0, 74, 1.0, 3),
		_n(26.0, 72, 1.0, 2), _n(27.0, 69, 1.0, 0), _n(28.0, 71, 2.0, 1),
		_n(30.0, 72, 1.0, 2), _n(31.0, 69, 1.0, 0), _n(32.0, 68, 1.0, 1), _n(33.0, 71, 1.0, 2),
		_n(34.0, 72, 2.0, 2),
	]
	return {"piano": piano, "flute": flute, "violin": violin}

# 9. 土耳其进行曲 (Mozart, Rondo Alla Turca in A minor, total end beat = 34.0)
# Parts: piano, flute, clarinet, snare_drum
func _build_turkish_march() -> Dictionary:
	var flute := [
		# Iconic Mozart Alla Turca B-A-G#-A C | D-C-B-C E | F-E-D#-E B-A-G#-A C
		_n(2.0, 71, 0.5, 1), _n(2.5, 69, 0.5, 0), _n(3.0, 68, 0.5, 0), _n(3.5, 69, 0.5, 1),
		_n(4.0, 72, 2.0, 2),
		_n(6.0, 74, 0.5, 2), _n(6.5, 72, 0.5, 1), _n(7.0, 71, 0.5, 1), _n(7.5, 72, 0.5, 2),
		_n(8.0, 76, 2.0, 3),
		_n(10.0, 77, 0.5, 3), _n(10.5, 76, 0.5, 2), _n(11.0, 75, 0.5, 2), _n(11.5, 76, 0.5, 3),
		_n(12.0, 83, 0.5, 3), _n(12.5, 81, 0.5, 2), _n(13.0, 80, 0.5, 1), _n(13.5, 81, 0.5, 2),
		_n(14.0, 84, 2.0, 3),
		# Second energetic Turkish fanfare cadence
		_n(16.0, 81, 1.0, 2), _n(17.0, 84, 1.0, 3), _n(18.0, 79, 0.5, 1), _n(18.5, 81, 0.5, 2), _n(19.0, 79, 1.0, 1),
		_n(20.0, 77, 1.0, 1), _n(21.0, 76, 1.0, 0), _n(22.0, 74, 1.0, 1), _n(23.0, 76, 1.0, 2),
		_n(24.0, 79, 2.0, 3),
		_n(26.0, 76, 0.5, 2), _n(26.5, 74, 0.5, 1), _n(27.0, 72, 0.5, 1), _n(27.5, 71, 0.5, 0),
		_n(28.0, 69, 1.0, 0), _n(29.0, 72, 1.0, 2), _n(30.0, 71, 1.0, 1), _n(31.0, 76, 1.0, 3),
		_n(32.0, 69, 2.0, 0),
	]
	var piano := [
		# Crisp Mozart left-hand marching chord pulse
		_n(2.0, 57, 1.0, 0), _n(3.0, 64, 1.0, 2), _n(4.0, 57, 1.0, 0), _n(5.0, 60, 1.0, 1),
		_n(6.0, 57, 1.0, 0), _n(7.0, 64, 1.0, 2), _n(8.0, 57, 1.0, 0), _n(9.0, 64, 1.0, 2),
		_n(10.0, 57, 1.0, 0), _n(11.0, 60, 1.0, 1), _n(12.0, 52, 1.0, 0), _n(13.0, 59, 1.0, 1),
		_n(14.0, 57, 2.0, 2),
		_n(16.0, 60, 1.0, 1), _n(17.0, 64, 1.0, 2), _n(18.0, 55, 1.0, 0), _n(19.0, 62, 1.0, 2),
		_n(20.0, 53, 1.0, 0), _n(21.0, 60, 1.0, 1), _n(22.0, 55, 1.0, 1), _n(23.0, 59, 1.0, 2),
		_n(24.0, 60, 2.0, 2),
		_n(26.0, 57, 1.0, 0), _n(27.0, 60, 1.0, 1), _n(28.0, 57, 1.0, 0), _n(29.0, 64, 1.0, 2),
		_n(30.0, 52, 1.0, 0), _n(31.0, 59, 1.0, 1), _n(32.0, 57, 2.0, 1),
	]
	var clarinet := [
		# Playful woodwind harmony in thirds & march counter-phrases
		_n(2.0, 64, 1.0, 1), _n(3.0, 64, 1.0, 1), _n(4.0, 69, 2.0, 2),
		_n(6.0, 69, 1.0, 2), _n(7.0, 68, 1.0, 1), _n(8.0, 72, 2.0, 3),
		_n(10.0, 72, 1.0, 2), _n(11.0, 71, 1.0, 1), _n(12.0, 76, 1.0, 3), _n(13.0, 74, 1.0, 2),
		_n(14.0, 72, 2.0, 2),
		_n(16.0, 72, 1.0, 2), _n(17.0, 76, 1.0, 3), _n(18.0, 71, 1.0, 1), _n(19.0, 74, 1.0, 2),
		_n(20.0, 69, 1.0, 1), _n(21.0, 72, 1.0, 2), _n(22.0, 67, 1.0, 0), _n(23.0, 71, 1.0, 1),
		_n(24.0, 72, 2.0, 2),
		_n(26.0, 69, 1.0, 1), _n(27.0, 68, 1.0, 0), _n(28.0, 64, 1.0, 0), _n(29.0, 69, 1.0, 2),
		_n(30.0, 68, 1.0, 1), _n(31.0, 71, 1.0, 2), _n(32.0, 64, 2.0, 1),
	]
	var snare_drum := [
		# Janissary Turkish march snare drum: 38=crisp tap, 39=rim click, 40=accent, 41=sustained buzz roll!
		_n(2.0, 40, 0.5, 0), _n(2.5, 38, 0.5, 1), _n(3.0, 38, 0.5, 2), _n(3.5, 38, 0.5, 1),
		_n(4.0, 41, 2.0, 3),
		_n(6.0, 40, 0.5, 0), _n(6.5, 38, 0.5, 1), _n(7.0, 38, 0.5, 2), _n(7.5, 38, 0.5, 1),
		_n(8.0, 41, 2.0, 3),
		_n(10.0, 40, 0.5, 0), _n(10.5, 38, 0.5, 1), _n(11.0, 39, 0.5, 2), _n(11.5, 38, 0.5, 3),
		_n(12.0, 40, 0.5, 0), _n(12.5, 38, 0.5, 1), _n(13.0, 40, 1.0, 2),
		_n(14.0, 41, 2.0, 3),
		_n(16.0, 40, 1.0, 0), _n(17.0, 39, 1.0, 2), _n(18.0, 40, 0.5, 1), _n(18.5, 38, 0.5, 2), _n(19.0, 39, 1.0, 3),
		_n(20.0, 40, 1.0, 0), _n(21.0, 38, 1.0, 1), _n(22.0, 39, 1.0, 2), _n(23.0, 40, 1.0, 3),
		_n(24.0, 41, 2.0, 2),
		_n(26.0, 40, 0.5, 0), _n(26.5, 38, 0.5, 1), _n(27.0, 38, 0.5, 2), _n(27.5, 38, 0.5, 3),
		_n(28.0, 40, 1.0, 0), _n(29.0, 39, 1.0, 1), _n(30.0, 40, 1.0, 2), _n(31.0, 38, 1.0, 3),
		_n(32.0, 41, 2.0, 3),
	]
	return {"piano": piano, "flute": flute, "clarinet": clarinet, "snare_drum": snare_drum}

# 10. 天鹅湖 (Tchaikovsky, Swan Lake Scene Op.20 in B minor, total end beat = 36.0)
# Parts: violin, cello, flute, french_horn
func _build_swan_lake() -> Dictionary:
	# B minor: B3=59, D4=62, F#4=66, G4=67, A4=69, B4=71, C#5=73, D5=74, E5=76, F#5=78, G5=79
	var violin := [
		# Iconic soaring Swan Lake melody!
		_n(2.0, 78, 2.0, 3), _n(4.0, 71, 0.5, 0), _n(4.5, 73, 0.5, 1), _n(5.0, 74, 0.5, 2), _n(5.5, 76, 0.5, 2),
		_n(6.0, 78, 1.5, 3), _n(7.5, 74, 0.5, 1), _n(8.0, 78, 2.0, 3),
		_n(10.0, 74, 1.0, 1), _n(11.0, 78, 1.0, 3), _n(12.0, 71, 1.0, 0), _n(13.0, 74, 1.0, 2),
		_n(14.0, 71, 1.0, 1), _n(15.0, 67, 1.0, 0), _n(16.0, 74, 1.0, 2), _n(17.0, 71, 1.0, 1),
		_n(18.0, 73, 2.0, 2),
		# Dramatic second phrase rising to G5-F#5 and resolving to B4!
		_n(20.0, 78, 2.0, 3), _n(22.0, 71, 0.5, 0), _n(22.5, 73, 0.5, 1), _n(23.0, 74, 0.5, 2), _n(23.5, 76, 0.5, 2),
		_n(24.0, 78, 1.5, 3), _n(25.5, 79, 0.5, 3), _n(26.0, 78, 1.0, 3), _n(27.0, 76, 1.0, 2),
		_n(28.0, 74, 1.5, 1), _n(29.5, 73, 0.5, 1), _n(30.0, 71, 2.0, 0),
		_n(32.0, 74, 1.0, 2), _n(33.0, 73, 1.0, 1), _n(34.0, 71, 2.0, 0),
	]
	var cello := [
		# Noble deep Tchaikovsky B-minor pulse & bass line
		_n(2.0, 47, 2.0, 0), _n(4.0, 54, 2.0, 2), _n(6.0, 47, 2.0, 0), _n(8.0, 50, 2.0, 1),
		_n(10.0, 47, 2.0, 0), _n(12.0, 43, 2.0, 1), _n(14.0, 43, 2.0, 0), _n(16.0, 47, 2.0, 1),
		_n(18.0, 42, 2.0, 0),
		_n(20.0, 47, 2.0, 0), _n(22.0, 54, 2.0, 2), _n(24.0, 47, 2.0, 0), _n(26.0, 52, 2.0, 2),
		_n(28.0, 50, 2.0, 1), _n(30.0, 43, 2.0, 0), _n(32.0, 42, 1.0, 0), _n(33.0, 49, 1.0, 2),
		_n(34.0, 47, 2.0, 1),
	]
	var flute := [
		# Rippling harp/woodwind swan feathers arpeggio counter-voice
		_n(2.0, 74, 1.0, 2), _n(3.0, 71, 1.0, 1), _n(4.0, 74, 1.0, 2), _n(5.0, 78, 1.0, 3),
		_n(6.0, 74, 1.0, 2), _n(7.0, 71, 1.0, 1), _n(8.0, 74, 2.0, 2),
		_n(10.0, 78, 1.0, 3), _n(11.0, 74, 1.0, 2), _n(12.0, 79, 1.0, 3), _n(13.0, 74, 1.0, 2),
		_n(14.0, 79, 1.0, 3), _n(15.0, 76, 1.0, 2), _n(16.0, 74, 1.0, 1), _n(17.0, 76, 1.0, 2),
		_n(18.0, 78, 2.0, 3),
		_n(20.0, 74, 1.0, 2), _n(21.0, 71, 1.0, 1), _n(22.0, 74, 1.0, 2), _n(23.0, 78, 1.0, 3),
		_n(24.0, 83, 1.5, 3), _n(25.5, 81, 0.5, 2), _n(26.0, 79, 1.0, 2), _n(27.0, 78, 1.0, 1),
		_n(28.0, 78, 1.0, 2), _n(29.0, 76, 1.0, 1), _n(30.0, 74, 2.0, 1),
		_n(32.0, 78, 1.0, 3), _n(33.0, 76, 1.0, 2), _n(34.0, 74, 2.0, 1),
	]
	var french_horn := [
		# Tragic noble Tchaikovsky brass harmonic pillars
		_n(2.0, 59, 2.0, 0), _n(4.0, 62, 2.0, 1), _n(6.0, 66, 2.0, 3), _n(8.0, 62, 2.0, 1),
		_n(10.0, 59, 2.0, 0), _n(12.0, 62, 2.0, 1), _n(14.0, 67, 2.0, 3), _n(16.0, 66, 2.0, 2),
		_n(18.0, 61, 2.0, 1),
		_n(20.0, 59, 2.0, 0), _n(22.0, 66, 2.0, 3), _n(24.0, 62, 2.0, 1), _n(26.0, 64, 2.0, 2),
		_n(28.0, 66, 2.0, 3), _n(30.0, 62, 2.0, 1), _n(32.0, 66, 1.0, 3), _n(33.0, 61, 1.0, 1),
		_n(34.0, 59, 2.0, 0),
	]
	return {"violin": violin, "cello": cello, "flute": flute, "french_horn": french_horn}

# 11. 茉莉花 (Chinese Traditional Jasmine Flower in C major pentatonic, total end beat = 36.0)
# Parts: flute, oboe, violin, cello
func _build_jasmine_flower() -> Dictionary:
	# C major pentatonic: C5=72, D5=74, E5=76, G5=79, A5=81, C6=84
	var flute := [
		# "好一朵美丽的茉莉花"
		_n(2.0, 76, 1.0, 1), _n(3.0, 76, 0.5, 1), _n(3.5, 79, 0.5, 2), _n(4.0, 81, 0.5, 3), _n(4.5, 84, 0.5, 3),
		_n(5.0, 84, 0.5, 3), _n(5.5, 81, 0.5, 2), _n(6.0, 79, 1.0, 2), _n(7.0, 79, 0.5, 2), _n(7.5, 81, 0.5, 3),
		_n(8.0, 79, 2.0, 2),
		# "好一朵美丽的茉莉花" (second phrase)
		_n(10.0, 76, 1.0, 1), _n(11.0, 76, 0.5, 1), _n(11.5, 79, 0.5, 2), _n(12.0, 81, 0.5, 3), _n(12.5, 84, 0.5, 3),
		_n(13.0, 84, 0.5, 3), _n(13.5, 81, 0.5, 2), _n(14.0, 79, 1.0, 2), _n(15.0, 79, 0.5, 2), _n(15.5, 81, 0.5, 3),
		_n(16.0, 79, 2.0, 2),
		# "芬芳美丽满枝桠"
		_n(18.0, 79, 1.0, 2), _n(19.0, 79, 1.0, 2), _n(20.0, 79, 1.0, 3), _n(21.0, 76, 0.5, 1), _n(21.5, 79, 0.5, 2),
		_n(22.0, 81, 1.0, 3), _n(23.0, 81, 1.0, 3), _n(24.0, 79, 2.0, 2),
		# "又香又白人人夸"
		_n(26.0, 76, 1.0, 1), _n(27.0, 74, 0.5, 0), _n(27.5, 76, 0.5, 1), _n(28.0, 79, 1.0, 2), _n(29.0, 76, 0.5, 1), _n(29.5, 74, 0.5, 0),
		_n(30.0, 72, 1.0, 0), _n(31.0, 74, 0.5, 1), _n(31.5, 76, 0.5, 2), _n(32.0, 74, 1.0, 1), _n(33.0, 76, 1.0, 2),
		_n(34.0, 72, 2.0, 0),
	]
	var oboe := [
		# Expressive reed pentatonic counter-melody
		_n(2.0, 72, 2.0, 0), _n(4.0, 76, 1.0, 1), _n(5.0, 79, 1.0, 2), _n(6.0, 74, 2.0, 1), _n(8.0, 76, 2.0, 2),
		_n(10.0, 72, 2.0, 0), _n(12.0, 76, 1.0, 1), _n(13.0, 79, 1.0, 3), _n(14.0, 76, 1.0, 2), _n(15.0, 74, 1.0, 1),
		_n(16.0, 72, 2.0, 0),
		_n(18.0, 74, 1.0, 1), _n(19.0, 76, 1.0, 2), _n(20.0, 74, 1.0, 1), _n(21.0, 72, 1.0, 0),
		_n(22.0, 76, 1.0, 2), _n(23.0, 79, 1.0, 3), _n(24.0, 74, 2.0, 1),
		_n(26.0, 72, 1.0, 0), _n(27.0, 69, 1.0, 0), _n(28.0, 74, 1.0, 1), _n(29.0, 72, 1.0, 1),
		_n(30.0, 69, 1.0, 0), _n(31.0, 72, 1.0, 1), _n(32.0, 67, 1.0, 0), _n(33.0, 74, 1.0, 2),
		_n(34.0, 72, 2.0, 1),
	]
	var violin := [
		# Silk-like pentatonic string swells
		_n(2.0, 67, 2.0, 0), _n(4.0, 72, 2.0, 2), _n(6.0, 71, 1.0, 1), _n(7.0, 74, 1.0, 2), _n(8.0, 74, 2.0, 2),
		_n(10.0, 67, 2.0, 0), _n(12.0, 72, 2.0, 2), _n(14.0, 72, 1.0, 1), _n(15.0, 74, 1.0, 2), _n(16.0, 76, 2.0, 3),
		_n(18.0, 72, 2.0, 1), _n(20.0, 74, 2.0, 2), _n(22.0, 72, 1.0, 1), _n(23.0, 76, 1.0, 3), _n(24.0, 74, 2.0, 2),
		_n(26.0, 72, 1.0, 1), _n(27.0, 69, 1.0, 0), _n(28.0, 72, 2.0, 2),
		_n(30.0, 69, 2.0, 0), _n(32.0, 71, 1.0, 1), _n(33.0, 74, 1.0, 2), _n(34.0, 76, 2.0, 3),
	]
	var cello := [
		# Warm flowing pentatonic cello bass anchors
		_n(2.0, 48, 2.0, 0), _n(4.0, 53, 2.0, 2), _n(6.0, 55, 2.0, 3), _n(8.0, 48, 2.0, 0),
		_n(10.0, 48, 2.0, 0), _n(12.0, 53, 2.0, 2), _n(14.0, 55, 2.0, 3), _n(16.0, 48, 2.0, 0),
		_n(18.0, 48, 2.0, 0), _n(20.0, 55, 2.0, 3), _n(22.0, 53, 2.0, 2), _n(24.0, 55, 2.0, 3),
		_n(26.0, 48, 2.0, 0), _n(28.0, 52, 2.0, 1), _n(30.0, 45, 2.0, 0), _n(32.0, 55, 2.0, 3),
		_n(34.0, 48, 2.0, 1),
	]
	return {"flute": flute, "oboe": oboe, "violin": violin, "cello": cello}

func get_score(level_id: String, inst: String) -> Array:
	var piece: Dictionary = piece_scores.get(level_id, {})
	return piece.get(inst, [])

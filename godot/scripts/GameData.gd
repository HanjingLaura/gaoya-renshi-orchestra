extends Node

# Persistent game state, 11-piece concert repertoire, synchronized multi-instrument scores,
# real local accounts, costumes, tasks, and live local-account friends (NO mocks!).

const SAVE_PATH := "user://penguin_orchestra_save.json"

# Eleven locked concert pieces (1-6 original + 7-11 from FINAL.md)
const LEVELS := [
	{
		"id": "twinkle",
		"index": 1,
		"name": "小星星",
		"composer": "莫扎特变奏主题",
		"bpm": 104.0,
		"instruments": ["flute", "clarinet"],
	},
	{
		"id": "ode_to_joy",
		"index": 2,
		"name": "欢乐颂",
		"composer": "贝多芬",
		"bpm": 112.0,
		"instruments": ["flute", "clarinet", "trombone"],
	},
	{
		"id": "jingle_bells",
		"index": 3,
		"name": "铃儿响叮当",
		"composer": "传统乐曲",
		"bpm": 120.0,
		"instruments": ["flute", "french_horn", "trombone"],
	},
	{
		"id": "radetzky",
		"index": 4,
		"name": "拉德茨基进行曲",
		"composer": "老约翰·施特劳斯",
		"bpm": 118.0,
		"instruments": ["flute", "clarinet", "trombone", "drum_kit"],
	},
	{
		"id": "spring",
		"index": 5,
		"name": "四季·春",
		"composer": "维瓦尔第",
		"bpm": 116.0,
		"instruments": ["flute", "oboe", "violin", "trombone"],
	},
	{
		"id": "new_world",
		"index": 6,
		"name": "自新大陆",
		"composer": "德沃夏克",
		"bpm": 102.0,
		"instruments": ["flute", "clarinet", "french_horn", "trombone", "drum_kit"],
	},
	{
		"id": "canon",
		"index": 7,
		"name": "卡农",
		"composer": "帕赫贝尔",
		"bpm": 92.0,
		"instruments": ["violin", "cello", "flute"],
	},
	{
		"id": "fur_elise",
		"index": 8,
		"name": "致爱丽丝",
		"composer": "贝多芬",
		"bpm": 106.0,
		"instruments": ["piano", "flute", "violin"],
	},
	{
		"id": "turkish_march",
		"index": 9,
		"name": "土耳其进行曲",
		"composer": "莫扎特",
		"bpm": 122.0,
		"instruments": ["piano", "flute", "clarinet", "snare_drum"],
	},
	{
		"id": "swan_lake",
		"index": 10,
		"name": "天鹅湖",
		"composer": "柴可夫斯基",
		"bpm": 96.0,
		"instruments": ["violin", "cello", "flute", "french_horn"],
	},
	{
		"id": "jasmine_flower",
		"index": 11,
		"name": "茉莉花",
		"composer": "中国传统民歌",
		"bpm": 94.0,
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

# 5 locked costumes: bow tie, scarf, monocle, baton, hat
const COSTUMES := [
	{"id": "bow_tie", "name": "红绒领结", "price": 30, "slot": "neck", "desc": "丝绒深红领结，登台更有仪式感"},
	{"id": "scarf", "name": "象牙围巾", "price": 40, "slot": "neck", "desc": "手工织就的象牙白演出围巾"},
	{"id": "monocle", "name": "金边单片镜", "price": 50, "slot": "eye", "desc": "维也纳复古黄铜链单片眼镜"},
	{"id": "baton", "name": "黑檀指挥棒", "price": 60, "slot": "hand", "desc": "镀金握柄乐团首席指挥棒"},
	{"id": "hat", "name": "高筒丝绒帽", "price": 80, "slot": "head", "desc": "典雅黑缎高筒音乐会礼帽"},
]

const TASK_DEFS := [
	{
		"id": "task_first_play",
		"title": "登台完成任意一首声部演出",
		"reward": 30,
		"target": 1,
		"metric": "plays_passed",
	},
	{
		"id": "task_unlock_part",
		"title": "在节目中解锁一个新的乐器声部",
		"reward": 35,
		"target": 2,
		"metric": "unlocked_parts",
	},
	{
		"id": "task_complete_piece",
		"title": "令一整首曲目的全部声部齐鸣",
		"reward": 50,
		"target": 1,
		"metric": "pieces_completed",
	},
	{
		"id": "task_dress_up",
		"title": "前往行头间为企鹅换上一件配饰",
		"reward": 30,
		"target": 1,
		"metric": "costumes_equipped_count",
	},
	{
		"id": "task_three_star",
		"title": "以三星评价完成任意一场演出",
		"reward": 60,
		"target": 1,
		"metric": "three_star_clears",
	},
	{
		"id": "task_three_pieces",
		"title": "在十一首曲目中完奏三首完整合奏",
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

func _make_default_profile(nickname: String, password: String, avatar: String) -> Dictionary:
	return {
		"nickname": nickname,
		"password": password,
		"avatar": avatar,
		"coins": 80,
		"owned_costumes": [],
		"equipped_costumes": [],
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
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				var raw_acc = parsed.get("accounts", {})
				if typeof(raw_acc) == TYPE_DICTIONARY:
					accounts = raw_acc
				current_user = str(parsed.get("last_user", ""))
	# Sanitize friend lists: keep ONLY nicknames that correspond to real local accounts!
	for nick in accounts.keys():
		var prof: Dictionary = accounts[nick]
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
	var payload := {
		"accounts": accounts,
		"last_user": current_user,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))

func has_any_account() -> bool:
	return not accounts.is_empty()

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
	if pwd.length() < 2:
		return {"ok": false, "error": "密码至少需要两位字符"}
	if accounts.has(nick):
		return {"ok": false, "error": "这位乐手已经登记过了，请直接登录"}
	var valid_av := avatar if (avatar in AVATAR_CHOICES) else "flute"
	accounts[nick] = _make_default_profile(nick, pwd, valid_av)
	current_user = nick
	save_data()
	return {"ok": true}

func login_account(nickname: String, password: String) -> Dictionary:
	var nick := nickname.strip_edges()
	var pwd := password.strip_edges()
	if nick.is_empty():
		return {"ok": false, "error": "请输入乐手昵称"}
	if not accounts.has(nick):
		return {"ok": false, "error": "未找到该乐手，请先注册登记"}
	if str(accounts[nick].get("password", "")) != pwd:
		return {"ok": false, "error": "密码不匹配，请再核对一次"}
	current_user = nick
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

	prof["coins"] = int(prof.get("coins", 0)) + coins_earned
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
		bs[key] = maxi(int(bs.get(key, 0)), score)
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

func buy_or_toggle_costume(costume_id: String) -> Dictionary:
	var prof := get_profile()
	var owned: Array = prof.get("owned_costumes", [])
	var equipped: Array = prof.get("equipped_costumes", [])
	var item := {}
	for c in COSTUMES:
		if c["id"] == costume_id:
			item = c
			break
	if item.is_empty():
		return {"ok": false, "msg": "未找到该配饰"}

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
			equipped.erase(costume_id)
			prof["equipped_costumes"] = equipped
			if is_logged_in():
				save_data()
			return {"ok": true, "action": "unequipped", "msg": "已卸下「%s」" % item["name"]}
		else:
			_equip_slot(equipped, item)
			prof["equipped_costumes"] = equipped
			var stats: Dictionary = prof.get("stats", {})
			stats["costumes_equipped_count"] = int(stats.get("costumes_equipped_count", 0)) + 1
			prof["stats"] = stats
			if is_logged_in():
				save_data()
			return {"ok": true, "action": "equipped", "msg": "已穿戴「%s」" % item["name"]}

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
		"finished": fin,
		"stars": total_stars,
		"cleared_parts": cleared_parts,
	}

func add_friend_by_nickname(nick_raw: String) -> Dictionary:
	var nick := nick_raw.strip_edges()
	if nick.is_empty():
		return {"ok": false, "msg": "请输入本地已注册乐手的昵称"}
	var prof := get_profile()
	if nick == str(prof.get("nickname", "")):
		return {"ok": false, "msg": "这是您自己的演出名片"}
	if not accounts.has(nick):
		return {"ok": false, "msg": "未在本地名录中找到「%s」，请先由该乐手注册账号" % nick}
	var friends: Array = prof.get("friends", [])
	if nick in friends:
		return {"ok": false, "msg": "「%s」已经在休息室照片墙上了" % nick}
	friends.append(nick)
	prof["friends"] = friends
	if is_logged_in():
		save_data()
	return {
		"ok": true,
		"msg": "已将「%s」的照片挂上休息室墙面" % nick,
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

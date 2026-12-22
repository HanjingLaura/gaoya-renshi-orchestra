extends Node

# Persistent game state, 16-piece concert repertoire, synchronized multi-instrument scores,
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
	{
		"id": "clouds",
		"index": 12,
		"name": "彩云追月",
		"composer": "任光",
		"bpm": 96.0,
		"difficulty": 1,
		"difficulty_label": "入门",
		"theme_primary": Color("#9ce5ca"),
		"theme_bg": Color("#10293a"),
		"instruments": ["guzheng", "flute", "erhu"],
	},
	{
		"id": "danube",
		"index": 13,
		"name": "蓝色多瑙河",
		"composer": "小约翰·施特劳斯",
		"bpm": 114.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color("#ffda87"),
		"theme_bg": Color("#112e62"),
		"instruments": ["violin", "flute", "trumpet", "marimba"],
	},
	{
		"id": "carmen",
		"index": 14,
		"name": "卡门序曲",
		"composer": "比才",
		"bpm": 124.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color("#ffcb67"),
		"theme_bg": Color("#501525"),
		"instruments": ["trumpet", "violin", "saxophone", "drum_kit"],
	},
	{
		"id": "ambush",
		"index": 15,
		"name": "十面埋伏",
		"composer": "古曲 · 琵琶名篇",
		"bpm": 128.0,
		"difficulty": 3,
		"difficulty_label": "大师",
		"theme_primary": Color("#f4af50"),
		"theme_bg": Color("#351918"),
		"instruments": ["pipa", "guzheng", "erhu", "snare_drum"],
	},
	{
		"id": "bumblebee",
		"index": 16,
		"name": "野蜂飞舞",
		"composer": "里姆斯基-科萨科夫",
		"bpm": 136.0,
		"difficulty": 3,
		"difficulty_label": "大师",
		"theme_primary": Color("#ffce48"),
		"theme_bg": Color("#38240b"),
		"instruments": ["violin", "flute", "saxophone", "marimba", "piano"],
	},
	{
		"id": "fate",
		"index": 17,
		"name": "命运交响曲",
		"composer": "贝多芬 · 第五交响曲",
		"bpm": 112.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color("#ffbf5e"),
		"theme_bg": Color("#1d1530"),
		"instruments": ["violin", "cello", "french_horn", "trombone"],
	},
	{
		"id": "cancan",
		"index": 18,
		"name": "康康舞曲",
		"composer": "奥芬巴赫",
		"bpm": 134.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color("#ff7e9d"),
		"theme_bg": Color("#361224"),
		"instruments": ["flute", "trumpet", "violin", "drum_kit"],
	},
	{
		"id": "butterfly",
		"index": 19,
		"name": "梁祝",
		"composer": "何占豪 / 陈钢 · 国风协奏",
		"bpm": 88.0,
		"difficulty": 2,
		"difficulty_label": "进阶",
		"theme_primary": Color("#7be8d0"),
		"theme_bg": Color("#0f2735"),
		"instruments": ["violin", "erhu", "guzheng", "flute"],
	},
	{
		"id": "hungarian",
		"index": 20,
		"name": "匈牙利舞曲第五号",
		"composer": "勃拉姆斯",
		"bpm": 126.0,
		"difficulty": 3,
		"difficulty_label": "大师",
		"theme_primary": Color("#ff9c4d"),
		"theme_bg": Color("#331412"),
		"instruments": ["violin", "clarinet", "piano", "cello", "snare_drum"],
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
	"guzheng": "古筝",
	"erhu": "二胡",
	"pipa": "琵琶",
	"saxophone": "萨克斯",
	"trumpet": "小号",
	"marimba": "马林巴",
}

const AVATAR_CHOICES := [
	"flute", "clarinet", "trombone", "french_horn", "drum_kit",
	"oboe", "violin", "cello", "piano", "snare_drum",
	"guzheng", "erhu", "pipa", "saxophone", "trumpet", "marimba",
]

# Stage customization: 4 zero-clipping procedural Hit FX styles, 4 concert themes, and 4 stage auras.
const CONDUCTOR_SKINS := [
	{"id": "skin_classic", "name": "经典黑领带", "price": 0, "desc": "原味高雅人士企鹅：黑礼帽、方墨镜、纤细黑领带"},
	{"id": "skin_maestro_cape", "name": "星空指挥披风", "price": 60, "desc": "深蓝鎏金指挥披风与酒红衬里，挥棒统领全团"},
	{"id": "skin_vienna_tux", "name": "维也纳燕尾服", "price": 85, "desc": "经典黑金燕尾礼服配绯红领结与胸花"},
	{"id": "skin_guofeng", "name": "青瓷鎏金长衫", "price": 110, "desc": "江南青瓷云纹对襟长衫配玉佩，演绎国风雅韵"},
	{"id": "skin_royal_gold", "name": "皇家鎏金礼装", "price": 140, "desc": "象牙白金线礼服配金色肩章绶带，殿堂荣耀"},
	{"id": "skin_midnight_jazz", "name": "午夜星爵西装", "price": 170, "desc": "午夜紫星辉亮片西装配冰蓝领带，霓虹焦点"},
]

const BACK_ORNAMENTS := [
	{"id": "back_none", "name": "素净无饰", "price": 0, "desc": "保留纯粹经典的剪影轮廓"},
	{"id": "back_crest", "name": "金桂乐章纹章", "price": 50, "desc": "金桂花环与五线徽记在身后绽放，零遮挡"},
	{"id": "back_wings", "name": "星辉交响羽翼", "price": 90, "desc": "对称展翼的星辉光羽，随演奏节拍律动"},
	{"id": "back_ink_fan", "name": "水墨丹青扇轮", "price": 110, "desc": "东方折叠金扇与淡青水墨晕染"},
	{"id": "back_astrolabe", "name": "巴洛克星盘", "price": 140, "desc": "精密旋转的鎏金黄道星盘光轮"},
]

const STAGE_PODIUMS := [
	{"id": "podium_star", "name": "星空鎏金台", "price": 0, "desc": "经典午夜蓝金边交响独奏台座"},
	{"id": "podium_vienna", "name": "维也纳大理石台", "price": 65, "desc": "象牙大理石纹与绯红丝绒地毯台座"},
	{"id": "podium_celadon", "name": "青瓷莲纹玉台", "price": 95, "desc": "温润青瓷玉盘与鎏金莲瓣底座"},
	{"id": "podium_prism", "name": "星轨棱镜台", "price": 125, "desc": "赛博极光霓虹声浪环绕台座"},
]

const HIT_FX := [
	{"id": "fx_prism", "name": "星辉棱镜", "price": 0, "color": Color(0.38, 0.87, 1.0), "secondary": Color(1.0, 0.44, 0.75), "desc": "冰蓝与玫粉水晶光柱、双层星芒与棱镜碎片爆闪"},
	{"id": "fx_gold_notes", "name": "金色乐章", "price": 50, "color": Color(1.0, 0.84, 0.44), "secondary": Color(1.0, 0.96, 0.82), "desc": "击打迸发鎏金音符粒子、暖金五线波纹与香槟光柱"},
	{"id": "fx_petal", "name": "绯红花雨", "price": 75, "color": Color(1.0, 0.42, 0.56), "secondary": Color(1.0, 0.78, 0.48), "desc": "歌剧院绯红玫瑰花瓣、暖金星火与红金双环冲击波"},
	{"id": "fx_celestial", "name": "银河星爆", "price": 100, "color": Color(0.54, 0.80, 1.0), "secondary": Color(0.76, 0.56, 1.0), "desc": "璀璨星轨双环、极光彗星拖尾与钻石四角星爆"},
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
	{"id": "aura_baroque", "name": "殿堂金芒", "price": 100, "color": Color(1.0, 0.84, 0.44), "desc": "巴洛克放射金轮与暖金光尘加冕独奏舞台"},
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
		"title": "更换一次舞台定制",
		"reward": 30,
		"target": 1,
		"metric": "customizations_equipped_count",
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
	{
		"id": "task_master_clear",
		"title": "完成一次大师挑战通关",
		"reward": 80,
		"target": 1,
		"metric": "master_clears",
	},
	{
		"id": "task_full_combo",
		"title": "达成一次全连（FULL COMBO）",
		"reward": 80,
		"target": 1,
		"metric": "full_combo_clears",
	},
	{
		"id": "task_accent_20",
		"title": "累计命中 20 个黄金华彩重音",
		"reward": 70,
		"target": 20,
		"metric": "accent_hits_total",
	},
	{
		"id": "task_collector",
		"title": "收藏 6 件装扮或舞台定制",
		"reward": 90,
		"target": 6,
		"metric": "owned_custom_items",
	},
	{
		"id": "task_six_pieces",
		"title": "通关六首曲子的全部声部",
		"reward": 120,
		"target": 6,
		"metric": "pieces_completed",
	},
	{
		"id": "task_all_perfect",
		"title": "达成一次全完美（ALL PERFECT）",
		"reward": 150,
		"target": 1,
		"metric": "all_perfect_clears",
	},
]

const SHARE_PREFIX := "GAOYA3:"

const CONCERT_TOURS := [
	{
		"id": "tour_vienna",
		"name": "维也纳经典序曲巡演",
		"subtitle": "从童谣启程，直抵命运穹顶",
		"difficulty": 1,
		"difficulty_label": "入门",
		"reward": 120,
		"badge": "金厅序曲徽章",
		"accent": Color("#ffda87"),
		"pieces": ["twinkle", "ode_to_joy", "fate"],
	},
	{
		"id": "tour_guofeng",
		"name": "东方国风雅韵巡演",
		"subtitle": "水墨月夜，筝箫二胡共鸣",
		"difficulty": 2,
		"difficulty_label": "进阶",
		"reward": 180,
		"badge": "青花国韵徽章",
		"accent": Color("#7be8d0"),
		"pieces": ["clouds", "jasmine_flower", "butterfly"],
	},
	{
		"id": "tour_virtuoso",
		"name": "殿堂大师炫技巡演",
		"subtitle": "三首疾风名篇，加冕首席荣誉",
		"difficulty": 3,
		"difficulty_label": "大师",
		"reward": 260,
		"badge": "黄金首席徽章",
		"accent": Color("#ff9c4d"),
		"pieces": ["turkish_march", "ambush", "hungarian"],
	},
]

var accounts: Dictionary = {}
var current_user: String = ""

# Runtime navigation context
var selected_play_mode: String = "normal"
var mod_mirror: bool = false
var mod_hidden: bool = false
var stage_jukebox: bool = false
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
		"owned_hit_fx": ["fx_prism"],
		"equipped_hit_fx": "fx_prism",
		"owned_themes": ["theme_classic"],
		"equipped_theme": "theme_classic",
		"owned_auras": ["aura_none"],
		"equipped_aura": "aura_none",
		"owned_skins": ["skin_classic"],
		"equipped_skin": "skin_classic",
		"owned_backs": ["back_none"],
		"equipped_back": "back_none",
		"owned_podiums": ["podium_star"],
		"equipped_podium": "podium_star",
		"settings": DEFAULT_SETTINGS.duplicate(),
		"unlocked_parts": {
			"twinkle": ["flute"],
		},
		"part_stars": {}, # "level_id:instrument" -> int (1..3)
		"part_best_score": {},
		"part_best_accuracy": {},
		"part_master_cleared": {},
		"claimed_tasks": [],
		"stats": {
			"plays_passed": 0,
			"customizations_equipped_count": 0,
			"three_star_clears": 0,
			"full_combo_clears": 0,
			"all_perfect_clears": 0,
			"accent_hits_total": 0,
			"duet_clears": 0,
		},
		"tour_records": {},
		"remote_friends": [],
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
		# Cleanly drop obsolete character dress-up keys while keeping progress, coins, themes, auras & friends.
		prof.erase("owned_costumes")
		prof.erase("equipped_costumes")
		_normalize_item(prof, "skin", CONDUCTOR_SKINS)
		_normalize_item(prof, "back", BACK_ORNAMENTS)
		_normalize_item(prof, "podium", STAGE_PODIUMS)
		var valid_fx := {}
		for fx in HIT_FX:
			valid_fx[str(fx["id"])] = true
		var owned_fx: Array = ["fx_prism"]
		for raw_fid in prof.get("owned_hit_fx", []):
			var fid := str(raw_fid)
			if valid_fx.has(fid) and not (fid in owned_fx):
				owned_fx.append(fid)
		prof["owned_hit_fx"] = owned_fx
		if not (str(prof.get("equipped_hit_fx", "fx_prism")) in owned_fx):
			prof["equipped_hit_fx"] = "fx_prism"
		var valid_themes := {}
		for th in THEMES:
			valid_themes[str(th["id"])] = true
		var clean_themes: Array = ["theme_classic"]
		for raw_tid in prof.get("owned_themes", []):
			var tid := str(raw_tid)
			if valid_themes.has(tid) and not (tid in clean_themes):
				clean_themes.append(tid)
		prof["owned_themes"] = clean_themes
		if not (str(prof.get("equipped_theme", "theme_classic")) in clean_themes):
			prof["equipped_theme"] = "theme_classic"
		var valid_auras := {}
		for au in AURAS:
			valid_auras[str(au["id"])] = true
		var clean_auras: Array = ["aura_none"]
		for raw_aid in prof.get("owned_auras", []):
			var aid := str(raw_aid)
			if valid_auras.has(aid) and not (aid in clean_auras):
				clean_auras.append(aid)
		prof["owned_auras"] = clean_auras
		if not (str(prof.get("equipped_aura", "aura_none")) in clean_auras):
			prof["equipped_aura"] = "aura_none"
		var stats_dict: Dictionary = prof.get("stats", {})
		var migrated_custom := maxi(
			int(stats_dict.get("customizations_equipped_count", 0)),
			int(stats_dict.get("costumes_equipped_count", 0))
		)
		stats_dict["customizations_equipped_count"] = migrated_custom
		stats_dict.erase("costumes_equipped_count")
		for sk in ["full_combo_clears", "all_perfect_clears", "accent_hits_total", "duet_clears"]:
			stats_dict[sk] = int(stats_dict.get(sk, 0))
		prof["stats"] = stats_dict
		if typeof(prof.get("tour_records", {})) != TYPE_DICTIONARY:
			prof["tour_records"] = {}
		var clean_remote: Array = []
		var raw_remote = prof.get("remote_friends", [])
		if typeof(raw_remote) == TYPE_ARRAY:
			for entry in raw_remote:
				if entry is Dictionary:
					var sanitized := _sanitize_remote_card(entry)
					if not sanitized.is_empty():
						clean_remote.append(sanitized)
		prof["remote_friends"] = clean_remote
		if typeof(prof.get("part_best_accuracy", {})) != TYPE_DICTIONARY:
			prof["part_best_accuracy"] = {}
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
	mod_mirror = false
	mod_hidden = false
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
	if idx == 0 or idx == 11 or idx == 16:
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

func is_part_master_cleared(level_id: String, inst: String) -> bool:
	var prof := get_profile()
	var mc: Dictionary = prof.get("part_master_cleared", {})
	return bool(mc.get("%s:%s" % [level_id, inst], false))

func get_part_best_accuracy(level_id: String, inst: String) -> int:
	var prof := get_profile()
	var ba: Dictionary = prof.get("part_best_accuracy", {})
	return int(ba.get("%s:%s" % [level_id, inst], 0))

func _count_owned_customs_for_profile(prof: Dictionary) -> int:
	var total := 0
	for key in ["owned_skins", "owned_backs", "owned_podiums", "owned_hit_fx", "owned_themes", "owned_auras"]:
		var arr = prof.get(key, [])
		if typeof(arr) == TYPE_ARRAY:
			total += maxi(0, (arr as Array).size() - 1)
	return total

func count_owned_custom_items() -> int:
	return _count_owned_customs_for_profile(get_profile())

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

func get_hit_fx_by_id(fid: String) -> Dictionary:
	for fx in HIT_FX:
		if fx["id"] == fid:
			return fx
	return HIT_FX[0]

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

func get_equipped_hit_fx() -> Dictionary:
	var prof := get_profile()
	return get_hit_fx_by_id(str(prof.get("equipped_hit_fx", "fx_prism")))

func get_equipped_theme() -> Dictionary:
	var prof := get_profile()
	return get_theme_by_id(str(prof.get("equipped_theme", "theme_classic")))

func get_equipped_aura() -> Dictionary:
	var prof := get_profile()
	return get_aura_by_id(str(prof.get("equipped_aura", "aura_none")))

func _catalog_item(catalog: Array, id: String) -> Dictionary:
	for item in catalog:
		if item["id"] == id:
			return item
	return catalog[0]

func _normalize_item(prof: Dictionary, key: String, catalog: Array) -> void:
	var owned_key := "owned_" + key + "s"
	var equipped_key := "equipped_" + key
	var owned := [catalog[0]["id"]]
	for item in catalog:
		if item["id"] in prof[owned_key] and not item["id"] in owned:
			owned.append(item["id"])
	prof[owned_key] = owned
	if not prof[equipped_key] in owned:
		prof[equipped_key] = owned[0]

func _buy_or_equip_item(key: String, catalog: Array, id: String) -> Dictionary:
	var item := _catalog_item(catalog, id)
	if item["id"] != id or not is_logged_in():
		return {"ok": false, "msg": "无法装备该物品"}
	var prof := get_profile()
	var owned: Array = prof["owned_" + key + "s"]
	if not id in owned:
		var price := int(item["price"])
		var coins := int(prof["coins"])
		if coins < price:
			return {"ok": false, "msg": "游戏币不足，还差 %d 枚" % (price - coins)}
		prof["coins"] = coins - price
		owned.append(id)
	prof["equipped_" + key] = id
	var stats: Dictionary = prof["stats"]
	stats["customizations_equipped_count"] = int(stats.get("customizations_equipped_count", 0)) + 1
	save_data()
	return {"ok": true, "msg": "已装备「%s」" % item["name"]}

func get_equipped_skin() -> Dictionary:
	return _catalog_item(CONDUCTOR_SKINS, get_profile()["equipped_skin"])

func buy_or_equip_skin(skin_id: String) -> Dictionary:
	return _buy_or_equip_item("skin", CONDUCTOR_SKINS, skin_id)

func get_equipped_back() -> Dictionary:
	return _catalog_item(BACK_ORNAMENTS, get_profile()["equipped_back"])

func buy_or_equip_back(back_id: String) -> Dictionary:
	return _buy_or_equip_item("back", BACK_ORNAMENTS, back_id)

func get_equipped_podium() -> Dictionary:
	return _catalog_item(STAGE_PODIUMS, get_profile()["equipped_podium"])

func buy_or_equip_podium(podium_id: String) -> Dictionary:
	return _buy_or_equip_item("podium", STAGE_PODIUMS, podium_id)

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

func buy_or_equip_hit_fx(fid: String) -> Dictionary:
	var prof := get_profile()
	var owned: Array = prof.get("owned_hit_fx", ["fx_prism"])
	var fx := get_hit_fx_by_id(fid)
	if fx["id"] != fid:
		return {"ok": false, "msg": "未找到该打击特效"}
	if not (fid in owned):
		var price := int(fx["price"])
		var coins := int(prof.get("coins", 0))
		if coins < price:
			return {"ok": false, "msg": "游戏币不足，还差 %d 枚" % (price - coins)}
		prof["coins"] = coins - price
		owned.append(fid)
		prof["owned_hit_fx"] = owned
	prof["equipped_hit_fx"] = fid
	if fid != "fx_prism":
		var stats: Dictionary = prof.get("stats", {})
		stats["customizations_equipped_count"] = maxi(1, int(stats.get("customizations_equipped_count", 0)))
		prof["stats"] = stats
	if is_logged_in():
		save_data()
	return {"ok": true, "msg": "已启用打击特效「%s」" % fx["name"]}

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
		stats["customizations_equipped_count"] = maxi(1, int(stats.get("customizations_equipped_count", 0)))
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
		stats["customizations_equipped_count"] = maxi(1, int(stats.get("customizations_equipped_count", 0)))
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

func record_play_result(level_idx: int, inst: String, score: int, accuracy: float, max_combo: int, counts: Dictionary, play_mode := "normal", extras := {}) -> Dictionary:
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
	if play_mode == "practice":
		coins_earned = 10
	elif play_mode == "master":
		coins_earned = roundi(coins_earned * 1.5)
		if passed:
			if get_part_stars(lid, inst) == 0:
				coins_earned += 20
			prof["part_master_cleared"]["%s:%s" % [lid, inst]] = true
	var was_completed := is_piece_completed(lid)
	var newly_unlocked_part := ""
	var newly_unlocked_level := ""
	var is_new_best := false

	prof["coins"] = int(prof.get("coins", 0)) + coins_earned
	prof["last_level"] = level_idx
	prof["last_instrument"] = inst
	var stats: Dictionary = prof.get("stats", {})

	if play_mode != "practice":
		var acc_hits := int(extras.get("accent_hits", 0))
		if acc_hits > 0:
			stats["accent_hits_total"] = int(stats.get("accent_hits_total", 0)) + acc_hits

	if passed and play_mode != "practice":
		stats["plays_passed"] = int(stats.get("plays_passed", 0)) + 1
		if stars == 3:
			stats["three_star_clears"] = int(stats.get("three_star_clears", 0)) + 1
		if bool(extras.get("full_combo", false)):
			stats["full_combo_clears"] = int(stats.get("full_combo_clears", 0)) + 1
		if bool(extras.get("all_perfect", false)):
			stats["all_perfect_clears"] = int(stats.get("all_perfect_clears", 0)) + 1
		var key := "%s:%s" % [lid, inst]
		var ps: Dictionary = prof.get("part_stars", {})
		ps[key] = maxi(int(ps.get(key, 0)), stars)
		prof["part_stars"] = ps

		var bs: Dictionary = prof.get("part_best_score", {})
		var prev_best := int(bs.get(key, 0))
		is_new_best = score > prev_best
		bs[key] = maxi(prev_best, score)
		prof["part_best_score"] = bs

		var ba: Dictionary = prof.get("part_best_accuracy", {})
		ba[key] = maxi(int(ba.get(key, 0)), roundi(accuracy))
		prof["part_best_accuracy"] = ba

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
		if level_idx != 10 and level_idx != 15 and level_idx + 1 < LEVELS.size():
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
		"play_mode": play_mode,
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
		"customizations_equipped_count", "costumes_equipped_count":
			return maxi(int(stats.get("customizations_equipped_count", 0)), int(stats.get("costumes_equipped_count", 0)))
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
		"master_clears":
			var mc: Dictionary = prof.get("part_master_cleared", {})
			return mc.size()
		"full_combo_clears":
			return int(stats.get("full_combo_clears", 0))
		"all_perfect_clears":
			return int(stats.get("all_perfect_clears", 0))
		"accent_hits_total":
			return int(stats.get("accent_hits_total", 0))
		"owned_custom_items":
			return count_owned_custom_items()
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

# Live friend card resolution from REAL registered local accounts ONLY (NO fake guests!).
func get_friend_cards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen := {}
	var prof := get_profile()
	var friend_nicks: Array = prof.get("friends", [])
	for entry in friend_nicks:
		var nick := str(entry)
		if not accounts.has(nick):
			continue
		var card := _build_account_card(accounts[nick])
		card["imported"] = false
		result.append(card)
		seen[nick] = true
	var remotes: Array = prof.get("remote_friends", [])
	for entry in remotes:
		if not (entry is Dictionary):
			continue
		var card := _format_remote_card(entry)
		var rnick := str(card.get("nickname", ""))
		if rnick.is_empty() or seen.has(rnick):
			continue
		result.append(card)
		seen[rnick] = true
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
	var stats: Dictionary = acc.get("stats", {})
	var skin_id := str(acc.get("equipped_skin", "skin_classic"))
	var back_id := str(acc.get("equipped_back", "back_none"))
	var podium_id := str(acc.get("equipped_podium", "podium_star"))
	var hit_fx_id := str(acc.get("equipped_hit_fx", "fx_prism"))
	var theme_id := str(acc.get("equipped_theme", "theme_classic"))
	var aura_id := str(acc.get("equipped_aura", "aura_none"))
	return {
		"nickname": str(acc.get("nickname", "")),
		"avatar": str(acc.get("avatar", "flute")),
		"theme": theme_id,
		"hit_fx": hit_fx_id,
		"aura": aura_id,
		"skin": skin_id,
		"back": back_id,
		"podium": podium_id,
		"skin_name": str(_catalog_item(CONDUCTOR_SKINS, skin_id).get("name", "")),
		"back_name": str(_catalog_item(BACK_ORNAMENTS, back_id).get("name", "")),
		"podium_name": str(_catalog_item(STAGE_PODIUMS, podium_id).get("name", "")),
		"hit_fx_name": str(get_hit_fx_by_id(hit_fx_id).get("name", "")),
		"theme_name": str(get_theme_by_id(theme_id).get("name", "")),
		"aura_name": str(get_aura_by_id(aura_id).get("name", "")),
		"finished": fin,
		"stars": total_stars,
		"cleared_parts": cleared_parts,
		"master_clears": (acc.get("part_master_cleared", {}) as Dictionary).size(),
		"fc_clears": int(stats.get("full_combo_clears", 0)),
		"ap_clears": int(stats.get("all_perfect_clears", 0)),
		"owned_customs": _count_owned_customs_for_profile(acc),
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
	var remotes: Array = prof.get("remote_friends", [])
	for i in range(remotes.size() - 1, -1, -1):
		if remotes[i] is Dictionary and str(remotes[i].get("nickname", "")) == nick:
			remotes.remove_at(i)
			prof["remote_friends"] = remotes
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

func get_tour_by_id(tour_id: String) -> Dictionary:
	for t in CONCERT_TOURS:
		if str(t["id"]) == tour_id:
			return t
	return CONCERT_TOURS[0]

func get_tour_record(tour_id: String) -> Dictionary:
	var prof := get_profile()
	var recs: Dictionary = prof.get("tour_records", {})
	var raw = recs.get(tour_id, {})
	if raw is Dictionary:
		return raw
	return {}

func record_tour_result(tour_id: String, total_score: int, avg_acc: float, max_combo: int, passed: bool) -> Dictionary:
	var tour := get_tour_by_id(tour_id)
	var prof := get_profile()
	var recs: Dictionary = prof.get("tour_records", {})
	var prev: Dictionary = recs.get(tour_id, {}) if recs.get(tour_id, {}) is Dictionary else {}
	var first_clear: bool = passed and not bool(prev.get("cleared", false))
	var stars := 3 if avg_acc >= 90.0 else (2 if avg_acc >= 75.0 else (1 if passed else 0))
	var coins_earned := 0
	if first_clear:
		coins_earned = int(tour["reward"])
	elif passed:
		coins_earned = maxi(40, int(tour["reward"]) / 3)
	else:
		coins_earned = 15
	prof["coins"] = int(prof.get("coins", 0)) + coins_earned
	recs[tour_id] = {
		"cleared": bool(prev.get("cleared", false)) or passed,
		"best_score": maxi(int(prev.get("best_score", 0)), total_score),
		"best_acc": maxi(int(prev.get("best_acc", 0)), roundi(avg_acc)),
		"best_combo": maxi(int(prev.get("best_combo", 0)), max_combo),
		"stars": maxi(int(prev.get("stars", 0)), stars),
	}
	prof["tour_records"] = recs
	if is_logged_in():
		save_data()
	return {
		"tour_id": tour_id,
		"tour_name": str(tour["name"]),
		"badge": str(tour["badge"]),
		"passed": passed,
		"first_clear": first_clear,
		"stars": stars,
		"total_score": total_score,
		"avg_acc": roundi(avg_acc),
		"max_combo": max_combo,
		"coins_earned": coins_earned,
	}

func record_duet_result(level_idx: int, p1_inst: String, p2_inst: String, team_score: int, team_acc: float, team_max_combo: int, p1_stats: Dictionary, p2_stats: Dictionary) -> Dictionary:
	var lvl := get_level(level_idx)
	var lid: String = str(lvl["id"])
	var stars := 3 if team_acc >= 90.0 else (2 if team_acc >= 75.0 else (1 if team_acc >= 60.0 else 0))
	var passed := stars >= 1
	var coins_earned := (30 + stars * 20) if passed else 10
	var prof := get_profile()
	prof["coins"] = int(prof.get("coins", 0)) + coins_earned
	var stats: Dictionary = prof.get("stats", {})
	if passed:
		stats["duet_clears"] = int(stats.get("duet_clears", 0)) + 1
		var ps: Dictionary = prof.get("part_stars", {})
		var up: Dictionary = prof.get("unlocked_parts", {})
		var bs: Dictionary = prof.get("part_best_score", {})
		var ba: Dictionary = prof.get("part_best_accuracy", {})
		var unlocked_arr: Array = up.get(lid, [lvl["instruments"][0]])
		for entry in [[p1_inst, p1_stats], [p2_inst, p2_stats]]:
			var inst_id: String = str(entry[0])
			var pstat: Dictionary = entry[1]
			var key := "%s:%s" % [lid, inst_id]
			ps[key] = maxi(int(ps.get(key, 0)), stars)
			bs[key] = maxi(int(bs.get(key, 0)), int(pstat.get("score", 0)))
			ba[key] = maxi(int(ba.get(key, 0)), roundi(float(pstat.get("accuracy", 0.0))))
			if not (inst_id in unlocked_arr):
				unlocked_arr.append(inst_id)
		up[lid] = unlocked_arr
		prof["unlocked_parts"] = up
		prof["part_stars"] = ps
		prof["part_best_score"] = bs
		prof["part_best_accuracy"] = ba
		if level_idx != 10 and level_idx != 15 and level_idx + 1 < LEVELS.size():
			var next_lvl: Dictionary = LEVELS[level_idx + 1]
			var next_lid := str(next_lvl["id"])
			if not up.has(next_lid) or (up[next_lid] as Array).is_empty():
				up[next_lid] = [next_lvl["instruments"][0]]
	prof["stats"] = stats
	if is_logged_in():
		save_data()
	return {
		"level_idx": level_idx,
		"level_id": lid,
		"level_name": str(lvl["name"]),
		"p1_inst": p1_inst,
		"p2_inst": p2_inst,
		"team_score": team_score,
		"team_acc": roundi(team_acc),
		"team_max_combo": team_max_combo,
		"stars": stars,
		"passed": passed,
		"coins_earned": coins_earned,
	}

static func _clean_share_text(raw: String, max_len: int) -> String:
	var out := ""
	for i in raw.length():
		var ch := raw.substr(i, 1)
		var code := ch.unicode_at(0)
		if code >= 32 and code != 127:
			out += ch
	out = out.strip_edges()
	return out.left(max_len)

static func _b64url_encode(raw_bytes: PackedByteArray) -> String:
	var s := Marshalls.raw_to_base64(raw_bytes)
	s = s.replace("+", "-").replace("/", "_")
	while s.ends_with("="):
		s = s.left(s.length() - 1)
	return s

static func _b64url_decode(encoded: String) -> PackedByteArray:
	var s := encoded.strip_edges().replace("-", "+").replace("_", "/")
	var rem := s.length() % 4
	if rem == 1:
		return PackedByteArray()
	if rem > 0:
		s += "=".repeat(4 - rem)
	return Marshalls.base64_to_raw(s)

static func encode_rle_hit_mask(mask: String) -> String:
	if mask.is_empty():
		return ""
	var out := ""
	var prev := mask[0]
	var run := 1
	for i in range(1, mask.length()):
		var ch := mask[i]
		if ch == prev:
			run += 1
		else:
			out += "%d%s" % [run, prev]
			prev = ch
			run = 1
	out += "%d%s" % [run, prev]
	return out

static func decode_rle_hit_mask(rle: String, max_len: int = 1024) -> String:
	var out := ""
	var num_buf := ""
	for i in rle.length():
		var ch := rle.substr(i, 1)
		if ch >= "0" and ch <= "9":
			num_buf += ch
		elif ch in ["P", "G", "O", "M"]:
			var count := int(num_buf) if not num_buf.is_empty() else 1
			num_buf = ""
			count = clampi(count, 1, max_len - out.length())
			if count > 0:
				out += ch.repeat(count)
			if out.length() >= max_len:
				break
	return out

func _catalog_has_id(catalog: Array, item_id: String) -> bool:
	for item in catalog:
		if str(item["id"]) == item_id:
			return true
	return false

func _sanitize_remote_card(src: Dictionary) -> Dictionary:
	var nick := _clean_share_text(str(src.get("nickname", src.get("n", ""))), 14)
	if nick.is_empty():
		return {}
	var av := str(src.get("avatar", src.get("av", "flute"))).replace("-", "_")
	if not (av in AVATAR_CHOICES):
		av = "flute"
	var sk := str(src.get("skin", src.get("sk", "skin_classic")))
	if not _catalog_has_id(CONDUCTOR_SKINS, sk):
		sk = "skin_classic"
	var bk := str(src.get("back", src.get("bk", "back_none")))
	if not _catalog_has_id(BACK_ORNAMENTS, bk):
		bk = "back_none"
	var pd := str(src.get("podium", src.get("pd", "podium_star")))
	if not _catalog_has_id(STAGE_PODIUMS, pd):
		pd = "podium_star"
	var fx := str(src.get("hit_fx", src.get("fx", "fx_prism")))
	if not _catalog_has_id(HIT_FX, fx):
		fx = "fx_prism"
	var th := str(src.get("theme", src.get("th", "theme_classic")))
	if not _catalog_has_id(THEMES, th):
		th = "theme_classic"
	var au := str(src.get("aura", src.get("au", "aura_none")))
	if not _catalog_has_id(AURAS, au):
		au = "aura_none"
	var fin_clean: Array[String] = []
	var raw_fin = src.get("finished", src.get("fin", []))
	if typeof(raw_fin) == TYPE_ARRAY:
		for x in raw_fin:
			var t := _clean_share_text(str(x), 24)
			if not t.is_empty() and not (t in fin_clean):
				fin_clean.append(t)
			if fin_clean.size() >= LEVELS.size():
				break
	return {
		"nickname": nick,
		"avatar": av,
		"skin": sk,
		"back": bk,
		"podium": pd,
		"hit_fx": fx,
		"theme": th,
		"aura": au,
		"stars": clampi(int(src.get("stars", src.get("st", 0))), 0, 999),
		"cleared_parts": clampi(int(src.get("cleared_parts", src.get("cp", 0))), 0, 200),
		"master_clears": clampi(int(src.get("master_clears", src.get("mc", 0))), 0, 200),
		"fc_clears": clampi(int(src.get("fc_clears", src.get("fc", 0))), 0, 999),
		"ap_clears": clampi(int(src.get("ap_clears", src.get("ap", 0))), 0, 999),
		"owned_customs": clampi(int(src.get("owned_customs", src.get("oc", 0))), 0, 200),
		"finished": fin_clean,
		"imported": true,
	}

func _format_remote_card(entry: Dictionary) -> Dictionary:
	var c := _sanitize_remote_card(entry)
	if c.is_empty():
		return {}
	c["skin_name"] = str(_catalog_item(CONDUCTOR_SKINS, str(c["skin"])).get("name", ""))
	c["back_name"] = str(_catalog_item(BACK_ORNAMENTS, str(c["back"])).get("name", ""))
	c["podium_name"] = str(_catalog_item(STAGE_PODIUMS, str(c["podium"])).get("name", ""))
	c["hit_fx_name"] = str(get_hit_fx_by_id(str(c["hit_fx"])).get("name", ""))
	c["theme_name"] = str(get_theme_by_id(str(c["theme"])).get("name", ""))
	c["aura_name"] = str(get_aura_by_id(str(c["aura"])).get("name", ""))
	return c

func build_friend_card_code() -> String:
	var c := _build_account_card(get_profile())
	var payload := {
		"v": 3, "t": "card",
		"n": str(c["nickname"]),
		"av": str(c["avatar"]),
		"sk": str(c["skin"]),
		"bk": str(c["back"]),
		"pd": str(c["podium"]),
		"fx": str(c["hit_fx"]),
		"th": str(c["theme"]),
		"au": str(c["aura"]),
		"st": int(c["stars"]),
		"cp": int(c["cleared_parts"]),
		"mc": int(c["master_clears"]),
		"fc": int(c["fc_clears"]),
		"ap": int(c["ap_clears"]),
		"oc": int(c["owned_customs"]),
		"fin": c["finished"],
	}
	return SHARE_PREFIX + _b64url_encode(JSON.stringify(payload).to_utf8_buffer())

func build_relay_code(res: Dictionary, hit_mask_str: String = "") -> String:
	var prof := get_profile()
	var pid := str(res.get("level_id", "twinkle"))
	var inst := str(res.get("instrument", "flute")).replace("-", "_")
	var mask := hit_mask_str
	if mask.is_empty():
		var ts: Array = res.get("timings", [])
		for ev in ts:
			var g := str(ev.get("grade", "miss"))
			mask += "P" if g == "perfect" else ("G" if g == "good" else ("O" if g == "offset" else "M"))
	var acc := clampi(roundi(float(res.get("accuracy", 0.0))), 0, 100)
	var grade_txt := "SSS" if bool(res.get("all_perfect", false)) else ("SS" if acc >= 95 else ("S" if acc >= 90 else ("A" if acc >= 80 else ("B" if acc >= 75 else "C"))))
	var payload := {
		"v": 3, "t": "relay",
		"n": str(prof.get("nickname", "乐手")),
		"av": str(prof.get("avatar", "flute")),
		"sk": str(prof.get("equipped_skin", "skin_classic")),
		"bk": str(prof.get("equipped_back", "back_none")),
		"pd": str(prof.get("equipped_podium", "podium_star")),
		"fx": str(prof.get("equipped_hit_fx", "fx_prism")),
		"th": str(prof.get("equipped_theme", "theme_classic")),
		"au": str(prof.get("equipped_aura", "aura_none")),
		"pid": pid,
		"inst": inst,
		"acc": acc,
		"sc": clampi(int(res.get("score", 0)), 0, 9999999),
		"stars": clampi(int(res.get("stars", 0)), 0, 3),
		"g": grade_txt,
		"hm": encode_rle_hit_mask(mask),
	}
	return SHARE_PREFIX + _b64url_encode(JSON.stringify(payload).to_utf8_buffer())

func decode_share_code(raw: String) -> Dictionary:
	var txt := raw.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	if not txt.begins_with(SHARE_PREFIX):
		return {"ok": false, "msg": "分享码格式不正确（应以 GAOYA3: 开头）"}
	var bytes := _b64url_decode(txt.substr(SHARE_PREFIX.length()))
	if bytes.is_empty():
		return {"ok": false, "msg": "分享码内容损坏，无法解码"}
	var parser := JSON.new()
	if parser.parse(bytes.get_string_from_utf8()) != OK or not (parser.data is Dictionary):
		return {"ok": false, "msg": "分享码数据结构无效"}
	var d: Dictionary = parser.data
	if int(d.get("v", 0)) != 3:
		return {"ok": false, "msg": "不支持的分享码版本"}
	var typ := str(d.get("t", ""))
	var card := _sanitize_remote_card(d)
	if card.is_empty():
		return {"ok": false, "msg": "分享码缺少有效乐手昵称"}
	if typ == "card":
		return {"ok": true, "type": "card", "card": card}
	if typ == "relay":
		var pid := str(d.get("pid", ""))
		var inst := str(d.get("inst", "")).replace("-", "_")
		var valid_lvl := false
		for lvl in LEVELS:
			if str(lvl["id"]) == pid and (inst in lvl["instruments"]):
				valid_lvl = true
				break
		if not valid_lvl:
			return {"ok": false, "msg": "合奏接力码中的曲目或声部不存在"}
		var rle := str(d.get("hm", ""))
		var decoded_mask := decode_rle_hit_mask(rle, 1024)
		var relay := {
			"nickname": str(card["nickname"]),
			"avatar": str(card["avatar"]),
			"skin": str(card["skin"]),
			"back": str(card["back"]),
			"podium": str(card["podium"]),
			"aura": str(card["aura"]),
			"pid": pid,
			"inst": inst,
			"acc": clampi(int(d.get("acc", 0)), 0, 100),
			"sc": clampi(int(d.get("sc", 0)), 0, 9999999),
			"stars": clampi(int(d.get("stars", 0)), 0, 3),
			"grade": _clean_share_text(str(d.get("g", "A")), 4),
			"hm": rle,
			"mask": decoded_mask,
		}
		return {"ok": true, "type": "relay", "card": card, "relay": relay}
	return {"ok": false, "msg": "未知的分享码类型"}

func import_remote_friend(card: Dictionary) -> Dictionary:
	var clean := _sanitize_remote_card(card)
	if clean.is_empty():
		return {"ok": false, "msg": "乐友名片信息无效"}
	var prof := get_profile()
	var nick := str(clean["nickname"])
	if nick == str(prof.get("nickname", "")):
		return {"ok": false, "msg": "这是你自己的名片码"}
	var remotes: Array = prof.get("remote_friends", [])
	var updated := false
	for i in remotes.size():
		if remotes[i] is Dictionary and str(remotes[i].get("nickname", "")) == nick:
			remotes[i] = clean
			updated = true
			break
	if not updated:
		remotes.append(clean)
	prof["remote_friends"] = remotes
	if is_logged_in():
		save_data()
	return {"ok": true, "msg": ("已更新跨设备乐友「%s」" if updated else "已添加跨设备乐友「%s」") % nick, "friend": _format_remote_card(clean)}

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
	piece_scores["clouds"] = _build_clouds()
	piece_scores["danube"] = _build_danube()
	piece_scores["carmen"] = _build_carmen()
	piece_scores["ambush"] = _build_ambush()
	piece_scores["bumblebee"] = _build_bumblebee()
	piece_scores["fate"] = _build_fate()
	piece_scores["cancan"] = _build_cancan()
	piece_scores["butterfly"] = _build_butterfly()
	piece_scores["hungarian"] = _build_hungarian()

func _nt(beat: float, midi: int, dur: float, lane: int, trill_hits: int = 3) -> Dictionary:
	var note := _n(beat, midi, dur, lane)
	note["special"] = "trill"
	note["trill_hits"] = maxi(2, trill_hits)
	return note

func _ng(beat: float, midi: int, dur: float, lane: int, gliss_to: int) -> Dictionary:
	var note := _n(beat, midi, dur, lane)
	note["special"] = "gliss"
	note["gliss_to"] = clampi(gliss_to, 0, 3)
	return note

func _na(beat: float, midi: int, dur: float, lane: int) -> Dictionary:
	var note := _n(beat, midi, dur, lane)
	note["accent"] = true
	return note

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

# 12. 彩云追月
func _build_clouds() -> Dictionary:
	return {
		"guzheng": [
			_na(2, 55, 1.5, 3), _n(2, 67, 1.5, 1), _n(3.5, 57, 0.5, 0), _n(4, 60, 0.5, 2),
			_n(4.5, 62, 0.5, 3), _n(5, 64, 0.5, 0), _n(5.5, 67, 0.5, 1),
			_n(6, 69, 4, 2),
			_na(10, 69, 0.5, 2), _n(10.5, 72, 0.5, 0), _n(11, 69, 1, 2), _n(12, 67, 1, 1),
			_n(13, 64, 0.5, 0), _n(13.5, 67, 0.5, 1),
			_n(14, 69, 0.5, 2), _n(14.5, 72, 0.5, 0), _n(15, 69, 1, 2), _n(16, 67, 1, 1),
			_n(17, 64, 0.5, 0), _n(17.5, 67, 0.5, 1),
			_na(18, 69, 0.5, 2), _n(18.5, 72, 0.5, 0), _n(19, 69, 1, 2), _n(20, 67, 0.5, 1),
			_n(20.5, 64, 0.5, 0), _n(21, 67, 0.5, 1), _n(21.5, 69, 0.5, 2),
			_n(22, 64, 4, 0), _n(22, 76, 4, 2),
			_na(26, 64, 0.5, 0), _n(26.5, 67, 0.5, 1), _n(27, 64, 1, 0), _n(28, 62, 1, 3),
			_n(29, 60, 0.5, 2), _n(29.5, 62, 0.5, 3),
			_n(30, 64, 0.5, 0), _n(30.5, 67, 0.5, 1), _n(31, 64, 1, 0), _n(32, 62, 1, 3),
			_n(33, 60, 0.5, 2), _n(33.5, 62, 0.5, 3),
			_na(34, 64, 0.5, 0), _n(34.5, 67, 0.5, 1), _n(35, 64, 1, 0), _n(36, 62, 0.5, 3),
			_n(36.5, 59, 0.5, 1), _n(37, 55, 0.5, 3), _n(37.5, 57, 0.5, 0),
			_na(38, 60, 4, 2), _n(38, 72, 4, 0),
		],
		"flute": [
			_na(2, 67, 2, 1), _n(2, 79, 2, 3), _n(4, 72, 1, 0), _n(5, 76, 1, 2),
			_n(6, 81, 2, 0), _n(8, 79, 1, 3), _n(9, 76, 1, 2),
			_na(10, 76, 2, 2), _n(12, 79, 2, 3),
			_n(14, 81, 1, 0), _n(15, 84, 1, 2), _n(16, 81, 2, 0),
			_na(18, 76, 1, 2), _n(19, 79, 1, 3), _n(20, 76, 1, 2), _n(21, 74, 1, 1),
			_n(22, 72, 2, 0), _n(22, 79, 2, 2), _n(24, 74, 1, 1), _n(25, 76, 1, 2),
			_na(26, 79, 2, 3), _n(28, 76, 1, 2), _n(29, 74, 1, 1),
			_n(30, 76, 1, 2), _n(31, 79, 1, 3), _n(32, 76, 1, 2), _n(33, 74, 1, 1),
			_na(34, 72, 1, 0), _n(35, 71, 1, 3), _n(36, 67, 1, 1), _n(37, 69, 1, 2),
			_na(38, 72, 4, 0), _n(38, 79, 4, 2),
		],
		"erhu": [
			_na(2, 60, 2, 2), _n(2, 72, 2, 0), _n(4, 64, 2, 0),
			_n(6, 64, 2, 0), _n(8, 60, 2, 2),
			_na(10, 57, 2, 0), _n(12, 60, 2, 2),
			_n(14, 64, 2, 0), _n(16, 60, 2, 2),
			_na(18, 57, 2, 0), _n(20, 62, 2, 3),
			_n(22, 60, 2, 2), _n(22, 72, 2, 0), _n(24, 55, 2, 3),
			_na(26, 60, 2, 2), _n(28, 55, 2, 3),
			_n(30, 57, 2, 0), _n(32, 62, 2, 3),
			_na(34, 55, 2, 3), _n(36, 59, 2, 1),
			_na(38, 60, 4, 2), _n(38, 72, 4, 0),
		],
	}

# 13. 蓝色多瑙河
func _build_danube() -> Dictionary:
	return {
		"violin": [
			_na(2, 74, 1, 1), _n(2, 81, 1, 3), _n(3, 78, 1, 3), _n(4, 81, 1, 0),
			_n(5, 81, 2, 0), _n(7, 81, 1, 0),
			_na(8, 81, 2, 0), _n(10, 78, 1, 3),
			_n(11, 78, 2, 3), _n(13, 74, 1, 1),
			_na(14, 74, 1, 1), _n(15, 78, 1, 3), _n(16, 81, 1, 0),
			_n(17, 83, 2, 1), _n(19, 83, 1, 1),
			_na(20, 83, 2, 1), _n(20, 71, 2, 3), _n(22, 79, 1, 3),
			_n(23, 79, 2, 3), _n(25, 76, 1, 2),
			_na(26, 73, 1, 0), _n(27, 76, 1, 2), _n(28, 81, 1, 0),
			_n(29, 79, 1, 3), _n(30, 76, 1, 2), _n(31, 73, 1, 0),
			_na(32, 74, 1, 1), _n(33, 78, 1, 3), _n(34, 81, 1, 0),
			_na(35, 74, 3, 1), _n(35, 81, 3, 3),
		],
		"flute": [
			_na(2, 69, 3, 2), _n(2, 81, 3, 0),
			_n(5, 78, 1, 3), _n(6, 81, 1, 0), _n(7, 78, 1, 3),
			_na(8, 76, 1, 2), _n(9, 78, 1, 3), _n(10, 76, 1, 2),
			_n(11, 74, 3, 1),
			_na(14, 69, 3, 2),
			_n(17, 79, 1, 3), _n(18, 83, 1, 1), _n(19, 79, 1, 3),
			_na(20, 76, 1, 2), _n(20, 83, 1, 0), _n(21, 79, 1, 3), _n(22, 76, 1, 2),
			_n(23, 73, 3, 0),
			_na(26, 69, 1, 2), _n(27, 73, 1, 0), _n(28, 76, 1, 2),
			_n(29, 76, 1, 2), _n(30, 73, 1, 0), _n(31, 69, 1, 2),
			_na(32, 69, 1, 2), _n(33, 74, 1, 1), _n(34, 78, 1, 3),
			_na(35, 78, 3, 3), _n(35, 66, 3, 1),
		],
		"trumpet": [
			_na(2, 62, 3, 3), _n(2, 74, 3, 1),
			_n(5, 66, 2, 1), _n(7, 69, 1, 2),
			_na(8, 69, 2, 2), _n(10, 66, 1, 1),
			_n(11, 62, 3, 3),
			_na(14, 66, 2, 1), _n(16, 69, 1, 2),
			_n(17, 67, 3, 1),
			_na(20, 64, 2, 0), _n(20, 76, 2, 2), _n(22, 67, 1, 1),
			_n(23, 64, 3, 0),
			_na(26, 61, 2, 2), _n(28, 64, 1, 0),
			_n(29, 67, 2, 1), _n(31, 64, 1, 0),
			_na(32, 66, 1, 1), _n(33, 64, 1, 0), _n(34, 62, 1, 3),
			_na(35, 62, 3, 3), _n(35, 74, 3, 1),
		],
		"marimba": [
			_na(2, 50, 1, 1), _n(2, 62, 1, 3), _n(3, 57, 1, 0), _n(4, 66, 1, 1),
			_n(5, 50, 1, 1), _n(6, 57, 1, 0), _n(7, 66, 1, 1),
			_na(8, 50, 1, 1), _n(9, 57, 1, 0), _n(10, 66, 1, 1),
			_n(11, 50, 1, 1), _n(12, 57, 1, 0), _n(13, 66, 1, 1),
			_na(14, 50, 1, 1), _n(15, 57, 1, 0), _n(16, 66, 1, 1),
			_n(17, 50, 1, 1), _n(18, 59, 1, 1), _n(19, 67, 1, 1),
			_na(20, 52, 1, 2), _n(20, 64, 1, 0), _n(21, 57, 1, 0), _n(22, 64, 1, 0),
			_n(23, 52, 1, 2), _n(24, 57, 1, 0), _n(25, 64, 1, 0),
			_na(26, 52, 1, 2), _n(27, 57, 1, 0), _n(28, 67, 1, 1),
			_n(29, 52, 1, 2), _n(30, 57, 1, 0), _n(31, 67, 1, 1),
			_na(32, 50, 1, 1), _n(33, 57, 1, 0), _n(34, 66, 1, 1),
			_na(35, 50, 1, 1), _n(35, 62, 1, 3), _n(36, 57, 1, 0), _n(37, 66, 1, 1),
		],
	}

# 14. 卡门序曲
func _build_carmen() -> Dictionary:
	return {
		"trumpet": [
			_na(2, 72, 1.5, 0), _n(2, 60, 1.5, 2), _n(3.5, 74, 0.5, 1), _n(4, 72, 1, 0),
			_n(5, 69, 1, 2),
			_n(6, 69, 1, 2), _n(7, 67, 1, 1), _n(8, 65, 2, 0),
			_na(10, 67, 1.5, 1), _n(11.5, 69, 0.5, 2), _n(12, 67, 1, 1), _n(13, 64, 1, 0),
			_n(14, 64, 1, 0), _n(15, 62, 1, 3), _n(16, 60, 2, 2),
			_na(18, 60, 1, 2), _n(18, 72, 1, 0), _n(19, 65, 1, 0), _n(20, 65, 1, 0),
			_n(21, 67, 0.5, 1), _n(21.5, 69, 0.5, 2),
			_n(22, 70, 1, 3), _n(23, 69, 1, 2), _n(24, 67, 1, 1), _n(25, 72, 1, 0),
			_na(26, 69, 1, 2), _n(27, 67, 1, 1), _n(28, 65, 1, 0), _n(29, 64, 1, 0),
			_na(30, 65, 4, 0), _n(30, 77, 4, 2),
		],
		"violin": [
			_na(2, 81, 0.5, 0), _n(2, 69, 0.5, 2), _n(2.5, 84, 0.5, 2), _n(3, 81, 0.5, 0),
			_n(3.5, 84, 0.5, 2), _n(4, 81, 1, 0), _n(5, 77, 1, 2),
			_n(6, 77, 1, 2), _n(7, 76, 1, 2), _n(8, 72, 0.5, 0), _n(8.5, 77, 0.5, 2),
			_n(9, 81, 1, 0),
			_na(10, 76, 0.5, 2), _n(10.5, 79, 0.5, 3), _n(11, 76, 0.5, 2), _n(11.5, 79, 0.5, 3),
			_n(12, 76, 1, 2), _n(13, 72, 1, 0),
			_n(14, 72, 1, 0), _n(15, 71, 1, 3), _n(16, 72, 0.5, 0), _n(16.5, 76, 0.5, 2),
			_n(17, 79, 1, 3),
			_na(18, 72, 1, 0), _n(18, 79, 1, 2), _n(19, 77, 1, 2), _n(20, 81, 1, 0),
			_n(21, 79, 0.5, 3), _n(21.5, 81, 0.5, 0),
			_n(22, 82, 1, 1), _n(23, 81, 1, 0), _n(24, 79, 1, 3), _n(25, 76, 1, 2),
			_na(26, 77, 1, 2), _n(27, 76, 1, 2), _n(28, 72, 1, 0), _n(29, 70, 1, 3),
			_na(30, 69, 1, 2), _n(30, 81, 1, 0), _n(31, 72, 1, 0), _n(32, 77, 2, 2),
		],
		"saxophone": [
			_na(2, 53, 1.5, 2), _n(2, 65, 1.5, 0), _n(3.5, 60, 0.5, 2), _n(4, 65, 1, 0),
			_n(5, 60, 1, 2),
			_n(6, 53, 1.5, 2), _n(7.5, 60, 0.5, 2), _n(8, 69, 1, 2), _n(9, 60, 1, 2),
			_na(10, 48, 1.5, 0), _n(11.5, 55, 0.5, 3), _n(12, 64, 1, 0), _n(13, 55, 1, 3),
			_n(14, 48, 1.5, 0), _n(15.5, 55, 0.5, 3), _n(16, 64, 1, 0), _n(17, 55, 1, 3),
			_na(18, 48, 1.5, 0), _n(18, 60, 1.5, 2), _n(19.5, 55, 0.5, 3), _n(20, 64, 1, 0),
			_n(21, 55, 1, 3),
			_n(22, 48, 1.5, 0), _n(23.5, 55, 0.5, 3), _n(24, 64, 1, 0), _n(25, 55, 1, 3),
			_na(26, 53, 1.5, 2), _n(27.5, 60, 0.5, 2), _n(28, 69, 1, 2), _n(29, 60, 1, 2),
			_na(30, 53, 1.5, 2), _n(30, 65, 1.5, 0), _n(31.5, 60, 0.5, 2), _n(32, 65, 1, 0),
			_n(33, 60, 1, 2),
		],
		"drum_kit": [
			_na(2, 36, 1, 0), _n(3, 42, 0.5, 2), _n(3.5, 42, 0.5, 2), _n(4, 38, 1, 1),
			_n(5, 42, 1, 2),
			_n(6, 36, 1, 0), _n(7, 42, 1, 2), _n(8, 38, 1, 1), _n(9, 49, 1, 3),
			_na(10, 36, 1, 0), _n(11, 42, 0.5, 2), _n(11.5, 42, 0.5, 2), _n(12, 38, 1, 1),
			_n(13, 42, 1, 2),
			_n(14, 36, 1, 0), _n(15, 42, 1, 2), _n(16, 38, 0.5, 1), _n(16.5, 38, 0.5, 1),
			_n(17, 49, 1, 3),
			_na(18, 36, 1, 0), _n(19, 38, 1, 1), _n(20, 36, 1, 0), _n(21, 38, 1, 1),
			_n(22, 36, 1, 0), _n(23, 42, 0.5, 2), _n(23.5, 42, 0.5, 2), _n(24, 38, 1, 1),
			_n(25, 42, 1, 2),
			_na(26, 36, 1, 0), _n(27, 38, 1, 1), _n(28, 36, 1, 0), _n(29, 38, 0.5, 1),
			_n(29.5, 38, 0.5, 1),
			_na(30, 49, 1, 3), _n(31, 38, 1, 1), _n(32, 36, 2, 0),
		],
	}

# 15. 十面埋伏
func _build_ambush() -> Dictionary:
	return {
		"pipa": [
			_na(2, 64, 0.5, 0), _n(2, 76, 0.5, 2), _n(2.5, 64, 0.5, 1), _n(3, 64, 0.5, 2),
			_n(3.5, 64, 0.5, 3), _n(4, 64, 0.25, 0), _n(4.25, 64, 0.25, 1), _n(4.5, 64, 0.25, 2),
			_n(4.75, 64, 0.25, 3), _n(5, 64, 1, 0),
			_n(6, 66, 1.5, 1), _n(7.5, 62, 1.5, 2), _n(9, 64, 1, 3),
			_na(10, 61, 2, 2), _n(12, 57, 0.5, 3), _n(12.5, 56, 0.25, 0), _n(12.75, 57, 0.25, 1),
			_n(13, 61, 1, 2),
			_n(14, 57, 0.5, 3), _n(14.5, 56, 0.25, 0), _n(14.75, 57, 0.25, 1), _n(15, 61, 1, 2),
			_n(16, 64, 0.5, 3), _n(16.5, 62, 0.5, 0), _n(17, 61, 1, 1),
			_na(18, 62, 0.5, 0), _n(18, 74, 0.5, 2), _n(18.5, 64, 0.5, 1), _n(19, 66, 1, 2),
			_n(20, 59, 0.5, 3), _n(20.5, 62, 0.5, 0), _n(21, 57, 0.5, 1), _n(21.5, 59, 0.5, 2),
			_n(22, 62, 1, 1), _n(23, 59, 0.5, 2), _n(23.5, 57, 0.25, 3), _n(23.75, 59, 0.25, 0),
			_n(24, 67, 1, 1), _n(25, 69, 0.5, 2), _n(25.5, 71, 0.5, 3),
			_na(26, 67, 1, 2), _n(27, 67, 0.5, 3), _n(27.5, 69, 0.25, 0), _n(27.75, 71, 0.25, 1),
			_n(28, 69, 1, 2), _n(29, 69, 0.5, 3), _n(29.5, 71, 0.5, 0),
			_na(30, 74, 0.75, 3), _n(30, 62, 0.75, 1), _n(30.75, 78, 0.25, 0), _n(31, 76, 0.75, 1),
			_n(31.75, 78, 0.25, 2), _n(32, 74, 2, 3),
		],
		"guzheng": [
			_na(2, 52, 1, 2), _n(2, 64, 1, 0), _n(3, 59, 0.5, 1), _n(3.5, 64, 0.5, 0),
			_n(4, 59, 0.5, 1), _n(4.5, 64, 0.5, 0), _n(5, 52, 1, 2),
			_n(6, 50, 1, 1), _n(7, 57, 0.5, 0), _n(7.5, 66, 0.5, 1), _n(8, 57, 0.5, 0),
			_n(8.5, 66, 0.5, 1), _n(9, 50, 1, 1),
			_na(10, 49, 1, 0), _n(11, 56, 0.5, 0), _n(11.5, 61, 0.5, 2), _n(12, 56, 0.5, 0),
			_n(12.5, 61, 0.5, 2), _n(13, 49, 1, 0),
			_n(14, 49, 1, 0), _n(15, 56, 0.5, 0), _n(15.5, 61, 0.5, 2), _n(16, 56, 0.5, 0),
			_n(16.5, 61, 0.5, 2), _n(17, 49, 1, 0),
			_na(18, 50, 1, 1), _n(18, 62, 1, 3), _n(19, 57, 0.5, 0), _n(19.5, 62, 0.5, 3),
			_n(20, 57, 0.5, 0), _n(20.5, 62, 0.5, 3), _n(21, 50, 1, 1),
			_n(22, 55, 1, 3), _n(23, 62, 0.5, 3), _n(23.5, 67, 0.5, 1), _n(24, 62, 0.5, 3),
			_n(24.5, 67, 0.5, 1), _n(25, 55, 1, 3),
			_na(26, 57, 1, 0), _n(27, 64, 0.5, 0), _n(27.5, 69, 0.5, 2), _n(28, 64, 0.5, 0),
			_n(28.5, 69, 0.5, 2), _n(29, 57, 1, 0),
			_na(30, 50, 1, 1), _n(30, 62, 1, 3), _n(31, 57, 0.5, 0), _n(31.5, 62, 0.5, 3),
			_n(32, 57, 0.5, 0), _n(32.5, 62, 0.5, 3), _n(33, 50, 1, 1),
		],
		"erhu": [
			_na(2, 64, 2, 0), _n(2, 76, 2, 2), _n(4, 71, 2, 3),
			_n(6, 69, 1, 2), _n(7, 66, 1, 1), _n(8, 62, 1, 3), _n(9, 64, 1, 0),
			_na(10, 68, 2, 2), _n(12, 61, 2, 2),
			_n(14, 68, 1, 2), _n(15, 61, 1, 2), _n(16, 64, 1, 0), _n(17, 61, 1, 2),
			_na(18, 66, 1, 1), _n(18, 78, 1, 3), _n(19, 69, 1, 2), _n(20, 62, 2, 3),
			_n(22, 67, 2, 1), _n(24, 71, 1, 3), _n(25, 69, 1, 2),
			_na(26, 69, 1, 2), _n(27, 71, 1, 3), _n(28, 73, 2, 0),
			_na(30, 69, 1, 2), _n(30, 81, 1, 0), _n(31, 66, 1, 1), _n(32, 62, 2, 3),
		],
		"snare_drum": [
			_na(2, 38, 0.5, 0), _n(2.5, 38, 0.5, 1), _n(3, 38, 0.5, 2), _n(3.5, 38, 0.5, 3),
			_n(4, 41, 2, 0),
			_n(6, 40, 1, 1), _n(7, 39, 0.5, 2), _n(7.5, 38, 0.5, 3), _n(8, 40, 1, 0),
			_n(9, 38, 1, 1),
			_na(10, 41, 2, 2), _n(12, 39, 0.5, 3), _n(12.5, 38, 0.5, 0), _n(13, 40, 1, 1),
			_n(14, 38, 1, 3), _n(15, 40, 1, 0), _n(16, 39, 0.5, 1), _n(16.5, 38, 0.5, 2),
			_n(17, 40, 1, 3),
			_na(18, 38, 0.5, 0), _n(18.5, 39, 0.5, 1), _n(19, 38, 1, 2), _n(20, 41, 2, 3),
			_n(22, 40, 1, 1), _n(23, 38, 0.5, 2), _n(23.5, 38, 0.5, 3), _n(24, 40, 1, 0),
			_n(25, 39, 1, 1),
			_na(26, 41, 2, 2), _n(28, 38, 0.5, 3), _n(28.5, 38, 0.5, 0), _n(29, 40, 1, 1),
			_na(30, 40, 1, 3), _n(31, 39, 1, 0), _n(32, 41, 2, 1),
		],
	}

# 16. 野蜂飞舞
func _build_bumblebee() -> Dictionary:
	return {
		"violin": [
			_na(2, 76, 0.25, 3), _n(2.25, 75, 0.25, 2), _n(2.5, 74, 0.25, 1), _n(2.75, 73, 0.25, 0),
			_n(3, 72, 0.25, 3), _n(3.25, 77, 0.25, 2), _n(3.5, 76, 0.25, 1), _n(3.75, 75, 0.25, 0),
			_n(4, 76, 0.25, 3), _n(4.25, 75, 0.25, 2), _n(4.5, 74, 0.25, 1), _n(4.75, 73, 0.25, 0),
			_n(5, 72, 0.25, 3), _n(5.25, 73, 0.25, 2), _n(5.5, 74, 0.25, 1), _n(5.75, 75, 0.25, 0),
			_n(6, 76, 0.25, 3), _n(6.25, 75, 0.25, 2), _n(6.5, 74, 0.25, 1), _n(6.75, 73, 0.25, 0),
			_n(7, 72, 0.25, 3), _n(7.25, 77, 0.25, 2), _n(7.5, 76, 0.25, 1), _n(7.75, 75, 0.25, 0),
			_n(8, 76, 0.25, 3), _n(8.25, 75, 0.25, 2), _n(8.5, 74, 0.25, 1), _n(8.75, 73, 0.25, 0),
			_n(9, 72, 0.25, 3), _n(9.25, 73, 0.25, 2), _n(9.5, 74, 0.25, 1), _n(9.75, 75, 0.25, 0),
			_na(10, 81, 0.25, 3), _n(10.25, 80, 0.25, 2), _n(10.5, 79, 0.25, 1), _n(10.75, 78, 0.25, 0),
			_n(11, 77, 0.25, 3), _n(11.25, 82, 0.25, 2), _n(11.5, 81, 0.25, 1), _n(11.75, 80, 0.25, 0),
			_n(12, 81, 0.25, 3), _n(12.25, 80, 0.25, 2), _n(12.5, 79, 0.25, 1), _n(12.75, 78, 0.25, 0),
			_n(13, 77, 0.25, 3), _n(13.25, 78, 0.25, 2), _n(13.5, 79, 0.25, 1), _n(13.75, 80, 0.25, 0),
			_n(14, 81, 0.25, 3), _n(14.25, 80, 0.25, 2), _n(14.5, 79, 0.25, 1), _n(14.75, 78, 0.25, 0),
			_n(15, 77, 0.25, 3), _n(15.25, 82, 0.25, 2), _n(15.5, 81, 0.25, 1), _n(15.75, 80, 0.25, 0),
			_n(16, 81, 0.25, 3), _n(16.25, 80, 0.25, 2), _n(16.5, 79, 0.25, 1), _n(16.75, 78, 0.25, 0),
			_n(17, 77, 0.25, 3), _n(17.25, 78, 0.25, 2), _n(17.5, 79, 0.25, 1), _n(17.75, 80, 0.25, 0),
			_na(18, 78, 0.25, 3), _n(18.25, 77, 0.25, 2), _n(18.5, 76, 0.25, 1), _n(18.75, 75, 0.25, 0),
			_n(19, 74, 0.25, 3), _n(19.25, 79, 0.25, 2), _n(19.5, 78, 0.25, 1), _n(19.75, 77, 0.25, 0),
			_n(20, 78, 0.25, 3), _n(20.25, 77, 0.25, 2), _n(20.5, 76, 0.25, 1), _n(20.75, 75, 0.25, 0),
			_n(21, 74, 0.25, 3), _n(21.25, 75, 0.25, 2), _n(21.5, 76, 0.25, 1), _n(21.75, 77, 0.25, 0),
			_n(22, 83, 0.25, 3), _n(22.25, 82, 0.25, 2), _n(22.5, 81, 0.25, 1), _n(22.75, 80, 0.25, 0),
			_n(23, 79, 0.25, 3), _n(23.25, 84, 0.25, 2), _n(23.5, 83, 0.25, 1), _n(23.75, 82, 0.25, 0),
			_n(24, 83, 0.25, 3), _n(24.25, 82, 0.25, 2), _n(24.5, 81, 0.25, 1), _n(24.75, 80, 0.25, 0),
			_n(25, 79, 0.25, 3), _n(25.25, 80, 0.25, 2), _n(25.5, 81, 0.25, 1), _n(25.75, 82, 0.25, 0),
			_na(26, 76, 0.25, 3), _n(26.25, 75, 0.25, 2), _n(26.5, 74, 0.25, 1), _n(26.75, 73, 0.25, 0),
			_n(27, 72, 0.25, 3), _n(27.25, 77, 0.25, 2), _n(27.5, 76, 0.25, 1), _n(27.75, 75, 0.25, 0),
			_n(28, 76, 0.25, 3), _n(28.25, 75, 0.25, 2), _n(28.5, 74, 0.25, 1), _n(28.75, 73, 0.25, 0),
			_n(29, 72, 0.25, 3), _n(29.25, 73, 0.25, 2), _n(29.5, 74, 0.25, 1), _n(29.75, 75, 0.25, 0),
			_na(30, 81, 0.5, 3), _n(30, 69, 0.5, 1), _n(30.5, 80, 0.5, 2), _n(31, 79, 0.5, 1),
			_n(31.5, 78, 0.5, 0), _n(32, 77, 0.5, 3), _n(32.5, 76, 0.5, 2), _n(33, 81, 1, 1),
		],
		"flute": [
			_na(2, 76, 1, 2), _n(2, 83, 1, 0), _n(3, 72, 1, 0), _n(4, 76, 1, 2),
			_n(5, 72, 1, 0),
			_n(6, 81, 0.5, 0), _n(6.5, 80, 0.5, 0), _n(7, 79, 0.5, 3), _n(7.5, 78, 0.5, 3),
			_n(8, 77, 0.5, 2), _n(8.5, 78, 0.5, 3), _n(9, 79, 0.5, 3), _n(9.5, 80, 0.5, 0),
			_na(10, 81, 1, 0), _n(11, 77, 1, 2), _n(12, 81, 1, 0), _n(13, 77, 1, 2),
			_n(14, 74, 0.5, 1), _n(14.5, 73, 0.5, 0), _n(15, 72, 0.5, 0), _n(15.5, 71, 0.5, 3),
			_n(16, 70, 0.5, 3), _n(16.5, 71, 0.5, 3), _n(17, 72, 0.5, 0), _n(17.5, 73, 0.5, 0),
			_na(18, 78, 1, 3), _n(18, 66, 1, 1), _n(19, 74, 1, 1), _n(20, 78, 1, 3),
			_n(21, 74, 1, 1),
			_n(22, 76, 0.5, 2), _n(22.5, 75, 0.5, 1), _n(23, 74, 0.5, 1), _n(23.5, 73, 0.5, 0),
			_n(24, 72, 0.5, 0), _n(24.5, 73, 0.5, 0), _n(25, 74, 0.5, 1), _n(25.5, 75, 0.5, 1),
			_na(26, 76, 1, 2), _n(27, 72, 1, 0), _n(28, 76, 1, 2), _n(29, 72, 1, 0),
			_na(30, 81, 1, 0), _n(30, 69, 1, 2), _n(31, 79, 1, 3), _n(32, 76, 1, 2),
			_n(33, 81, 1, 0),
		],
		"saxophone": [
			_na(2, 57, 1.5, 0), _n(2, 69, 1.5, 2), _n(3.5, 60, 0.5, 2), _n(4, 64, 1, 0),
			_n(5, 60, 1, 2),
			_n(6, 57, 1.5, 0), _n(7.5, 60, 0.5, 2), _n(8, 64, 1, 0), _n(9, 60, 1, 2),
			_na(10, 62, 1.5, 3), _n(11.5, 65, 0.5, 0), _n(12, 69, 1, 2), _n(13, 65, 1, 0),
			_n(14, 62, 1.5, 3), _n(15.5, 65, 0.5, 0), _n(16, 69, 1, 2), _n(17, 65, 1, 0),
			_na(18, 59, 1.5, 1), _n(18, 71, 1.5, 3), _n(19.5, 62, 0.5, 3), _n(20, 66, 1, 1),
			_n(21, 62, 1, 3),
			_n(22, 52, 1.5, 2), _n(23.5, 68, 0.5, 2), _n(24, 59, 1, 1), _n(25, 68, 1, 2),
			_na(26, 57, 1.5, 0), _n(27.5, 60, 0.5, 2), _n(28, 64, 1, 0), _n(29, 60, 1, 2),
			_na(30, 57, 1.5, 0), _n(30, 69, 1.5, 2), _n(31.5, 60, 0.5, 2), _n(32, 64, 1, 0),
			_n(33, 60, 1, 2),
		],
		"marimba": [
			_na(2, 57, 0.5, 0), _n(2, 69, 0.5, 2), _n(2.5, 60, 0.5, 2), _n(3, 64, 0.5, 0),
			_n(3.5, 60, 0.5, 2), _n(4, 57, 0.5, 0), _n(4.5, 60, 0.5, 2), _n(5, 64, 0.5, 0),
			_n(5.5, 60, 0.5, 2),
			_n(6, 57, 0.5, 0), _n(6.5, 60, 0.5, 2), _n(7, 64, 0.5, 0), _n(7.5, 60, 0.5, 2),
			_n(8, 57, 0.5, 0), _n(8.5, 60, 0.5, 2), _n(9, 64, 0.5, 0), _n(9.5, 60, 0.5, 2),
			_na(10, 62, 0.5, 3), _n(10.5, 65, 0.5, 0), _n(11, 69, 0.5, 2), _n(11.5, 65, 0.5, 0),
			_n(12, 62, 0.5, 3), _n(12.5, 65, 0.5, 0), _n(13, 69, 0.5, 2), _n(13.5, 65, 0.5, 0),
			_n(14, 62, 0.5, 3), _n(14.5, 65, 0.5, 0), _n(15, 69, 0.5, 2), _n(15.5, 65, 0.5, 0),
			_n(16, 62, 0.5, 3), _n(16.5, 65, 0.5, 0), _n(17, 69, 0.5, 2), _n(17.5, 65, 0.5, 0),
			_na(18, 59, 0.5, 1), _n(18, 71, 0.5, 3), _n(18.5, 62, 0.5, 3), _n(19, 66, 0.5, 1),
			_n(19.5, 62, 0.5, 3), _n(20, 59, 0.5, 1), _n(20.5, 62, 0.5, 3), _n(21, 66, 0.5, 1),
			_n(21.5, 62, 0.5, 3),
			_n(22, 52, 0.5, 2), _n(22.5, 68, 0.5, 2), _n(23, 59, 0.5, 1), _n(23.5, 68, 0.5, 2),
			_n(24, 52, 0.5, 2), _n(24.5, 68, 0.5, 2), _n(25, 59, 0.5, 1), _n(25.5, 68, 0.5, 2),
			_na(26, 57, 0.5, 0), _n(26.5, 60, 0.5, 2), _n(27, 64, 0.5, 0), _n(27.5, 60, 0.5, 2),
			_n(28, 57, 0.5, 0), _n(28.5, 60, 0.5, 2), _n(29, 64, 0.5, 0), _n(29.5, 60, 0.5, 2),
			_na(30, 57, 0.5, 0), _n(30, 69, 0.5, 2), _n(30.5, 60, 0.5, 2), _n(31, 64, 0.5, 0),
			_n(31.5, 60, 0.5, 2), _n(32, 57, 0.5, 0), _n(32.5, 60, 0.5, 2), _n(33, 64, 0.5, 0),
			_n(33.5, 60, 0.5, 2),
		],
		"piano": [
			_na(2, 57, 1, 0), _n(2, 69, 1, 2), _n(3, 64, 1, 0), _n(4, 57, 1, 0),
			_n(5, 64, 1, 0),
			_n(6, 57, 1, 0), _n(7, 64, 1, 0), _n(8, 57, 1, 0), _n(9, 64, 1, 0),
			_na(10, 62, 1, 3), _n(11, 69, 1, 2), _n(12, 62, 1, 3), _n(13, 69, 1, 2),
			_n(14, 62, 1, 3), _n(15, 69, 1, 2), _n(16, 62, 1, 3), _n(17, 69, 1, 2),
			_na(18, 59, 1, 1), _n(18, 71, 1, 3), _n(19, 66, 1, 1), _n(20, 59, 1, 1),
			_n(21, 66, 1, 1),
			_n(22, 52, 1, 2), _n(23, 59, 1, 1), _n(24, 52, 1, 2), _n(25, 59, 1, 1),
			_na(26, 57, 1, 0), _n(27, 64, 1, 0), _n(28, 57, 1, 0), _n(29, 64, 1, 0),
			_na(30, 57, 1, 0), _n(30, 69, 1, 2), _n(31, 64, 1, 0), _n(32, 57, 1, 0),
			_n(33, 64, 1, 0),
		],
	}

# 17. 命运交响曲 (Beethoven Symphony No. 5, C minor -> C major, end_beat = 36.0)
func _build_fate() -> Dictionary:
	return {
		"violin": [
			_na(2, 67, 0.5, 2), _n(2.5, 67, 0.5, 2), _n(3, 67, 0.5, 2), _na(3.5, 63, 2.5, 0),
			_na(6, 65, 0.5, 1), _n(6.5, 65, 0.5, 1), _n(7, 65, 0.5, 1), _na(7.5, 62, 2.5, 0),
			_n(10, 67, 0.5, 2), _n(10.5, 67, 0.5, 2), _n(11, 67, 0.5, 2), _n(11.5, 63, 0.5, 0),
			_n(12, 68, 0.5, 3), _n(12.5, 68, 0.5, 3), _n(13, 68, 0.5, 3), _n(13.5, 67, 0.5, 2),
			_n(14, 72, 1, 3), _n(14, 67, 1, 1), _n(15, 70, 0.5, 2), _n(15.5, 68, 0.5, 1),
			_na(16, 67, 1, 2), _n(17, 65, 1, 1), _nt(18, 67, 2.0, 2, 4),
			_na(20, 72, 0.5, 3), _n(20.5, 72, 0.5, 3), _n(21, 72, 0.5, 3), _n(21.5, 67, 1.5, 1),
			_n(23, 68, 0.5, 2), _n(23.5, 68, 0.5, 2), _n(24, 68, 0.5, 2), _n(24.5, 65, 1.5, 0),
			_ng(26, 67, 1.0, 0, 3), _n(27, 72, 1, 3), _n(28, 74, 1, 2), _n(29, 75, 1, 3),
			_na(30, 76, 1, 3), _n(30, 67, 1, 1), _n(31, 74, 1, 2), _n(32, 72, 1, 0), _n(33, 71, 1, 1),
			_na(34, 72, 2.0, 2), _n(34, 64, 2.0, 0),
		],
		"cello": [
			_na(2, 55, 0.5, 1), _n(2.5, 55, 0.5, 1), _n(3, 55, 0.5, 1), _n(3.5, 51, 2.5, 0),
			_na(6, 53, 0.5, 1), _n(6.5, 53, 0.5, 1), _n(7, 53, 0.5, 1), _n(7.5, 50, 2.5, 0),
			_n(10, 48, 2.0, 0), _n(12, 51, 2.0, 2),
			_n(14, 53, 2.0, 1), _n(16, 55, 2.0, 2),
			_nt(18, 55, 2.0, 1, 3),
			_na(20, 48, 2.0, 0), _n(22, 51, 2.0, 2),
			_n(24, 53, 2.0, 1), _n(26, 55, 2.0, 2),
			_n(28, 53, 1.0, 1), _n(29, 55, 1.0, 2),
			_na(30, 48, 2.0, 0), _n(30, 55, 2.0, 2), _n(32, 55, 2.0, 1),
			_na(34, 48, 2.0, 0), _n(34, 60, 2.0, 3),
		],
		"french_horn": [
			_na(2, 67, 0.5, 2), _n(2.5, 67, 0.5, 2), _n(3, 67, 0.5, 2), _n(3.5, 63, 2.5, 0),
			_na(6, 65, 0.5, 1), _n(6.5, 65, 0.5, 1), _n(7, 65, 0.5, 1), _n(7.5, 62, 2.5, 0),
			_n(10, 60, 2.0, 0), _n(12, 63, 2.0, 1),
			_n(14, 65, 2.0, 2), _n(16, 67, 2.0, 3),
			_na(18, 67, 2.0, 2),
			_n(20, 67, 0.5, 2), _n(20.5, 67, 0.5, 2), _n(21, 67, 0.5, 2), _n(21.5, 63, 2.5, 0),
			_n(24, 65, 0.5, 1), _n(24.5, 65, 0.5, 1), _n(25, 65, 0.5, 1), _n(25.5, 62, 2.5, 0),
			_n(28, 60, 2.0, 0), _na(30, 64, 2.0, 2), _n(32, 67, 2.0, 3),
			_na(34, 72, 2.0, 3), _n(34, 60, 2.0, 1),
		],
		"trombone": [
			_na(2, 43, 0.5, 0), _n(2.5, 43, 0.5, 0), _n(3, 43, 0.5, 0), _n(3.5, 39, 2.5, 1),
			_na(6, 41, 0.5, 0), _n(6.5, 41, 0.5, 0), _n(7, 41, 0.5, 0), _n(7.5, 38, 2.5, 1),
			_n(10, 48, 2.0, 2), _n(12, 43, 2.0, 0),
			_n(14, 41, 2.0, 1), _n(16, 43, 2.0, 2),
			_n(18, 43, 2.0, 0), _n(20, 48, 2.0, 2),
			_n(22, 43, 2.0, 1), _n(24, 41, 2.0, 0),
			_n(26, 43, 2.0, 2), _n(28, 48, 2.0, 1),
			_na(30, 48, 2.0, 0), _n(32, 43, 2.0, 2),
			_na(34, 48, 2.0, 0), _n(34, 55, 2.0, 3),
		],
	}

# 18. 康康舞曲 (Offenbach, D major, end_beat = 34.0)
func _build_cancan() -> Dictionary:
	return {
		"flute": [
			_na(2, 74, 0.5, 0), _n(2.5, 74, 0.5, 1), _n(3, 76, 0.5, 2), _n(3.5, 78, 0.5, 3),
			_n(4, 79, 0.5, 2), _n(4.5, 78, 0.5, 1), _n(5, 76, 0.5, 0), _n(5.5, 74, 0.5, 1),
			_na(6, 74, 1.0, 0), _n(7, 78, 0.5, 2), _n(7.5, 79, 0.5, 3),
			_n(8, 81, 0.5, 3), _n(8.5, 81, 0.5, 3), _n(9, 79, 0.5, 2), _n(9.5, 78, 0.5, 1),
			_na(10, 76, 1.0, 0), _nt(11, 76, 1.5, 2, 4), _n(12.5, 74, 0.5, 1),
			_n(13, 76, 0.5, 2), _n(13.5, 78, 0.5, 3),
			_na(14, 79, 0.5, 2), _n(14.5, 78, 0.5, 1), _n(15, 76, 0.5, 0), _n(15.5, 73, 0.5, 1),
			_n(16, 74, 1.0, 0), _ng(17, 74, 1.0, 0, 3),
			_na(18, 74, 0.5, 0), _n(18, 81, 0.5, 2), _n(18.5, 74, 0.5, 0), _n(19, 76, 0.5, 1), _n(19.5, 78, 0.5, 2),
			_n(20, 79, 0.5, 3), _n(20.5, 78, 0.5, 2), _n(21, 76, 0.5, 1), _n(21.5, 74, 0.5, 0),
			_na(22, 81, 0.5, 3), _n(22.5, 81, 0.5, 3), _n(23, 83, 0.5, 2), _n(23.5, 81, 0.5, 1),
			_n(24, 79, 0.5, 0), _n(24.5, 78, 0.5, 1), _n(25, 76, 0.5, 2), _n(25.5, 74, 0.5, 3),
			_nt(26, 79, 1.5, 2, 3), _n(27.5, 78, 0.5, 1),
			_n(28, 76, 0.5, 0), _n(28.5, 78, 0.5, 1), _n(29, 79, 0.5, 2), _n(29.5, 81, 0.5, 3),
			_na(30, 81, 0.5, 3), _n(30, 74, 0.5, 1), _n(30.5, 79, 0.5, 2), _n(31, 78, 0.5, 1), _n(31.5, 76, 0.5, 0),
			_na(32, 74, 2.0, 0), _n(32, 86, 2.0, 3),
		],
		"trumpet": [
			_na(2, 62, 1.0, 0), _n(3, 66, 1.0, 2), _n(4, 67, 1.0, 3), _n(5, 69, 1.0, 2),
			_na(6, 62, 1.0, 0), _n(7, 66, 1.0, 2), _n(8, 69, 1.0, 3), _n(9, 66, 1.0, 1),
			_n(10, 64, 1.0, 0), _nt(11, 69, 1.5, 2, 3), _n(12.5, 67, 0.5, 1),
			_n(13, 66, 1.0, 2), _n(14, 67, 1.0, 3), _n(15, 69, 1.0, 2),
			_na(16, 62, 1.0, 0), _n(17, 69, 1.0, 3),
			_na(18, 62, 1.0, 0), _n(18, 74, 1.0, 2), _n(19, 66, 1.0, 1), _n(20, 67, 1.0, 2), _n(21, 69, 1.0, 3),
			_n(22, 69, 0.5, 3), _n(22.5, 69, 0.5, 3), _n(23, 71, 0.5, 2), _n(23.5, 69, 0.5, 1),
			_n(24, 67, 1.0, 0), _n(25, 66, 1.0, 1),
			_na(26, 67, 1.0, 2), _n(27, 69, 1.0, 3), _n(28, 64, 1.0, 0), _n(29, 69, 1.0, 2),
			_na(30, 66, 1.0, 1), _n(31, 64, 1.0, 0),
			_na(32, 62, 2.0, 0), _n(32, 74, 2.0, 3),
		],
		"violin": [
			_na(2, 62, 0.5, 0), _n(2.5, 69, 0.5, 2), _n(3, 66, 0.5, 1), _n(3.5, 69, 0.5, 2),
			_n(4, 67, 0.5, 3), _n(4.5, 69, 0.5, 2), _n(5, 64, 0.5, 0), _n(5.5, 69, 0.5, 2),
			_na(6, 62, 0.5, 0), _n(6.5, 69, 0.5, 2), _n(7, 66, 0.5, 1), _n(7.5, 69, 0.5, 2),
			_n(8, 69, 0.5, 3), _n(8.5, 66, 0.5, 1), _n(9, 67, 0.5, 2), _n(9.5, 69, 0.5, 3),
			_na(10, 64, 0.5, 0), _n(10.5, 69, 0.5, 2), _n(11, 64, 0.5, 0), _n(11.5, 69, 0.5, 2),
			_n(12, 64, 0.5, 0), _n(12.5, 69, 0.5, 2), _n(13, 66, 0.5, 1), _n(13.5, 69, 0.5, 2),
			_n(14, 67, 0.5, 3), _n(14.5, 66, 0.5, 1), _n(15, 64, 0.5, 0), _n(15.5, 61, 0.5, 1),
			_ng(16, 62, 1.0, 0, 3), _n(17, 74, 1.0, 3),
			_na(18, 74, 0.5, 0), _n(18, 66, 0.5, 2), _n(18.5, 74, 0.5, 0), _n(19, 76, 0.5, 1), _n(19.5, 78, 0.5, 2),
			_n(20, 79, 0.5, 3), _n(20.5, 78, 0.5, 2), _n(21, 76, 0.5, 1), _n(21.5, 74, 0.5, 0),
			_na(22, 69, 0.5, 3), _n(22.5, 69, 0.5, 3), _n(23, 71, 0.5, 2), _n(23.5, 69, 0.5, 1),
			_n(24, 67, 0.5, 0), _n(24.5, 66, 0.5, 1), _n(25, 64, 0.5, 2), _n(25.5, 62, 0.5, 3),
			_ng(26, 79, 1.0, 3, 0), _n(27, 67, 1.0, 0),
			_n(28, 64, 0.5, 0), _n(28.5, 66, 0.5, 1), _n(29, 67, 0.5, 2), _n(29.5, 69, 0.5, 3),
			_na(30, 74, 1.0, 2), _n(31, 69, 1.0, 1),
			_na(32, 62, 2.0, 0), _n(32, 74, 2.0, 3),
		],
		"drum_kit": [
			_na(2, 36, 0.5, 0), _n(2.5, 42, 0.5, 2), _n(3, 38, 0.5, 1), _n(3.5, 42, 0.5, 2),
			_n(4, 36, 0.5, 0), _n(4.5, 42, 0.5, 2), _n(5, 38, 0.5, 1), _n(5.5, 42, 0.5, 2),
			_na(6, 36, 0.5, 0), _n(6.5, 42, 0.5, 2), _n(7, 38, 0.5, 1), _n(7.5, 42, 0.5, 2),
			_n(8, 36, 0.5, 0), _n(8.5, 42, 0.5, 2), _n(9, 38, 0.5, 1), _n(9.5, 49, 0.5, 3),
			_n(10, 36, 0.5, 0), _n(10.5, 42, 0.5, 2), _n(11, 38, 0.5, 1), _n(11.5, 38, 0.5, 1),
			_n(12, 36, 0.5, 0), _n(12.5, 42, 0.5, 2), _n(13, 38, 0.5, 1), _n(13.5, 42, 0.5, 2),
			_n(14, 36, 0.5, 0), _n(14.5, 42, 0.5, 2), _n(15, 38, 0.5, 1), _n(15.5, 42, 0.5, 2),
			_na(16, 49, 1.0, 3), _n(17, 38, 1.0, 1),
			_na(18, 36, 0.5, 0), _n(18.5, 42, 0.5, 2), _n(19, 38, 0.5, 1), _n(19.5, 42, 0.5, 2),
			_n(20, 36, 0.5, 0), _n(20.5, 42, 0.5, 2), _n(21, 38, 0.5, 1), _n(21.5, 42, 0.5, 2),
			_na(22, 36, 0.5, 0), _n(22.5, 42, 0.5, 2), _n(23, 38, 0.5, 1), _n(23.5, 42, 0.5, 2),
			_n(24, 36, 0.5, 0), _n(24.5, 42, 0.5, 2), _n(25, 38, 0.5, 1), _n(25.5, 49, 0.5, 3),
			_n(26, 36, 0.5, 0), _n(26.5, 42, 0.5, 2), _n(27, 38, 0.5, 1), _n(27.5, 42, 0.5, 2),
			_n(28, 36, 0.5, 0), _n(28.5, 42, 0.5, 2), _n(29, 38, 0.5, 1), _n(29.5, 38, 0.5, 1),
			_na(30, 36, 0.5, 0), _n(30.5, 38, 0.5, 1), _n(31, 38, 0.5, 1), _n(31.5, 49, 0.5, 3),
			_na(32, 36, 2.0, 0), _n(32, 49, 2.0, 3),
		],
	}

# 19. 梁祝 (Butterfly Lovers, G major pentatonic, end_beat = 34.0)
func _build_butterfly() -> Dictionary:
	return {
		"violin": [
			_na(2, 67, 2.0, 0), _n(4, 71, 1.0, 1), _n(5, 74, 1.0, 2),
			_na(6, 76, 1.5, 3), _n(7.5, 79, 0.5, 3), _n(8, 74, 2.0, 2),
			_n(10, 71, 1.0, 1), _n(11, 74, 1.0, 2), _n(12, 67, 1.0, 0), _n(13, 69, 1.0, 1),
			_na(14, 71, 2.0, 2), _nt(16, 69, 2.0, 1, 3),
			_na(18, 74, 1.0, 2), _n(18, 67, 1.0, 0), _n(19, 76, 1.0, 3), _ng(20, 79, 1.0, 3, 0), _n(21, 74, 1.0, 2),
			_n(22, 71, 1.0, 1), _n(23, 69, 1.0, 0), _n(24, 67, 2.0, 1),
			_na(26, 69, 1.0, 1), _n(27, 71, 1.0, 2), _n(28, 74, 1.0, 3), _n(29, 71, 1.0, 2),
			_n(30, 69, 1.0, 1), _n(31, 67, 1.0, 0),
			_na(32, 67, 2.0, 0), _n(32, 79, 2.0, 3),
		],
		"erhu": [
			_na(2, 67, 2.0, 0), _n(4, 69, 1.0, 1), _n(5, 71, 1.0, 2),
			_n(6, 74, 2.0, 3), _n(8, 71, 2.0, 2),
			_n(10, 67, 2.0, 0), _n(12, 64, 2.0, 1),
			_na(14, 67, 2.0, 0), _n(16, 62, 2.0, 2),
			_na(18, 71, 2.0, 2), _n(18, 64, 2.0, 0), _n(20, 74, 2.0, 3),
			_n(22, 69, 2.0, 1), _n(24, 67, 2.0, 0),
			_nt(26, 69, 2.0, 1, 3), _n(28, 71, 2.0, 2),
			_n(30, 69, 1.0, 1), _n(31, 64, 1.0, 0),
			_na(32, 67, 2.0, 0), _n(32, 74, 2.0, 2),
		],
		"guzheng": [
			_ng(2, 55, 1.0, 0, 3), _n(3, 62, 1.0, 1), _n(4, 67, 1.0, 2), _n(5, 71, 1.0, 3),
			_na(6, 60, 1.0, 0), _n(7, 67, 1.0, 2), _n(8, 62, 1.0, 1), _n(9, 67, 1.0, 2),
			_n(10, 55, 1.0, 0), _n(11, 62, 1.0, 1), _n(12, 57, 1.0, 2), _n(13, 64, 1.0, 3),
			_ng(14, 59, 1.0, 3, 0), _n(15, 67, 1.0, 1), _n(16, 62, 1.0, 2), _n(17, 69, 1.0, 3),
			_na(18, 55, 1.0, 0), _n(18, 67, 1.0, 2), _n(19, 62, 1.0, 1), _ng(20, 60, 1.0, 0, 3), _n(21, 67, 1.0, 2),
			_n(22, 59, 1.0, 1), _n(23, 62, 1.0, 2), _n(24, 55, 2.0, 0),
			_na(26, 57, 1.0, 0), _n(27, 64, 1.0, 1), _n(28, 67, 1.0, 2), _n(29, 71, 1.0, 3),
			_n(30, 62, 1.0, 1), _n(31, 67, 1.0, 2),
			_na(32, 55, 2.0, 0), _n(32, 67, 2.0, 3),
		],
		"flute": [
			_n(2, 74, 2.0, 2), _n(4, 71, 2.0, 1),
			_n(6, 76, 2.0, 3), _n(8, 74, 2.0, 2),
			_n(10, 71, 2.0, 1), _n(12, 69, 2.0, 0),
			_na(14, 71, 2.0, 2), _n(16, 69, 2.0, 1),
			_nt(18, 74, 2.0, 2, 3), _n(20, 79, 2.0, 3),
			_n(22, 76, 2.0, 2), _n(24, 74, 2.0, 1),
			_n(26, 71, 2.0, 0), _n(28, 74, 2.0, 2),
			_n(30, 71, 1.0, 1), _n(31, 69, 1.0, 0),
			_na(32, 67, 2.0, 0), _n(32, 79, 2.0, 3),
		],
	}

# 20. 匈牙利舞曲第五号 (Brahms, G minor, end_beat = 34.0)
func _build_hungarian() -> Dictionary:
	return {
		"violin": [
			_na(2, 62, 1.0, 0), _n(3, 67, 0.5, 2), _n(3.5, 70, 0.5, 3),
			_n(4, 74, 1.5, 3), _n(5.5, 72, 0.5, 2),
			_na(6, 70, 0.5, 1), _n(6.5, 69, 0.5, 0), _n(7, 67, 1.0, 1),
			_n(8, 69, 0.5, 2), _n(8.5, 67, 0.5, 1), _n(9, 66, 1.0, 0),
			_nt(10, 70, 1.5, 3, 4), _n(11.5, 69, 0.5, 2),
			_n(12, 67, 1.0, 1), _n(13, 62, 1.0, 0),
			_na(14, 74, 0.5, 3), _n(14.5, 72, 0.5, 2), _n(15, 70, 0.5, 1), _n(15.5, 69, 0.5, 0),
			_ng(16, 67, 1.0, 0, 3), _n(17, 79, 1.0, 3),
			_na(18, 79, 0.5, 3), _n(18, 70, 0.5, 1), _n(18.5, 79, 0.5, 3), _n(19, 77, 0.5, 2), _n(19.5, 75, 0.5, 1),
			_n(20, 74, 0.5, 0), _n(20.5, 75, 0.5, 1), _n(21, 74, 0.5, 0), _n(21.5, 72, 0.5, 2),
			_na(22, 70, 0.5, 1), _n(22.5, 74, 0.5, 3), _n(23, 72, 0.5, 2), _n(23.5, 70, 0.5, 1),
			_n(24, 69, 1.0, 0), _nt(25, 74, 1.5, 3, 4), _n(26.5, 72, 0.5, 2),
			_n(27, 70, 0.5, 1), _n(27.5, 69, 0.5, 0),
			_ng(28, 67, 1.0, 0, 3), _n(29, 74, 1.0, 3),
			_na(30, 79, 0.5, 3), _n(30, 67, 0.5, 1), _n(30.5, 77, 0.5, 2), _n(31, 74, 0.5, 1), _n(31.5, 70, 0.5, 0),
			_na(32, 67, 2.0, 0), _n(32, 79, 2.0, 3),
		],
		"clarinet": [
			_na(2, 62, 1.0, 0), _n(3, 67, 1.0, 2), _n(4, 70, 1.0, 3), _n(5, 69, 1.0, 2),
			_n(6, 67, 1.0, 1), _n(7, 62, 1.0, 0), _n(8, 66, 1.0, 1), _n(9, 69, 1.0, 2),
			_na(10, 70, 1.0, 3), _n(11, 67, 1.0, 1), _n(12, 62, 1.0, 0), _n(13, 66, 1.0, 1),
			_n(14, 67, 1.0, 2), _n(15, 70, 1.0, 3), _nt(16, 69, 2.0, 2, 3),
			_na(18, 70, 1.0, 3), _n(18, 62, 1.0, 1), _n(19, 69, 1.0, 2), _n(20, 67, 1.0, 1), _n(21, 66, 1.0, 0),
			_n(22, 67, 1.0, 1), _n(23, 70, 1.0, 3), _n(24, 69, 1.0, 2), _n(25, 66, 1.0, 0),
			_n(26, 67, 1.0, 1), _n(27, 70, 1.0, 3), _n(28, 74, 1.0, 3), _n(29, 69, 1.0, 2),
			_na(30, 67, 1.0, 1), _n(31, 66, 1.0, 0),
			_na(32, 67, 2.0, 1), _n(32, 74, 2.0, 3),
		],
		"piano": [
			_na(2, 55, 1.0, 0), _n(2, 67, 1.0, 2), _n(3, 62, 1.0, 1), _n(4, 55, 1.0, 0), _n(5, 62, 1.0, 1),
			_n(6, 55, 1.0, 0), _n(7, 62, 1.0, 1), _n(8, 50, 1.0, 0), _n(9, 57, 1.0, 2),
			_na(10, 55, 1.0, 0), _n(11, 62, 1.0, 1), _n(12, 50, 1.0, 0), _n(13, 57, 1.0, 2),
			_ng(14, 55, 1.0, 0, 3), _n(15, 67, 1.0, 3), _n(16, 50, 1.0, 0), _n(17, 57, 1.0, 2),
			_na(18, 55, 1.0, 0), _n(18, 67, 1.0, 2), _n(19, 62, 1.0, 1), _n(20, 58, 1.0, 2), _n(21, 62, 1.0, 1),
			_n(22, 55, 1.0, 0), _n(23, 62, 1.0, 1), _n(24, 50, 1.0, 0), _n(25, 57, 1.0, 2),
			_ng(26, 55, 1.0, 0, 3), _n(27, 67, 1.0, 3), _n(28, 50, 1.0, 0), _n(29, 57, 1.0, 2),
			_na(30, 55, 1.0, 0), _n(31, 62, 1.0, 1),
			_na(32, 55, 2.0, 0), _n(32, 67, 2.0, 3),
		],
		"cello": [
			_na(2, 43, 2.0, 0), _n(4, 46, 2.0, 1),
			_n(6, 50, 2.0, 2), _n(8, 45, 2.0, 1),
			_na(10, 43, 2.0, 0), _n(12, 42, 2.0, 0),
			_n(14, 43, 2.0, 1), _n(16, 50, 2.0, 2),
			_na(18, 43, 2.0, 0), _n(18, 50, 2.0, 2), _n(20, 46, 2.0, 1),
			_n(22, 43, 2.0, 0), _n(24, 50, 2.0, 2),
			_n(26, 43, 2.0, 1), _n(28, 50, 2.0, 2),
			_na(30, 43, 2.0, 0),
			_na(32, 43, 2.0, 0), _n(32, 55, 2.0, 3),
		],
		"snare_drum": [
			_na(2, 38, 0.5, 0), _n(2.5, 39, 0.5, 1), _n(3, 38, 0.5, 2), _n(3.5, 38, 0.5, 3),
			_n(4, 40, 1.0, 1), _n(5, 38, 1.0, 0),
			_n(6, 38, 0.5, 0), _n(6.5, 39, 0.5, 1), _n(7, 38, 0.5, 2), _n(7.5, 38, 0.5, 3),
			_n(8, 41, 2.0, 2),
			_na(10, 40, 1.0, 0), _n(11, 38, 0.5, 1), _n(11.5, 38, 0.5, 2),
			_n(12, 40, 1.0, 3), _n(13, 38, 1.0, 1),
			_n(14, 38, 0.5, 0), _n(14.5, 38, 0.5, 1), _n(15, 39, 0.5, 2), _n(15.5, 39, 0.5, 3),
			_n(16, 41, 2.0, 0),
			_na(18, 40, 0.5, 0), _n(18.5, 38, 0.5, 1), _n(19, 39, 0.5, 2), _n(19.5, 38, 0.5, 3),
			_n(20, 40, 1.0, 1), _n(21, 38, 1.0, 2),
			_n(22, 38, 0.5, 0), _n(22.5, 39, 0.5, 1), _n(23, 38, 0.5, 2), _n(23.5, 38, 0.5, 3),
			_n(24, 41, 2.0, 2),
			_na(26, 40, 1.0, 0), _n(27, 38, 0.5, 1), _n(27.5, 38, 0.5, 2),
			_n(28, 40, 1.0, 3), _n(29, 38, 1.0, 1),
			_na(30, 38, 0.5, 0), _n(30.5, 38, 0.5, 1), _n(31, 40, 0.5, 2), _n(31.5, 40, 0.5, 3),
			_na(32, 41, 2.0, 1),
		],
	}

func get_score(level_id: String, inst: String) -> Array:
	var piece: Dictionary = piece_scores.get(level_id, {})
	return piece.get(inst, [])

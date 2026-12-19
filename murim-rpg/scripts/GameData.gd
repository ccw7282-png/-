class_name GameData
extends RefCounted
## 무림전기: 혈풍 — 게임 데이터 / 밸런스 / 아이템 정의

const RARITY_NAMES := ["일반", "고급", "희귀", "영웅"]
const RARITY_COLORS := [Color(0.80, 0.80, 0.78), Color(0.45, 0.88, 0.52), Color(0.42, 0.68, 1.0), Color(1.0, 0.72, 0.25)]
const SLOT_NAMES := {"weapon": "무기", "armor": "갑옷", "ring": "반지"}
const SLOT_ICONS := {
	"weapon": "res://assets/img/eq_sword.png",
	"armor": "res://assets/img/eq_armor.png",
	"ring": "res://assets/img/eq_ring.png",
}
const ITEM_NAMES := {
	"weapon": ["무명 철검", "청강도", "혈풍 언월도", "천마 참월도"],
	"armor": ["무명 도복", "흑철 갑주", "청룡 운갑", "혈마 귀갑"],
	"ring": ["구리 반지", "옥혈 반지", "청옥 호반지", "혈염 마반지"],
}
const CLASS_ORDER := ["musa", "sulsa", "dosa"]

const CLASSES := {
	"musa": {
		"name": "무사", "title": "정통 근접 검객", "weapon_kind": "검",
		"sprite": "res://assets/img/char_musa.png",
		"color": Color(0.86, 0.28, 0.24),
		"desc": "높은 체력과 방어력으로 전열을 지키는\n정통 무협 검객. 3연참과 회전참으로\n포위된 적도 베어 넘긴다.",
		"hp": 250.0, "mp": 70.0, "atk": 24.0, "def": 12.0, "spd": 232.0, "crit": 0.08,
		"g_hp": 27.0, "g_mp": 5.0, "g_atk": 4.2, "g_def": 2.2, "g_crit": 0.0,
		"atk_kind": "melee", "atk_range": 132.0, "atk_cd": 0.46, "atk_mult": 1.0,
		"stat_bars": [0.95, 0.55, 0.9, 0.6],
		"skills": [
			{"id": "slash3", "name": "3연참", "desc": "전방을 세 번 빠르게 베어낸다", "icon": "res://assets/img/icon_3yeon.png", "cd": 5.0, "mp": 14.0, "kind": "melee_multi", "mult": 0.95, "hits": 3, "range": 155.0, "arc": 115.0},
			{"id": "spin", "name": "회전참", "desc": "몸을 회전시켜 주위의 적을 쓸어버린다", "icon": "res://assets/img/icon_hoijeon.png", "cd": 8.0, "mp": 22.0, "kind": "aoe_self", "mult": 2.0, "radius": 195.0},
			{"id": "dash", "name": "무쌍돌진", "desc": "전방으로 돌진해 경로의 적을 강타한다", "icon": "res://assets/img/icon_doljin.png", "cd": 14.0, "mp": 34.0, "kind": "dash", "mult": 3.0, "range": 360.0, "width": 130.0},
		],
	},
	"sulsa": {
		"name": "술사", "title": "화염·뇌전 술법사", "weapon_kind": "법력",
		"sprite": "res://assets/img/char_sulsa.png",
		"color": Color(0.62, 0.36, 0.92),
		"desc": "화염과 뇌전을 다루는 원거리 술법사.\n가장 높은 공격력을 지녔지만\n체력이 낮아 거리 조절이 중요하다.",
		"hp": 155.0, "mp": 135.0, "atk": 32.0, "def": 6.0, "spd": 218.0, "crit": 0.10,
		"g_hp": 15.0, "g_mp": 14.0, "g_atk": 5.4, "g_def": 1.1, "g_crit": 0.0,
		"atk_kind": "ranged", "atk_range": 440.0, "atk_cd": 0.6, "atk_mult": 1.0,
		"stat_bars": [0.45, 1.0, 0.3, 0.55],
		"skills": [
			{"id": "fireball", "name": "화염구", "desc": "불덩이를 발사해 폭발시킨다", "icon": "res://assets/img/icon_fireball.png", "cd": 3.0, "mp": 12.0, "kind": "proj_aoe", "mult": 1.8, "radius": 100.0, "speed": 760.0, "range": 480.0},
			{"id": "lightning", "name": "낙뢰", "desc": "적 3명에게 벼락을 내리친다", "icon": "res://assets/img/icon_lightning.png", "cd": 7.0, "mp": 24.0, "kind": "chain_strike", "mult": 2.3, "count": 3, "range": 520.0},
			{"id": "inferno", "name": "천지폭염", "desc": "지면에서 불기둥이 솟구쳐 4번 타격한다", "icon": "res://assets/img/icon_inferno.png", "cd": 18.0, "mp": 48.0, "kind": "field", "mult": 1.1, "radius": 265.0, "pulses": 4},
		],
	},
	"dosa": {
		"name": "도사", "title": "부적·치유 도술사", "weapon_kind": "부적",
		"sprite": "res://assets/img/char_dosa.png",
		"color": Color(0.30, 0.78, 0.62),
		"desc": "부적으로 영혼을 베고 회생술로 자신을\n치유하는 안정형 원거리 도사.\n꾸준한 사냥에 가장 강하다.",
		"hp": 190.0, "mp": 115.0, "atk": 26.0, "def": 9.0, "spd": 226.0, "crit": 0.08,
		"g_hp": 19.0, "g_mp": 11.0, "g_atk": 4.4, "g_def": 1.6, "g_crit": 0.0,
		"atk_kind": "ranged", "atk_range": 410.0, "atk_cd": 0.55, "atk_mult": 1.0,
		"stat_bars": [0.65, 0.75, 0.55, 0.7],
		"skills": [
			{"id": "talisman", "name": "령부", "desc": "추적하는 부적 3장을 날린다", "icon": "res://assets/img/icon_talisman.png", "cd": 3.0, "mp": 10.0, "kind": "multi_proj", "mult": 1.35, "count": 3, "speed": 640.0, "range": 470.0},
			{"id": "heal", "name": "회생술", "desc": "최대 체력의 35%를 회복한다", "icon": "res://assets/img/icon_heal.png", "cd": 15.0, "mp": 28.0, "kind": "heal", "pct": 0.35},
			{"id": "soulsword", "name": "영혼검진", "desc": "전방으로 거대한 검기를 날린다", "icon": "res://assets/img/icon_soulsword.png", "cd": 9.0, "mp": 26.0, "kind": "wave", "mult": 2.6, "range": 430.0, "width": 160.0},
		],
	},
}

const MONSTERS := {
	"boar": {
		"name": "요괴 멧돼지", "sprite": "res://assets/img/mon_boar.png",
		"hp": 62.0, "atk": 12.0, "def": 2.0, "spd": 96.0, "exp": 14.0, "gold": [5, 11],
		"aggro": 300.0, "atk_range": 72.0, "atk_cd": 1.35, "height": 122.0, "shadow": 60.0, "tint": Color(1, 1, 1),
	},
	"bandit": {
		"name": "흑풍 산적", "sprite": "res://assets/img/mon_bandit.png",
		"hp": 95.0, "atk": 17.0, "def": 4.0, "spd": 132.0, "exp": 22.0, "gold": [8, 18],
		"aggro": 340.0, "atk_range": 82.0, "atk_cd": 1.15, "height": 140.0, "shadow": 46.0, "tint": Color(1, 1, 1),
	},
	"spider": {
		"name": "독혈 거미", "sprite": "res://assets/img/mon_spider.png",
		"hp": 76.0, "atk": 15.0, "def": 3.0, "spd": 118.0, "exp": 18.0, "gold": [6, 15],
		"aggro": 310.0, "atk_range": 78.0, "atk_cd": 1.25, "height": 106.0, "shadow": 62.0, "tint": Color(1, 1, 1),
	},
	"boss": {
		"name": "혈마거인", "sprite": "res://assets/img/mon_boss.png",
		"hp": 1250.0, "atk": 32.0, "def": 10.0, "spd": 88.0, "exp": 320.0, "gold": [140, 240],
		"aggro": 900.0, "atk_range": 135.0, "atk_cd": 1.6, "height": 300.0, "shadow": 120.0, "tint": Color(1, 1, 1),
		"is_boss": true,
	},
}

# 구역별 몬스터 배치 (월드 좌표, 1920x1080)
const SPAWN_ZONES := [
	{"kind": "boar", "center": Vector2(520, 760), "radius": 170.0, "max": 3},
	{"kind": "spider", "center": Vector2(1180, 560), "radius": 190.0, "max": 3},
	{"kind": "bandit", "center": Vector2(1480, 780), "radius": 200.0, "max": 3},
	{"kind": "bandit", "center": Vector2(760, 620), "radius": 150.0, "max": 2},
]

const WORLD_SIZE := Vector2(1920, 1080)
# 플레이 가능 영역 (배경의 성채 마당)
const PLAY_RECT := Rect2(230, 470, 1560, 500)

## 원터치 가이드 퀘스트 (초반 1~20레벨 속행 루프). 마지막 항목은 무한 반복.
## type: kill(몬스터 처치) / equip(장비 1개 이상 장착)
## target: kill 퀘스트의 대상 몬스터 kind — "*"는 아무 몬스터, "boss"는 필드 보스
const QUESTS := [
	{
		"title": "초입 수련", "type": "kill", "target": "boar", "target_name": "요괴 멧돼지", "need": 5,
		"desc": "요괴 멧돼지 5마리 처치",
		"gold": 100, "exp": 60, "hp_pot": 0, "mp_pot": 0,
		"items": [{"slot": "weapon", "rarity": 1, "ilvl": 3}],
	},
	{
		"title": "장비 갖추기", "type": "equip", "target": "", "target_name": "가방", "need": 1,
		"desc": "가방에서 장비 1개 이상 장착",
		"gold": 120, "exp": 80, "hp_pot": 5, "mp_pot": 0,
		"items": [],
	},
	{
		"title": "거미 소굴 정리", "type": "kill", "target": "spider", "target_name": "독혈 거미", "need": 8,
		"desc": "독혈 거미 8마리 처치",
		"gold": 180, "exp": 140, "hp_pot": 0, "mp_pot": 0,
		"items": [{"slot": "armor", "rarity": 1, "ilvl": 5}],
	},
	{
		"title": "흑풍 산적 토벌", "type": "kill", "target": "bandit", "target_name": "흑풍 산적", "need": 10,
		"desc": "흑풍 산적 10마리 처치",
		"gold": 300, "exp": 240, "hp_pot": 0, "mp_pot": 0,
		"items": [{"slot": "ring", "rarity": 2, "ilvl": 7}],
	},
	{
		"title": "고성의 위협", "type": "kill", "target": "boss", "target_name": "혈마거인", "need": 1,
		"desc": "필드 보스 혈마거인 1회 처치",
		"gold": 800, "exp": 500, "hp_pot": 0, "mp_pot": 0,
		"items": [{"slot": "weapon", "rarity": 3, "ilvl": 10}],
	},
	{
		"title": "무림 정예 토벌", "type": "kill", "target": "*", "target_name": "아무 몬스터", "need": 15,
		"desc": "아무 몬스터 15마리 처치", "repeat": true,
		"gold": 250, "exp": 200, "hp_pot": 0, "mp_pot": 0,
		"items": [],
	},
]
const QUEST_MAIN_COUNT := 5

static func class_def(id: String) -> Dictionary:
	return CLASSES.get(id, CLASSES["musa"])

## 레벨업 필요 경험치 — 퀘스트를 따라가면 5~10분 내 Lv.10 이상에 도달하도록 v0.2.0에서 완만하게 조율.
static func exp_needed(level: int) -> int:
	return int(80 + level * level * 30 + level * 36)

## 퀘스트 보상 아이템 표시용 이름 목록 (예: "[고급] 청강도")
static func quest_reward_item_names(q: Dictionary) -> Array:
	var out: Array = []
	for it in q.get("items", []):
		var r: int = clampi(int(it.get("rarity", 0)), 0, 3)
		var slot: String = str(it.get("slot", "weapon"))
		out.append("[%s] %s" % [RARITY_NAMES[r], ITEM_NAMES[slot][r]])
	return out

static func base_stats(class_id: String, level: int) -> Dictionary:
	var c: Dictionary = class_def(class_id)
	var lv := float(level - 1)
	return {
		"max_hp": c["hp"] + c["g_hp"] * lv,
		"max_mp": c["mp"] + c["g_mp"] * lv,
		"atk": c["atk"] + c["g_atk"] * lv,
		"def": c["def"] + c["g_def"] * lv,
		"spd": c["spd"],
		"crit": c["crit"] + c["g_crit"] * lv,
	}

static func item_power(it: Dictionary) -> float:
	if it == null or it.is_empty():
		return 0.0
	return float(it.get("atk", 0)) * 3.0 + float(it.get("def", 0)) * 2.0 + float(it.get("hp", 0)) * 0.3 + float(it.get("crit", 0)) * 4.0

static func make_item(slot: String, rarity: int, ilvl: int) -> Dictionary:
	rarity = clampi(rarity, 0, 3)
	ilvl = maxi(ilvl, 1)
	var it := {"slot": slot, "rarity": rarity, "ilvl": ilvl, "name": ITEM_NAMES[slot][rarity], "atk": 0, "def": 0, "hp": 0, "crit": 0}
	var rv := 0.85 + randf() * 0.3
	if slot == "weapon":
		it["atk"] = int(round(([6.0, 11.0, 18.0, 28.0][rarity] + ilvl * [1.2, 1.7, 2.3, 3.0][rarity]) * rv))
	elif slot == "armor":
		it["def"] = int(round(([5.0, 8.0, 12.0, 18.0][rarity] + ilvl * [0.8, 1.2, 1.7, 2.3][rarity]) * rv))
		it["hp"] = int(round(([25.0, 45.0, 75.0, 120.0][rarity] + ilvl * [5.0, 8.0, 12.0, 18.0][rarity]) * rv))
	else:
		it["atk"] = int(round(([2.0, 4.0, 7.0, 11.0][rarity] + ilvl * [0.4, 0.7, 1.0, 1.4][rarity]) * rv))
		it["hp"] = int(round(([15.0, 30.0, 50.0, 80.0][rarity] + ilvl * [3.0, 5.0, 8.0, 12.0][rarity]) * rv))
		it["crit"] = [2, 4, 6, 9][rarity]
	it["price"] = int(round([14.0, 40.0, 100.0, 240.0][rarity] * (1.0 + ilvl * 0.18)))
	return it

static func roll_item(ilvl: int, bonus: float = 0.0) -> Dictionary:
	var slots := ["weapon", "armor", "ring"]
	var slot: String = slots[randi() % 3]
	var r := randf() + bonus
	var rarity := 0
	if r > 0.96: rarity = 3
	elif r > 0.82: rarity = 2
	elif r > 0.55: rarity = 1
	return make_item(slot, rarity, ilvl)

static func item_summary(it: Dictionary) -> String:
	var parts: Array = []
	if int(it.get("atk", 0)) > 0: parts.append("공격 +%d" % int(it["atk"]))
	if int(it.get("def", 0)) > 0: parts.append("방어 +%d" % int(it["def"]))
	if int(it.get("hp", 0)) > 0: parts.append("체력 +%d" % int(it["hp"]))
	if int(it.get("crit", 0)) > 0: parts.append("치명 +%d%%" % int(it["crit"]))
	return "  ".join(parts)

static func new_save(class_id: String) -> Dictionary:
	return {
		"ver": 2, "class": class_id, "level": 1, "exp": 0, "gold": 120,
		"hp_pot": 5, "mp_pot": 3,
		"equipped": {"weapon": null, "armor": null, "ring": null},
		"inventory": [],
		"kills": 0, "boss_kills": 0, "playtime": 0.0,
		"hp": -1.0, "mp": -1.0,
		"quest_idx": 0, "quest_prog": 0,
	}

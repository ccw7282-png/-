class_name GameData
extends RefCounted
## 도깨비전: 여명록 — 게임 데이터 / 밸런스 / 정의 (100% 오리지널 한국 설화 세계관)

const GAME_TITLE := "도깨비전: 여명록"
const VERSION := "1.0.0"
const IMG := "res://assets/img/"
const SAVE_VER := 10
const MAX_LEVEL := 150

# 재화 3각 순환: 엽전(필드 사냥 → 강화) · 금전(보스·문파·비경·거래소) · 돌파석(비경·분해 → 개방·돌파)
const CUR_FIELD := "엽전"
const CUR_COIN := "금전"

const RARITY_NAMES := ["일반", "고급", "희귀", "영웅", "전설", "신화"]
const RARITY_COLORS := [Color(0.80, 0.80, 0.78), Color(0.45, 0.88, 0.52), Color(0.42, 0.68, 1.0), Color(1.0, 0.72, 0.25), Color(1.0, 0.36, 0.32), Color(0.96, 0.42, 0.96)]
# v0.8.0 — 신화 등급 전용 적금/보라빛 프레임 색
const MYTH_RARITY := 5
const MYTH_FRAME_PURPLE := Color(0.86, 0.36, 1.0)
const MYTH_FRAME_GOLD := Color(1.0, 0.82, 0.38)

# ---------------- 4계열 (무직업 자유 스킬 덱) ----------------
const FAMILY_ORDER := ["fire", "wind", "curse", "guard"]
const FAMILIES := {
	"fire": {"name": "화력", "desc": "불 · 폭발", "color": Color(1.0, 0.48, 0.22), "ult_id": "ult_fire"},
	"wind": {"name": "질풍", "desc": "연타 · 이동", "color": Color(0.38, 0.95, 0.62), "ult_id": "ult_wind"},
	"curse": {"name": "주술", "desc": "제어 · 번개", "color": Color(0.72, 0.52, 1.0), "ult_id": "ult_thunder"},
	"guard": {"name": "수호", "desc": "회복 · 방어", "color": Color(1.0, 0.85, 0.42), "ult_id": "ult_guard"},
}

const DECK_SIZE := 5
const MAX_DECK := 6
const SYNERGY_NEED := 3

const STATUS_NAMES := {"burn": "화상", "shock": "감전", "bind": "속박", "curse": "저주", "mark": "표식", "bleed": "출혈"}
const STATUS_COLORS := {"burn": Color(1.0, 0.5, 0.2), "shock": Color(0.78, 0.62, 1.0), "bind": Color(0.55, 0.9, 1.0), "curse": Color(0.85, 0.35, 0.9), "mark": Color(1.0, 0.84, 0.32), "bleed": Color(0.92, 0.18, 0.22)}
## v0.7.0 — 상태이상 스택 (표식 3 · 출혈 5 · 화상 3 · 감전 2)
const STATUS_MAX_STACKS := {"mark": 3, "bleed": 5, "burn": 3, "shock": 2}
const STATUS_ICON_CHARS := {"mark": "표", "burn": "화", "shock": "감", "bleed": "출"}
## v0.7.0 — 상태이상 연계 폭발 콤보 (원작 핵심: 표식·출혈·화상·감전)
## a + b 조합이 모두 걸린 적에게 새 상태이상을 부여하면 두 상태이상을 소모하고 콤보가 폭발한다.
const STATUS_COMBOS := [
	{"id": "upfire", "a": "mark", "b": "burn", "name": "업화 폭발", "mult": 2.4, "radius": 3.0, "color": Color(1.0, 0.46, 0.14), "desc": "표식 + 화상 → 주위 3m 업화 폭발"},
	{"id": "bloodthunder", "a": "shock", "b": "bleed", "name": "혈뢰 연쇄", "mult": 2.1, "radius": 3.6, "chain": 4, "color": Color(0.86, 0.28, 0.62), "desc": "감전 + 출혈 → 최대 4명 혈뢰 연쇄"},
	{"id": "thunderflame", "a": "burn", "b": "shock", "name": "뇌염 충격", "mult": 2.6, "radius": 2.4, "stun": 1.2, "color": Color(0.72, 0.52, 1.0), "desc": "화상 + 감전 → 뇌염 충격 + 기절"},
	{"id": "bloodmark", "a": "mark", "b": "bleed", "name": "혈인 참격", "mult": 2.0, "radius": 2.2, "color": Color(0.95, 0.22, 0.2), "desc": "표식 + 출혈 → 혈인 참격"},
]

static func status_combo_for(sa: String, sb: String) -> Dictionary:
	for c in STATUS_COMBOS:
		if (str(c["a"]) == sa and str(c["b"]) == sb) or (str(c["a"]) == sb and str(c["b"]) == sa):
			return c
	return {}

static func status_combo_by_id(id: String) -> Dictionary:
	for c in STATUS_COMBOS:
		if str(c["id"]) == id:
			return c
	return {}

const SKILLS := {
	# ---- 화력 (불·폭발) ----
	"fireball": {"name": "화염구", "fam": "fire", "icon": "sk_fireball.png", "cd": 2.6, "mp": 10.0, "kind": "proj_aoe",
		"desc": "불덩이를 발사해 폭발. 적중 시 [화상]",
		"mult": 1.9, "radius": 2.2, "speed": 15.0, "range": 11.0, "status": "burn", "status_t": 4.0},
	"fireburst": {"name": "불꽃폭발", "fam": "fire", "icon": "sk_fireburst.png", "cd": 6.0, "mp": 22.0, "kind": "aoe_self",
		"desc": "주위 3.6m를 불길로 폭발시킨다. [화상] 부여",
		"mult": 2.15, "radius": 3.6, "status": "burn", "status_t": 4.0},
	"fireblade": {"name": "화염참", "fam": "fire", "icon": "sk_fireblade.png", "cd": 4.0, "mp": 16.0, "kind": "melee_multi",
		"desc": "전방을 불꽃 검기로 2번 베어낸다. [화상] 부여",
		"mult": 1.45, "hits": 2, "range": 4.4, "arc": 125.0, "status": "burn", "status_t": 4.0},
	"meteor": {"name": "유성낙하", "fam": "fire", "icon": "sk_meteor.png", "cd": 10.0, "mp": 36.0, "kind": "field",
		"desc": "하늘에서 유성이 떨어져 3번 폭발한다. [화상] + [표식] 부여",
		"mult": 1.35, "radius": 3.8, "pulses": 3, "status": "burn", "status_t": 4.0, "status_b": "mark", "status_b_t": 6.0},
	# ---- 질풍 (연타·이동) ----
	"rush": {"name": "연풍연타", "fam": "wind", "icon": "sk_rush.png", "cd": 3.4, "mp": 10.0, "kind": "melee_multi",
		"desc": "전방으로 빠른 연타 4회. [출혈] 부여 · 상태이상 적에게 추가 피해",
		"mult": 0.92, "hits": 4, "range": 3.5, "arc": 110.0, "bonus_status": 0.3, "status_b": "bleed", "status_b_t": 4.0},
	"galedash": {"name": "질풍돌진", "fam": "wind", "icon": "sk_galedash.png", "cd": 6.0, "mp": 20.0, "kind": "dash",
		"desc": "전방으로 7.5m 돌진해 경로의 적을 베고 [출혈]을 남긴다",
		"mult": 2.5, "range": 7.5, "width": 2.6, "status_b": "bleed", "status_b_t": 4.0},
	"whirl": {"name": "광풍휘두르기", "fam": "wind", "icon": "sk_whirl.png", "cd": 5.0, "mp": 18.0, "kind": "aoe_self",
		"desc": "회전하며 주위 3.4m를 녹색 바람으로 벤다. [출혈] 부여",
		"mult": 1.85, "radius": 3.4, "status_b": "bleed", "status_b_t": 3.5},
	"storm": {"name": "천풍난무", "fam": "wind", "icon": "sk_storm.png", "cd": 11.0, "mp": 38.0, "kind": "storm",
		"desc": "주위 4m에 6연속 폭풍 베기. [출혈] 부여 · 상태이상 적에게 추가 피해",
		"mult": 0.9, "hits": 6, "radius": 4.0, "bonus_status": 0.3, "status_b": "bleed", "status_b_t": 4.0},
	# ---- 주술 (제어·번개) ----
	"thunder": {"name": "뇌전부", "fam": "curse", "icon": "sk_thunder.png", "cd": 5.0, "mp": 18.0, "kind": "chain_strike",
		"desc": "적 3명에게 번개를 내리친다. [감전] 부여",
		"mult": 1.95, "count": 3, "range": 11.0, "status": "shock", "status_t": 4.0},
	"bind": {"name": "속박부", "fam": "curse", "icon": "sk_bind.png", "cd": 8.0, "mp": 24.0, "kind": "bind",
		"desc": "대상 주변 2.6m를 봉인해 2.2초 [속박] + [표식]을 남긴다",
		"mult": 1.1, "radius": 2.6, "stun": 2.2, "range": 11.0, "status": "bind", "status_t": 2.2, "status_b": "mark", "status_b_t": 6.0},
	"curse": {"name": "저주부", "fam": "curse", "icon": "sk_curse.png", "cd": 7.0, "mp": 22.0, "kind": "curse_aoe",
		"desc": "대상 주변 3m에 [저주] + [표식]을 걸어 약화시킨다",
		"mult": 1.3, "radius": 3.0, "range": 11.0, "status": "curse", "status_t": 6.0, "status_b": "mark", "status_b_t": 6.0},
	"skylight": {"name": "낙뢰", "fam": "curse", "icon": "sk_skylight.png", "cd": 9.0, "mp": 34.0, "kind": "chain_strike",
		"desc": "적 5명에게 연쇄 낙뢰. [감전] 부여",
		"mult": 1.5, "count": 5, "range": 12.0, "status": "shock", "status_t": 4.0},
	# ---- 수호 (회복·방어) ----
	"ward": {"name": "호신부", "fam": "guard", "icon": "sk_ward.png", "cd": 14.0, "mp": 26.0, "kind": "shield",
		"desc": "최대 체력 25%의 보호막을 두르고 상태이상을 정화한다",
		"shield_pct": 0.25},
	"heal": {"name": "회생술", "fam": "guard", "icon": "sk_heal.png", "cd": 13.0, "mp": 28.0, "kind": "heal",
		"desc": "최대 체력의 30%를 즉시 회복한다",
		"pct": 0.30},
	"shieldbash": {"name": "금강파", "fam": "guard", "icon": "sk_shieldbash.png", "cd": 6.0, "mp": 20.0, "kind": "aoe_self",
		"desc": "주위 3.2m를 밀쳐내고 0.8초 [기절]시킨다",
		"mult": 1.55, "radius": 3.2, "stun": 0.8, "knock": 5.0},
	"purify": {"name": "정화의 빛", "fam": "guard", "icon": "sk_purify.png", "cd": 12.0, "mp": 30.0, "kind": "purify",
		"desc": "주위 4.2m를 정화해 피해를 주고 10% 회복 + 공격력 +15%(6초)",
		"mult": 1.2, "radius": 4.2, "heal_pct": 0.10, "buff": 0.15, "buff_t": 6.0},
	# ---- v0.4.0 특수 도술 4종 (문파 상점 · 도술 조각 해금) ----
	"dawn_roar": {"name": "여명의 함성", "fam": "guard", "icon": "sk_dawn_roar.png", "cd": 16.0, "mp": 32.0, "kind": "cry", "special": true,
		"desc": "주위 5.2m 적을 1.2초 기절시키고 피해. 자신·아군 15% 회복 + 공격력 +20%(6초)",
		"mult": 1.9, "radius": 5.2, "stun": 1.2, "heal_pct": 0.15, "buff": 0.20, "buff_t": 6.0},
	"chain_bolt": {"name": "번개 연쇄", "fam": "curse", "icon": "sk_chain_bolt.png", "cd": 9.5, "mp": 36.0, "kind": "chain_strike", "special": true,
		"desc": "적 7명에게 연쇄 번개. [감전] 부여 · 상태이상 적에게 추가 피해",
		"mult": 1.7, "count": 7, "range": 13.5, "status": "shock", "status_t": 4.5, "bonus_status": 0.25},
	"life_spring": {"name": "생명의 샘", "fam": "guard", "icon": "sk_life_spring.png", "cd": 15.0, "mp": 34.0, "kind": "spring", "special": true,
		"desc": "10초간 생명의 샘을 설치. 0.5초마다 체력 3% 회복 + 주위 적에게 피해",
		"mult": 0.55, "radius": 3.6, "pulses": 20, "heal_pct": 0.03, "duration": 10.0},
	"eclipse_advance": {"name": "월식 진격", "fam": "wind", "icon": "sk_eclipse_advance.png", "cd": 8.5, "mp": 30.0, "kind": "eclipse", "special": true,
		"desc": "전방 8.5m 달빛 돌진(경로 베기). 지나간 자리에 월식 장판 — [저주] + [출혈]",
		"mult": 2.8, "range": 8.5, "radius": 2.4, "field_mult": 0.7, "field_pulses": 3, "status": "curse", "status_t": 4.0, "status_b": "bleed", "status_b_t": 4.0},
}

## 각성비기 (같은 계열 3개 장착 시 자동 활성화 → 궁극기 슬롯)
const ULTIMATES := {
	"fire": {"name": "천화폭렬", "icon": "ult_fire.png", "desc": "주위 7m를 천화로 불태운다. [화상] + [표식] 부여",
		"mult": 7.0, "radius": 7.0, "status": "burn", "status_t": 5.0, "status_b": "mark", "status_b_t": 6.0, "color": Color(1.0, 0.45, 0.18)},
	"wind": {"name": "천풍난무", "icon": "ult_wind.png", "desc": "주위 적에게 천 번의 바람 칼날을 퍼붓는다 (8연타 · [출혈])",
		"mult": 1.55, "hits": 8, "radius": 6.5, "status_b": "bleed", "status_b_t": 5.0, "color": Color(0.38, 0.95, 0.62)},
	"curse": {"name": "뇌제강림", "icon": "ult_thunder.png", "desc": "적 6명에게 뇌제의 벼락을 내리친다. [감전] + [출혈] · 상태이상 적 추가 피해",
		"mult": 3.0, "count": 6, "range": 14.0, "status": "shock", "status_t": 5.0, "status_b": "bleed", "status_b_t": 5.0, "bonus_status": 0.35, "color": Color(0.75, 0.55, 1.0)},
	"guard": {"name": "금강결계", "icon": "ult_guard.png", "desc": "결계를 펼쳐 35% 회복 + 보호막 + 8초간 공격력 +40%",
		"mult": 2.6, "radius": 5.0, "heal_pct": 0.35, "shield_pct": 0.40, "buff": 0.40, "buff_t": 8.0, "color": Color(1.0, 0.85, 0.42)},
}

## v0.4.0 — 도술 돌파(최대 6) · 도술 각성(영구 스탯)
const SKILL_BREAK_MAX := 6
const SKILL_BREAK_COST := [1, 2, 2, 3, 3, 4]
const SKILL_BREAK_DMG := 0.06
const SKILL_BREAK6_BONUS := 0.15
const SKILL_BREAK_CD_PER := 0.03
const SKILL_AWAKEN_MAX := 10
const SKILL_AWAKEN_COST := [2, 3, 3, 4, 4, 5, 5, 6, 6, 8]
const SKILL_AWAKEN_ATK := 0.015
const SKILL_AWAKEN_SKILL := 0.02

static func skill_break_cost(lv: int) -> int:
	if lv < 0 or lv >= SKILL_BREAK_MAX:
		return 0
	return int(SKILL_BREAK_COST[lv])

static func skill_awaken_cost(lv: int) -> int:
	if lv < 0 or lv >= SKILL_AWAKEN_MAX:
		return 0
	return int(SKILL_AWAKEN_COST[lv])

static func skill_bonus_text(id: String) -> String:
	var d: Dictionary = SKILLS.get(id, {})
	if d.is_empty():
		return ""
	match str(d["kind"]):
		"proj_aoe": return "폭발 범위 +20%"
		"aoe_self": return "범위 +15%"
		"melee_multi": return "타격 횟수 +1"
		"field": return "폭발 횟수 +1"
		"dash": return "돌진 거리 +2m"
		"storm": return "타격 횟수 +2"
		"chain_strike": return "연쇄 대상 +2명"
		"bind", "curse_aoe": return "적용 범위 +25%"
		"shield": return "보호막 +15%"
		"heal": return "회복량 +20%"
		"purify": return "버프 +5% · 회복 +5%"
		"cry": return "기절 +0.4초 · 버프 +5%"
		"spring": return "지속 +3초"
		"eclipse": return "거리 +2m · 장판 범위 +25%"
	return "효과 강화"

## 돌파 수치를 반영한 실효 도술 정의 (cast_skill · UI가 같은 값을 쓴다)
static func skill_effective(id: String, bt: int, lev: int = -1) -> Dictionary:
	var s: Dictionary = SKILLS.get(id, {})
	if s.is_empty():
		return {}
	var lv: int = clampi(bt, 0, SKILL_BREAK_MAX) if lev < 0 else clampi(lev, 0, SKILL_BREAK_MAX)
	var e: Dictionary = s.duplicate(true)
	var m: float = 1.0 + SKILL_BREAK_DMG * float(lv)
	if lv >= SKILL_BREAK_MAX:
		m += SKILL_BREAK6_BONUS
	if e.has("mult"):
		e["mult"] = float(e["mult"]) * m
	e["cd"] = float(s["cd"]) * (1.0 - SKILL_BREAK_CD_PER * float(lv))
	e["bt"] = lv
	if lv >= SKILL_BREAK_MAX:
		match str(s["kind"]):
			"proj_aoe": e["radius"] = float(s["radius"]) * 1.2
			"aoe_self": e["radius"] = float(s["radius"]) * 1.15
			"melee_multi": e["hits"] = int(s["hits"]) + 1
			"field": e["pulses"] = int(s["pulses"]) + 1
			"dash": e["range"] = float(s["range"]) + 2.0
			"eclipse":
				e["range"] = float(s["range"]) + 2.0
				e["radius"] = float(s["radius"]) * 1.25
				e["field_mult"] = float(s["field_mult"]) * 1.25
			"storm": e["hits"] = int(s["hits"]) + 2
			"chain_strike": e["count"] = int(s["count"]) + 2
			"bind", "curse_aoe": e["radius"] = float(s["radius"]) * 1.25
			"shield": e["shield_pct"] = float(s["shield_pct"]) * 1.15
			"heal": e["pct"] = float(s["pct"]) * 1.2
			"purify":
				e["buff"] = float(s["buff"]) + 0.05
				e["heal_pct"] = float(s["heal_pct"]) + 0.05
			"cry":
				e["stun"] = float(s["stun"]) + 0.4
				e["buff"] = float(s["buff"]) + 0.05
				e["heal_pct"] = float(s["heal_pct"]) + 0.05
			"spring":
				e["pulses"] = int(s["pulses"]) + 6
				e["duration"] = float(s["duration"]) + 3.0
	return e

static func skill_def(id: String) -> Dictionary:
	if SKILLS.has(id):
		return SKILLS[id]
	return {}

static func skill_name(id: String) -> String:
	if SKILLS.has(id):
		return SKILLS[id]["name"]
	return ""

static func skill_icon_path(id: String) -> String:
	if SKILLS.has(id):
		return IMG + str(SKILLS[id]["icon"])
	return ""

static func ult_icon_path(fam: String) -> String:
	if ULTIMATES.has(fam):
		return IMG + str(ULTIMATES[fam]["icon"])
	return ""

static func family_color(fam: String) -> Color:
	if FAMILIES.has(fam):
		return FAMILIES[fam]["color"]
	return Ui.GOLD

## 덱에서 같은 계열 3개 이상이면 활성화되는 각성비기 계열 (없으면 "")
static func synergy_family(deck: Array) -> String:
	var counts := {}
	for id in deck:
		if id != "" and SKILLS.has(id):
			var f: String = str(SKILLS[id]["fam"])
			counts[f] = int(counts.get(f, 0)) + 1
	var best := ""
	var best_n := 0
	for f in FAMILY_ORDER:
		if int(counts.get(f, 0)) >= SYNERGY_NEED and int(counts.get(f, 0)) > best_n:
			best = f
			best_n = int(counts.get(f, 0))
	return best

static func deck_family_counts(deck: Array) -> Dictionary:
	var counts := {"fire": 0, "wind": 0, "curse": 0, "guard": 0}
	for id in deck:
		if id != "" and SKILLS.has(id):
			var f: String = str(SKILLS[id]["fam"])
			counts[f] = int(counts.get(f, 0)) + 1
	return counts

## 시작 기본 스킬: 불 3개(천화폭렬 즉시 개방) + 질풍 + 수호
const STARTER_SKILLS := ["fireball", "fireburst", "fireblade", "rush", "heal", "thunder"]
const STARTER_DECK := ["fireball", "fireburst", "fireblade", "rush", "heal"]
## 프리셋 B(보스 단일) 기본 덱 — 단일 대상 도술 중심
const DEFAULT_PRESET_B := ["fireblade", "rush", "thunder", "fireball", "heal"]

# ---------------- 3D 월드 좌표 (x, z) ----------------
const PLAY_RECT := Rect2(-13.0, -7.2, 26.0, 14.4)

## 몬스터 (모두 오리지널 요괴)
const MONSTERS := {
	"kid": {"name": "도깨비 새끼", "sprite": "mon_dokkaebi_kid.png", "h": 2.0, "hp": 46.0, "atk": 8.0, "def": 1.0, "spd": 2.7,
		"exp": 12.0, "gold": [4, 9], "aggro": 5.0, "atk_range": 1.6, "atk_cd": 1.4, "radius": 0.55, "shadow": 0.55, "ranged": false, "passive": true},
	"bamboo": {"name": "대나무 도깨비", "sprite": "mon_bamboo.png", "h": 2.7, "hp": 96.0, "atk": 15.0, "def": 4.0, "spd": 3.3,
		"exp": 24.0, "gold": [8, 16], "aggro": 6.0, "atk_range": 1.9, "atk_cd": 1.2, "radius": 0.7, "shadow": 0.62, "ranged": false},
	"toad": {"name": "이끼 두꺼비", "sprite": "mon_toad.png", "h": 2.2, "hp": 135.0, "atk": 18.0, "def": 6.0, "spd": 2.1,
		"exp": 30.0, "gold": [10, 20], "aggro": 5.5, "atk_range": 1.9, "atk_cd": 1.5, "radius": 0.8, "shadow": 0.8, "ranged": false},
	"wraith": {"name": "안개 망령", "sprite": "mon_wraith.png", "h": 2.8, "hp": 150.0, "atk": 21.0, "def": 4.0, "spd": 2.8,
		"exp": 38.0, "gold": [12, 24], "aggro": 7.5, "atk_range": 7.5, "atk_cd": 2.1, "radius": 0.65, "shadow": 0.6, "ranged": true},
	"hunter": {"name": "혈월 사냥꾼", "sprite": "mon_hunter.png", "h": 3.1, "hp": 270.0, "atk": 28.0, "def": 8.0, "spd": 3.4,
		"exp": 62.0, "gold": [20, 40], "aggro": 8.5, "atk_range": 8.0, "atk_cd": 1.9, "radius": 0.75, "shadow": 0.7, "ranged": true, "elite": true},
	"boss": {"name": "적혈 도깨비왕", "sprite": "mon_boss.png", "h": 5.6, "hp": 1500.0, "atk": 42.0, "def": 12.0, "spd": 2.7,
		"exp": 420.0, "gold": [150, 260], "aggro": 16.0, "atk_range": 3.4, "atk_cd": 1.7, "radius": 2.0, "shadow": 2.2, "ranged": false, "boss": true},
	# ---- v0.5.0 황무지 옛터 (Lv.40~55) ----
	"waste_imp": {"name": "황무지 도깨비", "sprite": "mon_waste_imp.png", "h": 2.9, "hp": 420.0, "atk": 62.0, "def": 18.0, "spd": 3.2,
		"exp": 95.0, "gold": [40, 80], "aggro": 6.5, "atk_range": 1.9, "atk_cd": 1.2, "radius": 0.75, "shadow": 0.7, "ranged": false},
	"dune_serpent": {"name": "모래 이무기", "sprite": "mon_dune_serpent.png", "h": 2.8, "hp": 520.0, "atk": 74.0, "def": 20.0, "spd": 2.8,
		"exp": 120.0, "gold": [50, 95], "aggro": 6.0, "atk_range": 2.1, "atk_cd": 1.4, "radius": 0.85, "shadow": 0.8, "ranged": false},
	"ruin_golem": {"name": "옛터 수호석", "sprite": "mon_ruin_golem.png", "h": 3.4, "hp": 900.0, "atk": 88.0, "def": 28.0, "spd": 2.3,
		"exp": 185.0, "gold": [80, 150], "aggro": 7.0, "atk_range": 2.3, "atk_cd": 1.6, "radius": 1.0, "shadow": 1.0, "ranged": false, "elite": true},
	"boss_waste": {"name": "모래 폭군 도깨비왕", "sprite": "mon_boss_waste.png", "h": 5.4, "hp": 4200.0, "atk": 130.0, "def": 34.0, "spd": 2.7,
		"exp": 1400.0, "gold": [500, 900], "aggro": 16.0, "atk_range": 3.4, "atk_cd": 1.7, "radius": 2.0, "shadow": 2.2, "ranged": false, "boss": true},
	# ---- v0.5.0 독기 동굴 (Lv.55~72) ----
	"shroom": {"name": "독버섯귀", "sprite": "mon_shroom.png", "h": 3.0, "hp": 560.0, "atk": 82.0, "def": 22.0, "spd": 2.9,
		"exp": 150.0, "gold": [60, 110], "aggro": 6.5, "atk_range": 1.9, "atk_cd": 1.3, "radius": 0.8, "shadow": 0.78, "ranged": false},
	"cave_bat": {"name": "동굴 박쥐요괴", "sprite": "mon_cave_bat.png", "h": 2.5, "hp": 480.0, "atk": 88.0, "def": 16.0, "spd": 3.8,
		"exp": 150.0, "gold": [60, 110], "aggro": 7.5, "atk_range": 7.5, "atk_cd": 2.0, "radius": 0.65, "shadow": 0.6, "ranged": true},
	"venom_warden": {"name": "독룡 아귀", "sprite": "mon_venom_warden.png", "h": 3.5, "hp": 1150.0, "atk": 105.0, "def": 30.0, "spd": 2.7,
		"exp": 260.0, "gold": [110, 200], "aggro": 8.0, "atk_range": 8.0, "atk_cd": 1.9, "radius": 0.9, "shadow": 0.9, "ranged": true, "elite": true},
	"boss_cave": {"name": "독룡 대왕", "sprite": "mon_boss_cave.png", "h": 5.6, "hp": 5200.0, "atk": 150.0, "def": 38.0, "spd": 2.6,
		"exp": 1800.0, "gold": [650, 1150], "aggro": 16.0, "atk_range": 3.6, "atk_cd": 1.8, "radius": 2.1, "shadow": 2.3, "ranged": false, "boss": true},
	# ---- v0.5.0 망령의 폐허 (Lv.72~88) ----
	"ruin_knight": {"name": "폐허 기사 망령", "sprite": "mon_ruin_knight.png", "h": 3.3, "hp": 760.0, "atk": 108.0, "def": 28.0, "spd": 3.2,
		"exp": 230.0, "gold": [90, 170], "aggro": 7.5, "atk_range": 2.0, "atk_cd": 1.2, "radius": 0.8, "shadow": 0.75, "ranged": false},
	"wail_moth": {"name": "비명 나방", "sprite": "mon_wail_moth.png", "h": 2.7, "hp": 660.0, "atk": 116.0, "def": 22.0, "spd": 3.0,
		"exp": 235.0, "gold": [90, 170], "aggro": 8.0, "atk_range": 8.0, "atk_cd": 2.0, "radius": 0.7, "shadow": 0.7, "ranged": true},
	"wraith_lord": {"name": "망령 대공", "sprite": "mon_wraith_lord.png", "h": 3.6, "hp": 1500.0, "atk": 138.0, "def": 36.0, "spd": 3.0,
		"exp": 390.0, "gold": [170, 300], "aggro": 9.0, "atk_range": 8.5, "atk_cd": 1.9, "radius": 0.9, "shadow": 0.85, "ranged": true, "elite": true},
	"boss_ruins": {"name": "폐허의 망령왕", "sprite": "mon_boss_ruins.png", "h": 5.8, "hp": 6500.0, "atk": 190.0, "def": 44.0, "spd": 2.8,
		"exp": 2400.0, "gold": [900, 1600], "aggro": 16.0, "atk_range": 3.6, "atk_cd": 1.8, "radius": 2.1, "shadow": 2.3, "ranged": false, "boss": true},
	# ---- v0.5.0 귀문관 고갯마루 (Lv.88~99+) ----
	"gate_guard": {"name": "귀문 수문장", "sprite": "mon_gate_guard.png", "h": 3.5, "hp": 980.0, "atk": 135.0, "def": 34.0, "spd": 3.5,
		"exp": 330.0, "gold": [140, 260], "aggro": 8.0, "atk_range": 2.0, "atk_cd": 1.15, "radius": 0.85, "shadow": 0.8, "ranged": false},
	"ghostfire": {"name": "귀화 도깨비", "sprite": "mon_ghostfire.png", "h": 3.0, "hp": 860.0, "atk": 148.0, "def": 28.0, "spd": 3.2,
		"exp": 340.0, "gold": [140, 260], "aggro": 8.5, "atk_range": 8.5, "atk_cd": 1.9, "radius": 0.7, "shadow": 0.7, "ranged": true},
	"pass_king": {"name": "고갯마루 귀왕", "sprite": "mon_pass_king.png", "h": 3.8, "hp": 1900.0, "atk": 170.0, "def": 42.0, "spd": 3.2,
		"exp": 540.0, "gold": [260, 460], "aggro": 9.5, "atk_range": 8.5, "atk_cd": 1.8, "radius": 0.95, "shadow": 0.9, "ranged": true, "elite": true},
	"boss_pass": {"name": "귀문 대왕", "sprite": "mon_boss_pass.png", "h": 6.0, "hp": 8000.0, "atk": 235.0, "def": 52.0, "spd": 2.9,
		"exp": 3200.0, "gold": [1300, 2300], "aggro": 16.0, "atk_range": 3.6, "atk_cd": 1.8, "radius": 2.2, "shadow": 2.4, "ranged": false, "boss": true},
	# ---- v0.7.0 월드 보스 2종 (월드 보스 전용: 일반 필드 보스와 별도 트랙으로 등장) ----
	"wboss_gumiho": {"name": "구미호 요왕", "sprite": "mon_boss_ruins.png", "h": 7.2, "hp": 3600.0, "atk": 120.0, "def": 30.0, "spd": 2.7,
		"exp": 2100.0, "gold": [500, 900], "aggro": 20.0, "atk_range": 4.0, "atk_cd": 1.7, "radius": 2.5, "shadow": 2.8, "ranged": false, "boss": true, "world_boss": true},
	"wboss_iron": {"name": "철갑 도깨비 장군", "sprite": "mon_boss_waste.png", "h": 7.6, "hp": 6800.0, "atk": 190.0, "def": 46.0, "spd": 2.5,
		"exp": 4200.0, "gold": [900, 1600], "aggro": 20.0, "atk_range": 4.0, "atk_cd": 1.8, "radius": 2.6, "shadow": 2.9, "ranged": false, "boss": true, "world_boss": true},
	# ---- v0.9.0 혈월 마궁 (Lv.105~125) — 초월 사냥터 9구역 ----
	"moon_archer": {"name": "혈월 궁수", "sprite": "mon_hunter.png", "h": 3.1, "hp": 1180.0, "atk": 152.0, "def": 38.0, "spd": 3.5,
		"exp": 370.0, "gold": [180, 320], "aggro": 8.5, "atk_range": 8.5, "atk_cd": 1.85, "radius": 0.72, "shadow": 0.68, "ranged": true},
	"moon_reaper": {"name": "혈월 사신", "sprite": "mon_gate_guard.png", "h": 3.5, "hp": 1320.0, "atk": 162.0, "def": 42.0, "spd": 3.4,
		"exp": 380.0, "gold": [190, 340], "aggro": 8.0, "atk_range": 2.0, "atk_cd": 1.15, "radius": 0.85, "shadow": 0.8, "ranged": false},
	"moon_priest": {"name": "혈월 대사제", "sprite": "mon_pass_king.png", "h": 3.8, "hp": 2350.0, "atk": 196.0, "def": 52.0, "spd": 3.1,
		"exp": 640.0, "gold": [340, 600], "aggro": 9.5, "atk_range": 8.5, "atk_cd": 1.85, "radius": 0.95, "shadow": 0.9, "ranged": true, "elite": true},
	"boss_moon": {"name": "혈월 마궁주", "sprite": "mon_boss_pass.png", "h": 6.2, "hp": 10500.0, "atk": 275.0, "def": 66.0, "spd": 2.9,
		"exp": 4200.0, "gold": [1800, 3200], "aggro": 16.0, "atk_range": 3.6, "atk_cd": 1.8, "radius": 2.2, "shadow": 2.4, "ranged": false, "boss": true},
	# ---- v0.9.0 태고의 심연 (Lv.130~150+) — 초월 사냥터 10구역 ----
	"abyss_serpent": {"name": "태고 이무기", "sprite": "mon_dune_serpent.png", "h": 2.9, "hp": 1750.0, "atk": 196.0, "def": 50.0, "spd": 3.0,
		"exp": 620.0, "gold": [320, 560], "aggro": 8.5, "atk_range": 2.2, "atk_cd": 1.3, "radius": 0.9, "shadow": 0.85, "ranged": false},
	"abyss_wraith": {"name": "태고 망혼", "sprite": "mon_wail_moth.png", "h": 2.8, "hp": 1600.0, "atk": 206.0, "def": 46.0, "spd": 3.2,
		"exp": 630.0, "gold": [330, 580], "aggro": 9.0, "atk_range": 8.8, "atk_cd": 1.9, "radius": 0.75, "shadow": 0.7, "ranged": true},
	"abyss_guardian": {"name": "태고의 수호신", "sprite": "mon_ruin_golem.png", "h": 3.6, "hp": 3200.0, "atk": 236.0, "def": 60.0, "spd": 2.6,
		"exp": 1020.0, "gold": [580, 1020], "aggro": 9.5, "atk_range": 2.4, "atk_cd": 1.5, "radius": 1.05, "shadow": 1.0, "ranged": false, "elite": true},
	"boss_abyss": {"name": "태고의 주인 · 원시 마룡", "sprite": "mon_boss_cave.png", "h": 6.4, "hp": 14500.0, "atk": 345.0, "def": 78.0, "spd": 2.9,
		"exp": 6800.0, "gold": [2600, 4600], "aggro": 16.0, "atk_range": 3.8, "atk_cd": 1.8, "radius": 2.3, "shadow": 2.5, "ranged": false, "boss": true},
}

## v0.7.0 — 필드 월드 보스 (특정 구역 제단에 일정 주기로 출현 · 기여도 등급 보상)
const WORLD_BOSS_ORDER := ["gumiho", "iron"]
const WORLD_BOSS_GRADE_RANK := {"C": 0, "B": 1, "A": 2, "S": 3}
const WORLD_BOSS_GRADES := ["C", "B", "A", "S"]
const WORLD_BOSS_THRESH_S := 0.25
const WORLD_BOSS_THRESH_A := 0.12
const WORLD_BOSS_THRESH_B := 0.04
const WORLD_BOSSES := {
	"gumiho": {
		"id": "gumiho", "name": "구미호 요왕", "kind": "wboss_gumiho", "zone": "fog", "pos": Vector2(0.0, 2.6), "level": 22,
		"spawn_cd": 60.0, "respawn_cd": 75.0, "accent": Color(1.0, 0.62, 0.82),
		"intro": "월광 구미호 요왕이 안개 기슭 제단에 강림했다!",
		"rewards": {
			"S": {"gokok": 2, "myth": 1, "legend_bp": 1, "yd_high": 2, "gi": 8, "coin": 5},
			"A": {"gokok": 1, "myth": 1, "legend_bp": 1, "yd_high": 1, "gi": 5, "coin": 3},
			"B": {"gokok": 0, "myth": 0, "legend_bp": 1, "yd_high": 1, "gi": 3, "coin": 2},
			"C": {"gokok": 0, "myth": 0, "legend_bp": 0, "yd_high": 0, "gi": 1, "coin": 1},
		},
	},
	"iron": {
		"id": "iron", "name": "철갑 도깨비 장군", "kind": "wboss_iron", "zone": "altar", "pos": Vector2(0.0, 3.2), "level": 36,
		"spawn_cd": 70.0, "respawn_cd": 85.0, "accent": Color(1.0, 0.58, 0.28),
		"intro": "철갑 도깨비 장군이 구름 제단에 강림했다!",
		"rewards": {
			"S": {"gokok": 3, "myth": 2, "legend_bp": 2, "yd_high": 3, "gi": 12, "coin": 8},
			"A": {"gokok": 2, "myth": 1, "legend_bp": 1, "yd_high": 2, "gi": 8, "coin": 5},
			"B": {"gokok": 1, "myth": 0, "legend_bp": 1, "yd_high": 1, "gi": 4, "coin": 3},
			"C": {"gokok": 0, "myth": 0, "legend_bp": 0, "yd_high": 0, "gi": 2, "coin": 1},
		},
	},
}

static func world_boss_for_zone(zid: String) -> String:
	for bid in WORLD_BOSS_ORDER:
		if str(WORLD_BOSSES[bid]["zone"]) == zid:
			return str(bid)
	return ""

static func world_boss_grade(ratio: float) -> String:
	if ratio >= WORLD_BOSS_THRESH_S:
		return "S"
	if ratio >= WORLD_BOSS_THRESH_A:
		return "A"
	if ratio >= WORLD_BOSS_THRESH_B:
		return "B"
	return "C"

## v0.5.0 — Lv.1~99 몬스터 스탯 스케일 (hp·atk·def 각각 레벨 다항 곡선)
static func monster_hp_mult(level: int) -> float:
	var s := float(maxi(0, level - 1))
	return 1.0 + 0.16 * s + 0.012 * s * s

static func monster_atk_mult(level: int) -> float:
	var s := float(maxi(0, level - 1))
	return 1.0 + 0.10 * s + 0.05 * s * s

static func monster_def_mult(level: int) -> float:
	var s := float(maxi(0, level - 1))
	return 1.0 + 0.08 * s + 0.006 * s * s

# ---------------- 요괴 도감 (화첩) ----------------
const CODEX_ORDER := ["kid", "bamboo", "toad", "wraith", "hunter", "boss", "waste_imp", "dune_serpent", "ruin_golem", "boss_waste", "shroom", "cave_bat", "venom_warden", "boss_cave", "ruin_knight", "wail_moth", "wraith_lord", "boss_ruins", "gate_guard", "ghostfire", "pass_king", "boss_pass", "moon_archer", "moon_reaper", "moon_priest", "boss_moon", "abyss_serpent", "abyss_wraith", "abyss_guardian", "boss_abyss"]
const CODEX_MAX := 3
const CODEX_BONUS_PER := {"atk_pct": 0.02, "hp_pct": 0.02, "crit": 0.01}
const CODEX_DESC := {
	"kid": "한옥 마을 담장 너머를 엿보는 장난꾸러기 도깨비. 방망이를 들고도 겁이 없다.",
	"bamboo": "대나무에 깃들어 살아 움직이는 도깨비. 붉은 가면 뒤로 웃음소리가 새어 나온다.",
	"toad": "이끼와 버섯이 자란 늪지의 두꺼비 요괴. 묵직한 몸으로 밀어붙인다.",
	"wraith": "안개 속에서 등불을 흔드는 망령. 멀리서 푸른 불을 쏘아 보낸다.",
	"hunter": "혈월에 물든 도깨비 사냥꾼. 뼈로 만든 활로 급소를 노린다.",
	"boss": "혈월 제단을 지키는 도깨비들의 왕. 불타는 철퇴로 대지를 내리친다.",
	"waste_imp": "황무지 옛터를 떠도는 먼지 도깨비. 갈라진 흙 가면 뒤로 눈이 번뜩인다.",
	"dune_serpent": "모래 속을 헤엄치는 사막 이무기. 부채처럼 펼친 목덜미로 먹이를 노린다.",
	"ruin_golem": "옛 성터를 지키는 돌장승 수호석. 금이 간 틈으로 주황빛 기운이 샌다.",
	"boss_waste": "황무지 옛터를 다스리는 모래 폭군. 흑요석 철퇴로 성벽을 부순다.",
	"shroom": "독기가 서린 버섯 도깨비. 초록빛 갓에서 독액을 흘린다.",
	"cave_bat": "독기 동굴의 박쥐 요괴. 어둠 속에서 초록 눈을 번뜩이며 독니를 드러낸다.",
	"venom_warden": "동굴 깊은 곳을 지키는 독룡 아귀. 입에서 맹독 안개를 뿜어낸다.",
	"boss_cave": "독기 동굴의 주인 독룡 대왕. 검은 비늘 사이로 맹독이 흐른다.",
	"ruin_knight": "폐허를 떠도는 은빛 기사 망령. 녹슨 갑옷을 끌고 푸른 검을 휘두른다.",
	"wail_moth": "비명을 나르는 거대한 나방 망령. 날개에 해골 무늬가 떠오른다.",
	"wraith_lord": "폐허의 밤을 지배하는 망령 대공. 쇠사슬과 유령 왕관을 끌고 다닌다.",
	"boss_ruins": "무너진 궁궐의 주인 폐허의 망령왕. 보랏빛 손으로 영혼을 부른다.",
	"gate_guard": "귀문관 고갯마루를 지키는 수문장. 붉은 얼굴과 사슬 갑옷으로 길을 막는다.",
	"ghostfire": "푸르고 붉은 귀화로 타오르는 도깨비. 여우 가면 뒤로 불꽃 꼬리가 흔들린다.",
	"pass_king": "고갯마루의 귀왕. 뿔투구와 귀화 창으로 산길을 지배한다.",
	"boss_pass": "귀문관의 끝을 지키는 귀문 대왕. 뿔과 푸른 화염 검으로 여명을 가로막는다.",
	"moon_archer": "혈월의 빛이 스며든 마궁의 궁수. 붉은 화살로 그림자까지 꿰뚫는다.",
	"moon_reaper": "혈월 아래 떠도는 사신. 낫처럼 휘는 검으로 생기를 거둔다.",
	"moon_priest": "혈월 마궁의 제사를 집전하는 대사제. 붉은 기도를 읊어 재앙을 부른다.",
	"boss_moon": "혈월 마궁의 옥좌를 지키는 주인. 붉은 월광으로 궁궐을 가둔다.",
	"abyss_serpent": "태고의 심연에 잠들어 있던 이무기. 비늘마다 원시의 기운이 번뜩인다.",
	"abyss_wraith": "심연에 삼켜진 망혼. 태고의 비명을 날개에 실어 보낸다.",
	"abyss_guardian": "심연의 문을 지키는 거신. 태고의 돌갑옷으로 모든 침입을 막는다.",
	"boss_abyss": "태고의 심연 가장 깊은 곳을 다스리는 원시 마룡. 여명 이전의 힘을 품었다.",
}

static func codex_max_total() -> int:
	return CODEX_ORDER.size() * CODEX_MAX

static func codex_total_shards(codex: Dictionary) -> int:
	var n := 0
	for k in CODEX_ORDER:
		n += int(codex.get(k, 0))
	return n

# =====================================================================
#  v0.9.0 — 칭호(업적) 12종 · 도감 세트 완성 보너스 · 장비 도감
# =====================================================================
const TITLE_ORDER := ["novice", "slayer", "combo_master", "warden", "garden_conqueror", "myth_inheritor", "chest_hunter", "boss_hunter", "bloodmoon_hero", "abyss_pioneer", "skill_master", "abyss_sage"]
const TITLES := {
	"novice": {"name": "초입 수련자", "desc": "Lv.10 달성", "cond": "level", "need": 10, "bonus": {"hp_pct": 0.03}, "color": Color(0.82, 0.9, 0.78)},
	"slayer": {"name": "요괴 토벌자", "desc": "요괴 누적 300마리 처치", "cond": "kills", "need": 300, "bonus": {"atk_pct": 0.03}, "color": Color(0.95, 0.78, 0.48)},
	"combo_master": {"name": "콤보 달인", "desc": "최대 연타 콤보 50 달성", "cond": "combo", "need": 50, "bonus": {"crit": 0.03}, "color": Color(1.0, 0.66, 0.35)},
	"warden": {"name": "결계 수호자", "desc": "결계지 수호전 1회 수호 성공", "cond": "arena_clear", "target": "arena_defense", "need": 1, "bonus": {"def_pct": 0.06, "hp_pct": 0.03}, "color": Color(0.55, 0.85, 1.0)},
	"garden_conqueror": {"name": "미혹의 정복자", "desc": "미혹의 정원 5스테이지 완주", "cond": "arena_best", "target": "arena_garden", "need": 5, "bonus": {"skill_pct": 0.06}, "color": Color(0.82, 0.6, 1.0)},
	"myth_inheritor": {"name": "신화 계승자", "desc": "신화 등급 장비 1개 이상 보유", "cond": "mythic", "need": 1, "bonus": {"atk_pct": 0.05}, "color": Color(0.96, 0.52, 0.96)},
	"chest_hunter": {"name": "상자 사냥꾼", "desc": "숨은 보물상자 15개 개봉", "cond": "chests", "need": 15, "bonus": {"hp_pct": 0.04, "crit": 0.02}, "color": Color(1.0, 0.86, 0.4)},
	"boss_hunter": {"name": "대왕 사냥꾼", "desc": "필드 보스 10회 처치", "cond": "boss_kills", "need": 10, "bonus": {"boss_dmg": 0.10}, "color": Color(1.0, 0.5, 0.42)},
	"bloodmoon_hero": {"name": "혈월 정복자", "desc": "혈월 마궁 올클리어 (보물상자 3/3)", "cond": "zone_clear", "target": "bloodmoon", "need": 1, "bonus": {"atk_pct": 0.06, "crit_mult": 0.10}, "color": Color(1.0, 0.4, 0.48)},
	"abyss_pioneer": {"name": "심연 개척자", "desc": "태고의 심연 올클리어 (보물상자 3/3)", "cond": "zone_clear", "target": "abyss", "need": 1, "bonus": {"ult_pct": 0.12, "hp_pct": 0.06}, "color": Color(0.48, 0.76, 1.0)},
	"skill_master": {"name": "도술 달인", "desc": "도술 20종 해금", "cond": "skills", "need": 20, "bonus": {"skill_pct": 0.05, "ult_pct": 0.08}, "color": Color(0.72, 0.6, 1.0)},
	"abyss_sage": {"name": "태고의 도사", "desc": "Lv.150 달성", "cond": "level", "need": 150, "bonus": {"atk_pct": 0.08, "hp_pct": 0.08}, "color": Color(1.0, 0.82, 0.38)},
}

static func title_def(tid: String) -> Dictionary:
	return TITLES.get(tid, {})

## 능력치 보너스 딕셔너리 → 한글 요약 문자열 (칭호·도감 세트·장비 도감 공용)
static func bonus_lines(b: Dictionary) -> String:
	var parts: Array = []
	for k in ["atk_pct", "hp_pct", "def_pct", "crit", "crit_mult", "skill_pct", "ult_pct", "ult_gain", "boss_dmg", "pve", "all_dmg", "dmg_reduce", "lifesteal", "cdr", "move"]:
		if not b.has(k) or absf(float(b[k])) < 0.0001:
			continue
		var v: int = int(round(float(b[k]) * 100.0))
		match str(k):
			"atk_pct": parts.append("공격력 +%d%%" % v)
			"hp_pct": parts.append("최대 체력 +%d%%" % v)
			"def_pct": parts.append("방어력 +%d%%" % v)
			"crit": parts.append("치명타 확률 +%d%%" % v)
			"crit_mult": parts.append("치명타 피해 +%d%%" % v)
			"skill_pct": parts.append("스킬 피해 +%d%%" % v)
			"ult_pct": parts.append("궁극 피해 +%d%%" % v)
			"ult_gain": parts.append("궁극 게이지 +%d%%" % v)
			"boss_dmg": parts.append("보스 피해 +%d%%" % v)
			"pve": parts.append("사냥 피해 +%d%%" % v)
			"all_dmg": parts.append("모든 피해 +%d%%" % v)
			"dmg_reduce": parts.append("받는 피해 -%d%%" % v)
			"lifesteal": parts.append("흡혈 +%d%%" % v)
			"cdr": parts.append("도술 쿨타임 -%d%%" % v)
			"move": parts.append("이동속도 +%d%%" % v)
	return " · ".join(parts)

## v0.9.0 — 화첩 구역 세트 (구역별 요괴 도감 3/3 완성 시 추가 영구 보너스)
const CODEX_ZONE_SETS := {
	"village": ["kid"],
	"bamboo": ["bamboo", "toad"],
	"fog": ["wraith", "hunter"],
	"altar": ["boss"],
	"waste": ["waste_imp", "dune_serpent", "ruin_golem", "boss_waste"],
	"cave": ["shroom", "cave_bat", "venom_warden", "boss_cave"],
	"ruins": ["ruin_knight", "wail_moth", "wraith_lord", "boss_ruins"],
	"pass": ["gate_guard", "ghostfire", "pass_king", "boss_pass"],
	"bloodmoon": ["moon_archer", "moon_reaper", "moon_priest", "boss_moon"],
	"abyss": ["abyss_serpent", "abyss_wraith", "abyss_guardian", "boss_abyss"],
}
const CODEX_SET_BONUS := {
	"village": {"name": "마을 화첩 세트", "bonus": {"hp_pct": 0.02}},
	"bamboo": {"name": "대숲 화첩 세트", "bonus": {"atk_pct": 0.02}},
	"fog": {"name": "안개 화첩 세트", "bonus": {"crit": 0.02}},
	"altar": {"name": "제단 화첩 세트", "bonus": {"ult_pct": 0.05}},
	"waste": {"name": "황무지 화첩 세트", "bonus": {"atk_pct": 0.04}},
	"cave": {"name": "동굴 화첩 세트", "bonus": {"skill_pct": 0.04}},
	"ruins": {"name": "폐허 화첩 세트", "bonus": {"crit_mult": 0.08}},
	"pass": {"name": "귀문관 화첩 세트", "bonus": {"atk_pct": 0.06, "hp_pct": 0.04}},
	"bloodmoon": {"name": "혈월 화첩 세트", "bonus": {"atk_pct": 0.06, "crit": 0.03}},
	"abyss": {"name": "심연 화첩 세트", "bonus": {"atk_pct": 0.08, "hp_pct": 0.06, "skill_pct": 0.06}},
}

static func codex_zone_set_progress(zid: String, codex: Dictionary) -> Dictionary:
	if not CODEX_ZONE_SETS.has(zid):
		return {"done": 0, "total": 0, "complete": false}
	var need_kinds: Array = CODEX_ZONE_SETS[zid]
	var done: int = 0
	for k in need_kinds:
		done += clampi(int(codex.get(k, 0)), 0, CODEX_MAX)
	return {"done": done, "total": need_kinds.size() * CODEX_MAX, "complete": done >= need_kinds.size() * CODEX_MAX}

static func codex_zone_set_complete(zid: String, codex: Dictionary) -> bool:
	if not CODEX_ZONE_SETS.has(zid):
		return false
	for k in CODEX_ZONE_SETS[zid]:
		if int(codex.get(k, 0)) < CODEX_MAX:
			return false
	return true

## v0.9.0 — 장비 도감: 등급(일반~신화) × 6부위 수집. 등급 6부위 완성 시 추가 영구 보너스
const GEAR_CODEX_TIERS := [
	{"rarity": 0, "name": "일반", "bonus": {"hp_pct": 0.02}},
	{"rarity": 1, "name": "고급", "bonus": {"def_pct": 0.03}},
	{"rarity": 2, "name": "희귀", "bonus": {"atk_pct": 0.03}},
	{"rarity": 3, "name": "영웅", "bonus": {"crit": 0.02}},
	{"rarity": 4, "name": "전설", "bonus": {"skill_pct": 0.05}},
	{"rarity": 5, "name": "신화", "bonus": {"atk_pct": 0.05, "ult_pct": 0.08, "hp_pct": 0.04}},
]

static func gear_codex_key(rarity: int, slot: String) -> String:
	return "%d:%s" % [rarity, slot]

static func gear_codex_rarity_count(rarity: int, gcodex: Dictionary) -> int:
	var n := 0
	for sl in GEAR_SLOTS:
		if int(gcodex.get(gear_codex_key(rarity, str(sl)), 0)) == 1:
			n += 1
	return n

static func gear_codex_rarity_complete(rarity: int, gcodex: Dictionary) -> bool:
	return gear_codex_rarity_count(rarity, gcodex) >= GEAR_SLOTS.size()

static func gear_codex_total(gcodex: Dictionary) -> int:
	var n := 0
	for row in GEAR_CODEX_TIERS:
		n += gear_codex_rarity_count(int(row["rarity"]), gcodex)
	return n

# =====================================================================
#  v1.0.0 — 스토리 1~3막 (오프닝 3컷 · 보스 등장 대사) · 태고의 유물 신기(神器) 6종
# =====================================================================
## 오프닝 3컷 — 천 년 봉인이 풀린 도깨비 세계와 여명 도사의 각성
const STORY_CUTS := [
	{
		"act": 1, "act_title": "제1막", "title": "천 년 봉인의 균열",
		"sub": "핏빛 달이 떠오른 밤",
		"text": "천 년 전, 여명 도사는 폭주하는 요괴들을 봉인하고 세계에 새벽을 남겼다.\n그러나 오늘 밤 — 핏빛 달이 떠오르자 봉인의 사슬이 끊어지고, 잠들어 있던 도깨비 세계의 문이 활짝 열렸다.",
		"bg": "title_bg.jpg", "accent": Color(1.0, 0.44, 0.36),
	},
	{
		"act": 2, "act_title": "제2막", "title": "여명 도사의 각성",
		"sub": "봉인의 파편이 스며들다",
		"text": "봉인의 파편이 한 사내의 가슴에 스며들었다.\n새벽빛이 눈동자에 깃들고, 손끝에는 오래 잊혀진 도술이 불꽃처럼 피어난다.\n이름 없는 도사가 여명의 이름으로 다시 일어선다.",
		"bg": "backdrop_bamboo.jpg", "accent": Color(1.0, 0.82, 0.42),
	},
	{
		"act": 3, "act_title": "제3막", "title": "여명록의 서막",
		"sub": "여섯 태고의 신기를 찾아서",
		"text": "구미호 요왕 · 철갑 도깨비 장군 · 혈월 마궁주 · 태고의 주인 원시 마룡……\n어둠의 군주들이 깨어난 세상. 여섯 태고의 신기를 모아\n다시 여명을 되찾아라. — 여명록, 첫 장이 열린다.",
		"bg": "backdrop_abyss.jpg", "accent": Color(0.5, 0.76, 1.0),
	},
]

## 주요 보스 등장 대사 배너 (구미호 요왕 · 철갑 도깨비 장군 · 혈월 마궁주 · 원시 마룡)
const BOSS_DIALOGUES := {
	"wboss_gumiho": {"name": "구미호 요왕", "title": "월광 구미호 요왕",
		"line": "천년의 달빛을 삼킨 여우 — 네놈의 혼을 아홉 꼬리에 걸어 두마!", "color": Color(1.0, 0.62, 0.82)},
	"wboss_iron": {"name": "철갑 도깨비 장군", "title": "철갑 도깨비 장군",
		"line": "대장간의 불로 벼려낸 이 철갑… 오늘도 한 사내가 요괴가 되는구나!", "color": Color(1.0, 0.58, 0.28)},
	"boss_moon": {"name": "혈월 마궁주", "title": "혈월 마궁의 주인",
		"line": "붉은 달이 뜨면 마궁의 문이 열린다… 네 여명도 여기서 질 것이다.", "color": Color(1.0, 0.36, 0.42)},
	"boss_abyss": {"name": "태고의 주인 · 원시 마룡", "title": "태고의 주인 · 원시 마룡",
		"line": "여명 이전의 어둠이여 — 나를 깨운 자의 이름을 기억하라.", "color": Color(0.42, 0.72, 1.0)},
}

## v1.0.0 — 태고의 유물 신기(神器) 6종: 해금(★1) → 승급(★5), 고유 패시브 + 전투 중 공명 효과
const RELIC_ORDER := ["dawn_seal", "dragon_orb", "crow_feather", "dokkaebi_hat", "wave_flute", "heaven_mirror"]
const RELIC_MAX_STAR := 5
const RELIC_UNLOCK_SHARDS := 10
## 현재 ★ → 다음 ★ 승급에 드는 신기 조각 (index = 현재 ★)
const RELIC_STAR_SHARDS := [0, 12, 18, 26, 36]
const RELICS := {
	"dawn_seal": {
		"name": "여명의 옥새", "epithet": "천년 봉인을 여는 새벽의 인장",
		"desc": "천 년 전 여명 도사가 봉인을 내리며 남긴 옥빛 인장. 인장이 깨어날수록 새벽빛이 짙어진다.",
		"color": Color(1.0, 0.84, 0.42), "icon": "relic_dawn_seal.png",
		"passive": {"atk_pct": 0.02, "boss_dmg": 0.03},
		"trigger": "skill", "cd": 6.0,
		"res_name": "여명 폭발",
		"res_desc": "도술을 시전하면 여명의 광휘가 터져 주위 4.6m 적에게 공격력의 (240 + 60×★)% 피해를 주고 최대 체력 4%를 회복한다",
		"mult": 2.4, "mult_star": 0.6, "radius": 4.6,
	},
	"dragon_orb": {
		"name": "청룡의 여의주", "epithet": "푸른 용이 품은 하늘의 구슬",
		"desc": "청룡이 천 년을 품어 빚어낸 여의주. 이마에 닿으면 번개의 길이 열린다.",
		"color": Color(0.45, 0.82, 1.0), "icon": "relic_dragon_orb.png",
		"passive": {"crit": 0.015, "crit_mult": 0.04},
		"trigger": "crit", "cd": 5.0,
		"res_name": "청룡의 번개",
		"res_desc": "치명타 적중 시 청룡의 번개가 최대 (2 + ★)명에게 연쇄되어 공격력의 (120 + 35×★)% 피해와 3초 감전을 남긴다",
		"mult": 1.2, "mult_star": 0.35, "count": 2, "radius": 9.0,
	},
	"crow_feather": {
		"name": "삼족오의 깃털", "epithet": "태양을 품은 황금 깃털",
		"desc": "세 발 달린 태양의 새 삼족오가 떨어뜨린 깃털. 연계의 불씨를 폭풍으로 키운다.",
		"color": Color(1.0, 0.56, 0.28), "icon": "relic_crow_feather.png",
		"passive": {"skill_pct": 0.03, "ult_gain": 0.02},
		"trigger": "combo", "cd": 3.0,
		"res_name": "삼족오의 업화",
		"res_desc": "상태이상 연계 콤보가 폭발하면 삼족오의 불길이 번져 주위 4.2m 적에게 공격력의 (200 + 50×★)% 피해와 4초 화상을 입힌다",
		"mult": 2.0, "mult_star": 0.5, "radius": 4.2,
	},
	"dokkaebi_hat": {
		"name": "도깨비 감투", "epithet": "쓰면 모습을 감추는 요술 감투",
		"desc": "도깨비들이 밤마다 쓰는 신비한 감투. 위기에 닿으면 주인을 그림자 속으로 숨긴다.",
		"color": Color(0.78, 0.56, 1.0), "icon": "relic_dokkaebi_hat.png",
		"passive": {"move": 0.02, "dodge_cd": 0.03},
		"trigger": "hurt", "cd": 12.0,
		"res_name": "감투의 기습",
		"res_desc": "피격 시 감투의 가호로 최대 체력의 (6 + 3×★)% 보호막을 얻고 안개보 쿨타임을 초기화하며 주위 3.2m 적을 0.8초 기절시킨다",
		"mult": 0.06, "mult_star": 0.03, "radius": 3.2,
	},
	"wave_flute": {
		"name": "만파식적 피리", "epithet": "파도를 잠재우는 신비의 피리",
		"desc": "불면 파도가 잠들고 부르면 만파가 일어난다는 대나무 피리.",
		"color": Color(0.42, 0.82, 1.0), "icon": "relic_wave_flute.png",
		"passive": {"hp_pct": 0.03, "regen_pct": 0.0015},
		"trigger": "ult", "cd": 15.0,
		"res_name": "만파의 메아리",
		"res_desc": "각성비기 발동 시 5초간 공격력 +(8 + 2×★)%와 최대 체력 (10 + 2×★)% 회복, 주위 5m에 만파 파동 (150 + 40×★)% 피해",
		"mult": 1.5, "mult_star": 0.4, "radius": 5.0,
	},
	"heaven_mirror": {
		"name": "태고의 천경", "epithet": "하늘의 이치를 비추는 거울",
		"desc": "태고의 하늘이 스며든 팔각 거울. 공격에 닿은 이치를 그대로 되비춘다.",
		"color": Color(0.78, 0.86, 1.0), "icon": "relic_heaven_mirror.png",
		"passive": {"def_pct": 0.03, "dmg_reduce": 0.01},
		"trigger": "hit", "cd": 4.0,
		"res_name": "천경의 광채",
		"res_desc": "공격 적중 시 천경의 광채가 대상 주위 3m에 공격력의 (130 + 35×★)% 피해를 주고 4초 표식을 남긴다",
		"mult": 1.3, "mult_star": 0.35, "radius": 3.0,
	},
}

static func relic_def(rid: String) -> Dictionary:
	return RELICS.get(rid, {})

static func relic_star(relics: Dictionary, rid: String) -> int:
	return clampi(int(relics.get(rid, 0)), 0, RELIC_MAX_STAR)

## 현재 ★ → 다음 ★ 승급 비용 (0 = 최대)
static func relic_star_cost(star: int) -> int:
	if star <= 0 or star >= RELIC_MAX_STAR:
		return 0
	return int(RELIC_STAR_SHARDS[clampi(star, 0, RELIC_STAR_SHARDS.size() - 1)])

static func relic_owned_count(relics: Dictionary) -> int:
	var n := 0
	for rid in RELIC_ORDER:
		if relic_star(relics, rid) >= 1:
			n += 1
	return n

static func relic_total_stars(relics: Dictionary) -> int:
	var n := 0
	for rid in RELIC_ORDER:
		n += relic_star(relics, rid)
	return n

## 고유 패시브 1★ 당 수치 텍스트
static func relic_passive_per_star(rid: String) -> String:
	var rd: Dictionary = RELICS.get(rid, {})
	if rd.is_empty():
		return ""
	var pd: Dictionary = rd["passive"]
	var parts: Array = []
	for k in pd.keys():
		var v: float = float(pd[k])
		match str(k):
			"atk_pct": parts.append("공격력 +%d%%/★" % int(round(v * 100.0)))
			"hp_pct": parts.append("최대 체력 +%d%%/★" % int(round(v * 100.0)))
			"def_pct": parts.append("방어력 +%d%%/★" % int(round(v * 100.0)))
			"crit": parts.append("치명타 확률 +%.1f%%/★" % (v * 100.0))
			"crit_mult": parts.append("치명타 피해 +%d%%/★" % int(round(v * 100.0)))
			"skill_pct": parts.append("스킬 피해 +%d%%/★" % int(round(v * 100.0)))
			"ult_gain": parts.append("궁극 게이지 +%d%%/★" % int(round(v * 100.0)))
			"boss_dmg": parts.append("보스 피해 +%d%%/★" % int(round(v * 100.0)))
			"dmg_reduce": parts.append("받는 피해 -%d%%/★" % int(round(v * 100.0)))
			"move": parts.append("이동속도 +%d%%/★" % int(round(v * 100.0)))
			"dodge_cd": parts.append("회피 쿨 -%d%%/★" % int(round(v * 100.0)))
			"regen_pct": parts.append("초당 재생 +%.2f%%/★" % (v * 100.0))
	return " · ".join(parts)

## 현재 ★ 기준 고유 패시브 합계 텍스트
static func relic_passive_total(rid: String, star: int) -> String:
	var rd: Dictionary = RELICS.get(rid, {})
	if rd.is_empty() or star <= 0:
		return ""
	var pd: Dictionary = rd["passive"]
	var parts: Array = []
	for k in pd.keys():
		var v: float = float(pd[k]) * float(star)
		match str(k):
			"atk_pct": parts.append("공격력 +%d%%" % int(round(v * 100.0)))
			"hp_pct": parts.append("최대 체력 +%d%%" % int(round(v * 100.0)))
			"def_pct": parts.append("방어력 +%d%%" % int(round(v * 100.0)))
			"crit": parts.append("치명타 확률 +%.1f%%" % (v * 100.0))
			"crit_mult": parts.append("치명타 피해 +%d%%" % int(round(v * 100.0)))
			"skill_pct": parts.append("스킬 피해 +%d%%" % int(round(v * 100.0)))
			"ult_gain": parts.append("궁극 게이지 +%d%%" % int(round(v * 100.0)))
			"boss_dmg": parts.append("보스 피해 +%d%%" % int(round(v * 100.0)))
			"dmg_reduce": parts.append("받는 피해 -%d%%" % int(round(v * 100.0)))
			"move": parts.append("이동속도 +%d%%" % int(round(v * 100.0)))
			"dodge_cd": parts.append("회피 쿨 -%d%%" % int(round(v * 100.0)))
			"regen_pct": parts.append("초당 재생 +%.2f%%" % (v * 100.0))
	return " · ".join(parts)

## 현재 ★ 기준 공명 효과 수치 요약 (★0 = 미해금)
static func relic_resonance_text(rid: String, star: int = 1) -> String:
	var rd: Dictionary = RELICS.get(rid, {})
	if rd.is_empty():
		return ""
	var s: float = float(maxi(1, star))
	var m: float = float(rd["mult"]) + float(rd["mult_star"]) * s
	var head: String = "%s — %s" % [str(rd["res_name"]), str(rd["res_desc"])]
	var nums := ""
	match str(rd["trigger"]):
		"skill": nums = "현재: 피해 %d%% · 회복 4%% · 쿨타임 %.0f초" % [int(round(m * 100.0)), float(rd["cd"])]
		"crit": nums = "현재: 피해 %d%% · 대상 %d명 · 쿨타임 %.0f초" % [int(round(m * 100.0)), int(rd["count"]) + int(s), float(rd["cd"])]
		"combo": nums = "현재: 피해 %d%% · 쿨타임 %.0f초" % [int(round(m * 100.0)), float(rd["cd"])]
		"hurt": nums = "현재: 보호막 %d%% · 쿨타임 %.0f초" % [int(round(m * 100.0)), float(rd["cd"])]
		"ult": nums = "현재: 공격력 +%d%% · 회복 %d%% · 피해 %d%% · 쿨타임 %.0f초" % [int(round((0.08 + 0.02 * s) * 100.0)), int(round((0.10 + 0.02 * s) * 100.0)), int(round(m * 100.0)), float(rd["cd"])]
		"hit": nums = "현재: 피해 %d%% · 쿨타임 %.0f초" % [int(round(m * 100.0)), float(rd["cd"])]
	return head + "\n" + nums

static func relic_res_name(rid: String) -> String:
	return str(RELICS.get(rid, {}).get("res_name", ""))

# ---------------- 구역 (3D 월드) — v0.5.0 8개 구역 대확장 ----------------
# 맵 반경: 마을 68×38 (기존 26×14.4의 2.6배) · 사냥터 60×33 (기존의 2.3배)
const VILLAGE_RECT := Rect2(-34.0, -19.0, 68.0, 38.0)
const HUNT_RECT := Rect2(-30.0, -16.5, 60.0, 33.0)
const ZONE_ORDER := ["village", "bamboo", "fog", "altar", "waste", "cave", "ruins", "pass", "bloodmoon", "abyss"]
const ZONES := {
	"village": {
		"name": "한옥 마을", "short": "마을", "sub": "여명 수련장 · NPC 8명", "gnd": "gnd_village.jpg", "backdrop": "backdrop_village.jpg",
		"sky": Color(0.60, 0.50, 0.42), "ambient": Color(0.95, 0.84, 0.72), "ambient_e": 0.72, "fog": 0.0, "fog_col": Color(0.85, 0.72, 0.58),
		"sun_col": Color(1.0, 0.86, 0.66), "sun_e": 1.05, "accent": Color(1.0, 0.72, 0.35),
		"play_rect": VILLAGE_RECT, "safe": true, "lv_min": 1, "lv_max": 5, "rec_power": 0,
		"spawns": [
			{"kind": "kid", "center": Vector2(-12.0, -1.5), "radius": 3.0, "max": 2},
			{"kind": "kid", "center": Vector2(12.5, -1.0), "radius": 3.0, "max": 2},
		],
		"chests": [Vector2(-31.2, -15.6), Vector2(31.0, 15.4), Vector2(-29.4, 16.2)],
		"portal": Vector2(0.0, 16.6), "portal_to": "bamboo", "spawn_point": Vector2(0.0, 13.4),
	},
	"bamboo": {
		"name": "푸른 대숲", "short": "대숲", "sub": "제1 사냥터 · Lv.1~12", "gnd": "gnd_bamboo.jpg", "backdrop": "backdrop_bamboo.jpg",
		"sky": Color(0.16, 0.30, 0.20), "ambient": Color(0.66, 0.86, 0.68), "ambient_e": 0.8, "fog": 0.008, "fog_col": Color(0.42, 0.66, 0.50),
		"sun_col": Color(0.85, 1.0, 0.78), "sun_e": 1.15, "accent": Color(0.35, 0.95, 0.75),
		"play_rect": HUNT_RECT, "lv_min": 1, "lv_max": 12, "rec_power": 200,
		"spots": [
			{"name": "제1무리 · 대숲 입구", "kind": "bamboo", "center": Vector2(-16.0, -8.0), "count": 6, "radius": 2.6},
			{"name": "제2무리 · 이끼 못", "kind": "toad", "center": Vector2(16.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제3무리 · 깊은 대숲", "kind": "bamboo", "center": Vector2(-15.0, 8.0), "count": 6, "radius": 2.6},
			{"name": "제4무리 · 사당 언덕", "kind": "toad", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.4, -14.6), Vector2(28.2, 14.4), Vector2(-27.2, 14.0)],
		"portal": Vector2(0.0, 16.4), "portal_to": "fog", "spawn_point": Vector2(0.0, 13.4),
	},
	"fog": {
		"name": "안개 기슭", "short": "안개", "sub": "제2 사냥터 · Lv.12~25", "gnd": "gnd_fog.jpg", "backdrop": "backdrop_fog.jpg",
		"sky": Color(0.20, 0.26, 0.32), "ambient": Color(0.72, 0.82, 0.92), "ambient_e": 0.78, "fog": 0.016, "fog_col": Color(0.62, 0.72, 0.82),
		"sun_col": Color(0.78, 0.88, 1.0), "sun_e": 1.0, "accent": Color(0.55, 0.85, 1.0),
		"play_rect": HUNT_RECT, "lv_min": 12, "lv_max": 25, "rec_power": 1200,
		"spots": [
			{"name": "제1무리 · 안개 입구", "kind": "wraith", "center": Vector2(-18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제2무리 · 핀숲 고개", "kind": "toad", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.2},
			{"name": "제3무리 · 이끼 바위", "kind": "bamboo", "center": Vector2(18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 망령 길", "kind": "wraith", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.4},
			{"name": "제5무리 · 사냥꾼 둔덕", "kind": "hunter", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.2, -14.2), Vector2(28.4, 14.2), Vector2(22.0, -14.8)],
		"portal": Vector2(0.0, 16.4), "portal_to": "altar", "spawn_point": Vector2(0.0, 13.4), "world_boss": "gumiho",
	},
	"altar": {
		"name": "구름 제단", "short": "제단", "sub": "제3 사냥터 · Lv.25~40", "gnd": "gnd_altar.jpg", "backdrop": "backdrop_altar.jpg",
		"sky": Color(0.14, 0.06, 0.08), "ambient": Color(0.82, 0.66, 0.66), "ambient_e": 0.68, "fog": 0.010, "fog_col": Color(0.5, 0.2, 0.22),
		"sun_col": Color(1.0, 0.72, 0.66), "sun_e": 0.95, "accent": Color(1.0, 0.28, 0.22),
		"play_rect": HUNT_RECT, "lv_min": 25, "lv_max": 40, "rec_power": 4000,
		"spots": [
			{"name": "제1무리 · 제단 앞뜰", "kind": "wraith", "center": Vector2(-17.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제2무리 · 토템 회랑", "kind": "toad", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.2},
			{"name": "제3무리 · 붉은 화로", "kind": "hunter", "center": Vector2(17.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 혈월 언덕", "kind": "hunter", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.4},
			{"name": "제5무리 · 제단 뒤편", "kind": "wraith", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.4, -14.4), Vector2(28.4, 14.4), Vector2(-27.8, 13.8)],
		"portal": Vector2(0.0, 16.4), "portal_to": "waste", "spawn_point": Vector2(0.0, 13.4), "boss_pos": Vector2(0.0, -12.6), "boss_kind": "boss", "world_boss": "iron",
	},
	"waste": {
		"name": "황무지 옛터", "short": "황무지", "sub": "제4 사냥터 · Lv.40~55", "gnd": "gnd_waste.jpg", "backdrop": "backdrop_waste.jpg",
		"sky": Color(0.55, 0.38, 0.22), "ambient": Color(1.0, 0.86, 0.68), "ambient_e": 0.82, "fog": 0.006, "fog_col": Color(0.86, 0.68, 0.46),
		"sun_col": Color(1.0, 0.82, 0.55), "sun_e": 1.15, "accent": Color(1.0, 0.72, 0.35),
		"play_rect": HUNT_RECT, "lv_min": 40, "lv_max": 55, "rec_power": 10000,
		"spots": [
			{"name": "제1무리 · 무너진 성문", "kind": "waste_imp", "center": Vector2(-18.0, -8.0), "count": 5, "radius": 2.6},
			{"name": "제2무리 · 모래 구덩이", "kind": "dune_serpent", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.4},
			{"name": "제3무리 · 석탑 터", "kind": "ruin_golem", "center": Vector2(18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 마른 해자", "kind": "waste_imp", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.6},
			{"name": "제5무리 · 성벽 그늘", "kind": "dune_serpent", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.4, -14.4), Vector2(28.4, 14.4), Vector2(22.0, -14.8)],
		"portal": Vector2(0.0, 16.4), "portal_to": "cave", "spawn_point": Vector2(0.0, 13.4), "boss_pos": Vector2(0.0, -12.6), "boss_kind": "boss_waste",
	},
	"cave": {
		"name": "독기 동굴", "short": "동굴", "sub": "제5 사냥터 · Lv.55~72", "gnd": "gnd_cave.jpg", "backdrop": "backdrop_cave.jpg",
		"sky": Color(0.05, 0.10, 0.08), "ambient": Color(0.55, 0.82, 0.66), "ambient_e": 0.72, "fog": 0.014, "fog_col": Color(0.18, 0.42, 0.30),
		"sun_col": Color(0.70, 1.0, 0.82), "sun_e": 0.85, "accent": Color(0.45, 0.95, 0.55),
		"play_rect": HUNT_RECT, "lv_min": 55, "lv_max": 72, "rec_power": 25000,
		"spots": [
			{"name": "제1무리 · 버섯 굴", "kind": "shroom", "center": Vector2(-18.0, -8.0), "count": 5, "radius": 2.6},
			{"name": "제2무리 · 박쥐 지붕", "kind": "cave_bat", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.4},
			{"name": "제3무리 · 독룡 둥지", "kind": "venom_warden", "center": Vector2(18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 지하 호수", "kind": "shroom", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.6},
			{"name": "제5무리 · 종유석 회랑", "kind": "cave_bat", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.2, -14.4), Vector2(28.4, 14.4), Vector2(-22.0, -14.8)],
		"portal": Vector2(0.0, 16.4), "portal_to": "ruins", "spawn_point": Vector2(0.0, 13.4), "boss_pos": Vector2(0.0, -12.6), "boss_kind": "boss_cave",
	},
	"ruins": {
		"name": "망령의 폐허", "short": "폐허", "sub": "제6 사냥터 · Lv.72~88", "gnd": "gnd_ruins.jpg", "backdrop": "backdrop_ruins.jpg",
		"sky": Color(0.12, 0.10, 0.20), "ambient": Color(0.72, 0.68, 0.95), "ambient_e": 0.76, "fog": 0.012, "fog_col": Color(0.42, 0.38, 0.62),
		"sun_col": Color(0.82, 0.80, 1.0), "sun_e": 0.95, "accent": Color(0.72, 0.58, 1.0),
		"play_rect": HUNT_RECT, "lv_min": 72, "lv_max": 88, "rec_power": 55000,
		"spots": [
			{"name": "제1무리 · 무너진 궁문", "kind": "ruin_knight", "center": Vector2(-18.0, -8.0), "count": 5, "radius": 2.6},
			{"name": "제2무리 · 비명 정원", "kind": "wail_moth", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.4},
			{"name": "제3무리 · 망령 대궐", "kind": "wraith_lord", "center": Vector2(18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 부서진 회랑", "kind": "ruin_knight", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.6},
			{"name": "제5무리 · 유령 등불길", "kind": "wail_moth", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.4, -14.4), Vector2(28.2, 14.4), Vector2(22.0, -14.8)],
		"portal": Vector2(0.0, 16.4), "portal_to": "pass", "spawn_point": Vector2(0.0, 13.4), "boss_pos": Vector2(0.0, -12.6), "boss_kind": "boss_ruins",
	},
	"pass": {
		"name": "귀문관 고갯마루", "short": "귀문관", "sub": "제7 사냥터 · Lv.88~105", "gnd": "gnd_pass.jpg", "backdrop": "backdrop_pass.jpg",
		"sky": Color(0.10, 0.06, 0.14), "ambient": Color(0.86, 0.68, 0.74), "ambient_e": 0.72, "fog": 0.012, "fog_col": Color(0.46, 0.24, 0.32),
		"sun_col": Color(1.0, 0.74, 0.74), "sun_e": 0.95, "accent": Color(0.55, 0.72, 1.0),
		"play_rect": HUNT_RECT, "lv_min": 88, "lv_max": 105, "rec_power": 110000,
		"spots": [
			{"name": "제1무리 · 귀문 앞길", "kind": "gate_guard", "center": Vector2(-18.0, -8.0), "count": 5, "radius": 2.6},
			{"name": "제2무리 · 귀화 벌판", "kind": "ghostfire", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.4},
			{"name": "제3무리 · 귀왕의 자리", "kind": "pass_king", "center": Vector2(18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 사슬 다리", "kind": "gate_guard", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.6},
			{"name": "제5무리 · 바람 고개", "kind": "ghostfire", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.4, -14.4), Vector2(28.4, 14.4), Vector2(-22.0, -14.8)],
		"portal": Vector2(0.0, 16.4), "portal_to": "bloodmoon", "spawn_point": Vector2(0.0, 13.4), "boss_pos": Vector2(0.0, -12.6), "boss_kind": "boss_pass",
	},
	"bloodmoon": {
		"name": "혈월 마궁", "short": "혈월", "sub": "제8 사냥터 · Lv.105~125", "gnd": "gnd_bloodmoon.jpg", "backdrop": "backdrop_bloodmoon.jpg",
		"sky": Color(0.16, 0.04, 0.06), "ambient": Color(0.92, 0.62, 0.64), "ambient_e": 0.68, "fog": 0.012, "fog_col": Color(0.52, 0.16, 0.22),
		"sun_col": Color(1.0, 0.66, 0.62), "sun_e": 0.95, "accent": Color(1.0, 0.36, 0.42),
		"play_rect": HUNT_RECT, "lv_min": 105, "lv_max": 125, "rec_power": 120000,
		"spots": [
			{"name": "제1무리 · 마궁 성문", "kind": "moon_reaper", "center": Vector2(-18.0, -8.0), "count": 5, "radius": 2.6},
			{"name": "제2무리 · 붉은 회랑", "kind": "moon_archer", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.4},
			{"name": "제3무리 · 월광 제단", "kind": "moon_priest", "center": Vector2(18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 사슬 옥좌", "kind": "moon_reaper", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.6},
			{"name": "제5무리 · 혈월 정원", "kind": "moon_archer", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.4, -14.4), Vector2(28.2, 14.4), Vector2(22.0, -14.8)],
		"portal": Vector2(0.0, 16.4), "portal_to": "abyss", "spawn_point": Vector2(0.0, 13.4), "boss_pos": Vector2(0.0, -12.6), "boss_kind": "boss_moon",
	},
	"abyss": {
		"name": "태고의 심연", "short": "심연", "sub": "제9 사냥터 · Lv.130~150+", "gnd": "gnd_abyss.jpg", "backdrop": "backdrop_abyss.jpg",
		"sky": Color(0.03, 0.05, 0.10), "ambient": Color(0.58, 0.72, 0.95), "ambient_e": 0.7, "fog": 0.016, "fog_col": Color(0.14, 0.24, 0.44),
		"sun_col": Color(0.66, 0.82, 1.0), "sun_e": 0.9, "accent": Color(0.42, 0.72, 1.0),
		"play_rect": HUNT_RECT, "lv_min": 130, "lv_max": 150, "rec_power": 350000,
		"spots": [
			{"name": "제1무리 · 원시의 나락", "kind": "abyss_serpent", "center": Vector2(-18.0, -8.0), "count": 5, "radius": 2.6},
			{"name": "제2무리 · 망혼 회랑", "kind": "abyss_wraith", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.4},
			{"name": "제3무리 · 수호신의 문", "kind": "abyss_guardian", "center": Vector2(18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 태고의 제단", "kind": "abyss_serpent", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.6},
			{"name": "제5무리 · 심연 끝자락", "kind": "abyss_wraith", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [Vector2(-28.2, -14.4), Vector2(28.4, 14.4), Vector2(-22.0, -14.8)],
		"portal": Vector2(0.0, 16.4), "portal_to": "village", "spawn_point": Vector2(0.0, 13.4), "boss_pos": Vector2(0.0, -12.6), "boss_kind": "boss_abyss",
	},
	"mirror": {
		"name": "이면 사냥터", "short": "이면", "sub": "고스펙 무한 도전 · 1~20단계", "gnd": "gnd_pass.jpg", "backdrop": "backdrop_pass.jpg",
		"sky": Color(0.05, 0.03, 0.10), "ambient": Color(0.72, 0.62, 0.92), "ambient_e": 0.74, "fog": 0.014, "fog_col": Color(0.32, 0.2, 0.5),
		"sun_col": Color(0.82, 0.7, 1.0), "sun_e": 0.9, "accent": Color(0.78, 0.55, 1.0),
		"play_rect": HUNT_RECT, "lv_min": 1, "lv_max": 99, "rec_power": 90000, "mirror": true,
		"spots": [
			{"name": "제1무리 · 이면 귀문", "kind": "gate_guard", "center": Vector2(-18.0, -8.0), "count": 5, "radius": 2.6},
			{"name": "제2무리 · 이면 귀화", "kind": "ghostfire", "center": Vector2(0.0, -4.6), "count": 5, "radius": 2.4},
			{"name": "제3무리 · 이면 귀왕", "kind": "pass_king", "center": Vector2(18.0, -8.0), "count": 5, "radius": 2.4},
			{"name": "제4무리 · 이면 망령", "kind": "wraith_lord", "center": Vector2(-15.0, 8.0), "count": 5, "radius": 2.6},
			{"name": "제5무리 · 이면 기사", "kind": "ruin_knight", "center": Vector2(15.0, 8.0), "count": 5, "radius": 2.4},
		],
		"chests": [],
		"portal": Vector2(0.0, 16.4), "portal_to": "village", "spawn_point": Vector2(0.0, 13.4),
	},
}

## 현재 구역의 플레이 영역 (마을/사냥터 대확장 반영)
static func zone_rect(zone_id: String) -> Rect2:
	if ZONES.has(zone_id) and ZONES[zone_id].has("play_rect"):
		return ZONES[zone_id]["play_rect"]
	return PLAY_RECT

## v0.5.0 스팟 몰이사냥 — 처치 후 빠른 리젠 (3.5~4.5초)
const SPOT_RESPAWN_MIN := 3.5
const SPOT_RESPAWN_MAX := 4.5

static func zone_spot_count(zone_id: String) -> int:
	if ZONES.has(zone_id):
		var zd: Dictionary = ZONES[zone_id]
		if zd.has("spots"):
			return (zd["spots"] as Array).size()
		return (zd.get("spawns", []) as Array).size()
	return 0

static func zone_monster_total(zone_id: String) -> int:
	if not ZONES.has(zone_id):
		return 0
	var zd: Dictionary = ZONES[zone_id]
	var n := 0
	if zd.has("spots"):
		for s in zd["spots"]:
			n += int(s["count"])
	else:
		for s2 in zd.get("spawns", []):
			n += int(s2["max"])
	return n

## 현재 레벨·전투력 기준 추천 구역 (성장 로드맵 · 월드맵 [추천] 뱃지용)
static func recommended_zone(level: int, power: float) -> String:
	var best := "bamboo"
	for z in ZONE_ORDER:
		var zd: Dictionary = ZONES[z]
		if bool(zd.get("safe", false)):
			continue
		var lv_min: int = int(zd.get("lv_min", 1))
		var rec: float = float(zd.get("rec_power", 0))
		if level >= lv_min or power >= rec:
			best = str(z)
	return best

## 숨겨진 보물상자 보상 (구역별 3개 · 총 24개)
const CHEST_REWARDS := {
	"village": [
		{"gold": 150, "skill": "whirl", "stones": 2, "yeongdan": "low", "gi": 2},
		{"gold": 120, "codex": 1, "hp_pot": 3, "yeongdan": "low", "gi": 2},
		{"gold": 200, "outfit": "azure", "stones": 3, "yeongdan": "low", "gi": 3},
	],
	"bamboo": [
		{"gold": 220, "skill": "galedash", "stones": 3, "yeongdan": "low", "gi": 3},
		{"gold": 180, "talisman": "rabbit", "yeongdan": "low", "gi": 3},
		{"gold": 260, "mount": "tiger", "stones": 4, "yeongdan": "mid", "gi": 4},
	],
	"fog": [
		{"gold": 300, "skill": "curse", "stones": 4, "yeongdan": "mid", "gi": 4},
		{"gold": 240, "talisman": "lotus", "break": 1, "yeongdan": "mid", "gi": 4},
		{"gold": 320, "codex": 1, "skill": "skylight", "stones": 5, "yeongdan": "mid", "gi": 5},
	],
	"altar": [
		{"gold": 450, "skill": "meteor", "stones": 6, "yeongdan": "mid", "gi": 5},
		{"gold": 400, "outfit": "crimson", "break": 1, "yeongdan": "high", "gi": 6},
		{"gold": 500, "talisman": "phoenix", "mount": "lion", "break": 2, "stones": 6, "yeongdan": "high", "gi": 7},
	],
	"waste": [
		{"gold": 3200, "stones": 14, "break": 2, "yeongdan": "mid", "gi": 8},
		{"gold": 3600, "talisman": "dokkaebi", "break": 3, "yeongdan": "mid", "gi": 9},
		{"gold": 4200, "codex": 1, "stones": 18, "break": 3, "yeongdan": "high", "gi": 10},
	],
	"cave": [
		{"gold": 6500, "stones": 24, "break": 4, "yeongdan": "high", "gi": 12},
		{"gold": 7200, "talisman": "butterfly", "break": 5, "yeongdan": "high", "gi": 13},
		{"gold": 8200, "codex": 1, "stones": 32, "break": 5, "yeongdan": "high", "gi": 15},
	],
	"ruins": [
		{"gold": 11500, "stones": 36, "break": 6, "yeongdan": "high", "gi": 16},
		{"gold": 12800, "outfit": "gold", "break": 7, "yeongdan": "high", "gi": 18},
		{"gold": 14200, "talisman": "phoenix", "stones": 46, "break": 8, "yeongdan": "high", "gi": 20},
	],
	"pass": [
		{"gold": 19000, "stones": 54, "break": 9, "yeongdan": "high", "gi": 22},
		{"gold": 21500, "outfit": "shadow", "codex": 1, "break": 10, "yeongdan": "high", "gi": 24},
		{"gold": 25000, "stones": 68, "break": 12, "yeongdan": "high", "gi": 28},
	],
	"bloodmoon": [
		{"gold": 42000, "stones": 86, "break": 14, "yeongdan": "high", "gi": 30},
		{"gold": 46000, "talisman": "phoenix", "break": 15, "yeongdan": "high", "gi": 32},
		{"gold": 50000, "codex": 1, "stones": 96, "break": 16, "yeongdan": "high", "gi": 36},
	],
	"abyss": [
		{"gold": 68000, "stones": 120, "break": 18, "yeongdan": "high", "gi": 42},
		{"gold": 74000, "talisman": "phoenix", "break": 20, "yeongdan": "high", "gi": 46},
		{"gold": 82000, "codex": 1, "stones": 140, "break": 22, "yeongdan": "high", "gi": 52},
	],
}

## 구역 올클리어(숨은 상자 3/3) 영구 보상 (8구역)
const ZONE_CLEAR_BONUS := {
	"village": {"name": "마을 수호", "desc": "최대 체력 +5% · 방어력 +5%", "hp_pct": 0.05, "def_pct": 0.05},
	"bamboo": {"name": "대숲의 가호", "desc": "공격력 +5%", "atk_pct": 0.05},
	"fog": {"name": "안개의 통찰", "desc": "치명타 확률 +3% · 스킬 피해 +5%", "crit": 0.03, "skill_pct": 0.05},
	"altar": {"name": "구름 제단 정벌", "desc": "공격력 +6% · 궁극기 피해 +10%", "atk_pct": 0.06, "ult_pct": 0.10},
	"waste": {"name": "황무지의 유산", "desc": "공격력 +8% · 최대 체력 +5%", "atk_pct": 0.08, "hp_pct": 0.05},
	"cave": {"name": "독기 정화", "desc": "공격력 +8% · 치명타 확률 +4%", "atk_pct": 0.08, "crit": 0.04},
	"ruins": {"name": "망령의 안식", "desc": "공격력 +10% · 스킬 피해 +10%", "atk_pct": 0.10, "skill_pct": 0.10},
	"pass": {"name": "귀문 봉인", "desc": "공격력 +12% · 궁극기 피해 +15% · 최대 체력 +10%", "atk_pct": 0.12, "ult_pct": 0.15, "hp_pct": 0.10},
	"bloodmoon": {"name": "혈월 마궁 정벌", "desc": "공격력 +15% · 치명타 확률 +5% · 치명타 피해 +15%", "atk_pct": 0.15, "crit": 0.05, "crit_mult": 0.15},
	"abyss": {"name": "태고의 심연 봉인", "desc": "공격력 +20% · 최대 체력 +15% · 모든 피해 +10%", "atk_pct": 0.20, "hp_pct": 0.15, "all_dmg": 0.10},
}

# ---------------- v0.5.0 기능별 NPC 8명 (한옥 마을 대광장) ----------------
const NPC_ORDER := ["elder", "merchant", "gold_merchant", "skill_master", "smith", "outfit_master", "guild_master", "dungeon_keeper"]
const NPCS := {
	"elder": {"name": "촌장 달구", "sprite": "npc_elder.png", "h": 3.0, "pos": Vector2(-8.0, -12.2), "color": Color(1.0, 0.9, 0.62),
		"action": "roadmap", "tab": 11, "role": "이야기·가이드 · 성장 로드맵"},
	"merchant": {"name": "잡화상 복이", "sprite": "npc_merchant.png", "h": 2.8, "pos": Vector2(8.0, -12.2), "color": Color(0.95, 0.78, 1.0),
		"action": "shop", "tab": 4, "shop_mode": 0, "role": "물약·강화 재료 엽전 상점"},
	"gold_merchant": {"name": "금전상 금옥", "sprite": "npc_gold.png", "h": 2.9, "pos": Vector2(21.0, -7.0), "color": Color(1.0, 0.82, 0.35),
		"action": "shop", "tab": 4, "shop_mode": 1, "role": "금전 전용 재화·보조 상점"},
	"skill_master": {"name": "도술사부 라심", "sprite": "npc_skill.png", "h": 3.1, "pos": Vector2(-21.0, -6.0), "color": Color(0.78, 0.65, 1.0),
		"action": "tab", "tab": 9, "role": "도술 돌파·각성·특수 도술"},
	"smith": {"name": "대장장이 쇠돌", "sprite": "npc_smith.png", "h": 3.2, "pos": Vector2(-24.0, 7.0), "color": Color(1.0, 0.6, 0.4),
		"action": "tab", "tab": 6, "role": "장비 강화·개방·돌파 & 대장간 도안"},
	"outfit_master": {"name": "외형상 청화", "sprite": "npc_outfit.png", "h": 2.9, "pos": Vector2(24.0, 7.0), "color": Color(0.55, 0.95, 0.85),
		"action": "tab", "tab": 3, "role": "의복·탈것·외형 꾸미기"},
	"guild_master": {"name": "문파사부 백운", "sprite": "npc_guild.png", "h": 3.1, "pos": Vector2(0.0, -15.6), "color": Color(0.72, 0.88, 1.0),
		"action": "tab", "tab": 5, "role": "여명 문파·협력수련·분신 토벌령·문파 전장"},
	"dungeon_keeper": {"name": "비경지기 미누", "sprite": "npc_dungeon.png", "h": 2.7, "pos": Vector2(0.0, 11.6), "color": Color(0.55, 0.9, 1.0),
		"action": "tab", "tab": 8, "role": "비경 3종 & 수련의 탑 입장"},
}

## 금전상 금옥 — 금전 전용 보조 상점 (v0.5.0)
const GOLD_SHOP := [
	{"id": "g_breakstone", "name": "돌파석 3개", "desc": "개방·돌파 재료", "price": 3, "icon": "icon_breakstone.png", "kind": "break", "n": 3},
	{"id": "g_stones", "name": "강화석 20개", "desc": "+100 강화 재료", "price": 2, "icon": "icon_stone.png", "kind": "stones", "n": 20},
	{"id": "g_yeongdan", "name": "상급 영단 2개", "desc": "고급 장비·돌파석 확률", "price": 5, "icon": "icon_yeongdan_high.png", "kind": "yeongdan_high", "n": 2},
	{"id": "g_shards", "name": "도술 조각 3개", "desc": "도술 돌파·각성·해금", "price": 6, "icon": "icon_shard.png", "kind": "shards", "n": 3},
	{"id": "g_gistone", "name": "기운석 10개", "desc": "기운 발현·내면의 길", "price": 4, "icon": "icon_gi.png", "kind": "gi", "n": 10},
	{"id": "g_tokens", "name": "무용의 증표 2개", "desc": "문파 특수 도술 재료", "price": 8, "icon": "icon_token.png", "kind": "tokens", "n": 2},
	{"id": "g_bp_hero", "name": "영웅 제작 도안", "desc": "무작위 영웅 도안 1장", "price": 10, "icon": "icon_blueprint.png", "kind": "blueprint3", "n": 1},
	{"id": "g_bp_leg", "name": "전설 제작 도안", "desc": "무작위 전설 도안 1장", "price": 24, "icon": "icon_blueprint.png", "kind": "blueprint4", "n": 1},
]

## v0.5.0 성장 로드맵 (Lv.1~99) 마일스톤
const ROADMAP := [
	{"lv": 1, "title": "1장 · 여명의 시작", "desc": "푸른 대숲 (Lv.1~12 · 전투력 200+) — 기본 도술 덱과 각성비기", "zone": "bamboo"},
	{"lv": 12, "title": "2장 · 안개 기슭", "desc": "안개 기슭 (Lv.12~25 · 전투력 1,200+) — 정예 사냥꾼·화첩·부적 세트", "zone": "fog"},
	{"lv": 25, "title": "3장 · 구름 제단", "desc": "구름 제단 (Lv.25~40 · 전투력 4,000+) — 필드 보스 적혈 도깨비왕", "zone": "altar"},
	{"lv": 40, "title": "4장 · 황무지 옛터", "desc": "황무지 옛터 (Lv.40~55 · 전투력 10,000+) — 신규 요괴·모래 폭군", "zone": "waste"},
	{"lv": 50, "title": "Lv.50 · 초월 강화 해금", "desc": "+50 개방 이후 +51~+100 초월 강화 (돌파·각성 연계) · 비경·문파 전장", "zone": "waste"},
	{"lv": 55, "title": "5장 · 독기 동굴", "desc": "독기 동굴 (Lv.55~72 · 전투력 25,000+) — 독버섯귀·독룡 대왕", "zone": "cave"},
	{"lv": 72, "title": "6장 · 망령의 폐허", "desc": "망령의 폐허 (Lv.72~88 · 전투력 55,000+) — 폐허 기사·망령 대공", "zone": "ruins"},
	{"lv": 88, "title": "7장 · 귀문관 고갯마루", "desc": "귀문관 고갯마루 (Lv.88~99+ · 전투력 110,000+) — 귀문 대왕", "zone": "pass"},
	{"lv": 99, "title": "Lv.99 · 여명의 정점", "desc": "8구역 24개 보물상자 올클리어 · +100 만강 · 도술 6돌파·각성 완성", "zone": "pass"},
	{"lv": 105, "title": "8장 · 혈월 마궁", "desc": "혈월 마궁 (Lv.105~125 · 전투력 120,000+) — 혈월 마궁주", "zone": "bloodmoon"},
	{"lv": 130, "title": "9장 · 태고의 심연", "desc": "태고의 심연 (Lv.130~150+ · 전투력 350,000+) — 태고의 주인", "zone": "abyss"},
	{"lv": 150, "title": "Lv.150 · 태고의 도사", "desc": "10구역 30개 보물상자 올클리어 · 칭호 12종 · 최종 성장 완성", "zone": "abyss"},
]

# ---------------- 외형 / 탈것 (능력치 없는 순수 꾸미기) ----------------
const OUTFIT_ORDER := ["default", "azure", "crimson", "gold", "shadow"]
const OUTFITS := {
	"default": {"name": "여명 도포", "dye": Color(1.0, 1.0, 1.0), "desc": "수련자 기본 도포"},
	"azure": {"name": "청람 도포", "dye": Color(0.68, 0.88, 1.12), "desc": "푸른 새벽 빛 염색"},
	"crimson": {"name": "적월 도포", "dye": Color(1.14, 0.70, 0.66), "desc": "혈월 빛 염색"},
	"gold": {"name": "금광 도포", "dye": Color(1.12, 1.02, 0.72), "desc": "여명 금빛 염색"},
	"shadow": {"name": "묵야 도포", "dye": Color(0.62, 0.62, 0.86), "desc": "밤안개 염색"},
}
const MOUNT_ORDER := ["none", "tiger", "lion", "cloudtiger", "blackhorse", "crane"]
const MOUNTS := {
	"none": {"name": "없음", "sprite": "", "h": 0.0, "desc": "직접 걸어 다닙니다"},
	"tiger": {"name": "산군 호랑이", "sprite": "mount_tiger.png", "h": 2.3, "trail": Color(1.0, 0.78, 0.36), "desc": "산을 다스리는 신통한 호랑이"},
	"lion": {"name": "구름 해태", "sprite": "mount_lion.png", "h": 2.3, "trail": Color(0.82, 0.92, 1.0), "desc": "구름을 타고 다니는 해태"},
	"cloudtiger": {"name": "구름 호랑이", "sprite": "mount_cloudtiger.png", "h": 2.5, "trail": Color(0.68, 0.94, 1.0), "desc": "구름 갈기를 휘날리는 신수 호랑이"},
	"blackhorse": {"name": "흑풍마", "sprite": "mount_blackhorse.png", "h": 2.5, "trail": Color(0.66, 0.42, 0.98), "desc": "흑풍을 가르는 검은 준마"},
	"crane": {"name": "청학", "sprite": "mount_crane.png", "h": 2.6, "trail": Color(0.42, 0.86, 1.0), "desc": "하늘을 나는 청빛 선학"},
}

# ---------------- v0.7.0 외형 확장: 갓 · 무기 외형 · 염색 · 오라 (능력치 없는 순수 꾸미기) ----------------
const HAT_ORDER := ["none", "gat", "satgat", "hwangwan", "yeomyeong"]
const HATS := {
	"none": {"name": "없음", "desc": "머리 장식 없음", "color": Color(0, 0, 0, 0), "style": "none"},
	"gat": {"name": "흑립 갓", "desc": "선비의 검은 챙 넓은 갓", "color": Color(0.10, 0.10, 0.13), "style": "gat"},
	"satgat": {"name": "대나무 삿갓", "desc": "대숲 바람을 담은 삿갓", "color": Color(0.86, 0.74, 0.42), "style": "satgat"},
	"hwangwan": {"name": "금관 화관", "desc": "여명을 빚은 황금 빛 관", "color": Color(1.0, 0.82, 0.32), "style": "crown", "emis": 0.8},
	"yeomyeong": {"name": "여명 투관", "desc": "은빛 새벽 갓끈 장식", "color": Color(0.72, 0.86, 1.0), "style": "crown", "emis": 0.9},
}
const WEAPON_SKIN_ORDER := ["none", "dawn_sword", "thunder_fan", "flame_staff", "moon_bow"]
const WEAPON_SKINS := {
	"none": {"name": "없음", "desc": "기본 외형 (무기 표시 없음)", "color": Color(0, 0, 0, 0), "style": "none"},
	"dawn_sword": {"name": "여명검", "desc": "금빛 여명이 서린 장검", "color": Color(1.0, 0.84, 0.42), "style": "sword", "emis": 1.0},
	"thunder_fan": {"name": "뇌전 부채", "desc": "보라 번개가 튀는 부채", "color": Color(0.72, 0.58, 1.0), "style": "fan", "emis": 1.0},
	"flame_staff": {"name": "화염 지팡이", "desc": "불씨가 타오르는 지팡이", "color": Color(1.0, 0.5, 0.2), "style": "staff", "emis": 1.1},
	"moon_bow": {"name": "월광궁", "desc": "청월을 쏘는 은빛 활", "color": Color(0.62, 0.9, 1.0), "style": "bow", "emis": 1.0},
}
const DYE_ORDER := ["none", "sakura", "midnight", "emerald", "royal"]
const DYES := {
	"none": {"name": "기본 염색", "desc": "도포 고유 색", "tint": Color(1.0, 1.0, 1.0)},
	"sakura": {"name": "벚꽃빛", "desc": "분홍빛 엷은 물들임", "tint": Color(1.18, 0.84, 0.96)},
	"midnight": {"name": "청야빛", "desc": "짙은 푸른 밤빛", "tint": Color(0.74, 0.84, 1.18)},
	"emerald": {"name": "벽옥빛", "desc": "맑은 옥빛 물들임", "tint": Color(0.78, 1.16, 0.92)},
	"royal": {"name": "자금빛", "desc": "귀한 자줏빛 금빛", "tint": Color(1.14, 0.82, 1.12)},
}
const AURA_ORDER := ["none", "dawn", "flame", "frost", "storm"]
const AURAS := {
	"none": {"name": "없음", "desc": "오라 표시 없음", "color": Color(0, 0, 0, 0)},
	"dawn": {"name": "여명 오라", "desc": "금빛 여명이 감도는 오라", "color": Color(1.0, 0.82, 0.4)},
	"flame": {"name": "화염 오라", "desc": "붉은 불꽃이 타오는 오라", "color": Color(1.0, 0.4, 0.16)},
	"frost": {"name": "빙월 오라", "desc": "푸른 달빛 서리는 오라", "color": Color(0.5, 0.82, 1.0)},
	"storm": {"name": "뇌풍 오라", "desc": "보랏빛 번개가 감도는 오라", "color": Color(0.68, 0.5, 1.0)},
}

static func effective_dye(outfit_id: String, dye_id: String) -> Color:
	var od: Dictionary = OUTFITS.get(outfit_id, OUTFITS["default"])
	var base: Color = od["dye"]
	var dd: Dictionary = DYES.get(dye_id, DYES["none"])
	var t: Color = dd["tint"]
	return Color(clampf(base.r * t.r, 0.2, 1.6), clampf(base.g * t.g, 0.2, 1.6), clampf(base.b * t.b, 0.2, 1.6), 1.0)

# ---------------- 부적(가호) 세트 ----------------
const TAL_SET_ORDER := ["rabbit", "lotus", "dokkaebi", "butterfly", "phoenix"]
const TAL_SETS := {
	"rabbit": {"name": "월토끼 가호", "icon": "tal_rabbit.png", "color": Color(0.72, 0.86, 1.0),
		"set2": "이동속도 +8%, 안개보 쿨타임 -15%", "set3": "회피 성공 시 궁극 게이지 +40",
		"names": ["월토끼 부적", "달빛 토끼 부적", "옥토끼 수호부", "월궁 토끼 가호"]},
	"lotus": {"name": "연꽃 가호", "icon": "tal_lotus.png", "color": Color(1.0, 0.68, 0.82),
		"set2": "회복량 +20%", "set3": "초당 최대 체력 1.2% 재생",
		"names": ["연꽃 부적", "홍련 부적", "백련 수호부", "천년 연꽃 가호"]},
	"dokkaebi": {"name": "도깨비 가호", "icon": "tal_dokkaebi.png", "color": Color(1.0, 0.5, 0.36),
		"set2": "공격력 +8%", "set3": "스킬 피해 +15%",
		"names": ["도깨비 부적", "붉은 도깨비 부적", "방망이 수호부", "도깨비왕 가호"]},
	"butterfly": {"name": "나비 가호", "icon": "tal_butterfly.png", "color": Color(0.55, 0.78, 1.0),
		"set2": "치명타 확률 +8%", "set3": "치명타 피해 +30%",
		"names": ["나비 부적", "푸른 나비 부적", "환몽 수호부", "천상 나비 가호"]},
	"phoenix": {"name": "봉황 가호", "icon": "tal_phoenix.png", "color": Color(1.0, 0.82, 0.35),
		"set2": "궁극 게이지 획득 +25%", "set3": "궁극기 피해 +30%",
		"names": ["봉황 부적", "주작 부적", "화조 수호부", "봉황 가호"]},
}
const TAL_SLOTS := 5

# ---------------- 장비 ----------------
const GEAR_SLOTS := ["weapon", "armor", "helm", "gloves", "bracelet", "belt"]
const GEAR_SLOT_NAMES := {"weapon": "무기", "armor": "법의", "helm": "투구", "gloves": "장갑", "bracelet": "팔찌", "belt": "허리띠"}
const GEAR_ICONS := {"weapon": "icon_weapon.png", "armor": "icon_armor.png", "helm": "icon_helm.png", "gloves": "icon_gloves.png", "bracelet": "icon_bracelet.png", "belt": "icon_belt.png"}
const GEAR_SLOT_SPECIALTY := {
	"weapon": "무기 유형별 치명·명중·사거리", "armor": "방어 · 체력", "helm": "치명타 확률",
	"gloves": "명중(방어 관통)", "bracelet": "회피(피격 무효)", "belt": "체력 자연회복",
}
const GEAR_NAMES := {
	"weapon": ["무명 부적검", "푸른 기운검", "여명 참월검", "도깨비왕 멸마검", "여명 성검", "천상 파천검"],
	"armor": ["무명 도복", "청람 도포", "도깨비 문갑", "적월 천갑", "여명 천갑", "천상 천갑"],
	"helm": ["무명 두건", "벼림 투구", "도깨비 철모", "신령 면갑", "여명 투관", "천상 투관"],
	"gloves": ["무명 장갑", "가죽 수갑", "도깨비 철장", "신령 비수", "여명 천장", "천상 천장"],
	"bracelet": ["무명 팔찌", "청옥 수환", "도깨비 염주", "신령 월환", "여명 옥환", "천상 옥환"],
	"belt": ["무명 허리띠", "가죽 띠", "도깨비 띠", "신령 옥대", "여명 용대", "천상 용대"],
}
const WEAPON_TYPES := {
	"sword": {"name": "도검", "desc": "방어 + 치명타", "atk_m": 1.00, "icon": "icon_weapon.png"},
	"staff": {"name": "지팡이", "desc": "체력 + 치명타 + 긴 사거리", "atk_m": 0.92, "icon": "icon_weapon.png"},
	"fan": {"name": "부채", "desc": "방어 + 명중", "atk_m": 0.95, "icon": "icon_weapon.png"},
	"bow": {"name": "활", "desc": "체력 + 명중 + 긴 사거리", "atk_m": 0.95, "icon": "icon_weapon.png"},
}
const WEAPON_RARITY_WORD := ["무명", "벼림", "영험", "신령", "여명", "천상"]
# ---- v0.2.0 장비 성장(실패 없는 강화) — v0.5.0 상한 +100 확장 (+50 이후 초월 강화 · 돌파/각성 연계) ----
const ENH_MAX := 100
const ENH_OPEN_REQ := 50
const BREAK_MAX := 3
const AWAKEN_MAX := 2
const ENH_PCT_PER := 0.015
const ENH_HIGH_PCT_PER := 0.02
const OPEN_BONUS := 0.10
const BREAK_PCT_PER := 0.08
const AWAKEN_PCT_PER := 0.20

## v0.5.0 — +51~+100 초월 강화 구간별 개방·돌파·각성 요구치 (단계별 잠금)
## 반환: {"need": 설명, "ok": 통과 여부}
static func enh_gate(it, next_lv: int) -> Dictionary:
	if next_lv <= ENH_OPEN_REQ:
		return {"ok": true, "need": ""}
	GameData.normalize_gear(it)
	if int(it.get("opened", 0)) != 1:
		return {"ok": false, "need": "개방"}
	var brk: int = int(it.get("break_lv", 0))
	var awk: int = int(it.get("awaken", 0))
	if next_lv >= 60 and brk < 1:
		return {"ok": false, "need": "돌파 1단계"}
	if next_lv >= 70 and brk < 2:
		return {"ok": false, "need": "돌파 2단계"}
	if next_lv >= 80 and brk < 3:
		return {"ok": false, "need": "돌파 3단계"}
	if next_lv >= 90 and awk < 1:
		return {"ok": false, "need": "각성 1단계"}
	if next_lv >= 100 and awk < 2:
		return {"ok": false, "need": "각성 2단계"}
	return {"ok": true, "need": ""}

## 강화 배율: +1~+50 1.5%/pt + +51~+100 2.0%/pt
static func enh_mult(enh: int) -> float:
	var lv: int = clampi(enh, 0, ENH_MAX)
	var m: float = 1.0 + ENH_PCT_PER * float(mini(lv, ENH_OPEN_REQ))
	if lv > ENH_OPEN_REQ:
		m += ENH_HIGH_PCT_PER * float(lv - ENH_OPEN_REQ)
	return m

## v0.5.0 — Lv.15 이후 장비 아이템 레벨 성장 가속 계수 (Lv.40~99 구간 수치 급증)
static func ilvl_growth(ilvl: int) -> float:
	return 1.0 + maxf(0.0, float(ilvl) - 15.0) * 0.075

# ---------------- 영단(요괴 구슬) 개봉 ----------------
const YEONGDAN_ORDER := ["low", "mid", "high"]
const YEONGDAN_NAMES := {"low": "하급 영단", "mid": "중급 영단", "high": "상급 영단"}
const YEONGDAN_ICONS := {"low": "icon_yeongdan_low.png", "mid": "icon_yeongdan_mid.png", "high": "icon_yeongdan_high.png"}
const YEONGDAN_COLORS := {"low": Color(0.42, 0.88, 0.52), "mid": Color(0.42, 0.68, 1.0), "high": Color(0.78, 0.52, 1.0)}
const SHARD_EXCHANGE_COST := 3
const SHARD_FALLBACK_GOLD := 400

# ---------------- 문파(길드) 프로토타입 ----------------
const GUILD_NAME := "여명 문파"
const GUILD_LANTERNS := [
	{"id": "power", "name": "적월 석등", "desc": "공격력 +1.5% / Lv", "max": 10, "cost_base": 10, "cost_grow": 5, "atk_pct": 0.015, "color": Color(1.0, 0.55, 0.35)},
	{"id": "guard", "name": "수호 석등", "desc": "체력 +2% · 방어 +2% / Lv", "max": 10, "cost_base": 10, "cost_grow": 5, "hp_pct": 0.02, "def_pct": 0.02, "color": Color(0.55, 0.85, 1.0)},
	{"id": "insight", "name": "통찰 석등", "desc": "스킬 피해 +2% / Lv · Lv.5에 도술 슬롯 +1칸", "max": 10, "cost_base": 10, "cost_grow": 5, "skill_pct": 0.02, "slot_at": 5, "color": Color(1.0, 0.85, 0.42)},
]
const GUILD_WEEKLY_TIERS := [
	{"dmg": 3000.0, "name": "한 줄기 불꽃", "contrib": 25, "stones": 4, "break": 0, "yd_high": 0, "coin": 2, "bp": 0},
	{"dmg": 12000.0, "name": "제단을 흔드는 검", "contrib": 55, "stones": 6, "break": 2, "yd_high": 0, "coin": 5, "bp": 1},
	{"dmg": 40000.0, "name": "혈월을 가르는 자", "contrib": 120, "stones": 10, "break": 4, "yd_high": 1, "coin": 10, "bp": 2},
]
const GUILD_SHOP := [
	{"id": "stones", "name": "강화석 5개", "desc": "장비 강화 재료", "cost": 20, "icon": "icon_stone.png"},
	{"id": "breakstone", "name": "돌파석 1개", "desc": "개방·돌파 재료", "cost": 30, "icon": "icon_breakstone.png"},
	{"id": "yeongdan_mid", "name": "중급 영단 1개", "desc": "개봉 시 재화·도술 조각", "cost": 25, "icon": "icon_yeongdan_mid.png"},
	{"id": "yeongdan_high", "name": "상급 영단 1개", "desc": "고급 장비·돌파석 확률", "cost": 70, "icon": "icon_yeongdan_high.png"},
	{"id": "shards", "name": "도술 조각 2개", "desc": "3개 모아 미보유 도술 해금", "cost": 35, "icon": "icon_shard.png"},
	{"id": "talisman", "name": "고급 부적 봉투", "desc": "고급 확정 + 희귀 확률", "cost": 60, "icon": "tal_dokkaebi.png"},
]
## v0.4.0 문파 상점 2페이지 — 특수 도술 4종 (공헌도 + 무용의 증표로 해금)
const GUILD_SKILL_SHOP := [
	{"id": "skill_dawn_roar", "skill": "dawn_roar", "name": "특수 도술 · 여명의 함성", "desc": "주위 기절 + 회복 15% + 공격력 버프", "cost": 80, "tokens": 2, "icon": "sk_dawn_roar.png", "color": Color(1.0, 0.85, 0.45)},
	{"id": "skill_chain_bolt", "skill": "chain_bolt", "name": "특수 도술 · 번개 연쇄", "desc": "적 7명 연쇄 번개 · [감전]", "cost": 80, "tokens": 2, "icon": "sk_chain_bolt.png", "color": Color(0.72, 0.52, 1.0)},
	{"id": "skill_life_spring", "skill": "life_spring", "name": "특수 도술 · 생명의 샘", "desc": "10초 회복·피해 장판", "cost": 80, "tokens": 2, "icon": "sk_life_spring.png", "color": Color(0.42, 0.92, 0.6)},
	{"id": "skill_eclipse_advance", "skill": "eclipse_advance", "name": "특수 도술 · 월식 진격", "desc": "돌진 + 월식 장판 [저주]", "cost": 80, "tokens": 2, "icon": "sk_eclipse_advance.png", "color": Color(0.55, 0.88, 1.0)},
]
## v0.7.0 — 문파 창고(재물 보관 · 창고 포인트) + 문파 공헌 버프 3종(공격력/경험치/드랍률)
const GUILD_WAREHOUSE_ORDER := ["stones", "gistone", "yeongdan_high"]
const GUILD_WAREHOUSE := {
	"stones": {"name": "강화석", "unit": 5, "points": 2, "icon": "icon_stone.png", "field": "stones"},
	"gistone": {"name": "기운석", "unit": 1, "points": 3, "icon": "icon_gi.png", "field": "gi_stones"},
	"yeongdan_high": {"name": "상급 영단", "unit": 1, "points": 6, "icon": "icon_yeongdan_high.png", "field": "yeongdan_high"},
}
const GUILD_BUFFS := [
	{"id": "atk", "name": "전투의 가호", "desc": "공격력 +4% / Lv (최대 Lv.5)", "max": 5, "cost_base": 30, "cost_grow": 20, "per": 0.04, "color": Color(1.0, 0.55, 0.35)},
	{"id": "exp", "name": "수련의 가호", "desc": "경험치 획득 +5% / Lv (최대 Lv.5)", "max": 5, "cost_base": 35, "cost_grow": 20, "per": 0.05, "color": Color(0.55, 0.85, 1.0)},
	{"id": "drop", "name": "수확의 가호", "desc": "엽전·드랍률 +4% / Lv (최대 Lv.5)", "max": 5, "cost_base": 35, "cost_grow": 20, "per": 0.04, "color": Color(1.0, 0.82, 0.4)},
]
const GUILD_BUFF_MAX := 5

static func guild_buff_cost(idx: int, lv: int) -> int:
	if idx < 0 or idx >= GUILD_BUFFS.size():
		return 0
	var bd: Dictionary = GUILD_BUFFS[idx]
	if lv >= int(bd["max"]):
		return 0
	return int(bd["cost_base"]) + lv * int(bd["cost_grow"])

static func guild_warehouse_points(wh: Dictionary) -> int:
	var pts := 0
	for k in GUILD_WAREHOUSE_ORDER:
		pts += int(wh.get(k, 0)) * int(GUILD_WAREHOUSE[k]["points"])
	return pts

# =====================================================================
#  v0.4.0 — 기운 발현(별자리 노드) · 내면의 길(잠재 옵션 감정)
# =====================================================================
const GI_BRANCH_ORDER := ["atk", "def", "hp", "crit", "acc"]
const GI_NODE_MAX := 6
const GI_NODE_COST := [1, 2, 2, 3, 3, 4]
const GI_BRANCHES := {
	"atk": {"name": "공격", "desc": "공격력 +2% / 노드", "color": Color(1.0, 0.55, 0.35), "per": 0.02, "full": "공격력 +5% 추가"},
	"def": {"name": "방어", "desc": "방어력 +2% / 노드", "color": Color(0.55, 0.82, 1.0), "per": 0.02, "full": "방어력 +5% 추가"},
	"hp": {"name": "생명", "desc": "최대 체력 +2.5% / 노드", "color": Color(0.5, 0.92, 0.6), "per": 0.025, "full": "최대 체력 +6% 추가"},
	"crit": {"name": "치명", "desc": "치명타 확률 +0.6% / 노드", "color": Color(1.0, 0.82, 0.35), "per": 0.006, "full": "치명타 피해 +8% 추가"},
	"acc": {"name": "명중", "desc": "명중 +3 / 노드 (방어 관통)", "color": Color(0.82, 0.68, 1.0), "per": 3.0, "full": "명중 +8 · 스킬 피해 +3%"},
}

static func gi_node_cost(n: int) -> int:
	if n < 0 or n >= GI_NODE_MAX:
		return 0
	return int(GI_NODE_COST[n])

static func gi_full_nodes() -> int:
	return GI_BRANCH_ORDER.size() * GI_NODE_MAX

# ---- 내면의 길 (잠재 옵션 감정 · 잠금 리롤) ----
const INNER_SLOTS := 4
const INNER_APPRAISE_GOLD := 250
const INNER_REROLL_GOLD := 200
const INNER_GI_COST := 1
const INNER_WEIGHTS := [42, 28, 17, 9, 4]
const INNER_OPTIONS := [
	{"id": "atk_pct", "name": "공격력", "vals": [1.5, 3.0, 5.0, 8.0, 12.0], "suffix": "%"},
	{"id": "def_pct", "name": "방어력", "vals": [2.0, 4.0, 6.0, 9.0, 14.0], "suffix": "%"},
	{"id": "hp_pct", "name": "최대 체력", "vals": [2.0, 4.0, 7.0, 10.0, 15.0], "suffix": "%"},
	{"id": "crit", "name": "치명타 확률", "vals": [1.0, 2.0, 3.0, 4.5, 6.5], "suffix": "%"},
	{"id": "acc", "name": "명중", "vals": [4.0, 8.0, 12.0, 18.0, 26.0], "suffix": ""},
	{"id": "skill_pct", "name": "스킬 피해", "vals": [1.5, 3.0, 5.0, 8.0, 11.0], "suffix": "%"},
	{"id": "ult_pct", "name": "궁극 피해", "vals": [2.0, 4.0, 7.0, 10.0, 14.0], "suffix": "%"},
	{"id": "crit_dmg", "name": "치명타 피해", "vals": [3.0, 6.0, 10.0, 15.0, 22.0], "suffix": "%"},
]

static func inner_option_def(oid: String) -> Dictionary:
	for od in INNER_OPTIONS:
		if str(od["id"]) == oid:
			return od
	return {}

static func inner_roll(rarity_override: int = -1) -> Dictionary:
	var r: int = rarity_override
	if r < 0:
		var total := 0
		for w in INNER_WEIGHTS:
			total += int(w)
		var roll: int = randi() % maxi(1, total)
		var acc := 0
		r = 0
		for i in INNER_WEIGHTS.size():
			acc += int(INNER_WEIGHTS[i])
			if roll < acc:
				r = i
				break
	r = clampi(r, 0, 4)
	var od: Dictionary = INNER_OPTIONS[randi() % INNER_OPTIONS.size()]
	var val: float = float(od["vals"][r])
	var vtxt: String = str(int(round(val))) if absf(val - roundf(val)) < 0.01 else "%.1f" % val
	return {"option": str(od["id"]), "rarity": r, "value": val, "text": "%s +%s%s" % [str(od["name"]), vtxt, str(od["suffix"])]}

static func inner_stat_text(opt: Dictionary) -> String:
	if opt.is_empty() or not opt.has("option"):
		return ""
	var od: Dictionary = inner_option_def(str(opt["option"]))
	if od.is_empty():
		return ""
	var val: float = float(opt.get("value", 0.0))
	var vtxt: String = str(int(round(val))) if absf(val - roundf(val)) < 0.01 else "%.1f" % val
	return "%s +%s%s" % [str(od["name"]), vtxt, str(od["suffix"])]

static func inner_power(opt: Dictionary) -> float:
	if opt.is_empty() or not opt.has("option"):
		return 0.0
	var v: float = float(opt.get("value", 0.0))
	match str(opt["option"]):
		"atk_pct": return v * 12.0
		"def_pct": return v * 6.0
		"hp_pct": return v * 10.0
		"crit": return v * 30.0
		"acc": return v * 2.0
		"skill_pct": return v * 10.0
		"ult_pct": return v * 8.0
		"crit_dmg": return v * 5.0
	return 0.0

# =====================================================================
#  v0.3.0 — 제작 도안(대장간) · 비경 3종 · 수련의 탑 · 금전 거래소 · 절전/오프라인
# =====================================================================

# ---- 제작 도안(블루프린트): 희귀(2)·영웅(3)·전설(4) × 9부위(무기 4유형 + 법의·투구·장갑·팔찌·허리띠) ----
const BP_RARITIES := [2, 3, 4]
const BP_KEYS := ["sword", "staff", "fan", "bow", "armor", "helm", "gloves", "bracelet", "belt"]
const BP_COST := {
	2: {"gold": 900, "stones": 6, "break": 1, "coin": 3},
	3: {"gold": 2400, "stones": 14, "break": 3, "coin": 8},
	4: {"gold": 6000, "stones": 30, "break": 8, "coin": 20},
}

static func blueprint_id(rarity: int, key: String) -> String:
	return "bp_%d_%s" % [rarity, key]

static func blueprint_def(id: String) -> Dictionary:
	if not id.begins_with("bp_"):
		return {}
	var parts: PackedStringArray = id.split("_")
	if parts.size() != 3:
		return {}
	var rarity := int(parts[1])
	var key: String = str(parts[2])
	if not BP_RARITIES.has(rarity) or not BP_KEYS.has(key):
		return {}
	var slot: String = "weapon" if WEAPON_TYPES.has(key) else key
	var gname := ""
	if slot == "weapon":
		gname = "%s %s" % [WEAPON_RARITY_WORD[rarity], WEAPON_TYPES[key]["name"]]
	else:
		gname = str(GEAR_NAMES[slot][rarity])
	var c: Dictionary = BP_COST[rarity]
	var type_name: String = str(WEAPON_TYPES[key]["name"]) if slot == "weapon" else str(GEAR_SLOT_NAMES[slot])
	return {"id": id, "rarity": rarity, "slot": slot, "weapon_type": key if slot == "weapon" else "", "key": key,
		"name": "%s [%s]" % [gname, RARITY_NAMES[rarity]], "gear_name": gname, "bp_name": "도안: %s" % gname,
		"icon": str(GEAR_ICONS.get(slot, "icon_weapon.png")), "bp_icon": "icon_blueprint.png",
		"cost": c.duplicate(), "color": RARITY_COLORS[rarity],
		"desc": "%s 등급 %s — %s" % [RARITY_NAMES[rarity], type_name, str(GEAR_SLOT_SPECIALTY.get(slot, ""))]}

static func blueprint_ilvl(rarity: int, level: int) -> int:
	return maxi(level + 1 + rarity, 5 + rarity * 2)

static func blueprint_pool(rarity: int) -> Array:
	var out: Array = []
	for k in BP_KEYS:
		out.append(blueprint_id(rarity, str(k)))
	return out

static func blueprint_all_ids() -> Array:
	var out: Array = []
	for r in BP_RARITIES:
		out.append_array(blueprint_pool(r))
	return out

static func random_blueprint_id(bias: float = 0.0, rarity_override: int = 0) -> String:
	var rarity: int = rarity_override if BP_RARITIES.has(rarity_override) else 2
	if rarity_override == 0:
		var r: float = randf() + bias * 0.3
		if r > 0.93:
			rarity = 4
		elif r > 0.62:
			rarity = 3
	var key: String = str(BP_KEYS[randi() % BP_KEYS.size()])
	return blueprint_id(rarity, key)

## 제작 미리보기 (rv=1.0 고정)
static func gear_preview(slot: String, rarity: int, ilvl: int, weapon_type: String = "") -> Dictionary:
	return make_gear(slot, rarity, ilvl, weapon_type, 1.0, true)

# ---- 비경 3종 ----
const DUNGEON_ORDER := ["flame", "den", "tower"]
const DUNGEON_ENTRY_CD := 0.0
const DUNGEONS := {
	"flame": {
		"name": "화염의 비경", "sub": "제한 시간 내 웨이브 격파", "kind": "wave",
		"desc": "120초 안에 5개 웨이브를 격파. 강화석·돌파석 대량 수급 · 금전",
		"icon": "icon_dungeon_flame.png", "record_unit": "웨이브", "record_label": "최고 격파 웨이브",
		"time": 120.0, "waves": 5,
		"wave_kinds": [
			["kid", "kid", "bamboo", "bamboo"],
			["bamboo", "bamboo", "toad", "toad"],
			["bamboo", "toad", "wraith", "wraith", "kid"],
			["wraith", "toad", "hunter", "bamboo", "bamboo", "kid"],
			["hunter", "hunter", "wraith", "toad", "bamboo", "bamboo", "kid", "kid"],
		],
		"hp_bonus": 0.8, "level_bonus": 0,
		"reward": {"stone": 3, "break_every": 2, "gold": 45, "coin": 1, "coin_base": 2, "clear_stone": 4, "clear_break": 1, "clear_coin": 4, "exp": 20, "clear_exp": 30},
		"gnd": "gnd_altar.jpg", "backdrop": "backdrop_altar.jpg",
		"sky": Color(0.24, 0.07, 0.04), "ambient": Color(1.0, 0.78, 0.62), "ambient_e": 0.82, "fog": 0.012, "fog_col": Color(0.6, 0.26, 0.16),
		"sun_col": Color(1.0, 0.72, 0.5), "sun_e": 1.15, "accent": Color(1.0, 0.5, 0.22),
	},
	"den": {
		"name": "영단의 소굴", "sub": "요괴 몰이사냥 — 영단 · 도술 조각", "kind": "mob",
		"desc": "90초 동안 쏟아지는 요괴를 몰아잡아 중·상급 영단과 도술 조각을 수급",
		"icon": "icon_dungeon_den.png", "record_unit": "처치", "record_label": "최고 처치 수",
		"time": 90.0, "max_alive": 16, "spawn_interval": 0.5,
		"pool": ["kid", "kid", "bamboo", "bamboo", "toad", "wraith"],
		"hp_bonus": 0.55, "level_bonus": -1,
		"reward": {"mid_base": 1, "mid_every": 10, "high_every": 30, "shard_every": 12, "coin_base": 2, "coin_every": 8, "gold": 4, "exp": 8},
		"gnd": "gnd_bamboo.jpg", "backdrop": "backdrop_bamboo.jpg",
		"sky": Color(0.07, 0.13, 0.17), "ambient": Color(0.62, 0.86, 0.92), "ambient_e": 0.8, "fog": 0.012, "fog_col": Color(0.24, 0.5, 0.56),
		"sun_col": Color(0.76, 0.95, 1.0), "sun_e": 1.1, "accent": Color(0.62, 0.85, 1.0),
	},
	"tower": {
		"name": "수련의 탑", "sub": "층별 정예·보스 격파 — 최고층 기록", "kind": "tower",
		"desc": "층을 오를수록 최고층 기록과 영구 보상이 쌓입니다. 층마다 금전 지급",
		"icon": "icon_dungeon_tower.png", "record_unit": "층", "record_label": "최고 도달 층",
		"time": 0.0,
		"reward": {"coin_base": 4, "coin_per_floor": 3},
		"gnd": "gnd_fog.jpg", "backdrop": "backdrop_fog.jpg",
		"sky": Color(0.12, 0.14, 0.2), "ambient": Color(0.78, 0.84, 0.95), "ambient_e": 0.8, "fog": 0.014, "fog_col": Color(0.5, 0.58, 0.72),
		"sun_col": Color(0.86, 0.9, 1.0), "sun_e": 1.05, "accent": Color(1.0, 0.84, 0.42),
	},
	"arena_defense": {
		"name": "결계지 수호전", "sub": "180초 다단계 디펜스 — 1~10단계 선택", "kind": "arena_defense", "arena": true,
		"desc": "3방향 관문에서 몰려오는 요괴로부터 수호 석등을 180초간 사수. 1~10단계 선택 · 성소 2곳 · 동료 3명(수호형·광역술사·치유형) · 중간 정예 관문장 · 마지막 30초 거대 문파 보스",
		"icon": "icon_arena_defense.png", "record_unit": "회", "record_label": "수호 성공",
		"time": 180.0,
		"gnd": "gnd_village.jpg", "backdrop": "backdrop_village.jpg",
		"sky": Color(0.10, 0.14, 0.22), "ambient": Color(0.74, 0.86, 1.0), "ambient_e": 0.72, "fog": 0.008, "fog_col": Color(0.34, 0.48, 0.7),
		"sun_col": Color(0.78, 0.9, 1.0), "sun_e": 1.05, "accent": Color(0.55, 0.85, 1.0),
	},
	"arena_relic": {
		"name": "유물 쟁탈전", "sub": "180초 · 7점 선취 대형 4파전", "kind": "arena_relic", "arena": true,
		"desc": "확장된 전장 중앙의 여명 신기를 아군 제단에 반납하면 1점. 90초에 황금 신기(2점) 1회 등장 · 외곽 신속의 제단/수호의 비석 버프 · 먼저 7점",
		"icon": "icon_arena_relic.png", "record_unit": "점", "record_label": "최고 점수",
		"time": 180.0,
		"gnd": "gnd_altar.jpg", "backdrop": "backdrop_altar.jpg",
		"sky": Color(0.16, 0.10, 0.10), "ambient": Color(1.0, 0.86, 0.72), "ambient_e": 0.86, "fog": 0.008, "fog_col": Color(0.56, 0.34, 0.28),
		"sun_col": Color(1.0, 0.86, 0.68), "sun_e": 1.1, "accent": Color(1.0, 0.78, 0.38),
	},
	"arena_trial": {
		"name": "요신 토벌령", "sub": "180초 합동 토벌 — 등급 S/A/B/C", "kind": "arena_trial", "arena": true,
		"desc": "문파 동료 AI 3명과 함께 180초 동안 거대 요신을 합동 토벌. 기여도 등급 S/A/B/C에 따라 금전·공헌도·무용의 증표·도안 상자 지급",
		"icon": "icon_arena_trial.png", "record_unit": "등급", "record_label": "최고 등급",
		"time": 180.0,
		"gnd": "gnd_ruins.jpg", "backdrop": "backdrop_ruins.jpg",
		"sky": Color(0.14, 0.06, 0.08), "ambient": Color(1.0, 0.72, 0.62), "ambient_e": 0.8, "fog": 0.010, "fog_col": Color(0.52, 0.22, 0.2),
		"sun_col": Color(1.0, 0.7, 0.55), "sun_e": 1.05, "accent": Color(1.0, 0.55, 0.3),
	},
	# v0.8.0 — 솔로 로그라이트 연전 전장 (스테이지마다 영험한 기운 3택1)
	"arena_garden": {
		"name": "♣ 미혹의 정원", "sub": "연전 · 기운 선택 로그라이트 — 1~5스테이지", "kind": "arena_garden", "arena": true,
		"desc": "5스테이지 연전 — 격파마다 영험한 기운 3택1 누적 강화 후 최종 보스 격파. 보상: 곡옥·신화 승급석·공헌도·증표·상급 영단",
		"icon": "icon_garden.png", "record_unit": "스테이지", "record_label": "최고 격파",
		"time": 0.0,
		"gnd": "gnd_fog.jpg", "backdrop": "backdrop_fog.jpg",
		"sky": Color(0.10, 0.06, 0.18), "ambient": Color(0.82, 0.72, 1.0), "ambient_e": 0.74, "fog": 0.014, "fog_col": Color(0.44, 0.3, 0.66),
		"sun_col": Color(0.86, 0.76, 1.0), "sun_e": 0.95, "accent": Color(0.72, 0.56, 1.0),
	},
}

# ---- v0.4.0 실시간 문파 전장 ----
const ARENA_ORDER := ["arena_defense", "arena_relic", "arena_trial", "arena_garden"]
const ARENA_ORDER_NAMES := ["결계지 수호전", "유물 쟁탈전", "요신 토벌령", "♣ 미혹의 정원"]
const ARENA_DEFENSE_WAVE_EVERY := 6.0
const ARENA_DEFENSE_START_DELAY := 2.0
const ARENA_DEFENSE_LANTERN_BASE := 900.0
const ARENA_DEFENSE_LANTERN_PER_LV := 70.0
const ARENA_DEFENSE_POS := Vector2(0.0, -0.6)
## v0.6.0 — 결계지 수호전 180초 다단계(1~10단계) + 성소 2곳 + 수리 기믹 + 관문장/보스 난입
const ARENA_DEFENSE_TIME := 180.0
const ARENA_DEFENSE_MAX_STAGE := 10
const ARENA_DEFENSE_ELITE_AT := 90.0
const ARENA_DEFENSE_BOSS_AT := 30.0
const ARENA_DEFENSE_ELITE_KIND := "ruin_golem"
const ARENA_DEFENSE_BOSS_KIND := "boss_pass"
const ARENA_DEFENSE_BOSS_NAME := "거대 문파 보스 · 흑염대왕"
const ARENA_DEFENSE_ELITE_NAMES := ["정예 관문장 · 쇠사슬 거신", "정예 관문장 · 독니 귀장", "정예 관문장 · 폐허 기사장", "정예 관문장 · 귀문 대장"]
const ARENA_SANCTUM_PERIOD := 30.0
const ARENA_SANCTUM_POS := [Vector2(-7.6, 3.6), Vector2(7.6, 3.6)]
const ARENA_SANCTUM_RADIUS := 1.9
const ARENA_SANCTUM_ATK_BUFF := 0.25
const ARENA_SANCTUM_ATK_TIME := 20.0
const ARENA_SANCTUM_HEAL_LANTERN_PCT := 0.10
const ARENA_SANCTUM_HEAL_ALLY_PCT := 0.25
const ARENA_REPAIR_PERIOD := 22.0
const ARENA_REPAIR_RADIUS := 1.6
const ARENA_REPAIR_HEAL_PCT := 0.12
const ARENA_LANTERN_SHIELD_PCT := 0.25
const ARENA_LANTERN_SHIELD_REGEN_DELAY := 4.0
const ARENA_LANTERN_SHIELD_REGEN_PER_SEC := 0.08
const ARENA_LANTERN_REPAIR_CHANNEL_PCT := 0.02
const ARENA_LANTERN_REPAIR_RANGE := 2.6
const ARENA_DEFENSE_STAGES := [
	{"stage": 1, "name": "1단계 · 첫 결계", "rec_power": 800, "lantern": 900.0, "enemy": 1.0, "contrib": 24, "coin": 5, "token": 3, "stones": 2, "exp": 80},
	{"stage": 2, "name": "2단계 · 흔들리는 결계", "rec_power": 1480, "lantern": 1250.0, "enemy": 1.22, "contrib": 31, "coin": 7, "token": 4, "stones": 2, "exp": 110},
	{"stage": 3, "name": "3단계 · 노려보는 관문", "rec_power": 2740, "lantern": 1600.0, "enemy": 1.44, "contrib": 38, "coin": 9, "token": 5, "stones": 3, "exp": 140},
	{"stage": 4, "name": "4단계 · 붉은 안개", "rec_power": 5070, "lantern": 1950.0, "enemy": 1.66, "contrib": 45, "coin": 11, "token": 6, "stones": 4, "exp": 170},
	{"stage": 5, "name": "5단계 · 정예 관문", "rec_power": 9380, "lantern": 2300.0, "enemy": 1.88, "contrib": 52, "coin": 13, "token": 7, "stones": 4, "exp": 200},
	{"stage": 6, "name": "6단계 · 광풍의 결계", "rec_power": 17350, "lantern": 2650.0, "enemy": 2.1, "contrib": 59, "coin": 15, "token": 8, "stones": 5, "exp": 230},
	{"stage": 7, "name": "7단계 · 무너지는 석등", "rec_power": 32100, "lantern": 3000.0, "enemy": 2.32, "contrib": 66, "coin": 17, "token": 9, "stones": 6, "exp": 260},
	{"stage": 8, "name": "8단계 · 귀문의 그림자", "rec_power": 59400, "lantern": 3350.0, "enemy": 2.54, "contrib": 73, "coin": 19, "token": 10, "stones": 6, "exp": 290},
	{"stage": 9, "name": "9단계 · 혈월의 결계", "rec_power": 109800, "lantern": 3700.0, "enemy": 2.76, "contrib": 80, "coin": 21, "token": 11, "stones": 7, "exp": 320},
	{"stage": 10, "name": "10단계 · 여명의 결계", "rec_power": 203100, "lantern": 4050.0, "enemy": 2.98, "contrib": 87, "coin": 23, "token": 12, "stones": 8, "exp": 350},
]
static func defense_stage(stage: int) -> Dictionary:
	return ARENA_DEFENSE_STAGES[clampi(stage, 1, ARENA_DEFENSE_MAX_STAGE) - 1]
static func recommended_defense_stage(power: float) -> int:
	var best := 1
	for sd in ARENA_DEFENSE_STAGES:
		if power >= float(sd["rec_power"]):
			best = int(sd["stage"])
	return best
## v0.6.0 — 전투력 기반 보상 감소 규칙 (원작 빅데이터 반영)
const POWER_HIGH_RISK_RATIO := 1.3
const REWARD_HIGH_RISK := 0.2
const REWARD_OVER_START_RATIO := 1.5
const REWARD_OVER_FULL_RATIO := 2.0
const REWARD_OVER_TOP := 0.7
const REWARD_OVER_FLOOR_RATIO := 8.0
const REWARD_OVER_MIN := 0.2
static func reward_state(player_power: float, rec_power: float) -> String:
	if rec_power <= 0.0:
		return "normal"
	if rec_power > player_power * POWER_HIGH_RISK_RATIO:
		return "high_risk"
	if player_power > rec_power * REWARD_OVER_START_RATIO:
		return "over"
	return "normal"
static func reward_factor(player_power: float, rec_power: float) -> float:
	if rec_power <= 0.0:
		return 1.0
	if rec_power > player_power * POWER_HIGH_RISK_RATIO:
		return REWARD_HIGH_RISK
	var ratio: float = player_power / rec_power
	if ratio <= REWARD_OVER_START_RATIO:
		return 1.0
	if ratio <= REWARD_OVER_FULL_RATIO:
		return lerpf(1.0, REWARD_OVER_TOP, (ratio - REWARD_OVER_START_RATIO) / (REWARD_OVER_FULL_RATIO - REWARD_OVER_START_RATIO))
	if ratio >= REWARD_OVER_FLOOR_RATIO:
		return REWARD_OVER_MIN
	return lerpf(REWARD_OVER_TOP, REWARD_OVER_MIN, (ratio - REWARD_OVER_FULL_RATIO) / (REWARD_OVER_FLOOR_RATIO - REWARD_OVER_FULL_RATIO))
static func reward_pct_text(player_power: float, rec_power: float) -> String:
	var f: float = reward_factor(player_power, rec_power)
	var st: String = reward_state(player_power, rec_power)
	if st == "high_risk":
		return "[고위험 · 보상감소 %d%%]" % int(round(f * 100.0))
	if st == "over":
		return "[하위 사냥터 · 보상 %d%%]" % int(round(f * 100.0))
	return ""
## v0.6.0 — 이면 사냥터 (고스펙 무한 도전 1~20단계)
const MIRROR_MAX_STAGE := 20
const MIRROR_BASE_POWER := 90000.0
const MIRROR_POWER_GROW := 1.13
const MIRROR_GOLD_MULT := 5.0
const MIRROR_GOLD_PER_STAGE := 0.75
static func mirror_rec_power(stage: int) -> float:
	return round(MIRROR_BASE_POWER * pow(MIRROR_POWER_GROW, float(clampi(stage, 1, MIRROR_MAX_STAGE) - 1)))
static func mirror_gold_mult(stage: int) -> float:
	return MIRROR_GOLD_MULT + MIRROR_GOLD_PER_STAGE * float(clampi(stage, 1, MIRROR_MAX_STAGE) - 1)
static func recommended_mirror_stage(power: float) -> int:
	var best := 1
	for s in range(1, MIRROR_MAX_STAGE + 1):
		if power >= mirror_rec_power(s):
			best = s
	return best
## v0.6.0 — 영웅/전설 제작 장비 세트 효과 (사냥 특화 vs 전장 특화)
const GEAR_SET_ORDER := ["hunt", "battle"]
const GEAR_SETS := {
	"hunt": {"name": "요귀 사냥꾼", "color": Color(0.55, 0.9, 0.55), "short": "사냥 특화",
		"tiers": [
			{"count": 2, "desc": "요귀 피해 +8%", "pve": 0.08, "boss": 0.0},
			{"count": 4, "desc": "요귀 피해 +8% · 보스 피해 +12%", "pve": 0.08, "boss": 0.12},
			{"count": 6, "desc": "요귀 피해 +15% · 보스 피해 +15%", "pve": 0.15, "boss": 0.15},
		]},
	"battle": {"name": "전장 투사", "color": Color(0.62, 0.78, 1.0), "short": "전장 특화",
		"tiers": [
			{"count": 2, "desc": "문파전 가하는 피해 +10%", "pvp": 0.10, "reduce": 0.0},
			{"count": 4, "desc": "문파전 받는 피해 -10%", "pvp": 0.0, "reduce": 0.10},
			{"count": 6, "desc": "문파전 가하는 피해 +15% · 받는 피해 -8%", "pvp": 0.15, "reduce": 0.08},
		]},
	# v0.8.0 — 최상위 신화 전용 세트 (2/4/6)
	"myth": {"name": "신화 여명", "color": Color(0.96, 0.42, 0.96), "short": "신화 전용",
		"tiers": [
			{"count": 2, "desc": "공격력 +10% · 최대 체력 +10%", "atk_pct": 0.10, "hp_pct": 0.10},
			{"count": 4, "desc": "스킬 피해 +18% · 치명타 피해 +25%", "skill_pct": 0.18, "crit_mult": 0.25},
			{"count": 6, "desc": "모든 피해 +22% · 받는 피해 -12% · 흡혈 +5%", "all_dmg": 0.22, "dmg_reduce": 0.12, "lifesteal": 0.05},
		]},
}
## v0.8.0 — 최상위 신화 등급(적금/보라빛) · 전설 → 신화 승급 대장간
const MYTH_COST := {"myth_stones": 3, "gokok": 5}
const MYTH_UNIQUES := {
	"weapon": {"id": "myth_weapon", "title": "천상의 검의", "desc": "스킬 피해 +12% · 궁극 피해 +8%", "skill_mult": 0.12, "ult_mult": 0.08},
	"armor": {"id": "myth_armor", "title": "불굴의 갑주", "desc": "받는 피해 -8%", "dmg_reduce": 0.08},
	"helm": {"id": "myth_helm", "title": "통찰의 관", "desc": "치명타 피해 +25%", "crit_mult": 0.25},
	"gloves": {"id": "myth_gloves", "title": "파천의 손", "desc": "명중 +30 · 스킬 피해 +8%", "acc": 30.0, "skill_mult": 0.08},
	"bracelet": {"id": "myth_bracelet", "title": "신기의 고리", "desc": "도술 쿨타임 -8% · 궁극 게이지 획득 +15%", "cdr": 0.08, "ult_gain": 0.15},
	"belt": {"id": "myth_belt", "title": "생명의 띠", "desc": "흡혈 +4% · 최대 체력 +4%", "lifesteal": 0.04, "hp_pct": 0.04},
}
const MYTH_STONE_NAME := "신화 승급석"
const MYTH_STONE_COLOR := Color(1.0, 0.72, 0.96)

static func is_mythic(it) -> bool:
	return it is Dictionary and not (it as Dictionary).is_empty() and int((it as Dictionary).get("rarity", 0)) >= MYTH_RARITY

static func mythic_unique(slot: String) -> Dictionary:
	return MYTH_UNIQUES.get(slot, {})

static func mythic_unique_text(slot: String) -> String:
	var u: Dictionary = MYTH_UNIQUES.get(slot, {})
	if u.is_empty():
		return ""
	return "%s — %s" % [str(u["title"]), str(u["desc"])]

static func mythic_name(slot: String, weapon_type: String = "") -> String:
	if slot == "weapon" and WEAPON_TYPES.has(weapon_type):
		return "%s %s" % [WEAPON_RARITY_WORD[MYTH_RARITY], WEAPON_TYPES[weapon_type]["name"]]
	return str(GEAR_NAMES.get(slot, GEAR_NAMES["weapon"])[MYTH_RARITY])

## v0.8.0 — 전설 장비를 그대로 신화 등급으로 승급 (강화·개방·돌파·각성 투자 유지)
static func promote_gear_to_mythic(it: Dictionary) -> bool:
	if not (it is Dictionary) or it.is_empty():
		return false
	if str(it.get("kind", "gear")) != "gear" or int(it.get("rarity", 0)) != 4:
		return false
	var slot: String = str(it.get("slot", "weapon"))
	var wt: String = str(it.get("weapon_type", ""))
	var ilvl: int = maxi(1, int(it.get("ilvl", 1)))
	var leg: Dictionary = make_gear(slot, 4, ilvl, wt, 1.0, true)
	var myt: Dictionary = make_gear(slot, MYTH_RARITY, ilvl, wt, 1.0, true)
	for k in ["atk", "def", "hp"]:
		var base_leg: float = maxf(1.0, float(leg.get(k, 0)))
		it[k] = int(round(float(it.get(k, 0)) * float(myt.get(k, 0)) / base_leg))
	for k in ["crit", "acc", "rng", "eva", "regen"]:
		it[k] = float(it.get(k, 0.0)) + (float(myt.get(k, 0.0)) - float(leg.get(k, 0.0)))
	it["rarity"] = MYTH_RARITY
	it["name"] = mythic_name(slot, wt)
	it["set"] = "myth"
	it["price"] = int(round(1500.0 * (1.0 + ilvl * 0.18)))
	return true

static func gear_set_tier_count(set_id: String, count: int) -> Dictionary:
	var out: Dictionary = {}
	var sd: Dictionary = GEAR_SETS.get(set_id, {})
	for tier in sd.get("tiers", []):
		if count >= int(tier["count"]):
			out = tier
	return out
## v0.6.0 — 가호(수호령) 5종: 수집·장착·강화(Lv.1~20)·각성(0~2)
const GUARDIAN_ORDER := ["dokkaebi", "lotus", "rabbit", "butterfly", "phoenix"]
const GUARDIAN_MAX_LV := 20
const GUARDIAN_AWAKEN_MAX := 2
const GUARDIAN_AWAKEN_LV := [10, 20]
const GUARDIAN_AWAKEN_COST_GOKOK := [2, 4]
const GUARDIAN_UNLOCK_GI := {"dokkaebi": 6, "lotus": 10, "rabbit": 14, "butterfly": 18, "phoenix": 24}
const GUARDIANS := {
	"dokkaebi": {"name": "도깨비 가호", "title": "불굴의 도깨비 수호령", "icon": "guard_dokkaebi.png", "color": Color(0.95, 0.62, 0.3),
		"desc": "도깨비 방망이의 기운 — 요귀에게 주는 피해가 커집니다.",
		"per_lv": {"atk_pct": 0.015}, "awaken": {"atk_pct": 0.04},
		"passive": "pve", "passive_per": 0.02, "passive_desc": "패시브: 요귀 피해 +2%/Lv"},
	"lotus": {"name": "연꽃 가호", "title": "연못의 연꽃 수호령", "icon": "guard_lotus.png", "color": Color(0.62, 0.9, 0.72),
		"desc": "맑은 연꽃의 기운 — 생명력과 전투 재생이 오릅니다.",
		"per_lv": {"hp_pct": 0.02}, "awaken": {"hp_pct": 0.05},
		"passive": "regen", "passive_per": 0.0005, "passive_desc": "패시브: 초당 체력 +0.05%/Lv 재생"},
	"rabbit": {"name": "월토끼 가호", "title": "달방아 토끼 수호령", "icon": "guard_rabbit.png", "color": Color(0.78, 0.85, 1.0),
		"desc": "달토끼의 기운 — 이동속도와 안개보 쿨타임이 좋아집니다.",
		"per_lv": {"move_pct": 0.01, "dodge_cd_pct": -0.008}, "awaken": {"move_pct": 0.03},
		"passive": "dodge", "passive_per": 0.008, "passive_desc": "패시브: 안개보 쿨타임 -0.8%/Lv · 이동속도 +1%/Lv"},
	"butterfly": {"name": "나비 가호", "title": "환영 나비 수호령", "icon": "guard_butterfly.png", "color": Color(0.85, 0.62, 1.0),
		"desc": "환영 나비의 기운 — 치명타와 명중이 오릅니다.",
		"per_lv": {"crit": 0.004, "crit_mult": 0.01, "acc": 2.0}, "awaken": {"crit": 0.01, "crit_mult": 0.04},
		"passive": "crit", "passive_per": 0.004, "passive_desc": "패시브: 치명타 확률 +0.4%/Lv · 치명타 피해 +1%/Lv"},
	"phoenix": {"name": "봉황 가호", "title": "여명 봉황 수호령", "icon": "guard_phoenix.png", "color": Color(1.0, 0.55, 0.3),
		"desc": "여명 봉황의 기운 — 궁극기 위력과 게이지 획득이 오릅니다.",
		"per_lv": {"ult_mult": 0.02, "ult_gain": 0.015}, "awaken": {"ult_mult": 0.06},
		"passive": "arena_gauge", "passive_per": 10.0, "passive_desc": "패시브: 비경·문파전 시작 시 궁극 게이지 +10/각성"},
}
static func guardian_lv_cost_gold(lv: int) -> int:
	return 400 + 200 * lv
static func guardian_lv_cost_gi(lv: int) -> int:
	return 1 + int(lv / 5.0)
static func guardian_default_state() -> Dictionary:
	return {"dokkaebi": {"owned": 1, "lv": 1, "awaken": 0}}
## v0.6.0 — 일일(05:00 초기화) / 주간(수요일 05:00 초기화) 숙제
const DAILY_QUESTS := [
	{"id": "d_kill", "name": "요괴 100마리 처치", "need": 100, "gold": 800, "gi": 2, "coin": 0, "token": 0, "stones": 0, "gokok": 0},
	{"id": "d_dungeon", "name": "비경 1회 완료", "need": 1, "gold": 600, "gi": 2, "coin": 1, "token": 0, "stones": 0, "gokok": 0},
	{"id": "d_arena", "name": "문파전 1회 참가", "need": 1, "gold": 800, "gi": 2, "coin": 0, "token": 1, "stones": 0, "gokok": 0},
	{"id": "d_enhance", "name": "장비 강화 3회", "need": 3, "gold": 700, "gi": 0, "coin": 0, "token": 0, "stones": 3, "gokok": 0},
	{"id": "d_yeongdan", "name": "영단 5개 개봉", "need": 5, "gold": 500, "gi": 1, "coin": 0, "token": 0, "stones": 0, "gokok": 0},
]
const WEEKLY_QUESTS := [
	{"id": "w_kill", "name": "요괴 1,000마리 처치", "need": 1000, "gold": 5000, "gi": 15, "coin": 5, "token": 3, "stones": 0, "gokok": 1},
	{"id": "w_dungeon", "name": "비경 10회 완료", "need": 10, "gold": 4000, "gi": 12, "coin": 4, "token": 0, "stones": 0, "gokok": 0},
	{"id": "w_arena", "name": "문파전 5회 참가", "need": 5, "gold": 4000, "gi": 10, "coin": 0, "token": 5, "stones": 0, "gokok": 1},
	{"id": "w_boss", "name": "보스 5마리 처치", "need": 5, "gold": 3500, "gi": 8, "coin": 3, "token": 0, "stones": 0, "gokok": 0},
	{"id": "w_enhance", "name": "장비 강화 30회", "need": 30, "gold": 3000, "gi": 10, "coin": 0, "token": 0, "stones": 15, "gokok": 0},
]
static func quest_day_key(unix: float) -> int:
	# KST(UTC+9) 05:00 초기화
	return int(floor((unix + 14400.0) / 86400.0))
static func quest_week_key(unix: float) -> int:
	# 수요일 05:00 KST 초기화 (1970-01-01 목요일 → day 6 = 수요일)
	return int(floor(float(quest_day_key(unix) - 6) / 7.0))
static func quest_def(quests: Array, id: String) -> Dictionary:
	for q in quests:
		if str(q["id"]) == id:
			return q
	return {}
## v0.6.0 — 문파 보스전 요신 토벌령
const ARENA_TRIAL_TIME := 180.0
const ARENA_TRIAL_BOSS_KIND := "boss_pass"
const ARENA_TRIAL_BOSS_NAME := "요신 · 흑염대왕"
const ARENA_TRIAL_BOSS_HP_MULT := 14.0
const ARENA_TRIAL_THRESH_S := 0.55
const ARENA_TRIAL_THRESH_A := 0.30
const ARENA_TRIAL_THRESH_B := 0.12
const ARENA_TRIAL_GRADE_RANK := {"C": 0, "B": 1, "A": 2, "S": 3}
const ARENA_TRIAL_RANK_GRADE := ["C", "B", "A", "S"]
const ARENA_REWARD_TRIAL := {
	"S": {"contrib": 84, "coin": 22, "token": 8, "stones": 6, "exp": 260, "gokok": 1, "bp_rarity": 4, "bp_count": 1},
	"A": {"contrib": 56, "coin": 15, "token": 6, "stones": 4, "exp": 190, "gokok": 0, "bp_rarity": 3, "bp_count": 1},
	"B": {"contrib": 34, "coin": 9, "token": 4, "stones": 3, "exp": 130, "gokok": 0, "bp_rarity": 2, "bp_count": 1},
	"C": {"contrib": 16, "coin": 4, "token": 2, "stones": 1, "exp": 80, "gokok": 0, "bp_rarity": 0, "bp_count": 0},
}
static func trial_grade_from_ratio(ratio: float) -> String:
	if ratio >= ARENA_TRIAL_THRESH_S:
		return "S"
	if ratio >= ARENA_TRIAL_THRESH_A:
		return "A"
	if ratio >= ARENA_TRIAL_THRESH_B:
		return "B"
	return "C"
static func trial_grade_color(g: String) -> Color:
	match g:
		"S": return Color(1.0, 0.82, 0.32)
		"A": return Color(0.7, 0.9, 1.0)
		"B": return Color(0.72, 0.92, 0.62)
	return Color(0.8, 0.78, 0.72)
const ARENA_DEFENSE_WAVES := [
	["kid", "kid", "kid"],
	["kid", "kid", "bamboo"],
	["bamboo", "bamboo", "kid", "kid"],
	["kid", "bamboo", "toad", "kid"],
	["bamboo", "bamboo", "toad", "wraith"],
	["toad", "toad", "wraith", "bamboo"],
	["wraith", "wraith", "bamboo", "toad", "kid"],
	["bamboo", "toad", "hunter", "wraith"],
	["toad", "wraith", "wraith", "kid", "bamboo"],
	["hunter", "bamboo", "toad", "wraith", "wraith"],
	["toad", "hunter", "wraith", "wraith", "bamboo", "kid"],
	["hunter", "wraith", "toad", "toad", "bamboo", "bamboo"],
	["hunter", "hunter", "wraith", "toad", "bamboo"],
]
const ARENA_DEFENSE_GATES := [Vector2(-12.4, -0.6), Vector2(12.4, -0.6), Vector2(0.0, -6.6)]
const ARENA_RELIC_TIME := 180.0
const ARENA_RELIC_SCORE := 7
const ARENA_RELIC_GOLDEN_AT := 90.0
const ARENA_RELIC_GOLDEN_SCORE := 2
const ARENA_RELIC_SPEED := 0.72
const ARENA_RELIC_RESPAWN := 3.0
const ARENA_RELIC_DROP_LOCK := 0.75
const ARENA_RELIC_RETURN := 14.0
const ARENA_RELIC_POS := Vector2(0.0, -0.6)
const ARENA_PLAY_RECT := Rect2(-18.0, -10.0, 36.0, 20.0)
const ARENA_SHRINE_SPEED_POS := Vector2(0.0, 8.4)
const ARENA_SHRINE_SHIELD_POS := Vector2(0.0, -9.0)
const ARENA_SHRINE_RADIUS := 2.0
const ARENA_SHRINE_CD := 22.0
const ARENA_SHRINE_BUFF_TIME := 12.0
const ARENA_SHRINE_SPEED_BONUS := 0.35
const ARENA_SHRINE_SHIELD_REDUCE := 0.30
const ARENA_TEAMS := [
	{"id": 0, "name": "여명 문파", "short": "여명", "color": Color(1.0, 0.82, 0.42), "tint": Color(1.0, 0.9, 0.62), "altar": Vector2(-13.5, 6.2)},
	{"id": 1, "name": "청람 문파", "short": "청람", "color": Color(0.42, 0.72, 1.0), "tint": Color(0.58, 0.82, 1.18), "altar": Vector2(13.5, 6.2)},
	{"id": 2, "name": "적화 문파", "short": "적화", "color": Color(1.0, 0.42, 0.36), "tint": Color(1.18, 0.62, 0.56), "altar": Vector2(-13.5, -6.4)},
	{"id": 3, "name": "묵야 문파", "short": "묵야", "color": Color(0.72, 0.55, 1.0), "tint": Color(0.8, 0.66, 1.18), "altar": Vector2(13.5, -6.4)},
]
const ARENA_REWARD_DEFENSE := {"win_contrib": 24, "win_contrib_pct": 16, "win_coin": 5, "win_coin_pct": 5, "win_token": 3, "win_stones": 2, "lose_contrib": 8, "lose_coin": 2, "lose_token": 1, "lose_stones": 1}
const ARENA_REWARD_RELIC := [
	{"contrib": 36, "coin": 10, "token": 4, "stones": 3, "exp": 120},
	{"contrib": 24, "coin": 6, "token": 3, "stones": 2, "exp": 90},
	{"contrib": 16, "coin": 4, "token": 2, "stones": 1, "exp": 70},
	{"contrib": 12, "coin": 3, "token": 1, "stones": 1, "exp": 60},
]

# =====================================================================
#  v0.8.0 — 미혹의 정원 (솔로 로그라이트 연전) · 영험한 기운(축복) · 신화 승급 재료
# =====================================================================
const GARDEN_STAGE_COUNT := 5
const GARDEN_STAGES := [
	{"title": "1단계 · 미혹의 입구", "kinds": ["kid", "kid", "bamboo", "bamboo"], "boss": false, "hp_mul": 0.9, "lv_bonus": 0},
	{"title": "2단계 · 속삭이는 꽃밭", "kinds": ["bamboo", "toad", "wraith", "kid", "kid"], "boss": false, "hp_mul": 1.0, "lv_bonus": 0},
	{"title": "3단계 · 뒤틀린 환영", "kinds": ["toad", "wraith", "wraith", "hunter", "bamboo"], "boss": false, "hp_mul": 1.05, "lv_bonus": 1},
	{"title": "4단계 · 정원의 수호자", "kinds": ["hunter", "bamboo", "toad", "wraith", "toad"], "boss": false, "hp_mul": 1.15, "lv_bonus": 1},
	{"title": "5단계 · 정원의 주인", "kinds": ["wraith", "toad"], "boss": true, "boss_kind": "boss", "boss_name": "미혹의 정원 주인 · 환향 요녀", "hp_mul": 1.05, "lv_bonus": 1},
]
const GARDEN_AUTO_DELAY := 0.9
const GARDEN_REST_TIME := 1.3

## 영험한 기운(축복 카드) — 스테이지 격파마다 3장 중 1장 선택 · 중첩 누적
const GARDEN_BLESSINGS := [
	{"id": "chain_bolt", "name": "뇌전 연쇄", "glyph": "☯", "desc": "적중 시 30% 확률로 최대 2명에게 연쇄 번개", "stat": "chain_chance", "value": 0.30, "targets": 2, "weight": 16.0, "color": Color(0.78, 0.62, 1.0)},
	{"id": "combo_power", "name": "타오르는 연계", "glyph": "★", "desc": "연계 콤보 위력 +35%", "stat": "combo_mult", "value": 0.35, "weight": 15.0, "color": Color(1.0, 0.56, 0.26)},
	{"id": "cdr", "name": "시간의 가속", "glyph": "◎", "desc": "도술 쿨타임 -20%", "stat": "cdr", "value": 0.20, "weight": 14.0, "color": Color(0.55, 0.86, 1.0)},
	{"id": "lifesteal", "name": "핏빛 갈증", "glyph": "♥", "desc": "적에게 준 피해의 8% 흡혈", "stat": "lifesteal", "value": 0.08, "weight": 13.0, "color": Color(0.92, 0.28, 0.34)},
	{"id": "fury", "name": "타오르는 분노", "glyph": "◆", "desc": "공격력 +15%", "stat": "attack_pct", "value": 0.15, "weight": 12.0, "color": Color(1.0, 0.5, 0.32)},
	{"id": "vitality", "name": "생명의 뿌리", "glyph": "●", "desc": "최대 체력 +20% · 즉시 20% 회복", "stat": "hp_pct", "value": 0.20, "weight": 11.0, "color": Color(0.5, 0.92, 0.6)},
	{"id": "sorcery", "name": "도술의 정수", "glyph": "◇", "desc": "스킬 피해 +20%", "stat": "skill_dmg", "value": 0.20, "weight": 11.0, "color": Color(0.72, 0.56, 1.0)},
	{"id": "precision", "name": "매의 눈", "glyph": "○", "desc": "치명타 확률 +12%", "stat": "crit", "value": 0.12, "weight": 10.0, "color": Color(1.0, 0.82, 0.35)},
	{"id": "ult_soul", "name": "각성의 불씨", "glyph": "☆", "desc": "궁극 게이지 획득 +25% · 궁극 피해 +15%", "stat": "ult_gain", "value": 0.25, "extra": {"ult_mult": 0.15}, "weight": 9.0, "color": Color(1.0, 0.72, 0.3)},
	{"id": "guard", "name": "가시 가호", "glyph": "■", "desc": "받는 피해 -10%", "stat": "dmg_reduce", "value": 0.10, "weight": 9.0, "color": Color(0.55, 0.85, 1.0)},
	{"id": "devastation", "name": "파멸의 일격", "glyph": "▲", "desc": "치명타 피해 +35%", "stat": "crit_dmg", "value": 0.35, "weight": 9.0, "color": Color(1.0, 0.45, 0.28)},
	{"id": "wind", "name": "바람의 발걸음", "glyph": "△", "desc": "이동속도 +12% · 안개보 쿨타임 -15%", "stat": "move_pct", "value": 0.12, "extra": {"dodge_cd": 0.15}, "weight": 8.0, "color": Color(0.45, 0.95, 0.72)},
]

static func garden_blessing_by_id(id: String) -> Dictionary:
	for b in GARDEN_BLESSINGS:
		if str(b["id"]) == id:
			return b
	return {}

## AUTO 모드 최적 기운 점수 — 무게 × 중첩 감쇠 (같은 기운을 거듭 고를수록 효율 하락)
static func garden_blessing_score(b: Dictionary, counts: Dictionary) -> float:
	if b.is_empty():
		return -1.0
	var bid: String = str(b["id"])
	var c: int = int(counts.get(bid, 0))
	var s: float = float(b["weight"]) / (1.0 + float(c) * 0.75)
	if bid == "cdr" and c >= 2:
		s *= 0.4
	if bid == "chain_bolt" and c >= 1:
		s *= 0.5
	return s

## 보상: 스테이지당 곡옥·신화 승급석·공헌도·증표 + 2스테이지마다 상급 영단, 완주 보너스
const GARDEN_REWARDS := {"gokok_per": 1, "myth_per": 1, "contrib_per": 12, "token_per": 1, "yd_high_every": 2,
	"clear_gokok": 2, "clear_myth": 2, "clear_contrib": 30, "clear_token": 3, "clear_yd_high": 2, "exp_per": 60, "clear_exp": 140}

static func garden_reward(cleared: int, victory: bool) -> Dictionary:
	var c: int = clampi(cleared, 0, GARDEN_STAGE_COUNT)
	var rw: Dictionary = GARDEN_REWARDS
	var gokok: int = c * int(rw["gokok_per"])
	var myth: int = c * int(rw["myth_per"])
	var contrib: int = c * int(rw["contrib_per"])
	var tokens: int = c * int(rw["token_per"])
	var yd_high: int = int(c / int(rw["yd_high_every"]))
	var exp_amt: int = c * int(rw["exp_per"])
	if victory:
		gokok += int(rw["clear_gokok"])
		myth += int(rw["clear_myth"])
		contrib += int(rw["clear_contrib"])
		tokens += int(rw["clear_token"])
		yd_high += int(rw["clear_yd_high"])
		exp_amt += int(rw["clear_exp"])
	return {"gokok": gokok, "myth_stones": myth, "contrib": contrib, "tokens": tokens, "yd_high": yd_high, "exp": exp_amt}

# =====================================================================
#  v0.8.0 — 필드 정예 요괴(네임드): 금빛 링 · HP ×4 · 전용 스킬 예고 · 풍성한 드랍
# =====================================================================
const ELITE_HP_MULT := 4.0
const ELITE_ATK_MULT := 1.4
const ELITE_SPAWN_PERIOD := 18.0
const ELITE_SPAWN_PERIOD_MIRROR := 12.0
const ELITE_SKILL_CD := 4.6
const ELITE_TELEGRAPH_RADIUS := 3.0
const ELITE_NAMES := {
	"kid": "정예 · 도깨비 대장", "bamboo": "정예 · 대숲 우두머리", "toad": "정예 · 늪지 두꺼비 왕",
	"wraith": "정예 · 안갯길 망령대장", "hunter": "정예 · 혈월 추적자", "waste_imp": "정예 · 황무지 약탈 대장",
	"dune_serpent": "정예 · 모래 이무기 왕", "ruin_golem": "정예 · 고대 수호거신", "shroom": "정예 · 독버섯 대군주",
	"cave_bat": "정예 · 혈익 박쥐왕", "venom_warden": "정예 · 독룡 수호장", "ruin_knight": "정예 · 폐허 기사단장",
	"wail_moth": "정예 · 비명 나방여왕", "wraith_lord": "정예 · 망령 대공", "gate_guard": "정예 · 귀문 대장군",
	"ghostfire": "정예 · 귀화 마도사", "pass_king": "정예 · 고갯마루 귀왕",
	"moon_archer": "정예 · 혈월 궁수장", "moon_reaper": "정예 · 혈월 사신대장", "moon_priest": "정예 · 혈월 대사제",
	"abyss_serpent": "정예 · 태고 이무기왕", "abyss_wraith": "정예 · 태고 망혼군주", "abyss_guardian": "정예 · 태고의 수호거신",
}

static func elite_name_for(kind: String) -> String:
	return str(ELITE_NAMES.get(kind, "정예 · " + str(MONSTERS.get(kind, {}).get("name", "요괴")) + " 우두머리"))

## 수련의 탑 영구 보상 (최고층 도달 시 누적 적용)
const TOWER_MILESTONES := [
	{"floor": 1, "name": "첫 관문", "desc": "금전 +6", "coin": 6},
	{"floor": 3, "name": "탑의 가호 I", "desc": "공격력 +1% · 금전 +10", "atk_pct": 0.01, "coin": 10},
	{"floor": 5, "name": "탑의 가호 II", "desc": "체력 +2% · 금전 +18", "hp_pct": 0.02, "coin": 18},
	{"floor": 7, "name": "탑의 가호 III", "desc": "방어력 +1% · 금전 +28", "def_pct": 0.01, "coin": 28},
	{"floor": 10, "name": "탑의 가호 IV", "desc": "공격력 +2% · 치명 +1% · 금전 +50", "atk_pct": 0.02, "crit": 0.01, "coin": 50},
	{"floor": 15, "name": "탑의 가호 V", "desc": "체력 +3% · 궁극 +5% · 금전 +100", "hp_pct": 0.03, "ult_pct": 0.05, "coin": 100},
]

# ---- 절전 모드 · 오프라인 자동사냥 정산 ----
const OFFLINE_MAX_SEC := 28800.0
const OFFLINE_MIN_SEC := 60.0
const OFFLINE_EFF := 0.6
const OFFLINE_KPM := {"village": 10.0, "bamboo": 16.0, "fog": 16.0, "altar": 12.0, "waste": 14.0, "cave": 14.0, "ruins": 13.0, "pass": 12.0, "bloodmoon": 10.0, "abyss": 8.0}

# ---- 금전 거래소 (시뮬레이션 매물) ----
const MARKET_SIZE := 6
const MARKET_REFRESH_SEC := 240.0
const MARKET_PENDING_SEC := 12.0
const MARKET_FEE := 0.05
const MARKET_COIN_YEONGDAN := {"low": 1, "mid": 2, "high": 5}
const MARKET_COIN_BREAK := 2
const MARKET_COIN_STONES10 := 4
const MARKET_COIN_BP := {2: 5, 3: 12, 4: 30}

static func market_gear_price(it) -> int:
	if it == null or not (it is Dictionary) or it.is_empty():
		return 2
	return maxi(2, int(round(gear_power(it) / 38.0)))

static func market_bp_price(id: String) -> int:
	var d: Dictionary = blueprint_def(id)
	if d.is_empty():
		return 5
	return int(MARKET_COIN_BP.get(int(d["rarity"]), 5))

# ---------------- 원터치 가이드 퀘스트 ----------------
const QUESTS := [
	{"title": "각성비기 발동", "type": "ult", "target": "ult", "target_name": "각성비기", "need": 1, "zone": "",
		"desc": "우측의 각성비기 [천화폭렬]을 1회 발동", "gold": 120, "exp": 60, "hp_pot": 2, "mp_pot": 1, "stones": 2, "items": [], "skill": ""},
	{"title": "첫 승리", "type": "kill", "target": "kid", "target_name": "도깨비 새끼", "need": 3, "zone": "village",
		"desc": "도깨비 새끼 3마리 처치", "gold": 150, "exp": 80, "hp_pot": 3, "mp_pot": 0, "stones": 2, "yd": "low", "items": [{"slot": "weapon", "rarity": 1, "ilvl": 3}]},
	{"title": "숨은 보물상자", "type": "chest", "target": "chest", "target_name": "보물상자", "need": 1, "zone": "",
		"desc": "구역 구석의 숨겨진 보물상자 1개 열기", "gold": 100, "exp": 70, "hp_pot": 0, "mp_pot": 0, "yd": "low", "items": []},
	{"title": "대나무숲으로", "type": "kill", "target": "bamboo", "target_name": "대나무 도깨비", "need": 5, "zone": "bamboo",
		"desc": "도깨비 대나무숲에서 대나무 도깨비 5마리 처치", "gold": 260, "exp": 180, "hp_pot": 3, "mp_pot": 2, "stones": 3, "yd": "low", "items": [{"slot": "armor", "rarity": 1, "ilvl": 5}]},
	{"title": "요괴 도감 등록", "type": "codex", "target": "codex", "target_name": "화첩", "need": 3, "zone": "bamboo",
		"desc": "요괴 도감(화첩) 조각 누적 3개 모으기", "gold": 300, "exp": 220, "hp_pot": 0, "mp_pot": 2, "yd": "mid", "items": [], "skill": "bind"},
	{"title": "안개 고개 정벌", "type": "kill", "target": "wraith", "target_name": "안개 망령", "need": 4, "zone": "fog",
		"desc": "안개 고개에서 안개 망령 4마리 처치", "gold": 420, "exp": 300, "hp_pot": 3, "mp_pot": 2, "stones": 4, "yd": "mid", "items": [{"slot": "weapon", "rarity": 2, "ilvl": 8}]},
	{"title": "적혈 도깨비왕", "type": "kill", "target": "boss", "target_name": "적혈 도깨비왕", "need": 1, "zone": "altar",
		"desc": "혈월 제단의 필드 보스 적혈 도깨비왕 처치", "gold": 900, "exp": 600, "hp_pot": 0, "mp_pot": 0, "stones": 6, "break": 2, "yd": "high", "items": [{"slot": "weapon", "rarity": 3, "ilvl": 10}], "talisman": "dokkaebi"},
	{"title": "여명 수호", "type": "kill", "target": "*", "target_name": "아무 요괴", "need": 12, "zone": "", "repeat": true,
		"desc": "아무 요괴 12마리 처치", "gold": 300, "exp": 240, "hp_pot": 2, "mp_pot": 1, "stones": 2, "yd": "low", "items": []},
]
const QUEST_MAIN_COUNT := 7

# ---------------- 계산 헬퍼 ----------------
static func exp_needed(level: int) -> int:
	return int(80 + level * level * 30 + level * 36)

static func base_stats(level: int) -> Dictionary:
	var lv := float(level - 1)
	return {
		"max_hp": 260.0 + 28.0 * lv,
		"max_mp": 100.0 + 6.0 * lv,
		"atk": 30.0 + 5.2 * lv,
		"def": 10.0 + 2.2 * lv,
		"spd": 5.3,
		"crit": 0.08 + 0.002 * lv,
	}

static func make_gear(slot: String, rarity: int, ilvl: int, weapon_type: String = "", rv_override: float = -1.0, bound: bool = false) -> Dictionary:
	rarity = clampi(rarity, 0, MYTH_RARITY)
	ilvl = maxi(ilvl, 1)
	var rv := rv_override if rv_override > 0.0 else (0.9 + randf() * 0.2)
	var it := {"kind": "gear", "slot": slot, "rarity": rarity, "ilvl": ilvl, "name": GEAR_NAMES.get(slot, GEAR_NAMES["weapon"])[rarity],
		"atk": 0, "def": 0, "hp": 0, "crit": 0.0, "acc": 0.0, "rng": 0.0, "eva": 0.0, "regen": 0.0,
		"enh": 0, "opened": 0, "break_lv": 0, "awaken": 0, "inv_gold": 0, "inv_stone": 0, "inv_break": 0,
		"bound": 1 if bound else 0}
	if rarity >= MYTH_RARITY:
		it["set"] = "myth"
	var gf: float = ilvl_growth(ilvl)
	match slot:
		"weapon":
			if weapon_type == "" or not WEAPON_TYPES.has(weapon_type):
				var wk: Array = WEAPON_TYPES.keys()
				weapon_type = str(wk[randi() % wk.size()])
			it["weapon_type"] = weapon_type
			it["name"] = "%s %s" % [WEAPON_RARITY_WORD[rarity], WEAPON_TYPES[weapon_type]["name"]]
			it["atk"] = int(round(([6.0, 12.0, 20.0, 32.0, 48.0, 70.0][rarity] + ilvl * gf * [1.3, 1.9, 2.6, 3.4, 4.4, 5.8][rarity]) * rv * float(WEAPON_TYPES[weapon_type]["atk_m"])))
			match weapon_type:
				"sword":
					it["def"] = int(round(([3.0, 5.0, 8.0, 12.0, 16.0, 24.0][rarity] + ilvl * gf * [0.5, 0.8, 1.1, 1.5, 1.9, 2.5][rarity]) * rv))
					it["crit"] = [0.02, 0.035, 0.05, 0.07, 0.095, 0.125][rarity] + ilvl * 0.0012
				"staff":
					it["hp"] = int(round(([36.0, 70.0, 115.0, 175.0, 255.0, 370.0][rarity] + ilvl * gf * [6.0, 10.0, 14.0, 19.0, 25.0, 33.0][rarity]) * rv))
					it["crit"] = [0.015, 0.028, 0.042, 0.06, 0.08, 0.105][rarity] + ilvl * 0.001
					it["rng"] = 0.9 + rarity * 0.35
				"fan":
					it["def"] = int(round(([3.0, 5.0, 8.0, 12.0, 16.0, 24.0][rarity] + ilvl * gf * [0.5, 0.8, 1.1, 1.5, 1.9, 2.5][rarity]) * rv))
					it["acc"] = [6.0, 10.0, 14.0, 18.0, 24.0, 32.0][rarity] + ilvl * gf * [0.6, 0.9, 1.2, 1.6, 2.0, 2.6][rarity]
				"bow":
					it["hp"] = int(round(([24.0, 46.0, 76.0, 116.0, 170.0, 245.0][rarity] + ilvl * gf * [4.0, 7.0, 10.0, 13.0, 17.0, 22.0][rarity]) * rv))
					it["acc"] = [8.0, 12.0, 16.0, 20.0, 26.0, 34.0][rarity] + ilvl * gf * [0.8, 1.1, 1.4, 1.8, 2.2, 2.8][rarity]
					it["rng"] = 1.1 + rarity * 0.4
		"armor":
			it["def"] = int(round(([5.0, 9.0, 14.0, 21.0, 30.0, 44.0][rarity] + ilvl * gf * [0.9, 1.3, 1.9, 2.6, 3.4, 4.4][rarity]) * rv))
			it["hp"] = int(round(([26.0, 48.0, 80.0, 130.0, 195.0, 285.0][rarity] + ilvl * gf * [5.0, 8.0, 13.0, 19.0, 25.0, 33.0][rarity]) * rv))
		"helm":
			it["def"] = int(round(([2.0, 3.5, 5.5, 8.0, 11.5, 16.5][rarity] + ilvl * gf * [0.3, 0.5, 0.7, 1.0, 1.35, 1.75][rarity]) * rv))
			it["crit"] = [0.02, 0.035, 0.05, 0.07, 0.09, 0.12][rarity] + ilvl * 0.0012
		"gloves":
			it["def"] = int(round(([1.5, 2.5, 4.0, 6.0, 8.5, 12.5][rarity] + ilvl * gf * [0.2, 0.35, 0.5, 0.7, 0.95, 1.25][rarity]) * rv))
			it["acc"] = [6.0, 10.0, 14.0, 18.0, 24.0, 32.0][rarity] + ilvl * gf * [0.6, 0.9, 1.2, 1.6, 2.0, 2.6][rarity]
		"bracelet":
			it["hp"] = int(round(([14.0, 26.0, 42.0, 68.0, 102.0, 148.0][rarity] + ilvl * gf * [2.0, 3.5, 5.0, 7.0, 9.5, 12.5][rarity]) * rv))
			it["eva"] = [5.0, 8.0, 11.0, 15.0, 19.0, 25.0][rarity] + ilvl * gf * [0.5, 0.7, 0.9, 1.2, 1.5, 1.9][rarity]
		"belt":
			it["def"] = int(round(([2.0, 3.5, 5.5, 8.0, 11.5, 16.5][rarity] + ilvl * gf * [0.3, 0.5, 0.7, 1.0, 1.35, 1.75][rarity]) * rv))
			it["regen"] = [2.0, 4.0, 6.0, 9.0, 13.0, 18.0][rarity] + ilvl * gf * [0.4, 0.6, 0.8, 1.1, 1.4, 1.8][rarity]
	it["price"] = int(round([18.0, 48.0, 120.0, 280.0, 620.0, 1500.0][rarity] * (1.0 + ilvl * 0.18)))
	return it

## 구세이브 장비 딕셔너리에 v0.2.0 필드 보정 (기존 장비는 투자 0으로 유지)
static func normalize_gear(it) -> Dictionary:
	if not (it is Dictionary) or it.is_empty():
		return {}
	var d: Dictionary = it
	if str(d.get("slot", "")) == "weapon" and not WEAPON_TYPES.has(str(d.get("weapon_type", ""))):
		d["weapon_type"] = "sword"
	for k in ["crit", "acc", "rng", "eva", "regen"]:
		if not d.has(k):
			d[k] = 0.0
	for k in ["enh", "opened", "break_lv", "awaken", "inv_gold", "inv_stone", "inv_break", "bound"]:
		if not d.has(k):
			d[k] = 0
	return d

static func gear_mult(it) -> float:
	if not (it is Dictionary) or it.is_empty():
		return 1.0
	var m: float = enh_mult(int(it.get("enh", 0)))
	if int(it.get("opened", 0)) == 1:
		m *= 1.0 + OPEN_BONUS
	m *= 1.0 + BREAK_PCT_PER * float(clampi(int(it.get("break_lv", 0)), 0, BREAK_MAX))
	m *= 1.0 + AWAKEN_PCT_PER * float(clampi(int(it.get("awaken", 0)), 0, AWAKEN_MAX))
	return m

static func gear_stats(it) -> Dictionary:
	if not (it is Dictionary) or it.is_empty():
		return {"atk": 0, "def": 0, "hp": 0, "crit": 0.0, "acc": 0.0, "rng": 0.0, "eva": 0.0, "regen": 0.0}
	var m: float = gear_mult(it)
	return {
		"atk": int(round(float(it.get("atk", 0)) * m)),
		"def": int(round(float(it.get("def", 0)) * m)),
		"hp": int(round(float(it.get("hp", 0)) * m)),
		"crit": float(it.get("crit", 0.0)) * m,
		"acc": float(it.get("acc", 0.0)) * m,
		"rng": float(it.get("rng", 0.0)) * m,
		"eva": float(it.get("eva", 0.0)) * m,
		"regen": float(it.get("regen", 0.0)) * m,
	}

static func gear_power(it) -> float:
	if it == null or not (it is Dictionary) or it.is_empty():
		return 0.0
	var s: Dictionary = gear_stats(it)
	return float(s["atk"]) * 3.0 + float(s["def"]) * 2.2 + float(s["hp"]) * 0.32 + float(s["crit"]) * 420.0 + float(s["acc"]) * 1.5 + float(s["rng"]) * 40.0 + float(s["eva"]) * 3.0 + float(s["regen"]) * 2.5

# ---- v0.2.0 장비 성장 비용 / 환급 ----
static func enh_cost(lvl: int) -> Dictionary:
	if lvl < ENH_OPEN_REQ:
		return {"gold": int(20 + lvl * 10 + lvl * lvl * 0.3), "stone": 1 + int(lvl / 10)}
	# +51~+100 초월 강화 구간: 장비 레벨이 높을수록 강화석이 늘어난다
	return {"gold": int(20 + lvl * 10 + lvl * lvl * 0.3), "stone": 5 + int((lvl - ENH_OPEN_REQ) / 5)}

static func open_cost() -> Dictionary:
	return {"gold": 1500, "break": 3}

static func break_cost(break_lv: int) -> Dictionary:
	return {"gold": 1200 * (break_lv + 1), "break": 2 + break_lv}

static func awaken_cost(awaken: int) -> Dictionary:
	return {"gold": 4000 * (awaken + 1)}

static func gear_refund(it) -> Dictionary:
	return {"gold": int(it.get("inv_gold", 0)) + int(it.get("price", 0)), "stone": int(it.get("inv_stone", 0)), "break": int(it.get("inv_break", 0))}

static func gear_tag(it) -> String:
	if it == null or not (it is Dictionary) or it.is_empty():
		return ""
	var parts: Array = []
	var enh: int = int(it.get("enh", 0))
	if enh > 0:
		parts.append("+%d" % enh)
	if int(it.get("opened", 0)) == 1:
		parts.append("개방")
	if int(it.get("break_lv", 0)) > 0:
		parts.append("돌파%d" % int(it.get("break_lv", 0)))
	if int(it.get("awaken", 0)) > 0:
		parts.append("각성%d" % int(it.get("awaken", 0)))
	return " ".join(parts)

static func gear_display_name(it) -> String:
	var tag: String = gear_tag(it)
	if tag == "":
		return str(it.get("name", ""))
	return "+%d %s" % [int(it.get("enh", 0)), str(it.get("name", ""))] if tag.begins_with("+") else "%s %s" % [str(it.get("name", "")), tag]

static func gear_type_label(it) -> String:
	var slot: String = str(it.get("slot", ""))
	if slot == "weapon" and WEAPON_TYPES.has(str(it.get("weapon_type", ""))):
		return str(WEAPON_TYPES[str(it["weapon_type"])]["name"])
	return str(GEAR_SLOT_NAMES.get(slot, slot))

static func gear_specialty_text(it) -> String:
	var slot: String = str(it.get("slot", ""))
	if slot == "weapon" and WEAPON_TYPES.has(str(it.get("weapon_type", ""))):
		return "%s — %s" % [WEAPON_TYPES[str(it["weapon_type"])]["name"], WEAPON_TYPES[str(it["weapon_type"])]["desc"]]
	return "%s — %s" % [GEAR_SLOT_NAMES.get(slot, slot), GEAR_SLOT_SPECIALTY.get(slot, "")]

## 동일 장비(같은 부위·같은 희귀도·같은 무기 유형 = 같은 이름)인지
static func is_duplicate_gear(a, b) -> bool:
	if a == null or b == null or not (a is Dictionary) or not (b is Dictionary) or a.is_empty() or b.is_empty():
		return false
	return str(a.get("slot", "")) == str(b.get("slot", "")) and int(a.get("rarity", 0)) == int(b.get("rarity", 0)) and str(a.get("weapon_type", "")) == str(b.get("weapon_type", "")) and str(a.get("name", "")) == str(b.get("name", ""))

static func roll_gear(ilvl: int, bonus: float = 0.0) -> Dictionary:
	var slot: String = GEAR_SLOTS[randi() % GEAR_SLOTS.size()]
	var r := randf() + bonus
	var rarity := 0
	if r > 0.96: rarity = 3
	elif r > 0.82: rarity = 2
	elif r > 0.55: rarity = 1
	if slot == "weapon":
		var wk: Array = WEAPON_TYPES.keys()
		return make_gear(slot, rarity, ilvl, str(wk[randi() % wk.size()]))
	return make_gear(slot, rarity, ilvl)

static func make_talisman(set_id: String, rarity: int, ilvl: int) -> Dictionary:
	rarity = clampi(rarity, 0, 3)
	ilvl = maxi(ilvl, 1)
	var rv := 0.9 + randf() * 0.2
	var gf: float = 1.0 + maxf(0.0, float(ilvl) - 15.0) * 0.05
	var sd: Dictionary = TAL_SETS[set_id]
	var it := {"kind": "talisman", "set": set_id, "rarity": rarity, "ilvl": ilvl,
		"name": "[%s] %s" % [RARITY_NAMES[rarity], sd["names"][rarity]],
		"atk": int(round(([2.0, 4.0, 7.0, 11.0][rarity] + ilvl * gf * [0.3, 0.5, 0.8, 1.2][rarity]) * rv)),
		"hp": int(round(([12.0, 24.0, 42.0, 68.0][rarity] + ilvl * gf * [2.0, 4.0, 6.0, 9.0][rarity]) * rv)),
		"def": int(round(([1.0, 2.0, 4.0, 6.0][rarity] + ilvl * gf * [0.15, 0.3, 0.5, 0.8][rarity]) * rv)),
		"crit": [0.0, 0.01, 0.02, 0.03][rarity]}
	it["price"] = int(round([22.0, 55.0, 130.0, 300.0][rarity] * (1.0 + ilvl * 0.16)))
	return it

static func talisman_power(it) -> float:
	if it == null or not (it is Dictionary) or it.is_empty():
		return 0.0
	return float(it.get("atk", 0)) * 3.0 + float(it.get("def", 0)) * 2.2 + float(it.get("hp", 0)) * 0.32 + float(it.get("crit", 0)) * 420.0 + [0.0, 2.0, 5.0, 9.0, 14.0][clampi(int(it.get("rarity", 0)), 0, 4)]

static func roll_talisman(ilvl: int, bonus: float = 0.0) -> Dictionary:
	var set_id: String = TAL_SET_ORDER[randi() % TAL_SET_ORDER.size()]
	var r := randf() + bonus
	var rarity := 0
	if r > 0.96: rarity = 3
	elif r > 0.82: rarity = 2
	elif r > 0.55: rarity = 1
	return make_talisman(set_id, rarity, ilvl)

static func gear_summary(it: Dictionary) -> String:
	var s: Dictionary = gear_stats(it)
	var parts: Array = []
	if int(s["atk"]) > 0: parts.append("공격 +%d" % int(s["atk"]))
	if int(s["def"]) > 0: parts.append("방어 +%d" % int(s["def"]))
	if int(s["hp"]) > 0: parts.append("체력 +%d" % int(s["hp"]))
	if float(s["crit"]) > 0.0005: parts.append("치명 +%.1f%%" % (float(s["crit"]) * 100.0))
	if float(s["acc"]) > 0.05: parts.append("명중 +%d" % int(round(float(s["acc"]))))
	if float(s["rng"]) > 0.05: parts.append("사거리 +%.1fm" % float(s["rng"]))
	if float(s["eva"]) > 0.05: parts.append("회피 +%d" % int(round(float(s["eva"]))))
	if float(s["regen"]) > 0.05: parts.append("자연회복 +%.1f/초" % float(s["regen"]))
	return "  ".join(parts)

static func quest_reward_item_names(q: Dictionary) -> Array:
	var out: Array = []
	for it in q.get("items", []):
		var r: int = clampi(int(it.get("rarity", 0)), 0, 3)
		var slot: String = str(it.get("slot", "weapon"))
		out.append("[%s] %s" % [RARITY_NAMES[r], GEAR_NAMES[slot][r]])
	return out

static func new_save() -> Dictionary:
	var chests := {}
	for z in ZONE_ORDER:
		chests[z] = [0, 0, 0]
	var codex := {}
	var ck := {}
	for k in CODEX_ORDER:
		codex[k] = 0
		ck[k] = 0
	var zc := {}
	for z in ZONE_ORDER:
		zc[z] = 0
	var preset_a: Array = STARTER_DECK.duplicate()
	var preset_b: Array = DEFAULT_PRESET_B.duplicate()
	return {
		"ver": SAVE_VER, "level": 1, "exp": 0, "gold": 150, "gold_coin": 0, "hp_pot": 5, "mp_pot": 3,
		"stones": 0, "break_stones": 0, "skill_shards": 0,
		"sect_tokens": 0, "gi_stones": 0, "skill_bt": {}, "skill_awaken_lv": 0,
		"gi_nodes": [0, 0, 0, 0, 0], "inner_path": [{}, {}, {}, {}],
		"arena_clears": {"arena_defense": 0, "arena_relic": 0, "arena_trial": 0, "arena_garden": 0}, "arena_best": {"arena_defense": 0, "arena_relic": 0, "arena_trial": 0, "arena_garden": 0},
		"gokok": 0, "mirror_best": 0, "mirror_stage": 1, "myth_stones": 0, "garden_auto": false,
		"guardians": guardian_default_state(), "guardian_eq": "dokkaebi",
		"daily_prog": {}, "daily_claimed": {}, "daily_key": 0, "weekly_prog": {}, "weekly_claimed": {}, "weekly_key": 0,
		"blueprints": {}, "tower_best": 0, "dungeon_best": {"flame": 0, "den": 0, "tower": 0},
		"yeongdan": {"low": 0, "mid": 0, "high": 0},
		"hp": -1.0, "mp": -1.0,
		"unlocked": STARTER_SKILLS.duplicate(), "deck": preset_a.duplicate(), "presets": {"A": preset_a, "B": preset_b}, "active_preset": "A",
		"potion_auto_pct": 50, "ult_gauge": 100.0,
		"equipped": {"weapon": null, "armor": null, "helm": null, "gloves": null, "bracelet": null, "belt": null}, "gear_inv": [],
		"talismans": [], "tal_eq": [null, null, null, null, null],
		"outfit": "default", "mount": "none", "outfits_owned": ["default"], "mounts_owned": ["none"],
		"hat": "none", "weapon_skin": "none", "dye": "none", "aura": "none",
		"hats_owned": ["none"], "weapon_skins_owned": ["none"], "auras_owned": ["none"],
		"guild_warehouse": {"stones": 0, "gistone": 0, "yeongdan_high": 0}, "guild_buffs": [0, 0, 0],
		"world_boss_kills": 0, "world_boss_best": {}, "combo_total": 0,
		"codex": codex, "codex_kills": ck, "chests": chests, "zone_clear": zc,
		"titles_owned": {}, "title_eq": "", "preset_names": {"A": "사냥 광역", "B": "보스 단일"}, "auto_target_mode": "nearest", "gear_codex": {}, "best_combo": 0,
		"relic_shards": 0, "relics": {}, "story_seen": 0,
		"guild_contrib": 0, "guild_lanterns": [0, 0, 0], "guild_weekly_dmg": 0.0, "guild_week_id": 0, "guild_weekly_claimed": false,
		"quest_idx": 0, "quest_prog": 0, "zone": "village", "pos": [-6.0, 2.4],
		"kills": 0, "boss_kills": 0, "evade_count": 0, "playtime": 0.0, "auto": false,
	}

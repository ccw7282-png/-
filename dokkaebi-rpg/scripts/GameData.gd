class_name GameData
extends RefCounted
## 도깨비전: 여명록 — 게임 데이터 / 밸런스 / 정의 (100% 오리지널 한국 설화 세계관)

const GAME_TITLE := "도깨비전: 여명록"
const VERSION := "0.1.0"
const IMG := "res://assets/img/"

const RARITY_NAMES := ["일반", "고급", "희귀", "영웅"]
const RARITY_COLORS := [Color(0.80, 0.80, 0.78), Color(0.45, 0.88, 0.52), Color(0.42, 0.68, 1.0), Color(1.0, 0.72, 0.25)]

# ---------------- 4계열 (무직업 자유 스킬 덱) ----------------
const FAMILY_ORDER := ["fire", "wind", "curse", "guard"]
const FAMILIES := {
	"fire": {"name": "화력", "desc": "불 · 폭발", "color": Color(1.0, 0.48, 0.22), "ult_id": "ult_fire"},
	"wind": {"name": "질풍", "desc": "연타 · 이동", "color": Color(0.38, 0.95, 0.62), "ult_id": "ult_wind"},
	"curse": {"name": "주술", "desc": "제어 · 번개", "color": Color(0.72, 0.52, 1.0), "ult_id": "ult_thunder"},
	"guard": {"name": "수호", "desc": "회복 · 방어", "color": Color(1.0, 0.85, 0.42), "ult_id": "ult_guard"},
}

const DECK_SIZE := 5
const SYNERGY_NEED := 3

const STATUS_NAMES := {"burn": "화상", "shock": "감전", "bind": "속박", "curse": "저주"}
const STATUS_COLORS := {"burn": Color(1.0, 0.5, 0.2), "shock": Color(0.78, 0.62, 1.0), "bind": Color(0.55, 0.9, 1.0), "curse": Color(0.85, 0.35, 0.9)}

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
		"desc": "하늘에서 유성이 떨어져 3번 폭발한다. [화상] 부여",
		"mult": 1.35, "radius": 3.8, "pulses": 3, "status": "burn", "status_t": 4.0},
	# ---- 질풍 (연타·이동) ----
	"rush": {"name": "연풍연타", "fam": "wind", "icon": "sk_rush.png", "cd": 3.4, "mp": 10.0, "kind": "melee_multi",
		"desc": "전방으로 빠른 연타 4회. 화상·감전 적에게 추가 피해",
		"mult": 0.92, "hits": 4, "range": 3.5, "arc": 110.0, "bonus_status": 0.3},
	"galedash": {"name": "질풍돌진", "fam": "wind", "icon": "sk_galedash.png", "cd": 6.0, "mp": 20.0, "kind": "dash",
		"desc": "전방으로 7.5m 돌진해 경로의 적을 베고 기세를 얻는다",
		"mult": 2.5, "range": 7.5, "width": 2.6},
	"whirl": {"name": "광풍휘두르기", "fam": "wind", "icon": "sk_whirl.png", "cd": 5.0, "mp": 18.0, "kind": "aoe_self",
		"desc": "회전하며 주위 3.4m를 녹색 바람으로 벤다",
		"mult": 1.85, "radius": 3.4},
	"storm": {"name": "천풍난무", "fam": "wind", "icon": "sk_storm.png", "cd": 11.0, "mp": 38.0, "kind": "storm",
		"desc": "주위 4m에 6연속 폭풍 베기. 상태이상 적에게 추가 피해",
		"mult": 0.9, "hits": 6, "radius": 4.0, "bonus_status": 0.3},
	# ---- 주술 (제어·번개) ----
	"thunder": {"name": "뇌전부", "fam": "curse", "icon": "sk_thunder.png", "cd": 5.0, "mp": 18.0, "kind": "chain_strike",
		"desc": "적 3명에게 번개를 내리친다. [감전] 부여",
		"mult": 1.95, "count": 3, "range": 11.0, "status": "shock", "status_t": 4.0},
	"bind": {"name": "속박부", "fam": "curse", "icon": "sk_bind.png", "cd": 8.0, "mp": 24.0, "kind": "bind",
		"desc": "대상 주변 2.6m를 봉인해 2.2초 [속박]하고 피해를 준다",
		"mult": 1.1, "radius": 2.6, "stun": 2.2, "range": 11.0, "status": "bind", "status_t": 2.2},
	"curse": {"name": "저주부", "fam": "curse", "icon": "sk_curse.png", "cd": 7.0, "mp": 22.0, "kind": "curse_aoe",
		"desc": "대상 주변 3m에 [저주]를 걸어 6초간 받는 피해 +20%",
		"mult": 1.3, "radius": 3.0, "range": 11.0, "status": "curse", "status_t": 6.0},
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
}

## 각성비기 (같은 계열 3개 장착 시 자동 활성화 → 궁극기 슬롯)
const ULTIMATES := {
	"fire": {"name": "천화폭렬", "icon": "ult_fire.png", "desc": "주위 7m를 천화로 불태운다. [화상] 부여",
		"mult": 7.0, "radius": 7.0, "status": "burn", "status_t": 5.0, "color": Color(1.0, 0.45, 0.18)},
	"wind": {"name": "천풍난무", "icon": "ult_wind.png", "desc": "주위 적에게 천 번의 바람 칼날을 퍼붓는다 (8연타)",
		"mult": 1.55, "hits": 8, "radius": 6.5, "color": Color(0.38, 0.95, 0.62)},
	"curse": {"name": "뇌제강림", "icon": "ult_thunder.png", "desc": "적 6명에게 뇌제의 벼락을 내리친다. 상태이상 적에게 추가 피해",
		"mult": 3.0, "count": 6, "range": 14.0, "status": "shock", "status_t": 5.0, "bonus_status": 0.35, "color": Color(0.75, 0.55, 1.0)},
	"guard": {"name": "금강결계", "icon": "ult_guard.png", "desc": "결계를 펼쳐 35% 회복 + 보호막 + 8초간 공격력 +40%",
		"mult": 2.6, "radius": 5.0, "heal_pct": 0.35, "shield_pct": 0.40, "buff": 0.40, "buff_t": 8.0, "color": Color(1.0, 0.85, 0.42)},
}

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

# ---------------- 3D 월드 좌표 (x, z) ----------------
const PLAY_RECT := Rect2(-13.0, -7.2, 26.0, 14.4)

## 몬스터 (모두 오리지널 요괴)
const MONSTERS := {
	"kid": {"name": "도깨비 새끼", "sprite": "mon_dokkaebi_kid.png", "h": 2.0, "hp": 46.0, "atk": 8.0, "def": 1.0, "spd": 2.7,
		"exp": 12.0, "gold": [4, 9], "aggro": 5.0, "atk_range": 1.6, "atk_cd": 1.4, "radius": 0.55, "shadow": 0.55, "ranged": false},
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
}

# ---------------- 요괴 도감 (화첩) ----------------
const CODEX_ORDER := ["kid", "bamboo", "toad", "wraith", "hunter", "boss"]
const CODEX_MAX := 3
const CODEX_BONUS_PER := {"atk_pct": 0.02, "hp_pct": 0.02, "crit": 0.01}
const CODEX_DESC := {
	"kid": "한옥 마을 담장 너머를 엿보는 장난꾸러기 도깨비. 방망이를 들고도 겁이 없다.",
	"bamboo": "대나무에 깃들어 살아 움직이는 도깨비. 붉은 가면 뒤로 웃음소리가 새어 나온다.",
	"toad": "이끼와 버섯이 자란 늪지의 두꺼비 요괴. 묵직한 몸으로 밀어붙인다.",
	"wraith": "안개 속에서 등불을 흔드는 망령. 멀리서 푸른 불을 쏘아 보낸다.",
	"hunter": "혈월에 물든 도깨비 사냥꾼. 뼈로 만든 활로 급소를 노린다.",
	"boss": "혈월 제단을 지키는 도깨비들의 왕. 불타는 철퇴로 대지를 내리친다.",
}

static func codex_total_shards(codex: Dictionary) -> int:
	var n := 0
	for k in CODEX_ORDER:
		n += int(codex.get(k, 0))
	return n

# ---------------- 구역 (3D 월드) ----------------
const ZONE_ORDER := ["village", "bamboo", "fog", "altar"]
const ZONES := {
	"village": {
		"name": "한옥 마을", "sub": "여명 수련장", "gnd": "gnd_village.jpg", "backdrop": "backdrop_village.jpg",
		"sky": Color(0.60, 0.50, 0.42), "ambient": Color(0.95, 0.84, 0.72), "ambient_e": 0.72, "fog": 0.0, "fog_col": Color(0.85, 0.72, 0.58),
		"sun_col": Color(1.0, 0.86, 0.66), "sun_e": 1.05, "accent": Color(1.0, 0.72, 0.35),
		"spawns": [
			{"kind": "kid", "center": Vector2(-10.4, -1.4), "radius": 2.0, "max": 2},
			{"kind": "kid", "center": Vector2(10.6, -1.2), "radius": 2.0, "max": 2},
		],
		"chests": [Vector2(-11.3, 5.0), Vector2(11.2, -5.4), Vector2(5.0, 6.2)],
		"portal": Vector2(0.0, -6.3), "portal_to": "bamboo",
	},
	"bamboo": {
		"name": "도깨비 대나무숲", "sub": "수상한 웃음소리", "gnd": "gnd_bamboo.jpg", "backdrop": "backdrop_bamboo.jpg",
		"sky": Color(0.16, 0.30, 0.20), "ambient": Color(0.66, 0.86, 0.68), "ambient_e": 0.8, "fog": 0.008, "fog_col": Color(0.42, 0.66, 0.50),
		"sun_col": Color(0.85, 1.0, 0.78), "sun_e": 1.15, "accent": Color(0.35, 0.95, 0.75),
		"spawns": [
			{"kind": "bamboo", "center": Vector2(-8.0, -2.0), "radius": 3.0, "max": 3},
			{"kind": "bamboo", "center": Vector2(8.2, 0.5), "radius": 3.0, "max": 3},
			{"kind": "toad", "center": Vector2(0.0, -4.6), "radius": 2.4, "max": 2},
			{"kind": "toad", "center": Vector2(-3.0, 4.8), "radius": 2.2, "max": 1},
		],
		"chests": [Vector2(-11.4, -5.6), Vector2(11.5, 5.6), Vector2(-11.0, 5.8)],
		"portal": Vector2(0.0, 6.2), "portal_to": "village",
	},
	"fog": {
		"name": "안개 고개", "sub": "혼령이 우는 길", "gnd": "gnd_fog.jpg", "backdrop": "backdrop_fog.jpg",
		"sky": Color(0.20, 0.26, 0.32), "ambient": Color(0.72, 0.82, 0.92), "ambient_e": 0.78, "fog": 0.016, "fog_col": Color(0.62, 0.72, 0.82),
		"sun_col": Color(0.78, 0.88, 1.0), "sun_e": 1.0, "accent": Color(0.55, 0.85, 1.0),
		"spawns": [
			{"kind": "wraith", "center": Vector2(-7.0, -2.5), "radius": 3.0, "max": 3},
			{"kind": "wraith", "center": Vector2(7.2, -2.0), "radius": 3.0, "max": 3},
			{"kind": "hunter", "center": Vector2(0.0, -4.8), "radius": 2.4, "max": 1},
			{"kind": "bamboo", "center": Vector2(0.0, 4.5), "radius": 2.6, "max": 2},
		],
		"chests": [Vector2(-11.4, 5.6), Vector2(11.4, -5.4), Vector2(7.5, 5.9)],
		"portal": Vector2(0.0, 6.2), "portal_to": "bamboo",
	},
	"altar": {
		"name": "혈월 제단", "sub": "적혈 도깨비왕의 제단", "gnd": "gnd_altar.jpg", "backdrop": "backdrop_altar.jpg",
		"sky": Color(0.14, 0.06, 0.08), "ambient": Color(0.82, 0.66, 0.66), "ambient_e": 0.68, "fog": 0.010, "fog_col": Color(0.5, 0.2, 0.22),
		"sun_col": Color(1.0, 0.72, 0.66), "sun_e": 0.95, "accent": Color(1.0, 0.28, 0.22),
		"spawns": [
			{"kind": "hunter", "center": Vector2(-8.4, -2.6), "radius": 2.4, "max": 1},
			{"kind": "hunter", "center": Vector2(8.4, -2.6), "radius": 2.4, "max": 1},
			{"kind": "wraith", "center": Vector2(-6.5, 3.6), "radius": 2.4, "max": 1},
			{"kind": "wraith", "center": Vector2(6.5, 3.6), "radius": 2.4, "max": 1},
		],
		"chests": [Vector2(-11.4, -5.6), Vector2(11.4, 5.6), Vector2(-10.8, 5.8)],
		"portal": Vector2(0.0, 6.2), "portal_to": "fog", "boss_pos": Vector2(0.0, -4.0),
	},
}

## 숨겨진 보물상자 보상 (구역별 3개)
const CHEST_REWARDS := {
	"village": [
		{"gold": 150, "skill": "whirl"},
		{"gold": 120, "codex": 1, "hp_pot": 3},
		{"gold": 200, "outfit": "azure"},
	],
	"bamboo": [
		{"gold": 220, "skill": "galedash"},
		{"gold": 180, "talisman": "rabbit"},
		{"gold": 260, "mount": "tiger"},
	],
	"fog": [
		{"gold": 300, "skill": "curse"},
		{"gold": 240, "talisman": "lotus"},
		{"gold": 320, "codex": 1, "skill": "skylight"},
	],
	"altar": [
		{"gold": 450, "skill": "meteor"},
		{"gold": 400, "outfit": "crimson"},
		{"gold": 500, "talisman": "phoenix", "mount": "lion"},
	],
}

# ---------------- 외형 / 탈것 (능력치 없는 순수 꾸미기) ----------------
const OUTFIT_ORDER := ["default", "azure", "crimson", "gold", "shadow"]
const OUTFITS := {
	"default": {"name": "여명 도포", "dye": Color(1.0, 1.0, 1.0), "desc": "수련자 기본 도포"},
	"azure": {"name": "청람 도포", "dye": Color(0.68, 0.88, 1.12), "desc": "푸른 새벽 빛 염색"},
	"crimson": {"name": "적월 도포", "dye": Color(1.14, 0.70, 0.66), "desc": "혈월 빛 염색"},
	"gold": {"name": "금광 도포", "dye": Color(1.12, 1.02, 0.72), "desc": "여명 금빛 염색"},
	"shadow": {"name": "묵야 도포", "dye": Color(0.62, 0.62, 0.86), "desc": "밤안개 염색"},
}
const MOUNT_ORDER := ["none", "tiger", "lion"]
const MOUNTS := {
	"none": {"name": "없음", "sprite": "", "h": 0.0, "desc": "직접 걸어 다닙니다"},
	"tiger": {"name": "산군 호랑이", "sprite": "mount_tiger.png", "h": 2.3, "desc": "산을 다스리는 신통한 호랑이"},
	"lion": {"name": "구름 해태", "sprite": "mount_lion.png", "h": 2.3, "desc": "구름을 타고 다니는 해태"},
}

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
const GEAR_SLOTS := ["weapon", "armor"]
const GEAR_SLOT_NAMES := {"weapon": "무기", "armor": "법의"}
const GEAR_ICONS := {"weapon": "icon_weapon.png", "armor": "icon_armor.png"}
const GEAR_NAMES := {
	"weapon": ["무명 부적검", "푸른 기운검", "여명 참월검", "도깨비왕 멸마검"],
	"armor": ["무명 도복", "청람 도포", "도깨비 문갑", "적월 천갑"],
}

# ---------------- 원터치 가이드 퀘스트 ----------------
const QUESTS := [
	{"title": "각성비기 발동", "type": "ult", "target": "ult", "target_name": "각성비기", "need": 1, "zone": "",
		"desc": "우측의 각성비기 [천화폭렬]을 1회 발동", "gold": 120, "exp": 60, "hp_pot": 2, "mp_pot": 1, "items": [], "skill": ""},
	{"title": "첫 승리", "type": "kill", "target": "kid", "target_name": "도깨비 새끼", "need": 3, "zone": "village",
		"desc": "도깨비 새끼 3마리 처치", "gold": 150, "exp": 80, "hp_pot": 3, "mp_pot": 0, "items": [{"slot": "weapon", "rarity": 1, "ilvl": 3}]},
	{"title": "숨은 보물상자", "type": "chest", "target": "chest", "target_name": "보물상자", "need": 1, "zone": "",
		"desc": "구역 구석의 숨겨진 보물상자 1개 열기", "gold": 100, "exp": 70, "hp_pot": 0, "mp_pot": 0, "items": []},
	{"title": "대나무숲으로", "type": "kill", "target": "bamboo", "target_name": "대나무 도깨비", "need": 5, "zone": "bamboo",
		"desc": "도깨비 대나무숲에서 대나무 도깨비 5마리 처치", "gold": 260, "exp": 180, "hp_pot": 3, "mp_pot": 2, "items": [{"slot": "armor", "rarity": 1, "ilvl": 5}]},
	{"title": "요괴 도감 등록", "type": "codex", "target": "codex", "target_name": "화첩", "need": 3, "zone": "bamboo",
		"desc": "요괴 도감(화첩) 조각 누적 3개 모으기", "gold": 300, "exp": 220, "hp_pot": 0, "mp_pot": 2, "items": [], "skill": "bind"},
	{"title": "안개 고개 정벌", "type": "kill", "target": "wraith", "target_name": "안개 망령", "need": 4, "zone": "fog",
		"desc": "안개 고개에서 안개 망령 4마리 처치", "gold": 420, "exp": 300, "hp_pot": 3, "mp_pot": 2, "items": [{"slot": "weapon", "rarity": 2, "ilvl": 8}]},
	{"title": "적혈 도깨비왕", "type": "kill", "target": "boss", "target_name": "적혈 도깨비왕", "need": 1, "zone": "altar",
		"desc": "혈월 제단의 필드 보스 적혈 도깨비왕 처치", "gold": 900, "exp": 600, "hp_pot": 0, "mp_pot": 0, "items": [{"slot": "weapon", "rarity": 3, "ilvl": 10}], "talisman": "dokkaebi"},
	{"title": "여명 수호", "type": "kill", "target": "*", "target_name": "아무 요괴", "need": 12, "zone": "", "repeat": true,
		"desc": "아무 요괴 12마리 처치", "gold": 300, "exp": 240, "hp_pot": 2, "mp_pot": 1, "items": []},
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

static func make_gear(slot: String, rarity: int, ilvl: int) -> Dictionary:
	rarity = clampi(rarity, 0, 3)
	ilvl = maxi(ilvl, 1)
	var rv := 0.9 + randf() * 0.2
	var it := {"kind": "gear", "slot": slot, "rarity": rarity, "ilvl": ilvl, "name": GEAR_NAMES[slot][rarity], "atk": 0, "def": 0, "hp": 0}
	if slot == "weapon":
		it["atk"] = int(round(([6.0, 12.0, 20.0, 32.0][rarity] + ilvl * [1.3, 1.9, 2.6, 3.4][rarity]) * rv))
	else:
		it["def"] = int(round(([5.0, 9.0, 14.0, 21.0][rarity] + ilvl * [0.9, 1.3, 1.9, 2.6][rarity]) * rv))
		it["hp"] = int(round(([26.0, 48.0, 80.0, 130.0][rarity] + ilvl * [5.0, 8.0, 13.0, 19.0][rarity]) * rv))
	it["price"] = int(round([18.0, 48.0, 120.0, 280.0][rarity] * (1.0 + ilvl * 0.18)))
	return it

static func gear_power(it) -> float:
	if it == null or not (it is Dictionary) or it.is_empty():
		return 0.0
	return float(it.get("atk", 0)) * 3.0 + float(it.get("def", 0)) * 2.2 + float(it.get("hp", 0)) * 0.32

static func roll_gear(ilvl: int, bonus: float = 0.0) -> Dictionary:
	var slot: String = GEAR_SLOTS[randi() % GEAR_SLOTS.size()]
	var r := randf() + bonus
	var rarity := 0
	if r > 0.96: rarity = 3
	elif r > 0.82: rarity = 2
	elif r > 0.55: rarity = 1
	return make_gear(slot, rarity, ilvl)

static func make_talisman(set_id: String, rarity: int, ilvl: int) -> Dictionary:
	rarity = clampi(rarity, 0, 3)
	ilvl = maxi(ilvl, 1)
	var rv := 0.9 + randf() * 0.2
	var sd: Dictionary = TAL_SETS[set_id]
	var it := {"kind": "talisman", "set": set_id, "rarity": rarity, "ilvl": ilvl,
		"name": "[%s] %s" % [RARITY_NAMES[rarity], sd["names"][rarity]],
		"atk": int(round(([2.0, 4.0, 7.0, 11.0][rarity] + ilvl * [0.3, 0.5, 0.8, 1.2][rarity]) * rv)),
		"hp": int(round(([12.0, 24.0, 42.0, 68.0][rarity] + ilvl * [2.0, 4.0, 6.0, 9.0][rarity]) * rv)),
		"def": int(round(([1.0, 2.0, 4.0, 6.0][rarity] + ilvl * [0.15, 0.3, 0.5, 0.8][rarity]) * rv)),
		"crit": [0.0, 0.01, 0.02, 0.03][rarity]}
	it["price"] = int(round([22.0, 55.0, 130.0, 300.0][rarity] * (1.0 + ilvl * 0.16)))
	return it

static func talisman_power(it) -> float:
	if it == null or not (it is Dictionary) or it.is_empty():
		return 0.0
	return float(it.get("atk", 0)) * 3.0 + float(it.get("def", 0)) * 2.2 + float(it.get("hp", 0)) * 0.32 + float(it.get("crit", 0)) * 420.0 + [0.0, 2.0, 5.0, 9.0][int(it.get("rarity", 0))]

static func roll_talisman(ilvl: int, bonus: float = 0.0) -> Dictionary:
	var set_id: String = TAL_SET_ORDER[randi() % TAL_SET_ORDER.size()]
	var r := randf() + bonus
	var rarity := 0
	if r > 0.96: rarity = 3
	elif r > 0.82: rarity = 2
	elif r > 0.55: rarity = 1
	return make_talisman(set_id, rarity, ilvl)

static func gear_summary(it: Dictionary) -> String:
	var parts: Array = []
	if int(it.get("atk", 0)) > 0: parts.append("공격 +%d" % int(it["atk"]))
	if int(it.get("def", 0)) > 0: parts.append("방어 +%d" % int(it["def"]))
	if int(it.get("hp", 0)) > 0: parts.append("체력 +%d" % int(it["hp"]))
	if float(it.get("crit", 0.0)) > 0.0: parts.append("치명 +%d%%" % int(round(float(it["crit"]) * 100.0)))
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
	return {
		"ver": 1, "level": 1, "exp": 0, "gold": 150, "hp_pot": 5, "mp_pot": 3,
		"hp": -1.0, "mp": -1.0,
		"unlocked": STARTER_SKILLS.duplicate(), "deck": STARTER_DECK.duplicate(), "ult_gauge": 100.0,
		"equipped": {"weapon": null, "armor": null}, "gear_inv": [],
		"talismans": [], "tal_eq": [null, null, null, null, null],
		"outfit": "default", "mount": "none", "outfits_owned": ["default"], "mounts_owned": ["none"],
		"codex": codex, "codex_kills": ck, "chests": chests,
		"quest_idx": 0, "quest_prog": 0, "zone": "village", "pos": [-6.0, 2.4],
		"kills": 0, "boss_kills": 0, "evade_count": 0, "playtime": 0.0, "auto": false,
	}

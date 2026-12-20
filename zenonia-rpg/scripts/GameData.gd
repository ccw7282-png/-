class_name GameData
extends RefCounted
## 크로노 블레이드: 시공의 각성 — 데이터 정의 (원작 제노니아5 시스템/수치 충실 재현, 오리지널 명칭)
## 모든 수치의 출처: work/zenonia-rpg/research/zenonia5_data.md

const GAME_TITLE := "크로노 블레이드"
const GAME_SUBTITLE := "시공의 각성"
const VERSION := "0.1.0"
const SAVE_PATH := "user://zenonia_save.json"
const TILE := 64
const MAP_W := 26
const MAP_H := 15
const WORLD_W := MAP_W * TILE   # 1664
const WORLD_H := MAP_H * TILE   # 960
const MAX_LEVEL := 99
const HELL_LEVEL_OFFSET := 90
const BASE_INV_SIZE := 30
const MAX_INV_SIZE := 90
const INV_EXPAND_STEP := 10

# ---------------------------------------------------------------- 등급
const RARITIES := ["normal", "magic", "rare", "unique", "legend"]
const RARITY_NAME := {"normal": "노멀", "magic": "매직", "rare": "레어", "unique": "유니크", "legend": "레전드"}
const RARITY_COLOR := {
	"normal": Color(0.92, 0.92, 0.95), "magic": Color(0.42, 0.68, 1.0), "rare": Color(1.0, 0.85, 0.25),
	"unique": Color(0.78, 0.48, 1.0), "legend": Color(1.0, 0.56, 0.16),
}
const RARITY_SOCKETS := {"normal": 0, "magic": 1, "rare": 1, "unique": 2, "legend": 3}
const RARITY_MAX_REFINE := {"normal": 0, "magic": 5, "rare": 8, "unique": 12, "legend": 15}
## 제련 성공률(%) — 강화 단계 n→n+1. +1~+3 안전/고확률, +4~+7 점진 하락, +8 이상 고위험. 실패 시 파괴.
const REFINE_CHANCE := {
	"magic":  [100, 95, 90, 80, 70],
	"rare":   [100, 95, 90, 78, 66, 55, 44, 32],
	"unique": [100, 95, 90, 72, 58, 46, 34, 26, 18, 11, 6, 3],
	"legend": [100, 95, 90, 64, 50, 38, 26, 20, 14, 10, 7, 4, 3, 2, 1.5],
}
const REFINE_ATTACK_PCT := 0.06   ## 1강마다 기본 능력치 +6%
const REFINE_COST_BASE := {"normal": 0, "magic": 110, "rare": 240, "unique": 480, "legend": 900}
const EVOLVE_MAX := 15
const EVOLVE_MIN_PCT := 1.0
const EVOLVE_MAX_PCT := 4.0
const EVOLVE_COST_BASE := 400

const SLOTS := ["weapon", "helmet", "armor", "gloves", "boots", "accessory"]
const SLOT_NAME := {"weapon": "무기", "helmet": "투구", "armor": "갑옷", "gloves": "장갑", "boots": "신발", "accessory": "악세서리"}

# ---------------------------------------------------------------- 6대 세트 + 시공/헬 세트
const SETS := {
	"bravery":   {"name": "용기", "lv": 10,  "tier": "normal", "bonus": {"att": 50, "def_pct": 5}, "desc": "공격력 +50, 방어력 +5%"},
	"blessing":  {"name": "축복", "lv": 30,  "tier": "normal", "bonus": {"att": 100, "def_pct": 5, "hp": 250}, "desc": "공격력 +100, 방어력 +5%, 최대 HP +250"},
	"master":    {"name": "명장", "lv": 50,  "tier": "normal", "bonus": {"att": 150, "def_pct": 10, "hp": 250, "sp": 250, "hit_pct": 5}, "desc": "공격력 +150, 방어력 +10%, 최대 HP +250, 최대 SP +250, 정확도 +5%"},
	"fighter":   {"name": "투사", "lv": 70,  "tier": "normal", "bonus": {"att_pct": 10, "hp": 500, "eva_pct": 15}, "desc": "공격력 +10%, 최대 HP +500, 회피 +15%"},
	"glory":     {"name": "영광", "lv": 70,  "tier": "normal", "bonus": {"att": 200, "def_pct": 10, "hp": 500, "sp": 250, "hit_pct": 10}, "desc": "공격력 +200, 방어력 +10%, 최대 HP +500, 최대 SP +250, 정확도 +10%"},
	"radiance":  {"name": "광휘", "lv": 90,  "tier": "normal", "bonus": {"att": 250, "def_pct": 15, "hp": 500, "sp": 250, "hit_pct": 15}, "desc": "공격력 +250, 방어력 +15%, 최대 HP +500, 최대 SP +250, 정확도 +15%"},
	"dawn":      {"name": "여명", "lv": 15,  "tier": "tower",  "bonus": {"att_pct": 15, "crit": 10}, "desc": "공격력 +15%, 크리율 +10%"},
	"despair":   {"name": "절망", "lv": 45,  "tier": "tower",  "bonus": {"att_pct": 15, "hp": 500, "crit": 10}, "desc": "공격력 +15%, 최대 HP +500, 크리율 +10%"},
	"hope":      {"name": "희망", "lv": 75,  "tier": "tower",  "bonus": {"att_pct": 15, "hp": 750, "sp": 750, "eva_pct": 15}, "desc": "공격력 +15%, 최대 HP +750, 최대 SP +750, 회피율 +15%"},
	"mercenary": {"name": "용병", "lv": 20,  "tier": "hell",   "bonus": {"att_pct": 10, "eva_pct": 10}, "desc": "공격력 +10%, 회피 +10%"},
	"reaper":    {"name": "사신", "lv": 109, "tier": "hell",   "bonus": {"att": 500, "def_pct": 10, "hp": 1000, "sp": 750}, "desc": "공격력 +500, 방어력 +10%, 최대 HP +1000, 최대 SP +750"},
}
const SET_PIECE_SUFFIX := {"weapon": "무기", "helmet": "투구", "armor": "갑옷", "gloves": "장갑", "boots": "장화", "accessory": "목걸이"}
const WEAPON_NAME := {"red": "대검", "luka": "쌍권총", "arin": "기공구", "teo": "메이스"}
const EQUIP_ICON := {"weapon_red": "eq_weapon_red", "weapon_luka": "eq_weapon_luka", "weapon_arin": "eq_weapon_arin", "weapon_teo": "eq_weapon_teo",
	"helmet": "eq_helmet", "armor": "eq_armor", "gloves": "eq_gloves", "boots": "eq_boots", "accessory": "eq_accessory"}

# ---------------------------------------------------------------- 강화석 (원작 최고옵 수치)
const STONE_TYPES := {
	"str":        {"name": "근력의 강화석", "max": 40.0, "unit": "", "min_rarity": "magic", "stat": "str"},
	"dex":        {"name": "민첩의 강화석", "max": 40.0, "unit": "", "min_rarity": "magic", "stat": "dex"},
	"con":        {"name": "체력의 강화석", "max": 40.0, "unit": "", "min_rarity": "magic", "stat": "con"},
	"int":        {"name": "지력의 강화석", "max": 40.0, "unit": "", "min_rarity": "magic", "stat": "int"},
	"att":        {"name": "공격의 강화석", "max": 305.0, "unit": "", "min_rarity": "magic", "stat": "att"},
	"def":        {"name": "방어의 강화석", "max": 155.0, "unit": "", "min_rarity": "magic", "stat": "def"},
	"max_hp":     {"name": "생명의 강화석", "max": 555.0, "unit": "", "min_rarity": "magic", "stat": "hp"},
	"max_sp":     {"name": "마력의 강화석", "max": 325.0, "unit": "", "min_rarity": "magic", "stat": "sp"},
	"eva":        {"name": "회피의 강화석", "max": 18.0, "unit": "%", "min_rarity": "rare", "stat": "eva"},
	"hit":        {"name": "정확의 강화석", "max": 18.0, "unit": "%", "min_rarity": "rare", "stat": "hit"},
	"crit":       {"name": "치명의 강화석", "max": 18.0, "unit": "%", "min_rarity": "rare", "stat": "crit"},
	"critdmg":    {"name": "치명타격의 강화석", "max": 18.0, "unit": "%", "min_rarity": "rare", "stat": "critdmg"},
	"speed":      {"name": "가속의 강화석", "max": 16.0, "unit": "%", "min_rarity": "rare", "stat": "speed"},
	"gold_gain":  {"name": "황금의 강화석", "max": 61.0, "unit": "%", "min_rarity": "rare", "stat": "gold_gain"},
	"gold_drop":  {"name": "약탈의 강화석", "max": 3.6, "unit": "%", "min_rarity": "unique", "stat": "gold_drop"},
	"item_drop":  {"name": "행운의 강화석", "max": 3.6, "unit": "%", "min_rarity": "unique", "stat": "item_drop"},
	"all_stat":   {"name": "올스탯의 강화석", "max": 30.0, "unit": "", "min_rarity": "unique", "stat": "all_stat"},
	"hp_absorb":  {"name": "피흡의 강화석", "max": 18.0, "unit": "%", "min_rarity": "unique", "stat": "hp_absorb"},
	"sp_absorb":  {"name": "엠흡의 강화석", "max": 18.0, "unit": "%", "min_rarity": "unique", "stat": "sp_absorb"},
	"sp_reduce":  {"name": "절약의 강화석", "max": 25.0, "unit": "%", "min_rarity": "unique", "stat": "sp_reduce"},
	"cdr":        {"name": "신속의 강화석", "max": 25.0, "unit": "%", "min_rarity": "unique", "stat": "cdr"},
	"reflect":    {"name": "반사의 강화석", "max": 75.0, "unit": "%", "min_rarity": "unique", "stat": "reflect"},
}

# ---------------------------------------------------------------- 페어리 4속성
const FAIRY_ELEMENTS := {
	"fire":    {"name": "화염", "color": Color(1.0, 0.45, 0.15), "desc": "화염구 — 적중 시 화상(도트 피해)", "status": "burn", "status_len": 3.0, "chance": 0.35},
	"water":   {"name": "냉기", "color": Color(0.30, 0.65, 1.0), "desc": "냉기 파동 — 적중 시 빙결/둔화", "status": "slow", "status_len": 2.0, "chance": 0.35},
	"thunder": {"name": "뇌전", "color": Color(1.0, 0.85, 0.25), "desc": "번개 사슬 — 적중 시 감전(마비)", "status": "stun", "status_len": 0.9, "chance": 0.22},
	"holy":    {"name": "신성", "color": Color(1.0, 0.95, 0.65), "desc": "심판의 빛 — 적중 시 기절 · 아군 HP 소회복", "status": "stun", "status_len": 0.7, "chance": 0.18},
}
const FAIRY_MAX_LEVEL := 50
const FAIRY_BASE_ATT_PCT := 0.28     ## 주인공 공격력 계수 (레벨 비례)
const FAIRY_COOLDOWN := 1.9
## 룬 (원작: 룬 소켓 최대 3, 스킬석은 페어리 레벨 50에서 최고) — 각 속성 룬은 상시 패시브 + 3소켓 보조 스킬석
const RUNES := {
	"rune_fire":    {"name": "화염룬", "elem": "fire", "sockets": 3, "passive": {"att_pct": 4}, "desc": "공격력 +4% · 화상 확률 +10%"},
	"rune_water":   {"name": "냉기룬", "elem": "water", "sockets": 3, "passive": {"def_pct": 6}, "desc": "방어력 +6% · 둔화 지속 +1초"},
	"rune_thunder": {"name": "뇌전룬", "elem": "thunder", "sockets": 3, "passive": {"crit": 3}, "desc": "크리율 +3% · 감전 확률 +8%"},
	"rune_holy":    {"name": "신성룬", "elem": "holy", "sockets": 3, "passive": {"hp_pct": 5}, "desc": "최대 HP +5% · 신성 피해 +15%"},
}
const SKILL_STONES := {
	"stone_int":    {"name": "스킬석 · 지능", "lvl": 10, "stat": {"int": 20}, "desc": "지능 +20"},
	"stone_all":    {"name": "스킬석 · 올스탯", "lvl": 25, "stat": {"all_stat": 15}, "desc": "올스탯 +15"},
	"stone_cdr":    {"name": "스킬석 · 쿨타임감소", "lvl": 50, "stat": {"cdr": 8}, "desc": "스킬 쿨타임 -8%"},
	"stone_crit":   {"name": "스킬석 · 크리율", "lvl": 40, "stat": {"crit": 6}, "desc": "크리율 +6%"},
}

# ---------------------------------------------------------------- 칭호 (원작 능력치)
const TITLES := {
	"bourgeois":  {"name": "부르주아", "desc": "올스탯 +10%", "cond": "골드 100,000 보유", "bonus": {"all_pct": 10}},
	"dirt_hater": {"name": "진흙파괴자", "desc": "공격력 +20%", "cond": "보스 5종 격파", "bonus": {"att_pct": 20}},
	"kumgar":     {"name": "쿰가르 킬러", "desc": "근력 +20%", "cond": "쿰가르 격파", "bonus": {"str_pct": 20}},
	"fairy_mania":{"name": "페어리매니아", "desc": "지력 +20%", "cond": "페어리 Lv.30 달성", "bonus": {"int_pct": 20}},
	"dimensional":{"name": "이계초월자", "desc": "공격력 +25%", "cond": "Lv.70 달성", "bonus": {"att_pct": 25}},
	"legend_hero":{"name": "전설의 용사", "desc": "공격력 +15%, 방어력 +10%", "cond": "최종보스 제르바토스 격파", "bonus": {"att_pct": 15, "def_pct": 10}},
}

# ---------------------------------------------------------------- 아바타 (ZEN 상점 — 착용 시 외형 오라 + 스탯 %)
const AVATARS := {
	"av_red":    {"name": "붉은 학살자의 갑주", "desc": "공격력 +12%, 외형: 붉은 오라", "bonus": {"att_pct": 12}, "color": Color(1.0, 0.3, 0.2)},
	"av_blue":   {"name": "푸른 성기사의 예복", "desc": "방어력 +12%, 최대 HP +8%, 외형: 푸른 오라", "bonus": {"def_pct": 12, "hp_pct": 8}, "color": Color(0.3, 0.55, 1.0)},
	"av_violet": {"name": "기공술사의 몽환복", "desc": "지력 +15%, 스킬 쿨타임 -8%, 외형: 보랏빛 오라", "bonus": {"int_pct": 15, "cdr": 8}, "color": Color(0.7, 0.4, 1.0)},
	"av_gold":   {"name": "황금 용병단의 코트", "desc": "공격력 +8%, 골드 획득 +20%, 외형: 금빛 오라", "bonus": {"att_pct": 8, "gold_gain": 20}, "color": Color(1.0, 0.82, 0.3)},
}

# ---------------------------------------------------------------- ZEN 상점 품목 (원작 ZEN 상점 재현)
const ZEN_SHOP := {
	"stat_point":    {"name": "스탯 포인트 +1", "zen": 100, "desc": "자유 분배 스탯 포인트 1개", "icon": "icon_zen"},
	"skill_point":   {"name": "스킬 포인트 +1", "zen": 150, "desc": "스킬 포인트 1개", "icon": "icon_zen"},
	"stat_reset":    {"name": "스탯 초기화권", "zen": 300, "desc": "분배한 스탯 포인트 회수 (스탯 자체는 유지)", "icon": "icon_scroll"},
	"skill_reset":   {"name": "스킬 초기화권", "zen": 300, "desc": "투자한 스킬 포인트 전액 회수", "icon": "icon_scroll"},
	"recovery_scroll": {"name": "복구 스크롤", "zen": 120, "desc": "제련 실패로 장비가 파괴될 때 1개 소모하여 장비 복구", "icon": "icon_scroll"},
	"protect_ore":   {"name": "보호 마석", "zen": 200, "desc": "제련 시 사용 — 실패해도 장비 파괴 방지 (마석만 소모)", "icon": "icon_stone_blue"},
	"inv_expand":    {"name": "인벤토리 확장 (+10칸)", "zen": 250, "desc": "가방 최대 90칸까지 확장", "icon": "icon_box"},
	"premium_box":   {"name": "프리미엄 장비 상자", "zen": 300, "desc": "내 레벨대 레어~레전드 장비 1개 (미확인)", "icon": "icon_box"},
	"rune_fire":     {"name": "화염룬", "zen": 400, "desc": "화염 속성 룬 (소켓 3)", "icon": "icon_rune"},
	"rune_water":    {"name": "냉기룬", "zen": 400, "desc": "냉기 속성 룬 (소켓 3)", "icon": "icon_rune"},
	"rune_thunder":  {"name": "뇌전룬", "zen": 400, "desc": "뇌전 속성 룬 (소켓 3)", "icon": "icon_rune"},
	"rune_holy":     {"name": "신성룬", "zen": 400, "desc": "신성 속성 룬 (소켓 3)", "icon": "icon_rune"},
	"revive_scroll": {"name": "부활 주문서", "zen": 150, "desc": "사망 시 자동 소모되어 제자리에서 HP 50%로 부활", "icon": "icon_revive"},
	"exp_booster":   {"name": "경험치 부스터 (2배 · 10분)", "zen": 200, "desc": "10분간 획득 경험치 2배", "icon": "icon_scroll"},
	"drop_booster":  {"name": "드랍 부스터 (2배 · 10분)", "zen": 200, "desc": "10분간 아이템 드랍률 2배", "icon": "icon_scroll"},
	"stone_int":     {"name": "스킬석 · 지능", "zen": 120, "desc": "페어리 룬 소켓 — 지능 +20", "icon": "icon_rune"},
	"stone_all":     {"name": "스킬석 · 올스탯", "zen": 180, "desc": "페어리 룬 소켓 — 올스탯 +15", "icon": "icon_rune"},
	"stone_crit":    {"name": "스킬석 · 크리율", "zen": 200, "desc": "페어리 룬 소켓 — 크리율 +6%", "icon": "icon_rune"},
	"stone_cdr":     {"name": "스킬석 · 쿨타임감소", "zen": 280, "desc": "페어리 룬 소켓 — 스킬 쿨타임 -8%", "icon": "icon_rune"},
	"av_red":        {"name": "아바타 · 붉은 학살자의 갑주", "zen": 600, "desc": "공격력 +12% · 붉은 오라 (재설정 시 수치 유지)", "icon": "icon_zen"},
	"av_blue":       {"name": "아바타 · 푸른 성기사의 예복", "zen": 600, "desc": "방어력 +12%, 최대 HP +8% · 푸른 오라", "icon": "icon_zen"},
	"av_violet":     {"name": "아바타 · 기공술사의 몽환복", "zen": 600, "desc": "지력 +15%, 쿨타임 -8% · 보랏빛 오라", "icon": "icon_zen"},
	"av_gold":       {"name": "아바타 · 황금 용병단의 코트", "zen": 600, "desc": "공격력 +8%, 골드 +20% · 금빛 오라", "icon": "icon_zen"},
}

# ---------------------------------------------------------------- 골드 상점
const GOLD_SHOP := {
	"pot_hp_s": {"name": "HP 물약 (소)", "gold": 30, "desc": "HP 30% 회복", "icon": "icon_potion_hp"},
	"pot_hp_m": {"name": "HP 물약 (중)", "gold": 90, "desc": "HP 50% 회복", "icon": "icon_potion_hp"},
	"pot_sp_s": {"name": "SP 물약 (소)", "gold": 40, "desc": "SP 30% 회복", "icon": "icon_potion_sp"},
	"scroll_identify": {"name": "식별주문서", "gold": 180, "desc": "미확인 장비 1개 감정", "icon": "icon_scroll"},
	"scroll_recovery": {"name": "복구 스크롤", "gold": 1500, "desc": "제련 실패 시 장비 파괴 방지", "icon": "icon_scroll"},
	"revive_scroll": {"name": "부활 주문서", "gold": 1200, "desc": "사망 시 자동 부활", "icon": "icon_revive"},
}

# ---------------------------------------------------------------- 직업 4종 (원작 스탯 공식)
## per: 스탯 1P당 {att, def, hp, sp, hit, eva, crit, critdmg} — GG게임 578 + Fandom 교차
const CLASSES := {
	"red": {
		"name": "블레이드 버서커", "hero": "레드", "role": "대검 · 근접 광역", "main_stat": "STR", "weapon": "대검",
		"desc": "거대한 양손 대검과 붉은 검은 갑주. 짧은 무적기와 넓은 베기로 적진을 쓸어버린다.",
		"base": {"str": 13, "dex": 6, "con": 15, "int": 10}, "attack": "melee", "range": 118.0, "combo_speed": 0.26,
		"base_att": 98.0, "base_def": 44.0, "color": Color(1.0, 0.35, 0.28),
		"per": {
			"str": {"att": 7, "def": 1}, "dex": {"hit": 0.08, "eva": 0.24, "crit": 0.38}, "con": {"def": 2, "critdmg": 0.24, "hp": 28},
			"int": {"hit": 0.18, "sp": 24}, "hp_base": 28, "sp_base": 24, "critdmg_scale": 0.24,
		},
		"level_growth": {"str": 1}, "level_alt": {},   # 매 레벨 STR+1
	},
	"luka": {
		"name": "건슬링거 메카닉", "hero": "루카", "role": "쌍권총 · 원거리", "main_stat": "DEX", "weapon": "쌍권총",
		"desc": "고글과 스팀펑크 롱코트, 쌍권총과 런처. 높은 회피와 명중, 폭발적인 연사가 무기다.",
		"base": {"str": 8, "dex": 16, "con": 10, "int": 10}, "attack": "ranged", "range": 400.0, "combo_speed": 0.24,
		"base_att": 86.0, "base_def": 32.0, "color": Color(1.0, 0.68, 0.25),
		"per": {
			"str": {"att": 5, "def": 1, "critdmg": 0.2}, "dex": {"hit": 0.08, "eva": 0.26, "crit": 0.36}, "con": {"att": 1, "def": 2, "hp": 26},
			"int": {"att": 1, "hit": 0.18, "crit": 0.14, "sp": 26}, "hp_base": 26, "sp_base": 26, "critdmg_scale": 0.2,
		},
		"level_growth": {"str": 1}, "level_alt": {"con": 2},   # 매 레벨 STR+1, 짝수 레벨 CON+1
	},
	"arin": {
		"name": "기공술사", "hero": "아린", "role": "기공구 · 중거리 광역", "main_stat": "INT", "weapon": "기공구",
		"desc": "가벼운 무도복과 빛나는 기공 구체. 넓은 범위기와 무적기 타이밍, 대시 회피가 핵심인 마법형.",
		"base": {"str": 6, "dex": 10, "con": 10, "int": 18}, "attack": "ranged", "range": 340.0, "combo_speed": 0.28,
		"base_att": 78.0, "base_def": 26.0, "color": Color(0.35, 0.85, 1.0),
		"per": {
			"str": {"def": 2}, "dex": {"att": 1, "hit": 0.06, "eva": 0.24, "crit": 0.34}, "con": {"def": 2, "hp": 22},
			"int": {"att": 6, "hit": 0.14, "critdmg": 0.18, "sp": 20}, "hp_base": 22, "sp_base": 20, "critdmg_scale": 0.18,
		},
		"level_growth": {"int": 1}, "level_alt": {"con": 2},   # 매 레벨 INT+1, 짝수 레벨 CON+1
	},
	"teo": {
		"name": "성기사 팔라딘", "hero": "테오", "role": "메이스·방패 · 근접 탱커", "main_stat": "STR/CON", "weapon": "메이스",
		"desc": "은·금빛 중갑과 푸른 망토, 한손 메이스와 대형 방패. 힐과 무적기로 버티며 싸운다.",
		"base": {"str": 12, "dex": 6, "con": 18, "int": 8}, "attack": "melee", "range": 112.0, "combo_speed": 0.28,
		"base_att": 84.0, "base_def": 52.0, "color": Color(1.0, 0.86, 0.4),
		"per": {
			"str": {"def": 2}, "dex": {"att": 6, "hit": 0.06, "eva": 0.16, "crit": 0.18, "critdmg": 0.08}, "con": {"def": 2, "hp": 20},
			"int": {"hit": 0.14, "critdmg": 0.22, "sp": 28}, "hp_base": 20, "sp_base": 28, "critdmg_scale": 0.22,
		},
		"level_growth": {"dex": 1}, "level_alt": {"str": 2, "con": 2},   # 매 레벨 DEX+1, 짝수 레벨 STR+1 CON+1
	},
}
const CLASS_ORDER := ["red", "luka", "arin", "teo"]

# ---------------------------------------------------------------- 스킬 (액티브/버프 + 패시브, 해금 Lv 1/5/15/25/35/45)
## type: active / buff / heal / summon ; invinc=시전 무적; fx=World.skill_effect 키
## mult: 1레벨 계수(%), mult_max: 10레벨 계수(%), sp/cd: 1레벨 값, sp_max/cd_max
const SKILLS := {
	"red": [
		{"id": "red_slash", "name": "파워 슬래시", "type": "active", "unlock": 1, "sp": 30, "sp_max": 60, "cd": 3.0, "mult": 350.0, "mult_max": 530.0, "hits": 1, "radius": 150.0, "arc": 150.0, "invinc": false, "fx": "cone", "status": "bleed", "chance": 0.30, "status_len": 6.0, "desc": "전방을 강하게 내려참는다. 출혈 30% (6초).", "icon": "skill_slash"},
		{"id": "red_charge", "name": "숄더 차지", "type": "active", "unlock": 1, "sp": 40, "sp_max": 80, "cd": 5.0, "mult": 115.0, "mult_max": 160.0, "hits": 3, "radius": 100.0, "arc": 120.0, "invinc": true, "fx": "charge", "status": "stun", "chance": 0.10, "status_len": 2.0, "desc": "전방으로 돌진해 3연타·스턴. 시전 중 무적.", "icon": "skill_charge"},
		{"id": "red_crash", "name": "가드 크래시", "type": "active", "unlock": 5, "sp": 60, "sp_max": 110, "cd": 6.0, "mult": 190.0, "mult_max": 390.0, "hits": 3, "radius": 170.0, "arc": 160.0, "invinc": false, "fx": "cone_multi", "status": "stun", "chance": 0.20, "status_len": 4.0, "desc": "넓은 전방을 3연 강타. 스턴 20%.", "icon": "skill_crash"},
		{"id": "red_spin", "name": "광폭 회전", "type": "active", "unlock": 15, "sp": 80, "sp_max": 150, "cd": 8.0, "mult": 300.0, "mult_max": 480.0, "hits": 2, "radius": 165.0, "arc": 360.0, "invinc": true, "fx": "spin", "desc": "360° 회전 2연 베기. 시전 중 무적.", "icon": "skill_spin"},
		{"id": "red_blood", "name": "피의 원", "type": "active", "unlock": 25, "sp": 110, "sp_max": 190, "cd": 12.0, "mult": 65.0, "mult_max": 104.0, "hits": 8, "radius": 150.0, "arc": 360.0, "invinc": false, "fx": "blood_circle", "status": "bleed", "chance": 0.35, "status_len": 6.0, "desc": "전방에 핏빛 장판을 4초간 펼쳐 8회 피해. 출혈.", "icon": "skill_blood"},
	],
	"luka": [
		{"id": "luka_double", "name": "더블 샷", "type": "active", "unlock": 1, "sp": 25, "sp_max": 55, "cd": 2.5, "mult": 120.0, "mult_max": 240.0, "hits": 2, "radius": 460.0, "arc": 20.0, "invinc": false, "fx": "shots", "knock": 30.0, "desc": "전방으로 2연속 속사. 넉백.", "icon": "skill_double"},
		{"id": "luka_knuckle", "name": "너클 샷", "type": "active", "unlock": 1, "sp": 35, "sp_max": 70, "cd": 4.0, "mult": 90.0, "mult_max": 180.0, "hits": 2, "radius": 440.0, "arc": 20.0, "invinc": false, "fx": "shots_big", "knock": 90.0, "status": "stun", "chance": 0.15, "status_len": 1.5, "desc": "강력한 2연 탄환으로 적을 크게 밀쳐낸다.", "icon": "skill_knuckle"},
		{"id": "luka_grenade", "name": "수류탄", "type": "active", "unlock": 5, "sp": 55, "sp_max": 100, "cd": 6.0, "mult": 220.0, "mult_max": 400.0, "hits": 1, "radius": 150.0, "arc": 360.0, "invinc": false, "fx": "grenade", "desc": "전방에 수류탄을 투척해 범위 폭발.", "icon": "skill_grenade"},
		{"id": "luka_flash", "name": "플래시", "type": "active", "unlock": 15, "sp": 70, "sp_max": 130, "cd": 7.0, "mult": 150.0, "mult_max": 330.0, "hits": 1, "radius": 110.0, "arc": 120.0, "invinc": true, "fx": "charge", "desc": "빛처럼 돌진해 베고 지나간다. 시전 중 무적.", "icon": "skill_flash"},
		{"id": "luka_laser", "name": "레이저 캐논", "type": "active", "unlock": 25, "sp": 100, "sp_max": 180, "cd": 10.0, "mult": 350.0, "mult_max": 620.0, "hits": 1, "radius": 620.0, "arc": 26.0, "invinc": false, "fx": "beam", "desc": "직선상의 모든 적을 관통하는 레이저.", "icon": "skill_laser"},
	],
	"arin": [
		{"id": "arin_psyball", "name": "사이킥 볼", "type": "active", "unlock": 1, "sp": 30, "sp_max": 60, "cd": 3.0, "mult": 150.0, "mult_max": 240.0, "hits": 3, "radius": 420.0, "arc": 24.0, "invinc": true, "fx": "orbs", "status": "stun", "chance": 0.30, "status_len": 1.2, "desc": "전방으로 기구슬 3발. 마비 30%. 시전 중 무적.", "icon": "skill_psyball"},
		{"id": "arin_teleport", "name": "텔레포트", "type": "active", "unlock": 1, "sp": 30, "sp_max": 70, "cd": 5.0, "mult": 200.0, "mult_max": 227.0, "hits": 1, "radius": 150.0, "arc": 360.0, "invinc": true, "fx": "blink", "status": "bleed", "chance": 0.30, "status_len": 6.0, "desc": "전방으로 순간이동하며 주변을 베어낸다. 무적·출혈.", "icon": "skill_teleport"},
		{"id": "arin_tornado", "name": "토네이도", "type": "active", "unlock": 5, "sp": 55, "sp_max": 100, "cd": 6.0, "mult": 250.0, "mult_max": 385.0, "hits": 1, "radius": 170.0, "arc": 360.0, "invinc": false, "fx": "aoe_forward", "status": "slow", "chance": 0.25, "status_len": 6.0, "desc": "전방에 회오리를 일으켜 범위 피해·둔화.", "icon": "skill_tornado"},
		{"id": "arin_chain", "name": "체인 라이트닝", "type": "active", "unlock": 15, "sp": 75, "sp_max": 140, "cd": 7.0, "mult": 280.0, "mult_max": 460.0, "hits": 1, "radius": 520.0, "arc": 360.0, "invinc": false, "fx": "chain", "status": "stun", "chance": 0.30, "status_len": 1.5, "desc": "적 4명에게 연쇄 번개. 감전 30%.", "icon": "skill_chain"},
		{"id": "arin_mental", "name": "멘탈 브레이크", "type": "active", "unlock": 25, "sp": 110, "sp_max": 190, "cd": 11.0, "mult": 550.0, "mult_max": 1000.0, "hits": 1, "radius": 600.0, "arc": 360.0, "invinc": true, "fx": "nova", "status": "slow", "chance": 0.50, "status_len": 6.0, "desc": "화면 전체에 정신 충격. 둔화 50%. 시전 중 무적.", "icon": "skill_mental"},
	],
	"teo": [
		{"id": "teo_rush", "name": "방패 돌진", "type": "active", "unlock": 1, "sp": 30, "sp_max": 60, "cd": 4.0, "mult": 100.0, "mult_max": 145.0, "hits": 1, "radius": 110.0, "arc": 120.0, "invinc": true, "fx": "charge", "status": "stun", "chance": 0.10, "status_len": 2.0, "desc": "방패로 돌진해 스턴. 시전 중 무적.", "icon": "skill_shield_rush"},
		{"id": "teo_cure", "name": "큐어 라이트", "type": "heal", "unlock": 1, "sp": 40, "sp_max": 90, "cd": 9.0, "mult": 20.0, "mult_max": 38.0, "hits": 1, "radius": 0.0, "arc": 0.0, "invinc": true, "fx": "heal", "desc": "최대 HP의 20~38% 회복. 시전 중 무적.", "icon": "skill_cure"},
		{"id": "teo_cross", "name": "홀리 크로스", "type": "active", "unlock": 5, "sp": 60, "sp_max": 110, "cd": 5.0, "mult": 500.0, "mult_max": 700.0, "hits": 1, "radius": 560.0, "arc": 22.0, "invinc": false, "fx": "beam", "desc": "멀리 날아가는 관통 십자가 투사체.", "icon": "skill_cross"},
		{"id": "teo_judgment", "name": "심판의 망치", "type": "active", "unlock": 25, "sp": 100, "sp_max": 180, "cd": 9.0, "mult": 600.0, "mult_max": 1015.0, "hits": 2, "radius": 180.0, "arc": 360.0, "invinc": true, "fx": "aoe_forward", "status": "stun", "chance": 0.50, "status_len": 3.0, "desc": "심판의 망치로 2연 강타. 스턴 50%. 시전 중 무적.", "icon": "skill_judgment"},
		{"id": "teo_archangel", "name": "대천사의 가호", "type": "summon", "unlock": 45, "sp": 120, "sp_max": 200, "cd": 30.0, "mult": 60.0, "mult_max": 100.0, "hits": 1, "radius": 420.0, "arc": 360.0, "invinc": false, "fx": "archangel", "desc": "15초간 대천사를 소환해 함께 싸운다.", "icon": "skill_archangel"},
	],
	"passive": [
		{"id": "p_potion", "name": "물약효과 증가", "type": "passive", "unlock": 1, "sp": 1, "max_lv": 10, "desc": "HP/SP 물약 효과 +10% (레벨당 +5%)", "icon": "passive_potion"},
		{"id": "p_gold", "name": "골드 플러스", "type": "passive", "unlock": 1, "sp": 1, "max_lv": 10, "desc": "골드 획득 +5% (레벨당 +5%)", "icon": "passive_gold"},
		{"id": "p_att", "name": "공격력 증가", "type": "passive", "unlock": 5, "sp": 1, "max_lv": 10, "desc": "공격력 +4% (레벨당 +2%)", "icon": "passive_att"},
		{"id": "p_def", "name": "방어력 증가", "type": "passive", "unlock": 5, "sp": 1, "max_lv": 10, "desc": "방어력 +4% (레벨당 +2%)", "icon": "passive_def"},
		{"id": "p_hp", "name": "체력 증가", "type": "passive", "unlock": 25, "sp": 1, "max_lv": 10, "desc": "최대 HP +3% (레벨당 +3%)", "icon": "passive_hp"},
		{"id": "p_stat", "name": "주스탯 증가", "type": "passive", "unlock": 25, "sp": 1, "max_lv": 10, "desc": "주스탯 +3 (레벨당 +3)", "icon": "passive_stat"},
	],
}

static func skill_list(cls: String) -> Array:
	return SKILLS.get(cls, [])

static func find_skill(id: String) -> Dictionary:
	for cls in ["red", "luka", "arin", "teo"]:
		for s in SKILLS[cls]:
			if s["id"] == id:
				return s
	for s in SKILLS["passive"]:
		if s["id"] == id:
			return s
	return {}

static func skill_sp(s: Dictionary, lv: int) -> int:
	var a: float = float(s.get("sp", 20)); var b: float = float(s.get("sp_max", a))
	return int(round(lerp(a, b, clampf((lv - 1) / 9.0, 0.0, 1.0))))

static func skill_cd(s: Dictionary, lv: int, cdr_pct: float = 0.0) -> float:
	var base: float = float(s.get("cd", 3.0))
	var lv_scale: float = 1.0 - 0.02 * (lv - 1)
	return maxf(0.6, base * lv_scale * (1.0 - cdr_pct / 100.0))

static func skill_mult(s: Dictionary, lv: int) -> float:
	var a: float = float(s.get("mult", 100.0)); var b: float = float(s.get("mult_max", a))
	return lerp(a, b, clampf((lv - 1) / 9.0, 0.0, 1.0)) / 100.0

# ---------------------------------------------------------------- 몬스터 50종 (스탯 배율 · 이동/공격)
const MONSTERS := {
	"zombie_miner": {"name": "썩은 광부 좀비", "hp": 1.0, "att": 1.0, "spd": 78, "range": 52, "ranged": false},
	"zombie_farmer": {"name": "농부 좀비", "hp": 0.9, "att": 0.95, "spd": 84, "range": 52, "ranged": false},
	"demon_scout": {"name": "악마 정찰병", "hp": 0.95, "att": 1.15, "spd": 112, "range": 52, "ranged": false},
	"prisoner": {"name": "죄수 좀비", "hp": 1.1, "att": 1.0, "spd": 82, "range": 52, "ranged": false},
	"franken": {"name": "프랑켄", "hp": 1.5, "att": 1.15, "spd": 70, "range": 58, "ranged": false},
	"demon_spider": {"name": "독 거미", "hp": 1.0, "att": 1.0, "spd": 118, "range": 60, "ranged": false},
	"poison_slime": {"name": "독 슬라임", "hp": 1.15, "att": 0.9, "spd": 70, "range": 54, "ranged": false},
	"goatman": {"name": "염소 인간", "hp": 1.2, "att": 1.1, "spd": 96, "range": 56, "ranged": false},
	"poison_larva": {"name": "독 유충", "hp": 0.9, "att": 1.0, "spd": 88, "range": 320, "ranged": true},
	"hell_fly": {"name": "지옥 파리", "hp": 0.85, "att": 1.05, "spd": 128, "range": 300, "ranged": true},
	"hellhound": {"name": "지옥 사냥개", "hp": 1.1, "att": 1.15, "spd": 122, "range": 58, "ranged": false},
	"venom_frog": {"name": "독 개구리", "hp": 1.0, "att": 1.0, "spd": 84, "range": 300, "ranged": true},
	"bonehead": {"name": "뼈 머리", "hp": 1.15, "att": 1.1, "spd": 90, "range": 54, "ranged": false},
	"stone_gargoyle": {"name": "돌 가고일", "hp": 1.3, "att": 1.15, "spd": 110, "range": 58, "ranged": false},
	"stone_dragon": {"name": "스톤 드래곤", "hp": 1.7, "att": 1.25, "spd": 86, "range": 70, "ranged": false},
	"stone_golem": {"name": "돌 골렘", "hp": 2.0, "att": 1.3, "spd": 64, "range": 66, "ranged": false},
	"dead_miner": {"name": "죽은 광부", "hp": 1.2, "att": 1.1, "spd": 88, "range": 54, "ranged": false},
	"evil_prisoner": {"name": "사악한 죄수", "hp": 1.3, "att": 1.2, "spd": 96, "range": 56, "ranged": false},
	"hallow_orb": {"name": "성물 항아리", "hp": 1.0, "att": 1.15, "spd": 80, "range": 320, "ranged": true},
	"lizard_soldier": {"name": "도마뱀 병사", "hp": 1.3, "att": 1.2, "spd": 102, "range": 64, "ranged": false},
	"hell_prisoner": {"name": "지옥 죄수", "hp": 1.35, "att": 1.25, "spd": 112, "range": 56, "ranged": false},
	"wood_mimic": {"name": "나무 미믹", "hp": 1.5, "att": 1.3, "spd": 76, "range": 74, "ranged": false},
	"demon_farmer": {"name": "악마 농부", "hp": 1.35, "att": 1.25, "spd": 98, "range": 60, "ranged": false},
	"ogre_franken": {"name": "오거 프랑켄", "hp": 1.8, "att": 1.35, "spd": 78, "range": 66, "ranged": false},
	"hell_spider": {"name": "지옥 거미", "hp": 1.1, "att": 1.2, "spd": 124, "range": 62, "ranged": false},
	"demon_boom": {"name": "악마의 폭탄", "hp": 0.9, "att": 1.5, "spd": 108, "range": 80, "ranged": false},
	"imp": {"name": "임프", "hp": 1.0, "att": 1.2, "spd": 120, "range": 300, "ranged": true},
	"big_eye": {"name": "큰 눈알", "hp": 1.1, "att": 1.3, "spd": 96, "range": 340, "ranged": true},
	"baphomet": {"name": "바포멧", "hp": 1.6, "att": 1.4, "spd": 100, "range": 70, "ranged": false},
	"flying_sword": {"name": "플라잉 소드", "hp": 1.25, "att": 1.35, "spd": 130, "range": 70, "ranged": false},
	"demon_ranger": {"name": "악마 레인저", "hp": 1.2, "att": 1.35, "spd": 104, "range": 360, "ranged": true},
	"metal_gargoyle": {"name": "금속 가고일", "hp": 1.6, "att": 1.35, "spd": 106, "range": 64, "ranged": false},
	"berserk_croaker": {"name": "폭주 악어", "hp": 1.5, "att": 1.35, "spd": 116, "range": 64, "ranged": false},
	"earth_dragon": {"name": "어스 드래곤", "hp": 2.0, "att": 1.45, "spd": 88, "range": 74, "ranged": false},
	"dark_imp": {"name": "어둠 임프", "hp": 1.2, "att": 1.35, "spd": 122, "range": 320, "ranged": true},
	"jewel_mimic": {"name": "주얼 미믹", "hp": 1.8, "att": 1.4, "spd": 82, "range": 76, "ranged": false},
	"naga_general": {"name": "나가 장군", "hp": 1.8, "att": 1.45, "spd": 104, "range": 74, "ranged": false},
	"demon_sword": {"name": "악마 검", "hp": 1.35, "att": 1.45, "spd": 134, "range": 72, "ranged": false},
	"dark_ent": {"name": "어둠 덩굴", "hp": 1.9, "att": 1.4, "spd": 72, "range": 70, "ranged": false},
	"devil_assassin": {"name": "악마 암살자", "hp": 1.15, "att": 1.55, "spd": 140, "range": 60, "ranged": false},
	"cyborg_zombie": {"name": "사이보그 좀비", "hp": 1.45, "att": 1.45, "spd": 100, "range": 64, "ranged": false},
	"hell_claymore": {"name": "지옥 클레이모어", "hp": 1.4, "att": 1.55, "spd": 128, "range": 76, "ranged": false},
	"evil_soldier": {"name": "사악한 병사", "hp": 1.5, "att": 1.5, "spd": 108, "range": 64, "ranged": false},
	"demon_fly": {"name": "악마 파리", "hp": 1.1, "att": 1.45, "spd": 134, "range": 320, "ranged": true},
	"cerberus": {"name": "켈베로스", "hp": 2.0, "att": 1.6, "spd": 124, "range": 66, "ranged": false},
	"beholder": {"name": "비홀더", "hp": 1.6, "att": 1.7, "spd": 96, "range": 360, "ranged": true},
	"ghost_head": {"name": "유령 머리", "hp": 1.3, "att": 1.6, "spd": 118, "range": 330, "ranged": true},
	"hellfire": {"name": "지옥의 불꽃", "hp": 1.4, "att": 1.75, "spd": 104, "range": 300, "ranged": true},
	"hellhound_hell": {"name": "헬하운드", "hp": 1.8, "att": 1.85, "spd": 130, "range": 66, "ranged": false},
	"wraith": {"name": "망령", "hp": 1.6, "att": 1.8, "spd": 104, "range": 340, "ranged": true},
}

# ---------------------------------------------------------------- 보스 (원작 레벨/패턴)
const BOSSES := {
	"megaroks": {"name": "메가록스", "epithet": "광산의 폭군", "lv": 5, "hp": 1400, "att": 22, "speed": 92, "patterns": ["boss_slam", "boss_rocks", "boss_charge"], "set": "bravery", "set_chance": 0.6, "exp": 260.0, "gold": 180, "zen": 5, "size": 1.0, "color": Color(1.0, 0.5, 0.2)},
	"lampire": {"name": "람피르", "epithet": "가시숲의 포식자", "lv": 24, "hp": 6500, "att": 70, "speed": 110, "patterns": ["boss_thorns", "boss_spit", "boss_slam"], "set": "blessing", "set_chance": 0.6, "exp": 900.0, "gold": 420, "zen": 8, "size": 1.0, "color": Color(0.6, 1.0, 0.4)},
	"roadagon": {"name": "로드아곤", "epithet": "황혼의 기사", "lv": 39, "hp": 13000, "att": 120, "speed": 100, "patterns": ["boss_cross", "boss_slam", "boss_orbs"], "set": "fighter", "set_chance": 0.55, "exp": 1700.0, "gold": 700, "zen": 12, "size": 1.0, "color": Color(0.7, 0.5, 1.0)},
	"radgal": {"name": "라드갈", "epithet": "용암의 화신", "lv": 48, "hp": 18000, "att": 160, "speed": 104, "patterns": ["boss_nova", "boss_pillars", "boss_fan5"], "set": "master", "set_chance": 0.6, "exp": 2400.0, "gold": 900, "zen": 15, "size": 1.0, "color": Color(1.0, 0.55, 0.15)},
	"kenkai": {"name": "켄 & 카이", "epithet": "비공정의 쌍둥이 악마", "lv": 58, "hp": 14000, "att": 190, "speed": 116, "patterns": ["boss_spikes", "boss_cone", "boss_roar"], "set": "glory", "set_chance": 0.4, "exp": 3200.0, "gold": 1200, "zen": 18, "size": 1.0, "color": Color(1.0, 0.4, 0.35), "second_pool": 0.0},
	"bardan": {"name": "바르단", "epithet": "대마법진의 주인", "lv": 70, "hp": 34000, "att": 260, "speed": 98, "patterns": ["boss_curse", "boss_orbs", "boss_heal"], "set": "glory", "set_chance": 0.6, "exp": 4800.0, "gold": 1800, "zen": 22, "size": 1.0, "color": Color(0.65, 0.35, 1.0)},
	"tartalos": {"name": "타르탈로스", "epithet": "타천의 지배자", "lv": 71, "hp": 40000, "att": 300, "speed": 108, "patterns": ["boss_tri_orbs", "boss_air_pools", "boss_tornado", "boss_sweep", "boss_shrink"], "set": "", "set_chance": 0.0, "exp": 5600.0, "gold": 2200, "zen": 30, "size": 1.0, "color": Color(0.55, 0.5, 1.0)},
	"basmoth": {"name": "바스모스", "epithet": "황무지의 악마 군주", "lv": 78, "hp": 52000, "att": 380, "speed": 112, "patterns": ["boss_slam", "boss_cone", "boss_charge", "boss_nova"], "set": "radiance", "set_chance": 0.35, "exp": 7400.0, "gold": 3000, "zen": 35, "size": 1.0, "color": Color(0.9, 0.35, 0.75)},
	"bahager": {"name": "바하제르", "epithet": "봉인의 문지기", "lv": 84, "hp": 58000, "att": 420, "speed": 104, "patterns": ["boss_spikes", "boss_cross", "boss_nova", "boss_rocks"], "set": "radiance", "set_chance": 0.6, "exp": 8600.0, "gold": 3600, "zen": 40, "size": 1.0, "color": Color(1.0, 0.8, 0.35)},
	"kumgar": {"name": "쿰가르", "epithet": "봉인의 대지 수호자", "lv": 88, "hp": 70000, "att": 520, "speed": 120, "patterns": ["boss_charge", "boss_slam", "boss_fan5"], "set": "", "set_chance": 0.0, "exp": 9600.0, "gold": 4200, "zen": 45, "size": 1.0, "color": Color(0.8, 0.3, 0.6)},
	"jerbatos": {"name": "제르바토스", "epithet": "부패한 대신관 · 최종보스", "lv": 92, "hp": 120000, "att": 650, "speed": 110, "patterns": ["boss_spikes", "boss_cone", "boss_superbuff", "boss_blackflash", "boss_phantom"], "set": "", "set_chance": 0.0, "exp": 16000.0, "gold": 8000, "zen": 100, "size": 1.0, "color": Color(1.0, 0.3, 0.4), "final": true},
	"morge": {"name": "학살자 모르그", "epithet": "버림받은 묘지의 도살자", "lv": 109, "hp": 150000, "att": 900, "speed": 118, "patterns": ["boss_spikes", "boss_cone", "boss_charge"], "set": "reaper", "set_chance": 0.7, "exp": 30000.0, "gold": 14000, "zen": 80, "size": 1.0, "color": Color(1.0, 0.25, 0.25)},
	"tower_guardian": {"name": "시공의 수호자", "epithet": "무한층의 파수꾼", "lv": 20, "hp": 9000, "att": 130, "speed": 104, "patterns": ["boss_slam", "boss_nova", "boss_charge"], "set": "", "set_chance": 0.0, "exp": 1800.0, "gold": 600, "zen": 20, "size": 1.0, "color": Color(0.5, 0.7, 1.0)},
}

# ---------------------------------------------------------------- 맵 그래프 (원작 동선/연결)
## exits: "N"/"S"/"E"/"W" → {"to": map_id, "req": optional condition}
const MAPS := {
	"village": {"name": "아르카 마을", "region": "village", "theme": "village", "lv": [1, 5], "monsters": [], "count": 0,
		"exits": {"N": {"to": "mine_entrance"}, "E": {"to": "forest_entrance"}, "W": {"to": "graveyard_lobby", "req": "hell"}}, "bgm": "bgm_village",
		"npcs": ["smith", "shop", "elder", "save", "tower", "hellguide"], "desc": "시공의 틈이 열린 변경의 시작 마을. 대장장이와 잡화상이 있다."},
	"tower": {"name": "시공의 틈", "region": "tower", "theme": "tower", "lv": [1, 99], "monsters": ["imp", "hell_fly", "big_eye", "wraith"], "count": 9,
		"exits": {"S": {"to": "village"}}, "bgm": "bgm_tower", "tower": true, "desc": "무한히 이어지는 시공의 틈. 3·5·13·15·23·25·31층 이상에서 세트가 드랍된다."},
	# --- 루미르 광산
	"mine_entrance": {"name": "루미르 광산 입구", "region": "mine", "theme": "mine", "lv": [1, 3], "monsters": ["zombie_miner", "zombie_farmer"], "count": 8,
		"exits": {"S": {"to": "village"}, "W": {"to": "mine_w"}, "N": {"to": "mine_c"}, "E": {"to": "mine_e1"}}, "bgm": "bgm_field"},
	"mine_w": {"name": "광산 서부지구", "region": "mine", "theme": "mine", "lv": [3, 5], "monsters": ["zombie_farmer", "demon_scout"], "count": 9,
		"exits": {"E": {"to": "mine_entrance"}, "N": {"to": "mine_n"}}, "bgm": "bgm_field"},
	"mine_c": {"name": "광산 중앙지구", "region": "mine", "theme": "mine", "lv": [3, 6], "monsters": ["zombie_miner", "zombie_farmer"], "count": 10,
		"exits": {"S": {"to": "mine_entrance"}, "W": {"to": "mine_n"}}, "bgm": "bgm_field"},
	"mine_n": {"name": "광산 북부지구", "region": "mine", "theme": "mine", "lv": [5, 8], "monsters": ["demon_scout", "zombie_miner"], "count": 7,
		"exits": {"S": {"to": "mine_w"}, "E": {"to": "mine_c"}}, "boss": "megaroks", "bgm": "bgm_field"},
	"mine_e1": {"name": "광산 동부지구 1", "region": "mine", "theme": "mine", "lv": [4, 6], "monsters": ["prisoner", "franken"], "count": 9,
		"exits": {"W": {"to": "mine_entrance"}, "N": {"to": "mine_e2"}}, "bgm": "bgm_field"},
	"mine_e2": {"name": "광산 동부지구 2", "region": "mine", "theme": "mine", "lv": [5, 8], "monsters": ["prisoner", "franken"], "count": 9,
		"exits": {"S": {"to": "mine_e1"}, "N": {"to": "forest_entrance"}}, "bgm": "bgm_field"},
	# --- 실바 숲
	"forest_entrance": {"name": "실바 숲 입구", "region": "forest", "theme": "forest", "lv": [8, 11], "monsters": ["demon_spider", "poison_slime"], "count": 9,
		"exits": {"W": {"to": "village"}, "S": {"to": "mine_e2"}, "E": {"to": "forest_entrance2"}, "N": {"to": "forest_single"}}, "bgm": "bgm_field"},
	"forest_entrance2": {"name": "실바 숲 입구 2", "region": "forest", "theme": "forest", "lv": [10, 13], "monsters": ["poison_slime", "goatman"], "count": 10,
		"exits": {"W": {"to": "forest_entrance"}, "N": {"to": "forest_deep"}}, "bgm": "bgm_field"},
	"forest_single": {"name": "실바 숲 외길", "region": "forest", "theme": "forest", "lv": [12, 15], "monsters": ["goatman", "poison_larva"], "count": 10,
		"exits": {"S": {"to": "forest_entrance"}, "E": {"to": "forest_deep"}, "N": {"to": "forest_vacant"}}, "bgm": "bgm_field"},
	"forest_deep": {"name": "실바 숲 깊은 곳", "region": "forest", "theme": "forest", "lv": [15, 19], "monsters": ["poison_larva", "hell_fly"], "count": 10,
		"exits": {"S": {"to": "forest_entrance2"}, "W": {"to": "forest_single"}, "E": {"to": "forest_vacant"}}, "bgm": "bgm_field"},
	"forest_vacant": {"name": "실바 숲 공터", "region": "forest", "theme": "forest", "lv": [20, 26], "monsters": ["hell_fly", "goatman"], "count": 8,
		"exits": {"S": {"to": "forest_single"}, "W": {"to": "forest_deep"}, "E": {"to": "canyon_entrance"}}, "boss": "lampire", "bgm": "bgm_field"},
	"forest_entrance3": {"name": "실바 숲 입구 3", "region": "forest", "theme": "forest", "lv": [26, 29], "monsters": ["goatman", "poison_slime"], "count": 9,
		"exits": {"S": {"to": "canyon_entrance"}, "N": {"to": "deva_square"}}, "bgm": "bgm_field"},
	# --- 검바위 협곡
	"canyon_entrance": {"name": "검바위 협곡 입구", "region": "canyon", "theme": "canyon", "lv": [26, 29], "monsters": ["hellhound", "venom_frog"], "count": 10,
		"exits": {"W": {"to": "forest_vacant"}, "N": {"to": "forest_entrance3"}, "E": {"to": "canyon_w"}, "S": {"to": "canyon_nent"}}, "bgm": "bgm_field"},
	"canyon_nent": {"name": "협곡 북쪽 입구", "region": "canyon", "theme": "canyon", "lv": [30, 33], "monsters": ["bonehead", "poison_larva"], "count": 10,
		"exits": {"N": {"to": "canyon_entrance"}, "E": {"to": "canyon_north"}, "W": {"to": "canyon_nw"}}, "bgm": "bgm_field"},
	"canyon_w": {"name": "협곡 서쪽 외곽", "region": "canyon", "theme": "canyon", "lv": [28, 31], "monsters": ["venom_frog", "stone_gargoyle"], "count": 10,
		"exits": {"W": {"to": "canyon_entrance"}, "N": {"to": "canyon_secret"}}, "bgm": "bgm_field"},
	"canyon_secret": {"name": "협곡 비밀길", "region": "canyon", "theme": "canyon", "lv": [30, 33], "monsters": ["stone_gargoyle", "venom_frog"], "count": 10,
		"exits": {"S": {"to": "canyon_w"}, "E": {"to": "canyon_border"}}, "bgm": "bgm_field"},
	"canyon_border": {"name": "협곡 국경지대", "region": "canyon", "theme": "canyon", "lv": [32, 35], "monsters": ["hellhound", "stone_gargoyle"], "count": 11,
		"exits": {"W": {"to": "canyon_secret"}, "N": {"to": "canyon_nw"}, "E": {"to": "canyon_ne"}}, "bgm": "bgm_field"},
	"canyon_nw": {"name": "협곡 북서부", "region": "canyon", "theme": "canyon", "lv": [34, 37], "monsters": ["stone_gargoyle", "stone_dragon"], "count": 9,
		"exits": {"S": {"to": "canyon_border"}, "E": {"to": "canyon_nent"}}, "bgm": "bgm_field"},
	"canyon_north": {"name": "협곡 북부 고원", "region": "canyon", "theme": "canyon", "lv": [33, 36], "monsters": ["stone_golem", "dead_miner"], "count": 9,
		"exits": {"W": {"to": "canyon_nent"}, "S": {"to": "canyon_ne"}}, "bgm": "bgm_field"},
	"canyon_ne": {"name": "협곡 북동부", "region": "canyon", "theme": "canyon", "lv": [35, 38], "monsters": ["stone_dragon", "poison_larva"], "count": 9,
		"exits": {"W": {"to": "canyon_border"}, "N": {"to": "canyon_north"}, "E": {"to": "volcano_outskirts"}}, "bgm": "bgm_field"},
	# --- 데바 성
	"deva_square": {"name": "데바 성 광장", "region": "deva", "theme": "castle", "lv": [35, 38], "monsters": ["evil_prisoner", "hallow_orb"], "count": 6,
		"exits": {"S": {"to": "forest_entrance3"}, "N": {"to": "deva_downtown"}, "E": {"to": "deva_sc"}, "W": {"to": "deva_backstreet"}}, "bgm": "bgm_village", "npcs": ["smith2", "shop2"]},
	"deva_downtown": {"name": "번화가 구역", "region": "deva", "theme": "castle", "lv": [36, 39], "monsters": ["lizard_soldier", "hell_prisoner"], "count": 9,
		"exits": {"S": {"to": "deva_square"}, "N": {"to": "deva_b"}}, "bgm": "bgm_field"},
	"deva_sc": {"name": "상업지구", "region": "deva", "theme": "castle", "lv": [36, 39], "monsters": ["lizard_soldier", "hallow_orb"], "count": 9,
		"exits": {"W": {"to": "deva_square"}, "E": {"to": "deva_b"}}, "bgm": "bgm_field"},
	"deva_b": {"name": "남부 지구", "region": "deva", "theme": "castle", "lv": [38, 41], "monsters": ["demon_farmer", "ogre_franken"], "count": 9,
		"exits": {"S": {"to": "deva_downtown"}, "W": {"to": "deva_sc"}, "N": {"to": "deva_mg"}}, "bgm": "bgm_field"},
	"deva_backstreet": {"name": "뒷골목", "region": "deva", "theme": "castle", "lv": [37, 40], "monsters": ["hell_prisoner", "wood_mimic"], "count": 10,
		"exits": {"E": {"to": "deva_square"}, "N": {"to": "deva_mi"}}, "bgm": "bgm_field"},
	"deva_mi": {"name": "마법지구", "region": "deva", "theme": "castle", "lv": [38, 41], "monsters": ["evil_prisoner", "hallow_orb"], "count": 10,
		"exits": {"S": {"to": "deva_backstreet"}, "W": {"to": "deva_prison"}}, "bgm": "bgm_field"},
	"deva_prison": {"name": "지하 감옥", "region": "deva", "theme": "castle", "lv": [38, 41], "monsters": ["evil_prisoner", "hallow_orb"], "count": 10,
		"exits": {"E": {"to": "deva_mi"}}, "bgm": "bgm_field"},
	"deva_mg": {"name": "마법진 지구", "region": "deva", "theme": "castle", "lv": [38, 42], "monsters": ["ogre_franken", "lizard_soldier"], "count": 7,
		"exits": {"S": {"to": "deva_b"}, "N": {"to": "volcano_outskirts"}}, "boss": "roadagon", "bgm": "bgm_field"},
	# --- 루베르 화산
	"volcano_outskirts": {"name": "화산 외곽", "region": "volcano", "theme": "volcano", "lv": [38, 41], "monsters": ["hell_spider", "dead_miner"], "count": 10,
		"exits": {"S": {"to": "deva_mg"}, "E": {"to": "volcano_west"}, "N": {"to": "volcano_nw"}, "W": {"to": "canyon_ne"}}, "bgm": "bgm_field"},
	"volcano_sw": {"name": "화산 남서부", "region": "volcano", "theme": "volcano", "lv": [40, 43], "monsters": ["hell_spider", "demon_boom"], "count": 10,
		"exits": {"N": {"to": "volcano_central"}}, "bgm": "bgm_field"},
	"volcano_west": {"name": "화산 서부", "region": "volcano", "theme": "volcano", "lv": [42, 45], "monsters": ["hell_spider", "demon_boom"], "count": 10,
		"exits": {"W": {"to": "volcano_outskirts"}, "E": {"to": "volcano_central"}}, "bgm": "bgm_field"},
	"volcano_nw": {"name": "화산 북서부", "region": "volcano", "theme": "volcano", "lv": [46, 49], "monsters": ["imp", "big_eye"], "count": 10,
		"exits": {"S": {"to": "volcano_outskirts"}, "E": {"to": "volcano_north"}}, "bgm": "bgm_field"},
	"volcano_north": {"name": "화산 북부", "region": "volcano", "theme": "volcano", "lv": [47, 50], "monsters": ["baphomet", "big_eye"], "count": 10,
		"exits": {"W": {"to": "volcano_nw"}, "S": {"to": "volcano_central"}, "E": {"to": "volcano_border"}}, "bgm": "bgm_field"},
	"volcano_central": {"name": "화산 중앙", "region": "volcano", "theme": "volcano", "lv": [45, 50], "monsters": ["baphomet", "hell_spider"], "count": 7,
		"exits": {"W": {"to": "volcano_west"}, "S": {"to": "volcano_sw"}, "N": {"to": "volcano_north"}}, "boss": "radgal", "bgm": "bgm_field"},
	"volcano_border": {"name": "화산 경계", "region": "volcano", "theme": "volcano", "lv": [48, 52], "monsters": ["big_eye", "imp"], "count": 10,
		"exits": {"W": {"to": "volcano_north"}, "N": {"to": "airship_main"}}, "bgm": "bgm_field"},
	# --- 천공·수송 비공정
	"airship_main": {"name": "천공 비공정 주갑판", "region": "airship", "theme": "airship", "lv": [52, 56], "monsters": ["flying_sword", "demon_ranger"], "count": 10,
		"exits": {"S": {"to": "volcano_border"}, "W": {"to": "airship_below"}}, "bgm": "bgm_field"},
	"airship_below": {"name": "천공 비공정 하부 갑판", "region": "airship", "theme": "airship", "lv": [54, 58], "monsters": ["metal_gargoyle", "flying_sword"], "count": 10,
		"exits": {"E": {"to": "airship_main"}, "N": {"to": "airship_ca"}}, "bgm": "bgm_field"},
	"airship_ca": {"name": "수송 비공정 갑판", "region": "airship", "theme": "airship", "lv": [58, 64], "monsters": ["berserk_croaker", "earth_dragon"], "count": 8,
		"exits": {"S": {"to": "airship_below"}, "N": {"to": "carmen_entrance"}, "E": {"to": "outland_outskirts"}, "W": {"to": "sealed_entrance", "req": "boss:tartalos"}}, "boss": "kenkai", "bgm": "bgm_field"},
	# --- 카르민 성
	"carmen_entrance": {"name": "카르민 성 입구", "region": "carmen", "theme": "castle", "lv": [60, 64], "monsters": ["dark_imp", "jewel_mimic"], "count": 10,
		"exits": {"S": {"to": "airship_ca"}, "N": {"to": "carmen_square"}, "W": {"to": "carmen_alley"}}, "bgm": "bgm_field"},
	"carmen_square": {"name": "카르민 성 광장", "region": "carmen", "theme": "castle", "lv": [64, 68], "monsters": ["dark_imp", "naga_general"], "count": 7,
		"exits": {"S": {"to": "carmen_entrance"}, "E": {"to": "carmen_s"}, "N": {"to": "carmen_alley"}}, "bgm": "bgm_village", "npcs": ["smith3", "shop3"]},
	"carmen_alley": {"name": "카르민 성 골목", "region": "carmen", "theme": "castle", "lv": [63, 67], "monsters": ["dark_imp", "dark_ent"], "count": 10,
		"exits": {"E": {"to": "carmen_entrance"}, "N": {"to": "carmen_n"}, "S": {"to": "carmen_square"}}, "bgm": "bgm_field"},
	"carmen_n": {"name": "카르민 성 북부지구", "region": "carmen", "theme": "castle", "lv": [68, 72], "monsters": ["demon_sword", "dark_ent"], "count": 10,
		"exits": {"S": {"to": "carmen_alley"}}, "bgm": "bgm_field"},
	"carmen_s": {"name": "카르민 성 남부지구", "region": "carmen", "theme": "castle", "lv": [62, 66], "monsters": ["naga_general", "dark_imp"], "count": 10,
		"exits": {"W": {"to": "carmen_square"}, "N": {"to": "carmen_district"}}, "bgm": "bgm_field"},
	"carmen_district": {"name": "카르민 성 마법지구", "region": "carmen", "theme": "castle", "lv": [66, 70], "monsters": ["demon_sword", "naga_general"], "count": 10,
		"exits": {"S": {"to": "carmen_s"}, "N": {"to": "carmen_mg"}}, "bgm": "bgm_field"},
	"carmen_mg": {"name": "카르민 성 대마법진 지구", "region": "carmen", "theme": "castle", "lv": [68, 73], "monsters": ["jewel_mimic", "demon_sword"], "count": 7,
		"exits": {"S": {"to": "carmen_district"}, "N": {"to": "outland_outskirts"}}, "boss": "bardan", "bgm": "bgm_field"},
	# --- 황혼의 황무지
	"outland_outskirts": {"name": "황무지 외곽", "region": "outland", "theme": "outland", "lv": [68, 72], "monsters": ["devil_assassin", "cyborg_zombie"], "count": 10,
		"exits": {"S": {"to": "carmen_mg"}, "W": {"to": "airship_ca"}, "N": {"to": "outland_west"}, "E": {"to": "outland_south"}}, "bgm": "bgm_field"},
	"outland_west": {"name": "황무지 서부", "region": "outland", "theme": "outland", "lv": [70, 73], "monsters": ["hell_claymore", "poison_slime"], "count": 10,
		"exits": {"S": {"to": "outland_outskirts"}, "E": {"to": "outland_central"}, "N": {"to": "outland_sw"}}, "bgm": "bgm_field"},
	"outland_sw": {"name": "황무지 남서부", "region": "outland", "theme": "outland", "lv": [71, 75], "monsters": ["cyborg_zombie", "evil_soldier", "wraith"], "count": 10,
		"exits": {"S": {"to": "outland_west"}}, "bgm": "bgm_field"},
	"outland_south": {"name": "황무지 남부", "region": "outland", "theme": "outland", "lv": [70, 74], "monsters": ["cyborg_zombie", "evil_soldier"], "count": 10,
		"exits": {"W": {"to": "outland_outskirts"}, "N": {"to": "outland_central"}}, "bgm": "bgm_field"},
	"outland_ne": {"name": "황무지 북동부", "region": "outland", "theme": "outland", "lv": [71, 75], "monsters": ["devil_assassin", "demon_fly"], "count": 10,
		"exits": {"W": {"to": "outland_central"}}, "boss": "basmoth", "bgm": "bgm_field"},
	"outland_central": {"name": "황무지 중앙", "region": "outland", "theme": "outland", "lv": [71, 78], "monsters": ["evil_soldier", "hell_claymore"], "count": 7,
		"exits": {"S": {"to": "outland_south"}, "W": {"to": "outland_west"}, "E": {"to": "outland_ne"}}, "boss": "tartalos", "bgm": "bgm_field"},
	# --- 봉인의 대지
	"sealed_entrance": {"name": "봉인의 대지 입구", "region": "sealed", "theme": "sealed", "lv": [80, 86], "monsters": ["cerberus", "beholder", "ghost_head"], "count": 9,
		"exits": {"E": {"to": "airship_ca"}, "N": {"to": "sealed_place"}}, "boss": "bahager", "bgm": "bgm_field"},
	"sealed_place": {"name": "봉인의 땅", "region": "sealed", "theme": "sealed", "lv": [86, 92], "monsters": ["hellfire", "evil_soldier"], "count": 8,
		"exits": {"S": {"to": "sealed_entrance"}, "N": {"to": "sealed_altar"}}, "boss": "kumgar", "bgm": "bgm_field"},
	"sealed_altar": {"name": "봉인의 제단", "region": "sealed", "theme": "sealed", "lv": [90, 95], "monsters": [], "count": 0,
		"exits": {"S": {"to": "sealed_place"}}, "boss": "jerbatos", "bgm": "bgm_field"},
	# --- 버림받은 묘지 (헬)
	"graveyard_lobby": {"name": "버림받은 묘지 1층 로비", "region": "graveyard", "theme": "graveyard", "lv": [100, 105], "monsters": ["hellhound_hell", "wraith"], "count": 8,
		"exits": {"E": {"to": "village"}, "N": {"to": "graveyard_depth"}}, "boss": "morge", "bgm": "bgm_field"},
	"graveyard_depth": {"name": "버림받은 묘지 지하", "region": "graveyard", "theme": "graveyard", "lv": [105, 109], "monsters": ["hellhound_hell", "wraith"], "count": 10,
		"exits": {"S": {"to": "graveyard_lobby"}}, "bgm": "bgm_field"},
}
const REGION_ORDER := ["sealed", "outland", "carmen", "airship", "volcano", "deva", "canyon", "forest", "mine", "village", "graveyard", "tower"]
const REGION_NAME := {"village": "아르카 마을", "mine": "루미르 광산", "forest": "실바 숲", "canyon": "검바위 협곡", "deva": "데바 성", "volcano": "루베르 화산",
	"airship": "천공·수송 비공정", "carmen": "카르민 성", "outland": "황혼의 황무지", "sealed": "봉인의 대지", "graveyard": "버림받은 묘지", "tower": "시공의 틈"}
const OPPOSITE := {"N": "S", "S": "N", "E": "W", "W": "E"}
const GATE_POS := {"N": Vector2(832, 56), "S": Vector2(832, 902), "W": Vector2(64, 480), "E": Vector2(1600, 480)}

# 시공의 틈 — 층별 웨이브 + 보스층 + 세트 드랍 (원작: 3·5 여명 / 13·15 절망 / 23·25 희망 / 31+ 최상위)
const TOWER_BOSS_FLOORS := [3, 5, 13, 15, 23, 25, 31]
const TOWER_SETS := {3: "dawn", 5: "dawn", 13: "despair", 15: "despair", 23: "hope", 25: "hope"}
const TOWER_TOP_SET := "radiance"   ## 31층 이상: 최상위 세트(광휘) 확률 드랍 + 레전드

# ---------------------------------------------------------------- 유틸
static func exp_to_next(lv: int) -> int:
	return int(round(46.0 * pow(lv, 1.62) + 30.0 * lv + 40.0))

static func map_def(id: String) -> Dictionary:
	return MAPS.get(id, MAPS["village"])

static func monster_def(id: String) -> Dictionary:
	return MONSTERS.get(id, MONSTERS["zombie_miner"])

static func identify_cost(lv: int) -> int:
	if lv >= 90: return 8
	if lv >= 75: return 5
	if lv >= 60: return 4
	if lv >= 45: return 3
	if lv >= 30: return 2
	return 1

static func refine_chance(rarity: String, stage: int) -> float:
	var arr: Array = REFINE_CHANCE.get(rarity, [])
	if stage < 0 or stage >= arr.size(): return 0.0
	return float(arr[stage])

static func refine_cost(item: Dictionary) -> int:
	var base: float = float(REFINE_COST_BASE.get(item.get("rarity", "normal"), 0))
	return int(round(base * (float(item.get("refine", 0)) + 1.0) * (1.0 + float(item.get("level", 1)) * 0.08)))

static func evolve_cost(item: Dictionary) -> int:
	var stage: int = int(item.get("evo_stage", 0))
	return int(round(EVOLVE_COST_BASE * (stage + 1) * (1.0 + float(item.get("level", 1)) * 0.12)))

static func rarity_weights(lv: int) -> Array:
	## 일반 몬스터 드랍 확률 가중치 (Lv.90+ 급감)
	if lv >= 90:
		return [78.0, 17.0, 4.2, 0.75, 0.05]
	if lv >= 60:
		return [58.0, 27.0, 10.0, 4.2, 0.8]
	if lv >= 30:
		return [55.0, 28.0, 12.0, 4.2, 0.8]
	return [55.0, 30.0, 11.0, 3.5, 0.5]

static func boss_rarity_weights(lv: int) -> Array:
	if lv >= 90:
		return [0.0, 10.0, 44.0, 36.0, 10.0]
	if lv >= 60:
		return [0.0, 16.0, 42.0, 33.0, 9.0]
	return [0.0, 24.0, 42.0, 28.0, 6.0]

static func pick_weighted(weights: Array) -> int:
	var total := 0.0
	for w in weights: total += float(w)
	var r := randf() * total
	var acc := 0.0
	for i in weights.size():
		acc += float(weights[i])
		if r <= acc: return i
	return weights.size() - 1

static func default_save_factory() -> Dictionary:
	return {}

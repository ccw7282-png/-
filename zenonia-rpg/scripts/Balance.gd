class_name Balance
extends RefCounted
## 크로노 블레이드 v0.2.0 — 밸런스 시뮬레이션 (4직업 Lv.1~120 사냥·보스·시공의 틈 DPS/생존)
## 원작 제노니아5 감각 재현: 기공사(고화력·물몸) / 버서커(폭딜·근접) / 메카닉(올민 회피·원거리) / 팔라딘(방어·힐·반사)

const ROLE_NAME := {"red": "블레이드 버서커", "luka": "건슬링거 메카닉", "arin": "기공술사", "teo": "성기사 팔라딘"}
const AVG_COMBO_MULT := 1.1875          # (1.0 + 1.05 + 1.15 + 1.55) / 4
## v0.2.0 밸런스 조율 상수 — 몬스터/보스 체력·공격력 스케일 (Lv.1~120 전 구간 TTK 2~4초, 보스 45~110초 목표)
const MOB_HP_SCALE := 8.5
const MOB_ATT_BASE := 4.0
const MOB_ATT_PER_LV := 0.085
const BOSS_HP_MULT := 6.0
const BOSS_ATT_MULT := 5.0
const TOWER_BOSS_HP_MULT := 2.4   # 시공의 수호자(무한층 경비 보스) = 일반 보스의 0.40배
const TOWER_BOSS_ATT_MULT := 2.5
## v0.3.0: 시공의 틈 31층+ (Lv.120 상한 이후) 완만한 층별 스케일 — 31층 ×1.00 → 50층 ×1.608
const TOWER_LEVEL_CAP := 120
const TOWER_31_HP_PER_FLOOR := 0.020
const TOWER_31_ATT_PER_FLOOR := 0.012
const TOWER_31_BOSS_HP_PER_FLOOR := 0.006

static func tower_is_boss_floor(f: int) -> bool:
	return (f in GameData.TOWER_BOSS_FLOORS) or f >= 31

static func tower_mob_level(f: int) -> int:
	if f >= 31: return TOWER_LEVEL_CAP
	return f * 4

static func tower_boss_level(f: int) -> int:
	if f >= 31: return TOWER_LEVEL_CAP
	return f * 4 + 2

static func tower_mob_hp_scale(f: int) -> float:
	return 1.0 + maxf(0.0, float(f - 31)) * TOWER_31_HP_PER_FLOOR

static func tower_mob_att_scale(f: int) -> float:
	return 1.0 + maxf(0.0, float(f - 31)) * TOWER_31_ATT_PER_FLOOR

static func tower_boss_hp(f: int) -> float:
	var lv: int = tower_boss_level(f)
	var base: float = 9000.0 * (float(lv) / 20.0) * (1.0 + float(maxi(0, f - 3)) * 0.10) * TOWER_BOSS_HP_MULT
	if f >= 31:
		# Lv.120 상한 이후의 보스 추가 스케일(31층 기준 120lv 공식값에 완만한 가산)
		base *= 1.0 + float(f - 31) * TOWER_31_BOSS_HP_PER_FLOOR
	return base

static func tower_boss_att(f: int) -> float:
	var lv: int = tower_boss_level(f)
	var base: float = 130.0 * (float(lv) / 20.0) * TOWER_BOSS_ATT_MULT
	if f >= 31:
		base *= tower_mob_att_scale(f)
	return base

## 레벨대별 표준 장비 가정 (원작 진행 감각: 매직 → 레어 → 유니크 → 레전드)
static func typical_gear(lv: int) -> Dictionary:
	if lv >= 100: return {"rarity": "legend", "refine": 10, "set": "reaper"}
	if lv >= 90: return {"rarity": "legend", "refine": 8, "set": "radiance"}
	if lv >= 70: return {"rarity": "legend", "refine": 6, "set": ""}
	if lv >= 50: return {"rarity": "unique", "refine": 4, "set": ""}
	if lv >= 30: return {"rarity": "rare", "refine": 2, "set": ""}
	if lv >= 10: return {"rarity": "magic", "refine": 1, "set": ""}
	return {"rarity": "", "refine": 0, "set": ""}

static func alloc_default(p: Player) -> void:
	## 레벨업 자유 스탯 포인트(레벨당 3)를 직업 특성에 맞게 자동 분배
	var free: int = maxi(0, (p.level - 1) * 3)
	p.stat_points = 0
	match p.cls:
		"red": p.alloc["str"] = free
		"luka":
			p.alloc["dex"] = int(free * 0.65)
			p.alloc["str"] = free - int(free * 0.65)
		"arin": p.alloc["int"] = free
		"teo":
			p.alloc["con"] = int(free * 0.5)
			p.alloc["dex"] = free - int(free * 0.5)

static func make_player(cls: String, lv: int, gear: Dictionary = {}) -> Player:
	# v0.3.0: 장비 수식어 랜덤 롤을 (직업·레벨)별로 고정 → 밸런스 테스트 결과 재현성 확보
	seed(90210 + clampi(lv, 1, 120) * 131 + (cls.hash() & 0xFFFF))
	var p := Player.new()
	p.setup(null, cls)
	p.level = clampi(lv, 1, GameData.MAX_LEVEL)
	alloc_default(p)
	p.recalc()
	var rarity: String = str(gear.get("rarity", ""))
	if rarity != "":
		var rf: int = int(gear.get("refine", 0))
		var set_id: String = str(gear.get("set", ""))
		for slot in GameData.SLOTS:
			var sid: String = set_id if set_id != "" else ""
			var it: Dictionary = p.make_item(p.level, rarity, slot, sid, cls if slot == "weapon" else "", false)
			it["refine"] = rf
			# v0.3.0: 시뮬레이션 표준 장비는 랜덤 접두 수식어를 제거해 직업 간 공정·재현 가능 비교
			it["affix"] = {}
			p.equipment[slot] = it
		p.recalc()
	p.hp = p.max_hp
	p.sp = p.max_sp
	return p

static func skill_lv_typical(p: Player) -> Dictionary:
	## 레벨대별 현실적 스킬 레벨: 해금 스킬은 lv 1~10
	var lv_eff: int = clampi(1 + int(p.level / 11.0), 1, 10)
	var out := {}
	for s in GameData.skill_list(p.cls):
		if int(s["unlock"]) <= p.level:
			out[s["id"]] = lv_eff
	return out

static func basic_dps(p: Player) -> float:
	var aps: float = 1.0 / maxf(0.15, float(p.data.get("combo_speed", 0.27)))
	var crit: float = clampf(p.crit, 0.0, 80.0) / 100.0
	var critf: float = 1.0 + crit * maxf(0.0, p.critdmg) / 100.0
	return p.att * aps * AVG_COMBO_MULT * critf

static func rotation_dps(p: Player) -> float:
	## 평타 + 스킬 4슬롯 회전 (스킬은 쿨마다 사용, 명중률 0.85 가정)
	var dps: float = basic_dps(p)
	var slv: Dictionary = skill_lv_typical(p)
	var cds: Array = []
	for s in GameData.skill_list(p.cls):
		var lv: int = int(slv.get(s["id"], 0))
		if lv <= 0: continue
		if str(s["type"]) == "heal": continue
		var cd: float = GameData.skill_cd(s, lv, p.cdr)
		var mult: float = GameData.skill_mult(s, lv)
		var hits: int = int(s.get("hits", 1))
		if str(s.get("fx", "")) == "blood_circle": hits = int(s.get("hits", 8))
		cds.append({"cd": cd, "dmg": p.att * mult * (hits if str(s.get("fx", "")) in ["shots", "shots_big", "orbs", "cone_multi"] else 1), "t": 0.0})
	cds.sort_custom(func(a, b): return a["cd"] < b["cd"])
	# 30초 시뮬
	var active: Array = []
	var total := 0.0
	var t := 0.0
	while t < 30.0:
		t += 0.1
		for c in active: c["t"] += 0.1
		active = active.filter(func(c): return c["t"] < c["cd"])
		if active.size() < 4:
			for c2 in cds:
				if not (c2 in active) and float(p.sp) >= 30.0:
					active.append(c2.duplicate()); total += float(c2["dmg"]) * 0.85
					break
	var skill_extra: float = total / 30.0
	# 스킬 사용 중 평타 손실 보정 (시전 0.3초 × 스킬 횟수)
	var casts: int = 0
	for c3 in cds: casts += int(30.0 / maxf(0.6, float(c3["cd"])))
	var loss: float = clampf(float(casts) * 0.3 / 30.0, 0.0, 0.55) * basic_dps(p) * 0.75
	return maxf(1.0, dps + skill_extra - loss)

static func att_scale(lv: int) -> float:
	return MOB_ATT_BASE + MOB_ATT_PER_LV * lv

static func mob_stats(lv: int, hp_mult: float = 1.1, att_mult: float = 1.15, hell: bool = false) -> Dictionary:
	var hm: float = GameData.HELL_HP_MULT if hell else 1.0
	var am: float = GameData.HELL_ATT_MULT if hell else 1.0
	var hp: float = round((44.0 + lv * 15.0 + pow(lv, 1.62)) * hp_mult * MOB_HP_SCALE * hm)
	var att: float = round((7.0 + lv * 3.3 + pow(lv, 1.15) * 0.5) * att_mult * att_scale(lv) * am)
	return {"lv": lv, "hp": hp, "att": att, "armor": lv * 2.4, "mit_player_to_mob": 100.0 / (100.0 + lv * 2.4 * 0.42), "atk_interval": 1.8, "hell": hell}

static func ehp(p: Player) -> float:
	## 방어·회피 반영 유효 체력 (팔라딘 힐/반사 보정 포함)
	var def_mul: float = 1.0 + p.def * 0.42 / 100.0
	var dodge: float = clampf(p.eva * 0.55, 0.0, 35.0) / 100.0
	var e: float = p.max_hp * def_mul / maxf(0.5, 1.0 - dodge)
	if p.cls == "teo":
		e *= 1.28   # 큐어 라이트(9초 쿨, 최대 HP 20~38%) 지속 회복 환산
	return e

static func hunt_sim(p: Player, mob_lv: int = -1, hell: bool = false, mob_id: String = "") -> Dictionary:
	var lv: int = p.level if mob_lv < 0 else mob_lv
	var hp_mult := 1.1
	var att_mult := 1.15
	if mob_id != "":
		var md: Dictionary = GameData.monster_def(mob_id)
		hp_mult = float(md["hp"]); att_mult = float(md["att"])
	var m: Dictionary = mob_stats(lv, hp_mult, att_mult, hell)
	var dps_eff: float = rotation_dps(p) * float(m["mit_player_to_mob"])
	var ttk: float = float(m["hp"]) / maxf(1.0, dps_eff)
	var mob_dps_raw: float = float(m["att"]) / float(m["atk_interval"])
	var dodge: float = clampf(p.eva * 0.55, 0.0, 35.0) / 100.0
	var inc: float = mob_dps_raw * (1.0 - dodge) * (100.0 / (100.0 + p.def * 0.42))
	var loss_ratio: float = (inc * ttk) / maxf(1.0, p.max_hp)
	if p.cls == "teo": loss_ratio *= 0.72
	var kills_per_min: float = 60.0 / (ttk + 1.1)
	return {"lv": lv, "dps": dps_eff, "ttk": ttk, "mob_hp": float(m["hp"]), "incoming_dps": inc, "loss_ratio": loss_ratio, "kills_per_min": kills_per_min, "ehp": ehp(p)}

static func boss_sim(p: Player, boss_id: String) -> Dictionary:
	var def: Dictionary = GameData.BOSSES[boss_id]
	var lv: int = int(def["lv"])
	var hp: float = float(def["hp"]) * BOSS_HP_MULT
	var att: float = float(def["att"]) * BOSS_ATT_MULT
	var armor: float = lv * 3.6
	var dps_eff: float = rotation_dps(p) * (100.0 / (100.0 + armor * 0.42))
	var kill_time: float = hp / maxf(1.0, dps_eff)
	var boss_dps_raw: float = att / 2.4
	var dodge: float = clampf(p.eva * 0.55, 0.0, 35.0) / 100.0
	var inc: float = boss_dps_raw * (1.0 - dodge) * (100.0 / (100.0 + p.def * 0.42))
	var survive: float = ehp(p) / maxf(1.0, inc)
	return {"boss": boss_id, "lv": lv, "dps": dps_eff, "kill_time": kill_time, "survive_time": survive, "margin": survive / maxf(0.1, kill_time), "win": kill_time < survive, "ehp": ehp(p)}

static func tower_sim(p: Player, floor_no: int) -> Dictionary:
	var is_boss_floor: bool = tower_is_boss_floor(floor_no)
	var lv: int = tower_boss_level(floor_no) if is_boss_floor else tower_mob_level(floor_no)
	var m: Dictionary = mob_stats(lv, 1.1 * tower_mob_hp_scale(floor_no), 1.15 * tower_mob_att_scale(floor_no))
	var dps_eff: float = rotation_dps(p) * float(m["mit_player_to_mob"])
	var ttk: float = float(m["hp"]) / maxf(1.0, dps_eff)
	var mobs: int = clampi(5 + int(floor_no / 3.0), 5, 11)
	var wave_time: float = ttk * float(mobs) * 0.55   # 카이팅·스킬 광역·물약 운용 보정
	var dodge: float = clampf(p.eva * 0.55, 0.0, 35.0) / 100.0
	var boss_time := 0.0
	if is_boss_floor:
		var bhp: float = tower_boss_hp(floor_no)
		boss_time = bhp / maxf(1.0, rotation_dps(p) * (100.0 / (100.0 + lv * 3.6 * 0.42)))
	var survive: float = ehp(p) * 1.4 / maxf(1.0, float(m["att"]) / 1.8 * (1.0 - dodge) * (100.0 / (100.0 + p.def * 0.42)))
	return {"floor": floor_no, "lv": lv, "wave_time": wave_time, "boss_time": boss_time, "total_time": wave_time + boss_time, "survive_time": survive, "win": (wave_time + boss_time) < survive}

static func profile(cls: String, lv: int) -> Dictionary:
	var p := make_player(cls, lv, typical_gear(lv))
	var h: Dictionary = hunt_sim(p, -1, lv >= 100)
	var b: Dictionary = boss_sim(p, _boss_for_level(lv))
	var r := {"cls": cls, "lv": lv, "att": p.att, "def": p.def, "hp": p.max_hp, "eva": p.eva, "crit": p.crit, "dps": h["dps"], "ttk": h["ttk"], "ehp": h["ehp"], "loss_ratio": h["loss_ratio"], "boss": b}
	p.free()
	return r

static func _boss_for_level(lv: int) -> String:
	if lv >= 100: return "morge"
	if lv >= 92: return "jerbatos"
	if lv >= 88: return "kumgar"
	if lv >= 84: return "bahager"
	if lv >= 78: return "basmoth"
	if lv >= 71: return "tartalos"
	if lv >= 70: return "bardan"
	if lv >= 58: return "kenkai"
	if lv >= 48: return "radgal"
	if lv >= 39: return "roadagon"
	if lv >= 24: return "lampire"
	return "megaroks"

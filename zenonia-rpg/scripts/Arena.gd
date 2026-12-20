class_name Arena
extends RefCounted
## 크로노 블레이드 v0.2.0 — 비동기 PvP 아레나(투기장)
## 전 직업 AI 랭커와 대전 → 투쟁(1v1) / 성전(3연전) 보상(레이팅·골드·ZEN·투쟁 증표·성전 명예) & 랭킹

const RANKER_DEFS := [
	{"name": "검성 카이", "cls": "red", "base": 980},
	{"name": "총잡이 루시안", "cls": "luka", "base": 1010},
	{"name": "권법가 미르", "cls": "arin", "base": 1040},
	{"name": "성기사 도린", "cls": "teo", "base": 1080},
	{"name": "붉은 송곳니", "cls": "red", "base": 1120},
	{"name": "기관총 샤론", "cls": "luka", "base": 1170},
	{"name": "염화의 세라", "cls": "arin", "base": 1220},
	{"name": "철벽의 가론", "cls": "teo", "base": 1280},
	{"name": "천공의 발키리", "cls": "luka", "base": 1350},
	{"name": "심연의 지배자", "cls": "red", "base": 1430},
	{"name": "시공의 패왕", "cls": "arin", "base": 1520},
	{"name": "무한층의 군주", "cls": "teo", "base": 1620},
]

static func rankers(p: Player) -> Array:
	var out: Array = []
	var offset: int = clampi(int((p.arena_rating - 1000) / 2.2), -60, 520)
	var lv_base: int = mini(p.level, 110)   # v0.3.0: Lv.120에서도 AI 레벨 편차(102~120) 유지
	for i in RANKER_DEFS.size():
		var d: Dictionary = RANKER_DEFS[i]
		var lv: int = clampi(lv_base + (i - 4) * 2, 1, GameData.MAX_LEVEL)
		out.append({"id": i, "name": d["name"], "cls": d["cls"], "lv": lv, "rating": int(d["base"]) + offset, "rank": i + 1})
	return out

static func leaderboard(p: Player) -> Array:
	var list: Array = rankers(p)
	list.append({"id": -1, "name": str(p.data["hero"]) + " (나)", "cls": p.cls, "lv": p.level, "rating": p.arena_rating, "is_player": true, "rank": 0})
	list.sort_custom(func(a, b): return int(a["rating"]) > int(b["rating"]))
	for i in list.size(): list[i]["rank"] = i + 1
	return list

static func player_rank(p: Player) -> int:
	for e in leaderboard(p):
		if bool(e.get("is_player", false)): return int(e["rank"])
	return 99

static func _ai_stats(p: Player, rk: Dictionary, mult: float) -> Dictionary:
	var tp := Player.new()
	tp.setup(null, str(rk["cls"]))
	tp.level = int(rk["lv"])
	Balance.alloc_default(tp)
	tp.recalc()
	var rar: String = "rare"
	if tp.level >= 50: rar = "unique"
	if tp.level >= 95: rar = "legend"
	seed(4400 + int(rk.get("id", 0)) * 97 + tp.level * 13)
	for slot in GameData.SLOTS:
		var it: Dictionary = tp.make_item(tp.level, rar, slot, "", tp.cls if slot == "weapon" else "", false)
		it["refine"] = clampi(int(tp.level / 24), 0, 4)
		it["affix"] = {}   # v0.3.0: AI 랭커도 랜덤 수식어 제거(공정·재현 가능 비교)
		tp.equipment[slot] = it
	tp.recalc()
	var rating_bonus: float = 1.0 + clampf((float(rk["rating"]) - float(p.arena_rating)) / 4000.0, -0.12, 0.15)
	# v0.3.0: AI 팔라딘은 자동 전투에서 힐·반사·회피를 온전히 쓰지 못하므로 보정(심층 아레나 4직업 공략 가능)
	var cls_att := 1.0; var cls_def := 1.0; var cls_hp := 1.0
	if tp.cls == "teo":
		cls_att = 0.76; cls_def = 0.86; cls_hp = 0.75
	var st := {"cls": tp.cls, "lv": tp.level, "name": str(rk["name"]), "att": tp.att * mult * rating_bonus * cls_att, "def": tp.def * mult * rating_bonus * cls_def,
		"hp": tp.max_hp * mult * rating_bonus * cls_hp, "eva": tp.eva, "crit": tp.crit, "critdmg": tp.critdmg, "cdr": tp.cdr}
	tp.free()
	return st

static func _player_sim_stats(p: Player) -> Dictionary:
	return {"cls": p.cls, "lv": p.level, "name": str(p.data["hero"]), "att": p.att, "def": p.def, "hp": p.max_hp, "eva": p.eva, "crit": p.crit, "critdmg": p.critdmg, "cdr": p.cdr}

static func _dps_of(st: Dictionary) -> float:
	var cls: String = str(st["cls"])
	var aps := {"red": 1.0 / 0.26, "luka": 1.0 / 0.24, "arin": 1.0 / 0.28, "teo": 1.0 / 0.28}
	var base: float = float(aps.get(cls, 3.8)) * 1.1875
	# v0.3.0: 팔라딘은 방어·힐 특화로 1v1 순수 딜 계수를 낮춰 심층 아레나에서 4직업 모두 공략 가능하도록 조율
	var skill_mult := {"red": 1.65, "luka": 1.58, "arin": 1.88, "teo": 1.22}
	var crit: float = clampf(float(st["crit"]), 0.0, 80.0) / 100.0
	var critf: float = 1.0 + crit * maxf(0.0, float(st["critdmg"])) / 100.0
	return float(st["att"]) * base * float(skill_mult.get(cls, 1.3)) * critf

static func _sim_duel(pa: Dictionary, pb: Dictionary, log: Array, tag: String) -> bool:
	var hp_a: float = float(pa["hp"]); var hp_b: float = float(pb["hp"])
	var dps_a: float = _dps_of(pa) * 100.0 / (100.0 + float(pb["def"]) * 0.42)
	var dps_b: float = _dps_of(pb) * 100.0 / (100.0 + float(pa["def"]) * 0.42)
	var dodge_a: float = clampf(float(pa["eva"]) * 0.55, 0.0, 35.0) / 100.0
	var dodge_b: float = clampf(float(pb["eva"]) * 0.55, 0.0, 35.0) / 100.0
	dps_b *= (1.0 - dodge_a)
	dps_a *= (1.0 - dodge_b)
	var heal_a := 0.0; var refl_a := 0.0
	if str(pa["cls"]) == "teo":
		heal_a = float(pa["hp"]) * 0.22 / 8.0 * 0.55
		refl_a = 0.15
	var t := 0.0
	var dt := 0.25
	while t < 45.0 and hp_a > 0.0 and hp_b > 0.0:
		t += dt
		hp_b -= dps_a * dt
		var inc: float = dps_b * dt
		hp_a -= inc
		hp_a += heal_a * dt
		if refl_a > 0.0: hp_b -= inc * refl_a
	var win: bool = false
	if hp_b <= 0.0: win = true
	elif hp_a <= 0.0: win = false
	else: win = (hp_a / float(pa["hp"])) >= (hp_b / float(pb["hp"]))
	log.append("%s — %s Lv.%d vs %s : %.1f초 · 상대 HP %.0f%% · 내 HP %.0f%%" % [tag, str(pa["name"]), int(pa["lv"]), str(pb["name"]), t, clampf(hp_b / float(pb["hp"]), 0.0, 1.0) * 100.0, clampf(hp_a / float(pa["hp"]), 0.0, 1.0) * 100.0])
	return win

static func duel(p: Player, idx: int, mode: String = "duel") -> Dictionary:
	var rks: Array = rankers(p)
	idx = clampi(idx, 0, rks.size() - 1)
	var pa: Dictionary = _player_sim_stats(p)
	var log: Array = []
	var wins := 0
	var foes: Array = []
	if mode == "war":
		for k in 3:
			foes.append(rks[clampi(idx + k, 0, rks.size() - 1)])
		var mults := [1.0, 1.02, 1.04]
		for k in 3:
			pa["hp"] = p.max_hp
			var pb: Dictionary = _ai_stats(p, foes[k], mults[k])
			if _sim_duel(pa, pb, log, "성전 %d라운드" % (k + 1)): wins += 1
			else: break
	else:
		foes.append(rks[idx])
		var pb2: Dictionary = _ai_stats(p, rks[idx], 1.0)
		if _sim_duel(pa, pb2, log, "투쟁"): wins += 1
	var win: bool = (mode == "war" and wins >= 3) or (mode == "duel" and wins >= 1)
	var rk_rating: int = int(foes[0]["rating"])
	var delta := 0
	var gold_gain := 0; var zen_gain := 0; var tok := 0; var hon := 0
	if win:
		delta = clampi(32 - int((rk_rating - p.arena_rating) / 25.0), 8, 40)
		gold_gain = int((800 + p.level * 140) * (2.0 if mode == "war" else 1.0))
		zen_gain = int((3 + p.level / 8.0) * (2 if mode == "war" else 1))
		if mode == "war":
			hon = 1; tok = 1
		else:
			tok = 1
		p.arena_wins += 1
	else:
		delta = -clampi(16 + int((p.arena_rating - rk_rating) / 40.0), 5, 30)
		if mode == "war" and wins > 0: gold_gain = 400 + p.level * 60
		p.arena_losses += 1
	p.arena_rating = maxi(800, p.arena_rating + delta)
	p.gold += gold_gain; p.zen += zen_gain; p.arena_tokens += tok; p.arena_honor += hon
	p.quest_event("arena", mode)
	return {"win": win, "wins": wins, "rounds": foes.size(), "mode": mode, "log": log, "rating_delta": delta, "gold": gold_gain, "zen": zen_gain, "tokens": tok, "honor": hon, "opponent": foes[0]}

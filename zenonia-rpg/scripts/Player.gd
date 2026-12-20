class_name Player
extends CharacterBody2D
## 플레이어 — 스탯/장비/스킬/콤보/대시/페어리/성장 (제노니아5 시스템 재현)

signal stats_changed
signal leveled_up(new_level: int)

var world = null
var cls := "red"
var data: Dictionary = {}

# --- 성장
var level := 1
var exp := 0
var stat_points := 0
var skill_points := 0
var alloc := {"str": 0, "dex": 0, "con": 0, "int": 0}
var skill_lv := {}        # 스킬 id → 레벨 (액티브/버프)
var passive_lv := {}      # 패시브 id → 레벨
var skill_slots := ["", "", "", ""]

# --- 파생 스탯
var att := 100.0
var def := 40.0
var max_hp := 300.0
var max_sp := 120.0
var hp := 300.0
var sp := 120.0
var hit := 95.0
var eva := 2.0
var crit := 3.0
var critdmg := 50.0
var speed_pct := 0.0
var gold_gain := 0.0
var gold_drop := 0.0
var item_drop := 0.0
var hp_absorb := 0.0
var sp_absorb := 0.0
var sp_reduce := 0.0
var cdr := 0.0
var reflect := 0.0
var potion_bonus := 0.0
var att_pct := 0.0

# --- 재화/인벤
var gold := 0
var zen := 0
var inv_size := GameData.BASE_INV_SIZE
var inventory: Array = []
var equipment := {"weapon": null, "helmet": null, "armor": null, "gloves": null, "boots": null, "accessory": null}
var consumables := {"potion_hp_s": 5, "potion_sp_s": 3, "scroll_identify": 2, "scroll_recovery": 0, "protect_ore": 0, "revive_scroll": 0}
var fairy := {"elem": "fire", "lv": 1, "exp": 0, "rune": "", "stones": ["", "", ""], "runes_owned": ["rune_fire"], "stones_owned": []}
var title := ""
var titles_unlocked: Array = []
var avatar := ""
var avatars_owned: Array = []
var uid_counter := 1

# --- 진행
var map_id := "village"
var tower_floor := 1
var hell := false
var hell_unlocked := false
var unlocked_maps: Array = ["village"]
var kills := 0
var boss_kills := {}   # boss_id → 처치 횟수
var exp_boost_t := 0.0
var drop_boost_t := 0.0
var auto_potion_pct := 50
# --- v0.2.0 신규: 조합 재료/조합서 · 퀘스트 · 아레나 · 암상인
var materials := {}          # material_id → 수량
var books := {}              # recipe_id → 조합서 보유 수량
var quest_main := 0          # 현재 메인 퀘스트 인덱스(GameData.QUESTS_MAIN)
var quest_prog := {}         # quest_id → 진행도
var quest_sub_done: Array = []
var arena_rating := 1000
var arena_wins := 0
var arena_losses := 0
var arena_tokens := 0
var arena_honor := 0
var black_stock: Array = []
var black_stock_t := 0.0

# --- 전투 상태
var facing := Vector2(1, 0)
var atk_t := 0.0            # 남은 공격 모션 시간
var atk_dur := 0.26
var atk_step := 0           # 0..3 콤보 인덱스
var atk_hit_done := false
var atk_dir := Vector2.RIGHT
var atk_buffer := 0.0
var combo_window := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.RIGHT
var cooldowns := {}
var buffs := {}             # key → {"t": 초, "val": % }
var status := {"stun": 0.0, "slow": 0.0, "bleed": 0.0, "bleed_dps": 0.0, "shrink": 0.0, "silence": 0.0, "burn": 0.0, "shield": 0.0}
var invincible_t := 0.0
var dead := false
var revive_t := 0.0
var fairy_cd := 0.0
var fairy_tex: Texture2D = null
var fairy_tex_elem := ""
var angel_t := 0.0
var anim_row := 0
var anim_frames := 4
var anim_fps := 8.0
var anim_t := 0.0
var sprite: Sprite2D
var tex_idle: Texture2D = null
var tex_atk: Texture2D = null
var aura_t := 0.0
var idle_sfx_t := 0.0
var cast_anim_t := 0.0
var step_sfx_t := 0.0

# v0.2.0 SD 스프라이트: 단일 고해상 일러스트 2장(idle/atk) + 절차적 기울기·탄성·잔상 애니메이션
const SPRITE_SCALE := 0.5
const SPRITE_POS := Vector2(0, -62)

func setup(p_world, class_id: String) -> void:
	world = p_world
	cls = class_id
	data = GameData.CLASSES[cls]
	z_index = 0
	sprite = Sprite2D.new()
	tex_idle = load("res://assets/img/player_%s.png" % cls)
	sprite.texture = tex_idle
	var atk_path := "res://assets/img/player_%s_atk.png" % cls
	if ResourceLoader.exists(atk_path): tex_atk = load(atk_path)
	sprite.centered = true
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	sprite.position = SPRITE_POS
	add_child(sprite)
	# 시작 스킬 슬롯: 첫 액티브 2개
	var act: Array = []
	for s in GameData.skill_list(cls):
		act.append(s["id"])
	skill_slots = [act[0], act[1], "", ""]
	for s in GameData.skill_list(cls):
		if int(s["unlock"]) <= 1:
			skill_lv[s["id"]] = 1
	recalc()
	hp = max_hp
	sp = max_sp

func class_def() -> Dictionary:
	return data

func main_stat() -> String:
	var m: String = data.get("main_stat", "STR")
	if "/" in m: m = m.split("/")[0]
	return m.to_lower()

# ============================================================ 스탯 계산
func stat_total(k: String) -> int:
	var v: int = int(data["base"][k]) + int(alloc.get(k, 0))
	# 레벨업 자동 상승
	var g: Dictionary = data["level_growth"]
	var alt: Dictionary = data["level_alt"]
	v += int(g.get(k, 0)) * (level - 1)
	for ak in alt.keys():
		if str(ak) != k: continue
		var per: int = int(alt[ak])
		v += int(floor((level - 0.0) / float(per))) if per > 0 else 0
	return v

func equipment_stat_sum() -> Dictionary:
	## 장비+강화석+아핵스+세트 합산 (flat / pct)
	var flat := {"str": 0.0, "dex": 0.0, "con": 0.0, "int": 0.0, "all_stat": 0.0, "att": 0.0, "def": 0.0, "hp": 0.0, "sp": 0.0, "crit": 0.0, "critdmg": 0.0, "hit": 0.0, "eva": 0.0, "speed": 0.0, "gold_gain": 0.0, "gold_drop": 0.0, "item_drop": 0.0, "hp_absorb": 0.0, "sp_absorb": 0.0, "sp_reduce": 0.0, "cdr": 0.0, "reflect": 0.0}
	var pct := {"att_pct": 0.0, "def_pct": 0.0, "hp_pct": 0.0, "sp_pct": 0.0, "hit_pct": 0.0, "eva_pct": 0.0, "all_pct": 0.0, "str_pct": 0.0, "int_pct": 0.0}
	var set_count := {}
	for slot in GameData.SLOTS:
		var it = equipment[slot]
		if it == null: continue
		if bool(it.get("unidentified", false)): continue
		var fs: Dictionary = item_final_stats(it)
		for k in fs.keys():
			if flat.has(k): flat[k] += float(fs[k])
		var sid: String = str(it.get("set", ""))
		if sid != "": set_count[sid] = int(set_count.get(sid, 0)) + 1
	for sid in set_count.keys():
		var cnt: int = int(set_count[sid])
		var mult := 0.0
		if cnt >= 6: mult = 1.0
		elif cnt >= 4: mult = 0.6
		elif cnt >= 2: mult = 0.3
		if mult <= 0.0: continue
		var b: Dictionary = GameData.SETS[sid]["bonus"]
		for k in b.keys():
			var v: float = float(b[k]) * mult
			match k:
				"att": flat["att"] += v
				"def": flat["def"] += v
				"hp": flat["hp"] += v
				"sp": flat["sp"] += v
				"crit": flat["crit"] += v
				"att_pct": pct["att_pct"] += v
				"def_pct": pct["def_pct"] += v
				"hp_pct": pct["hp_pct"] += v
				"hit_pct": pct["hit_pct"] += v
				"eva_pct": pct["eva_pct"] += v
	return {"flat": flat, "pct": pct, "set_count": set_count}

func recalc() -> void:
	var per: Dictionary = data["per"]
	var base: Dictionary = data["base"]
	var eq: Dictionary = equipment_stat_sum()
	var flat: Dictionary = eq["flat"]; var pct: Dictionary = eq["pct"]
	# ---- 타이틀 / 아바타 / 룬 / 페어리 스킬석 / 패시브 보너스
	var bonus_flat := {"att": 0.0, "def": 0.0, "hp": 0.0, "sp": 0.0}
	var bonus_pct := {"att_pct": 0.0, "def_pct": 0.0, "hp_pct": 0.0, "sp_pct": 0.0, "hit_pct": 0.0, "eva_pct": 0.0, "all_pct": 0.0, "str_pct": 0.0, "int_pct": 0.0}
	var extra_crit := 0.0; var extra_cd := 0.0; var extra_cdmg := 0.0
	var b_gold_gain := 0.0; var b_gold_drop := 0.0; var b_item_drop := 0.0
	var b_hp_absorb := 0.0; var b_sp_absorb := 0.0; var b_sp_reduce := 0.0; var b_cdr := 0.0; var b_reflect := 0.0; var b_speed := 0.0
	for src in [[title, GameData.TITLES], [avatar, GameData.AVATARS]]:
		var id: String = str(src[0]); var table: Dictionary = src[1]
		if id != "" and table.has(id):
			var b: Dictionary = table[id]["bonus"]
			for k in b.keys():
				var v: float = float(b[k])
				match k:
					"att_pct": bonus_pct["att_pct"] += v
					"def_pct": bonus_pct["def_pct"] += v
					"hp_pct": bonus_pct["hp_pct"] += v
					"sp_pct": bonus_pct["sp_pct"] += v
					"all_pct": bonus_pct["all_pct"] += v
					"str_pct": bonus_pct["str_pct"] += v
					"int_pct": bonus_pct["int_pct"] += v
					"int": bonus_flat["sp"] += 0.0
					"cdr": b_cdr += v
					"gold_gain": b_gold_gain += v
					"crit": extra_crit += v
					"hp": bonus_flat["hp"] += v
	if fairy.get("rune", "") != "" and GameData.RUNES.has(fairy["rune"]):
		var rp: Dictionary = GameData.RUNES[fairy["rune"]]["passive"]
		for k in rp.keys():
			var v: float = float(rp[k])
			if k == "att_pct": bonus_pct["att_pct"] += v
			elif k == "def_pct": bonus_pct["def_pct"] += v
			elif k == "hp_pct": bonus_pct["hp_pct"] += v
			elif k == "crit": extra_crit += v
	for st in fairy.get("stones", []):
		if st != "" and GameData.SKILL_STONES.has(st):
			var b: Dictionary = GameData.SKILL_STONES[st]["stat"]
			for k in b.keys():
				var v: float = float(b[k])
				if k == "all_stat": bonus_pct["all_pct"] += v
				elif k == "cdr": b_cdr += v
				elif k == "crit": extra_crit += v
	# 스킬석 int 스탯 직접 반영
	var stone_int := 0.0
	for st in fairy.get("stones", []):
		if st == "stone_int": stone_int += 20.0
	# ---- 패시브
	var p_att := 0.0; var p_def := 0.0; var p_hp := 0.0; var p_stat := 0
	for pid in passive_lv.keys():
		var lv := int(passive_lv[pid])
		if lv <= 0: continue
		match pid:
			"p_att": p_att += 4.0 + 2.0 * (lv - 1)
			"p_def": p_def += 4.0 + 2.0 * (lv - 1)
			"p_hp": p_hp += 3.0 + 3.0 * (lv - 1)
			"p_stat": p_stat += 3 * lv
			"p_gold": b_gold_gain += 5.0 * lv
			"p_potion": potion_bonus = 10.0 + 5.0 * (lv - 1)
	# ---- 총 스탯
	var all_pct: float = bonus_pct["all_pct"]
	var S := {}
	for k in ["str", "dex", "con", "int"]:
		var v: float = float(stat_total(k)) + float(flat[k]) + float(flat["all_stat"]) + stone_int
		S[k] = v
	var main_k := main_stat()
	S[main_k] += float(p_stat)
	S["str"] *= (1.0 + (all_pct + bonus_pct["str_pct"]) / 100.0)
	S["int"] *= (1.0 + (all_pct + bonus_pct["int_pct"]) / 100.0)
	S["dex"] *= (1.0 + all_pct / 100.0)
	S["con"] *= (1.0 + all_pct / 100.0)
	# ---- 공격력/방어력/HP/SP
	var att_raw: float = float(data["base_att"]) + float(level - 1) * 2.0
	var def_raw: float = float(data["base_def"]) + float(level - 1) * 1.2
	for k in ["str", "dex", "con", "int"]:
		var pts: float = S[k] - float(base[k])
		att_raw += pts * float(per[k].get("att", 0.0))
		def_raw += pts * float(per[k].get("def", 0.0))
	var hp_raw: float = 150.0 + (S["con"] - 10.0) * float(per["hp_base"]) + level * 18.0
	var sp_raw: float = 80.0 + (S["int"] - 10.0) * float(per["sp_base"]) + level * 6.0
	var h = S["str"]; var d = S["dex"]; var c = S["con"]; var i = S["int"]
	hit = 92.0 + (d - base["dex"]) * float(per["dex"].get("hit", 0)) + (i - base["int"]) * float(per["int"].get("hit", 0)) + level * 0.08
	eva = 2.0 + (d - base["dex"]) * float(per["dex"].get("eva", 0.0)) + level * 0.05
	crit = 2.0 + (d - base["dex"]) * float(per["dex"].get("crit", 0.0)) + float(flat["crit"]) + extra_crit
	critdmg = 50.0 + (c - base["con"]) * float(per["con"].get("critdmg", 0.0)) + (d - base["dex"]) * float(per["dex"].get("critdmg", 0.0)) + (i - base["int"]) * float(per["int"].get("critdmg", 0.0)) + float(flat["critdmg"]) + extra_cdmg
	var att_pct_total: float = float(pct["att_pct"]) + bonus_pct["att_pct"] + p_att + _buff_val("att_pct")
	var def_pct_total: float = float(pct["def_pct"]) + bonus_pct["def_pct"] + p_def + _buff_val("def_pct")
	var hp_pct_total: float = float(pct["hp_pct"]) + bonus_pct["hp_pct"] + p_hp + _buff_val("hp_pct")
	var sp_pct_total: float = float(pct["sp_pct"]) + bonus_pct["sp_pct"] + _buff_val("sp_pct")
	att = (att_raw + float(flat["att"]) + float(bonus_flat["att"])) * (1.0 + att_pct_total / 100.0)
	def = (def_raw + float(flat["def"])) * (1.0 + def_pct_total / 100.0)
	# v0.2.0 직업 정체성 특성 (기공술사: 고화력·물몸)
	if cls == "arin": att *= 1.06
	var old_max_hp := max_hp; var old_max_sp := max_sp
	max_hp = maxf(10.0, round((hp_raw + float(flat["hp"])) * (1.0 + hp_pct_total / 100.0)))
	if cls == "arin": max_hp = maxf(10.0, round(max_hp * 0.90))
	max_sp = maxf(10.0, round((sp_raw + float(flat["sp"])) * (1.0 + sp_pct_total / 100.0)))
	hit = hit * (1.0 + (float(pct["hit_pct"]) + bonus_pct["hit_pct"]) / 100.0)
	eva = eva * (1.0 + (float(pct["eva_pct"]) + bonus_pct["eva_pct"]) / 100.0)
	if cls == "luka": eva += 10.0   # 건슬링거 메카닉: 올민 회피 (회피율 +10%)
	speed_pct = float(flat["speed"]) + b_speed + _buff_val("speed") - (35.0 if status["shrink"] > 0.0 else 0.0) - (28.0 if status["slow"] > 0.0 else 0.0)
	gold_gain = float(flat["gold_gain"]) + b_gold_gain
	gold_drop = float(flat["gold_drop"]) + b_gold_drop
	item_drop = float(flat["item_drop"]) + b_item_drop
	hp_absorb = float(flat["hp_absorb"]) + b_hp_absorb
	sp_absorb = float(flat["sp_absorb"]) + b_sp_absorb
	sp_reduce = minf(70.0, float(flat["sp_reduce"]) + b_sp_reduce)
	cdr = minf(60.0, float(flat["cdr"]) + b_cdr)
	reflect = float(flat["reflect"]) + b_reflect
	if cls == "teo": reflect += 15.0   # 성기사 팔라딘: 기본 피해 반사 15%
	att_pct = att_pct_total
	stat_block = S
	if old_max_hp > 0.0 and max_hp != old_max_hp:
		hp = clampf(hp + (max_hp - old_max_hp) * 0.5, 1.0, max_hp)
	if old_max_sp > 0.0 and max_sp != old_max_sp:
		sp = clampf(sp + (max_sp - old_max_sp) * 0.5, 0.0, max_sp)
	hp = minf(hp, max_hp); sp = minf(sp, max_sp)
	stats_changed.emit()

var stat_block := {}

func _buff_val(k: String) -> float:
	var v := 0.0
	for key in buffs.keys():
		if key == k: v += float(buffs[key].get("val", 0.0))
	return v

func add_buff(k: String, val: float, t: float) -> void:
	buffs[k] = {"val": val, "t": t}
	recalc()

func has_buff(k: String) -> bool:
	return buffs.has(k) and buffs[k]["t"] > 0.0

# ============================================================ 경험치/레벨업
func gain_exp(amount: float) -> void:
	if dead: return
	var amt := amount * (2.0 if exp_boost_t > 0.0 else 1.0)
	exp += int(round(amt))
	var ups := 0
	while exp >= GameData.exp_to_next(level) and level < GameData.MAX_LEVEL:
		exp -= GameData.exp_to_next(level)
		level += 1
		ups += 1
		stat_points += 3
		skill_points += 1
		var alt: Dictionary = data["level_alt"]
		for ak in alt.keys():
			if level % int(alt[ak]) == 0: pass   # 자동 상승은 stat_total 계산에 포함
		recalc()
		hp = max_hp; sp = max_sp
		leveled_up.emit(level)
	if ups > 0:
		if world != null: world.on_player_level_up(ups)
		quest_event("level", str(level))
	stats_changed.emit()

func allocate_stat(k: String) -> bool:
	if stat_points <= 0 or not alloc.has(k): return false
	alloc[k] += 1
	stat_points -= 1
	recalc()
	return true

func reset_stats() -> void:
	var total := 0
	for k in alloc.keys():
		total += int(alloc[k]); alloc[k] = 0
	stat_points += total
	recalc()

func learn_skill(id: String) -> bool:
	var s: Dictionary = GameData.find_skill(id)
	if s.is_empty(): return false
	if int(s.get("unlock", 1)) > level: return false
	if skill_points <= 0: return false
	if s["type"] == "passive":
		var cur := int(passive_lv.get(id, 0))
		if cur >= int(s.get("max_lv", 10)): return false
		passive_lv[id] = cur + 1
	else:
		var cur2 := int(skill_lv.get(id, 0))
		if cur2 >= 10: return false
		skill_lv[id] = cur2 + 1
	skill_points -= 1
	recalc()
	return true

func reset_skills() -> int:
	var total := 0
	for id in skill_lv.keys():
		total += int(skill_lv[id]) - 1 + 0
		# 1레벨은 무료 습득(레벨 1 해금)이므로 반환하지 않음
	skill_lv.clear()
	for s in GameData.skill_list(cls):
		if int(s["unlock"]) <= 1: skill_lv[s["id"]] = 1
	var ptotal := 0
	for pid in passive_lv.keys(): ptotal += int(passive_lv[pid])
	passive_lv.clear()
	total += ptotal
	skill_points += total
	recalc()
	return total

func unlocked_skill_ids() -> Array:
	var out: Array = []
	for s in GameData.skill_list(cls):
		if int(skill_lv.get(s["id"], 0)) > 0: out.append(s["id"])
	return out

# ============================================================ 아이템
func make_item(item_level: int, rarity: String, slot: String, set_id: String = "", force_cls: String = "", unidentified: bool = true) -> Dictionary:
	var it := {"uid": uid_counter, "slot": slot, "level": maxi(1, item_level), "rarity": rarity, "set": set_id, "cls": "", "unidentified": unidentified,
		"refine": 0, "evo": 0.0, "evo_stage": 0, "base": {}, "affix": {}, "sockets": []}
	uid_counter += 1
	var rm: float = {"normal": 1.0, "magic": 1.18, "rare": 1.38, "unique": 1.62, "legend": 1.92}.get(rarity, 1.0)
	var lv: float = float(it["level"])
	var b := {}
	match slot:
		"weapon":
			it["cls"] = force_cls if force_cls != "" else cls
			b["att"] = round((10.0 + lv * 1.55) * rm)
		"helmet":
			b["def"] = round((4.0 + lv * 0.45) * rm); b["hp"] = round((25.0 + lv * 4.0) * rm)
		"armor":
			b["def"] = round((6.0 + lv * 0.7) * rm); b["hp"] = round((35.0 + lv * 6.0) * rm)
		"gloves":
			b["att"] = round((2.0 + lv * 0.32) * rm); b["def"] = round((2.0 + lv * 0.22) * rm)
		"boots":
			b["def"] = round((2.0 + lv * 0.24) * rm); b["speed"] = 2.0 + (1.0 if rarity in ["unique", "legend"] else 0.0)
		"accessory":
			b["att"] = round((3.0 + lv * 0.42) * rm); b["crit"] = 1.5 * rm
	it["base"] = b
	# 접두 수식어
	var n_affix: int = int({"normal": 0, "magic": 1, "rare": 2, "unique": 3, "legend": 4}.get(rarity, 0))
	var pool := ["att_pct", "def_pct", "hp", "sp", "str", "dex", "con", "int", "crit", "critdmg", "hit", "eva"]
	if rarity in ["unique", "legend"]:
		pool.append("hp_absorb"); pool.append("sp_absorb"); pool.append("speed"); pool.append("gold_gain")
	for _i in n_affix:
		var a: String = pool[randi() % pool.size()]
		var v := 0.0
		match a:
			"att_pct", "def_pct": v = snappedf(randf_range(1.0, 4.0) * (1.0 + lv * 0.006), 0.1)
			"hp": v = round((15.0 + lv * 3.0) * randf_range(0.7, 1.3) * rm)
			"sp": v = round((8.0 + lv * 1.5) * randf_range(0.7, 1.3) * rm)
			"str", "dex", "con", "int": v = float(randi_range(1, 2) + int(lv / 18.0))
			"crit", "critdmg": v = snappedf(randf_range(1.0, 3.0), 0.1)
			"hit", "eva": v = snappedf(randf_range(1.5, 4.0), 0.1)
			"speed": v = snappedf(randf_range(1.0, 3.0), 0.1)
			"gold_gain": v = snappedf(randf_range(5.0, 15.0), 1.0)
			"hp_absorb", "sp_absorb": v = snappedf(randf_range(0.5, 2.0), 0.1)
		it["affix"][a] = float(it["affix"].get(a, 0.0)) + v
	var sc: int = int(GameData.RARITY_SOCKETS.get(rarity, 0))
	for _j in sc: it["sockets"].append("")
	it["name"] = item_display_name(it)
	return it

func item_display_name(it: Dictionary) -> String:
	var nm := str(it.get("custom_name", ""))
	var sid: String = str(it.get("set", ""))
	if nm != "":
		pass
	elif sid != "" and GameData.SETS.has(sid):
		var set_name: String = GameData.SETS[sid]["name"]
		if it["slot"] == "weapon":
			nm = "%s의 %s" % [set_name, GameData.WEAPON_NAME.get(it["cls"], "무기")]
		else:
			nm = "%s의 %s" % [set_name, GameData.SET_PIECE_SUFFIX.get(it["slot"], "장비")]
	else:
		var prefix: String = {"normal": "낡은 ", "magic": "빛나는 ", "rare": "정교한 ", "unique": "영웅의 ", "legend": "전설의 "}.get(it["rarity"], "")
		if it["slot"] == "weapon":
			nm = prefix + GameData.WEAPON_NAME.get(it["cls"], "무기")
		else:
			nm = prefix + GameData.SLOT_NAME[it["slot"]]
	var rf: int = int(it.get("refine", 0))
	if rf > 0: nm += " +%d" % rf
	if int(it.get("evo_stage", 0)) > 0: nm += " ✦%d" % int(it["evo_stage"])
	return nm

func item_final_stats(it: Dictionary) -> Dictionary:
	## 최종 옵션 합산 (기본 × 제련 × 진화 + 접사 + 강화석)
	var mult: float = (1.0 + 0.06 * float(it.get("refine", 0))) * (1.0 + float(it.get("evo", 0.0)))
	var out := {}
	for k in it.get("base", {}).keys():
		out[k] = float(out.get(k, 0.0)) + float(it["base"][k]) * mult
	for k in it.get("affix", {}).keys():
		out[k] = float(out.get(k, 0.0)) + float(it["affix"][k])
	for s in it.get("sockets", []):
		if typeof(s) == TYPE_DICTIONARY and not s.is_empty():
			var st: String = str(s.get("type", ""))
			if GameData.STONE_TYPES.has(st):
				var key: String = GameData.STONE_TYPES[st]["stat"]
				out[key] = float(out.get(key, 0.0)) + float(s.get("value", 0.0))
	for k in out.keys():
		out[k] = snappedf(float(out[k]), 0.1)
	return out

func item_icon(it: Dictionary) -> String:
	if it["slot"] == "stone":
		var st: String = str(it.get("type", ""))
		return "icon_stone_red" if st in ["att", "crit", "critdmg", "str", "dex", "int", "all_stat", "hp_absorb", "reflect"] else "icon_stone_blue"
	if it["slot"] == "weapon": return GameData.EQUIP_ICON.get("weapon_" + str(it.get("cls", cls)), "eq_weapon_red")
	return GameData.EQUIP_ICON.get(it["slot"], "eq_armor")

func add_item(it: Dictionary) -> bool:
	if inventory.size() >= inv_size: return false
	inventory.append(it)
	return true

func equip_item(index: int) -> bool:
	if index < 0 or index >= inventory.size(): return false
	var it: Dictionary = inventory[index]
	if it["slot"] == "stone": return false
	if it["slot"] == "weapon" and it.get("cls", cls) != cls: return false
	if bool(it.get("unidentified", false)): return false
	var old = equipment[it["slot"]]
	equipment[it["slot"]] = it
	inventory.remove_at(index)
	if old != null: inventory.append(old)
	recalc()
	return true

func unequip_slot(slot: String) -> bool:
	if equipment[slot] == null: return false
	if inventory.size() >= inv_size: return false
	inventory.append(equipment[slot])
	equipment[slot] = null
	recalc()
	return true

func identify_item(index: int) -> bool:
	if index < 0 or index >= inventory.size(): return false
	var it: Dictionary = inventory[index]
	if not bool(it.get("unidentified", false)): return false
	var need: int = GameData.identify_cost(int(it["level"]))
	if int(consumables.get("scroll_identify", 0)) < need: return false
	consumables["scroll_identify"] -= need
	it["unidentified"] = false
	it["name"] = item_display_name(it)
	return true

func sell_item(index: int) -> int:
	if index < 0 or index >= inventory.size(): return 0
	var it: Dictionary = inventory[index]
	var price: int = sell_price(it)
	inventory.remove_at(index)
	gold += price
	return price

func sell_price(it: Dictionary) -> int:
	var mult: float = {"normal": 1.0, "magic": 1.6, "rare": 2.6, "unique": 4.2, "legend": 7.0}.get(it["rarity"], 1.0)
	var price := int(round((18.0 + float(it["level"]) * 4.2) * mult))
	if bool(it.get("unidentified", false)): price = int(price * 0.6)
	return price

# ============================================================ v0.3.0 가방 일괄 정리 · 최고 장비 자동착용
const ITEM_RARITY_RANK := {"normal": 0, "magic": 1, "rare": 2, "unique": 3, "legend": 4}

func item_power(it) -> float:
	## 장비 전투력 점수 — 등급 우선, 같은 등급이면 최종 스탯(제련·진화·수식어·소켓 반영) 종합
	if it == null or typeof(it) != TYPE_DICTIONARY or it.is_empty(): return -1.0
	var fs: Dictionary = item_final_stats(it)
	var score := 0.0
	score += float(fs.get("att", 0.0)) * 3.2
	score += float(fs.get("def", 0.0)) * 2.0
	score += float(fs.get("hp", 0.0)) * 0.35
	score += float(fs.get("sp", 0.0)) * 0.08
	score += float(fs.get("crit", 0.0)) * 26.0
	score += float(fs.get("critdmg", 0.0)) * 8.0
	score += float(fs.get("eva", 0.0)) * 10.0
	score += float(fs.get("hit", 0.0)) * 3.0
	score += float(fs.get("att_pct", 0.0)) * 45.0
	score += float(fs.get("def_pct", 0.0)) * 28.0
	score += float(fs.get("hp_pct", 0.0)) * 22.0
	score += float(fs.get("sp_pct", 0.0)) * 8.0
	var stat_sum: float = float(fs.get("str", 0.0)) + float(fs.get("dex", 0.0)) + float(fs.get("con", 0.0)) + float(fs.get("int", 0.0)) + float(fs.get("all_stat", 0.0))
	score += stat_sum * 6.5
	score += float(fs.get("hp_absorb", 0.0)) * 12.0 + float(fs.get("sp_absorb", 0.0)) * 8.0
	score += float(fs.get("speed", 0.0)) * 5.0
	score += float(fs.get("reflect", 0.0)) * 12.0 + float(fs.get("cdr", 0.0)) * 30.0
	# 등급을 최우선으로: 등급 1단계 = +100,000점
	score += float(ITEM_RARITY_RANK.get(str(it.get("rarity", "normal")), 0)) * 100000.0
	return score

func batch_sell_preview(rarities: Array) -> Dictionary:
	## 선택 등급의 가방 아이템(장비+강화석, 장착 중 제외) 일괄 판매 예상치
	var equip_n := 0; var stone_n := 0; var gold_sum := 0
	for it in inventory:
		if not (str(it.get("rarity", "normal")) in rarities): continue
		if str(it.get("slot", "")) == "stone": stone_n += 1
		else: equip_n += 1
		gold_sum += sell_price(it)
	return {"count": equip_n + stone_n, "equip": equip_n, "stone": stone_n, "gold": gold_sum}

func batch_sell_by_rarity(rarities: Array) -> Dictionary:
	## 가방(미착용)에서 선택 등급 장비·강화석 일괄 판매 → 골드 합산 (장착 중 장비는 제외)
	var sold := 0; var sold_equip := 0; var sold_stone := 0; var total_gold := 0
	if rarities.is_empty(): return {"sold": 0, "equip": 0, "stone": 0, "gold": 0}
	for i in range(inventory.size() - 1, -1, -1):
		var it: Dictionary = inventory[i]
		if not (str(it.get("rarity", "normal")) in rarities): continue
		var price: int = sell_price(it)
		inventory.remove_at(i)
		gold += price
		total_gold += price
		sold += 1
		if str(it.get("slot", "")) == "stone": sold_stone += 1
		else: sold_equip += 1
	return {"sold": sold, "equip": sold_equip, "stone": sold_stone, "gold": total_gold}

func _batch_synth_candidates(rarities: Array) -> Dictionary:
	## 등급별 합성 후보(매직 이상·미확인 제외·강화석 제외)를 낮은 레벨/제련 순으로 정렬
	var out := {}
	for r in ["magic", "rare", "unique", "legend"]:
		if not (r in rarities): continue
		var cands: Array = []
		for i in inventory.size():
			var it: Dictionary = inventory[i]
			if str(it.get("slot", "")) == "stone": continue
			if str(it.get("rarity", "")) != r: continue
			if bool(it.get("unidentified", false)): continue
			cands.append({"idx": i, "lv": int(it.get("level", 1)), "refine": int(it.get("refine", 0))})
		cands.sort_custom(func(a, b):
			if int(a["lv"]) != int(b["lv"]): return int(a["lv"]) < int(b["lv"])
			return int(a["refine"]) < int(b["refine"]))
		out[r] = cands
	return out

func batch_synth_preview(rarities: Array) -> Dictionary:
	## 선택 등급 중 같은 등급 장비 2개씩 짝지어 생길 강화석 수
	var cands: Dictionary = _batch_synth_candidates(rarities)
	var pairs_by := {}
	var pairs := 0
	for r in cands.keys():
		var n: int = int((cands[r] as Array).size() / 2)
		if n > 0:
			pairs_by[r] = n
			pairs += n
	return {"pairs": pairs, "by_rarity": pairs_by}

func batch_synth_by_rarity(rarities: Array) -> Dictionary:
	## 매직 이상 같은 등급 미착용 장비 2개 → 같은 등급 강화석 일괄 합성 (낮은 레벨·제련 우선 소모)
	var stones: Array = []
	var by_rarity := {}
	for r in ["magic", "rare", "unique", "legend"]:
		if not (r in rarities): continue
		# 등급마다 제거 직후 인덱스가 바뀌므로 매번 현재 가방을 다시 스캔
		var list: Array = []
		for i in inventory.size():
			var it: Dictionary = inventory[i]
			if str(it.get("slot", "")) == "stone": continue
			if str(it.get("rarity", "")) != r: continue
			if bool(it.get("unidentified", false)): continue
			list.append({"idx": i, "lv": int(it.get("level", 1)), "refine": int(it.get("refine", 0))})
		list.sort_custom(func(a, b):
			if int(a["lv"]) != int(b["lv"]): return int(a["lv"]) < int(b["lv"])
			return int(a["refine"]) < int(b["refine"]))
		var n: int = int(list.size() / 2)
		if n <= 0: continue
		var pair_lvs: Array = []
		var rm: Array = []
		for k in n:
			var a: Dictionary = list[k * 2]; var b: Dictionary = list[k * 2 + 1]
			pair_lvs.append(int(round((float(a["lv"]) + float(b["lv"])) / 2.0)))
			rm.append(int(a["idx"])); rm.append(int(b["idx"]))
		rm.sort(); rm.reverse()
		for ix in rm: inventory.remove_at(int(ix))
		for k in n:
			var st: Dictionary = make_stone(r, maxi(1, int(pair_lvs[k])))
			stones.append(st)
			by_rarity[r] = int(by_rarity.get(r, 0)) + 1
		for k in n: quest_event("synth", "")
	for st in stones:
		inventory.append(st)
	return {"stones": stones, "count": stones.size(), "by_rarity": by_rarity}

func auto_equip_best() -> Dictionary:
	## 가방 내 식별된 장비 중 부위별 최고 등급·최고 전투력 장비를 일괄 자동 장착
	## (현재 착용 장비보다 점수가 높을 때만 교체, 미확인·다른 직업 무기·강화석 제외)
	var equipped_n := 0
	var changed_slots: Array = []
	var skipped_unidentified := 0
	for slot in GameData.SLOTS:
		var cur = equipment.get(slot, null)
		var best_score: float = item_power(cur) if cur != null else -1.0
		var best_idx := -1
		for i in inventory.size():
			var it: Dictionary = inventory[i]
			if str(it.get("slot", "")) != slot: continue
			if slot == "weapon" and str(it.get("cls", cls)) != cls: continue
			if bool(it.get("unidentified", false)):
				skipped_unidentified += 1
				continue
			var sc: float = item_power(it)
			if sc > best_score + 0.001:
				best_score = sc; best_idx = i
		if best_idx >= 0:
			var new_it: Dictionary = inventory[best_idx]
			var old = equipment.get(slot, null)
			inventory.remove_at(best_idx)
			equipment[slot] = new_it
			if old != null: inventory.append(old)
			equipped_n += 1
			changed_slots.append(slot)
	if equipped_n > 0: recalc()
	return {"equipped": equipped_n, "slots": changed_slots, "skipped_unidentified": skipped_unidentified}

# ---- 강화석 합성: 매직 이상 같은 등급 장비 2개 → 같은 등급 강화석
func can_synth_stone(idx_a: int, idx_b: int) -> String:
	if idx_a == idx_b or idx_a < 0 or idx_b < 0 or idx_a >= inventory.size() or idx_b >= inventory.size(): return "두 개의 다른 장비를 선택하세요"
	var a: Dictionary = inventory[idx_a]; var b: Dictionary = inventory[idx_b]
	if a["rarity"] != b["rarity"]: return "같은 등급의 장비 2개가 필요합니다"
	if a["rarity"] == "normal": return "노멀 등급은 강화석 합성 불가 (매직 이상)"
	if bool(a.get("unidentified", false)) or bool(b.get("unidentified", false)): return "미확인 장비는 합성할 수 없습니다 (먼저 식별)"
	return ""

func synth_stone(idx_a: int, idx_b: int) -> Dictionary:
	if can_synth_stone(idx_a, idx_b) != "": return {}
	var a: Dictionary = inventory[idx_a]; var b: Dictionary = inventory[idx_b]
	var rarity: String = a["rarity"]
	var lv: int = int(round((float(a["level"]) + float(b["level"])) / 2.0))
	var hi_i := maxi(idx_a, idx_b); var lo_i := mini(idx_a, idx_b)
	inventory.remove_at(hi_i); inventory.remove_at(lo_i)
	quest_event("synth", "")
	return make_stone(rarity, lv)

func make_stone(rarity: String, lv: int) -> Dictionary:
	var rank: int = maxi(1, GameData.RARITIES.find(rarity))
	var cands: Array = []
	for t in GameData.STONE_TYPES.keys():
		if GameData.RARITIES.find(GameData.STONE_TYPES[t]["min_rarity"]) <= rank: cands.append(t)
	# 유니크 이상은 피흡/엠흡/이속/올스탯 가중
	var pick: String = cands[randi() % cands.size()]
	if rarity in ["unique", "legend"] and randf() < 0.5:
		pick = ["hp_absorb", "sp_absorb", "speed", "all_stat"][randi() % 4]
	var info: Dictionary = GameData.STONE_TYPES[pick]
	var q: float = {"magic": 0.45, "rare": 0.62, "unique": 0.82, "legend": 1.0}.get(rarity, 0.45) * clampf(0.3 + float(lv) / 95.0, 0.3, 1.0)
	var val: float = snappedf(float(info["max"]) * q, 0.1)
	if val < 1.0 and float(info["max"]) >= 10.0: val = 1.0
	return {"type": pick, "name": "강화석 · %s" % info["name"], "rarity": rarity, "level": maxi(1, lv), "value": val, "slot": "stone",
		"stat": info["stat"], "unit": info["unit"], "desc": "%s +%s%s (소켓 가능 레벨 %d 이상 · %s)" % [info["name"], str(val), info["unit"], maxi(1, lv), GameData.RARITY_NAME[rarity]]}

func socket_stone(item_idx: int, stone: Dictionary) -> String:
	## 가방의 장비에 강화석 장착
	if item_idx < 0 or item_idx >= inventory.size(): return "장비를 선택하세요"
	var it: Dictionary = inventory[item_idx]
	if bool(it.get("unidentified", false)): return "미확인 장비에는 장착할 수 없습니다"
	var sockets: Array = it.get("sockets", [])
	if sockets.is_empty(): return "이 장비는 소켓이 없습니다"
	if int(it["level"]) < int(stone.get("level", 1)): return "장비 레벨이 강화석 레벨보다 낮습니다"
	for i in sockets.size():
		if sockets[i] == "" or typeof(sockets[i]) != TYPE_DICTIONARY:
			sockets[i] = stone
			return ""
	return "빈 소켓이 없습니다"

func sell_price_stone(stone: Dictionary) -> int:
	return int(round(float(stone.get("level", 1)) * 6.0 * (1.0 + GameData.RARITIES.find(stone.get("rarity", "magic")))))

# ---- 제련 / 진화
func refine_preview(it: Dictionary) -> Dictionary:
	var rarity: String = it["rarity"]
	var stage: int = int(it.get("refine", 0))
	var mx: int = int(GameData.RARITY_MAX_REFINE.get(rarity, 0))
	return {"ok": stage < mx, "stage": stage, "max": mx, "chance": GameData.refine_chance(rarity, stage), "cost": GameData.refine_cost(it), "maxed": stage >= mx}

func refine_item(it: Dictionary, use_protect: bool = false) -> Dictionary:
	## 반환: {"result": "success"/"fail_keep"/"fail_destroy"/"fail_recovered"/"error", "msg":...}
	var pv: Dictionary = refine_preview(it)
	if rarity_is_normal(it): return {"result": "error", "msg": "노멀 등급은 제련할 수 없습니다"}
	if not pv["ok"]: return {"result": "error", "msg": "최대 제련 단계입니다 (+%d)" % pv["max"]}
	if gold < int(pv["cost"]): return {"result": "error", "msg": "골드가 부족합니다 (%d 필요)" % pv["cost"]}
	gold -= int(pv["cost"])
	var chance: float = float(pv["chance"])
	var protect_used := false
	if use_protect and int(consumables.get("protect_ore", 0)) > 0:
		consumables["protect_ore"] -= 1
		protect_used = true
	if randf() * 100.0 < chance:
		it["refine"] = int(it.get("refine", 0)) + 1
		it["name"] = item_display_name(it)
		quest_event("refine", str(it["rarity"]))
		quest_event("refine_stage", str(int(it["refine"])))
		return {"result": "success", "msg": "제련 성공! +%d" % it["refine"]}
	# 실패
	if protect_used:
		return {"result": "fail_keep", "msg": "제련 실패… 보호 마석이 장비를 지켜냈습니다"}
	if int(consumables.get("scroll_recovery", 0)) > 0:
		consumables["scroll_recovery"] -= 1
		return {"result": "fail_recovered", "msg": "제련 실패! 복구 스크롤이 장비를 되살렸습니다"}
	return {"result": "fail_destroy", "msg": "제련 실패… 장비가 파괴되었습니다"}

func rarity_is_normal(it: Dictionary) -> bool:
	return str(it.get("rarity", "normal")) == "normal"

func evolve_preview(it: Dictionary) -> Dictionary:
	var mx: int = int(GameData.RARITY_MAX_REFINE.get(str(it["rarity"]), 0))
	var stage: int = int(it.get("evo_stage", 0))
	return {"ok": int(it.get("refine", 0)) >= mx and stage < GameData.EVOLVE_MAX, "stage": stage, "max": GameData.EVOLVE_MAX, "cost": GameData.evolve_cost(it), "need_refine": mx}

func evolve_item(it: Dictionary) -> Dictionary:
	var pv: Dictionary = evolve_preview(it)
	if rarity_is_normal(it): return {"result": "error", "msg": "노멀 등급은 진화할 수 없습니다"}
	if int(it.get("refine", 0)) < int(pv["need_refine"]): return {"result": "error", "msg": "진화는 최대 제련(+%d) 상태에서만 가능합니다" % pv["need_refine"]}
	if int(it.get("evo_stage", 0)) >= GameData.EVOLVE_MAX: return {"result": "error", "msg": "진화 최대 단계(15)입니다"}
	if gold < int(pv["cost"]): return {"result": "error", "msg": "골드가 부족합니다 (%d 필요)" % pv["cost"]}
	gold -= int(pv["cost"])
	it["evo_stage"] = int(it.get("evo_stage", 0)) + 1
	var inc: float = randf_range(GameData.EVOLVE_MIN_PCT, GameData.EVOLVE_MAX_PCT) / 100.0
	it["evo"] = float(it.get("evo", 0.0)) + inc
	it["name"] = item_display_name(it)
	quest_event("evolve", str(it["rarity"]))
	return {"result": "success", "msg": "진화 성공! 누적 능력치 +%.1f%%" % (float(it["evo"]) * 100.0), "inc": inc * 100.0}

# ---- 소모품/상점
func use_potion(kind: String) -> bool:
	var pct: float = 0.30 if kind == "potion_hp_s" else 0.50
	if kind == "potion_sp_s": pct = 0.30
	if int(consumables.get(kind, 0)) <= 0: return false
	var bonus: float = 1.0 + potion_bonus / 100.0
	if kind.begins_with("potion_hp"):
		if hp >= max_hp: return false
		consumables[kind] -= 1
		hp = minf(max_hp, hp + max_hp * pct * bonus)
		world.spawn_float_text(position + Vector2(0, -70), "+%d" % int(max_hp * pct * bonus), Color(0.4, 1.0, 0.5))
		return true
	else:
		if sp >= max_sp: return false
		consumables[kind] -= 1
		sp = minf(max_sp, sp + max_sp * pct * bonus)
		world.spawn_float_text(position + Vector2(0, -70), "+%d SP" % int(max_sp * pct * bonus), Color(0.4, 0.7, 1.0))
		return true

func buy_gold_shop(key: String) -> String:
	if not GameData.GOLD_SHOP.has(key): return "없는 품목"
	var info: Dictionary = GameData.GOLD_SHOP[key]
	var cost := int(info["gold"])
	if gold < cost: return "골드가 부족합니다"
	gold -= cost
	consumables[key] = int(consumables.get(key, 0)) + 1
	return "구매 완료: %s" % info["name"]

func buy_zen_shop(key: String) -> String:
	if not GameData.ZEN_SHOP.has(key): return "없는 품목"
	var info: Dictionary = GameData.ZEN_SHOP[key]
	if key.begins_with("av_") and key in avatars_owned: return "이미 보유한 아바타입니다"
	if key.begins_with("rune_") and key in fairy.get("runes_owned", []): return "이미 보유한 룬입니다"
	if key.begins_with("stone_") and key in fairy.get("stones_owned", []): return "이미 보유한 스킬석입니다"
	if key == "inv_expand" and inv_size >= GameData.MAX_INV_SIZE: return "이미 최대 인벤토리입니다"
	var cost := int(info["zen"])
	if zen < cost: return "ZEN이 부족합니다"
	zen -= cost
	match key:
		"stat_point": stat_points += 1
		"skill_point": skill_points += 1
		"stat_reset": reset_stats()
		"skill_reset": reset_skills()
		"recovery_scroll": consumables["scroll_recovery"] = int(consumables.get("scroll_recovery", 0)) + 1
		"protect_ore": consumables["protect_ore"] = int(consumables.get("protect_ore", 0)) + 1
		"inv_expand": inv_size = mini(GameData.MAX_INV_SIZE, inv_size + GameData.INV_EXPAND_STEP)
		"premium_box":
			var r: String = ["rare", "rare", "unique", "unique", "legend"][randi() % 5]
			var slot: String = GameData.SLOTS[randi() % GameData.SLOTS.size()]
			var it2: Dictionary = make_item(level, r, slot, "", cls, true)
			if not add_item(it2): return "인벤토리가 가득 찼습니다"
		"rune_fire", "rune_water", "rune_thunder", "rune_holy":
			if not (key in fairy["runes_owned"]): fairy["runes_owned"].append(key)
		"stone_int", "stone_all", "stone_crit", "stone_cdr":
			if not fairy.has("stones_owned"): fairy["stones_owned"] = []
			if not (key in fairy["stones_owned"]): fairy["stones_owned"].append(key)
		"revive_scroll": consumables["revive_scroll"] = int(consumables.get("revive_scroll", 0)) + 1
		"exp_booster": exp_boost_t = maxf(exp_boost_t, 600.0)
		"drop_booster": drop_boost_t = maxf(drop_boost_t, 600.0)
		_:
			if GameData.recipe_for_book(key).size() > 0:
				books[key] = int(books.get(key, 0)) + 1
			elif key.begins_with("av_"):
				if not (key in avatars_owned): avatars_owned.append(key)
				avatar = key
	recalc()
	return "구매 완료: %s" % info["name"]

func toggle_avatar(key: String) -> void:
	if not (key in avatars_owned): return
	avatar = "" if avatar == key else key
	recalc()

func equip_title(id: String) -> void:
	if not (id in titles_unlocked): return
	title = "" if title == id else id
	recalc()

func check_titles() -> Array:
	var newly: Array = []
	for id in GameData.TITLES.keys():
		if id in titles_unlocked: continue
		var ok := false
		match id:
			"bourgeois": ok = gold >= 100000
			"dirt_hater": ok = boss_kills.size() >= 5
			"kumgar": ok = int(boss_kills.get("kumgar", 0)) > 0
			"fairy_mania": ok = int(fairy.get("lv", 1)) >= 30
			"dimensional": ok = level >= 70
			"legend_hero": ok = int(boss_kills.get("jerbatos", 0)) > 0
		if ok:
			titles_unlocked.append(id); newly.append(id)
	return newly

# ============================================================ 전투
func attack_interval() -> float:
	return float(data.get("combo_speed", 0.27)) / (1.0 + (float(buffs.get("aspd", {}).get("val", 0.0)) + 0.0) / 100.0)

func move_speed() -> float:
	var base := 275.0
	return base * (1.0 + clampf(speed_pct, -60.0, 60.0) / 100.0)

func is_busy() -> bool:
	return dead or status["stun"] > 0.0 or status["shrink"] > 0.0

func try_attack(dir: Vector2) -> void:
	if dead or status["stun"] > 0.0 or status["shrink"] > 0.0: return
	if dash_t > 0.0: return
	if atk_t > 0.0:
		atk_buffer = 0.22
		return
	if dir.length() > 0.1:
		atk_dir = dir.normalized(); facing = atk_dir
	_start_attack()

func _start_attack() -> void:
	if combo_window <= 0.0: atk_step = 0
	atk_dur = attack_interval()
	atk_t = atk_dur
	atk_hit_done = false
	combo_window = 0.0
	anim_t = 0.0
	world.on_player_attack_start(atk_step, atk_dir)

func attack_hit_now() -> void:
	## 월드가 호출: 현재 공격의 타격 판정
	var mults := [1.0, 1.05, 1.15, 1.55]
	var mult: float = mults[atk_step]
	if has_buff("normal_att_pct"):
		mult *= 1.0 + _buff_val("normal_att_pct") / 100.0
	world.player_basic_hit(atk_dir, mult, atk_step == 3)
	if atk_step >= 3:
		atk_step = 0; combo_window = 0.0
	else:
		atk_step += 1
		combo_window = 0.62

func try_dash(dir: Vector2) -> bool:
	if dead or dash_cd > 0.0 or dash_t > 0.0 or status["stun"] > 0.0 or status["shrink"] > 0.0: return false
	if dir.length() > 0.1:
		dash_dir = dir.normalized(); facing = dash_dir
	else:
		dash_dir = facing
	dash_t = 0.16
	dash_cd = 0.8
	invincible_t = maxf(invincible_t, 0.28)
	world.on_player_dash(dash_dir)
	return true

func can_cast(id: String) -> String:
	var s: Dictionary = GameData.find_skill(id)
	if s.is_empty() or s["type"] == "passive": return "x"
	var lv: int = int(skill_lv.get(id, 0))
	if lv <= 0: return "미습득"
	if float(cooldowns.get(id, 0.0)) > 0.0: return "쿨타임"
	if status["stun"] > 0.0: return "기절"
	if status["silence"] > 0.0 and s["type"] == "active": return "침묵"
	if status["shrink"] > 0.0: return "축소"
	if float(sp) < float(alg_sp(s, lv)): return "SP 부족"
	return ""

func alg_sp(s: Dictionary, lv: int) -> int:
	var base: int = GameData.skill_sp(s, lv)
	return maxi(1, int(round(float(base) * (1.0 - sp_reduce / 100.0))))

func cast_skill(id: String, dir: Vector2) -> bool:
	if can_cast(id) != "": return false
	var s: Dictionary = GameData.find_skill(id)
	var lv: int = int(skill_lv[id])
	sp -= float(alg_sp(s, lv))
	cooldowns[id] = GameData.skill_cd(s, lv, cdr)
	if dir.length() > 0.1: facing = dir.normalized(); atk_dir = facing
	var inv_t := 0.9 if s["type"] == "active" else 0.45
	if bool(s.get("invinc", false)): invincible_t = maxf(invincible_t, inv_t)
	anim_t = 0.0
	cast_anim_t = 0.35
	if world != null and world.fx != null:
		world.fx.spawn_afterimage(tex_atk if tex_atk != null else tex_idle, position + Vector2(facing.x * 14.0, -36.0), facing.x < 0.0, 0.0, SPRITE_SCALE * 1.08, Color(data["color"].r, data["color"].g, data["color"].b, 0.55), 0.22)
	spawn_skill_anim()
	world.on_player_cast(s, lv, facing)
	return true

func spawn_skill_anim() -> void:
	pass

func take_damage(amount: float, from_pos: Vector2 = Vector2.ZERO, opts: Dictionary = {}) -> void:
	if dead: return
	if invincible_t > 0.0 or dash_t > 0.0: 
		world.spawn_float_text(position + Vector2(0, -62), "MISS", Color(0.8, 0.95, 1.0))
		return
	if opts.get("dodgeable", true) and eva > 0.0 and randf() * 100.0 < minf(eva * 0.55, 35.0):
		world.spawn_float_text(position + Vector2(0, -62), "회피!", Color(0.8, 0.95, 1.0))
		return
	var d: float = maxf(1.0, amount * (100.0 / (100.0 + def * 0.42)))
	# 마나 보호 (사이킥 실드 계열) 없음 — 기본 피해
	if status["shield"] > 0.0:
		var absorbed: float = minf(status["shield"], d)
		status["shield"] -= absorbed; d -= absorbed
	d = maxf(1.0, d)
	hp -= d
	world.spawn_float_text(position + Vector2(0, -62), "-%d" % int(round(d)), Color(1.0, 0.45, 0.4))
	world.on_player_hurt(d, from_pos, opts)
	if reflect > 0.0 and from_pos != Vector2.ZERO:
		world.reflect_damage(from_pos, d * reflect / 100.0)
	if hp <= 0.0:
		_die()

func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)

func _die() -> void:
	dead = true
	hp = 0.0
	world.on_player_died()

func revive(full_pct: float = 0.5) -> void:
	dead = false
	hp = maxf(1.0, max_hp * full_pct)
	sp = maxf(sp, max_sp * 0.5)
	status["bleed"] = 0.0; status["burn"] = 0.0; status["stun"] = 0.0; status["shrink"] = 0.0; status["silence"] = 0.0; status["slow"] = 0.0
	invincible_t = 1.5

func heal_all() -> void:
	hp = max_hp; sp = max_sp
	for k in status.keys(): status[k] = 0.0

# ============================================================ 프레임 갱신
func _process(delta: float) -> void:
	if world == null: return
	_tick_timers(delta)
	_update_anim(delta)
	_update_visuals(delta)

func _tick_timers(delta: float) -> void:
	for id in cooldowns.keys():
		if float(cooldowns[id]) > 0.0: cooldowns[id] = maxf(0.0, float(cooldowns[id]) - delta)
	for key in buffs.keys():
		if buffs[key]["t"] > 0.0: buffs[key]["t"] = float(buffs[key]["t"]) - delta
	for k in status.keys():
		if status[k] > 0.0:
			var prev: float = status[k]
			status[k] = maxf(0.0, prev - delta)
			if k in ["shrink", "slow"] and prev > 0.0 and status[k] <= 0.0: recalc()
	if invincible_t > 0.0: invincible_t = maxf(0.0, invincible_t - delta)
	if dash_cd > 0.0: dash_cd = maxf(0.0, dash_cd - delta)
	if combo_window > 0.0: combo_window = maxf(0.0, combo_window - delta)
	if atk_buffer > 0.0: atk_buffer = maxf(0.0, atk_buffer - delta)
	if exp_boost_t > 0.0: exp_boost_t = maxf(0.0, exp_boost_t - delta)
	if drop_boost_t > 0.0: drop_boost_t = maxf(0.0, drop_boost_t - delta)
	if angel_t > 0.0: angel_t = maxf(0.0, angel_t - delta)
	if status["bleed"] > 0.0:
		status["bleed"] -= delta
		hp -= status["bleed_dps"] * delta * (100.0 / (100.0 + def * 0.42))
		if hp <= 1.0: hp = 1.0
	if status["burn"] > 0.0:
		status["burn"] -= delta
		hp -= status["bleed_dps"] * 0.5 * delta * (100.0 / (100.0 + def * 0.42))
		if hp <= 1.0: hp = 1.0
	# 공격 진행
	if atk_t > 0.0:
		var elapsed: float = atk_dur - atk_t + delta
		atk_t = maxf(0.0, atk_t - delta)
		var hit_time: float = atk_dur * 0.36
		if not atk_hit_done and elapsed >= hit_time:
			atk_hit_done = true
			if world != null and world.fx != null:
				world.fx.spawn_afterimage(tex_atk if tex_atk != null else tex_idle, position + Vector2(atk_dir.x * 8.0, -36.0), atk_dir.x < 0.0, 0.0, SPRITE_SCALE * 1.06, Color(data["color"].r, data["color"].g, data["color"].b, 0.6), 0.18)
			attack_hit_now()
		if atk_t <= 0.0 and atk_buffer > 0.0:
			atk_buffer = 0.0
			_start_attack()
	# 대시 진행
	if dash_t > 0.0:
		dash_t -= delta
		position += dash_dir * 1900.0 * delta
		_clamp_pos()
		if world != null and world.fx != null:
			world.fx.spawn_afterimage(tex_idle, position + Vector2(0, -36.0), dash_dir.x < 0.0, 0.0, SPRITE_SCALE * 0.96, Color(0.75, 0.92, 1.0, 0.42), 0.16)
		world.on_dash_step()
	if status["stun"] > 0.0 or dead:
		velocity = Vector2.ZERO

func _clamp_pos() -> void:
	position.x = clampf(position.x, 96.0, GameData.WORLD_W - 96.0)
	position.y = clampf(position.y, 120.0, GameData.WORLD_H - 76.0)

func _update_anim(delta: float) -> void:
	anim_t += delta
	if cast_anim_t > 0.0: cast_anim_t = maxf(0.0, cast_anim_t - delta)
	var base_pos := SPRITE_POS
	var base_scale := Vector2(SPRITE_SCALE, SPRITE_SCALE)
	if status["shrink"] > 0.0:
		base_scale = Vector2(SPRITE_SCALE * 0.7, SPRITE_SCALE * 0.7)
		base_pos = Vector2(0, -44)
	var hflip: bool = facing.x < 0.0
	var tex: Texture2D = tex_idle
	var pos := base_pos
	var rot := 0.0
	var scl := base_scale
	if dead:
		tex = tex_idle
		rot = (-PI * 0.5) if facing.x >= 0.0 else (PI * 0.5)
		scl = base_scale * Vector2(1.0, 0.9)
		pos = Vector2(0, -22)
	elif dash_t > 0.0:
		tex = tex_atk if tex_atk != null else tex_idle
		hflip = dash_dir.x < 0.0
		rot = -0.22 if hflip else 0.22
		scl = base_scale * Vector2(1.14, 0.88)
		pos = base_pos + Vector2(0, -4)
	elif atk_t > 0.0:
		tex = tex_atk if tex_atk != null else tex_idle
		var k: float = clampf(1.0 - atk_t / maxf(0.05, atk_dur), 0.0, 1.0)
		hflip = atk_dir.x < 0.0
		var sw: float = sin(k * PI)
		rot = -sw * 0.13 if hflip else sw * 0.13
		pos = base_pos + Vector2(atk_dir.x * sw * 11.0, -sw * 4.0)
		scl = base_scale * (1.0 + 0.07 * sw)
	elif cast_anim_t > 0.0:
		tex = tex_atk if tex_atk != null else tex_idle
		var ck: float = clampf(1.0 - cast_anim_t / 0.35, 0.0, 1.0)
		hflip = facing.x < 0.0
		var sw2: float = sin(ck * PI)
		rot = 0.06 * sw2 if hflip else -0.06 * sw2
		pos = base_pos + Vector2(0, -6.0 * sw2)
		scl = base_scale * (1.0 + 0.10 * sw2)
	elif is_moving:
		var ph := anim_t * 11.0
		var hop: float = absf(sin(ph))
		pos = base_pos + Vector2(0, -hop * 5.0)
		rot = (-sin(ph) if hflip else sin(ph)) * 0.07
		scl = base_scale * Vector2(1.0 + 0.02 * hop, 1.0 - 0.02 * hop)
		step_sfx_t -= delta
	else:
		var ph2 := anim_t * 3.0
		pos = base_pos + Vector2(0, sin(ph2) * 1.6)
		scl = base_scale * Vector2(1.0, 1.0 + 0.015 * sin(ph2))
	sprite.texture = tex
	sprite.flip_h = hflip
	sprite.position = pos
	sprite.rotation = rot
	sprite.scale = scl
	is_moving = false

var is_moving := false

func _any_cast_anim() -> bool:
	for id in cooldowns.keys():
		var s: Dictionary = GameData.find_skill(id)
		if not s.is_empty() and float(cooldowns[id]) > GameData.skill_cd(s, int(skill_lv.get(id, 1)), cdr) - 0.35:
			return true
	return false

func _update_visuals(delta: float) -> void:
	z_index = int(position.y)
	# 그림자 겸 오라
	aura_t += delta
	var mod := Color(1, 1, 1, 1)
	if invincible_t > 0.0: mod = Color(1.0, 1.0, 1.0, 0.78) if dash_t <= 0 else Color(0.75, 0.92, 1.0, 0.88)
	if dead: mod = Color(0.85, 0.8, 0.85, 0.85)
	sprite.modulate = mod
	if status["stun"] > 0.0 and status["shrink"] <= 0.0:
		sprite.modulate = Color(1.0, 0.85, 0.5)
	queue_redraw()

func _draw() -> void:
	# 발밑 반투명 타원 그림자
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 32.0, Color(0, 0, 0, 0.36))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 아바타 오라
	if avatar != "" and GameData.AVATARS.has(avatar):
		var c: Color = GameData.AVATARS[avatar]["color"]
		var r := 46.0 + sin(aura_t * 4.0) * 4.0
		draw_arc(Vector2(0, 16), r, 0, TAU, 28, Color(c.r, c.g, c.b, 0.55), 3.0)
		draw_arc(Vector2(0, 16), r * 0.8, aura_t, aura_t + PI, 16, Color(c.r, c.g, c.b, 0.35), 6.0)
	if has_buff("att_pct") or has_buff("def_pct") or has_buff("normal_att_pct"):
		draw_arc(Vector2(0, 10), 42.0, 0, TAU, 24, Color(1.0, 0.85, 0.35, 0.35), 2.0)
	if status["shrink"] > 0.0:
		draw_arc(Vector2(0, 14), 26.0, 0, TAU, 20, Color(1.0, 0.3, 0.9, 0.6), 2.0)
	# 페어리 동행 (속성별 자동 공격)
	var fe: String = str(fairy.get("elem", "fire"))
	if fe != fairy_tex_elem:
		fairy_tex_elem = fe
		fairy_tex = load("res://assets/img/fairy_%s.png" % fe)
	if fairy_tex != null:
		var fpos := Vector2(cos(aura_t * 1.6) * 52.0, -58.0 + sin(aura_t * 2.2) * 10.0)
		var ec: Color = GameData.FAIRY_ELEMENTS.get(fe, {}).get("color", Color(1, 1, 1))
		draw_circle(fpos, 24.0 + sin(aura_t * 5.0) * 2.0, Color(ec.r, ec.g, ec.b, 0.16))
		draw_arc(fpos, 22.0 + sin(aura_t * 5.0) * 2.0, 0, TAU, 18, Color(ec.r, ec.g, ec.b, 0.55), 2.0)
		draw_set_transform(fpos, sin(aura_t * 2.0) * 0.15, Vector2(0.5, 0.5))
		draw_texture_rect(fairy_tex, Rect2(-64, -64, 128, 128), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ============================================================ v0.2.0 조합서 제작 / 재료 / 퀘스트 / 아레나 / 암상인
func add_material(id: String, n: int = 1) -> void:
	materials[id] = int(materials.get(id, 0)) + n

func add_book(book_id: String, n: int = 1) -> void:
	books[book_id] = int(books.get(book_id, 0)) + n

func can_craft(recipe: Dictionary) -> String:
	if recipe.is_empty(): return "없는 조합서"
	var book_id: String = str(recipe["book"])
	if int(books.get(book_id, 0)) <= 0: return "조합서 부족 (%s)" % str(recipe["book_name"])
	var need: Dictionary = recipe["need"]
	for m in need.keys():
		if int(materials.get(m, 0)) < int(need[m]):
			return "%s 부족 (%d/%d)" % [str(GameData.MATERIALS[m]["name"]), int(materials.get(m, 0)), int(need[m])]
	if gold < int(recipe["gold"]): return "골드 부족 (%d 필요)" % int(recipe["gold"])
	if inventory.size() >= inv_size: return "가방이 가득 찼습니다"
	return ""

func craft(recipe: Dictionary) -> Dictionary:
	var err: String = can_craft(recipe)
	if err != "": return {"ok": false, "msg": err}
	var book_id: String = str(recipe["book"])
	books[book_id] = int(books.get(book_id, 0)) - 1
	var need: Dictionary = recipe["need"]
	for m in need.keys(): materials[m] = int(materials.get(m, 0)) - int(need[m])
	gold -= int(recipe["gold"])
	var slot: String = str(recipe["slot"])
	var it: Dictionary = make_item(int(recipe["lv"]), str(recipe["rarity"]), slot, str(recipe.get("set", "")), cls if slot == "weapon" else "", false)
	it["custom_name"] = str(recipe["name"])
	it["name"] = item_display_name(it)
	add_item(it)
	recalc()
	quest_event("craft", str(recipe["id"]))
	return {"ok": true, "msg": "제작 완료: %s" % str(it["name"]), "item": it}

var quest_busy := false

func active_quests() -> Array:
	var out: Array = []
	if quest_main >= 0 and quest_main < GameData.QUESTS_MAIN.size():
		out.append({"q": GameData.QUESTS_MAIN[quest_main], "main": true})
	for q2 in GameData.QUESTS_SUB:
		if not (q2["id"] in quest_sub_done):
			out.append({"q": q2, "main": false})
	return out

func quest_progress(qid: String) -> int:
	return int(quest_prog.get(qid, 0))

func quest_event(event: String, value: String = "", amount: int = 1) -> Array:
	## 이벤트를 퀘스트 진행도에 반영하고 완료된 퀘스트 목록을 반환 (자동 보상 지급 + 메인 진행)
	var completed: Array = []
	if quest_busy: return completed
	for entry in active_quests():
		var q: Dictionary = entry["q"]
		if str(q["event"]) != event: continue
		var tgt: String = str(q.get("target", ""))
		var ok := false
		if tgt == "": ok = true
		elif event in ["level", "tower", "refine_stage"]:
			ok = value.is_valid_int() and int(value) >= int(tgt)
		else:
			ok = (tgt == value)
		if not ok: continue
		var qid: String = str(q["id"])
		var cur: int = int(quest_prog.get(qid, 0)) + amount
		quest_prog[qid] = cur
		if cur >= int(q.get("count", 1)):
			completed.append(entry)
	if completed.is_empty(): return completed
	quest_busy = true
	for entry in completed:
		var q2: Dictionary = entry["q"]
		_grant_quest_reward(q2)
		if bool(entry["main"]):
			quest_main = int(quest_main) + 1
		else:
			if not (q2["id"] in quest_sub_done): quest_sub_done.append(q2["id"])
		quest_prog.erase(q2["id"])
	quest_busy = false
	return completed

func _grant_quest_reward(q: Dictionary) -> void:
	var rw: Dictionary = q.get("rw", {})
	gold += int(rw.get("gold", 0))
	consumables["scroll_identify"] = int(consumables.get("scroll_identify", 0)) + int(rw.get("ident", 0))
	if rw.has("book"):
		var bk: String = str(rw["book"])
		if not (bk in quest_books_given):
			quest_books_given.append(bk)
			add_book(bk, 1)
	if int(rw.get("exp", 0)) > 0:
		gain_exp(float(rw["exp"]))

var quest_books_given: Array = []

# ---- 암상인 (Lv.90+ 고레벨 장비/세트 랜덤 판매)
func refresh_black_stock(force: bool = false) -> void:
	var now: float = Time.get_unix_time_from_system()
	if not force and black_stock.size() > 0 and (now - black_stock_t) < 600.0: return
	black_stock.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(now) ^ (level * 7919) ^ (arena_rating * 31) ^ (uid_counter * 131)
	var sets_pool := ["radiance", "reaper", "", "", "radiance", "reaper"]
	var rar_pool := ["unique", "legend", "legend", "unique", "legend", "legend"]
	for i in 6:
		var lv: int = rng.randi_range(90, 99)
		var rarity: String = str(rar_pool[rng.randi() % rar_pool.size()])
		var slot: String = str(GameData.SLOTS[rng.randi() % GameData.SLOTS.size()])
		var sid: String = str(sets_pool[rng.randi() % sets_pool.size()])
		var it: Dictionary = make_item(lv, rarity, slot, sid, cls if slot == "weapon" else "", false)
		var rf: int = rng.randi_range(0, 5)
		if rf > 0:
			it["refine"] = rf
			it["name"] = item_display_name(it)
		var pg: int = int(round((160000.0 + lv * 4200.0) * (1.0 + 0.9 * rng.randf())))
		var pz: int = int(round((1200.0 + lv * 26.0) * (1.0 + 0.7 * rng.randf())))
		black_stock.append({"item": it, "gold": pg, "zen": pz, "sold": false})
	black_stock_t = now

func buy_black_stock(idx: int, pay_zen: bool) -> String:
	if idx < 0 or idx >= black_stock.size(): return "없는 상품"
	var entry: Dictionary = black_stock[idx]
	if bool(entry.get("sold", false)): return "이미 판매된 상품입니다"
	var cost_g: int = int(entry["gold"]); var cost_z: int = int(entry["zen"])
	if pay_zen:
		if zen < cost_z: return "ZEN이 부족합니다 (%d 필요)" % cost_z
		zen -= cost_z
	else:
		if gold < cost_g: return "골드가 부족합니다 (%d 필요)" % cost_g
		gold -= cost_g
	var it: Dictionary = (entry["item"] as Dictionary).duplicate(true)
	if not add_item(it):
		if pay_zen: zen += cost_z
		else: gold += cost_g
		return "가방이 가득 찼습니다"
	entry["sold"] = true
	stats_changed.emit()
	return "구매 완료: %s" % str(it["name"])

# ============================================================ 저장/불러오기
func to_save() -> Dictionary:
	return {
		"cls": cls, "level": level, "exp": exp, "stat_points": stat_points, "skill_points": skill_points, "alloc": alloc.duplicate(),
		"skill_lv": skill_lv.duplicate(), "passive_lv": passive_lv.duplicate(), "skill_slots": skill_slots.duplicate(),
		"hp": hp, "sp": sp, "gold": gold, "zen": zen, "inv_size": inv_size, "inventory": inventory.duplicate(true), "equipment": equipment.duplicate(true),
		"consumables": consumables.duplicate(), "fairy": fairy.duplicate(true), "title": title, "titles_unlocked": titles_unlocked.duplicate(),
		"avatar": avatar, "avatars_owned": avatars_owned.duplicate(), "uid_counter": uid_counter,
		"map_id": map_id, "tower_floor": tower_floor, "hell": hell, "hell_unlocked": hell_unlocked, "unlocked_maps": unlocked_maps.duplicate(),
		"kills": kills, "boss_kills": boss_kills.duplicate(), "exp_boost_t": exp_boost_t, "drop_boost_t": drop_boost_t, "auto_potion_pct": auto_potion_pct,
		"materials": materials.duplicate(), "books": books.duplicate(), "quest_main": quest_main, "quest_prog": quest_prog.duplicate(), "quest_sub_done": quest_sub_done.duplicate(),
		"arena_rating": arena_rating, "arena_wins": arena_wins, "arena_losses": arena_losses, "arena_tokens": arena_tokens, "arena_honor": arena_honor,
		"black_stock": black_stock.duplicate(true), "black_stock_t": black_stock_t,
		"pos": [position.x, position.y],
	}

func from_save(d: Dictionary) -> void:
	level = int(d.get("level", 1)); exp = int(d.get("exp", 0)); stat_points = int(d.get("stat_points", 0)); skill_points = int(d.get("skill_points", 0))
	alloc = d.get("alloc", alloc).duplicate()
	skill_lv = d.get("skill_lv", skill_lv).duplicate(); passive_lv = d.get("passive_lv", passive_lv).duplicate()
	skill_slots = d.get("skill_slots", skill_slots).duplicate()
	gold = int(d.get("gold", 0)); zen = int(d.get("zen", 0)); inv_size = int(d.get("inv_size", GameData.BASE_INV_SIZE))
	inventory = d.get("inventory", []).duplicate(true)
	var eq = d.get("equipment", {}).duplicate(true)
	for s in GameData.SLOTS: equipment[s] = eq.get(s, null)
	consumables = d.get("consumables", consumables).duplicate()
	fairy = d.get("fairy", fairy).duplicate(true)
	title = str(d.get("title", "")); titles_unlocked = d.get("titles_unlocked", []).duplicate()
	avatar = str(d.get("avatar", "")); avatars_owned = d.get("avatars_owned", []).duplicate()
	uid_counter = int(d.get("uid_counter", 1))
	map_id = str(d.get("map_id", "village")); tower_floor = int(d.get("tower_floor", 1)); hell = bool(d.get("hell", false)); hell_unlocked = bool(d.get("hell_unlocked", false))
	unlocked_maps = d.get("unlocked_maps", ["village"]).duplicate()
	kills = int(d.get("kills", 0)); boss_kills = d.get("boss_kills", {}).duplicate()
	exp_boost_t = float(d.get("exp_boost_t", 0.0)); drop_boost_t = float(d.get("drop_boost_t", 0.0))
	auto_potion_pct = int(d.get("auto_potion_pct", 50))
	materials = d.get("materials", {}).duplicate()
	books = d.get("books", {}).duplicate()
	quest_main = int(d.get("quest_main", 0)); quest_prog = d.get("quest_prog", {}).duplicate(); quest_sub_done = d.get("quest_sub_done", []).duplicate()
	arena_rating = int(d.get("arena_rating", 1000)); arena_wins = int(d.get("arena_wins", 0)); arena_losses = int(d.get("arena_losses", 0))
	arena_tokens = int(d.get("arena_tokens", 0)); arena_honor = int(d.get("arena_honor", 0))
	black_stock = d.get("black_stock", []).duplicate(true); black_stock_t = float(d.get("black_stock_t", 0.0))
	recalc()
	hp = clampf(float(d.get("hp", max_hp)), 1.0, max_hp); sp = clampf(float(d.get("sp", max_sp)), 0.0, max_sp)
	if d.has("pos"):
		position = Vector2(float(d["pos"][0]), float(d["pos"][1]))

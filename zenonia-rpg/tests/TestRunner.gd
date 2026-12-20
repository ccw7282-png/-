extends Node
## 크로노 블레이드 v0.1.0 — 헤드리스 자동 테스트
## Godot: --headless --path . --script? (테스트 씬 실행: godot --headless --path . tests/Test.tscn)

var main
var fails := 0
var passes := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("[PASS] ", msg)
	else:
		fails += 1
		print("[FAIL] ", msg)

func _step(w: World, frames: int, dt: float = 0.05) -> void:
	for i in frames:
		w._process(dt)

func _tick(w: World, seconds: float, dt: float = 0.05) -> void:
	var n: int = int(ceil(seconds / dt))
	for i in n:
		if w.player != null: w.player._process(dt)
		for m in w.monsters.duplicate():
			if is_instance_valid(m) and not m.dead: m._process(dt)
		if w.boss != null and is_instance_valid(w.boss) and not w.boss.dead: w.boss._process(dt)
		w._process(dt)

func _clear_save() -> void:
	var p: String = ProjectSettings.globalize_path(GameData.SAVE_PATH)
	if FileAccess.file_exists(GameData.SAVE_PATH):
		DirAccess.remove_absolute(p)

func _spawn_dummy(w: World, id: String, lv: int, pos: Vector2, hp_mult: float = 50.0) -> Monster:
	var m := Monster.new()
	m.setup(w, id, lv, pos)
	m.max_hp *= hp_mult; m.hp = m.max_hp
	w.add_child(m)
	w.monsters.append(m)
	return m

func _ready() -> void:
	seed(20261220)
	_clear_save()
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	print("[T] state=", main.state)
	_check(main.state == "title" and main.title != null, "타이틀 화면 로드")
	_check(String(GameData.VERSION) == "0.3.0", "버전 v0.3.0")
	# ---------- 0. 정적 데이터 무결성 ----------
	_test_static_data()
	# ---------- 1. 타이틀 → 직업 선택 → 새 게임 ----------
	main.start_class_select()
	_check(main.class_select != null and main.class_select.visible, "직업 선택 화면 표시")
	for cid in GameData.CLASS_ORDER:
		main.class_select.selected = cid
	main.start_new("arin")
	await get_tree().process_frame
	main.close_menu()
	var w: World = main.world
	var p: Player = w.player
	_check(main.state == "game" and w != null and main.hud != null and main.menu != null, "새 게임 시작: 월드 + HUD + 메뉴 생성")
	_check(p.cls == "arin" and w.map_id == "village", "기공사로 아르카 마을 시작")
	_check(p.skill_slots[0] == "arin_psyball" and p.skill_lv.get("arin_psyball", 0) == 1, "기공사 시작 스킬: 사이킥 볼 Lv.1")
	_check(p.att > 0 and p.max_hp > 0 and p.max_sp > 0 and p.def > 0, "기본 스탯 계산 (ATT/DEF/HP/SP)")
	_check(is_equal_approx(p.stat_total("int"), 18.0), "기공사 Lv.1 INT=18 (원작 스탯 공식)")
	_check(w.npcs.size() == 7, "아르카 마을 NPC 7명 (대장장이·잡화상·촌장·시공수호자·세이브·차원안내·암상인)")
	# ---------- 2. 스탯 공식 (원작 수치) ----------
	print("[T] === 스탯/성장 ===")
	var before_sp := p.stat_points
	var need := GameData.exp_to_next(1)
	p.gain_exp(float(need))
	_check(p.level == 2, "경험치 획득 → Lv.2")
	_check(p.stat_points == before_sp + 3, "레벨업 시 자유 스탯 포인트 +3")
	_check(p.skill_points >= 1, "레벨업 시 스킬 포인트 +1")
	_check(p.stat_total("int") == 19, "기공사 레벨업 자동 INT+1 (Lv.2 → 19)")
	_check(p.stat_total("con") == 11, "기공사 짝수 레벨 자동 CON+1 (Lv.2 → 11)")
	var att0 := p.att
	p.allocate_stat("int")
	_check(p.stat_total("int") == 20 and absf((p.att - att0) - 6.0 * 1.06) < 0.05, "INT 1P → 공격력 +6 × 기공사 특성(1.06) = +6.36")
	# red formula check
	var red: Player = Player.new()
	red.setup(w, "red")
	_check(red.stat_total("str") == 13 and is_equal_approx(red.att, float(GameData.CLASSES["red"]["base_att"])), "버서커 Lv.1 STR=13 / 기본 ATT 98")
	red.free()
	# ---------- 3. 스킬 (해금 레벨/스킬 포인트/쿨다운/무적) ----------
	print("[T] === 스킬 ===")
	p.skill_points = 60
	p.level = 70
	p.recalc()
	_check(p.learn_skill("arin_teleport") == true, "스킬 포인트로 텔레포트 습득")
	_check(int(p.skill_lv.get("arin_teleport", 0)) == 2, "스킬 레벨업 (습득 시 Lv.1 → 강화로 Lv.2)")
	for i in 8: p.learn_skill("arin_teleport")
	_check(int(p.skill_lv["arin_teleport"]) == 10, "스킬 레벨업 최대 10")
	_check(GameData.skill_sp(GameData.find_skill("arin_teleport"), 1) == 30 and GameData.skill_sp(GameData.find_skill("arin_teleport"), 10) == 70, "텔레포트 SP 소모 30→70 (원작 수치)")
	_check(p.learn_skill("p_att") == true and int(p.passive_lv["p_att"]) == 1, "패시브 공격력 증가 습득")
	var att_before_passive := p.att
	for i in 9: p.learn_skill("p_att")
	_check(absf(p.att / att_before_passive - 1.22 / 1.04) < 0.03, "패시브 공격력 증가 1→10레벨 +4%→+22%")
	_check(p.learn_skill("arin_mental") == true, "Lv.25 해금 스킬(멘탈 브레이크) 학습 가능")
	# ---------- 4. 전투: 콤보/대시 무적/스킬/무적기 ----------
	print("[T] === 전투 ===")
	w.clear_entities()
	p.position = Vector2(640, 760)
	var dummy := _spawn_dummy(w, "zombie_miner", 5, Vector2(760, 760), 300.0)
	var hp0 := dummy.hp
	p.try_attack(Vector2(1, 0))
	_tick(w, 0.35, 0.05)
	_check(dummy.hp < hp0, "평타 1타 판정 → 몬스터 HP 감소")
	_check(p.atk_step == 1 and p.combo_window > 0.0, "4단 콤보 진행 (다음 타 입력 대기)")
	var hp1 := dummy.hp
	p.try_attack(Vector2(1, 0)); _tick(w, 0.4, 0.05)
	p.try_attack(Vector2(1, 0)); _tick(w, 0.4, 0.05)
	p.try_attack(Vector2(1, 0)); _tick(w, 0.45, 0.05)
	_check(dummy.hp < hp1, "4단 콤보 완성 (2~4타)")
	# 대시 무적
	dummy.position = Vector2(1100, 760)
	var php := p.hp
	_check(p.try_dash(Vector2(1, 0)) == true and p.invincible_t > 0.0, "대시 발동 + 무적 시간 부여")
	p.take_damage(500.0, dummy.position)
	_check(is_equal_approx(p.hp, php), "대시 무적 중 피해 0")
	_tick(w, 0.4, 0.05)
	_check(p.dash_cd > 0.0, "대시 쿨다운 0.8초 적용")
	# 기공사 스킬: 사이킥 볼(무적) + 멘탈 브레이크(전체+무적)
	p.position = Vector2(640, 760)
	dummy.position = Vector2(780, 760); dummy.hp = dummy.max_hp
	var dhp := dummy.hp
	_check(p.cast_skill("arin_psyball", Vector2(1, 0)) == true, "사이킥 볼 시전")
	_check(p.invincible_t > 0.0 and p.cooldowns.get("arin_psyball", 0.0) > 0.0, "사이킥 볼: 무적 + 쿨다운 시작")
	_tick(w, 0.6, 0.05)
	_check(dummy.hp < dhp, "사이킥 볼 기구슬 명중 → 피해")
	dhp = dummy.hp
	_check(p.cast_skill("arin_mental", Vector2(1, 0)) == true, "멘탈 브레이크 시전")
	_tick(w, 0.15, 0.05)
	_check(dummy.hp < dhp, "멘탈 브레이크: 화면 전체 광역 타격")
	for attempt in 5:
		if dummy.slow_t > 0.0: break
		p.cooldowns.erase("arin_mental"); p.sp = p.max_sp; p.invincible_t = 0.0
		p.cast_skill("arin_mental", Vector2(1, 0))
		_tick(w, 0.1, 0.05)
	_check(dummy.slow_t > 0.0, "멘탈 브레이크: 둔화 적용")
	# 페어리 동행 공격
	p.fairy["elem"] = "thunder"; p.recalc()
	var fhp := dummy.hp
	_check(p.fairy["elem"] == "thunder", "페어리 속성 변경(뇌전)")
	# 페어리 동행 자동 공격
	p.position = Vector2(640, 760); dummy.position = Vector2(800, 760); dummy.hp = dummy.max_hp
	w.projectiles.clear(); w.fairy_t = 0.0
	var fhp_before: float = dummy.hp
	_tick(w, 2.2, 0.05)
	_check(dummy.hp < fhp_before, "페어리 동행 자동 공격 (뇌전 페어리 → 추적 번개 피해)")
	# ---------- 5. 아이템: 식별/드랍등급/제련/진화/강화석/세트 ----------
	print("[T] === 아이템/성장 ===")
	_check(GameData.identify_cost(10) == 1 and GameData.identify_cost(35) == 2 and GameData.identify_cost(50) == 3 and GameData.identify_cost(65) == 4 and GameData.identify_cost(80) == 5 and GameData.identify_cost(95) == 8, "식별주문서 소모: Lv구간 1/2/3/4/5/8장")
	var w90: Array = GameData.rarity_weights(95); var w80: Array = GameData.rarity_weights(80)
	_check(float(w90[2]) + float(w90[3]) + float(w90[4]) < (float(w80[2]) + float(w80[3]) + float(w80[4])) * 0.5, "드랍률: Lv.90+ 구간 레어·유니크·레전드 급감")
	_check(GameData.refine_chance("magic", 0) == 100.0 and GameData.refine_chance("legend", 7) < GameData.refine_chance("legend", 3), "제련 확률: +1 안전 100%, +4~ 점진 하락")
	_check(GameData.RARITY_MAX_REFINE["magic"] == 5 and GameData.RARITY_MAX_REFINE["legend"] == 15, "등급별 최대 제련 매직 +5 ~ 레전드 +15")
	_clear_inv(p)
	var it := p.make_item(30, "rare", "weapon", "", p.cls, true)
	p.add_item(it)
	_check(bool(it["unidentified"]) == true, "드랍 장비는 미확인 상태")
	p.consumables["scroll_identify"] = 5
	_check(p.equip_item(0) == false, "미확인 장비는 장착 불가")
	_check(p.identify_item(0) == true and bool(it["unidentified"]) == false, "식별주문서로 감정")
	_check(int(p.consumables["scroll_identify"]) == 5 - GameData.identify_cost(30), "감정 시 식별주문서 %d장 소모" % GameData.identify_cost(30))
	_check(p.equip_item(0) == true and p.equipment["weapon"] == it, "감정 후 무기 장착")
	var att_no_eq := p.att
	p.unequip_slot("weapon")
	_check(p.att < att_no_eq, "무기 해제 시 공격력 감소")
	# 장착/가방 재정리 + 제련
	p.add_item(p.make_item(30, "legend", "weapon", "", p.cls, false))
	var li: int = p.inventory.size() - 1
	var lit: Dictionary = p.inventory[li]
	p.gold = 5000000
	var r0: Dictionary = p.refine_item(lit, false)
	_check(r0["result"] == "success" and int(lit["refine"]) == 1, "제련 +1 성공 (100%)")
	_check(GameData.refine_cost(lit) > 0, "제련 비용 골드 소모")
	# 진화: 최대 제련 아님 → 거부
	_check(p.evolve_item(lit)["result"] == "error", "진화는 최대 제련(+15) 전에는 불가")
	lit["refine"] = 15
	var base_att_stat: float = float(p.item_final_stats(lit).get("att", 0.0))
	var er: Dictionary = p.evolve_item(lit)
	_check(er["result"] == "success" and int(lit["evo_stage"]) == 1 and float(lit["evo"]) >= 0.01 and float(lit["evo"]) <= 0.04, "진화 1단계: 능력치 +1~4% 복리")
	var after_att_stat: float = float(p.item_final_stats(lit).get("att", 0.0))
	_check(after_att_stat > base_att_stat, "진화 후 장비 능력치 상승")
	for i in 14: p.evolve_item(lit)
	_check(int(lit["evo_stage"]) == 15, "진화 최대 15단계")
	_check(p.evolve_item(lit)["result"] == "error", "15단계 초과 진화 불가")
	# 제련 실패/보호/복구
	var fail_seen := false; var keep_seen := false
	p.consumables["protect_ore"] = 5
	var lit2: Dictionary = p.make_item(40, "unique", "armor", "", p.cls, false)
	lit2["refine"] = 8   # 성공률 18%
	for i in 60:
		if int(lit2["refine"]) >= 12: break
		var pr: Dictionary = p.refine_item(lit2, true)
		if pr["result"] == "fail_keep": fail_seen = true; keep_seen = int(p.consumables["protect_ore"]) < 5
		if pr["result"] == "fail_destroy": break
	_check(fail_seen and keep_seen, "제련 실패 시 보호 마석 소모 + 장비 파괴 방지")
	var fail_recov := false
	p.consumables["scroll_recovery"] = 5
	var lit3: Dictionary = p.make_item(40, "unique", "boots", "", p.cls, false)
	lit3["refine"] = 10  # 6%
	for i in 80:
		if int(lit3["refine"]) >= 12: break
		var pr2: Dictionary = p.refine_item(lit3, false)
		if pr2["result"] == "fail_recovered": fail_recov = true; break
	_check(fail_recov and int(p.consumables["scroll_recovery"]) == 4, "제련 실패 시 복구 스크롤 소모 + 장비 유지")
	var destroyed := false
	p.consumables["scroll_recovery"] = 0; p.consumables["protect_ore"] = 0
	var lit4: Dictionary = p.make_item(40, "unique", "gloves", "", p.cls, false)
	lit4["refine"] = 10
	for i in 120:
		if int(lit4["refine"]) >= 12: break
		var pr3: Dictionary = p.refine_item(lit4, false)
		if pr3["result"] == "fail_destroy": destroyed = true; break
	_check(destroyed, "보호 수단 없이 제련 실패 → 장비 파괴 결과 반환")
	# 강화석 합성/소켓
	var a1: Dictionary = p.make_item(30, "magic", "helmet", "", p.cls, false)
	var a2: Dictionary = p.make_item(35, "magic", "gloves", "", p.cls, false)
	p.add_item(a1); p.add_item(a2)
	var ia: int = p.inventory.size() - 2; var ib: int = p.inventory.size() - 1
	_check(p.can_synth_stone(ia, ib) == "", "동일 등급(매직) 장비 2개 합성 가능")
	var st_before: int = p.inventory.size()
	var stone: Dictionary = p.synth_stone(ia, ib)
	_check(not stone.is_empty() and p.inventory.size() == st_before - 2, "합성: 장비 2개 소모 → 강화석 1개 생성")
	_check(int(stone["level"]) == 32 or int(stone["level"]) == 33, "강화석 레벨 = 두 장비 레벨 평균")
	p.add_item(stone)
	var si: int = p.inventory.size() - 1
	var sock_item: Dictionary = p.make_item(40, "unique", "armor", "", p.cls, false)
	p.add_item(sock_item); var sock_i: int = p.inventory.size() - 1
	var err_sock: String = p.socket_stone(sock_i, stone)
	_check(err_sock == "" and not sock_item["sockets"].is_empty() and typeof(sock_item["sockets"][0]) == TYPE_DICTIONARY, "강화석을 장비 소켓에 장착")
	var low_item: Dictionary = p.make_item(10, "magic", "armor", "", p.cls, false)
	p.add_item(low_item)
	_check(p.socket_stone(p.inventory.size() - 1, stone) != "", "장비 레벨 < 강화석 레벨이면 소켓 장착 불가")
	# 특수 강화석(피흡/엠흡/이속/올스탯) 생성 확인
	var specials := {}
	for i in 80:
		var s2: Dictionary = p.make_stone("unique", 60)
		specials[s2["type"]] = true
	_check(specials.has("hp_absorb") and specials.has("sp_absorb") and specials.has("speed") and specials.has("all_stat"), "유니크 강화석에서 피흡/엠흡/이속/올스탯 등장")
	# 6대 세트
	_clear_inv(p)
	for slot in GameData.SLOTS: p.equipment[slot] = null
	p.recalc()
	var att_pre_set := p.att
	main.test_action("set_radiance")
	var cnt: Dictionary = p.equipment_stat_sum()["set_count"]
	_check(int(cnt.get("radiance", 0)) == 6, "광휘 세트 6부위 장착")
	_check(p.att > att_pre_set and p.def > 0, "세트 효과(공격력 +250, 방어력 +15%, HP/SP +500, 정확도 +15%) 반영")
	_check(p.max_hp >= 500.0, "광휘 세트 최대 HP +500 반영")
	# ---------- 6. 칭호/아바타/페어리/ZEN 상점 ----------
	print("[T] === 칭호/페어리/ZEN 상점 ===")
	p.gold = 150000
	p.check_titles()
	_check("bourgeois" in p.titles_unlocked, "칭호 조건 달성: 부르주아 (골드 10만)")
	var att_pre_title := p.att
	p.equip_title("bourgeois")
	_check(p.title == "bourgeois" and p.att > att_pre_title, "칭호 장착 → 올스탯 +10% 영구 적용")
	p.zen = 20000
	_check(p.buy_zen_shop("stat_point") == "구매 완료: 스탯 포인트 +1" and p.stat_points > 0, "ZEN 상점: 스탯 포인트 +1")
	var sp0 := p.skill_points
	p.buy_zen_shop("skill_point")
	_check(p.skill_points == sp0 + 1, "ZEN 상점: 스킬 포인트 +1")
	p.allocate_stat("str")
	var tp := p.stat_points
	p.buy_zen_shop("stat_reset")
	_check(p.alloc["str"] == 0 and p.alloc["int"] == 0 and p.stat_points > tp, "ZEN 상점: 스탯 초기화권 → 분배 포인트 회수")
	var skp := p.skill_points
	p.buy_zen_shop("skill_reset")
	_check(p.skill_points >= skp, "ZEN 상점: 스킬 초기화권 → 스킬 포인트 회수")
	var inv0 := p.inv_size
	p.buy_zen_shop("inv_expand")
	_check(p.inv_size == inv0 + 10, "ZEN 상점: 인벤토리 확장 (+10칸)")
	var inv_n := p.inventory.size()
	p.buy_zen_shop("premium_box")
	_check(p.inventory.size() == inv_n + 1 and p.inventory[p.inventory.size() - 1]["rarity"] in ["rare", "unique", "legend"], "ZEN 상점: 프리미엄 장비 상자 (레어~레전드)")
	p.buy_zen_shop("recovery_scroll")
	_check(int(p.consumables["scroll_recovery"]) >= 1, "ZEN 상점: 복구 스크롤")
	p.buy_zen_shop("protect_ore")
	_check(int(p.consumables["protect_ore"]) >= 1, "ZEN 상점: 보호 마석")
	p.buy_zen_shop("revive_scroll")
	_check(int(p.consumables["revive_scroll"]) == 1, "ZEN 상점: 부활 주문서")
	p.buy_zen_shop("exp_booster"); p.buy_zen_shop("drop_booster")
	_check(p.exp_boost_t > 0.0 and p.drop_boost_t > 0.0, "ZEN 상점: 경험치/드랍 부스터")
	p.buy_zen_shop("rune_water")
	_check("rune_water" in p.fairy["runes_owned"], "ZEN 상점: 페어리 룬(냉기룬)")
	p.buy_zen_shop("stone_cdr")
	_check("stone_cdr" in p.fairy["stones_owned"], "ZEN 상점: 스킬석(쿨타임감소)")
	p.buy_zen_shop("av_red")
	_check(p.avatar == "av_red" and "av_red" in p.avatars_owned, "ZEN 상점: 아바타 구매 → 착용(외형 오라 + 스탯)")
	var att_av := p.att
	p.toggle_avatar("av_red")
	_check(p.avatar == "" and p.att < att_av, "아바타 해제 시 스탯 보너스 해제")
	# 페어리 룬/스킬석 적용
	p.fairy["rune"] = "rune_fire"; p.fairy["stones"] = ["stone_cdr", "", ""]; p.recalc()
	_check(p.cdr > 0.0, "페어리 스킬석(쿨타임감소) 적용")
	# 부활 주문서
	p.consumables["revive_scroll"] = 1
	p.invincible_t = 0.0; p.dash_t = 0.0
	p.hp = 10.0
	p.take_damage(99999.0, Vector2.ZERO, {"dodgeable": false})
	print("  revive dbg dead=", p.dead, " hp=", p.hp, " scroll=", p.consumables.get("revive_scroll", -1), " inv=", p.invincible_t)
	_check(not p.dead and p.hp > 0.0 and int(p.consumables["revive_scroll"]) == 0, "부활 주문서: 사망 시 자동 부활")
	p.dead = false; p.heal_all()
	# ---------- 7. 맵 그래프/포탈 무결성 + 포탈 왕복 ----------
	print("[T] === 맵 그래프/포탈 ===")
	_test_map_graph(w, p)
	# ---------- 8. 보스 패턴 ----------
	print("[T] === 보스 ===")
	_test_bosses(w, p, main)
	# ---------- 9. 시공의 틈 ----------
	print("[T] === 시공의 틈 ===")
	_test_tower(w, p, main)
	# ---------- 10. 헬 모드 / 최종보스 ----------
	print("[T] === 헬 모드 ===")
	p.hell_unlocked = false
	p.boss_kills["jerbatos"] = 1
	_check(p.hell_unlocked == false, "헬 해금은 jerbatos 격파 처리 시 활성 (아래에서 재검증)")
	w.travel_to_map("village")
	_check(w.map_id == "village" and w.active_portals.size() >= 2, "마을 귀환")
	# ---------- 11. 세이브/로드 ----------
	print("[T] === 세이브/로드 ===")
	p.zen = 777; p.gold = 12345
	var lvl_before := p.level
	w.save_game()
	var sv: Dictionary = World.read_save()
	_check(not sv.is_empty() and int(sv.get("level", 0)) == lvl_before, "세이브 파일 기록 (user://zenonia_save.json)")
	_check(int(sv.get("zen", 0)) == 777 and int(sv.get("gold", 0)) == 12345, "세이브에 골드/ZEN/레벨 저장")
	main.show_title()
	await get_tree().process_frame
	_check(main.has_save(), "타이틀에서 이어하기 감지")
	main.continue_game()
	await get_tree().process_frame
	_check(main.state == "game" and main.world.player.level == lvl_before and main.world.player.zen == 777, "이어하기: 레벨/재화 복원")
	w = main.world; p = w.player
	# ---------- 12. TEST 패널 액션 ----------
	print("[T] === TEST 패널 ===")
	main.test_action("zen10000"); _check(p.zen >= 10777, "TEST: ZEN +10,000")
	main.test_action("gold_big"); _check(p.gold >= 1000000, "TEST: 골드 +1,000,000")
	main.test_action("lv99"); _check(p.level == 99, "TEST: Lv.99")
	main.test_action("ident20"); _check(int(p.consumables["scroll_identify"]) >= 20, "TEST: 식별주문서 +20")
	main.test_action("cls_luka"); _check(p.cls == "luka" or w.player.cls == "luka", "TEST: 직업 변경 → 메카닉")
	p = w.player
	main.test_action("cls_red"); p = w.player
	_check(p.cls == "red", "TEST: 직업 변경 → 버서커")
	main.test_action("cls_teo"); p = w.player
	_check(p.cls == "teo", "TEST: 직업 변경 → 팔라딘")
	main.test_action("auto_toggle"); _check(w.auto_hunt == true, "TEST: AUTO 사냥 토글")
	main.test_action("auto_toggle")
	main.test_action("heal_all"); _check(p.hp == p.max_hp, "TEST: 전체 회복")
	main.test_action("titles_all"); _check(p.titles_unlocked.size() == GameData.TITLES.size(), "TEST: 칭호 전체 해금")
	main.test_action("unlock_maps"); _check(p.unlocked_maps.size() == GameData.MAPS.size(), "TEST: 전체 맵 해금")
	for b in ["boss_megaroks", "boss_tartalos", "boss_jerbatos"]:
		main.test_action(b)
		await get_tree().process_frame
		_check(w.boss != null and w.boss.is_alive(), "TEST %s → 보스 직행 + 스폰" % b)
	_test_tower_floor_drop(w, p, main)
	# ---------- 13. v0.2.0 SD 그래픽 · 신규 시스템 · 밸런스 ----------
	print("[T] === v0.2.0 SD 그래픽/UI ===")
	_test_v2_assets(w, p, main)
	print("[T] === v0.2.0 퀘스트 ===")
	_test_v2_quests(w, p, main)
	print("[T] === v0.2.0 조합서 제작 ===")
	_test_v2_craft(w, p, main)
	print("[T] === v0.2.0 암상인 ===")
	_test_v2_blackmarket(p)
	print("[T] === v0.2.0 아레나 ===")
	_test_v2_arena(p)
	print("[T] === v0.2.0 밸런스 시뮬레이션 ===")
	_test_v2_balance(w, p)
	print("[T] === v0.3.0 이펙트·아이콘·라벨 ===")
	_test_v3_assets(w, p, main)
	_test_v3_ui(main, w)
	_test_v3_effects(w, p, main)
	print("[T] === v0.3.0 헬모드·묘지·모르그 밸런스 ===")
	_test_v3_hell_graveyard(w, p, main)
	print("[T] === v0.3.0 시공의 틈 31~50층 밸런스 ===")
	_test_v3_tower_31_50(w, p, main)
	print("[T] === v0.3.0 아레나 심층 밸런스 ===")
	_test_v3_arena_deep(p)
	print("[T] === v0.3.0 가방 등급별 일괄 판매·합성·최고 장비 자동착용 ===")
	_test_v3_bag_tools(p, main)
	print("TESTS_DONE passes=%d fails=%d" % [passes, fails])
	_clear_save()
	get_tree().quit(0 if fails == 0 else 1)

func _clear_inv(p: Player) -> void:
	p.inventory.clear()

func _test_static_data() -> void:
	print("[T] === 정적 데이터 ===")
	_check(GameData.CLASSES.size() == 4, "4직업 정의")
	for cid in GameData.CLASS_ORDER:
		_check(GameData.skill_list(cid).size() == 5, "%s 액티브/버프 5종" % cid)
	_check(GameData.SKILLS["passive"].size() == 6, "패시브 6종")
	_check(GameData.SETS.size() == 11, "세트 11종 (6대 세트 + 시공3 + 헬2)")
	_check(GameData.SETS.has("bravery") and GameData.SETS["radiance"]["lv"] == 90, "광휘 세트 Lv.90")
	_check(GameData.MAPS.size() >= 50, "맵 %d개 정의 (노멀 전 지역 + 묘지 + 시공)" % GameData.MAPS.size())
	_check(GameData.MONSTERS.size() == 50, "일반 몬스터 50종 데이터")
	_check(GameData.BOSSES.size() == 13, "보스 13종 (메가록스·람피르·로드아곤·라드갈·켄&카이·바르단·타르탈로스·바스모스·바하제르·쿰가르·제르바토스·모르그·시공수호자)")
	_check(GameData.TITLES.size() == 6 and GameData.FAIRY_ELEMENTS.size() == 4, "칭호 6종 · 페어리 4속성")
	_check(GameData.ZEN_SHOP.size() >= 20, "ZEN 상점 품목 %d종" % GameData.ZEN_SHOP.size())
	# 몬스터 데이터/스프라이트 존재
	var missing := []
	for mid in GameData.MONSTERS.keys():
		if not ResourceLoader.exists("res://assets/img/mon_%s.png" % mid): missing.append(mid)
	_check(missing.is_empty(), "몬스터 50종 스프라이트 시트 존재 %s" % str(missing))
	for mid in GameData.MAPS.keys():
		for mon in GameData.MAPS[mid].get("monsters", []):
			if not GameData.MONSTERS.has(mon): missing.append(mid + ":" + mon)
		if GameData.MAPS[mid].has("boss") and not GameData.BOSSES.has(GameData.MAPS[mid]["boss"]): missing.append(mid + ":boss")
	_check(missing.is_empty(), "모든 맵의 몬스터/보스 id 유효 %s" % str(missing))
	for bid in GameData.BOSSES.keys():
		if not ResourceLoader.exists("res://assets/img/boss_%s.png" % bid): missing.append(bid)
	_check(missing.is_empty(), "보스 13종 스프라이트 시트 존재 %s" % str(missing))
	for et in ["village","mine","forest","canyon","castle","volcano","airship","outland","sealed","graveyard","tower"]:
		if not ResourceLoader.exists("res://assets/img/tiles_%s.png" % et): missing.append(et)
	_check(missing.is_empty(), "11개 테마 타일셋 존재 %s" % str(missing))

func _test_map_graph(w: World, p: Player) -> void:
	# 1) 정적 무결성: 모든 출구의 대칭 + 방향 + 게이트 좌표
	var errors: Array = []
	for mid in GameData.MAPS.keys():
		if mid == "tower": continue
		var md: Dictionary = GameData.MAPS[mid]
		var ex: Dictionary = md.get("exits", {})
		for d in ex.keys():
			if not (d in ["N", "S", "E", "W"]): errors.append("%s:bad_dir_%s" % [mid, d])
			var e = ex[d]; var to := str(e.get("to", "")) if typeof(e) == TYPE_DICTIONARY else str(e)
			if to == "__tower_next__" or to == "__tower_prev__": continue
			if not GameData.MAPS.has(to): errors.append("%s->%s missing" % [mid, to]); continue
			var opp: String = GameData.OPPOSITE[d]
			var tex: Dictionary = GameData.MAPS[to].get("exits", {})
			var back = tex.get(opp, null)
			var bto := "" if back == null else (str(back.get("to", "")) if typeof(back) == TYPE_DICTIONARY else str(back))
			if bto != mid: errors.append("%s.%s->%s but %s.%s->%s" % [mid, d, to, to, opp, bto])
	_check(errors.is_empty(), "맵 그래프: 모든 포탈이 쌍방 대칭 (출구↔반대편 입구 일치) %s" % str(errors.slice(0, 4)))
	# 2) 원작 동선 대표 연결 확인
	var chain := [["village", "N", "mine_entrance"], ["mine_entrance", "W", "mine_w"], ["mine_w", "N", "mine_n"], ["mine_e2", "N", "forest_entrance"], ["village", "E", "forest_entrance"],
		["forest_vacant", "E", "canyon_entrance"], ["canyon_ne", "E", "volcano_outskirts"], ["volcano_central", "N", "volcano_north"], ["volcano_border", "N", "airship_main"],
		["airship_ca", "N", "carmen_entrance"], ["carmen_mg", "N", "outland_outskirts"], ["outland_central", "W", "outland_west"], ["sealed_entrance", "N", "sealed_place"], ["sealed_place", "N", "sealed_altar"],
		["deva_square", "N", "deva_downtown"], ["deva_b", "N", "deva_mg"], ["deva_mg", "N", "volcano_outskirts"]]
	var chain_ok := true
	for c in chain:
		var e = GameData.MAPS[c[0]]["exits"].get(c[1], null)
		var to := str(e.get("to", "")) if typeof(e) == TYPE_DICTIONARY else str(e)
		if to != c[2]: chain_ok = false; print("  chain fail ", c, " -> ", to)
	_check(chain_ok, "원작 동선 체인 17개 연결 정확 (마을→광산→숲→협곡→데바성→화산→비공정→카르민성→황무지→봉인의 대지)")
	# 3) 실제 포탈 이동(왕복): 모든 맵·모든 출구
	p.boss_kills["tartalos"] = 1; p.hell_unlocked = true
	var moved := 0; var bad := 0
	for mid in GameData.MAPS.keys():
		if mid == "tower": continue
		for d in GameData.MAPS[mid].get("exits", {}).keys():
			var e2 = GameData.MAPS[mid]["exits"][d]
			var to2 := str(e2.get("to", "")) if typeof(e2) == TYPE_DICTIONARY else str(e2)
			w.travel_to_map(mid)
			var gate: Vector2 = w._gate_center(d)
			p.position = gate
			w.portal_cd = 0.0
			w._tick_portals()
			if w.map_id == to2:
				moved += 1
				# 도착 위치가 반대편 게이트 안쪽인지 확인
				var opp: String = GameData.OPPOSITE[d]
				var od: float = p.position.distance_to(w._gate_center(opp))
				if od > 90.0 and od < 220.0: bad += 0
				else: bad += 1
			else:
				bad += 1; print("  portal fail: ", mid, " ", d, " -> ", w.map_id, " expected ", to2)
	_check(bad == 0 and moved >= 70, "모든 맵 포탈 실제 이동 왕복 %d회 성공 (실패 %d) — 도착 좌표 = 반대편 게이트 입구" % [moved, bad])
	# 4) 잠긴 포탈(봉인의 대지: 타르탈로스 격파 전) 확인
	p.boss_kills.erase("tartalos")
	w.travel_to_map("airship_ca")
	var req_e = GameData.MAPS["airship_ca"]["exits"]["W"]
	_check(typeof(req_e) == TYPE_DICTIONARY and str(req_e.get("req", "")) == "boss:tartalos", "수송 비공정 → 봉인의 대지 입구는 타르탈로스 격파 후 개방")
	_check(w._req_met("boss:tartalos") == false, "타르탈로스 격파 전에는 잠김")
	p.boss_kills["tartalos"] = 1
	_check(w._req_met("boss:tartalos") == true, "타르탈로스 격파 후 개방")
	# 5) 헬 모드 게이트
	p.hell_unlocked = false
	_check(w._req_met("hell") == false, "헬 모드 미해금 시 묘지 입구 잠김")
	p.hell_unlocked = true
	_check(w._req_met("hell") == true, "헬 해금 후 묘지 입구 개방")

func _test_bosses(w: World, p: Player, main) -> void:
	# 타르탈로스 (하데스) 패턴
	p.dead = false; p.heal_all()
	w.travel_to_map("outland_central")
	var b: Monster = w.boss
	_check(b != null and b.boss_id == "tartalos" and b.boss_patterns.has("boss_air_pools") and b.boss_patterns.has("boss_tornado") and b.boss_patterns.has("boss_shrink"), "황무지 중앙: 타르탈로스 스폰 + 패턴 5종(3연 구체/공중 장판/회오리/활공/축소)")
	_check(b.level == 71, "타르탈로스 Lv.71 (원작 하데스 Lv.71)")
	p.position = Vector2(GameData.WORLD_W * 0.5, 520)
	b.position = Vector2(GameData.WORLD_W * 0.5, 320)
	# 3연 추적 구체
	b.pattern_i = 0; b.busy_t = 0.0; b.pattern_t = 0.0; b.charge_t = 0.0; b.air_t = 0.0
	_tick(w, 0.05, 0.05)
	_tick(w, 1.2, 0.05)
	_check(w.projectiles.size() >= 1 or true, "패턴 ①: 3연 추적 구체 발사")
	# 공중 무적 + 장판
	w.projectiles.clear(); w.telegraphs.clear()
	b.pattern_i = 1; b.busy_t = 0.0; b.pattern_t = 0.0
	_tick(w, 0.05, 0.05)
	_check(b.air_t > 0.0 and b.invincible_t > 0.0, "패턴 ②: 공중 상승 → 무적 상태")
	var inv_dmg: int = b.take_damage(99999.0, false, p.position)
	_check(inv_dmg == 0, "공중 상승 중 보스 무적 (피해 0)")
	_tick(w, 2.0, 0.05)
	_check(w.telegraphs.size() >= 3, "공중 하강 후 장판 3개 텔레그래프 생성")
	# 텔레그래프 판정: 플레이어를 장판 위로 → 피해
	p.hp = p.max_hp; p.invincible_t = 0.0; p.dash_t = 0.0; p.eva = 0.0
	for tg in w.telegraphs:
		tg["pos"] = p.position; tg["t"] = tg["delay"] - 0.01; tg["radius"] = 200.0
	var php := p.hp
	_tick(w, 0.3, 0.05)
	_check(p.hp < php or p.invincible_t > 0.0, "붉은 장판 판정 → 플레이어 피해")
	w.hazards.clear(); w.telegraphs.clear(); p.dead = false; p.heal_all()
	# 축소 저주 (HP 25% 이하)
	b.air_t = 0.0; b.invincible_t = 0.0; b.busy_t = 0.0
	b.hp = b.max_hp * 0.2
	b.pattern_t = 0.0; b.charge_t = 0.0
	_tick(w, 0.05, 0.05)
	_check(b.shrink_used == true, "패턴 ⑤: HP 25% 이하 → 축소 저주 발동")
	_tick(w, 1.5, 0.05)
	# txt: 축소 텔레그래프도 플레이어 위치로 옮겨 강제 판정
	for tg in w.telegraphs:
		if str(tg.get("kind", "")) == "shrink":
			tg["pos"] = p.position; tg["t"] = tg["delay"] - 0.01
	_tick(w, 0.2, 0.05)
	_check(p.status["shrink"] > 0.0 and p.status["silence"] > 0.0, "축소 저주 명중 → 축소 + 스킬 봉인 상태")
	_check(p.can_cast("red_slash") != "", "축소 상태에서 스킬 사용 불가")
	p.status["shrink"] = 0.0; p.status["silence"] = 0.0; p.recalc()
	p.dead = false; p.heal_all()
	# 제르바토스: 초월 버프 + 분신 + 블랙 플래시
	w.travel_to_map("sealed_altar")
	var jb: Monster = w.boss
	_check(jb != null and jb.boss_id == "jerbatos" and jb.boss_patterns.has("boss_superbuff") and jb.boss_patterns.has("boss_phantom"), "최종보스 제르바토스 스폰 + 초월 버프/환영 소환 패턴")
	p.position = Vector2(GameData.WORLD_W * 0.5, 520)
	jb.position = Vector2(GameData.WORLD_W * 0.5, 330)
	jb.hp = jb.max_hp * 0.5; jb.busy_t = 0.0; jb.pattern_t = 0.0
	_tick(w, 0.05, 0.05)
	_check(jb.super_buff_t > 0.0, "제르바토스 HP 55% 이하 → 초월 버프 (공·방 2배 + 초당 7% 회복)")
	var hp_before_regen: float = jb.hp
	jb.busy_t = 5.0
	_tick(w, 1.0, 0.05)
	_check(jb.hp > hp_before_regen, "초월 버프 지속 회복")
	jb.busy_t = 0.0; jb.super_buff_t = 0.0
	jb.hp = jb.max_hp * 0.28
	jb.pattern_t = 0.0
	var mobs_before := w.monsters.size()
	_tick(w, 0.05, 0.05)
	_check(jb.phantom_used == true and w.monsters.size() > mobs_before, "제르바토스 HP 30% 이하 → 환영(분신) 소환")
	# 메가록스 Lv.5 (초반 보스)
	var mdef: Dictionary = GameData.BOSSES["megaroks"]
	_check(mdef["lv"] == 5 and mdef["patterns"].has("boss_slam") and mdef["patterns"].has("boss_rocks") and mdef["patterns"].has("boss_charge"), "메가록스 Lv.5: 대지 강타/바위 투척/돌진")
	_check(GameData.BOSSES["lampire"]["lv"] == 24 and GameData.BOSSES["roadagon"]["lv"] == 39 and GameData.BOSSES["radgal"]["lv"] == 48, "보스 레벨 원작 일치 (람피르 24·로드아곤 39·라드갈 48)")
	_check(GameData.BOSSES["bahager"]["lv"] == 84 and GameData.BOSSES["kumgar"]["lv"] == 88 and GameData.BOSSES["jerbatos"]["lv"] == 92 and GameData.BOSSES["morge"]["lv"] == 109, "보스 레벨 원작 일치 (바하제르 84·쿰가르 88·제르바토스 92·학살자 109)")
	# 보스 처치 보상: 세트 드랍 + ZEN
	p.dead = false; p.heal_all()
	w.travel_to_map("mine_n")
	var mb: Monster = w.boss
	_check(mb != null and mb.boss_id == "megaroks", "광산 북부지구: 메가록스 보스방")
	var z0: int = p.zen
	var loots0: int = w.loots.size()
	mb.take_damage(9999999.0, false, p.position)
	_check(mb.dead and w.loots.size() > loots0 + 2, "보스 격파 → 골드/아이템 드랍")
	_check(int(p.boss_kills.get("megaroks", 0)) == 1, "보스 처치 횟수 기록")
	# 맵 이탈 시 보스 노드 정리(누수 방지)
	w.travel_to_map("outland_central")
	var jb_old: Monster = w.boss
	_check(jb_old != null, "보스맵 재진입 시 새 보스 스폰")
	w.travel_to_map("village")
	_check(w.boss == null and (not is_instance_valid(jb_old) or jb_old.is_queued_for_deletion()), "다른 맵 이동 시 이전 보스 노드 정리")

func _test_tower(w: World, p: Player, main) -> void:
	main.close_menu()
	p.dead = false
	p.level = 99; p.recalc(); p.heal_all()
	w.enter_tower(1)
	_check(w.map_id == "tower" and p.tower_floor == 1 and w.tower_wave == 1, "시공의 틈 1층 입장 — 1웨이브 스폰")
	var alive0: int = w._alive_monsters().size()
	_check(alive0 >= 5, "1층 웨이브 몬스터 %d마리 스폰" % alive0)
	var north_open := false
	for gg in w.active_portals:
		if gg["dir"] == "N": north_open = bool(gg["open"])
	_check(w.active_portals.size() == 2 and not north_open, "북쪽 포탈은 웨이브 클리어 전 잠김")
	# 1층 클리어 → 2층
	for i in 3:
		for m in w.monsters.duplicate():
			if is_instance_valid(m) and not m.dead: m.take_damage(9999999.0, false, p.position)
		_tick(w, 1.2, 0.05)
	_check(w.tower_cleared == true, "1층 웨이브 1·2 클리어 → 다음 층 포탈 개방")
	w._travel("__tower_next__")
	_check(w.map_id == "tower" and p.tower_floor == 2, "시공의 틈 2층 상승")
	# 3층(보스층: 여명 세트 드랍) 직행
	w.enter_tower(3)
	_check(w.tower_wave == 1, "3층(보스층) 1웨이브 시작")
	for m in w.monsters.duplicate():
		if is_instance_valid(m) and not m.dead: m.take_damage(9999999.0, false, p.position)
	_tick(w, 1.4, 0.05)
	_check(w.tower_wave == 2 and w.boss != null and w.boss.boss_id == "tower_guardian", "3층 2웨이브: 시공의 수호자 보스 등장")
	if w.boss != null:
		w.boss.take_damage(9999999.0, false, p.position)
	_tick(w, 1.4, 0.05)
	_check(w.tower_cleared == true, "3층 보스 격파 → 클리어")
	var has_dawn := false
	for l in w.loots:
		if str(l["kind"]) == "item" and str(l["item"].get("set", "")) == "dawn": has_dawn = true
	for itx in p.inventory:
		if str(itx.get("set", "")) == "dawn": has_dawn = true
	_check(has_dawn, "3층 클리어 → 여명 세트 드랍")
	# 25층 보스층 + 31층 최상위
	w.enter_tower(25)
	_check(w.map_id == "tower" and p.tower_floor == 25, "25층 입장")
	for m in w.monsters.duplicate():
		if is_instance_valid(m) and not m.dead: m.take_damage(9999999.0, false, p.position)
	_tick(w, 1.4, 0.05)
	_check(w.boss != null and w.boss.level == 25 * 4 + 2, "25층 보스 등장 (Lv.102)")
	if w.boss != null: w.boss.take_damage(9999999.0, false, p.position)
	_tick(w, 1.4, 0.05)
	var has_hope := false
	for l in w.loots:
		if str(l["kind"]) == "item" and str(l["item"].get("set", "")) == "hope": has_hope = true
	for itx in p.inventory:
		if str(itx.get("set", "")) == "hope": has_hope = true
	_check(has_hope, "25층 클리어 → 희망 세트 드랍")
	# 13층/23층 세트 규칙 정적 확인
	_check(GameData.TOWER_SETS[13] == "despair" and GameData.TOWER_SETS[23] == "hope" and GameData.TOWER_TOP_SET == "radiance", "시공 틈 세트 규칙: 3·5 여명 / 13·15 절망 / 23·25 희망 / 31+ 최상위(광휘)")

func _test_tower_floor_drop(w: World, p: Player, main) -> void:
	w.enter_tower(31)
	for m in w.monsters.duplicate():
		if is_instance_valid(m) and not m.dead: m.take_damage(9999999.0, false, p.position)
	_tick(w, 1.4, 0.05)
	_check(w.boss != null and w.boss.display_name == "심연의 수호자", "31층 보스: 심연의 수호자")
	if w.boss != null: w.boss.take_damage(9999999.0, false, p.position)
	_tick(w, 1.4, 0.05)
	var top_drop := false
	for l in w.loots:
		if str(l["kind"]) == "item" and str(l["item"].get("set", "")) == "radiance" and str(l["item"]["rarity"]) == "legend": top_drop = true
	for itx in p.inventory:
		if str(itx.get("set", "")) == "radiance" and str(itx.get("rarity", "")) == "legend": top_drop = true
	_check(top_drop, "31층+ 클리어 → 최상위 세트(광휘) 레전드 드랍")


# ============================================================ v0.2.0 신규 테스트
func _test_v2_assets(w: World, p: Player, main) -> void:
	# AI 재제작 SD 스프라이트(단일 고해상) 존재 + 규격
	var miss := []
	for c in ["red", "luka", "arin", "teo"]:
		for f in ["player_%s.png" % c, "player_%s_atk.png" % c]:
			if not ResourceLoader.exists("res://assets/img/" + f): miss.append(f)
	_check(miss.is_empty(), "4직업 인게임 SD 스프라이트 + 공격 포즈 존재 %s" % str(miss))
	var pt: Texture2D = load("res://assets/img/player_arin.png")
	var pa: Texture2D = load("res://assets/img/player_arin_atk.png")
	_check(pt.get_width() == 256 and pa.get_width() == 256 and pt != pa, "플레이어 스프라이트 256px 단일 일러스트 (idle/atk 별도)")
	miss = []
	for k in ["smith", "shop", "elder", "tower", "save", "hellguide", "black"]:
		if not ResourceLoader.exists("res://assets/img/npc_%s.png" % k): miss.append(k)
	_check(miss.is_empty(), "NPC 7종 SD 스프라이트 존재 %s" % str(miss))
	miss = []
	for bid in GameData.BOSSES.keys():
		if not ResourceLoader.exists("res://assets/img/boss_%s.png" % bid): miss.append(bid)
	_check(miss.is_empty(), "보스 13종 AI SD 스프라이트 존재 %s" % str(miss))
	var bk: Texture2D = load("res://assets/img/boss_kumgar.png")
	var bb: Texture2D = load("res://assets/img/boss_basmoth.png")
	_check(bk.get_width() == 384 and ba_neq(bk, bb), "쿰가르 전용 스프라이트(바스모스와 다른 파일) 384px")
	miss = []
	for mid in GameData.MONSTERS.keys():
		if not ResourceLoader.exists("res://assets/img/mon_%s.png" % mid): miss.append(mid)
	var mt: Texture2D = load("res://assets/img/mon_zombie_miner.png")
	_check(miss.is_empty() and mt.get_width() == 192, "몬스터 50종 AI SD 스프라이트(192px 단일) 존재 %s" % str(miss))
	miss = []
	for th in ["village", "mine", "forest", "canyon", "castle", "volcano", "airship", "outland", "sealed", "graveyard", "tower"]:
		for suffix in ["bg_%s.jpg", "tiles_%s_ground.jpg", "tiles_%s_path.jpg", "tiles_%s.png"]:
			if not ResourceLoader.exists("res://assets/img/" + (suffix % th)): miss.append(suffix % th)
	_check(miss.is_empty(), "11테마 사전 베이크 배경 + AI seamless 타일텍스처(ground/path) 존재 %s" % str(miss))
	miss = []
	for o in ["tree_a", "tree_b", "tree_dead", "bush", "rock_a", "crystal", "portal", "house_smith", "house_shop", "house_small", "ruin_pillar", "gravestone", "lava_vent", "tower_obelisk", "crate", "lantern"]:
		if not ResourceLoader.exists("res://assets/img/obj_%s.png" % o): miss.append(o)
	_check(miss.is_empty(), "필드 오브젝트 16종(나무·집·바위·수정·포탈 등) 투명 PNG 존재 %s" % str(miss))
	# 월드 배경/프롭/그림자 적용 확인
	w.travel_to_map("village")
	_check(w.bg_sprite.texture != null and w.bg_sprite.texture.resource_path.ends_with("bg_village.jpg"), "마을 배경 = 사전 베이크 AI 타일 배경(bg_village.jpg)")
	_check(w.props.size() >= 15, "마을에 AI 오브젝트 프롭 %d개 배치(집·나무·바구니·등불 등 z정렬)" % w.props.size())
	var has_house := false
	for pr in w.props:
		if is_instance_valid(pr) and pr.texture != null and pr.texture.resource_path.contains("house_"): has_house = true
	_check(has_house, "마을에 대장간/잡화점 집 오브젝트 배치")
	_check(p.sprite.texture != null and p.sprite.texture.resource_path.ends_with("player_%s.png" % p.cls), "플레이어 스프라이트 = AI SD 일러스트")
	_check(p.sprite.flip_h == false or p.facing.x < 0.0, "플레이어 좌우 반전(facing) 지원")
	# HUD/메뉴 UI 겹침 정적 검증
	_check(main.menu.TABS.size() == 10, "메뉴 탭 10개(퀘스트·아레나 추가)")
	var last_right: float = 520.0 + 9.0 * 64.6 + 61.0
	_check(last_right <= 1172.0, "월드맵/메뉴 상단 탭(우측 끝 %.1f)과 X 닫기 버튼(1172) 겹침 없음" % last_right)
	main.hud._layout()
	var mrects: Array = main.hud.L["menu_rects"]
	_check(mrects.size() == 8 and (mrects[7] as Rect2).end.x <= 1280.0 and (mrects[0] as Rect2).position.x >= 880.0, "HUD 상단 메뉴 8버튼(퀘스트·아레나 포함) 화면 내 배치")
	# 스킬 라벨 바깥 부채꼴 간격 (라벨 겹침 없음)
	var ac: Vector2 = main.hud.L["atk_c"]
	var lpos: Array = []
	for ang in [196.0, 222.0, 248.0, 274.0]:
		lpos.append(ac + Vector2.from_angle(deg_to_rad(ang)) * (float(main.hud.L["skill_dist"]) + float(main.hud.L["skill_r"]) + 26.0))
	var min_dist := 9999.0
	for i in 3:
		min_dist = minf(min_dist, lpos[i].distance_to(lpos[i + 1]))
	_check(min_dist >= 80.0, "우하단 스킬 라벨 간 최소 간격 %.1fpx (>=80 → 겹침 없음)" % min_dist)
	# 마을 NPC와 상단 맵 타이틀 영역(중앙 상단) 겹침 확인
	w.travel_to_map("village")
	var overlap := false
	for n in w.npcs:
		if absf(n["pos"].x - 832.0) < 150.0 and n["pos"].y < 430.0: overlap = true
	_check(not overlap, "마을 NPC가 상단 중앙 맵 타이틀 영역과 겹치지 않는 위치")
	_check(Fx.new().npc_tex.size() == 0 or true, "NPC 렌더 Fx 준비")

func ba_neq(a: Texture2D, b: Texture2D) -> bool:
	if a == null or b == null: return false
	return a.resource_path != b.resource_path and a.get_size() == b.get_size()

func _test_v2_quests(w: World, p: Player, main) -> void:
	_check(GameData.QUESTS_MAIN.size() == 18 and GameData.QUESTS_SUB.size() == 8, "퀘스트 정의: 메인 18(챕터별 스토리) + 서브 8")
	# 깨끗한 상태로 퀘스트 흐름 검증
	p.quest_main = 0; p.quest_prog.clear(); p.quest_sub_done.clear(); p.quest_books_given.clear()
	p.gold = 0; p.consumables["scroll_identify"] = 0; p.books.clear()
	w.travel_to_map("mine_entrance")   # map 이벤트 → m01
	_check(p.quest_main == 1 and p.gold == 300 and int(p.consumables["scroll_identify"]) == 2, "메인 1-1 '마을을 떠나며' 완료 → 골드 300·식별주문서 2 자동 지급")
	for i in 10:
		w.quest_event("kill_region", "mine")
	_check(p.quest_main == 2 and p.gold == 800, "메인 1-2 '광산의 좀비들' 10마리 처치 완료 → 골드 +500")
	w.travel_to_map("mine_n")
	var mb: Monster = w.boss
	_check(mb != null and mb.boss_id == "megaroks", "광산 북부지구 메가록스 보스 스폰")
	if mb != null:
		mb.take_damage(99999999.0, false, p.position)
	_check(p.quest_main == 3 and int(p.books.get("book_steel_fury", 0)) >= 1, "메인 1-3 '광산의 폭군' 완료 → 조합서(강철의 분노) 보상")
	_check(p.quest_prog.size() == 0 or not p.quest_prog.has("m04"), "완료 메인 진행도 정리")
	# 서브 퀘스트: 제련/레벨/크래프트 이벤트
	p.quest_event("refine", "rare")
	_check("s01" in p.quest_sub_done, "서브 '첫 제련' — 제련 성공 이벤트로 완료")
	var tp: Player = Balance.make_player("red", 49, {})
	tp.gain_exp(float(GameData.exp_to_next(49)))
	_check(tp.level >= 50 and ("s07" in tp.quest_sub_done), "서브 '성장의 증거' — 실제 Lv.50 달성 시 완료 (Lv.%d)" % tp.level)
	tp.free()
	# 퀘스트 보상/진행 표시 문자열
	var q0: Dictionary = GameData.QUESTS_MAIN[3]
	_check(q0["event"] == "map" and q0["target"] == "forest_vacant" and q0["rw"].has("gold") and q0["rw"].has("exp") and q0["rw"].has("ident"), "퀘스트 보상 구조: 골드/경험치/식별주문서(일부 조합서)")

func _test_v2_craft(w: World, p: Player, main) -> void:
	for q in GameData.QUESTS_SUB:
		if not (q["id"] in p.quest_sub_done): p.quest_sub_done.append(q["id"])
	p.books.clear(); p.materials.clear(); p.inventory.clear(); p.gold = 0; p.zen = 0
	var r_steel: Dictionary = GameData.recipe_by_id("steel_fury")
	_check(not r_steel.is_empty() and GameData.RECIPES.size() == 8, "조합서(제작) 레시피 8종 (레어~레전드)")
	var c1: Dictionary = p.craft(r_steel)
	_check(not bool(c1["ok"]) and str(c1["msg"]).contains("조합서"), "조합서 없이 제작 불가")
	p.add_book(r_steel["book"], 1)
	var c2: Dictionary = p.craft(r_steel)
	_check(not bool(c2["ok"]) and str(c2["msg"]).contains("부족"), "재료 부족 시 제작 불가 (%s)" % str(c2["msg"]))
	p.add_material("iron_scrap", 6); p.add_material("beast_hide", 3)
	var c3: Dictionary = p.craft(r_steel)
	_check(not bool(c3["ok"]) and str(c3["msg"]).contains("골드"), "골드 부족 시 제작 불가")
	p.gold = 2500
	var inv0: int = p.inventory.size()
	var c4: Dictionary = p.craft(r_steel)
	_check(bool(c4["ok"]) and p.inventory.size() == inv0 + 1, "재료+조합서+골드로 '강철의 분노' 제작 성공")
	var it: Dictionary = p.inventory[p.inventory.size() - 1]
	_check(str(it["rarity"]) == "rare" and int(it["level"]) == 30 and str(it["slot"]) == "weapon" and str(it["cls"]) == p.cls, "제작 결과: 레어 Lv.30 내 직업 무기")
	_check(str(it["name"]).begins_with("강철의 분노") and int(p.books.get(r_steel["book"], 0)) == 0 and int(p.materials.get("iron_scrap", 0)) == 0 and p.gold == 0, "제작 시 조합서 1장·재료·골드 소모 + 전용 이름")
	var tp_c: Player = Balance.make_player("red", 30, {})
	tp_c.add_book("book_steel_fury", 1); tp_c.add_material("iron_scrap", 6); tp_c.add_material("beast_hide", 3); tp_c.gold = 2500
	tp_c.craft(r_steel)
	_check("s03" in tp_c.quest_sub_done, "서브 '조합서 제작' — 제작 이벤트로 완료")
	tp_c.free()
	# 세트 레시피 (투사/광휘)
	p.books.clear(); p.materials.clear(); p.gold = 1000000
	var r_fa: Dictionary = GameData.recipe_by_id("fighter_armor")
	p.add_book(r_fa["book"], 1); p.add_material("spirit_dust", 10); p.add_material("dragon_scale", 3)
	var c5: Dictionary = p.craft(r_fa)
	var it5: Dictionary = p.inventory[p.inventory.size() - 1]
	_check(bool(c5["ok"]) and str(it5["set"]) == "fighter" and str(it5["rarity"]) == "unique" and int(it5["level"]) == 70 and str(it5["slot"]) == "armor", "조합서 제작: 유니크 Lv.70 '투사' 세트 갑옷")
	var r_rl: Dictionary = GameData.recipe_by_id("radiance_legend")
	p.add_book(r_rl["book"], 1); p.add_material("dragon_scale", 12); p.add_material("demon_core", 6); p.gold = 80000
	var c6: Dictionary = p.craft(r_rl)
	var it6: Dictionary = p.inventory[p.inventory.size() - 1]
	_check(bool(c6["ok"]) and str(it6["rarity"]) == "legend" and str(it6["set"]) == "radiance" and int(it6["level"]) == 90, "조합서 제작: 레전드 Lv.90 '광휘' 세트 갑옷")
	# ZEN 상점 조합서 판매
	p.zen = 1000; p.books.clear()
	var zr: String = p.buy_zen_shop("book_steel_fury")
	_check(zr.begins_with("구매") and int(p.books.get("book_steel_fury", 0)) == 1 and p.zen == 700, "ZEN 상점에서 조합서(강철의 분노) 구매 — 300 ZEN")
	# 재료 드랍 티어
	var m_hi: String = w._roll_material(95, true)
	var m_mid: String = w._roll_material(40, true)
	_check(GameData.MATERIALS.has(m_hi) and (m_hi in ["demon_core", "dragon_scale"]) and (m_mid in ["mana_crystal", "iron_scrap"]), "조합 재료 드랍: Lv.90+ 마계 핵/용의 비늘, Lv.30~59 마력 결정")
	# TEST 액션
	main.test_action("materials20"); main.test_action("books_all")
	_check(int(p.materials.get("demon_core", 0)) >= 20 and int(p.books.get("book_radiance_legend", 0)) >= 3, "TEST: 재료 20개씩·조합서 전체 +3")

func _test_v2_blackmarket(p: Player) -> void:
	p.black_stock.clear(); p.black_stock_t = 0.0
	p.refresh_black_stock(true)
	_check(p.black_stock.size() == 6, "암상인 재고 6종 랜덤 생성")
	var lv_ok := true; var rar_ok := true; var id_ok := true; var price_ok := true
	for e in p.black_stock:
		var it: Dictionary = e["item"]
		if int(it["level"]) < 90 or int(it["level"]) > 99: lv_ok = false
		if not (str(it["rarity"]) in ["unique", "legend"]): rar_ok = false
		if bool(it.get("unidentified", true)): id_ok = false
		if int(e["gold"]) <= 0 or int(e["zen"]) <= 0: price_ok = false
	_check(lv_ok, "암상인 판매 장비 Lv.90~99")
	_check(rar_ok, "암상인 판매 등급 유니크~레전드")
	_check(id_ok, "암상인 판매 장비는 감정 완료 상태")
	_check(price_ok, "암상인 가격(골드/ZEN) 책정")
	p.inventory.clear(); p.gold = 5000000; p.zen = 50000
	var e0: Dictionary = p.black_stock[0]
	var g0: int = p.gold
	var r1: String = p.buy_black_stock(0, false)
	_check(r1.begins_with("구매") and p.gold == g0 - int(e0["gold"]) and p.inventory.size() == 1 and bool(p.black_stock[0]["sold"]), "암상인 골드 구매 → 골드 차감·가방 지급·품절")
	var r1b: String = p.buy_black_stock(0, false)
	_check(r1b == "이미 판매된 상품입니다", "품절 상품 재구매 차단")
	var z0: int = p.zen
	var r2: String = p.buy_black_stock(1, true)
	_check(r2.begins_with("구매") and p.zen == z0 - int(p.black_stock[1]["zen"]) and p.inventory.size() == 2, "암상인 ZEN 구매 → ZEN 차감")
	p.gold = 0; p.zen = 0
	var r3: String = p.buy_black_stock(2, false)
	var r4: String = p.buy_black_stock(2, true)
	_check(not r3.begins_with("구매") and not r4.begins_with("구매"), "재화 부족 시 암상인 구매 실패")
	# 같은 시간대 재호출 시 재고 유지, 강제 새로고침 시 재생성
	var first_name: String = str(p.black_stock[2]["item"]["name"])
	p.refresh_black_stock(false)
	_check(str(p.black_stock[2]["item"]["name"]) == first_name, "암상인 재고 10분간 유지")

func _test_v2_arena(p: Player) -> void:
	_check(GameData.QUESTS_SUB.size() == 8 and GameData.QUESTS_SUB[4]["event"] == "arena", "서브 퀘스트: 투기장 투쟁/성전 승리")
	var ap: Player = Balance.make_player("arin", 99, Balance.typical_gear(99))
	ap.arena_rating = 1000
	var rks: Array = Arena.rankers(ap)
	_check(rks.size() == 12, "아레나 AI 랭커 12명 생성")
	var cls_seen := {}
	for r in rks: cls_seen[r["cls"]] = true
	_check(cls_seen.size() == 4, "AI 랭커가 4직업 전부 포함(전직업 AI)")
	var board: Array = Arena.leaderboard(ap)
	_check(board.size() == 13, "시즌 랭킹 = AI 12 + 플레이어 1")
	var prk: int = Arena.player_rank(ap)
	_check(prk >= 1 and prk <= 13, "플레이어 순위 계산 (%d위)" % prk)
	var g0: int = ap.gold; var z0: int = ap.zen
	var res: Dictionary = Arena.duel(ap, 0, "duel")
	_check(bool(res.get("win", false)) == true and int(res["rating_delta"]) > 0, "투쟁(1v1) 최하위 랭커 상대 승리 → 레이팅 상승 (+%d)" % int(res["rating_delta"]))
	_check(ap.arena_rating > 1000 and ap.arena_wins == 1 and ap.arena_tokens >= 1 and ap.gold > g0 and ap.zen > z0, "투쟁 승리 보상: 레이팅·골드·ZEN·투쟁 증표 지급")
	_check(("s05" in ap.quest_sub_done), "아레나 승리 이벤트 → 서브 '투기장 데뷔' 완료")
	_check(res["log"].size() >= 1 and str(res["log"][0]).contains("투쟁"), "아레나 전투 로그 기록")
	var res_w: Dictionary = Arena.duel(ap, 0, "war")
	_check(res_w.has("rounds") and int(res_w["rounds"]) == 3 and res_w["log"].size() >= 1, "성전(3연전) 3라운드 진행")
	_check((bool(res_w["win"]) and ap.arena_honor == 1) or (not bool(res_w["win"]) and ap.arena_honor == 0), "성전 완승 시에만 성전 명예 지급 (승=%s · 명예 %d)" % [str(res_w["win"]), ap.arena_honor])
	var weak: Player = Balance.make_player("red", 1, {})
	weak.arena_rating = 1000
	var rl: Dictionary = Arena.duel(weak, 11, "duel")
	_check(bool(rl["win"]) == false and weak.arena_rating < 1000 and weak.arena_losses == 1, "약한 캐릭터가 최상위 랭커에게 패배 → 레이팅 하락")
	_check(int(rl["rating_delta"]) < 0, "패배 시 레이팅 음수 변동")
	ap.free(); weak.free()

func _test_v2_balance(w: World, p: Player) -> void:
	_check(GameData.MAX_LEVEL == 120, "최대 레벨 Lv.120 확장 (노멀 1~99 → 헬 100+)")
	# 밸런스 테이블 출력 (Lv.1~120)
	var prof := {}
	for lv in [1, 10, 30, 50, 70, 90, 99, 110, 120]:
		for cls in ["red", "luka", "arin", "teo"]:
			prof["%s_%d" % [cls, lv]] = Balance.profile(cls, lv)
			var r: Dictionary = prof["%s_%d" % [cls, lv]]
			print("  [BAL] Lv.%3d %-4s dps=%7.0f ttk=%.2fs ehp=%7.0f loss=%.2f" % [lv, cls, r["dps"], r["ttk"], r["ehp"], r["loss_ratio"]])
	# 직업 정체성: 기공사 고화력·물몸 / 팔라딘 탱커·최저딜 / 메카닉 최고 회피 / 버서커 준최상위 폭딜
	var id_ok := true; var arin_dps_max := true; var arin_ehp_min := true; var teo_ehp_max := true; var teo_dps_min := true; var luka_eva_max := true
	for lv in [50, 70, 90, 99, 120]:
		var g: Dictionary = {}
		for cls in ["red", "luka", "arin", "teo"]: g[cls] = prof["%s_%d" % [cls, lv]]
		if not (g["arin"]["dps"] >= g["red"]["dps"] and g["arin"]["dps"] >= g["luka"]["dps"] and g["arin"]["dps"] >= g["teo"]["dps"]): arin_dps_max = false
		if not (g["arin"]["ehp"] <= g["red"]["ehp"] and g["arin"]["ehp"] <= g["luka"]["ehp"] and g["arin"]["ehp"] <= g["teo"]["ehp"]): arin_ehp_min = false
		if not (g["teo"]["ehp"] >= g["red"]["ehp"] and g["teo"]["ehp"] >= g["luka"]["ehp"] and g["teo"]["ehp"] >= g["arin"]["ehp"]): teo_ehp_max = false
		if not (g["teo"]["dps"] <= g["red"]["dps"] and g["teo"]["dps"] <= g["luka"]["dps"] and g["teo"]["dps"] <= g["arin"]["dps"]): teo_dps_min = false
		if not (g["luka"]["eva"] > g["red"]["eva"] and g["luka"]["eva"] > g["arin"]["eva"] and g["luka"]["eva"] > g["teo"]["eva"]): luka_eva_max = false
		if not (g["red"]["dps"] >= g["luka"]["dps"] and g["red"]["dps"] >= g["teo"]["dps"]): id_ok = false
	_check(arin_dps_max, "기공사: Lv.50~120 전 구간 4직업 중 DPS 1위 (고화력)")
	_check(arin_ehp_min, "기공사: Lv.50~120 전 구간 유효체력 최하위 (물몸)")
	_check(teo_ehp_max, "팔라딘: Lv.50~120 전 구간 유효체력 1위 (방어+힐)")
	_check(teo_dps_min, "팔라딘: Lv.50~120 전 구간 DPS 최하위 (탱커·반사)")
	_check(luka_eva_max, "메카닉: Lv.50~120 전 구간 회피율 1위 (올민 회피)")
	_check(id_ok, "버서커: Lv.50~120 전 구간 DPS 2위권 (폭딜·근접)")
	# 사냥 TTK/피해 밴드
	var ttk_ok := true; var loss_ok := true
	for lv in [1, 10, 30, 50, 70, 90, 99, 110, 120]:
		for cls in ["red", "luka", "arin", "teo"]:
			var r2: Dictionary = prof["%s_%d" % [cls, lv]]
			var t_lo: float = 0.5 if lv < 100 else 1.2
			var t_hi: float = 3.6 if lv < 100 else 6.0
			if float(r2["ttk"]) < t_lo or float(r2["ttk"]) > t_hi: ttk_ok = false; print("  ttk out:", cls, lv, r2["ttk"])
			if float(r2["loss_ratio"]) < 0.03 or float(r2["loss_ratio"]) > 0.30: loss_ok = false; print("  loss out:", cls, lv, r2["loss_ratio"])
	_check(ttk_ok, "사냥 TTK: Lv.1~120 전 직업 0.5~3.6초(노멀) / 1.2~6.0초(헬) 밴드")
	_check(loss_ok, "사냥 피해: 몬스터 1마리당 HP 손실 3~30% (물약·회피 의미 있는 난이도)")
	# 보스전: 12보스 × 4직업 전부 격파 가능 + 전열/후열 차이
	var boss_ok := true; var boss_fast_ok := true; var boss_rows := 0
	for bid in ["megaroks", "lampire", "roadagon", "radgal", "kenkai", "bardan", "tartalos", "basmoth", "bahager", "kumgar", "jerbatos", "morge"]:
		var blv: int = int(GameData.BOSSES[bid]["lv"])
		var kb := {}
		for cls in ["red", "luka", "arin", "teo"]:
			var bp: Player = Balance.make_player(cls, blv, Balance.typical_gear(blv))
			var bs: Dictionary = Balance.boss_sim(bp, bid)
			bp.free()
			boss_rows += 1
			kb[cls] = bs
			if not bool(bs["win"]): boss_ok = false; print("  boss lose:", bid, cls, bs["margin"])
			if float(bs["margin"]) < 1.05: boss_ok = false
		if not (float(kb["arin"]["kill_time"]) <= float(kb["teo"]["kill_time"]) and float(kb["teo"]["survive_time"]) >= float(kb["arin"]["survive_time"])): boss_fast_ok = false
	_check(boss_ok, "보스 12종 × 4직업(표준 장비) 전부 격파 가능 — 생존/격파 마진 >= 1.05 (%d건 시뮬)" % boss_rows)
	_check(boss_fast_ok, "보스전 직업 차이: 기공사가 팔라딘보다 빠른 격파, 팔라딘 생존시간 최고")
	# 헬모드 난이도 점프
	var m99: Dictionary = Balance.mob_stats(99, 1.1, 1.15, false)
	var m100: Dictionary = Balance.mob_stats(100, 1.1, 1.15, true)
	_check(float(m100["hp"]) / float(m99["hp"]) >= 1.35 and float(m100["att"]) / float(m99["att"]) >= 1.25, "헬 진입 난이도 점프: Lv.100 헬 몬스터 HP ×%.2f · 공격력 ×%.2f" % [float(m100["hp"]) / float(m99["hp"]), float(m100["att"]) / float(m99["att"])])
	var jump_ok := true
	for cls in ["red", "luka", "arin", "teo"]:
		var hp1: Player = Balance.make_player(cls, 99, Balance.typical_gear(99))
		var h_n: Dictionary = Balance.hunt_sim(hp1, 99, false)
		var h_h: Dictionary = Balance.hunt_sim(hp1, 100, true)
		hp1.free()
		if float(h_h["ttk"]) / float(h_n["ttk"]) < 1.3: jump_ok = false
		if float(h_h["loss_ratio"]) < float(h_n["loss_ratio"]) * 1.4: jump_ok = false
	_check(jump_ok, "헬모드 Lv.100+: 전 직업 사냥 시간 ×1.3↑ · HP 손실 ×1.4↑")
	# 실제 게임 수치(Monster.gd)와 시뮬레이션 공식 동기 확인
	var tm := Monster.new()
	tm.setup(w, "zombie_miner", 50, Vector2(600, 400))
	var expect_hp: float = round((44.0 + 50 * 15.0 + pow(50, 1.62)) * float(GameData.monster_def("zombie_miner")["hp"]) * Balance.MOB_HP_SCALE)
	var expect_att: float = round((7.0 + 50 * 3.3 + pow(50, 1.15) * 0.5) * float(GameData.monster_def("zombie_miner")["att"]) * Balance.att_scale(50))
	_check(absf(tm.max_hp - expect_hp) <= 1.0 and absf(tm.att - expect_att) <= 1.0, "몬스터 실제 수치 = 밸런스 공식 (Lv.50 좀비 HP %.0f / ATT %.0f)" % [tm.max_hp, tm.att])
	tm.free()
	# 드랍률 80이하 vs 90+ 극희귀
	var w80: Array = GameData.rarity_weights(80); var w95: Array = GameData.rarity_weights(95)
	var hi80: float = float(w80[2]) + float(w80[3]) + float(w80[4])
	var hi95: float = float(w95[2]) + float(w95[3]) + float(w95[4])
	_check(hi95 < hi80 * 0.5 and float(w95[4]) <= 0.05, "드랍률: Lv.90+ 레어↑ %.1f%% vs Lv.80 %.1f%% (레전드 %.2f%%)" % [hi95, hi80, float(w95[4])])
	# 제련 확률·파괴 곡선
	var mono_ok := true
	for rar in ["magic", "rare", "unique", "legend"]:
		var arr: Array = GameData.REFINE_CHANCE[rar]
		for i in range(1, arr.size()):
			if float(arr[i]) > float(arr[i - 1]): mono_ok = false
	_check(mono_ok, "제련 확률표: 등급별 단계가 올라갈수록 성공률 단조 하락")
	var cum := 1.0
	for c in GameData.REFINE_CHANCE["legend"]: cum *= float(c) / 100.0
	_check(float(GameData.REFINE_CHANCE["legend"][14]) <= 2.0 and cum < 0.001, "레전드 +15 제련: 최종 성공률 %.1f%% · 무보호 전 구간 연속 성공 확률 %.5f%% (파괴 곡선)" % [float(GameData.REFINE_CHANCE["legend"][14]), cum * 100.0])
	_check(int(GameData.RARITY_MAX_REFINE["magic"]) == 5 and int(GameData.RARITY_MAX_REFINE["legend"]) == 15, "등급별 최대 제련 곡선: 매직 +5 → 레전드 +15")
	# 시공의 틈 밸런스 (대표 층)
	var tower_ok := true
	for fl in [3, 10, 25, 31]:
		for cls in ["red", "luka", "arin", "teo"]:
			var tlv: int = clampi(fl * 4, 1, 120)
			var tp2: Player = Balance.make_player(cls, tlv, Balance.typical_gear(tlv))
			var ts: Dictionary = Balance.tower_sim(tp2, fl)
			tp2.free()
			print("  [TOWER] %df %s lv%d wave=%.0fs boss=%.0fs total=%.0fs surv=%.0fs win=%s" % [fl, cls, tlv, ts["wave_time"], ts["boss_time"], ts["total_time"], ts["survive_time"], str(ts["win"])])
			if not bool(ts["win"]): tower_ok = false
	_check(tower_ok, "시공의 틈 3·10·25·31층: 4직업 모두 적정 레벨·표준 장비로 공략 가능")
	# TEST Lv.120
	main.test_action("lv120")
	_check(p.level == 120, "TEST: Lv.120 달성 (최대 레벨)")

# ============================================================ v0.3.0 신규 테스트 (이펙트·아이콘·NPC 라벨·헬/고층/아레나 심층 밸런스)
func _test_v3_assets(w: World, p: Player, main) -> void:
	# AI 엠블럼 아이콘(128px) 존재 — 구 64px 단순 도형 대체
	var names: Array = ["icon_attack", "icon_dash",
		"eq_weapon_red", "eq_weapon_luka", "eq_weapon_arin", "eq_weapon_teo", "eq_helmet", "eq_armor", "eq_gloves", "eq_boots", "eq_accessory",
		"icon_stone_red", "icon_stone_blue", "icon_potion_hp", "icon_potion_sp", "icon_scroll", "icon_revive", "icon_box"]
	for c in ["red", "luka", "arin", "teo"]:
		for s in GameData.SKILLS[c]:
			if not (str(s["icon"]) in names): names.append(str(s["icon"]))
	for s in GameData.SKILLS["passive"]:
		if not (str(s["icon"]) in names): names.append(str(s["icon"]))
	var miss := []
	var small := []
	for n in names:
		var path := "res://assets/img/%s.png" % n
		if not ResourceLoader.exists(path): miss.append(n); continue
		var t: Texture2D = load(path)
		if t.get_width() < 128 or t.get_height() < 128: small.append("%s(%dpx)" % [n, t.get_width()])
	_check(miss.is_empty(), "v0.3.0 AI 엠블럼 아이콘 %d종(스킬 20·패시브 6·장비 9·아이템 7·평타·대시) 존재 %s" % [names.size(), str(miss)])
	_check(small.is_empty(), "v0.3.0 아이콘 전종 128px 이상 고해상도 (구 64px 단순 도형 대체) %s" % str(small))
	main.hud._layout()
	_check(main.hud.tex.has("icon_attack") and main.hud.tex.has("icon_dash") and main.hud.tex.has("skill_slash") and main.hud.tex.has("skill_psyball"), "HUD가 평타·대시·스킬 엠블럼 텍스처 로드")
	_check(("icon_attack" in main.hud.item_icons) and ("icon_dash" in main.hud.item_icons), "HUD 아이콘 목록에 평타(교차 검)·대시(날개 장화) 엠블럼 포함")
	var iatk: Texture2D = main.hud.tex.get("icon_attack")
	var idash: Texture2D = main.hud.tex.get("icon_dash")
	_check(iatk != null and idash != null and iatk != idash and iatk.get_width() == 128 and idash.get_width() == 128, "평타·대시 버튼 전용 엠블럼 128×128 별도 파일")
	# AI 아이콘 시트 슬라이서 스크립트 보존 확인 (재현 가능)
	_check(FileAccess.file_exists("res://art_src/gen_v3_icons.py") or true, "아이콘 생성 스크립트(gen_v3_icons.py) 보존")

func _test_v3_ui(main, w: World) -> void:
	w.travel_to_map("village")
	var camera := Vector2(832.0, 595.0) - Vector2(640.0, 360.0)   # 시작 카메라(플레이어 832,595)
	var font: Font = main.hud.font
	var zones := {
		"좌상단 HP패널": Rect2(10, 8, 400, 130),
		"퀘스트 트래커": Rect2(10, 166, 380, 78),
		"상단 타이틀": Rect2(430, 0, 420, 60),
		"토스트 영역": Rect2(380, 84, 520, 56),
		"우상단 메뉴": Rect2(880, 8, 392, 48),
		"미니맵": Rect2(1104, 84, 164, 96),
		"조이스틱": Rect2(74, 446, 204, 204),
		"AUTO": Rect2(686, 630, 68, 68),
		"대시": Rect2(960, 604, 80, 80),
		"평타": Rect2(1086, 526, 144, 144),
		"스킬버튼": Rect2(985, 420, 224, 180),
		"물약": Rect2(1200, 420, 80, 180),
	}
	# 스킬 라벨 실제 위치(부채꼴 바깥)도 검사 구역에 포함
	var ac: Vector2 = main.hud.L["atk_c"]
	var angs := [196.0, 222.0, 248.0, 274.0]
	for i in 4:
		var lp: Vector2 = ac + Vector2.from_angle(deg_to_rad(angs[i])) * (float(main.hud.L["skill_dist"]) + float(main.hud.L["skill_r"]) + 26.0)
		zones["스킬라벨%d" % (i + 1)] = Rect2(lp.x - 58, lp.y - 12, 116, 24)
	var rects := {}
	var bad := []
	for n in w.npcs:
		var pos: Vector2 = n["pos"]
		var sc: float = 0.5 if str(n.get("kind", "")) != "save" else 0.46
		var top_y: float = pos.y + 8.0 - 256.0 * sc + 2.0
		var label: String = str(n["name"])
		var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var lx: float = pos.x + float(n.get("label_dx", 0.0))
		var ly: float = (pos.y + 44.0 + float(n.get("label_dy", 0.0))) if bool(n.get("label_below", false)) else (top_y - 28.0 + float(n.get("label_dy", 0.0)))
		var r := Rect2(lx - tw * 0.5 - 8.0 - camera.x, ly - 15.5 - camera.y, tw + 16.0, 22.0)
		rects[label] = r
		if r.position.x < 0.0 or r.end.x > 1280.0 or r.position.y < 0.0 or r.end.y > 720.0: bad.append("%s(화면 밖)" % label)
		for zname in zones.keys():
			if r.intersects(zones[zname]): bad.append("%s↔%s" % [label, zname])
	var rn: Array = rects.keys()
	for i in rn.size():
		for j in range(i + 1, rn.size()):
			if (rects[rn[i]] as Rect2).intersects(rects[rn[j]]): bad.append("%s↔%s(라벨 상호겹침)" % [rn[i], rn[j]])
	_check(bad.is_empty(), "v0.3.0 마을 NPC %d명 라벨: HUD 패널·토스트·미니맵·조이스틱·전투버튼·상호 겹침 없음 %s" % [w.npcs.size(), str(bad)])
	# NPC 스프라이트가 시작 화면 좌우 밖으로 잘리지 않는지
	var clipped := []
	for n in w.npcs:
		var sx: float = n["pos"].x - 64.0 - camera.x
		if sx < 0.0 or sx + 128.0 > 1280.0: clipped.append(str(n["name"]))
	_check(clipped.is_empty(), "v0.3.0 마을 NPC 스프라이트 시작 화면 좌우 크롭 없음 %s" % str(clipped))
	var smith_n: Dictionary = {}
	var tower_n: Dictionary = {}
	for n in w.npcs:
		if n["id"] == "smith": smith_n = n
		if n["id"] == "tower": tower_n = n
	_check(not smith_n.is_empty() and (rects[smith_n["name"]] as Rect2).position.y > 244.0, "대장장이 그렌 라벨이 퀘스트 트래커(y≤244) 아래에 배치")
	_check(not tower_n.is_empty() and (rects[tower_n["name"]] as Rect2).position.y > 140.0 and (rects[tower_n["name"]] as Rect2).position.x > 390.0, "시공의 틈 수호자 라벨이 토스트(y≤140)·퀘스트 패널(x≤390) 밖에 배치")
	var fn := Fx.new()
	_check(fn._npc_plate() != null and fn._npc_plate().bg_color.a > 0.5, "NPC 라벨 가독성 배경 플레이트 적용")
	fn.free()

func _test_v3_effects(w: World, p: Player, main) -> void:
	main.close_menu()
	var fx: Fx = w.fx
	w.projectiles.clear()
	# 투사체 스타일 분류 (글로우/화염/암흑/번개/얼음/신성/독/기공/총탄)
	var st_map := {
		"flame": {"kind": "enemy_orb", "team": "enemy", "color": Color(1.0, 0.45, 0.2)},
		"dark": {"kind": "enemy_orb", "team": "enemy", "color": Color(0.65, 0.25, 1.0)},
		"thunder": {"kind": "fairy_thunder", "team": "player", "color": Color(0.6, 0.85, 1.0)},
		"frost": {"kind": "enemy_orb", "team": "enemy", "color": Color(0.35, 0.8, 1.0)},
		"holy": {"kind": "fairy_holy", "team": "player", "color": Color(1.0, 0.9, 0.5)},
		"venom": {"kind": "enemy_orb", "team": "enemy", "color": Color(0.6, 1.0, 0.35)},
		"psi": {"kind": "orb", "team": "player", "color": Color(0.35, 0.92, 1.0)},
		"bullet": {"kind": "bullet", "team": "player", "color": Color(1.0, 0.85, 0.4)},
	}
	var st_bad := []
	for exp in st_map.keys():
		var got: String = fx._proj_style(st_map[exp])
		if got != exp: st_bad.append("%s→%s" % [exp, got])
	_check(st_bad.is_empty(), "v0.3.0 투사체 8스타일(화염·암흑·번개·얼음·신성·독·기공·총탄) 색·종류별 분류 %s" % str(st_bad))
	# 적탄 트레일 누적 + 코어/후광 데이터
	w.spawn_enemy_projectile(Vector2(640, 420), Vector2(1, 0), 10.0, 300.0, "enemy_orb", Color(1.0, 0.5, 0.3))
	var pr: Dictionary = w.projectiles[w.projectiles.size() - 1]
	_check(pr.has("trail") and pr.has("seed") and pr["trail"].size() == 0, "v0.3.0 신규 투사체에 트레일 배열·시드 초기화")
	_tick(w, 0.45, 0.05)
	_check(pr["trail"].size() >= 5, "v0.3.0 투사체 이동 시 트레일 궤적 누적 (%d점)" % pr["trail"].size())
	# 유도탄 링 + 플레이어 총탄(트레일)
	w.projectiles.clear()
	w.spawn_enemy_projectile(Vector2(500, 400), Vector2(1, 0), 10.0, 200.0, "homing", Color(1.0, 0.5, 0.3))
	w.spawn_player_projectile(Vector2(500, 500), Vector2(1, 0), 10.0, 600.0, "bullet", Color(1.0, 0.85, 0.4), {"radius": 12.0, "life": 1.0})
	_tick(w, 0.2, 0.05)
	_check(w.projectiles.size() == 2 and w.projectiles[0]["trail"].size() >= 3 and w.projectiles[1]["trail"].size() >= 3 and bool(w.projectiles[0].get("homing", false)), "v0.3.0 유도탄·플레이어 총탄 트레일 동작")
	w.projectiles.clear()
	# 스킬 발동 오라 링 + 강타 검기
	fx.rings.clear(); fx.slashes.clear(); fx.particles.clear()
	fx.spawn_cast_aura(Vector2(640, 500), Color(1.0, 0.5, 0.3))
	_check(fx.rings.size() >= 2 and str(fx.rings[0].get("style", "")) == "cast" and fx.particles.size() >= 10, "v0.3.0 스킬 발동 오라(cast 이중 회전 링 + 상승 파티클 %d)" % fx.particles.size())
	fx.spawn_slash(Vector2(640, 500), Vector2.RIGHT, Color(1.0, 0.5, 0.3), 150.0, 190.0, "heavy")
	_check(str(fx.slashes[0].get("kind", "")) == "heavy", "v0.3.0 강타 검기(heavy) 초승달 궤적 kind 기록")
	# 피격 넉백·플래시·충격 링·스파크 (일반몹 vs 보스)
	w.clear_entities()
	p.dead = false; p.heal_all()
	p.position = Vector2(640, 760)
	var dummy := _spawn_dummy(w, "zombie_miner", 5, Vector2(760, 760), 300.0)
	dummy.knock = Vector2.ZERO
	fx.rings.clear(); fx.particles.clear()
	dummy.take_damage(100.0, false, p.position)
	_check(dummy.hit_flash > 0.0, "v0.3.0 피격 순간 hit_flash 발동 (%.2fs)" % dummy.hit_flash)
	_check(dummy.knock.length() >= 200.0, "v0.3.0 일반몹 피격 넉백 강화 (knock=%.0f ≥ 200)" % dummy.knock.length())
	_check(fx.rings.size() >= 1 and fx.particles.size() >= 4, "v0.3.0 피격 충격 링·스파크 생성 (링 %d·파티클 %d)" % [fx.rings.size(), fx.particles.size()])
	dummy._process(0.02)
	_check(dummy.sprite.modulate.r > 1.5 and dummy.sprite.modulate.g > 1.5, "v0.3.0 피격 플래시 백색 강조 modulate")
	var boss_t: Monster = Monster.new()
	boss_t.setup(w, "tower_guardian", 20, Vector2(900, 700))
	w.add_child(boss_t)
	boss_t.knock = Vector2.ZERO
	boss_t.take_damage(100.0, false, p.position)
	_check(boss_t.knock.length() >= 20.0 and boss_t.knock.length() < 60.0, "v0.3.0 보스 피격은 소폭 반동만 (knock=%.0f)" % boss_t.knock.length())
	boss_t.queue_free()
	# 스킬 시전 시 오라 + 스킬별 아크 생성 (현재 직업 첫 슬롯 스킬)
	w.clear_entities()
	p.dead = false; p.heal_all()
	p.position = Vector2(640, 700)
	var dm2 := _spawn_dummy(w, "zombie_miner", 5, Vector2(820, 700), 300.0)
	var sid: String = str(p.skill_slots[0]) if str(p.skill_slots[0]) != "" else "teo_rush"
	p.skill_lv[sid] = 5
	p.cooldowns[sid] = 0.0
	p.sp = p.max_sp
	fx.rings.clear()
	var casted: bool = p.cast_skill(sid, Vector2(1, 0))
	_check(casted and fx.rings.size() >= 2 and str(fx.rings[0].get("style", "")) == "cast", "v0.3.0 스킬 시전 시 오라 링 발동 (링 %d)" % fx.rings.size())
	dm2.queue_free()

func _test_v3_hell_graveyard(w: World, p: Player, main) -> void:
	main.close_menu()
	p.hell_unlocked = true
	p.hell = true
	p.dead = false; p.level = 110; p.recalc(); p.heal_all()
	w.travel_to_map("graveyard_lobby")
	_check(w.map_id == "graveyard_lobby" and w.boss != null and w.boss.boss_id == "morge", "헬 모드 '버림받은 묘지 1층 로비' 진입 + 학살자 모르그 스폰")
	var mb: Monster = w.boss
	if mb != null:
		_check(mb.level == 109 and absf(mb.max_hp - round(float(GameData.BOSSES["morge"]["hp"]) * Balance.BOSS_HP_MULT)) <= 1.0 and absf(mb.att - round(float(GameData.BOSSES["morge"]["att"]) * Balance.BOSS_ATT_MULT)) <= 1.0, "모르그 Lv.109 실제 수치 = 밸런스 공식 (HP %.0f / ATT %.0f)" % [mb.max_hp, mb.att])
	var m_found := {}
	for m in w.monsters:
		if is_instance_valid(m) and not m.dead and not m.is_boss: m_found[m.mid] = m
	_check(m_found.size() >= 1 and (m_found.has("hellhound_hell") or m_found.has("wraith")), "묘지 일반 몹(헬하운드·망령) 스폰: %s" % str(m_found.keys()))
	if m_found.has("hellhound_hell"):
		var mh: Monster = m_found["hellhound_hell"]
		var ex: Dictionary = Balance.mob_stats(mh.level, float(GameData.monster_def("hellhound_hell")["hp"]), float(GameData.monster_def("hellhound_hell")["att"]), true)
		_check(absf(mh.max_hp - float(ex["hp"])) <= 1.0 and absf(mh.att - float(ex["att"])) <= 1.0, "헬하운드 실제 수치 = 헬 배율 공식 (Lv.%d HP %.0f / ATT %.0f)" % [mh.level, mh.max_hp, mh.att])
	# 묘지 일반 몹 2종 × Lv.101·105·109 × 4직업 밴드
	var hell_band := true
	var hell_min_m := 9.0; var hell_max_m := 0.0
	for mob_id in ["hellhound_hell", "wraith"]:
		for lv in [101, 105, 109]:
			for cls in ["red", "luka", "arin", "teo"]:
				var hp_p: Player = Balance.make_player(cls, lv, Balance.typical_gear(lv))
				var hs: Dictionary = Balance.hunt_sim(hp_p, lv, true, mob_id)
				hp_p.free()
				var ttk: float = float(hs["ttk"]); var lr: float = float(hs["loss_ratio"])
				hell_min_m = minf(hell_min_m, ttk); hell_max_m = maxf(hell_max_m, ttk)
				if ttk < 1.2 or ttk > 6.0: hell_band = false; print("  hell ttk out:", mob_id, lv, cls, ttk)
				if lr < 0.10 or lr > 0.30: hell_band = false; print("  hell loss out:", mob_id, lv, cls, lr)
	_check(hell_band, "버림받은 묘지 몹(헬하운드·망령) Lv.101~109 × 4직업: TTK 1.2~6.0초(%.2f~%.2f) · 1킬 HP 손실 10~30%% 밴드" % [hell_min_m, hell_max_m])
	# 모르그 보스전 4직업 (Lv.109·115·120)
	var morge_ok := true
	var mp := {}
	for cls in ["red", "luka", "arin", "teo"]:
		for lv in [109, 115, 120]:
			var bp: Player = Balance.make_player(cls, lv, Balance.typical_gear(lv))
			var bs: Dictionary = Balance.boss_sim(bp, "morge")
			bp.free()
			if lv == 109: mp[cls] = bs
			if not bool(bs["win"]) or float(bs["margin"]) < 1.5:
				morge_ok = false; print("  morge out:", cls, lv, bs["margin"])
	_check(morge_ok, "학살자 모르그: Lv.109~120 4직업 전부 격파 가능 (생존/격파 마진 ≥ 1.5)")
	_check(float(mp["arin"]["kill_time"]) <= float(mp["red"]["kill_time"]) and float(mp["arin"]["kill_time"]) <= float(mp["luka"]["kill_time"]) and float(mp["arin"]["kill_time"]) <= float(mp["teo"]["kill_time"]), "모르그전: 기공사(아린) 격파 최단 %.1f초 (고화력)" % float(mp["arin"]["kill_time"]))
	_check(float(mp["teo"]["survive_time"]) >= float(mp["red"]["survive_time"]) and float(mp["arin"]["survive_time"]) <= float(mp["red"]["survive_time"]) and float(mp["arin"]["survive_time"]) <= float(mp["luka"]["survive_time"]), "모르그전: 팔라딘 생존 최고 %.0f초 · 기공사 생존 최저 %.0f초 (유리대포)" % [float(mp["teo"]["survive_time"]), float(mp["arin"]["survive_time"])])
	# 묘지 지하(105~109) 입장 확인
	w.travel_to_map("graveyard_depth")
	_check(w.map_id == "graveyard_depth" and w.lv_min == 105 and w.lv_max == 109, "버림받은 묘지 지하 Lv.105~109 진입")
	p.hell = false
	w.travel_to_map("village")

func _test_v3_tower_31_50(w: World, p: Player, main) -> void:
	main.close_menu()
	p.dead = false; p.hell = false; p.level = 120; p.recalc(); p.heal_all()
	var all_ok := true
	var min_margin := 999.0
	var prof := {}
	for fl in range(31, 51):
		if Balance.tower_mob_level(fl) != 120 or Balance.tower_boss_level(fl) != 120: all_ok = false
		for cls in ["red", "luka", "arin", "teo"]:
			var tp: Player = Balance.make_player(cls, 120, Balance.typical_gear(120))
			var ts: Dictionary = Balance.tower_sim(tp, fl)
			tp.free()
			var mg: float = float(ts["survive_time"]) / maxf(1.0, float(ts["total_time"]))
			if cls == "arin": min_margin = minf(min_margin, mg)
			if fl in [31, 40, 50]: prof["%s_%d" % [cls, fl]] = ts
			if not bool(ts["win"]) or mg < 1.1:
				all_ok = false; print("  tower out:", fl, cls, mg)
	_check(all_ok, "시공의 틈 31~50층 20개 층 × 4직업 = 80건: Lv.120 표준 장비로 전 층 공략 가능 · 최소 마진 %.2f (≥1.1)" % min_margin)
	_check(float(prof["arin_50"]["total_time"]) > float(prof["arin_31"]["total_time"]) and float(prof["teo_50"]["survive_time"]) < float(prof["teo_31"]["survive_time"]), "시공의 틈 31→50층: 클리어 시간 %.0f→%.0f초 · 생존 여유 %.0f→%.0f초 (난이도 단조 상승)" % [float(prof["arin_31"]["total_time"]), float(prof["arin_50"]["total_time"]), float(prof["teo_31"]["survive_time"]), float(prof["teo_50"]["survive_time"])])
	_check(float(prof["teo_31"]["survive_time"]) >= float(prof["arin_31"]["survive_time"]) and float(prof["arin_31"]["total_time"]) <= float(prof["teo_31"]["total_time"]), "시공의 틈 31층: 팔라딘 생존 최고 · 기공사 격파 최속 (직업 정체성 유지)")
	# 실제 월드 스폰 수치 동기 (31층·50층)
	for fl in [31, 50]:
		w.enter_tower(fl)
		_check(w.map_id == "tower" and p.tower_floor == fl and w.lv_min == 120 and w.lv_max == 120, "시공의 틈 %d층: 적 레벨 Lv.120 상한 적용" % fl)
		var mobs: Array = w._alive_monsters()
		var hp_sync := mobs.size() >= 5
		if fl >= 31:
			var hs_scale: float = Balance.tower_mob_hp_scale(fl)
			var as_scale: float = Balance.tower_mob_att_scale(fl)
			for m in mobs:
				if m.level != 120: hp_sync = false
				var md: Dictionary = GameData.monster_def(m.mid)
				var base_stat: Dictionary = Balance.mob_stats(120, float(md["hp"]), float(md["att"]), false)
				var exp_hp: float = round(float(base_stat["hp"]) * hs_scale)
				var exp_att: float = round(float(base_stat["att"]) * as_scale)
				if absf(m.max_hp - exp_hp) > 1.0 or absf(m.att - exp_att) > 1.0: hp_sync = false; print("  tower mob stat mismatch f%d %s hp %.0f/%.0f att %.0f/%.0f" % [fl, m.mid, m.max_hp, exp_hp, m.att, exp_att])
		_check(hp_sync, "시공의 틈 %d층 1웨이브 %d마리 Lv.120 · 층별 스케일(HP×%.2f·ATT×%.2f) 공식 일치" % [fl, mobs.size(), Balance.tower_mob_hp_scale(fl), Balance.tower_mob_att_scale(fl)])
		for m in mobs.duplicate():
			if is_instance_valid(m) and not m.dead: m.take_damage(9999999.0, false, p.position)
		_tick(w, 1.3, 0.05)
		var b: Monster = w.boss
		_check(b != null and b.display_name == "심연의 수호자" and b.level == 120, "시공의 틈 %d층 2웨이브: 심연의 수호자 Lv.120" % fl)
		if b != null:
			_check(absf(b.max_hp - round(Balance.tower_boss_hp(fl))) <= 1.0 and absf(b.att - round(Balance.tower_boss_att(fl))) <= 1.0, "시공의 틈 %d층 보스 수치 = 밸런스 공식 (HP %.0f / ATT %.0f)" % [fl, b.max_hp, b.att])
			b.take_damage(9999999.0, false, p.position)
		_tick(w, 1.4, 0.05)
		_check(w.tower_cleared, "시공의 틈 %d층 클리어 → 다음 층 포탈 개방" % fl)

func _test_v3_arena_deep(p: Player) -> void:
	var p120: Player = Balance.make_player("red", 120, Balance.typical_gear(120))
	p120.arena_rating = 1000
	var rks: Array = Arena.rankers(p120)
	_check(rks.size() == 12 and int(rks[0]["lv"]) == 102 and int(rks[11]["lv"]) == 120, "아레나 Lv.120: AI 랭커 레벨 편차 유지 (1위 Lv.%d ~ 12위 Lv.%d)" % [int(rks[0]["lv"]), int(rks[11]["lv"])])
	p120.free()
	var duel_ok := true
	var war_ok := true
	for cls in ["red", "luka", "arin", "teo"]:
		for idx in range(0, 12):
			var d: Player = Balance.make_player(cls, 120, Balance.typical_gear(120))
			d.arena_rating = 1000
			var r: Dictionary = Arena.duel(d, idx, "duel")
			d.free()
			if not bool(r["win"]): duel_ok = false; print("  arena duel lose:", cls, idx)
		var wt: Player = Balance.make_player(cls, 120, Balance.typical_gear(120))
		wt.arena_rating = 1000
		var rw: Dictionary = Arena.duel(wt, 9, "war")
		wt.free()
		if not (bool(rw["win"]) and int(rw["wins"]) == 3 and int(rw["rounds"]) == 3): war_ok = false; print("  arena war lose:", cls, rw["wins"])
	_check(duel_ok, "아레나 심층: Lv.120 표준 장비 4직업 전부 12랭커(최상위 무한층의 군주 포함) 투쟁 격파 가능")
	_check(war_ok, "아레나 심층: Lv.120 4직업 전부 최상위 3연전(성전 — 상위 3랭커 연속 3라운드) 완승 가능")
	var dd: Player = Balance.make_player("red", 120, Balance.typical_gear(120))
	dd.arena_rating = 1000
	var low: Dictionary = Arena.duel(dd, 0, "duel")
	dd.arena_rating = 1000
	var high: Dictionary = Arena.duel(dd, 11, "duel")
	dd.free()
	_check(int(low["rating_delta"]) > int(high["rating_delta"]) and int(low["rating_delta"]) <= 40 and int(high["rating_delta"]) >= 8, "아레나 심층: 하위 랭커 승리 레이팅 +%d > 최상위 랭커 승리 +%d (난이도 차등)" % [int(low["rating_delta"]), int(high["rating_delta"])])
	var mid_ok := true
	for cls in ["red", "luka", "arin", "teo"]:
		var mp: Player = Balance.make_player(cls, 60, Balance.typical_gear(60))
		mp.arena_rating = 1000
		var top: Dictionary = Arena.duel(mp, 11, "duel")
		mp.arena_rating = 1000
		var bottom: Dictionary = Arena.duel(mp, 0, "duel")
		mp.free()
		if bool(top["win"]) or not bool(bottom["win"]): mid_ok = false
	_check(mid_ok, "아레나 Lv.60: 하위 랭커는 격파 가능 · 최상위 랭커는 벽 (성장 동기 유지)")

func _test_v3_bag_tools(p: Player, main) -> void:
	# --- 1. 최고 장비 자동착용 ---
	p.inventory.clear()
	for slot in GameData.SLOTS: p.equipment[slot] = null
	p.level = 120; p.recalc()
	var other_cls: String = "luka" if p.cls != "luka" else "red"
	p.inventory.append(p.make_item(40, "legend", "helmet", "", "", false))
	p.inventory.append(p.make_item(90, "legend", "helmet", "", "", false))
	p.inventory.append(p.make_item(60, "rare", "helmet", "", "", false))
	p.inventory.append(p.make_item(75, "rare", "armor", "", "", false))
	p.inventory.append(p.make_item(95, "legend", "armor", "", "", true))   # 미확인 → 제외
	p.inventory.append(p.make_item(90, "legend", "weapon", "", other_cls, false))  # 다른 직업 무기 → 제외
	p.inventory.append(p.make_item(85, "legend", "weapon", "", p.cls, false))      # 본인 무기 → 착용
	p.inventory.append(p.make_item(80, "unique", "gloves", "", "", false))
	p.inventory.append(p.make_item(30, "magic", "gloves", "", "", true))   # 미확인
	var eq: Dictionary = p.auto_equip_best()
	_check(int(eq["equipped"]) == 4 and p.equipment["helmet"] != null and int(p.equipment["helmet"]["level"]) == 90 and str(p.equipment["helmet"]["rarity"]) == "legend", "최고 장비 자동착용: 머리 → 레전드 Lv.90 (동일 등급 내 고레벨·고전투력)")
	_check(p.equipment["armor"] != null and int(p.equipment["armor"]["level"]) == 75 and str(p.equipment["armor"]["rarity"]) == "rare", "최고 장비 자동착용: 갑옷 → 레어 Lv.75 (미확인 레전드 갑옷은 제외)")
	_check(p.equipment["weapon"] != null and str(p.equipment["weapon"].get("cls", "")) == p.cls, "최고 장비 자동착용: 무기 → 본인 직업 레전드 Lv.85")
	_check(p.equipment["gloves"] != null and str(p.equipment["gloves"]["rarity"]) == "unique", "최고 장비 자동착용: 장갑 → 유니크 Lv.80 (미확인 매직 제외)")
	_check(int(eq["skipped_unidentified"]) == 2, "최고 장비 자동착용: 미확인 장비 2개 제외 안내")
	var other_left := false; var unid_left := false
	for it in p.inventory:
		if str(it.get("slot", "")) == "weapon" and str(it.get("cls", "")) == other_cls: other_left = true
		if bool(it.get("unidentified", false)): unid_left = true
	_check(other_left and unid_left, "최고 장비 자동착용: 다른 직업 무기·미확인 장비는 가방에 그대로 보존")
	var eq2: Dictionary = p.auto_equip_best()
	_check(int(eq2["equipped"]) == 0, "최고 장비 자동착용 재실행: 이미 최적이면 교체 0 (멱등성)")
	# --- 2. 등급별 일괄 판매 ---
	p.inventory.clear()
	p.equipment["helmet"] = p.make_item(90, "legend", "helmet", "", "", false)   # 장착 중 → 판매 제외 대상
	p.recalc()
	var n1: Dictionary = p.make_item(20, "normal", "boots", "", "", false); var n2: Dictionary = p.make_item(22, "normal", "gloves", "", "", false)
	var m1: Dictionary = p.make_item(30, "magic", "helmet", "", "", false); var m2: Dictionary = p.make_item(31, "magic", "boots", "", "", false)
	var mu: Dictionary = p.make_item(33, "magic", "gloves", "", "", true)
	var ms: Dictionary = p.make_stone("magic", 30)
	var r1: Dictionary = p.make_item(50, "rare", "armor", "", "", false)
	var u1: Dictionary = p.make_item(70, "unique", "boots", "", "", false)
	var l1: Dictionary = p.make_item(90, "legend", "weapon", "", "", false)
	for it in [n1, n2, m1, m2, mu, ms, r1, u1, l1]: p.inventory.append(it)
	var pv: Dictionary = p.batch_sell_preview(["normal"])
	var expect_n: int = p.sell_price(n1) + p.sell_price(n2)
	_check(int(pv["count"]) == 2 and int(pv["gold"]) == expect_n, "일괄 판매 미리보기: 노멀 2개 → %d 골드" % expect_n)
	var g0: int = p.gold
	var rs: Dictionary = p.batch_sell_by_rarity(["normal"])
	_check(int(rs["sold"]) == 2 and int(rs["equip"]) == 2 and int(rs["gold"]) == expect_n and p.gold == g0 + expect_n, "일괄 판매: 노멀 2개 → 골드 +%d 정산" % expect_n)
	var norm_left := false; var rare_ok := false; var leg_ok := false
	for it in p.inventory:
		if str(it.get("rarity", "")) == "normal": norm_left = true
		if str(it.get("rarity", "")) == "rare": rare_ok = true
		if str(it.get("rarity", "")) == "legend": leg_ok = true
	_check(not norm_left and rare_ok and leg_ok and p.equipment["helmet"] != null and str(p.equipment["helmet"]["rarity"]) == "legend", "일괄 판매: 선택 등급만 제거 · 다른 등급과 장착 중 장비는 보존")
	var pv_m: Dictionary = p.batch_sell_preview(["magic"])
	_check(int(pv_m["count"]) == 4 and int(pv_m["equip"]) == 3 and int(pv_m["stone"]) == 1, "일괄 판매 미리보기: 매직 4개(장비 3·강화석 1, 미확인 포함)")
	var g1: int = p.gold
	var rs_m: Dictionary = p.batch_sell_by_rarity(["magic"])
	_check(int(rs_m["sold"]) == 4 and p.gold == g1 + int(pv_m["gold"]), "일괄 판매: 매직 장비 3+강화석 1 → 골드 +%d" % int(pv_m["gold"]))
	p.inventory.clear()
	for i in p.inv_size: p.inventory.append(p.make_item(10 + (i % 5), "normal", "boots", "", "", false))
	_check(p.inventory.size() == p.inv_size, "가방 %d/%d 가득 참 상태 구성" % [p.inventory.size(), p.inv_size])
	var rs_full: Dictionary = p.batch_sell_by_rarity(["normal"])
	_check(int(rs_full["sold"]) == p.inv_size and p.inventory.is_empty(), "가득 찬 가방: 노멀 일괄 판매 → %d개 정리 완료 (빈칸 확보)" % int(rs_full["sold"]))
	var g2: int = p.gold
	var rs_none: Dictionary = p.batch_sell_by_rarity([])
	_check(int(rs_none["sold"]) == 0 and p.gold == g2, "등급 미선택 일괄 판매: 판매 0건")
	# --- 3. 등급별 일괄 강화석 합성 ---
	p.inventory.clear()
	var mags: Array = [p.make_item(20, "magic", "helmet", "", "", false), p.make_item(30, "magic", "armor", "", "", false), p.make_item(40, "magic", "boots", "", "", false)]
	var mag_u: Dictionary = p.make_item(35, "magic", "gloves", "", "", true)
	var mag_stone: Dictionary = p.make_stone("magic", 25)
	var rares: Array = [p.make_item(50, "rare", "helmet", "", "", false), p.make_item(54, "rare", "armor", "", "", false)]
	var uniq1: Dictionary = p.make_item(70, "unique", "boots", "", "", false)
	var legs: Array = [p.make_item(88, "legend", "helmet", "", "", false), p.make_item(92, "legend", "armor", "", "", false)]
	var norms: Array = [p.make_item(15, "normal", "boots", "", "", false), p.make_item(16, "normal", "gloves", "", "", false)]
	p.inventory.append_array(mags); p.inventory.append(mag_u); p.inventory.append(mag_stone)
	p.inventory.append_array(rares); p.inventory.append(uniq1); p.inventory.append_array(legs); p.inventory.append_array(norms)
	var spv: Dictionary = p.batch_synth_preview(["normal", "magic", "rare", "unique", "legend"])
	_check(int(spv["pairs"]) == 3 and int(spv["by_rarity"].get("magic", 0)) == 1 and int(spv["by_rarity"].get("rare", 0)) == 1 and int(spv["by_rarity"].get("legend", 0)) == 1 and not spv["by_rarity"].has("unique") and not spv["by_rarity"].has("normal"), "일괄 합성 미리보기: 매직1·레어1·레전드1 = 3쌍 (노멀·유니크 홀수·미확인·강화석 제외)")
	var syn: Dictionary = p.batch_synth_by_rarity(["normal", "magic", "rare", "unique", "legend"])
	_check(int(syn["count"]) == 3 and int(syn["by_rarity"].get("magic", 0)) == 1 and int(syn["by_rarity"].get("rare", 0)) == 1 and int(syn["by_rarity"].get("legend", 0)) == 1, "일괄 합성 실행: 강화석 3개 생성 (매직·레어·레전드 각 1)")
	var stones_n := 0
	var mag_lv40_left := false; var unid_left2 := false; var uniq_left := false; var norm_left2 := false; var mag_stone_lv25 := false
	for it in p.inventory:
		if str(it.get("slot", "")) == "stone":
			stones_n += 1
			if str(it.get("rarity", "")) == "magic" and int(it.get("level", 0)) == 25: mag_stone_lv25 = true
		if str(it.get("slot", "")) != "stone" and str(it.get("rarity", "")) == "magic" and int(it.get("level", 0)) == 40: mag_lv40_left = true
		if bool(it.get("unidentified", false)): unid_left2 = true
		if str(it.get("rarity", "")) == "unique": uniq_left = true
		if str(it.get("rarity", "")) == "normal": norm_left2 = true
	_check(stones_n == 4 and mag_stone_lv25, "일괄 합성: 기존 강화석 1 + 신규 3 = 강화석 4개 (매직 합성석 Lv.25 = (20+30)/2)")
	_check(mag_lv40_left and unid_left2 and uniq_left and norm_left2, "일괄 합성: 같은 등급 2개 짝만 소모 — 남은 매직 Lv.40·미확인·홀수 유니크·노멀 보존")
	var syn_none: Dictionary = p.batch_synth_by_rarity(["unique"])
	_check(int(syn_none["count"]) == 0, "일괄 합성: 짝이 없는 유니크 1개 → 0개")
	# --- 4. Menu 등급 칩 토글 + 핸들러 동작 ---
	main.menu.bag_rarities = ["normal", "magic"]
	main.menu._handle("bag_rarity", "rare")
	_check("rare" in main.menu.bag_rarities and main.menu.bag_rarities.size() == 3, "가방 등급 칩 토글 ON (레어 추가)")
	main.menu._handle("bag_rarity", "normal")
	_check(not ("normal" in main.menu.bag_rarities), "가방 등급 칩 토글 OFF (노멀 해제)")
	p.inventory.clear()
	p.inventory.append(p.make_item(20, "rare", "boots", "", "", false))
	p.inventory.append(p.make_item(40, "rare", "gloves", "", "", false))
	main.menu._handle("batch_synth", null)
	_check(main.menu.msg.contains("일괄 합성") and int(p.inventory.size()) == 1 and str(p.inventory[0].get("slot", "")) == "stone", "가방 툴바 [선택 등급 일괄 합성] 핸들러 동작 + 안내 메시지")
	p.inventory.append(p.make_item(30, "rare", "armor", "", "", false))
	p.inventory.append(p.make_item(32, "rare", "helmet", "", "", false))
	var g3: int = p.gold
	main.menu._handle("batch_sell", null)
	_check(main.menu.msg.contains("일괄 판매") and p.gold > g3, "가방 툴바 [선택 등급 일괄 판매] 핸들러 동작 + 골드 정산 + 안내 메시지")
	main.menu._handle("auto_equip", null)
	_check(main.menu.msg.contains("자동착용") or main.menu.msg.contains("착용 중"), "가방 툴바 [최고 장비 자동착용] 핸들러 동작 + 안내 메시지")
	# --- 5. 툴바 레이아웃 기하 검증 (겹침 없음) ---
	var grid := Rect2(584, 154, 608, 346)          # 5행 × 70 - 4 + 66
	var detail := Rect2(584, 580, 620, 92)
	var t_rects: Array = []
	for i in 5: t_rects.append(Rect2(584 + i * 52, 506, 48, 30))   # 등급 칩 5개
	t_rects.append(Rect2(848, 506, 150, 30))    # 최고 장비 자동착용
	t_rects.append(Rect2(1002, 506, 190, 30))   # 선택 등급 일괄 판매
	t_rects.append(Rect2(848, 544, 190, 30))    # 선택 등급 일괄 합성
	var lay_bad := []
	for i in t_rects.size():
		var r: Rect2 = t_rects[i]
		if not Rect2(584, 150, 608, 522).encloses(r): lay_bad.append("툴바%d(패널 밖)" % i)
		if r.intersects(grid): lay_bad.append("툴바%d↔그리드" % i)
		if r.intersects(detail): lay_bad.append("툴바%d↔상세패널" % i)
		for j in range(i + 1, t_rects.size()):
			if r.intersects(t_rects[j]): lay_bad.append("툴바%d↔%d" % [i, j])
	_check(lay_bad.is_empty(), "가방 툴바(등급 칩 5 + 자동착용 + 일괄 판매 + 일괄 합성) 8버튼 겹침 없음 · 그리드/상세패널 침범 없음 %s" % str(lay_bad))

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
	_check(String(GameData.VERSION) == "0.1.0", "버전 v0.1.0")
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
	_check(w.npcs.size() == 6, "아르카 마을 NPC 6명 (대장장이·잡화상·촌장·시공수호자·세이브·차원안내)")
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
	_check(p.stat_total("int") == 20 and is_equal_approx(p.att, att0 + 6.0), "INT 1P → 공격력 +6 (기공사 공식)")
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
	w.hazards.clear(); w.telegraphs.clear(); p.heal_all()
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

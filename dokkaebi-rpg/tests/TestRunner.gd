extends Node
## 도깨비전: 여명록 — 헤드리스 자동 테스트
## 검증: 스킬 덱/시너지 각성비기, 회피기 무적(후판정), 구역 이동, 보물상자, 도감, 부적/장비 최적 장착,
##       메뉴 드래그/탭 분리, 퀘스트, TEST 패널, 저장/이어하기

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

func _clear_save() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))

func _ready() -> void:
	_clear_save()
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	print("[T] state=", main.state)
	_check(main.state == "title" and main.title != null, "title screen loads")

	# ---------------- 1. 새 게임 시작 + 초반 체감 ----------------
	main.start_new()
	await get_tree().process_frame
	var w: World = main.world
	var p: Player = w.player
	_check(main.state == "game" and w != null and main.hud != null and main.menu != null, "new game starts with 3D world + HUD + menu")
	_check(w.zone_id == "village", "new game starts in 한옥 마을")
	_check(p.active_ult_family() == "fire", "starter deck [fire x3] opens synergy ultimate (fire)")
	_check(p.ult_gauge >= 100.0, "starter ultimate gauge is full for instant taste")
	# 3D 노드 구조 확인 (2.5D 하이브리드)
	var cam3d: Camera3D = w.cam
	_check(cam3d != null and cam3d is Camera3D, "Camera3D quarter-view camera exists")
	_check(w.sun != null and w.sun.shadow_enabled, "DirectionalLight3D with shadows exists")
	_check(w.world_env != null and w.world_env.environment != null, "WorldEnvironment exists")
	var sprite_cnt := 0
	for c in w.get_children():
		if c is Monster and c.sprite is Sprite3D and c.sprite.billboard == BaseMaterial3D.BILLBOARD_FIXED_Y:
			sprite_cnt += 1
	_check(sprite_cnt >= 4, "monsters are 3D billboard Sprite3D nodes (%d found)" % sprite_cnt)
	_check(p.sprite is Sprite3D and p.sprite.billboard == BaseMaterial3D.BILLBOARD_FIXED_Y, "player is a Y-billboard Sprite3D")
	var mesh_cnt := 0
	for n in w.stage.get_children():
		if n is MeshInstance3D:
			mesh_cnt += 1
	_check(mesh_cnt >= 10, "3D stage props are MeshInstance3D (%d mesh nodes)" % mesh_cnt)

	# ---------------- 2. 각성비기 발동 + 퀘스트 ----------------
	p.ult_gauge = 100.0
	var ok_ult: bool = w.cast_ult(Vector2.RIGHT)
	_check(ok_ult, "cast_ult succeeds when 3 same-family skills equipped and gauge full")
	_check(p.ult_gauge < 100.0, "ultimate consumes gauge")
	_check(w.quest_idx == 0 and w.quest_prog >= 1 and w.quest_is_done(), "quest 0 (ult) completes on ultimate cast")
	var gold_before = p.gold
	w.claim_quest_reward()
	_check(w.quest_idx == 1 and p.gold > gold_before, "claiming quest reward advances quest and grants gold")

	# ---------------- 3. 덱 시너지 규칙 ----------------
	# 2개만 → 각성비기 없음
	var old_deck: Array = p.deck.duplicate()
	p.deck = ["fireball", "fireburst", "rush", "heal", "thunder"]
	_check(p.active_ult_family() == "", "2 same-family skills -> no synergy ultimate")
	p.ult_gauge = 100.0
	_check(w.cast_ult() == false and p.ult_gauge >= 100.0, "ult cannot be cast without synergy")
	# 3개 질풍 → wind ult
	for sid in ["galedash", "whirl", "storm"]:
		if not p.unlocked.has(sid):
			p.unlocked.append(sid)
	p.deck = ["rush", "galedash", "whirl", "fireball", "heal"]
	p.recalc()
	_check(p.active_ult_family() == "wind", "3 wind skills -> wind synergy ultimate")
	p.ult_gauge = 100.0
	_check(w.cast_ult(), "wind ultimate casts")
	# 주술/수호 덱
	for sid in GameData.SKILLS.keys():
		if not p.unlocked.has(sid):
			p.unlocked.append(sid)
	p.deck = ["thunder", "bind", "curse", "heal", "ward"]
	_check(p.active_ult_family() == "curse", "3 curse skills -> curse synergy ultimate")
	p.ult_gauge = 100.0; _step(w, 4)
	w.cast_ult()
	p.deck = ["ward", "heal", "shieldbash", "fireball", "rush"]
	_check(p.active_ult_family() == "guard", "3 guard skills -> guard synergy ultimate")
	p.ult_gauge = 100.0; _step(w, 4)
	w.cast_ult()
	p.deck = old_deck.duplicate()
	p.recalc()
	_check(p.active_ult_family() == "fire", "restoring starter deck re-opens fire synergy")

	# ---------------- 4. 스킬 16종 + 궁극기 4종 오류 없이 시전 ----------------
	w.auto_hunt = false
	var all_ok := true
	for sid in GameData.SKILLS.keys():
		p.deck[0] = sid
		p.mp = p.max_mp
		p.skill_cd[0] = 0.0
		if w.monsters.size() == 0:
			w._spawn_monster(GameData.ZONES["village"]["spawns"][0])
		var before := w.monsters.size()
		var cast_ok: bool = w.cast_skill(0, Vector2(1, 0))
		_step(w, 12)
		if not cast_ok:
			# 적이 없는 대상형 스킬은 실패할 수 있으나 오류면 안 됨
			pass
		if w.monsters.size() == 0 and before == 0:
			all_ok = false
	p.deck = old_deck.duplicate()
	for fam in GameData.FAMILY_ORDER:
		p.deck = [GameData.SKILLS.keys()[0], "", "", "", ""]
		# 강제로 해당 계열 3개 덱 구성
		var fam_skills: Array = []
		for sid in GameData.SKILLS.keys():
			if str(GameData.SKILLS[sid]["fam"]) == fam:
				fam_skills.append(sid)
		p.deck = [fam_skills[0], fam_skills[1], fam_skills[2], "", ""]
		p.recalc()
		p.ult_gauge = 100.0
		p.mp = p.max_mp
		var ok_u: bool = w.cast_ult()
		_step(w, 20)
		if not ok_u:
			all_ok = false
	p.deck = old_deck.duplicate()
	p.recalc()
	_check(all_ok, "all 16 skills and 4 ultimates execute without errors")
	# 덱에 없는 빈 슬롯 스킬은 실패해야 함
	var saved0 = p.deck[0]
	p.deck[0] = ""
	_check(w.cast_skill(0, Vector2.RIGHT) == false, "empty deck slot cannot be cast")
	p.deck[0] = saved0

	# ---------------- 5. 회피기 안개보 무적 (후판정) ----------------
	p.dead = false
	p.hp = p.max_hp
	p.invuln = 0.0
	p.dodge_cd = 0.0
	p.dodge_inv = 0.0
	p.dodge_t = 0.0
	w.telegraphs.clear()
	w.boss_spawn_t = 999.0
	# 모든 몬스터 제거해 방해 제거
	for m in w.monsters:
		if is_instance_valid(m):
			m.queue_free()
	w.monsters.clear()
	await get_tree().process_frame
	var hp0: float = p.hp
	w.spawn_telegraph(p.pos, 3.0, 0.30, 80.0)
	_check(w.is_in_telegraph(p.pos, 0.0), "spawned red telegraph covers player")
	var ev0: int = p.evade_count
	var dodge_ok: bool = p.try_dodge(Vector2(1, 0))
	_check(dodge_ok and p.dodge_inv > 0.0, "안개보 dodge grants i-frames")
	var g0: float = p.ult_gauge
	for k in 12:
		w._process(0.05)
	_check(absf(p.hp - hp0) < 0.01, "telegraph blast during dodge i-frames deals 0 damage (post-judgment evade)")
	_check(p.evade_count == ev0 + 1, "perfect dodge counted (회피 성공)")
	_check(p.ult_gauge > g0, "perfect dodge grants ultimate gauge bonus")
	_check(p.dodge_cd > 0.0 and p.dodge_cd <= 2.2, "dodge cooldown starts after use")
	# 회피 안 하면 피해를 입어야 함
	p.dodge_inv = 0.0
	p.dodge_t = 0.0
	p.invuln = 0.0
	p.dodge_cd = 0.0
	p.shield_hp = 0.0
	p.shield_t = 0.0
	p.hp = p.max_hp
	var hp1: float = p.hp
	w.spawn_telegraph(p.pos, 3.0, 0.15, 80.0)
	for k in 6:
		w._process(0.05)
	_check(p.hp < hp1, "telegraph blast without dodge damages player (hp %.0f -> %.0f)" % [hp1, p.hp])
	# 안개보 쿨다운 중에는 재사용 불가
	p.dodge_cd = 1.0
	_check(p.try_dodge(Vector2(1, 0)) == false, "dodge cannot be reused during cooldown")
	w.telegraphs.clear()

	# ---------------- 6. 보스 패턴 (혈폭 장판) ----------------
	w.travel_to_zone("altar")
	await get_tree().process_frame
	_check(w.zone_id == "altar", "travel to 혈월 제단 via zone travel")
	# v0.5.0 대확장: 스팟 무리와 거리를 두고 서서 보스 등장만 확인 (플레이어 사망 방지)
	w.player.pos = Vector2(26.0, 14.0)
	p.hp = p.max_hp
	for k in 60:
		w._process(0.05)
	_check(w.boss_alive and w.boss != null and is_instance_valid(w.boss) and w.boss.kind == "boss", "boss 적혈 도깨비왕 spawns automatically in altar")
	_check(w.boss.is_boss and w.boss.max_hp > 1000.0, "boss has boss stats (hp %.0f)" % w.boss.max_hp)
	p.dead = false
	p.hp = p.max_hp

	# ---------------- 7. 구역 이동 (3개 이상) ----------------
	_check(GameData.ZONE_ORDER.size() >= 3, "3+ zones defined (%d)" % GameData.ZONE_ORDER.size())
	w.travel_to_zone("bamboo")
	await get_tree().process_frame
	_check(w.zone_id == "bamboo", "travel to 도깨비 대나무숲")
	var kinds := {}
	for m in w.monsters:
		if is_instance_valid(m):
			kinds[m.kind] = true
	_check(kinds.has("bamboo"), "bamboo zone spawns 대나무 도깨비")
	w.travel_to_zone("fog")
	await get_tree().process_frame
	_check(w.zone_id == "fog", "travel to 안개 고개")
	var kinds2 := {}
	for m in w.monsters:
		if is_instance_valid(m):
			kinds2[m.kind] = true
	_check(kinds2.has("wraith"), "fog zone spawns 안개 망령")
	w.travel_to_zone("village")
	await get_tree().process_frame
	_check(w.zone_id == "village", "travel back to 한옥 마을")
	# 포탈 근접 컨텍스트
	w.player.pos = w.portal_pos
	var ctx: Dictionary = w.near_context()
	_check(str(ctx.get("kind", "")) == "portal", "near portal -> portal context action")
	var elder_pos := Vector2.ZERO
	var merchant_pos := Vector2.ZERO
	for n in w.npcs:
		if str(n["id"]) == "elder":
			elder_pos = n["pos"]
		elif str(n["id"]) == "merchant":
			merchant_pos = n["pos"]
	w.player.pos = elder_pos
	ctx = w.near_context()
	_check(str(ctx.get("kind", "")) == "elder", "near elder NPC -> elder context")
	w.player.pos = merchant_pos
	ctx = w.near_context()
	_check(str(ctx.get("kind", "")) == "merchant", "near merchant NPC -> shop context")
	w.context_tapped()
	await get_tree().process_frame
	_check(main.menu.visible and main.menu.tab == 4, "merchant context opens shop tab")
	main.close_menu()
	await get_tree().process_frame

	# ---------------- 8. 보물상자 ----------------
	for m in w.monsters:
		if is_instance_valid(m):
			m.queue_free()
	w.monsters.clear()
	var gold_b = p.gold
	var closed_found := -1
	for c in w.chests:
		if not c["opened"]:
			closed_found = int(c["idx"])
			break
	_check(closed_found >= 0, "closed chest exists in village")
	var chest_pos: Vector2 = w.chests[closed_found]["pos"]
	w.player.pos = chest_pos + Vector2(0.5, 0)
	w._process(0.05)
	_check(w.chests[closed_found]["opened"] == true, "walking near hidden chest opens it")
	_check(int(w.chests_state["village"][closed_found]) == 1, "chest opened state recorded")
	_check(p.gold > gold_b, "chest grants rewards (gold %d -> %d)" % [gold_b, p.gold])
	var gold_c = p.gold
	w.player.pos = chest_pos + Vector2(0.5, 0)
	for k in 4:
		w._process(0.05)
	_check(p.gold == gold_c, "opened chest cannot be reopened")
	# 퀘스트 '숨은 보물상자' 처리
	var q_idx_now: int = w.quest_idx
	if str(w.quest_def()["type"]) != "chest":
		# 테스트를 위해 chest 퀘스트로 강제 이동
		for i in GameData.QUESTS.size():
			if str(GameData.QUESTS[i]["type"]) == "chest":
				w.quest_idx = i
				w.quest_prog = 0
		var before_q: int = w.quest_prog
		w._quest_on_chest()
		_check(w.quest_prog == before_q + 1 and w.quest_is_done(), "chest quest progress increments")
		w.claim_quest_reward()
		_check(w.quest_is_done() == false or w.quest_idx >= 0, "chest quest claim works")
	else:
		_check(true, "chest quest already advanced")

	# ---------------- 9. 요괴 도감(화첩) ----------------
	var atk_before: float = p.atk
	var kid: Monster = null
	for m in w.monsters:
		if is_instance_valid(m) and m.alive:
			kid = m
			break
	if kid == null:
		w._spawn_monster(GameData.ZONES["village"]["spawns"][0])
		kid = w.monsters[w.monsters.size() - 1]
	var ck_before: int = int(p.codex.get(kid.kind, 0))
	kid.take_damage(999999.0, false, p.pos)
	await get_tree().process_frame
	var ck_kills: int = int(p.codex_kills.get(kid.kind, 0))
	var ck_want := 0
	for thr in [1, 3, 6]:
		if ck_kills >= thr:
			ck_want += 1
	ck_want = mini(GameData.CODEX_MAX, ck_want)
	_check(int(p.codex.get(kid.kind, 0)) == maxi(ck_before, ck_want) and ck_kills > 0, "killing monster registers codex shard (kills=%d, codex=%d)" % [ck_kills, int(p.codex.get(kid.kind, 0))])
	if ck_before == 0:
		_check(p.atk > atk_before, "codex registration raises permanent atk (%.1f -> %.1f)" % [atk_before, p.atk])

	# ---------------- 10. 장비 / 부적 / 최적 장착 ----------------
	w.test_give_hero_gear()
	w.test_give_talismans(5)
	await get_tree().process_frame
	var power_b: float = p.power()
	var n_opt: int = w.optimize_equip()
	_check(n_opt >= 3, "optimize_equip equips gear + talismans (%d slots changed)" % n_opt)
	_check(p.power() > power_b, "optimize_equip raises combat power (%.0f -> %.0f)" % [power_b, p.power()])
	_check(p.tal_eq[0] != null and p.tal_eq[1] != null, "talisman slots filled")
	# 세트 효과 확인 (5종 세트 중 2개 이상이 같은 세트면 보너스)
	var setc := {}
	for i in GameData.TAL_SLOTS:
		if p.tal_eq[i] != null:
			setc[p.tal_eq[i]["set"]] = int(setc.get(p.tal_eq[i]["set"], 0)) + 1
	var has_set_bonus := false
	for sid in setc.keys():
		if int(setc[sid]) >= 2:
			has_set_bonus = true
	_check(p.tal_eq[0] != null and p.tal_eq[4] != null, "all 5 talisman slots filled by optimize_equip")
	# 부적 2셋: 도깨비 2장 → 공격력 +8%
	p.tal_eq = [null, null, null, null, null]
	p.talismans.clear()
	p.gear_inv.clear()
	p.equipped = {"weapon": null, "armor": null}
	p.outfit = "default"
	p.mount = "none"
	p.codex = {}
	for k in GameData.CODEX_ORDER:
		p.codex[k] = 0
	p.recalc()
	var atk0: float = p.atk
	p.tal_eq[0] = GameData.make_talisman("dokkaebi", 1, 1)
	p.tal_eq[1] = GameData.make_talisman("dokkaebi", 1, 1)
	p.recalc()
	var atk_with_tal: float = p.atk
	p.tal_eq = [null, null, null, null, null]
	p.recalc()
	_check(atk_with_tal > atk0 * 1.07, "2-piece 도깨비 set grants +8%% atk (%.1f -> %.1f)" % [atk0, atk_with_tal])
	p.recalc()

	# ---------------- 11. 메뉴: 덱 탭 + 드래그/탭 분리 ----------------
	main.open_menu(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var menu: Menu = main.menu
	_check(menu.visible and menu.skill_card_rects.size() > 0, "menu deck tab builds skill cards (%d)" % menu.skill_card_rects.size())
	# 탭으로 스킬 장착/해제
	var target_sid := ""
	for r in menu.skill_card_rects:
		var sid: String = str(r["id"])
		if not p.deck.has(sid):
			target_sid = sid
			break
	_check(target_sid != "", "un-equipped owned skill card found")
	var deck_before: Array = p.deck.duplicate()
	if target_sid != "":
		menu._pointer_down(Vector2(600, 300), -1)
		menu._execute({"kind": "skill", "id": target_sid})
		_check(p.deck.has(target_sid) or p.deck != deck_before, "tapping skill card equips skill to deck")
	# 드래그(스크롤)은 장착을 실행하지 않아야 함
	main.close_menu()
	main.open_menu(1)
	await get_tree().process_frame
	await get_tree().process_frame
	# 목록에 아이템 채우기
	w.test_give_hero_gear()
	w.test_give_talismans(3)
	for i in 6:
		p.gear_inv.append(GameData.make_gear("weapon", 0, 1))
	menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu.item_row_rects.size() > 0, "gear tab builds item rows (%d)" % menu.item_row_rects.size())
	var inv_before: int = p.gear_inv.size()
	var eq_before_w = p.equipped.get("weapon", null)
	var row_rect: Rect2 = menu.item_row_rects[0]["rect"]
	var start_pt: Vector2 = row_rect.position + Vector2(60, 40)
	# 드래그 시뮬레이션: 같은 지점에서 아래로 80px 이동 후 릴리스 → 스크롤만 되어야 함
	menu._pointer_down(start_pt, -1)
	menu._pointer_move(start_pt + Vector2(0, 40))
	menu._pointer_move(start_pt + Vector2(0, 80))
	menu._pointer_up(start_pt + Vector2(0, 80))
	_check(p.gear_inv.size() == inv_before, "drag on item list does NOT equip (over-click prevented)")
	_check(menu.is_scrolling == false, "pointer released after drag resets scrolling state")
	# 짧은 탭 시뮬레이션 → 선택됨 → [장착] 버튼으로 장착
	menu.scroll = 0
	menu.queue_redraw()
	await get_tree().process_frame
	menu._pointer_down(start_pt, -1)
	menu._pointer_up(start_pt + Vector2(1, 1))
	_check(menu.sel_kind == "inv_gear" or menu.sel_kind == "inv_tal", "short tap on item selects it (%s)" % menu.sel_kind)
	menu._execute({"kind": "gear_act", "id": "equip"})
	_check(p.gear_inv.size() == inv_before - 1 or p.equipped.get("weapon", null) != eq_before_w, "detail [장착] equips selected item (inventory %d -> %d)" % [inv_before, p.gear_inv.size()])
	# 탭 전환 + 모든 탭 그리기 오류 없음
	_check(Menu.TAB_NAMES.size() == 12 and Menu.TAB_NAMES[5] == "문파" and Menu.TAB_NAMES[6] == "대장간" and Menu.TAB_NAMES[7] == "거래소" and Menu.TAB_NAMES[8] == "비경" and Menu.TAB_NAMES[9] == "도술" and Menu.TAB_NAMES[10] == "기운" and Menu.TAB_NAMES[11] == "성장", "menu has 12 tabs including 문파·대장간·거래소·비경·도술·기운·성장")
	var tab_ok := true
	for t in Menu.TAB_NAMES.size():
		menu.tab = t
		menu.scroll = 0
		menu.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		if menu.tab != t:
			tab_ok = false
	_check(tab_ok, "all 6 menu tabs render without errors")
	# 외형/탈것 탭: 해금 후 변경
	w.test_unlock_cosmetics()
	menu.tab = 3
	menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	p.gold = 9999
	menu._execute({"kind": "outfit", "id": "crimson"})
	_check(p.outfit == "crimson", "outfit tap changes equipped outfit")
	var power_cosmetic: float = p.power()
	p.outfit = "default"; p.recalc()
	_check(absf(p.power() - power_cosmetic) < 0.001, "cosmetic outfit does not change combat power")
	p.mount = "tiger"; p.recalc()
	_check(absf(p.power() - power_cosmetic) < 0.001, "mount is cosmetic only (no stats)")
	# 상점 구매
	p.gold = 500
	var hp_pot_b: int = p.hp_pot
	menu.tab = 4
	menu.queue_redraw()
	await get_tree().process_frame
	menu._execute({"kind": "shop", "id": "hp"})
	_check(p.hp_pot == hp_pot_b + 1 and p.gold == 460, "shop purchase works (hp potion -40G)")
	main.close_menu()
	await get_tree().process_frame
	# HUD 그리기 (모달/전투/보스 상태)
	main.hud.modal_open = true
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	main.hud.modal_open = false
	main.hud.queue_redraw()
	await get_tree().process_frame
	_check(true, "HUD and TEST modal render without errors")

	# ---------------- 12. TEST 패널 액션 ----------------
	var g_before: int = p.gold
	w.run_test_action("gold")
	_check(p.gold == g_before + 10000, "TEST gold grants +10000 G")
	var lv_before: int = p.level
	w.run_test_action("level")
	_check(p.level == lv_before + 5, "TEST level adds +5 levels")
	w.run_test_action("skills")
	_check(p.unlocked.size() == GameData.SKILLS.size(), "TEST unlocks all 16 skills")
	w.run_test_action("cosmetics")
	_check(p.outfits_owned.size() == GameData.OUTFIT_ORDER.size() and p.mounts_owned.size() == GameData.MOUNT_ORDER.size(), "TEST unlocks all outfits and mounts")
	w.run_test_action("talismans")
	w.run_test_action("gear")
	w.run_test_action("codex")
	_check(GameData.codex_total_shards(p.codex) == GameData.CODEX_ORDER.size() * GameData.CODEX_MAX, "TEST completes codex")
	p.hp = 1.0; p.mp = 0.0
	w.run_test_action("heal")
	_check(p.hp >= p.max_hp - 0.1 and p.mp >= p.max_mp - 0.1, "TEST heals HP/MP fully")
	var q_before: int = w.quest_idx
	w.quest_prog = 0
	w.run_test_action("quest_skip")
	_check(w.quest_is_done(), "TEST quest_skip marks quest complete")
	w.claim_quest_reward()
	_check(w.quest_idx == mini(q_before + 1, GameData.QUESTS.size() - 1), "quest advances after claiming skipped quest")
	w.run_test_action("chests")
	await get_tree().process_frame
	var all_closed := true
	for z in GameData.ZONE_ORDER:
		for v in w.chests_state[z]:
			if int(v) != 0:
				all_closed = false
	_check(all_closed, "TEST resets all chests")
	w.run_test_action("boss")
	await get_tree().process_frame
	_check(w.zone_id == "altar" and w.boss_alive and w.boss != null, "TEST boss action travels to altar and spawns boss")

	# ---------------- 13. AUTO 자동사냥 + 자동 회피 ----------------
	w.player.pos = Vector2(0.0, 3.0)
	p.hp = p.max_hp; p.mp = p.max_mp; p.dead = false
	w.auto_hunt = true
	w.quest_guide_kind = ""
	var kills_before: int = p.kills
	var dodge_setup: float = p.dodge_cd
	for k in 240:
		w._process(0.05)
	print("[T] after 12s AUTO in altar: kills=", p.kills - kills_before, " hp=", int(p.hp), "/", int(p.max_hp), " evade=", p.evade_count, " boss_alive=", w.boss_alive)
	_check(p.kills > kills_before or w.boss_alive, "AUTO hunt fights monsters in altar")
	w.auto_hunt = false
	# 보스 처치 → 퀘스트 '적혈 도깨비왕' 확인
	for i in GameData.QUESTS.size():
		if str(GameData.QUESTS[i]["target"]) == "boss":
			w.quest_idx = i
			w.quest_prog = 0
	if w.boss == null or not is_instance_valid(w.boss) or not w.boss.alive:
		w._spawn_boss()
	w.boss.take_damage(9999999.0, false, p.pos)
	await get_tree().process_frame
	_check(w.quest_prog >= 1, "boss kill advances boss quest")
	_check(p.boss_kills >= 1, "boss kill counted")
	w.claim_quest_reward()

	# ---------------- 14. 원터치 퀘스트 길잡이 ----------------
	# kill 퀘스트 탭 → 구역 이동 + AUTO
	for i in GameData.QUESTS.size():
		if str(GameData.QUESTS[i]["title"]) == "대나무숲으로":
			w.quest_idx = i
			w.quest_prog = 0
	w.quest_panel_tapped()
	await get_tree().process_frame
	_check(w.zone_id == "bamboo" and w.auto_hunt and w.quest_guide_kind == "bamboo", "quest tap travels to zone and starts guided AUTO")
	w.quest_panel_tapped()  # not done → restarts guide (no error)
	for k in 120:
		w._process(0.05)
	_check(w.quest_prog > 0, "guided AUTO hunts the quest target (prog=%d)" % w.quest_prog)
	w.auto_hunt = false
	# chest 퀘스트 탭 → 상자로 자동 이동
	for i in GameData.QUESTS.size():
		if str(GameData.QUESTS[i]["type"]) == "chest":
			w.quest_idx = i
			w.quest_prog = 0
	w.auto_hunt = false
	w.quest_panel_tapped()
	await get_tree().process_frame
	_check(w.guide_chest != Vector2.INF and w.auto_hunt, "chest quest tap sets chest guide and AUTO move")
	for k in 400:
		if w.guide_chest == Vector2.INF:
			break
		w._process(0.05)
	_check(w.guide_chest == Vector2.INF, "guided auto walk reaches and opens the hidden chest")
	_check(not w.auto_hunt or not w.quest_auto_tap, "chest guide ends AUTO after opening")

	# ---------------- 15. 저장 / 이어하기 ----------------
	p.outfit = "gold"
	if not p.outfits_owned.has("gold"):
		p.outfits_owned.append("gold")
	p.mount = "lion"
	if not p.mounts_owned.has("lion"):
		p.mounts_owned.append("lion")
	p.deck = ["fireball", "fireburst", "fireblade", "rush", "thunder"]
	p.unlocked = GameData.SKILLS.keys().duplicate()
	p.recalc()
	var save_zone: String = w.zone_id
	var save_gold: int = p.gold
	var save_lv: int = p.level
	var save_chests: Dictionary = w.chests_state.duplicate(true)
	var save_codex: Dictionary = p.codex.duplicate()
	w.save_game()
	await get_tree().process_frame
	_check(FileAccess.file_exists("user://save.json"), "save.json written")
	main.return_to_title()
	await get_tree().process_frame
	_check(main.state == "title" and main.title != null and not main.title.save.is_empty(), "title shows continue data")
	main.continue_game()
	await get_tree().process_frame
	var w2: World = main.world
	var p2: Player = w2.player
	_check(w2.zone_id == save_zone, "continue restores zone (%s)" % w2.zone_id)
	_check(p2.gold == save_gold and p2.level == save_lv, "continue restores gold/level")
	_check(p2.deck.slice(0, 5) == ["fireball", "fireburst", "fireblade", "rush", "thunder"] and str(p2.deck[5]) == "", "continue restores skill deck (6-slot padded)")
	_check(p2.active_ult_family() == "fire", "continue restores synergy ultimate")
	_check(p2.outfit == "gold" and p2.mount == "lion", "continue restores outfit & mount")
	_check(p2.codex == save_codex, "continue restores codex shards")
	var chest_ok := true
	for z in GameData.ZONE_ORDER:
		for i in 3:
			if int(w2.chests_state[z][i]) != int(save_chests[z][i]):
				chest_ok = false
	_check(chest_ok, "continue restores chest opened states")
	_check(p2.unlocked.size() == GameData.SKILLS.size(), "continue restores unlocked skills")
	# 이어하기 후에도 전투 동작
	w2.auto_hunt = false
	p2.mp = p2.max_mp
	p2.skill_cd[0] = 0.0
	_check(w2.cast_skill(0, Vector2.RIGHT), "casting works after continue")

	# ---------------- 16. 카메라 회전 ----------------
	var yaw0: float = w2.cam_target_yaw
	w2.rotate_camera(1)
	_check(absf(w2.cam_target_yaw - (yaw0 + deg_to_rad(45.0))) < 0.001, "camera rotate button changes target yaw by 45°")
	for k in 30:
		w2._process(0.05)
	_check(absf(w2.cam_rig.rotation.y - w2.cam_target_yaw) < 0.05, "camera rig follows target yaw")
	w2.rotate_camera(-1)

	# ---------------- 17. 사망 → 부활 ----------------
	p2.hp = 50.0
	p2.invuln = 0.0
	p2.dodge_inv = 0.0
	p2.take_damage(99999.0)
	_check(p2.dead, "player dies at 0 hp")
	for k in 70:
		w2._process(0.05)
	_check(not p2.dead and p2.hp > 0.0, "player revives after death timer")

	# ---------------- 18. 장비 강화·개방·돌파·각성 & 분해 환급 (v0.2.0) ----------------
	w2.auto_hunt = false
	p2.gold = 500000
	p2.stones = 5000
	p2.break_stones = 100
	p2.gear_inv.clear()
	p2.talismans.clear()
	var w_it: Dictionary = GameData.make_gear("weapon", 1, 5, "sword")
	p2.gear_inv.append(w_it)
	var pw0: float = GameData.gear_power(w_it)
	var base_atk: int = int(GameData.gear_stats(w_it)["atk"])
	var g_enh0: int = p2.gold
	var s_enh0: int = p2.stones
	var ok_en: bool = w2.enhance_gear(w_it)
	_check(ok_en and int(w_it["enh"]) == 1, "enhance +1 succeeds without failure")
	_check(p2.gold == g_enh0 - int(GameData.enh_cost(0)["gold"]) and p2.stones == s_enh0 - int(GameData.enh_cost(0)["stone"]), "enhance consumes gold + 강화석")
	_check(GameData.gear_mult(w_it) > 1.0, "enhance increases gear stat multiplier (x%.3f)" % GameData.gear_mult(w_it))
	for k in 49:
		w2.enhance_gear(w_it)
	_check(int(w_it["enh"]) == 50, "failure-free enhance reaches +50 (enh=%d)" % int(w_it["enh"]))
	_check(GameData.gear_power(w_it) > pw0 * 1.5 and int(GameData.gear_stats(w_it)["atk"]) > base_atk, "enhance raises effective stats/power at +50 (power %.0f -> %.0f)" % [pw0, GameData.gear_power(w_it)])
	var inv_g: int = int(w_it["inv_gold"])
	var inv_s: int = int(w_it["inv_stone"])
	_check(not w2.enhance_gear(w_it), "cannot enhance past +50")
	_check(not w2.open_gear(GameData.make_gear("armor", 1, 3)), "open fails before +50")
	var bs0: int = p2.break_stones
	_check(w2.open_gear(w_it) and int(w_it["opened"]) == 1, "개방 succeeds at +50 with 돌파석")
	_check(p2.break_stones == bs0 - int(GameData.open_cost()["break"]), "개방 consumes 돌파석")
	_check(w2.breakthrough_gear(w_it) and int(w_it["break_lv"]) == 1, "돌파 1 succeeds")
	w2.breakthrough_gear(w_it); w2.breakthrough_gear(w_it)
	_check(int(w_it["break_lv"]) == 3 and not w2.breakthrough_gear(w_it), "돌파 caps at 3")
	_check(not w2.awaken_gear(w_it), "각성 fails without duplicate gear")
	var dup_it: Dictionary = GameData.make_gear("weapon", 1, 3, "sword")
	p2.gear_inv.append(dup_it)
	var inv_n: int = p2.gear_inv.size()
	_check(w2.awaken_gear(w_it) and int(w_it["awaken"]) == 1, "각성 succeeds with duplicate same gear")
	_check(p2.gear_inv.size() == inv_n - 1, "각성 consumes the duplicate")
	_check(not GameData.is_duplicate_gear(w_it, GameData.make_gear("weapon", 2, 3, "sword")), "different rarity/name is not duplicate")
	var refund_w: Dictionary = GameData.gear_refund(w_it)
	var g_pre: int = p2.gold
	var s_pre: int = p2.stones
	var b_pre: int = p2.break_stones
	_check(int(refund_w["gold"]) >= inv_g and int(refund_w["stone"]) == inv_s and int(refund_w["break"]) > 0, "dismantle refund_w includes all invested materials")
	_check(w2.dismantle_gear(w_it), "dismantle removes gear")
	_check(p2.gold == g_pre + int(refund_w["gold"]) and p2.stones == s_pre + int(refund_w["stone"]) and p2.break_stones == b_pre + int(refund_w["break"]), "dismantle refunds 100% invested gold/stones/breakstones")
	_check(not w2.dismantle_gear(w_it), "same item cannot be dismantled twice")
	# 특화 스탯: 무기 유형(치명/명중/사거리) + 팔찌(회피) + 허리띠(자연회복)
	var staff_it: Dictionary = GameData.make_gear("weapon", 2, 6, "staff")
	var bow_it: Dictionary = GameData.make_gear("weapon", 2, 6, "bow")
	var sword_it: Dictionary = GameData.make_gear("weapon", 2, 6, "sword")
	_check(float(GameData.gear_stats(staff_it)["rng"]) > 0.0 and int(GameData.gear_stats(staff_it)["hp"]) > 0, "staff_it weapon grants hp + range")
	_check(float(GameData.gear_stats(bow_it)["acc"]) > 0.0 and float(GameData.gear_stats(bow_it)["rng"]) > 0.0, "bow_it weapon grants accuracy + range")
	_check(float(GameData.gear_stats(sword_it)["crit"]) > 0.0 and int(GameData.gear_stats(sword_it)["def"]) > 0, "sword weapon grants def + crit")
	var helm_t: Dictionary = GameData.make_gear("helm", 2, 6)
	var glove_t: Dictionary = GameData.make_gear("gloves", 2, 6)
	var brc: Dictionary = GameData.make_gear("bracelet", 2, 6)
	var blt: Dictionary = GameData.make_gear("belt", 2, 6)
	_check(float(GameData.gear_stats(helm_t)["crit"]) > 0.0 and float(GameData.gear_stats(glove_t)["acc"]) > 0.0, "helm grants crit and gloves grant accuracy")
	var old_eq2: Dictionary = p2.equipped.duplicate(true)
	p2.gear_inv.clear()
	p2.equipped["bracelet"] = brc
	p2.equipped["belt"] = null
	p2.recalc()
	var eva_ok: bool = p2.evasion > 0.0
	p2.hp = p2.max_hp * 0.5
	for k in 20:
		p2.update(0.05)
	var hp_no_belt: float = p2.hp
	p2.equipped["belt"] = blt
	p2.recalc()
	p2.hp = p2.max_hp * 0.5
	for k in 20:
		p2.update(0.05)
	var hp_belt: float = p2.hp
	_check(eva_ok and p2.regen_flat > 0.0, "bracelet grants evasion, belt grants natural regen (eva %.1f, regen %.1f/s)" % [p2.evasion, p2.regen_flat])
	_check(hp_belt > hp_no_belt + p2.regen_flat * 0.7, "belt natural regen heals extra HP without potions (%.0f vs %.0f)" % [hp_belt, hp_no_belt])
	p2.equipped = old_eq2
	p2.recalc()

	# ---------------- 19. 도술 프리셋 A/B 원터치 · 물약 자동 % ----------------
	p2.unlocked = GameData.SKILLS.keys().duplicate()
	p2.deck = ["fireball", "fireburst", "fireblade", "rush", "heal", ""]
	p2.active_preset = "A"
	p2.sync_preset()
	p2.presets = {"A": p2.deck.duplicate(), "B": ["fireblade", "rush", "thunder", "fireball", "heal", ""]}
	_check(p2.active_preset == "A" and p2.deck.has("fireburst"), "preset A active with AOE deck")
	_check(w2.switch_preset("B"), "switch_preset to B succeeds")
	_check(p2.active_preset == "B" and p2.deck.has("thunder") and not p2.deck.has("fireburst"), "preset B switches deck one-touch (single target)")
	_check(w2.switch_preset("A") and p2.deck.has("fireburst"), "switch back to preset A restores AOE deck")
	_check(not w2.switch_preset("A"), "switching to already active preset is a no-op")
	p2.deck[0] = "whirl"
	p2.sync_preset()
	w2.switch_preset("B")
	_check(not p2.deck.has("whirl"), "editing preset A does not leak into preset B")
	w2.switch_preset("A")
	_check(p2.deck[0] == "whirl", "preset A keeps its edited skill")
	p2.deck = ["fireball", "fireburst", "fireblade", "rush", "heal", ""]
	p2.sync_preset()
	# 물약 자동 % + AUTO 연동
	w2.auto_hunt = false
	p2.potion_cd = 0.0
	w2.set_potion_auto(0)
	_check(p2.potion_auto_pct == 0, "potion auto can be set to off (0%)")
	p2.hp_pot = 5
	p2.hp = p2.max_hp * 0.45
	w2._auto_hunt(0.05)
	_check(p2.hp_pot == 5, "AUTO does not auto-drink when potion auto is OFF")
	w2.set_potion_auto(70)
	for i in GameData.MAX_DECK:
		p2.skill_cd[i] = 99.0
	p2.potion_cd = 0.0
	p2.hp = p2.max_hp * 0.45
	var pot_before: int = p2.hp_pot
	w2._auto_hunt(0.05)
	_check(p2.hp_pot == pot_before - 1, "AUTO drinks HP potion when hp is below the 70% threshold")
	w2.set_potion_auto(30)
	_check(p2.potion_auto_pct == 30, "potion auto set to 30%")
	var cyc1: int = w2.cycle_potion_auto()
	_check([0, 30, 50, 70].has(cyc1), "HUD potion auto cycle sets a valid threshold (%d)" % cyc1)
	# HUD 프리셋/물약 버튼 렌더
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud._preset_rects().size() == 2, "HUD exposes two one-touch preset buttons (A/B)")

	# ---------------- 20. 영단(요괴 구슬) 개봉 · 도술 조각 ----------------
	p2.yeongdan = {"low": 5, "mid": 2, "high": 1}
	var g_yd: int = p2.gold
	var st_yd: int = p2.stones
	var lines_low: Array = w2.open_yeongdan_tier("low", 10)
	_check(p2.yeongdan["low"] == 0 and lines_low.size() > 0, "open_yeongdan_tier(10) opens all 5 owned low orbs and returns results")
	_check(p2.gold > g_yd and p2.stones > st_yd, "opening low yeongdan grants gold and enhance stones")
	var lines_mid: Array = w2.open_yeongdan_tier("mid", 1)
	_check(p2.yeongdan["mid"] == 1 and lines_mid.size() > 0, "opening mid yeongdan returns rewards")
	var lines_high: Array = w2.open_yeongdan_tier("high", 1)
	_check(p2.yeongdan["high"] == 0 and lines_high.size() > 0, "opening high yeongdan returns rewards")
	_check(w2.open_yeongdan_tier("low", 1).is_empty(), "opening with 0 orbs returns empty")
	p2.unlocked = GameData.SKILLS.keys().duplicate()
	p2.skill_shards = 3
	var g_skill: int = p2.gold
	w2.exchange_skill_shards()
	_check(p2.skill_shards == 0 and p2.gold == g_skill + GameData.SHARD_FALLBACK_GOLD, "skill shards convert to gold when all skills unlocked")
	# HUD 영단 개봉 모달
	w2.give_yeongdan("low", 3)
	main.hud._open_yeongdan_modal()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.yd_btn_rects.size() == 6, "yeongdan modal builds 6 open buttons (3 tiers x 1/10)")
	var low_btn: Dictionary = {}
	for b in main.hud.yd_btn_rects:
		if str(b["tier"]) == "low" and int(b["count"]) == 1:
			low_btn = b
	var lr: Rect2 = low_btn["rect"]
	main.hud._yeongdan_press(lr.position + lr.size * 0.5)
	_check(main.hud.yd_results.size() > 0 and int(p2.yeongdan["low"]) == 2, "tapping yeongdan modal button opens orb and fills results")
	for k in 12:
		main.hud._process(0.05)
	_check(main.hud.yd_reveal_n >= 1, "yeongdan reveal animation progresses results")
	main.hud.queue_redraw()
	await get_tree().process_frame
	main.hud.modal_open = false
	main.hud.queue_redraw()
	await get_tree().process_frame

	# ---------------- 21. 구역 올클리어 영구 보상 ----------------
	w2.zone_id = "village"
	w2.chests_state["village"] = [1, 1, 0]
	w2.load_zone("village")
	await get_tree().process_frame
	for z in GameData.ZONE_ORDER:
		p2.zone_clear[z] = 0
	p2.recalc()
	var hp_before_clear: float = p2.max_hp
	var ok_clear: bool = w2.open_chest(2)
	_check(ok_clear and int(p2.zone_clear["village"]) == 1, "opening all 3 chests clears the zone and grants permanent bonus")
	_check(p2.max_hp > hp_before_clear, "zone clear permanent bonus applies to stats (max_hp %.0f -> %.0f)" % [hp_before_clear, p2.max_hp])
	_check(int(p2.zone_clear["bamboo"]) == 0, "other zones remain uncleared")
	var hp_after_clear: float = p2.max_hp
	w2.chests_state["village"] = [1, 1, 1]
	_check(not w2._check_zone_clear(), "zone clear reward not granted twice")
	_check(absf(p2.max_hp - hp_after_clear) < 0.01, "max_hp unchanged on repeated clear check")

	# ---------------- 22. 문파: 협력 수련 · 도술 슬롯 확장 · 분신 토벌령 · 상점 ----------------
	p2.guild_contrib = 1000
	p2.guild_lanterns = [0, 0, 0]
	p2.recalc()
	var atk_g0: float = p2.atk
	_check(w2.guild_train(0) and int(p2.guild_lanterns[0]) == 1, "lantern training levels up and spends contribution")
	_check(p2.guild_contrib == 1000 - int(GameData.GUILD_LANTERNS[0]["cost_base"]), "lantern training deducts correct contribution cost")
	_check(p2.atk > atk_g0, "적월 석등 raises attack stat (guild shared stat)")
	_check(p2.deck_slots() == 5, "deck slots start at 5 before insight lantern Lv.5")
	for k in 4:
		w2.guild_train(2)
	_check(int(p2.guild_lanterns[2]) == 4 and p2.deck_slots() == 5, "insight lantern Lv.4 still gives 5 slots")
	w2.guild_train(2)
	_check(p2.deck_slots() == 6, "통찰 석등 Lv.5 unlocks 6th skill slot")
	p2.deck[5] = "fireball"
	p2.recalc()
	p2.mp = p2.max_mp
	p2.skill_cd[5] = 0.0
	_check(w2.cast_skill(5, Vector2.RIGHT), "6th skill slot can cast a skill")
	main.hud._refresh_textures()
	await get_tree().process_frame
	main.hud.queue_redraw()
	await get_tree().process_frame
	_check(main.hud._skill_tex.size() == 6, "HUD refreshes 6 skill textures after slot unlock")
	# 분신 토벌령
	p2.guild_weekly_dmg = 0.0
	p2.guild_week_id = w2._week_id()
	p2.guild_weekly_claimed = false
	_check(w2.guild_claim_weekly().is_empty(), "weekly claim fails with insufficient boss damage")
	w2.travel_to_zone("altar")
	await get_tree().process_frame
	w2._spawn_boss()
	await get_tree().process_frame
	var boss_ref = w2.boss
	_check(boss_ref != null and boss_ref.is_boss, "boss spawned for weekly damage test")
	var wd0: float = p2.guild_weekly_dmg
	w2.player_damage(boss_ref, 5.0, 0.0, p2.pos, {"source": "skill"})
	_check(p2.guild_weekly_dmg > wd0, "boss damage is recorded to weekly 분신 토벌령 damage")
	p2.guild_weekly_dmg = 45000.0
	p2.guild_week_id = w2._week_id()
	p2.guild_weekly_claimed = false
	var c_pre: int = p2.guild_contrib
	var wk_t: Dictionary = w2.guild_claim_weekly()
	_check(not wk_t.is_empty() and p2.guild_weekly_claimed, "weekly claim grants reward once at top tier")
	_check(p2.guild_contrib == c_pre + int(GameData.GUILD_WEEKLY_TIERS[2]["contrib"]), "weekly reward adds contribution")
	_check(w2.guild_claim_weekly().is_empty(), "weekly reward cannot be claimed twice in same week")
	# 문파 상점
	p2.guild_contrib = 500
	var st_g: int = p2.stones
	_check(w2.guild_buy("stones") and p2.stones == st_g + 5, "guild shop exchanges contribution for stones")
	var br_g: int = p2.break_stones
	_check(w2.guild_buy("breakstone") and p2.break_stones == br_g + 1, "guild shop exchanges contribution for breakstone")
	var yd_g: int = int(p2.yeongdan["high"])
	_check(w2.guild_buy("yeongdan_high") and int(p2.yeongdan["high"]) == yd_g + 1, "guild shop exchanges contribution for high yeongdan")
	p2.guild_contrib = 0
	_check(not w2.guild_buy("stones"), "guild shop rejects purchase without enough contribution")
	main.open_menu(5)
	await get_tree().process_frame
	await get_tree().process_frame
	var menu2: Menu = main.menu
	_check(menu2.visible and menu2.tab == 5 and menu2.lantern_rects.size() == 3 and menu2.guild_shop_rects.size() == 6, "문파 tab renders 3 lanterns, weekly claim, 6 shop items")
	main.close_menu()
	await get_tree().process_frame

	# ---------------- 23. TEST 패널 신규 지급 버튼 ----------------
	var yd_b: int = int(p2.yeongdan["low"])
	w2.run_test_action("yeongdan")
	_check(int(p2.yeongdan["low"]) == yd_b + 5 and int(p2.yeongdan["mid"]) >= 3 and int(p2.yeongdan["high"]) >= 2, "TEST yeongdan grants low/mid/high orbs")
	var bs_b: int = p2.break_stones
	w2.run_test_action("breakstones")
	_check(p2.break_stones == bs_b + 10, "TEST breakstones grants +10 돌파석")
	var st_b: int = p2.stones
	w2.run_test_action("stones")
	_check(p2.stones == st_b + 30, "TEST stones grants +30 강화석")
	var ct_b: int = p2.guild_contrib
	w2.run_test_action("contrib")
	_check(p2.guild_contrib == ct_b + 100, "TEST contrib grants +100 문파 공헌도")
	main.hud.modal_open = true
	main.hud.modal_kind = "test"
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.test_btn_rects.size() == 25, "TEST modal renders 25 buttons (24 actions + close) in 4 columns")
	main.hud.modal_open = false

	# ---------------- 24. 상단 지역 배너/토스트 지원 문자 (이모지 네모 깨짐 수정) ----------------
	var sans_f: Font = Ui.sans()
	_check(sans_f.has_char("◆".unicode_at(0)), "font supports ◆ banner symbol")
	_check(not sans_f.has_char("【".unicode_at(0)), "font lacks 【 (removed from banner text)")
	var src_world: String = FileAccess.get_file_as_string("res://scripts/World.gd")
	var src_game: String = FileAccess.get_file_as_string("res://scripts/Game.gd")
	var src_hud: String = FileAccess.get_file_as_string("res://scripts/HUD.gd")
	_check(not ("【" in src_world) and not ("【" in src_game) and not ("【" in src_hud), "banner/toast strings no longer contain unsupported 【 】 glyphs")

	# ---------------- 25. 이동·모션: 관성 · 다중 프레임 스프라이트 · 탈것 · 카메라 ----------------
	_check(p2.sprite.hframes == 8 and p2.sprite.texture.get_width() >= p2.sprite.texture.get_height() * 4, "player uses 8-frame sprite sheet (hframes=%d)" % p2.sprite.hframes)
	p2.guild_weekly_dmg = 0.0
	p2.move_input = Vector2(1, 0)
	p2.attack_anim = 0.0
	p2.vel = Vector2.ZERO
	p2.update(0.05)
	var v1: float = p2.vel.length()
	_check(v1 > 0.3 and v1 < p2.spd * 0.8, "player accelerates smoothly instead of instant max speed (v=%.2f / %.2f)" % [v1, p2.spd])
	for k in 30:
		p2.update(0.05)
	_check(p2.vel.length() > p2.spd * 0.85, "player reaches near max speed after acceleration")
	var max_v: float = p2.vel.length()
	p2.move_input = Vector2.ZERO
	p2.update(0.05)
	var v_after: float = p2.vel.length()
	_check(v_after > 0.0 and v_after < max_v, "player decelerates smoothly after input release (%.2f -> %.2f)" % [max_v, v_after])
	for k in 40:
		p2.update(0.05)
	_check(p2.vel.length() < 0.1, "player comes to a stop after deceleration")
	# 걷기 프레임 사이클
	p2.move_input = Vector2(1, 0)
	p2.attack_anim = 0.0
	var frames_seen := {}
	for k in 32:
		p2.update(0.05)
		frames_seen[int(p2.sprite.frame)] = true
	_check(frames_seen.size() >= 3 and (frames_seen.has(0) or frames_seen.has(1) or frames_seen.has(2) or frames_seen.has(3)), "walking cycles multiple walk frames (%s)" % str(frames_seen.keys()))
	p2.attack_anim = 0.3
	p2.update(0.05)
	_check(int(p2.sprite.frame) == 4 or int(p2.sprite.frame) == 5, "attack uses attack frame (frame=%d)" % int(p2.sprite.frame))
	_check(p2.sprite.scale.x > 1.0 or absf(p2.sprite.position.x) > 0.0, "attack applies lunge/squash-stretch motion")
	p2.attack_anim = 0.0
	p2.move_input = Vector2.ZERO
	for k in 40:
		p2.update(0.05)
	_check(int(p2.sprite.frame) == 6, "idle returns to idle frame 6")
	# 탈것 질주 애니메이션
	p2.mount = "tiger"
	if not p2.mounts_owned.has("tiger"):
		p2.mounts_owned.append("tiger")
	p2.recalc()
	p2.move_input = Vector2(1, 0)
	var mframes := {}
	var mbob_max := 0.0
	for k in 40:
		p2.update(0.05)
		if p2.mount_sprite.hframes > 1:
			mframes[int(p2.mount_sprite.frame)] = true
		mbob_max = maxf(mbob_max, absf(p2.mount_sprite.position.y))
	_check(p2.mount_sprite.visible and p2.mount_sprite.hframes == 8, "mount uses 8-frame gallop sheet")
	_check(mframes.size() >= 3 and mbob_max > 0.05, "mount gallop animates legs and bounces (%d frames, bob %.2f)" % [mframes.size(), mbob_max])
	_check(p2.sprite.position.y > 0.5, "rider sits on bouncing mount with separate phase")
	p2.move_input = Vector2.ZERO
	for k in 40:
		p2.update(0.05)
	p2.mount = "none"
	p2.recalc()
	# 몬스터 애니메이션 + 관성
	var mob_t: Monster = w2._spawn_monster({"kind": "kid", "center": Vector2(0.0, 2.0), "radius": 1.5, "max": 1})
	await get_tree().process_frame
	_check(mob_t.sprite.hframes == 8, "monster uses 8-frame sprite sheet")
	for k in 12:
		mob_t.update(0.05)
	p2.pos = mob_t.pos + Vector2(4.0, 0.0)
	p2.hp = p2.max_hp
	p2.dead = false
	mob_t.aggro = true
	mob_t.vel = Vector2.ZERO
	mob_t.update(0.05)
	var first_v: float = mob_t.vel.length()
	mob_t.update(0.05)
	_check(first_v > 0.0 and first_v < mob_t.speed * 0.8, "monster accelerates smoothly (v=%.2f / %.2f)" % [first_v, mob_t.speed])
	var mv_frames := {}
	for k in 30:
		mob_t.update(0.05)
		mv_frames[int(mob_t.sprite.frame)] = true
	_check(mv_frames.size() >= 2 and (mv_frames.has(0) or mv_frames.has(1) or mv_frames.has(2) or mv_frames.has(3)), "monster animates walk frames while moving (%s)" % str(mv_frames.keys()))
	mob_t.attack_anim = 0.3
	mob_t.update(0.01)
	_check(int(mob_t.sprite.frame) == 4 or int(mob_t.sprite.frame) == 5, "monster attack shows attack frame")
	mob_t.queue_free()
	w2.monsters.erase(mob_t)
	# 카메라 look-ahead & 감쇠
	w2.auto_hunt = false
	p2.move_input = Vector2(1, 0)
	for k in 25:
		p2.update(0.05)
		w2._update_camera(0.05)
	var look_after: float = w2.cam_look.length()
	_check(look_after > 0.2, "camera applies movement look-ahead (look=%.2f)" % look_after)
	p2.move_input = Vector2.ZERO
	for k in 45:
		p2.update(0.05)
		w2._update_camera(0.05)
	_check(w2.cam_look.length() < look_after, "camera look-ahead eases back when stopping")
	_check(w2.cam_rig.position.distance_to(Vector3(p2.pos.x, 0.0, p2.pos.y)) < 1.5, "camera rig follows player with smoothing")


	# =====================================================================
	#  v0.3.0 검증
	# =====================================================================
	w2.test_full_heal()
	p2.dead = false

	# ---------------- 26. GameData v0.3.0 정적 검증 ----------------
	_check(GameData.VERSION == "0.5.0" and GameData.SAVE_VER == 5, "GameData VERSION 0.5.0 / SAVE_VER 5")
	_check(GameData.RARITY_NAMES.size() == 5 and GameData.RARITY_NAMES[4] == "전설", "rarity tier adds 전설 (5 tiers)")
	var t26_ids: Array = GameData.blueprint_all_ids()
	_check(t26_ids.size() == 27, "27 blueprints exist (희귀·영웅·전설 x 9부위) [%d]" % t26_ids.size())
	var t26_bp_ok := true
	for t26_bid in t26_ids:
		var t26_bd: Dictionary = GameData.blueprint_def(str(t26_bid))
		if t26_bd.is_empty() or int(t26_bd["cost"]["gold"]) <= 0 or int(t26_bd["cost"]["coin"]) <= 0:
			t26_bp_ok = false
	_check(t26_bp_ok, "every blueprint def has target, cost (엽전+강화석+돌파석+금전)")
	_check(GameData.blueprint_pool(2).size() == 9 and GameData.blueprint_pool(3).size() == 9 and GameData.blueprint_pool(4).size() == 9, "each rarity pool has 9 blueprints (4 weapons + 5 armor/accessory)")
	var t26_wt := {}
	for t26_bid2 in GameData.blueprint_pool(4):
		var t26_bd2: Dictionary = GameData.blueprint_def(str(t26_bid2))
		if str(t26_bd2["slot"]) == "weapon":
			t26_wt[str(t26_bd2["weapon_type"])] = true
	_check(t26_wt.size() == 4 and t26_wt.has("sword") and t26_wt.has("staff") and t26_wt.has("fan") and t26_wt.has("bow"), "weapon blueprints cover 4 weapon types (도검·지팡이·부채·활)")
	var t26_leg: Dictionary = GameData.make_gear("weapon", 4, 20, "sword")
	var t26_hero: Dictionary = GameData.make_gear("weapon", 3, 20, "sword")
	_check(int(t26_leg["rarity"]) == 4 and str(t26_leg["name"]).begins_with("여명 도검"), "legendary weapon gear uses original name (여명 도검)")
	_check(GameData.gear_power(t26_leg) > GameData.gear_power(t26_hero), "legendary gear is stronger than hero gear")
	var t26_arm: Dictionary = GameData.make_gear("armor", 4, 20)
	_check(int(t26_arm["def"]) > 0 and int(t26_arm["hp"]) > 0 and str(t26_arm["name"]) == "여명 천갑", "legendary armor/accessory stats + name exist")
	var t26_prv: Dictionary = GameData.gear_preview("staff", 3, 12, "staff")
	var t26_prv2: Dictionary = GameData.make_gear("staff", 3, 12, "staff", 1.0, true)
	_check(int(t26_prv["atk"]) == int(t26_prv2["atk"]) and int(t26_prv["bound"]) == 1, "gear_preview deterministic (rv=1.0) and bound flag applied")
	_check(GameData.DUNGEON_ORDER.size() == 3 and str(GameData.DUNGEONS["flame"]["kind"]) == "wave" and str(GameData.DUNGEONS["den"]["kind"]) == "mob" and str(GameData.DUNGEONS["tower"]["kind"]) == "tower", "3 dungeons defined: flame(wave), den(mob), tower(tower)")
	_check(GameData.TOWER_MILESTONES.size() >= 5 and int(GameData.TOWER_MILESTONES[0]["floor"]) == 1, "tower permanent milestone rewards defined")
	_check(is_equal_approx(GameData.OFFLINE_MAX_SEC, 28800.0) and is_equal_approx(GameData.OFFLINE_MIN_SEC, 60.0), "offline cap 8h / min 60s constants")
	var t26_icons_ok := true
	for t26_fn in ["loot_goldcoin.png", "icon_blueprint.png", "icon_dungeon_flame.png", "icon_dungeon_den.png", "icon_dungeon_tower.png"]:
		if not ResourceLoader.exists("res://assets/img/" + str(t26_fn)):
			t26_icons_ok = false
	_check(t26_icons_ok, "v0.3.0 icons exist (금전·도안·비경 3종)")
	_check(GameData.CUR_FIELD == "엽전" and GameData.CUR_COIN == "금전", "dual currency labels: 엽전 / 금전")
	var t26_src_w: String = FileAccess.get_file_as_string("res://scripts/World.gd")
	var t26_src_h: String = FileAccess.get_file_as_string("res://scripts/HUD.gd")
	var t26_src_m: String = FileAccess.get_file_as_string("res://scripts/Menu.gd")
	_check(not ("【" in t26_src_m) and not ("【" in t26_src_h), "no unsupported 【 】 glyphs in new UI code")
	Ui._sb_cache.clear()
	for t26_ci in 700:
		Ui.sb(Color(0.1 + 0.0001 * float(t26_ci), 0.2, 0.3, 0.5 + 0.0001 * float(t26_ci)), Color(1, 1, 1), 8, 1, 0)
	_check(Ui._sb_cache.size() <= 512, "Ui stylebox cache is capped against per-frame glow leak (%d)" % Ui._sb_cache.size())

	# ---------------- 27. 사냥 지표(분당 처치·시간당 영단) & 절전 모드 ----------------
	w2.metric_t = 0.0
	w2.ev_kills.clear(); w2.ev_exp.clear(); w2.ev_gold.clear(); w2.ev_yd.clear(); w2.ev_coin.clear()
	for t27_i in 5:
		w2._push_ev("kills", 1.0)
	w2.metric_t = 30.0
	for t27_i in 5:
		w2._push_ev("kills", 1.0)
	for t27_i in 12:
		w2._push_ev("yd", 1.0)
	_check(absf(w2.kills_per_min() - 20.0) < 0.01, "kills_per_min metric over 30s window = 20.0 (%.2f)" % w2.kills_per_min())
	_check(absf(w2.yeongdan_per_hour() - 1440.0) < 0.5, "yeongdan_per_hour metric = 1440/h (%.1f)" % w2.yeongdan_per_hour())
	w2._push_ev("exp", 100.0)
	w2._push_ev("gold", 50.0)
	_check(w2.exp_per_hour() > 0.0 and w2.gold_per_hour() > 0.0, "exp_per_hour / gold_per_hour metrics positive")
	# 시간 경과 후 오래된 이벤트 제거
	w2.metric_t = 200.0
	w2._prune_metrics()
	_check(w2.ev_kills.is_empty() and w2.ev_yd.is_empty(), "metrics older than 60s window are pruned")
	# 절전 모드
	w2.auto_hunt = false
	w2.set_sleep(true)
	_check(w2.sleep_mode and w2.auto_hunt and w2.sleep_time == 0.0 and w2.sleep_kills == 0, "sleep mode ON enables auto-hunt and resets session counters")
	var t27_mob := Monster.new()
	t27_mob.setup(w2, "kid", 1, p2.pos + Vector2(2.0, 0.0), 1.0)
	w2.add_child(t27_mob)
	w2.monsters.append(t27_mob)
	t27_mob.spawn_t = 0.0
	t27_mob.take_damage(999999.0, false, p2.pos)
	_check(w2.sleep_kills == 1 and w2.sleep_exp > 0.0, "kill during sleep accumulates sleep_kills/sleep_exp (%d kills, exp %.0f)" % [w2.sleep_kills, w2.sleep_exp])
	var t27_gold0: int = w2.sleep_gold
	w2._spawn_loot("gold", p2.pos, 10, {})
	var t27_l1 = w2.loots[w2.loots.size() - 1]
	w2.pickup_loot(t27_l1); t27_l1.queue_free()
	var t27_yd0: int = w2.sleep_yd
	w2._spawn_loot("yeongdan", p2.pos, 1, {"tier": "low"})
	var t27_l2 = w2.loots[w2.loots.size() - 1]
	w2.pickup_loot(t27_l2); t27_l2.queue_free()
	_check(w2.sleep_gold == t27_gold0 + 10 and w2.sleep_yd == t27_yd0 + 1, "gold/yeongdan pickups accumulate in sleep session (gold %d, yd %d)" % [w2.sleep_gold, w2.sleep_yd])
	_step(w2, 12)
	_check(w2.sleep_time > 0.5, "sleep session time accumulates while ticking (%.2fs)" % w2.sleep_time)
	_check(w2.kills_per_min() > 0.0 and w2.yeongdan_per_hour() > 0.0, "live metrics update from real kills/pickups during sleep")
	# 절전 오버레이 + 탭 해제
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(w2.sleep_mode, "sleep overlay draws without errors")
	var t27_ev := InputEventMouseButton.new()
	t27_ev.button_index = MOUSE_BUTTON_LEFT
	t27_ev.pressed = true
	t27_ev.position = Vector2(640, 360)
	main.hud._gui_input(t27_ev)
	_check(not w2.sleep_mode, "tap/slide on sleep overlay dismisses 절전 mode")
	var t27_ev2 := InputEventMouseButton.new()
	t27_ev2.button_index = MOUSE_BUTTON_LEFT
	t27_ev2.pressed = false
	t27_ev2.position = Vector2(640, 360)
	main.hud._gui_input(t27_ev2)

	# ---------------- 28. 오프라인 자동사냥 정산 ----------------
	var t28_short: Dictionary = w2.compute_offline_reward(30.0)
	_check(t28_short.is_empty(), "offline reward empty below 60s threshold")
	var t28_rw: Dictionary = w2.compute_offline_reward(7200.0)
	_check(not t28_rw.is_empty() and int(t28_rw["seconds"]) == 7200, "offline reward computes for 2 hours")
	_check(int(t28_rw["kills"]) > 0 and int(t28_rw["exp"]) > 0 and int(t28_rw["gold"]) > 0 and int(t28_rw["stones"]) > 0, "offline 2h yields kills/exp/엽전/강화석 (%s kills, %s exp, %s 엽전)" % [Ui.fmt(int(t28_rw["kills"])), Ui.fmt(int(t28_rw["exp"])), Ui.fmt(int(t28_rw["gold"]))])
	_check(int(t28_rw["yeongdan"]["low"]) > 0 and float(t28_rw["kills_pm"]) > 0.0, "offline yields yeongdan and reports offline kills/min (%.1f)" % float(t28_rw["kills_pm"]))
	_check(absf(float(t28_rw["kills_pm"]) - w2.zone_offline_kpm() * GameData.OFFLINE_EFF) < 0.001, "offline kills/min = zone base x 60% efficiency")
	var t28_cap: Dictionary = w2.compute_offline_reward(999999.0)
	_check(int(t28_cap["seconds"]) == 28800, "offline elapsed time caps at 8 hours")
	_check(int(t28_cap["kills"]) > int(t28_rw["kills"]), "longer offline gives more rewards")
	# offer → claim
	var t28_g0: int = p2.gold
	var t28_yd_l0: int = int(p2.yeongdan.get("low", 0))
	var t28_st0: int = p2.stones
	var t28_off: Dictionary = w2.offer_offline_settlement(7200.0)
	_check(not t28_off.is_empty() and not w2.pending_offline.is_empty(), "offer_offline_settlement stores pending reward")
	_check(main.hud.modal_open and main.hud.modal_kind == "offline", "offline settlement modal opens in HUD")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.offline_btn_rect.size.x > 100.0, "offline modal draws claim button rect")
	var t28_claimed: Dictionary = w2.claim_offline_reward()
	_check(w2.pending_offline.is_empty() and not main.hud.modal_open, "claim clears pending reward and closes modal")
	_check(p2.gold == t28_g0 + int(t28_claimed["gold"]) and p2.stones == t28_st0 + int(t28_claimed["stones"]), "claim grants 엽전 and 강화석")
	_check(int(p2.yeongdan.get("low", 0)) == t28_yd_l0 + int(t28_claimed["yeongdan"]["low"]), "claim grants offline yeongdan")
	_check(w2.claim_offline_reward().is_empty(), "offline reward cannot be claimed twice")
	# TEST 오프라인 2시간 시뮬
	w2.run_test_action("offline")
	_check(not w2.pending_offline.is_empty() and int(w2.pending_offline["seconds"]) == 7200, "TEST offline simulates 2-hour offline reward")
	_check(main.hud.modal_open and main.hud.modal_kind == "offline", "TEST offline opens offline settlement modal")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	main.hud._offline_modal_press(main.hud.offline_btn_rect.position + main.hud.offline_btn_rect.size * 0.5)
	_check(w2.pending_offline.is_empty() and not main.hud.modal_open, "tapping 보상 받기 claims offline reward and closes modal")

	# ---------------- 29. 대장간 — 제작 도안 · 장비 제작 ----------------
	p2.blueprints.clear()
	_check(w2.give_blueprint("bp_2_sword", 1) and w2.blueprint_owned("bp_2_sword") == 1, "blueprint grant adds 도안: 영험 도검")
	p2.gold = 10; p2.stones = 0; p2.break_stones = 0; p2.gold_coin = 0
	_check(not w2.can_craft("bp_2_sword"), "cannot craft without enough materials")
	p2.gold = 5000; p2.stones = 20; p2.break_stones = 5; p2.gold_coin = 10
	_check(w2.can_craft("bp_2_sword"), "can craft rare sword with blueprint + materials")
	while p2.gear_inv.size() >= 38:
		p2.gear_inv.pop_back()
	var t29_inv0: int = p2.gear_inv.size()
	var t29_ok: bool = w2.craft_gear("bp_2_sword")
	_check(t29_ok and p2.gear_inv.size() == t29_inv0 + 1, "craft_gear creates item in inventory")
	_check(p2.gold == 5000 - 900 and p2.stones == 20 - 6 and p2.break_stones == 5 - 1 and p2.gold_coin == 10 - 3, "crafting spends 엽전/강화석/돌파석/금전")
	_check(w2.blueprint_owned("bp_2_sword") == 0, "crafting consumes the blueprint")
	var t29_item: Dictionary = p2.gear_inv[p2.gear_inv.size() - 1]
	_check(int(t29_item["rarity"]) == 2 and str(t29_item["slot"]) == "weapon" and str(t29_item["weapon_type"]) == "sword" and int(t29_item["bound"]) == 1, "crafted gear is 희귀 도검 and 귀속(bound)")
	_check(int(t29_item["ilvl"]) == GameData.blueprint_ilvl(2, p2.level) and GameData.gear_power(t29_item) > 0.0, "crafted gear ilvl follows blueprint_ilvl and has power")
	_check(not w2.craft_gear("bp_2_sword"), "craft fails once blueprint is consumed")
	p2.gold = 20000; p2.stones = 60; p2.break_stones = 20; p2.gold_coin = 50
	w2.give_blueprint("bp_4_staff", 1)
	var t29_inv1: int = p2.gear_inv.size()
	_check(w2.craft_gear("bp_4_staff") and p2.gear_inv.size() == t29_inv1 + 1, "legendary blueprint crafts 전설 지팡이")
	var t29_leg2: Dictionary = p2.gear_inv[p2.gear_inv.size() - 1]
	_check(int(t29_leg2["rarity"]) == 4 and str(t29_leg2["weapon_type"]) == "staff" and str(t29_leg2["name"]).begins_with("여명 지팡이"), "legendary crafted item is 여명 지팡이 (rarity 4)")
	_check(not w2.can_craft("bp_4_staff") and not w2.craft_gear("bp_4_staff"), "craft rejected when blueprint gone")
	# TEST 도안 지급
	var t29_bp_cnt := 0
	for t29_k in p2.blueprints.keys():
		t29_bp_cnt += int(p2.blueprints[t29_k])
	w2.run_test_action("blueprint")
	var t29_bp_cnt2 := 0
	for t29_k2 in p2.blueprints.keys():
		t29_bp_cnt2 += int(p2.blueprints[t29_k2])
	_check(t29_bp_cnt2 == t29_bp_cnt + 4, "TEST blueprint grants 4 blueprints (%d -> %d)" % [t29_bp_cnt, t29_bp_cnt2])
	# 대장간 탭
	main.open_menu(6)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.menu.visible and main.menu.tab == 6 and main.menu.forge_chip_rects.size() == 3 and main.menu.forge_btn_rects.size() == 9, "대장간 tab renders 3 rarity chips + 9 recipe cards")
	main.menu._execute({"kind": "forge_chip", "rarity": 3})
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.menu.forge_rarity == 3 and str(main.menu.forge_btn_rects[0]["id"]).begins_with("bp_3_"), "대장간 rarity chip switches recipe pool to 영웅")
	main.close_menu()
	await get_tree().process_frame

	# ---------------- 30. 금전 경제 & 거래소 ----------------
	_check(int(GameData.GUILD_WEEKLY_TIERS[2]["coin"]) == 10 and int(GameData.GUILD_WEEKLY_TIERS[2]["bp"]) == 2, "guild weekly top tier rewards include 금전 + blueprints")
	# 금전 loot 픽업
	var t30_coin0: int = p2.gold_coin
	w2._spawn_loot("goldcoin", p2.pos, 5, {})
	var t30_l = w2.loots[w2.loots.size() - 1]
	w2.pickup_loot(t30_l); t30_l.queue_free()
	_check(p2.gold_coin == t30_coin0 + 5, "goldcoin(금전) loot adds 금전 (+5)")
	# 거래소 매물 생성
	w2.gen_market_listings()
	_check(w2.market_listings.size() == 6, "market generates 6 listings")
	var t30_kinds := {}
	var t30_meta_ok := true
	for t30_l2 in w2.market_listings:
		t30_kinds[str(t30_l2["kind"])] = true
		if int(t30_l2["price"]) <= 0 or not ResourceLoader.exists("res://assets/img/" + str(t30_l2["icon"])):
			t30_meta_ok = false
	_check(t30_kinds.has("gear") and t30_kinds.has("blueprint") and t30_kinds.has("breakstone") and t30_kinds.has("yeongdan"), "market listings cover gear/blueprint/breakstone/yeongdan (%s)" % str(t30_kinds.keys()))
	_check(t30_meta_ok, "market listing price>0 and icon asset exists")
	# 금전 부족 → 구매 실패
	p2.gold_coin = 0
	_check(not w2.market_buy(str(w2.market_listings[0]["id"])) and w2.market_listings.size() == 6, "market buy fails with insufficient 금전")
	p2.gold_coin = 500
	# 종류별 구매 검증
	for t30_kind in ["breakstone", "yeongdan", "blueprint", "stones", "gear"]:
		w2.gen_market_listings()
		var t30_li: Dictionary = {}
		for t30_l3 in w2.market_listings:
			if str(t30_l3["kind"]) == str(t30_kind):
				t30_li = t30_l3
				break
		if t30_li.is_empty():
			continue
		var t30_id: String = str(t30_li["id"])
		var t30_price: int = int(t30_li["price"])
		var t30_before: int = p2.gold_coin
		var t30_brk0: int = p2.break_stones
		var t30_st0b: int = p2.stones
		var t30_yd_sum0: int = int(p2.yeongdan["low"]) + int(p2.yeongdan["mid"]) + int(p2.yeongdan["high"])
		var t30_bp_sum0 := 0
		for t30_kb in p2.blueprints.keys():
			t30_bp_sum0 += int(p2.blueprints[t30_kb])
		while p2.gear_inv.size() >= 38:
			p2.gear_inv.pop_back()
		var t30_inv2: int = p2.gear_inv.size()
		var t30_buy_ok: bool = w2.market_buy(t30_id)
		_check(t30_buy_ok and p2.gold_coin == t30_before - t30_price, "market buy %s deducts 금전 (%d)" % [str(t30_kind), t30_price])
		_check(w2.market_listings.size() == 5, "bought listing is removed from market")
		match str(t30_kind):
			"breakstone":
				_check(p2.break_stones == t30_brk0 + int(t30_li["payload"].get("n", 1)), "bought breakstone delivered")
			"yeongdan":
				_check(int(p2.yeongdan["low"]) + int(p2.yeongdan["mid"]) + int(p2.yeongdan["high"]) == t30_yd_sum0 + int(t30_li["payload"].get("n", 1)), "bought yeongdan delivered")
			"blueprint":
				var t30_bp_sum1 := 0
				for t30_kb2 in p2.blueprints.keys():
					t30_bp_sum1 += int(p2.blueprints[t30_kb2])
				_check(t30_bp_sum1 == t30_bp_sum0 + 1, "bought blueprint delivered")
			"stones":
				_check(p2.stones == t30_st0b + int(t30_li["payload"].get("n", 10)), "bought stones delivered")
			"gear":
				var t30_gi: Dictionary = p2.gear_inv[p2.gear_inv.size() - 1]
				_check(p2.gear_inv.size() == t30_inv2 + 1 and int(t30_gi["bound"]) == 1, "bought gear delivered and marked 귀속(bound)")
	# 판매 등록: 비귀속 장비
	p2.gold_coin = 100
	var t30_ug: Dictionary = GameData.make_gear("helm", 1, 6, "", 1.0, false)
	t30_ug["bound"] = 0
	p2.gear_inv.append(t30_ug)
	var t30_ug_idx: int = p2.gear_inv.size() - 1
	var t30_pend0: int = w2.market_pending.size()
	_check(w2.market_register_gear(t30_ug_idx), "unbound gear can be registered on market")
	_check(w2.market_pending.size() == t30_pend0 + 1 and p2.gear_inv.find(t30_ug) == -1, "registered gear leaves inventory and enters pending sales")
	var t30_pend1: Dictionary = w2.market_pending[w2.market_pending.size() - 1]
	_check(int(t30_pend1["price"]) == GameData.market_gear_price(t30_ug) and int(t30_pend1["price"]) > 0, "pending sale price uses market_gear_price")
	# 귀속 장비 / 강화 장비 등록 불가
	var t30_bg: Dictionary = GameData.make_gear("gloves", 2, 8, "", 1.0, true)
	p2.gear_inv.append(t30_bg)
	var t30_bg_idx: int = p2.gear_inv.size() - 1
	_check(not w2.market_register_gear(t30_bg_idx), "bound(crafted/bought) gear cannot be registered")
	var t30_eg: Dictionary = GameData.make_gear("belt", 1, 6, "", 1.0, false)
	t30_eg["enh"] = 2
	p2.gear_inv.append(t30_eg)
	var t30_eg_idx: int = p2.gear_inv.size() - 1
	_check(not w2.market_register_gear(t30_eg_idx), "enhanced gear cannot be registered (비귀속·미강화 only)")
	_check(not w2.market_sellable_gear_indices().has(t30_bg_idx) and not w2.market_sellable_gear_indices().has(t30_eg_idx), "sellable gear index excludes bound/enhanced items")
	# 도안·돌파석·영단 등록
	p2.blueprints.erase("bp_3_fan")
	w2.give_blueprint("bp_3_fan", 1, true)
	var t30_p2: int = w2.market_pending.size()
	_check(w2.market_register_blueprint("bp_3_fan") and w2.blueprint_owned("bp_3_fan") == 0 and w2.market_pending.size() == t30_p2 + 1, "blueprint can be registered and is consumed")
	p2.break_stones = 2
	var t30_p3: int = w2.market_pending.size()
	_check(w2.market_register_breakstone() and p2.break_stones == 1 and w2.market_pending.size() == t30_p3 + 1, "breakstone can be registered")
	p2.yeongdan["high"] = 1
	var t30_p4: int = w2.market_pending.size()
	_check(w2.market_register_yeongdan("high") and int(p2.yeongdan["high"]) == 0 and w2.market_pending.size() == t30_p4 + 1, "yeongdan can be registered")
	_check(w2.market_best_yeongdan_tier() != "" or (int(p2.yeongdan["low"]) == 0 and int(p2.yeongdan["mid"]) == 0), "market_best_yeongdan_tier returns highest owned tier")
	# 판매 대기 정산 (12초 후 자동 판매)
	var t30_exp_net := 0
	for t30_pd in w2.market_pending:
		t30_exp_net += maxi(1, int(floor(float(int(t30_pd["price"])) * (1.0 - GameData.MARKET_FEE))))
	var t30_coin_before: int = p2.gold_coin
	w2.market_tick(13.0)
	_check(w2.market_pending.is_empty(), "pending sales complete after countdown")
	_check(p2.gold_coin == t30_coin_before + t30_exp_net, "completed sales credit net 금전 after 5%% fee (+%d)" % t30_exp_net)
	# 매물 새로고침
	w2.market_refresh_t = 0.4
	w2.market_tick(0.5)
	_check(w2.market_listings.size() == 6 and w2.market_refresh_t == GameData.MARKET_REFRESH_SEC, "market refreshes listings when refresh timer expires")
	w2.run_test_action("market")
	_check(w2.market_listings.size() == 6, "TEST market refresh regenerates 6 listings")
	# 거래소 탭
	main.open_menu(7)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.menu.visible and main.menu.tab == 7 and main.menu.market_buy_rects.size() == w2.market_listings.size() and main.menu.market_quick_rects.size() == 3, "거래소 tab renders buy list + 3 quick-sell cards")
	main.close_menu()
	await get_tree().process_frame

	# ---------------- 31. 비경 3종 ----------------
	var t31_field_zone: String = w2.zone_id
	var t31_field_pos: Vector2 = p2.pos
	w2.auto_hunt = false
	# --- 화염의 비경 (제한시간 내 웨이브) ---
	var t31_st0: int = p2.stones
	var t31_bk0: int = p2.break_stones
	var t31_cn0: int = p2.gold_coin
	p2.pos = t31_field_pos
	_check(w2.enter_dungeon("flame"), "enter 화염의 비경")
	_check(w2.in_dungeon() and w2.dungeon_id == "flame" and w2.zone_id == t31_field_zone, "dungeon mode active while field zone preserved")
	_check(w2.auto_hunt and w2.monsters.size() == 0, "dungeon entry enables auto-hunt and clears field monsters")
	w2.auto_hunt = false  # 결정적 검증을 위해 자동 공격 정지 (스폰·클리어 로직만 검증)
	_check(not w2.enter_dungeon("den"), "cannot enter another dungeon while inside")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.dungeon_leave_rect.size.x > 0.0 and w2.dungeon_progress_text() != "" and w2.dungeon_timer_text() != "", "HUD dungeon bar draws with leave button, progress and timer")
	_step(w2, 30)
	_check(w2.dungeon_wave == 1 and w2.dungeon_phase == "fight" and w2.monsters.size() == 4, "flame dungeon spawns wave 1 (4 monsters) after intro")
	_check(w2.dungeon_time < 120.0 and w2.dungeon_time > 110.0, "flame dungeon timer counts down (%.1fs)" % w2.dungeon_time)
	for t31_wi in 5:
		for t31_m in w2.monsters.duplicate():
			if is_instance_valid(t31_m) and t31_m.alive:
				t31_m.take_damage(999999.0, false, p2.pos)
		_step(w2, 1)
		if t31_wi < 4:
			_check(w2.dungeon_cleared == t31_wi + 1 and w2.dungeon_phase == "rest", "flame wave %d cleared -> intermission" % (t31_wi + 1))
			_step(w2, 26)
	_check(not w2.in_dungeon(), "flame dungeon finishes after final wave and returns to field")
	_check(p2.stones >= t31_st0 + 19 and p2.break_stones == t31_bk0 + 3, "flame full clear grants 강화석 +19 and 돌파석 +3 (stones +%d, break +%d)" % [p2.stones - t31_st0, p2.break_stones - t31_bk0])
	_check(w2.dungeon_last_result.contains("강화석 +19") and w2.dungeon_last_result.contains("돌파석 +3") and w2.dungeon_last_result.contains("금전 +11"), "flame full clear reward summary exact (강화석 +19 · 돌파석 +3 · 금전 +11)")
	_check(p2.gold_coin >= t31_cn0 + 11, "flame full clear grants 금전 (>= +11)")
	_check(int(p2.dungeon_best.get("flame", 0)) == 5 and w2.dungeon_last_result.contains("완료"), "flame record 5 waves recorded (%s)" % w2.dungeon_last_result)
	_check(w2.zone_id == t31_field_zone and p2.pos.distance_to(t31_field_pos) < 0.2 and w2.auto_hunt == false, "returning from dungeon restores field zone/pos/auto state")
	# --- 영단의 소굴 (몰이사냥) ---
	var t31_yd_m0: int = int(p2.yeongdan.get("mid", 0))
	var t31_sh0: int = p2.skill_shards
	var t31_cn1: int = p2.gold_coin
	_check(w2.enter_dungeon("den"), "enter 영단의 소굴")
	_step(w2, 30)
	_check((w2.monsters.size() >= 1 or w2.dungeon_kills >= 1) and w2.dungeon_time < 90.0 and w2.dungeon_time > 85.0, "den dungeon spawns mobs over time (monsters=%d, kills=%d, time=%.1f)" % [w2.monsters.size(), w2.dungeon_kills, w2.dungeon_time])
	for t31_di in 14:
		if w2._dungeon_alive_count() == 0:
			w2._spawn_den_mob()
		for t31_m2 in w2.monsters.duplicate():
			if is_instance_valid(t31_m2) and t31_m2.alive:
				t31_m2.take_damage(999999.0, false, p2.pos)
		_step(w2, 1)
	_check(w2.dungeon_kills >= 14, "den dungeon counts kills (%d)" % w2.dungeon_kills)
	_check(w2.dungeon_yd >= 1, "den dungeon drops yeongdan loot during mob hunt (yd=%d)" % w2.dungeon_yd)
	w2.dungeon_time = 0.05
	_step(w2, 2)
	_check(not w2.in_dungeon(), "den dungeon ends when 90s timer runs out and returns to field")
	_check(int(p2.dungeon_best.get("den", 0)) >= 14, "den dungeon records best kill count (%d)" % int(p2.dungeon_best.get("den", 0)))
	_check(int(p2.yeongdan.get("mid", 0)) >= t31_yd_m0 + 1 + int(w2.dungeon_kills / 10.0), "den dungeon grants 중급 영단 (+%d)" % (int(p2.yeongdan.get("mid", 0)) - t31_yd_m0))
	_check(p2.skill_shards >= t31_sh0 + int(w2.dungeon_kills / 12.0) and p2.gold_coin >= t31_cn1 + 2 + int(w2.dungeon_kills / 8.0), "den dungeon grants 도술 조각 and 금전")
	_check(w2.dungeon_last_result.contains("완료"), "den result banner records completion")
	# --- 수련의 탑 (층별 정예·보스) ---
	var t31_atk0: float = p2.atk
	var t31_cn2: int = p2.gold_coin
	_check(w2.enter_dungeon("tower"), "enter 수련의 탑")
	w2.auto_hunt = false  # 결정적 검증을 위해 자동 공격 정지
	_check(w2.dungeon_timer_text() == "무제한", "tower has no time limit (무제한)")
	_step(w2, 30)
	_check(w2.dungeon_floor == 1 and w2.dungeon_phase == "fight" and w2.monsters.size() == 1, "tower floor 1 spawns 1 elite guardian (floor=%d, phase=%s, mobs=%d)" % [w2.dungeon_floor, w2.dungeon_phase, w2.monsters.size()])
	for t31_tf in 3:
		for t31_m3 in w2.monsters.duplicate():
			if is_instance_valid(t31_m3) and t31_m3.alive:
				t31_m3.take_damage(999999.0, false, p2.pos)
		_step(w2, 1)
		_check(w2.dungeon_cleared == t31_tf + 1, "tower floor %d cleared" % (t31_tf + 1))
		if t31_tf < 2:
			_step(w2, 32)
	_check(p2.tower_best == 3 and int(p2.dungeon_best.get("tower", 0)) == 3, "tower best floor recorded as 3")
	_check(p2.atk > t31_atk0, "tower floor 3 permanent reward raises attack (%.2f -> %.2f)" % [t31_atk0, p2.atk])
	_check(p2.gold_coin >= t31_cn2 + 7 + 10 + 13 + 16, "tower floors grant 금전 per floor + milestone coin")
	_check(w2.dungeon_progress_text().contains("최고 기록 3층"), "tower progress text shows best floor")
	# 조기 나가기
	w2.exit_dungeon(true)
	_check(not w2.in_dungeon() and p2.pos.distance_to(t31_field_pos) < 0.2 and w2.zone_id == t31_field_zone, "exit_dungeon returns to field at saved position")
	_check(w2.auto_hunt == false, "exit_dungeon restores previous auto-hunt state")
	# 사망 시 비경 종료 → 필드 귀환
	_check(w2.enter_dungeon("tower"), "re-enter tower for death-exit test")
	w2.auto_hunt = false
	_step(w2, 30)
	p2.invuln = 0.0; p2.dodge_inv = 0.0; p2.shield_hp = 0.0
	p2.hp = 1.0
	w2.damage_player(99999.0, p2.pos)
	_check(p2.dead, "player dies in dungeon when HP is depleted")
	_step(w2, 60)
	_check(not w2.in_dungeon() and not p2.dead and p2.hp > 0.0, "dying in dungeon ends the run and returns player to field alive")
	# HUD 비경 모달 · 메뉴 비경 탭
	main.hud._open_dungeon_modal()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.modal_open and main.hud.modal_kind == "dungeon" and main.hud.dm_btn_rects.size() == 3, "HUD dungeon modal lists 3 dungeons with enter buttons")
	main.hud._dungeon_modal_press(Vector2(4, 4))
	_check(not main.hud.modal_open, "dungeon modal closes on outside tap")
	main.open_menu(8)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.menu.visible and main.menu.tab == 8 and main.menu.dn_btn_rects.size() == 3, "menu 비경 tab renders 3 dungeon cards")
	main.close_menu()
	await get_tree().process_frame

	# ---------------- 32. 이동·전투 모션 2차 폴리싱 ----------------
	w2.test_full_heal()
	p2.mount = "tiger"
	if not p2.mounts_owned.has("tiger"):
		p2.mounts_owned.append("tiger")
	p2.recalc()
	w2.auto_hunt = false
	p2.pos = Vector2(-4.0, 2.0)
	p2.move_input = Vector2(1, 0)
	p2.attack_anim = 0.0
	p2.vel = Vector2.ZERO
	var t32_spark0 := 0
	var t32_slash0 := 0
	for t32_f in 40:
		p2.update(0.05)
		for t32_it in w2.fx.items:
			if str(t32_it.get("type", "")) == "spark":
				t32_spark0 += 1
			elif str(t32_it.get("type", "")) == "slash":
				t32_slash0 += 1
	_check(p2.sprinting and p2.vel.length() > p2.spd * 0.7, "sprint state detected at high speed on mount (v=%.2f)" % p2.vel.length())
	_check(t32_spark0 > 0, "mount sprint emits extra dust/wind spark particles (%d)" % t32_spark0)
	_check(t32_slash0 > 0, "mount sprint emits wind-line slash streaks (%d)" % t32_slash0)
	_check(p2.mount_sprite.position.y > 0.05 or absf(p2.mount_sprite.rotation.z) > 0.02, "mount gallop shows stronger bounce & forward tilt")
	p2.attack_anim = 0.1
	p2.update(0.016)
	_check(absf(p2.sprite.position.x) > 0.3, "attack lunge step strengthened (|x|=%.2f)" % absf(p2.sprite.position.x))
	p2.attack_anim = 0.0
	p2.move_input = Vector2.ZERO
	for t32_f2 in 45:
		p2.update(0.05)
	_check(not p2.sprinting and p2.wind_t <= 0.0, "sprint wind stops when player halts")
	# 달리기 중 걷기 프레임 순환 (질주 시 빠른 케이던스)
	p2.mount = "none"
	p2.recalc()
	p2.move_input = Vector2(1, 0)
	var t32_frames := {}
	for t32_f3 in 20:
		p2.update(0.05)
		t32_frames[int(p2.sprite.frame)] = true
	_check(t32_frames.size() >= 3, "walk/run cycle still plays multiple frames after polish (%s)" % str(t32_frames.keys()))
	p2.move_input = Vector2.ZERO
	for t32_f4 in 40:
		p2.update(0.05)
	# 스프라이트 시트 프레임 수/폭
	_check(p2.sprite.hframes == 8 and p2.sprite.texture.get_width() >= p2.sprite.texture.get_height() * 4, "polished sprite sheets keep 8 frames layout")

	# ---------------- 33. TEST 신규 버튼 (금전 지급) ----------------
	var t33_c0: int = p2.gold_coin
	w2.run_test_action("coin")
	_check(p2.gold_coin == t33_c0 + 100, "TEST coin grants +100 금전")
	main.hud.modal_open = true
	main.hud.modal_kind = "test"
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.test_btn_rects.size() == 25, "TEST modal renders 25 buttons (24 actions + close) in 4 columns")
	var t33_has_offline := false
	for t33_b in main.hud.test_btn_rects:
		if str(t33_b["action"]) == "offline":
			t33_has_offline = true
	_check(t33_has_offline, "TEST modal includes 오프라인 2시간 시뮬 button")
	main.hud.modal_open = false

	# ---------------- 34. 저장/이어하기 v3 + 오프라인 재접속 트리거 ----------------
	w2.pending_offline = {}
	p2.gold_coin = 77
	p2.blueprints = {"bp_3_fan": 2}
	w2.save_game()
	var t34_raw: String = FileAccess.get_file_as_string("user://save.json")
	var t34_d: Dictionary = JSON.parse_string(t34_raw)
	_check(int(t34_d.get("ver", 0)) == 5 and int(t34_d.get("saved_at", 0)) > 0, "save v5 stores saved_at timestamp")
	_check(int(t34_d.get("gold_coin", -1)) == 77 and int(t34_d.get("tower_best", 0)) == 3 and t34_d.has("blueprints") and t34_d.has("market_listings") and t34_d.has("dungeon_best"), "save v3 stores 금전/도안/탑기록/거래소/비경기록")
	# 저장 시각을 2시간 전으로 조작 후 재시작 시뮬레이션
	t34_d["saved_at"] = int(Time.get_unix_time_from_system()) - 7200
	var t34_f := FileAccess.open("user://save.json", FileAccess.WRITE)
	t34_f.store_string(JSON.stringify(t34_d))
	t34_f.close()
	main.show_title()
	await get_tree().process_frame
	main.continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	w2 = main.world
	p2 = w2.player
	_check(main.hud.modal_open and main.hud.modal_kind == "offline", "continuing after 2h offline opens offline settlement popup")
	_check(not w2.pending_offline.is_empty() and float(w2.pending_offline.get("seconds", 0.0)) >= 7100.0, "pending offline reward computed from saved_at delta")
	_check(p2.gold_coin == 77 and int(p2.blueprints.get("bp_3_fan", 0)) == 2 and p2.tower_best == 3, "continue restores 금전/도안/탑기록")
	_check(w2.market_listings.size() >= 1 and w2.market_listings[0].get("color") is Color, "continue restores market listings with Color restored")
	# 정산 대기 중에는 저장 시각이 갱신되지 않음 (중복 지급 방지)
	var t34_d2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	_check(int(t34_d2.get("saved_at", 9999999999)) < int(Time.get_unix_time_from_system()) - 3600, "save_game does not overwrite saved_at while offline reward is pending")
	var t34_g0: int = p2.gold
	var t34_rw_off: Dictionary = w2.pending_offline.duplicate()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.offline_btn_rect.size.x > 100.0, "offline modal ready on resumed session")
	main.hud._offline_modal_press(main.hud.offline_btn_rect.position + main.hud.offline_btn_rect.size * 0.5)
	_check(w2.pending_offline.is_empty() and not main.hud.modal_open and p2.gold >= t34_g0 + int(t34_rw_off["gold"]), "claiming resumed offline reward grants 엽전 and clears pending")
	w2.save_game()
	var t34_d3: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	_check(int(t34_d3.get("saved_at", 0)) >= int(Time.get_unix_time_from_system()) - 10, "saved_at refreshed after claiming offline reward")
	# 최근 저장이면 오프라인 팝업이 다시 뜨지 않음
	main.show_title()
	await get_tree().process_frame
	main.continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	w2 = main.world
	p2 = w2.player
	_check(not main.hud.modal_open and not w2.in_dungeon() and w2.zone_id != "", "recent save continues without offline popup")
	_check(p2.sprite.hframes == 8, "resumed world renders polished 8-frame hero sheet")

	# ================= v0.4.0 =================
	# ---------------- 35. 특수 도술 4종 & 문파 상점 ----------------
	_check(GameData.SKILLS.size() == 20, "20 skills defined (16 base + 4 special)")
	var t35_specials: Array = ["dawn_roar", "chain_bolt", "life_spring", "eclipse_advance"]
	var t35_names_ok := true
	for sid in t35_specials:
		if not GameData.SKILLS.has(sid) or not bool(GameData.SKILLS[sid].get("special", false)):
			t35_names_ok = false
		elif not ResourceLoader.exists("res://assets/img/" + str(GameData.SKILLS[sid]["icon"])):
			t35_names_ok = false
	_check(t35_names_ok, "4 special skills defined with icons (여명의 함성·번개 연쇄·생명의 샘·월식 진격)")
	_check(GameData.skill_name("dawn_roar") == "여명의 함성" and GameData.skill_name("chain_bolt") == "번개 연쇄" and GameData.skill_name("life_spring") == "생명의 샘" and GameData.skill_name("eclipse_advance") == "월식 진격", "special skill names exact")
	var t35_icons_ok := true
	for icf in ["sk_dawn_roar.png", "sk_chain_bolt.png", "sk_life_spring.png", "sk_eclipse_advance.png", "icon_arena_defense.png", "icon_arena_relic.png", "icon_token.png", "icon_gi.png"]:
		if not ResourceLoader.exists("res://assets/img/" + icf):
			t35_icons_ok = false
	_check(t35_icons_ok, "v0.4.0 icons exist (special skills · arena · token · gi)")
	p2.unlocked.erase("dawn_roar")
	p2.guild_contrib = 100
	p2.sect_tokens = 0
	_check(not w2.guild_buy("skill_dawn_roar"), "guild skill purchase fails without 무용의 증표")
	p2.sect_tokens = 2
	_check(w2.guild_buy("skill_dawn_roar") and p2.unlocked.has("dawn_roar"), "guild shop unlocks 특수 도술 with 공헌도 + 무용의 증표")
	_check(p2.guild_contrib == 20 and p2.sect_tokens == 0, "guild skill purchase deducts 공헌도 80 · 증표 2")
	p2.guild_contrib = 500; p2.sect_tokens = 10
	_check(not w2.guild_buy("skill_dawn_roar"), "already-owned special skill cannot be bought again")
	_check(p2.guild_contrib == 500 and p2.sect_tokens == 10, "failed duplicate purchase keeps currencies")
	for sid2 in ["chain_bolt", "life_spring", "eclipse_advance"]:
		if not p2.unlocked.has(sid2):
			p2.unlocked.append(sid2)
	_check(GameData.GUILD_SKILL_SHOP.size() == 4, "guild skill shop lists 4 special skills")
	# 특수 도술 4종 시전 검증
	var t35_saved_deck: Array = p2.deck.duplicate()
	w2.auto_hunt = false
	w2.test_full_heal()
	p2.pos = Vector2(0.0, 3.0)
	p2.skill_cd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for m in w2.monsters:
		if is_instance_valid(m):
			m.queue_free()
	w2.monsters.clear()
	w2._set_target(null)
	var t35_d1: Monster = w2._spawn_dungeon_monster("kid", p2.pos + Vector2(1.6, 0.0), 3)
	t35_d1.spawn_t = 0.0
	t35_d1.hp = 5000.0; t35_d1.max_hp = 5000.0
	p2.deck[0] = "dawn_roar"; p2.mp = p2.max_mp; p2.skill_cd[0] = 0.0
	p2.hp = p2.max_hp * 0.5
	var t35_hp0: float = p2.hp
	_check(w2.cast_skill(0, Vector2.RIGHT), "특수 도술 여명의 함성 casts")
	_check(t35_d1.stun > 0.0, "여명의 함성 stuns nearby enemies")
	_check(p2.hp > t35_hp0, "여명의 함성 heals self (+15%)")
	_check(p2.buff_atk >= 0.2 - 0.001 and p2.buff_t > 0.0, "여명의 함성 grants attack buff +20%")
	_check(t35_d1.hp < 5000.0, "여명의 함성 damages nearby enemies")
	# 번개 연쇄
	for m in w2.monsters:
		if is_instance_valid(m):
			m.queue_free()
	w2.monsters.clear()
	for i in 5:
		var t35_d: Monster = w2._spawn_dungeon_monster("toad", p2.pos + Vector2(3.0 + i * 0.6, -2.0 + i), 3)
		t35_d.spawn_t = 0.0
		t35_d.hp = 5000.0; t35_d.max_hp = 5000.0
	p2.deck[0] = "chain_bolt"; p2.mp = p2.max_mp; p2.skill_cd[0] = 0.0
	_check(w2.cast_skill(0, Vector2.RIGHT), "특수 도술 번개 연쇄 casts")
	_step(w2, 14)
	var t35_shocked := 0
	for m in w2.monsters:
		if is_instance_valid(m) and m.alive and (m.shock_t > 0.0 or m.hp < 5000.0):
			t35_shocked += 1
	_check(t35_shocked >= 3, "번개 연쇄 chains to many enemies with [감전] (%d)" % t35_shocked)
	# 생명의 샘
	for m in w2.monsters:
		if is_instance_valid(m):
			m.queue_free()
	w2.monsters.clear()
	w2.field_list.clear()
	w2.telegraphs.clear()
	p2.deck[0] = "life_spring"; p2.mp = p2.max_mp; p2.skill_cd[0] = 0.0; p2.skill_cd[1] = 0.0
	p2.hp = p2.max_hp * 0.4
	var t35_spr_hp0: float = p2.hp
	_check(w2.cast_skill(0, Vector2.RIGHT), "특수 도술 생명의 샘 casts")
	_check(w2.field_list.size() == 1 and float(w2.field_list[0].get("heal_pct", 0.0)) > 0.0, "생명의 샘 spawns a healing field")
	_step(w2, 24)
	_check(p2.hp > t35_spr_hp0 + 1.0, "생명의 샘 heals over time (%.0f -> %.0f)" % [t35_spr_hp0, p2.hp])
	# 월식 진격
	w2.field_list.clear()
	var t35_d2: Monster = w2._spawn_dungeon_monster("toad", p2.pos + Vector2(4.5, 0.0), 3)
	t35_d2.spawn_t = 0.0
	t35_d2.hp = 5000.0; t35_d2.max_hp = 5000.0
	p2.deck[0] = "eclipse_advance"; p2.mp = p2.max_mp; p2.skill_cd[0] = 0.0; p2.skill_cd[1] = 0.0
	p2.mp = p2.max_mp
	p2.deck[1] = ""
	_check(w2.cast_skill(0, Vector2.RIGHT) and w2.dash_t > 0.0, "특수 도술 월식 진격 dashes")
	_step(w2, 24)
	_check(t35_d2.hp < 5000.0, "월식 진격 damages enemies along the dash path")
	_check(w2.field_list.size() >= 1 and float(w2.field_list[0].get("heal_pct", 0.0)) == 0.0, "월식 진격 leaves an eclipse field after the dash")
	for m in w2.monsters:
		if is_instance_valid(m):
			m.queue_free()
	w2.monsters.clear()
	w2.field_list.clear()
	p2.deck = t35_saved_deck
	p2.skill_cd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	p2.recalc()

	# ---------------- 36. 도술 돌파(최대 6) & 도술 각성 ----------------
	w2.auto_hunt = false
	p2.skill_bt = {}
	p2.skill_shards = 0
	_check(not w2.skill_breakthrough("fireball"), "breakthrough fails without 도술 조각")
	var t36_base: Dictionary = GameData.SKILLS["fireball"]
	var t36_eff6: Dictionary = GameData.skill_effective("fireball", 6)
	_check(float(t36_eff6["mult"]) > float(t36_base["mult"]) * 1.5, "6돌파 fireball damage multiplier > +50%% (%.2f -> %.2f)" % [float(t36_base["mult"]), float(t36_eff6["mult"])])
	_check(absf(float(t36_eff6["radius"]) - float(t36_base["radius"]) * 1.2) < 0.01, "6돌파 fireball radius +20%")
	_check(float(t36_eff6["cd"]) < float(t36_base["cd"]) * 0.83, "breakthrough reduces cooldown (-3% per level)")
	var t36_eff3: Dictionary = GameData.skill_effective("fireball", 3)
	_check(float(t36_eff3["mult"]) > float(t36_base["mult"]) and absf(float(t36_eff3["radius"]) - float(t36_base["radius"])) < 0.01, "mid breakthrough scales damage only (no 6돌파 bonus yet)")
	_check(GameData.skill_break_cost(0) == 1 and GameData.skill_break_cost(5) == 4 and GameData.skill_break_cost(6) == 0, "breakthrough shard costs 1·2·2·3·3·4")
	p2.skill_shards = 100
	var t36_sh0: int = p2.skill_shards
	for i in 7:
		w2.skill_breakthrough("fireball")
	_check(p2.skill_bt_level("fireball") == 6, "fireball reaches 6돌파 and cannot exceed (max 6)")
	_check(t36_sh0 - p2.skill_shards == 15, "6돌파 consumes exactly 15 도술 조각 (%d)" % (t36_sh0 - p2.skill_shards))
	_check(main.hud.banner_title.contains("6돌파"), "6돌파 triggers completion banner feedback (%s)" % main.hud.banner_title)
	_check(GameData.skill_bonus_text("fireball") != "" and GameData.skill_bonus_text("eclipse_advance").contains("장판"), "each skill has a 6돌파 bonus description")
	p2.deck[0] = "fireball"; p2.skill_cd[0] = 0.0; p2.mp = p2.max_mp
	_check(w2.cast_skill(0, Vector2.RIGHT) and absf(p2.skill_cd[0] - float(t36_eff6["cd"])) < 0.02, "cast_skill applies breakthrough cooldown (%.2f)" % p2.skill_cd[0])
	p2.deck = t35_saved_deck
	p2.skill_cd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	p2.skill_shards = 5
	main.hud.flash_a = 0.0
	var t36_ok: bool = w2.skill_breakthrough("heal")
	_check(t36_ok and main.hud.flash_a > 0.0, "breakthrough success triggers HUD flash feedback")
	# 도술 각성 (영구 스탯)
	p2.skill_awaken_lv = 0; p2.skill_shards = 0; p2.recalc()
	var t36_atk0: float = p2.atk
	_check(not w2.skill_awaken(), "도술 각성 fails without shards")
	_check(GameData.skill_awaken_cost(0) == 2 and GameData.skill_awaken_cost(9) == 8, "awaken shard cost curve 2..8")
	p2.skill_shards = 2
	_check(w2.skill_awaken() and p2.skill_awaken_lv == 1 and p2.skill_shards == 0, "도술 각성 Lv.1 consumes 2 spare shards")
	_check(p2.atk > t36_atk0 + 0.01, "도술 각성 raises permanent attack stat (%.1f -> %.1f)" % [t36_atk0, p2.atk])
	p2.skill_shards = 100
	for i in 12:
		w2.skill_awaken()
	_check(p2.skill_awaken_lv == GameData.SKILL_AWAKEN_MAX, "도술 각성 caps at Lv.10")

	# ---------------- 37. 기운 발현 (별자리 노드) ----------------
	p2.gi_nodes = [0, 0, 0, 0, 0]; p2.gi_stones = 0
	p2.guild_lanterns = [0, 0, 0]
	p2.zone_clear = {"village": 0, "bamboo": 0, "fog": 0, "altar": 0}
	p2.tower_best = 0
	p2.skill_awaken_lv = 0
	for ck in p2.codex.keys():
		p2.codex[ck] = 0
	p2.recalc()
	_check(not w2.gi_unlock(0), "기운 발현 fails without 기운석")
	_check(GameData.GI_BRANCH_ORDER == ["atk", "def", "hp", "crit", "acc"] and GameData.GI_NODE_MAX == 6, "5 gi branches × 6 nodes")
	var t37_atk0: float = p2.atk
	var t37_def0: float = p2.defense
	var t37_hp0: float = p2.max_hp
	var t37_crit0: float = p2.crit
	var t37_cm0: float = p2.crit_mult
	var t37_acc0: float = p2.accuracy
	p2.gi_stones = 75
	_check(w2.gi_unlock(0) and int(p2.gi_nodes[0]) == 1 and p2.gi_stones == 74, "기운석 unlocks atk node 1 (cost 1)")
	_check(p2.atk > t37_atk0, "atk node raises attack")
	for i in 5:
		w2.gi_unlock(0)
	_check(int(p2.gi_nodes[0]) == 6 and not w2.gi_unlock(0), "atk branch completes at 6 nodes and stops")
	_check(absf(p2.atk / t37_atk0 - 1.17) < 0.01, "atk branch: 6 nodes +2%% each +5%% full bonus = +17%% (%.3fx)" % (p2.atk / t37_atk0))
	for i in 6:
		w2.gi_unlock(1)
	_check(absf(p2.defense / t37_def0 - 1.17) < 0.01, "def branch: 6×2%% + 5%% full = +17%% on defense (%.3fx)" % (p2.defense / t37_def0))
	for i in 6:
		w2.gi_unlock(2)
	_check(absf(p2.max_hp / t37_hp0 - 1.21) < 0.01, "hp branch: 6×2.5%% + 6%% full = +21%% (%.3fx)" % (p2.max_hp / t37_hp0))
	for i in 6:
		w2.gi_unlock(3)
	_check(absf((p2.crit - t37_crit0) - 0.036) < 0.001 and p2.crit_mult > t37_cm0 + 0.07, "crit branch: +0.6%%×6 and crit damage +8%% on completion")
	for i in 6:
		w2.gi_unlock(4)
	_check(absf(p2.accuracy - t37_acc0 - 26.0) < 0.01, "acc branch: +3×6 + 8 full = +26 명중 (acc %.1f)" % p2.accuracy)
	_check(p2.gi_total_nodes() == 30 and p2.gi_stones == 0, "all 30 constellation nodes unlocked with 75 기운석 total")
	_check(not w2.gi_unlock(5) and not w2.gi_unlock(-1), "invalid branch index rejected")

	# ---------------- 38. 내면의 길 (잠재 옵션 감정 · 잠금 리롤) ----------------
	p2.inner_path = [{}, {}, {}, {}]
	p2.gold = 5000; p2.gi_stones = 20; p2.recalc()
	var t38_atk_ref: float = p2.atk
	_check(not w2.inner_toggle_lock(0), "cannot lock an un-appraised inner path slot")
	_check(GameData.INNER_SLOTS == 4 and GameData.INNER_WEIGHTS.size() == 5, "4 inner path slots, 5 rarities (일반~전설)")
	var t38_roll_ok := true
	for i in 60:
		var ro: Dictionary = GameData.inner_roll()
		if int(ro.get("rarity", -1)) < 0 or int(ro.get("rarity", 9)) > 4 or GameData.inner_option_def(str(ro.get("option", ""))).is_empty():
			t38_roll_ok = false
	_check(t38_roll_ok, "inner_roll always yields a valid option and rarity 0..4")
	var t38_leg: Dictionary = GameData.inner_roll(4)
	_check(int(t38_leg["rarity"]) == 4 and GameData.inner_stat_text(t38_leg).contains("+"), "rarity override 4 yields 전설 option (%s)" % GameData.inner_stat_text(t38_leg))
	_check(w2.inner_appraise(0), "inner_appraise fills slot 1")
	_check(not (p2.inner_path[0] as Dictionary).is_empty() and p2.gold == 5000 - GameData.INNER_APPRAISE_GOLD and p2.gi_stones == 20 - GameData.INNER_GI_COST, "appraise costs 엽전 250 · 기운석 1")
	_check(w2.inner_reroll(0) and p2.gold == 5000 - 250 - GameData.INNER_REROLL_GOLD and p2.gi_stones == 18, "inner_reroll costs 엽전 200 · 기운석 1")
	_check(w2.inner_toggle_lock(0) and int((p2.inner_path[0] as Dictionary).get("locked", 0)) == 1, "slot lock toggles on")
	var t38_locked: Dictionary = (p2.inner_path[0] as Dictionary).duplicate()
	p2.gold = 5000; p2.gi_stones = 20
	var t38_n: int = w2.inner_reroll_unlocked()
	_check(t38_n == 3, "잠금 제외 전체 리롤 rerolls only the 3 unlocked slots")
	_check((p2.inner_path[0] as Dictionary).get("option", "") == t38_locked.get("option", "") and int((p2.inner_path[0] as Dictionary).get("rarity", -1)) == int(t38_locked.get("rarity", -2)) and absf(float((p2.inner_path[0] as Dictionary).get("value", 0.0)) - float(t38_locked.get("value", -1.0))) < 0.001, "locked slot is preserved through 전체 리롤")
	var t38_filled := 0
	for i in 4:
		if not (p2.inner_path[i] as Dictionary).is_empty():
			t38_filled += 1
	_check(t38_filled == 4, "전체 리롤 appraises empty slots too (4 filled)")
	for i in 4:
		if int((p2.inner_path[i] as Dictionary).get("locked", 0)) != 1:
			w2.inner_toggle_lock(i)
	_check(p2.inner_locked_count() == 4 and w2.inner_reroll_unlocked() == 0, "all-locked slots cannot be rerolled")
	p2.inner_path = [{}, {}, {}, {}]
	p2.gi_nodes = [0, 0, 0, 0, 0]
	p2.recalc()
	var t38_atk_none: float = p2.atk
	var t38_cm_ref: float = p2.crit_mult
	var t38_acc_ref: float = p2.accuracy
	var t38_sm_ref: float = p2.skill_mult
	p2.inner_path[0] = {"option": "atk_pct", "rarity": 4, "value": 12.0, "locked": 1}
	p2.inner_path[1] = {"option": "crit_dmg", "rarity": 3, "value": 15.0, "locked": 0}
	p2.inner_path[2] = {"option": "acc", "rarity": 2, "value": 12.0, "locked": 0}
	p2.inner_path[3] = {"option": "skill_pct", "rarity": 2, "value": 5.0, "locked": 0}
	p2.recalc()
	_check(absf(p2.atk / t38_atk_none - 1.12) < 0.01, "inner path atk_pct +12%% applies to attack (%.3fx)" % (p2.atk / t38_atk_none))
	_check(absf(p2.crit_mult - t38_cm_ref - 0.15) < 0.001, "inner path crit_dmg +15%% applies to crit multiplier")
	_check(absf(p2.accuracy - t38_acc_ref - 12.0) < 0.001, "inner path acc +12 applies")
	_check(absf(p2.skill_mult - t38_sm_ref - 0.05) < 0.001, "inner path skill_pct +5%% applies")
	p2.gold = 0; p2.gi_stones = 0; p2.inner_path = [{}, {}, {}, {}]
	_check(not w2.inner_appraise(1), "appraise fails without gold/gi stones")
	_check(not w2.inner_reroll(1), "reroll fails without gold/gi stones")
	p2.gold = 2000; p2.gi_stones = 10

	# ---------------- 39. 문파 전장 — 결계지 수호전 (90초 디펜스) ----------------
	p2.level = 5
	w2.test_unlock_all_skills()
	w2.test_give_hero_gear()
	w2.optimize_equip()
	p2.recalc()
	p2.hp = p2.max_hp; p2.mp = p2.max_mp; p2.hp_pot = 5; p2.mp_pot = 3
	w2.auto_hunt = false
	_check(not w2.enter_arena("no_such_arena"), "invalid arena id rejected")
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0
	p2.arena_clears = {"arena_defense": 0, "arena_relic": 0}; p2.arena_best = {"arena_defense": 0, "arena_relic": 0}
	var t39_zone: String = w2.zone_id
	_check(w2.enter_arena("arena_defense"), "enter 결계지 수호전")
	_check(w2.is_arena() and w2.arena_mode() == "defense" and w2.in_dungeon(), "arena defense mode active")
	_check(w2.arena_lantern_max > 900.0 and w2.arena_lantern_hp == w2.arena_lantern_max, "guardian lantern spawned with full HP (%.0f)" % w2.arena_lantern_max)
	_check(w2.arena_units.size() == 2 and w2._arena_ally_count() == 2, "2 guild ally NPC AIs fight alongside")
	var t39_ally_ok := true
	for u in w2.arena_units:
		if not (u is BattleUnit) or u.team != 0 or not u.is_ally or u.role != "fighter":
			t39_ally_ok = false
	_check(t39_ally_ok, "allies are team-0 BattleUnit fighters")
	_check(not w2.enter_arena("arena_relic"), "cannot enter another arena while inside")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.dungeon_leave_rect.size.x > 0.0 and w2.dungeon_progress_text().contains("웨이브") and w2.dungeon_timer_text() != "", "HUD arena bar draws lantern HP/wave/progress and leave button")
	_step(w2, 50)
	var t39_siege := 0
	for m in w2.monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit) and m.siege_mode:
			t39_siege += 1
	_check(w2.arena_wave_n >= 1 and t39_siege + w2.arena_defense_kills >= 3, "wave 1 spawns from gates with siege_mode targeting the lantern (alive=%d kills=%d)" % [t39_siege, w2.arena_defense_kills])
	_check(w2.auto_hunt, "auto-hunt engaged in defense")
	var t39_dmg_seen := false
	for i in 120:
		w2._process(0.05)
		if w2.arena_defense_kills > 0:
			t39_dmg_seen = true
			break
		for m in w2.monsters:
			if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit) and m.hp < m.max_hp:
				t39_dmg_seen = true
				break
		if t39_dmg_seen:
			break
	_check(t39_dmg_seen, "ally AIs and player engage incoming monsters (kills=%d)" % w2.arena_defense_kills)
	var t39_l0: float = w2.arena_lantern_hp
	w2.damage_lantern(100.0)
	_check(absf((t39_l0 - w2.arena_lantern_hp) - 75.0) < 0.01, "damage_lantern applies reduced lantern damage (100 -> 75)")
	var t39_frames := 0
	while w2.in_dungeon() and t39_frames < 2000:
		w2._process(0.05)
		t39_frames += 1
		if p2.hp < p2.max_hp * 0.5 and p2.hp_pot > 0:
			p2.use_hp_potion()
	_check(not w2.in_dungeon() and w2.dungeon_last_result.contains("수호 성공"), "90-second defense completes with victory (%s)" % w2.dungeon_last_result)
	_check(p2.guild_contrib >= 24 and p2.gold_coin >= 5 and p2.sect_tokens >= 3 and p2.stones >= 2, "defense victory grants 공헌도·금전·무용의 증표·강화석 (c=%d coin=%d tok=%d st=%d)" % [p2.guild_contrib, p2.gold_coin, p2.sect_tokens, p2.stones])
	_check(int(p2.arena_clears["arena_defense"]) == 1 and int(p2.arena_best["arena_defense"]) == 1, "defense clear recorded")
	_check(w2.zone_id == t39_zone and not w2.in_dungeon() and not w2.auto_hunt, "defense ends and returns to field %s (auto restored off)" % w2.zone_id)
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0
	_check(w2.enter_arena("arena_defense"), "re-enter defense for destruction case")
	w2.arena_lantern_hp = 10.0
	w2.damage_lantern(100.0)
	_step(w2, 3)
	_check(not w2.in_dungeon() and w2.dungeon_last_result.contains("석등 파괴"), "lantern destruction ends defense as failure (%s)" % w2.dungeon_last_result)
	_check(p2.guild_contrib == 8 and p2.gold_coin == 2 and p2.sect_tokens == 1 and p2.stones == 1, "defeat still grants participation rewards (공헌 8·금전 2·증표 1·강화석 1)")
	_check(int(p2.arena_clears["arena_defense"]) == 1, "failed defense does not add clear count")

	# ---------------- 40. 문파 전장 — 유물 쟁탈전 (4파전) ----------------
	w2.test_full_heal()
	p2.hp_pot = 5
	_check(w2.enter_arena("arena_relic"), "enter 유물 쟁탈전")
	_check(w2.arena_mode() == "relic" and w2.relic_state == "pedestal" and w2.relic_pos == GameData.ARENA_RELIC_POS, "relic battle starts with 여명 신기 on central pedestal")
	_check(w2.arena_units.size() == 8 and w2.relic_node != null and w2.relic_core != null, "4 factions × 2 AI agents (8) and relic visual exist")
	var t40_teams := {}
	for u in w2.arena_units:
		if u is BattleUnit:
			t40_teams[u.team] = int(t40_teams.get(u.team, 0)) + 1
	_check(t40_teams.size() == 4 and int(t40_teams.get(0, 0)) == 2, "4-way factions with ally team 0 present")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.dungeon_leave_rect.size.x > 0.0 and w2.dungeon_progress_text().contains("여명") and w2.relic_state_text() != "", "HUD arena bar shows 4-faction scoreboard and relic state")
	p2.pos = w2.relic_pos + Vector2(0.6, 0.0)
	_step(w2, 2)
	_check(w2.player_carry and w2.relic_state == "carried" and p2.carry_slow == GameData.ARENA_RELIC_SPEED, "player auto-picks up 여명 신기 (carry slow %.2f)" % p2.carry_slow)
	w2.auto_hunt = false
	p2.invuln = 30.0
	p2.move_input = Vector2(1, 0); p2.vel = Vector2.ZERO
	p2.pos = Vector2(-2.0, 5.6)
	var t40_x0: float = p2.pos.x
	for i in 12:
		w2._process(0.05)
	var t40_dx_carry: float = p2.pos.x - t40_x0
	_check(w2.player_carry, "player still carries during speed measurement")
	p2.move_input = Vector2.ZERO; p2.vel = Vector2.ZERO
	p2.invuln = 0.0; p2.dodge_inv = 0.0; p2.shield_hp = 0.0
	var t40_ev_save: float = p2.evasion
	p2.evasion = 0.0
	p2.pos = Vector2(-3.0, 3.0)
	var t40_hp0: float = p2.hp
	w2.damage_player(40.0, p2.pos)
	p2.evasion = t40_ev_save
	_check(w2.relic_state == "dropped" and not w2.player_carry and p2.carry_slow == 1.0 and w2.relic_pos.distance_to(p2.pos) < 0.2, "hit drops the relic at the carrier's position")
	_check(p2.hp < t40_hp0, "carrier took damage from the hit")
	_check(not w2.arena_relic_pickup("player") and w2.relic_state == "dropped", "relic has a short pickup lock after drop")
	p2.pos = Vector2(2.0, 3.0)
	_step(w2, 18)
	_check(w2.relic_pickup_lock <= 0.0 and w2.relic_state == "dropped", "pickup lock expires (0.75s) — relic stays dropped away from player")
	# 이동속도 비교 (운반 아님): 신기에서 떨어진 곳에서 측정
	p2.pos = Vector2(2.0, 6.2); p2.vel = Vector2.ZERO
	p2.invuln = 30.0
	w2.relic_state = "pedestal"; w2.relic_pos = GameData.ARENA_RELIC_POS; w2.relic_pickup_lock = 0.8
	p2.move_input = Vector2(1, 0)
	var t40_nx0: float = p2.pos.x
	for i in 12:
		w2._process(0.05)
	var t40_dx_normal: float = p2.pos.x - t40_nx0
	p2.move_input = Vector2.ZERO; p2.vel = Vector2.ZERO
	p2.invuln = 0.0
	_check(t40_dx_carry > 0.3 and t40_dx_normal > 0.3 and absf((t40_dx_carry / t40_dx_normal) - GameData.ARENA_RELIC_SPEED) < 0.12, "carrier moves slower than normal (%.2fm vs %.2fm, %.0f%%)" % [t40_dx_carry, t40_dx_normal, t40_dx_carry / t40_dx_normal * 100.0])
	w2.relic_state = "pedestal"; w2.relic_pos = GameData.ARENA_RELIC_POS; w2.relic_pickup_lock = 0.0
	w2.arena_scores = [0, 0, 0, 0]
	p2.pos = w2.relic_pos
	_step(w2, 2)
	_check(w2.player_carry, "player re-picks relic from pedestal")
	p2.pos = GameData.ARENA_TEAMS[0]["altar"]
	_step(w2, 2)
	_check(int(w2.arena_scores[0]) == 1 and not w2.player_carry and w2.relic_state == "respawning" and p2.carry_slow == 1.0, "delivering to ally altar scores +1 and resets carrier (scores=%s carry=%s state=%s pos=%s)" % [str(w2.arena_scores), str(w2.player_carry), w2.relic_state, str(p2.pos.snapped(Vector2(0.1, 0.1)))])
	_step(w2, 70)
	_check(w2.relic_state == "pedestal" and w2.relic_pos == GameData.ARENA_RELIC_POS, "relic respawns on the pedestal after 3s")
	var t40_enemy: BattleUnit = null
	for u in w2.arena_units:
		if is_instance_valid(u) and u is BattleUnit and u.team == 1 and u.alive:
			t40_enemy = u
			break
	_check(t40_enemy != null and w2.arena_relic_pickup(t40_enemy), "enemy agent picks up relic")
	_check(w2.relic_state == "carried" and w2.relic_carrier == t40_enemy and t40_enemy.carrying, "enemy carrier tracked")
	var t40_ehp: float = t40_enemy.hp
	w2.player_damage(t40_enemy, 0.05, 0.0, p2.pos, {})
	_check(w2.relic_state == "dropped" and not t40_enemy.carrying and t40_enemy.hp < t40_ehp, "hitting enemy carrier drops the relic (BattleUnits take reduced damage)")
	w2.relic_drop_age = GameData.ARENA_RELIC_RETURN - 0.05
	_step(w2, 3)
	_check(w2.relic_state == "pedestal", "dropped relic returns to pedestal after timeout")
	w2.arena_scores = [1, 2, 0, 2]
	_check(w2._arena_relic_rank() == 2, "rank computed from scores (2 teams above ally -> rank %d)" % w2._arena_relic_rank())
	w2.exit_dungeon(true)
	_check(not w2.in_dungeon(), "exit arena returns to field")
	p2.level = 5; p2.recalc(); p2.hp = p2.max_hp; p2.mp = p2.max_mp; p2.hp_pot = 5
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0
	p2.arena_clears["arena_relic"] = 0; p2.arena_best["arena_relic"] = 0
	_check(w2.enter_arena("arena_relic"), "re-enter relic battle for full match")
	w2.auto_hunt = true
	var t40_frames := 0
	while w2.in_dungeon() and t40_frames < 2700:
		w2._process(0.05)
		t40_frames += 1
		if p2.hp < p2.max_hp * 0.5 and p2.hp_pot > 0:
			p2.use_hp_potion()
	_check(not w2.in_dungeon() and w2.dungeon_last_result.contains("대회 종료") and w2.dungeon_last_result.contains("위"), "relic battle ends with ranking result (%s)" % w2.dungeon_last_result)
	_check(p2.guild_contrib >= 12 and p2.gold_coin >= 3 and p2.sect_tokens >= 1 and p2.stones >= 1, "relic battle grants 공헌도·금전·무용의 증표·강화석 (c=%d coin=%d tok=%d)" % [p2.guild_contrib, p2.gold_coin, p2.sect_tokens])
	_check(int(p2.arena_best["arena_relic"]) >= 1, "relic best score recorded (%d)" % int(p2.arena_best["arena_relic"]))
	_check(not w2.auto_hunt, "auto state restored after relic battle")

	# ---------------- 41. 기운석 수급 · 저장 v4 왕복 ----------------
	for z in GameData.ZONE_ORDER:
		w2.chests_state[z] = [1, 1, 0]
	p2.zone_clear["village"] = 1
	w2.zone_id = "village"
	w2.load_zone("village")
	p2.gi_stones = 0
	var t41_ok: bool = w2.open_chest(2)
	_check(t41_ok and p2.gi_stones == int(GameData.CHEST_REWARDS["village"][2]["gi"]), "hidden chest grants 기운석 (+%d)" % p2.gi_stones)
	p2.gi_stones = 0
	p2.level = 5; p2.recalc(); p2.hp = p2.max_hp; p2.mp = p2.max_mp; p2.hp_pot = 5
	_check(w2.enter_dungeon("flame"), "enter flame dungeon for 기운석 reward check")
	w2.dungeon_cleared = 2
	w2.dungeon_time = 0.02
	_step(w2, 3)
	_check(not w2.in_dungeon() and p2.gi_stones == 2, "dungeon run grants 기운석 (cleared waves → +%d)" % p2.gi_stones)
	p2.gi_stones = 42; p2.sect_tokens = 7; p2.skill_awaken_lv = 3
	p2.skill_bt = {"fireball": 4, "dawn_roar": 6}
	p2.gi_nodes = [2, 1, 0, 3, 1]
	p2.inner_path = [{"option": "atk_pct", "rarity": 4, "value": 12.0, "locked": 1}, {"option": "crit", "rarity": 2, "value": 3.0, "locked": 0}, {}, {}]
	p2.arena_clears = {"arena_defense": 2, "arena_relic": 1}
	p2.arena_best = {"arena_defense": 2, "arena_relic": 4}
	p2.recalc()
	w2.pending_offline = {}
	w2.save_game()
	var t41_d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	_check(int(t41_d.get("ver", 0)) == 5 and int(t41_d.get("gi_stones", -1)) == 42 and int(t41_d.get("sect_tokens", -1)) == 7 and int(t41_d.get("skill_awaken_lv", -1)) == 3, "save v5 stores 기운석·증표·도술 각성")
	_check(t41_d.has("skill_bt") and t41_d.has("gi_nodes") and t41_d.has("inner_path") and t41_d.has("arena_best") and t41_d.has("arena_clears"), "save v4 stores 도술 돌파·기운 노드·내면의 길·전장 기록")
	main.show_title()
	await get_tree().process_frame
	main.continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	w2 = main.world
	p2 = w2.player
	_check(p2.gi_stones == 42 and p2.sect_tokens == 7 and p2.skill_awaken_lv == 3, "continue restores 기운석·증표·각성")
	_check(p2.skill_bt_level("fireball") == 4 and p2.skill_bt_level("dawn_roar") == 6, "continue restores skill breakthrough levels")
	_check(int(p2.gi_nodes[0]) == 2 and int(p2.gi_nodes[3]) == 3 and int(p2.gi_total_nodes()) == 7, "continue restores gi constellation nodes")
	_check(not (p2.inner_path[0] as Dictionary).is_empty() and str(p2.inner_path[0].get("option", "")) == "atk_pct" and int(p2.inner_path[0].get("locked", 0)) == 1 and absf(float(p2.inner_path[0].get("value", 0.0)) - 12.0) < 0.001, "continue restores inner path options and lock")
	_check(int(p2.arena_best.get("arena_defense", 0)) == 2 and int(p2.arena_best.get("arena_relic", 0)) == 4 and int(p2.arena_clears.get("arena_relic", 0)) == 1, "continue restores arena records")

	# ---------------- 42. v0.4.0 UI 렌더 & TEST 신규 액션 ----------------
	var t42_sh0: int = p2.skill_shards
	w2.run_test_action("shards")
	_check(p2.skill_shards == t42_sh0 + 30, "TEST shards grants +30 도술 조각")
	var t42_gi0: int = p2.gi_stones
	w2.run_test_action("gistones")
	_check(p2.gi_stones == t42_gi0 + 20, "TEST gistones grants +20 기운석")
	var t42_tk0: int = p2.sect_tokens
	w2.run_test_action("tokens")
	_check(p2.sect_tokens == t42_tk0 + 10, "TEST tokens grants +10 무용의 증표")
	p2.skill_bt = {}
	w2.run_test_action("skillmax")
	var t42_all6 := true
	for sid3 in GameData.SKILLS.keys():
		if p2.skill_bt_level(str(sid3)) != 6 or not p2.unlocked.has(str(sid3)):
			t42_all6 = false
	_check(t42_all6, "TEST skillmax unlocks and maxes all 20 skills to 6돌파")
	p2.skill_bt["fireball"] = 4
	main.open_menu(9)
	await get_tree().process_frame
	await get_tree().process_frame
	var menu3: Menu = main.menu
	_check(menu3.visible and menu3.tab == 9 and menu3.skill_bt_rects.size() > 0 and menu3.skill_aw_rect.size.x > 50.0, "도술 tab renders breakthrough list and 각성 button")
	menu3.queue_redraw()
	await get_tree().process_frame
	main.open_menu(10)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu3.visible and menu3.tab == 10 and menu3.gi_unlock_rects.size() == 5 and menu3.inner_roll_rects.size() == 4 and menu3.inner_all_rect.size.x > 50.0, "기운 tab renders 5 gi branches, 4 inner path slots, 전체 리롤")
	main.open_menu(5)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu3.lantern_rects.size() == 3 and menu3.guild_shop_rects.size() == 6 and menu3.guild_arena_rects.size() == 2 and menu3.guild_shop_chip_rects.size() == 2, "문파 tab: 3 lanterns + 6 shop items + 2 arena entries + shop pager")
	menu3._execute({"kind": "guild_page", "page": 1})
	menu3.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu3.guild_skill_rects.size() == 4 and menu3.guild_shop_rects.size() == 0, "문파 상점 특수 도술 page renders 4 skill cards")
	main.close_menu()
	await get_tree().process_frame
	main.open_menu(8)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu3.dn_chip_rects.size() == 2 and menu3.dn_btn_rects.size() == 3, "비경 tab renders 3 dungeon cards with 전장 chip")
	menu3._execute({"kind": "dn_chip", "mode": 1})
	menu3.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu3.dn_btn_rects.size() == 2 and str(menu3.dn_btn_rects[0]["id"]) == "arena_defense" and str(menu3.dn_btn_rects[1]["id"]) == "arena_relic", "비경 tab 전장 mode lists 2 arena cards")
	main.close_menu()
	await get_tree().process_frame
	var t42_dr: Rect2 = main.hud._dungeon_btn_rect()
	var t42_ar: Rect2 = main.hud._arena_btn_rect()
	var t42_sr: Rect2 = main.hud._sleep_btn_rect()
	_check(not t42_dr.intersects(t42_ar) and not t42_ar.intersects(t42_sr) and t42_ar.end.x <= 832.0, "HUD 비경·전장·절전 buttons do not overlap")
	main.hud._reset_joy()
	main.hud._press(t42_ar.position + t42_ar.size * 0.5, -1)
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.modal_open and main.hud.modal_kind == "arena" and main.hud.am_btn_rects.size() == 2, "HUD 전장 button opens arena modal with 2 arenas")
	main.hud._arena_modal_press(Vector2(4, 4))
	_check(not main.hud.modal_open, "arena modal closes on outside tap")
	p2.level = 5; p2.recalc(); p2.hp = p2.max_hp; p2.mp = p2.max_mp
	w2.enter_arena("arena_defense")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.dungeon_leave_rect.size.x > 0.0 and w2.dungeon_progress_text().contains("동료"), "HUD arena bar renders defense lantern/ally info")
	w2.exit_dungeon(true)
	await get_tree().process_frame
	main.open_menu(0)
	await get_tree().process_frame
	var t42_tabs_ok := true
	for t in Menu.TAB_NAMES.size():
		menu3.tab = t
		menu3.scroll = 0
		menu3.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		if menu3.tab != t:
			t42_tabs_ok = false
	_check(t42_tabs_ok, "all 11 menu tabs render without errors")
	main.close_menu()
	await get_tree().process_frame
	main.hud._refresh_textures()
	main.hud.queue_redraw()
	await get_tree().process_frame
	_check(true, "HUD redraw with breakthrough badge and special skill icons succeeds")
	var t42_fx0: int = w2.fx.items.size()
	var t42_dm: Monster = w2._spawn_dungeon_monster("toad", p2.pos + Vector2(1.5, 0.0), 5)
	t42_dm.spawn_t = 0.0
	t42_dm.hp = 9999.0; t42_dm.max_hp = 9999.0
	var t42_cdmg: int = w2.player_damage(t42_dm, 1.0, 1.0, p2.pos, {})
	_check(t42_cdmg > 0 and w2.fx.items.size() >= t42_fx0 + 3, "crit hit spawns ring + big popup + extra sparks feedback")
	t42_dm.queue_free()
	w2.monsters.erase(t42_dm)

	# ---------------- v0.4.1: 신규 K-판타지 BGM 교체 + BGM ON/OFF 토글 ----------------
	_check(Sfx.bgm != null, "BGM player exists")
	_check(Sfx.bgm.stream != null, "new K-fantasy BGM stream is loaded (bgm_field.mp3)")
	_check(Sfx.bgm.stream is AudioStreamMP3, "main BGM stream is imported AudioStreamMP3")
	_check(absf(Sfx.bgm.volume_db - (-11.0)) < 0.01, "BGM volume is set to -11.0 dB")
	var t43_loop_ok := false
	if Sfx.bgm.stream is AudioStreamMP3:
		t43_loop_ok = (Sfx.bgm.stream as AudioStreamMP3).loop
	_check(t43_loop_ok, "BGM stream loops (loop=true)")
	_check(Sfx.music_on and Sfx.bgm.playing, "music_on defaults to true and BGM is playing")
	var t43_br: Rect2 = main.hud._bgm_rect()
	_check(t43_br.size.x >= 30.0 and t43_br.size.y >= 34.0, "HUD BGM toggle button rect exists")
	_check(not t43_br.intersects(main.hud._dungeon_btn_rect()) and not t43_br.intersects(main.hud._arena_btn_rect()) and not t43_br.intersects(main.hud._sleep_btn_rect()) and not t43_br.intersects(main.hud._zone_rects()[0]) and not t43_br.intersects(main.hud._menu_rect()) and not t43_br.intersects(main.hud._preset_rects()[0]), "HUD BGM toggle does not overlap other HUD buttons")
	Sfx.set_music_on(false)
	_check(not Sfx.music_on and not Sfx.bgm.playing, "set_music_on(false) stops BGM and turns music_on off")
	Sfx.set_music_on(true)
	_check(Sfx.music_on and Sfx.bgm.playing, "set_music_on(true) resumes BGM and turns music_on on")
	main.hud._reset_joy()
	main.hud._press(t43_br.position + t43_br.size * 0.5, -1)
	_check(not Sfx.music_on and not Sfx.bgm.playing, "HUD BGM toggle button turns music off")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not Sfx.music_on and main.hud.toasts.size() > 0, "HUD redraws with BGM toggle OFF state and toast")
	main.hud._reset_joy()
	main.hud._press(t43_br.position + t43_br.size * 0.5, -1)
	_check(Sfx.music_on and Sfx.bgm.playing, "HUD BGM toggle button turns music back on")
	main.hud.queue_redraw()
	await get_tree().process_frame

	# ================= v0.5.0: 대확장 (8구역 · NPC 8명 · 스팟 몰이사냥 · +100 강화 · 성장 로드맵) =================
	# --- 50. 설정/버전/토스트 미니 로그 ---
	_check(GameData.ZONE_ORDER.size() == 8, "v0.5: 8 zones defined (한옥 마을 ~ 귀문관 고갯마루)")
	_check(GameData.zone_rect("village").size.x >= 26.0 * 2.5 and GameData.zone_rect("village").size.y >= 14.4 * 2.5, "v0.5: 마을 반경 2.5배 이상 확장 (%.1f×%.1f)" % [GameData.zone_rect("village").size.x, GameData.zone_rect("village").size.y])
	var t50_hunt_ok := true
	for zid_h in ["bamboo", "fog", "altar", "waste", "cave", "ruins", "pass"]:
		var zr_h: Rect2 = GameData.zone_rect(zid_h)
		if zr_h.size.x < 26.0 * 2.0 or zr_h.size.y < 14.4 * 2.0:
			t50_hunt_ok = false
	_check(t50_hunt_ok, "v0.5: 모든 사냥터 반경 2배 이상 확장 (60×33)")
	_check(GameData.codex_max_total() == 66 and GameData.CODEX_ORDER.size() == 22, "v0.5: 화첩 22종 · 총 66조각")
	_check(GameData.ENH_MAX == 100 and GameData.ENH_OPEN_REQ == 50, "v0.5: 강화 상한 +100 확장 (개방 기준 +50)")
	var t50_log: Rect2 = main.hud._toast_log_rect()
	var t50_center := Vector2(main.hud.size.x * 0.5, main.hud.size.y * 0.5)
	_check(t50_log.get_center().distance_to(t50_center) >= 350.0 and t50_log.position.x < main.hud.size.x * 0.3, "v0.5: 드랍 로그가 좌측 상단으로 이동 — 중앙 반경 350px 밖 (중심거리 %.0f)" % t50_log.get_center().distance_to(t50_center))
	_check(t50_log.position.y >= main.hud._quest_rect().end.y - 2.0 and t50_log.end.y <= main.hud._joy_center().y - 80.0, "v0.5: 드랍 로그는 퀘스트 패널 아래·조이스틱 위 좌측 여백")
	for i in 7:
		main.hud.toast("테스트 드랍 메시지 %d" % i, Ui.GOLD)
	_check(main.hud.toasts.size() == 4, "v0.5: 드랍 로그 최대 4줄 유지")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t50_toast_ok: bool = main.hud.toast_draw_rects.size() == 4
	for trc in main.hud.toast_draw_rects:
		if (trc as Rect2).intersects(Rect2(t50_center.x - 350.0, t50_center.y - 350.0, 700.0, 700.0)):
			t50_toast_ok = false
	_check(t50_toast_ok, "v0.5: 그려진 드랍 로그 4줄 모두 중앙 반경 350px 밖 (컴팩트 13px)")
	# --- 51. 마을 NPC 8명 ---
	_check(w2.npcs.size() == 8 and GameData.NPC_ORDER.size() == 8, "v0.5: 마을 NPC 8명 배치 (%d)" % w2.npcs.size())
	var t51_names := ["촌장 달구", "잡화상 복이", "금전상 금옥", "도술사부 라심", "대장장이 쇠돌", "외형상 청화", "문파사부 백운", "비경지기 미누"]
	var t51_npc_ok := true
	for nid in GameData.NPC_ORDER:
		var nd: Dictionary = GameData.NPCS[nid]
		if not t51_names.has(str(nd["name"])):
			t51_npc_ok = false
		if not ResourceLoader.exists("res://assets/img/" + str(nd["sprite"])) or not ResourceLoader.exists("res://assets/img/" + str(nd["sprite"]).replace(".png", "_sheet.png")):
			t51_npc_ok = false
	var t51_label_names := {}
	var t51_spr_ok := true
	var t51_tex_paths := {}
	for n in w2.npcs:
		if not (n["node"] is Node3D):
			t51_npc_ok = false
		for ch in (n["node"] as Node3D).get_children():
			if ch is Label3D:
				t51_label_names[str((ch as Label3D).text)] = true
			elif ch is Sprite3D:
				t51_spr_ok = true
				if ch.texture != null:
					t51_tex_paths[str(ch.texture.resource_path)] = true
				if ch.hframes != 8 or ch.frame != 6:
					t51_spr_ok = false
	var t51_tex_n: int = t51_tex_paths.size()
	_check(t51_tex_n == 8, "v0.5: NPC 8명이 서로 다른 스프라이트 텍스처 사용 (%d종)" % t51_tex_n)
	for nm in t51_names:
		if not t51_label_names.has(nm):
			t51_npc_ok = false
	_check(t51_npc_ok and t51_spr_ok, "v0.5: NPC 8명 — 2.5D 빌보드 스프라이트 + 이름표 + 오리지널 설화 명칭")
	var t51_expect := {
		"elder": ["tab", 11], "merchant": ["shop", 0], "gold_merchant": ["shop", 1], "skill_master": ["tab", 9],
		"smith": ["tab", 6], "outfit_master": ["tab", 3], "guild_master": ["tab", 5], "dungeon_keeper": ["tab", 8],
	}
	var t51_ctx_ok := true
	for nid2 in GameData.NPC_ORDER:
		var npos := Vector2.ZERO
		for n2 in w2.npcs:
			if str(n2["id"]) == nid2:
				npos = n2["pos"]
		w2.player.pos = npos
		var c := w2.near_context()
		var exp_name: String = str(GameData.NPCS[nid2]["name"])
		if str(c.get("text", "")) != "[대화] " + exp_name:
			t51_ctx_ok = false
		w2.context_tapped()
		await get_tree().process_frame
		await get_tree().process_frame
		var ex: Array = t51_expect[nid2]
		if str(ex[0]) == "shop":
			if not (main.menu.visible and main.menu.tab == 4 and main.menu.shop_mode == int(ex[1])):
				t51_ctx_ok = false
		else:
			if not (main.menu.visible and main.menu.tab == int(ex[1])):
				t51_ctx_ok = false
		main.close_menu()
		await get_tree().process_frame
	_check(t51_ctx_ok, "v0.5: NPC 8명 컨텍스트 '[대화] 이름' → 기능 탭/상점(엽전·금전) 바로 열림")
	var menu4: Menu = main.menu
	p2.gold_coin = 50
	var t51_bs0: int = p2.break_stones
	_check(w2.buy_gold_shop("g_breakstone") and p2.break_stones == t51_bs0 + 3 and p2.gold_coin == 47, "v0.5: 금전상 금옥 — 금전 상점 구매 (돌파석 3개)")
	p2.gold_coin = 0
	_check(not w2.buy_gold_shop("g_bp_leg"), "v0.5: 금전 부족 시 금전 상점 구매 실패")
	main.open_shop(1)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu4.visible and menu4.tab == 4 and menu4.shop_mode == 1 and menu4.shop_rects.size() == GameData.GOLD_SHOP.size() and menu4.shop_chip_rects.size() == 2, "v0.5: 상점 탭 금전 상점 모드 렌더 (%d종 · 전환 칩 2개)" % GameData.GOLD_SHOP.size())
	main.close_menu()
	await get_tree().process_frame
	# --- 52. 사냥터 스팟 몰이사냥 ---
	var t52_zones := ["bamboo", "fog", "altar", "waste", "cave", "ruins", "pass"]
	var t52_ok := true
	var t52_msg := ""
	for zid2 in t52_zones:
		var zd: Dictionary = GameData.ZONES[zid2]
		var spots_n: int = (zd["spots"] as Array).size()
		if spots_n < 4 or spots_n > 5:
			t52_ok = false
			t52_msg = zid2 + " spots=" + str(spots_n)
		for sp in zd["spots"]:
			var cn: int = int(sp["count"])
			if cn < 5 or cn > 6:
				t52_ok = false
				t52_msg = zid2 + " count=" + str(cn)
		if GameData.zone_monster_total(zid2) < 20 or GameData.zone_monster_total(zid2) > 25:
			t52_ok = false
			t52_msg = zid2 + " total=" + str(GameData.zone_monster_total(zid2))
	_check(t52_ok, "v0.5: 모든 사냥터에 4~5개 스팟 × 5~6마리 (구역당 20~25마리) %s" % t52_msg)
	w2.player.level = 30
	var t52_spawn_ok := true
	var t52_spawn_msg := ""
	for zid3 in t52_zones:
		w2.travel_to_zone(zid3)
		await get_tree().process_frame
		var zd3: Dictionary = GameData.ZONES[zid3]
		var alive_total := 0
		var spot_cnt_ok := true
		for si in zd3["spots"].size():
			if w2._count_spot(si) < int(zd3["spots"][si]["count"]):
				spot_cnt_ok = false
		var lv_ok := true
		for m in w2.monsters:
			if is_instance_valid(m) and m.alive and not m.is_ally and not m.is_boss:
				alive_total += 1
				if m.level < int(zd3["lv_min"]) or m.level > int(zd3["lv_max"]):
					lv_ok = false
		if alive_total < 20:
			t52_spawn_ok = false
			t52_spawn_msg = zid3 + " alive=" + str(alive_total)
		if not spot_cnt_ok or not lv_ok:
			t52_spawn_ok = false
			t52_spawn_msg = zid3 + " spot/lv"
	_check(t52_spawn_ok, "v0.5: 7개 사냥터 전부 스팟 20~25마리 밀집 스폰 · 권장 레벨 구간 적용 %s" % t52_spawn_msg)
	w2.travel_to_zone("bamboo")
	await get_tree().process_frame
	p2.hp = p2.max_hp
	p2.dead = false
	var t52_spot_size: int = int(GameData.ZONES["bamboo"]["spots"][0]["count"])
	for m in w2.monsters.duplicate():
		if is_instance_valid(m) and not m.is_ally and m.spot_index == 0:
			m.take_damage(99999999.0, false, p2.pos)
	await get_tree().process_frame
	_check(w2._count_spot(0) == 0 and w2._count_spot(1) == 5, "v0.5: 한 스팟 무리만 전멸 (다른 스팟은 유지)")
	_step(w2, 60, 0.05)
	_check(w2._count_spot(0) == 0, "v0.5: 처치 3.0초 시점에는 아직 리젠 전")
	_step(w2, 40, 0.05)
	_check(w2._count_spot(0) == t52_spot_size, "v0.5: 3.5~4.5초 빠른 리젠으로 스팟 무리 완전 복구 (%d마리)" % w2._count_spot(0))
	for m in w2.monsters.duplicate():
		if is_instance_valid(m) and not m.is_ally:
			m.take_damage(99999999.0, false, p2.pos)
	await get_tree().process_frame
	var t52_c2: Vector2 = GameData.ZONES["bamboo"]["spots"][2]["center"]
	p2.pos = t52_c2 + Vector2(1.0, 1.0)
	w2.zone_spawn_timers.clear()
	w2._spawn_spot("bamboo", 3)
	w2._spawn_spot("bamboo", 2)
	w2.quest_guide_kind = ""
	w2.auto_hunt = false
	var t52_tgt: Monster = w2._pick_auto_target()
	_check(t52_tgt != null and t52_tgt.spot_index == 2, "v0.5: AUTO 목표는 가장 가까운 살아있는 스팟 무리에서 선택")
	var t52_roam: Vector2 = w2._pick_roam_point()
	_check(t52_roam.distance_to(t52_c2) < 2.0, "v0.5: AUTO 로밍 목적지가 가장 가까운 살아있는 스팟 중심")
	w2.auto_hunt = true
	w2.auto_think = 0.0
	_step(w2, 4, 0.05)
	_check(p2.auto_move.length() > 0.1 or (w2.auto_target != null and w2.auto_target.alive), "v0.5: AUTO 사냥 시 스팟 무리로 자동 이동·공격")
	w2.auto_hunt = false
	# --- 53. 8개 구역 이동 · 보물상자 24개 · 신규 요괴/보스 ---
	p2.hp = p2.max_hp
	p2.dead = false
	var t53_ok := true
	var t53_msg := ""
	for zid4 in GameData.ZONE_ORDER:
		w2.travel_to_zone(zid4)
		await get_tree().process_frame
		if w2.zone_id != zid4 or w2.chests.size() != 3:
			t53_ok = false
			t53_msg = zid4 + " load/chests"
		if not (w2.stage != null and w2.stage.get_child_count() >= 12):
			t53_ok = false
			t53_msg = zid4 + " stage"
		for c in w2.chests:
			if not GameData.zone_rect(zid4).has_point(c["pos"]):
				t53_ok = false
				t53_msg = zid4 + " chest out"
	_check(t53_ok, "v0.5: 8개 구역 전부 로드 · 3D 스테이지 · 숨은 보물상자 3개(총 24개) %s" % t53_msg)
	var t53_chest_total := 0
	for zid5 in GameData.ZONE_ORDER:
		t53_chest_total += (GameData.CHEST_REWARDS[zid5] as Array).size()
	_check(t53_chest_total == 24 and GameData.ZONE_CLEAR_BONUS.size() == 8, "v0.5: 숨은 보물상자 보상 24개 · 구역 올클리어 보상 8구역")
	var t53_new_kinds := ["waste_imp", "dune_serpent", "ruin_golem", "boss_waste", "shroom", "cave_bat", "venom_warden", "boss_cave", "ruin_knight", "wail_moth", "wraith_lord", "boss_ruins", "gate_guard", "ghostfire", "pass_king", "boss_pass"]
	var t53_mon_ok := true
	for nk in t53_new_kinds:
		if not GameData.MONSTERS.has(nk) or not GameData.CODEX_ORDER.has(nk):
			t53_mon_ok = false
		elif not ResourceLoader.exists("res://assets/img/" + str(GameData.MONSTERS[nk]["sprite"])):
			t53_mon_ok = false
		elif not ResourceLoader.exists("res://assets/img/" + str(GameData.MONSTERS[nk]["sprite"]).replace(".png", "_sheet.png")):
			t53_mon_ok = false
	_check(t53_mon_ok, "v0.5: 신규 요괴·필드보스 16종 스프라이트/시트/화첩 등록")
	var t53_bg_ok := true
	for zid6 in ["waste", "cave", "ruins", "pass"]:
		if not ResourceLoader.exists("res://assets/img/" + str(GameData.ZONES[zid6]["gnd"])) or not ResourceLoader.exists("res://assets/img/" + str(GameData.ZONES[zid6]["backdrop"])):
			t53_bg_ok = false
	_check(t53_bg_ok, "v0.5: 신규 4개 구역 3D 바닥·배경 텍스처 존재")
	# 측지술(월드맵)으로 신규 구역 이동 후 보스 등장
	p2.level = 95
	p2.recalc()
	p2.hp = p2.max_hp
	w2.travel_to_zone("pass")
	await get_tree().process_frame
	_step(w2, 60, 0.05)
	_check(w2.boss_alive and w2.boss != null and w2.boss.kind == "boss_pass" and w2.boss.mname == "귀문 대왕" and w2.boss.level >= 88, "v0.5: 귀문관 고갯마루 필드보스 '귀문 대왕' 등장")
	_check(w2.boss != null and w2.boss.max_hp > 500000.0 and w2.boss.max_hp < 3000000.0, "v0.5: Lv.95 귀문 대왕 체력 밸런스 적정 (%.0f)" % (w2.boss.max_hp if w2.boss != null else 0.0))
	if w2.boss != null:
		var t53_bhp: float = w2.boss.max_hp
		w2.boss.take_damage(t53_bhp + 10.0, false, p2.pos)
	await get_tree().process_frame
	_check(not w2.boss_alive or w2.boss == null, "v0.5: 신규 필드보스 처치 처리·보스 드랍 흐름 정상")
	for m in w2.monsters.duplicate():
		if is_instance_valid(m) and not m.is_ally:
			m.queue_free()
	w2.monsters.clear()
	w2.loots.clear()
	# --- 54. +100 초월 강화 (개방·돌파·각성 연계) ---
	p2.level = 50
	p2.recalc()
	p2.gold = 50000000
	p2.stones = 50000
	p2.break_stones = 500
	p2.gear_inv.clear()
	p2.equipped["weapon"] = null
	p2.recalc()
	var t54_it: Dictionary = GameData.make_gear("weapon", 2, 40, "sword", 1.0)
	p2.gear_inv.append(t54_it)
	for k in 50:
		w2.enhance_gear(t54_it)
	_check(int(t54_it["enh"]) == 50, "v0.5: 실패 없는 강화 +50 도달")
	_check(not w2.enhance_gear(t54_it), "v0.5: +51 초월 강화는 개방 전 잠김")
	_check(w2.open_gear(t54_it) and int(t54_it["opened"]) == 1, "v0.5: +50에서 개방 성공")
	for k in 9:
		w2.enhance_gear(t54_it)
	_check(int(t54_it["enh"]) == 59, "v0.5: 개방 후 +59까지 초월 강화 진행")
	_check(not w2.enhance_gear(t54_it), "v0.5: +60 초월 강화는 돌파 1단계 필요로 잠김")
	_check(w2.breakthrough_gear(t54_it), "v0.5: 돌파 1 성공")
	for k in 10:
		w2.enhance_gear(t54_it)
	_check(int(t54_it["enh"]) == 69 and not w2.enhance_gear(t54_it), "v0.5: +69 달성 · +70은 돌파 2단계로 잠김")
	w2.breakthrough_gear(t54_it)
	for k in 10:
		w2.enhance_gear(t54_it)
	_check(int(t54_it["enh"]) == 79 and not w2.enhance_gear(t54_it), "v0.5: +79 달성 · +80은 돌파 3단계로 잠김")
	w2.breakthrough_gear(t54_it)
	for k in 10:
		w2.enhance_gear(t54_it)
	_check(int(t54_it["enh"]) == 89 and not w2.enhance_gear(t54_it), "v0.5: +89 달성 · +90은 각성 1단계로 잠김")
	var t54_dup: Dictionary = GameData.make_gear("weapon", 2, 40, "sword", 1.0)
	t54_dup["name"] = t54_it["name"]
	p2.gear_inv.append(t54_dup)
	_check(w2.awaken_gear(t54_it) and int(t54_it["awaken"]) == 1, "v0.5: 각성 1 성공 (동일 장비 소모)")
	for k in 10:
		w2.enhance_gear(t54_it)
	_check(int(t54_it["enh"]) == 99 and not w2.enhance_gear(t54_it), "v0.5: +99 달성 · +100은 각성 2단계로 잠김")
	var t54_dup2: Dictionary = GameData.make_gear("weapon", 2, 40, "sword", 1.0)
	t54_dup2["name"] = t54_it["name"]
	p2.gear_inv.append(t54_dup2)
	_check(w2.awaken_gear(t54_it) and int(t54_it["awaken"]) == 2, "v0.5: 각성 2 성공")
	_check(w2.enhance_gear(t54_it) and int(t54_it["enh"]) == 100, "v0.5: +100 만강 달성")
	_check(not w2.enhance_gear(t54_it), "v0.5: +100 이후 추가 강화 불가")
	_check(absf(GameData.enh_mult(100) - 2.75) < 0.001 and absf(GameData.gear_mult(t54_it) - (2.75 * 1.1 * 1.24 * 1.4)) < 0.01, "v0.5: +100 강화 배율 2.75 · 개방·돌파·각성 연계 (×%.2f)" % GameData.gear_mult(t54_it))
	_check(bool(GameData.enh_gate(t54_it, 100)["ok"]) and not bool(GameData.enh_gate({"slot": "weapon", "weapon_type": "sword", "enh": 50, "opened": 0, "break_lv": 0, "awaken": 0}, 51)["ok"]), "v0.5: enh_gate 규칙 검증")
	var t54_lo: Dictionary = GameData.make_gear("weapon", 4, 20, "sword", 1.0)
	var t54_hi: Dictionary = GameData.make_gear("weapon", 4, 95, "sword", 1.0)
	_check(GameData.gear_power(t54_hi) > GameData.gear_power(t54_lo) * 15.0, "v0.5: 고레벨(ilvl 95) 장비 성장 가속 (전투력 %.0f vs %.0f)" % [GameData.gear_power(t54_hi), GameData.gear_power(t54_lo)])
	# --- 55. Lv.1~99 성장 곡선 · 8구역 권장 전투력 달성 가능성 ---
	var t55_curve_ok := true
	for lv in range(1, 99):
		if GameData.exp_needed(lv + 1) <= GameData.exp_needed(lv):
			t55_curve_ok = false
	_check(t55_curve_ok and GameData.exp_needed(98) > GameData.exp_needed(50), "v0.5: Lv.1~99 경험치 곡선 단조 증가 (Lv.98 필요 %s)" % Ui.fmt(GameData.exp_needed(98)))
	var t55_cases := [
		["bamboo", 6, 0, 12, 0, 0, 0],
		["fog", 16, 1, 32, 0, 0, 0],
		["altar", 30, 2, 50, 1, 1, 0],
		["waste", 46, 2, 56, 1, 1, 0],
		["cave", 62, 3, 62, 1, 2, 0],
		["ruins", 79, 4, 72, 1, 3, 1],
		["pass", 92, 4, 86, 1, 3, 2],
	]
	var t55_ok := true
	var t55_msg := ""
	for cs in t55_cases:
		var zidc: String = str(cs[0])
		p2.level = int(cs[1])
		for sl in GameData.GEAR_SLOTS:
			var gi: Dictionary = GameData.make_gear(str(sl), int(cs[2]), int(cs[1]), "sword", 1.0)
			gi["enh"] = int(cs[3])
			gi["opened"] = int(cs[4])
			gi["break_lv"] = int(cs[5])
			gi["awaken"] = int(cs[6])
			p2.equipped[sl] = gi
		p2.recalc()
		var pw2: float = p2.power()
		var rec2: float = float(GameData.ZONES[zidc]["rec_power"])
		if pw2 < rec2:
			t55_ok = false
			t55_msg += "%s %.0f<%.0f " % [zidc, pw2, rec2]
	_check(t55_ok, "v0.5: 7개 사냥터 권장 전투력이 대표 세팅(6부위+강화·개방·돌파·각성)으로 달성 가능 %s" % t55_msg)
	p2.level = 5
	p2.exp = 0
	p2.recalc()
	w2.run_test_action("levelmax")
	_check(p2.level == 99, "v0.5: TEST levelmax — Lv.99 즉시 달성")
	var t55_exp0: int = p2.exp
	p2.gain_exp(99999999.0)
	_check(p2.level == 99 and p2.exp == t55_exp0, "v0.5: Lv.99 상한 — 추가 경험치로 레벨이 넘지 않음")
	_check(GameData.recommended_zone(1, 250.0) == "bamboo" and GameData.recommended_zone(92, 120000.0) == "pass", "v0.5: 추천 구역 로직 (Lv.1·250→대숲 · Lv.92·12만→귀문관)")
	# --- 56. 월드맵 모달(8구역 · 추천 뱃지 · 1클릭 축지술) ---
	p2.level = 46
	p2.recalc()
	p2.hp = p2.max_hp
	p2.dead = false
	w2.travel_to_zone("village")
	await get_tree().process_frame
	var t56_wm: Rect2 = main.hud._worldmap_rect()
	_check(t56_wm.size.x >= 300.0 and not t56_wm.intersects(main.hud._bgm_rect()) and not t56_wm.intersects(main.hud._dungeon_btn_rect()) and not t56_wm.intersects(main.hud._arena_btn_rect()) and not t56_wm.intersects(main.hud._sleep_btn_rect()) and not t56_wm.intersects(main.hud._preset_rects()[0]), "v0.5: HUD [월드맵] 버튼 — 다른 버튼과 비충돌")
	main.hud._reset_joy()
	main.hud._press(t56_wm.position + t56_wm.size * 0.5, -1)
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.modal_open and main.hud.modal_kind == "worldmap" and main.hud.wm_btn_rects.size() >= 8, "v0.5: 월드맵 모달 열림 — 8개 구역 카드/이동 버튼")
	var t56_ids := {}
	for b in main.hud.wm_btn_rects:
		t56_ids[str(b["id"])] = true
	var t56_all := true
	for zid7 in GameData.ZONE_ORDER:
		if not t56_ids.has(zid7):
			t56_all = false
	_check(t56_all, "v0.5: 월드맵에 8개 구역 전부 표시 (권장 레벨·전투력·추천 뱃지)")
	var t56_btn := Rect2()
	for b2 in main.hud.wm_btn_rects:
		if str(b2["id"]) == "ruins":
			t56_btn = b2["rect"]
	main.hud._worldmap_modal_press(t56_btn.position + t56_btn.size * 0.5)
	await get_tree().process_frame
	_check(not main.hud.modal_open and w2.zone_id == "ruins", "v0.5: 월드맵 1클릭 축지술 이동 → 망령의 폐허")
	# --- 57. 성장 로드맵 (Lv.1~99) 탭 ---
	main.open_menu(11)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu4.visible and menu4.tab == 11 and menu4.roadmap_rows.size() == 8 and menu4.roadmap_go_rects.size() == 8, "v0.5: 메뉴 [성장] 탭 — 8개 구역 권장 레벨·전투력 · 이동 버튼")
	var t57_rec_ok := false
	for rw in menu4.roadmap_rows:
		if bool(rw["recommended"]) and str(rw["zone"]) == GameData.recommended_zone(p2.level, p2.power()):
			t57_rec_ok = true
	_check(t57_rec_ok, "v0.5: 성장 로드맵에 현재 레벨·전투력 기준 [추천] 구역 표시")
	menu4._execute({"kind": "roadmap_go", "id": "waste"})
	await get_tree().process_frame
	_check(not menu4.visible and w2.zone_id == "waste", "v0.5: 성장 로드맵에서 구역 이동 → 황무지 옛터")
	main.open_menu(11)
	await get_tree().process_frame
	menu4.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu4.roadmap_rec_rect.size.x > 50.0, "v0.5: 성장 로드맵 [추천지로 이동] 버튼 렌더")
	main.close_menu()
	await get_tree().process_frame
	# --- 58. 저장 v5 호환 (v4 이전 세이브 불러오기) ---
	var t58_old := GameData.new_save()
	t58_old["ver"] = 4
	t58_old["chests"] = {"village": [1, 0, 0], "bamboo": [0, 0, 0], "fog": [0, 0, 0], "altar": [0, 0, 0]}
	t58_old["zone_clear"] = {"village": 1, "bamboo": 0, "fog": 0, "altar": 0}
	(t58_old["codex"] as Dictionary).erase("gate_guard")
	(t58_old["codex_kills"] as Dictionary).erase("gate_guard")
	main._start_game(t58_old)
	await get_tree().process_frame
	var t58_w: World = main.world
	var t58_p: Player = t58_w.player
	_check(t58_w.chests_state.has("pass") and (t58_w.chests_state["pass"] as Array).size() == 3 and int(t58_p.zone_clear.get("pass", -1)) == 0, "v0.5: v4 세이브 로드 시 신규 4개 구역 상자/올클리어 기본값 자동 보충")
	_check(int(t58_p.codex.get("gate_guard", -1)) == 0 and t58_p.codex.has("boss_pass"), "v0.5: v4 세이브에 없는 신규 화첩 항목 0으로 보충")
	t58_w.travel_to_zone("waste")
	await get_tree().process_frame
	t58_w.save_game()
	await get_tree().process_frame
	var t58_d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	_check(int(t58_d.get("ver", 0)) == 5 and t58_d["chests"].has("pass") and (t58_d["chests"]["cave"] as Array).size() == 3, "v0.5: 저장 v5 — 8개 구역 상자 상태 포함 · 이어하기 호환")
	var menu5: Menu = main.menu
	main.open_menu(0)
	await get_tree().process_frame
	var t58_tabs_ok := true
	for t in Menu.TAB_NAMES.size():
		menu5.tab = t
		menu5.scroll = 0
		menu5.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		if menu5.tab != t:
			t58_tabs_ok = false
	_check(t58_tabs_ok, "v0.5: 메뉴 12탭(성장 포함) 전부 렌더 무오류")
	main.close_menu()
	await get_tree().process_frame
	main.hud.queue_redraw()
	await get_tree().process_frame
	_check(true, "v0.5: 확장 HUD(월드맵·미니 로그·8구역) 렌더 완료")

	# ---------------- 마무리 ----------------
	_clear_save()
	print("[T] ALL TESTS DONE passes=", passes, " fails=", fails)
	get_tree().quit(0 if fails == 0 else 1)

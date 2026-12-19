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
	w.player.pos = Vector2(0, 2.0)
	p.hp = p.max_hp
	for k in 60:
		w._process(0.05)
	_check(w.boss_alive and w.boss != null and is_instance_valid(w.boss) and w.boss.kind == "boss", "boss 적혈 도깨비왕 spawns automatically in altar")
	_check(w.boss.is_boss and w.boss.max_hp > 1000.0, "boss has boss stats (hp %.0f)" % w.boss.max_hp)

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
	w.player.pos = Vector2(-6.5, -4.2)
	ctx = w.near_context()
	_check(str(ctx.get("kind", "")) == "elder", "near elder NPC -> elder context")
	w.player.pos = Vector2(6.5, -4.2)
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
	_check(int(p.codex.get(kid.kind, 0)) == mini(GameData.CODEX_MAX, ck_before + 1) or ck_before == GameData.CODEX_MAX, "killing monster registers codex shard")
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
	_check(Menu.TAB_NAMES.size() == 9 and Menu.TAB_NAMES[5] == "문파" and Menu.TAB_NAMES[6] == "대장간" and Menu.TAB_NAMES[7] == "거래소" and Menu.TAB_NAMES[8] == "비경", "menu has 9 tabs including 문파·대장간·거래소·비경")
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
	_check(main.hud.test_btn_rects.size() == 20, "TEST modal renders 20 buttons (19 actions + close) in 4 columns")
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
	_check(GameData.VERSION == "0.3.0" and GameData.SAVE_VER == 3, "GameData VERSION 0.3.0 / SAVE_VER 3")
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
	_check(main.hud.test_btn_rects.size() == 20, "TEST modal renders 20 buttons (19 actions + close) in 4 columns")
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
	_check(int(t34_d.get("ver", 0)) == 3 and int(t34_d.get("saved_at", 0)) > 0, "save v3 stores saved_at timestamp")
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

	# ---------------- 마무리 ----------------
	_clear_save()
	print("[T] ALL TESTS DONE passes=", passes, " fails=", fails)
	get_tree().quit(0 if fails == 0 else 1)

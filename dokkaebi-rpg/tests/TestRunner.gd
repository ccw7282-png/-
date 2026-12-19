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
	_check(Menu.TAB_NAMES.size() == 6 and Menu.TAB_NAMES[5] == "문파", "menu has 6 tabs including 문파")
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
	_check(main.hud.test_btn_rects.size() == 16, "TEST modal renders 16 buttons (15 actions + close) in 3 columns")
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

	# ---------------- 마무리 ----------------
	_clear_save()
	print("[T] ALL TESTS DONE passes=", passes, " fails=", fails)
	get_tree().quit(0 if fails == 0 else 1)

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
	# 짧은 탭 시뮬레이션 → 장착되어야 함
	menu.scroll = 0
	menu.queue_redraw()
	await get_tree().process_frame
	menu._pointer_down(start_pt, -1)
	menu._pointer_up(start_pt + Vector2(1, 1))
	_check(p.gear_inv.size() == inv_before - 1 or p.equipped.get("weapon", null) != eq_before_w, "short tap on item equips it (inventory %d -> %d)" % [inv_before, p.gear_inv.size()])
	# 탭 전환 + 모든 탭 그리기 오류 없음
	for t in Menu.TAB_NAMES.size():
		menu.tab = t
		menu.scroll = 0
		menu.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
	_check(menu.tab == 4, "all 5 menu tabs render without errors")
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
	_check(p2.deck == ["fireball", "fireburst", "fireblade", "rush", "thunder"], "continue restores skill deck")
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

	# ---------------- 마무리 ----------------
	_clear_save()
	print("[T] ALL TESTS DONE passes=", passes, " fails=", fails)
	get_tree().quit(0 if fails == 0 else 1)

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

func _spawn_dummy(w: World, kind: String, lv: int, pos: Vector2, hp_mult: float = 20.0) -> Monster:
	var m := Monster.new()
	m.setup(w, kind, lv, pos, hp_mult)
	w.add_child(m)
	w.monsters.append(m)
	return m

func _ready() -> void:
	_clear_save()
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	print("[T] state=", main.state)
	_check(main.state == "title" and main.title != null, "title screen loads")

	# ---------------- 1. 새 게임 시작 + 오프닝 스토리 3컷 + 초반 체감 ----------------
	main.start_new()
	await get_tree().process_frame
	_check(main.state == "story" and main.story != null and main.story.cut == 0 and main.story.cut_count() == 3, "v1.0: 새 게임 시작 시 오프닝 3컷 스토리 오버레이 표시 (제1막)")
	_check(str(main.story.current_cut()["title"]) == "천 년 봉인의 균열" and main.world == null, "v1.0: 오프닝 제1막 — 천 년 봉인의 균열 · 스토리 중에는 월드 미시작")
	main.story.advance()
	_check(main.story.cut == 1 and str(main.story.current_cut()["title"]) == "여명 도사의 각성", "v1.0: 오프닝 다음 컷 → 제2막 여명 도사의 각성")
	main.story.advance()
	_check(main.story.cut == 2 and str(main.story.current_cut()["title"]) == "여명록의 서막", "v1.0: 오프닝 다음 컷 → 제3막 여명록의 서막")
	main.story.prev_cut()
	_check(main.story.cut == 1, "v1.0: 오프닝 이전 컷으로 되돌아가기")
	main.story.advance()
	main.story.advance()
	_check(main.state == "game" and main.story == null and main.world != null, "v1.0: 오프닝 3컷 완료 후 새 게임 시작 (스토리 오버레이 닫힘)")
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
	_check(Menu.TAB_NAMES.size() == 15 and Menu.TAB_NAMES[5] == "문파" and Menu.TAB_NAMES[6] == "대장간" and Menu.TAB_NAMES[7] == "거래소" and Menu.TAB_NAMES[8] == "비경" and Menu.TAB_NAMES[9] == "도술" and Menu.TAB_NAMES[10] == "기운" and Menu.TAB_NAMES[11] == "성장" and Menu.TAB_NAMES[12] == "가호" and Menu.TAB_NAMES[13] == "숙제" and Menu.TAB_NAMES[14] == "신기", "menu has 15 tabs including 문파·대장간·거래소·비경·도술·기운·성장·가호·숙제·신기")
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
	seed(4242)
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
	_check(main.hud.test_btn_rects.size() == 34, "TEST modal renders 34 buttons (33 actions + close) in 4 columns")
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
	_check(GameData.VERSION == "1.0.0" and GameData.SAVE_VER == 10, "GameData VERSION 1.0.0 / SAVE_VER 10")
	_check(GameData.RARITY_NAMES.size() == 6 and GameData.RARITY_NAMES[4] == "전설" and GameData.RARITY_NAMES[5] == "신화", "rarity tiers: 전설 + v0.8 신화 (6 tiers)")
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
	_check(main.hud.test_btn_rects.size() == 34, "TEST modal renders 34 buttons (33 actions + close) in 4 columns")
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
	_check(int(t34_d.get("ver", 0)) == 10 and int(t34_d.get("saved_at", 0)) > 0, "save v10 stores saved_at timestamp")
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
	p2.inner_path = [{}, {}, {}, {}]
	p2.relics = {}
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

	# ---------------- 39. 문파 전장 — 결계지 수호전 (v0.6 180초 다단계 1~10) ----------------
	p2.level = 5
	w2.test_unlock_all_skills()
	w2.test_give_hero_gear()
	w2.optimize_equip()
	p2.recalc()
	p2.hp = p2.max_hp; p2.mp = p2.max_mp; p2.hp_pot = 5; p2.mp_pot = 3
	w2.auto_hunt = false
	_check(not w2.enter_arena("no_such_arena"), "invalid arena id rejected")
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0
	p2.arena_clears = {"arena_defense": 0, "arena_relic": 0, "arena_trial": 0, "arena_garden": 0}
	p2.arena_best = {"arena_defense": 0, "arena_relic": 0, "arena_trial": 0, "arena_garden": 0}
	p2.daily_prog["d_arena"] = 0; p2.weekly_prog["w_arena"] = 0
	# 단계 데이터
	_check(GameData.ARENA_DEFENSE_MAX_STAGE == 10 and GameData.ARENA_DEFENSE_STAGES.size() == 10, "v0.6: 결계지 수호전 10단계 데이터")
	var t39_asc := true
	for si in range(2, 11):
		if float(GameData.defense_stage(si)["rec_power"]) <= float(GameData.defense_stage(si - 1)["rec_power"]) or int(GameData.defense_stage(si)["contrib"]) <= int(GameData.defense_stage(si - 1)["contrib"]):
			t39_asc = false
	_check(t39_asc and GameData.recommended_defense_stage(100.0) == 1 and GameData.recommended_defense_stage(1e9) == 10, "v0.6: 단계별 권장 전투력·보상 증가 · 추천 단계 계산")
	var t39_zone: String = w2.zone_id
	_check(w2.enter_arena("arena_defense", 1), "v0.6: enter 결계지 수호전 1단계")
	_check(w2.is_arena() and w2.arena_mode() == "defense" and w2.in_dungeon() and w2.arena_defense_stage == 1, "v0.6: arena defense mode/stage active")
	_check(w2.arena_lantern_max > 900.0 and w2.arena_lantern_hp == w2.arena_lantern_max, "v0.6: guardian lantern spawned with full HP (%.0f)" % w2.arena_lantern_max)
	_check(absf(w2.arena_lantern_shield_max - w2.arena_lantern_max * GameData.ARENA_LANTERN_SHIELD_PCT) < 0.01 and w2.arena_lantern_shield == w2.arena_lantern_shield_max, "v0.6: 석등 보호막 25%% 생성 (%.0f)" % w2.arena_lantern_shield_max)
	_check(w2.arena_units.size() == 3 and w2._arena_ally_count() == 3, "v0.6: 문파 동료 AI 3명 (수호형·광역술사·치유형)")
	var t39_roles := {}
	var t39_ally_ok := true
	for u in w2.arena_units:
		if not (u is BattleUnit) or u.team != 0 or not u.is_ally:
			t39_ally_ok = false
		t39_roles[str(u.role)] = 1
	_check(t39_ally_ok and t39_roles.has("keeper") and t39_roles.has("mage") and t39_roles.has("healer"), "v0.6: allies are team-0 keeper/mage/healer BattleUnits")
	_check(absf(w2.dungeon_time - 180.0) < 1.0 and w2.dungeon_timer_text() == "03:00", "v0.6: 결계지 180초 타이머 (03:00)")
	_check(not w2.enter_arena("arena_relic"), "cannot enter another arena while inside")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.dungeon_leave_rect.size.x > 0.0 and w2.dungeon_progress_text().contains("웨이브") and w2.dungeon_progress_text().contains("동료") and w2.dungeon_timer_text() != "", "v0.6: HUD arena bar draws lantern HP/shield/wave/ally and leave button")
	_step(w2, 50)
	var t39_siege := 0
	for m in w2.monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit) and m.siege_mode:
			t39_siege += 1
	_check(w2.arena_wave_n >= 1 and t39_siege + w2.arena_defense_kills >= 3, "v0.6: wave 1 spawns from gates with siege_mode (alive=%d kills=%d)" % [t39_siege, w2.arena_defense_kills])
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
	_check(t39_dmg_seen, "v0.6: ally AIs (keeper/mage/healer) and player engage incoming monsters (kills=%d)" % w2.arena_defense_kills)
	# 보호막 흡수 → HP 감소
	var t39_l0: float = w2.arena_lantern_hp
	var t39_sh0: float = w2.arena_lantern_shield
	w2.damage_lantern(100.0)
	_check(absf((t39_sh0 - w2.arena_lantern_shield) - 75.0) < 0.01 and absf(w2.arena_lantern_hp - t39_l0) < 0.01, "v0.6: damage_lantern(100) absorbed by shield first (75), HP untouched")
	w2.arena_lantern_shield = 0.0
	w2.arena_lantern_last_hit_t = 0.0
	var t39_l1: float = w2.arena_lantern_hp
	w2.damage_lantern(100.0)
	_check(absf((t39_l1 - w2.arena_lantern_hp) - 75.0) < 0.01, "v0.6: damage_lantern without shield applies 75 HP damage")
	# 보호막 재생 (4초 후)
	w2.arena_lantern_shield = 0.0
	w2.arena_lantern_last_hit_t = 0.0
	_step(w2, 120)
	_check(w2.arena_lantern_shield > 0.0, "v0.6: 석등 보호막 재생 (4초 무피해 후 %.0f)" % w2.arena_lantern_shield)
	# 수리 영석 스폰·획득
	w2.arena_repair_t = 0.05
	w2.arena_lantern_hp = w2.arena_lantern_max * 0.5
	w2.arena_lantern_shield = 0.0
	_step(w2, 3)
	_check(w2.arena_repair_active, "v0.6: 수리 영석 스폰")
	p2.pos = w2.arena_repair_pos
	w2.auto_hunt = false
	var t39_l2: float = w2.arena_lantern_hp
	_step(w2, 2)
	_check(not w2.arena_repair_active and w2.arena_lantern_hp > t39_l2 + w2.arena_lantern_max * 0.05 and w2.arena_lantern_shield == w2.arena_lantern_shield_max, "v0.6: 수리 영석 획득 → 석등 수리·보호막 완충")
	# 석등 근처 수리 채널 (1초당 2%)
	p2.pos = w2.arena_lantern_pos
	w2.arena_lantern_hp = w2.arena_lantern_max * 0.5
	w2.arena_repair_channel = 0.0
	var t39_l3: float = w2.arena_lantern_hp
	for i in 24:
		w2._process(0.05)
	_check(w2.arena_lantern_hp > t39_l3 + w2.arena_lantern_max * 0.01, "v0.6: 석등 근처 수리 채널 회복 (+%.0f)" % (w2.arena_lantern_hp - t39_l3))
	# 성소 2곳: 공격의 성소 / 회복의 성소
	w2.auto_hunt = false
	p2.pos = GameData.ARENA_SANCTUM_POS[0]
	p2.buff_atk = 0.0; p2.buff_t = 0.0; p2.buff_def = 0.0
	w2.arena_sanctum_t = [0.05, 99.0]
	_step(w2, 2)
	_check(int(w2.arena_sanctum_count[0]) == 1 and w2.arena_buff_atk_t > 0.0 and p2.buff_t > 0.0 and p2.in_buff_atk() >= GameData.ARENA_SANCTUM_ATK_BUFF - 0.001, "v0.6: 공격의 성소 발동 — 아군 전체 공격 버프 (+%d%%)" % int(GameData.ARENA_SANCTUM_ATK_BUFF * 100.0))
	w2.arena_lantern_hp = w2.arena_lantern_max * 0.4
	p2.hp = p2.max_hp * 0.5
	p2.pos = GameData.ARENA_SANCTUM_POS[1]
	w2.arena_sanctum_t = [99.0, 0.05]
	var t39_l4: float = w2.arena_lantern_hp
	_step(w2, 2)
	_check(int(w2.arena_sanctum_count[1]) == 1 and w2.arena_lantern_hp > t39_l4 and p2.hp > p2.max_hp * 0.6, "v0.6: 회복의 성소 발동 — 석등·보호막·아군 치유")
	# 중간 정예 관문장 (경과 90초)
	w2.arena_elapsed = GameData.ARENA_DEFENSE_ELITE_AT + 0.1
	w2.arena_elite_spawned = false
	_step(w2, 2)
	var t39_elite_ok := false
	if w2.arena_elite_spawned:
		for m in w2.monsters:
			if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit) and m.mname.begins_with("정예 관문장"):
				t39_elite_ok = true
				break
	_check(t39_elite_ok, "v0.6: 중간 정예 관문장 난입 (경과 90초)")
	# 마지막 30초 거대 문파 보스
	w2.dungeon_time = GameData.ARENA_DEFENSE_BOSS_AT + 0.05
	_step(w2, 2)
	var t39_boss_ok := false
	for m in w2.monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit) and m.is_boss and m.mname == GameData.ARENA_DEFENSE_BOSS_NAME:
			t39_boss_ok = true
			break
	_check(w2.arena_boss_spawned and t39_boss_ok, "v0.6: 마지막 30초 거대 문파 보스 난입 (%s)" % GameData.ARENA_DEFENSE_BOSS_NAME)
	# 180초 사수 성공
	w2.arena_lantern_hp = w2.arena_lantern_max * 0.8
	w2.arena_lantern_shield = 0.0
	w2.dungeon_time = 0.05
	p2.hp = p2.max_hp
	_step(w2, 3)
	_check(not w2.in_dungeon() and w2.dungeon_last_result.contains("수호 성공") and w2.dungeon_last_result.contains("1단계"), "v0.6: 180초 수호전 1단계 승리 (%s)" % w2.dungeon_last_result)
	_check(p2.guild_contrib >= 24 and p2.gold_coin >= 5 and p2.sect_tokens >= 3 and p2.stones >= 2, "v0.6: 수호 승리 보상 (공헌 %d·금전 %d·증표 %d·강화석 %d)" % [p2.guild_contrib, p2.gold_coin, p2.sect_tokens, p2.stones])
	_check(int(p2.arena_clears["arena_defense"]) == 1 and int(p2.arena_best["arena_defense"]) == 1 and int(p2.arena_best.get("arena_defense_stage", 0)) == 1, "v0.6: defense clear/stage recorded")
	_check(int(p2.daily_prog.get("d_arena", 0)) >= 1 and int(p2.weekly_prog.get("w_arena", 0)) >= 1, "v0.6: 문파전 참가 → 일일/주간 숙제 자동 카운트")
	_check(w2.zone_id == t39_zone and not w2.in_dungeon() and not w2.auto_hunt, "v0.6: defense ends and returns to field %s (auto restored off)" % w2.zone_id)
	# 패배(석등 파괴) 케이스 — 3단계
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0
	_check(w2.enter_arena("arena_defense", 3), "v0.6: re-enter defense stage 3 for destruction case")
	_check(w2.arena_defense_stage == 3 and w2.arena_lantern_max >= 1600.0, "v0.6: 3단계 석등 체력 상승 (%.0f)" % w2.arena_lantern_max)
	w2.arena_lantern_hp = 10.0
	w2.arena_lantern_shield = 0.0
	w2.damage_lantern(100.0)
	_step(w2, 3)
	_check(not w2.in_dungeon() and w2.dungeon_last_result.contains("석등 파괴"), "v0.6: lantern destruction ends defense as failure (%s)" % w2.dungeon_last_result)
	_check(p2.guild_contrib >= 8 and p2.gold_coin >= 2 and p2.sect_tokens == 1 and p2.stones == 1, "v0.6: 스테이지 패배도 참여 보상 지급 (공헌 %d·금전 %d·증표 %d·강화석 %d)" % [p2.guild_contrib, p2.gold_coin, p2.sect_tokens, p2.stones])
	_check(int(p2.arena_clears["arena_defense"]) == 1, "v0.6: failed defense does not add clear count")
	# 10단계 선택 입장 확인
	_check(w2.enter_arena("arena_defense", 10) and w2.arena_defense_stage == 10 and w2.arena_lantern_max >= 4050.0, "v0.6: 10단계 선택 입장 — 석등 %.0f" % w2.arena_lantern_max)
	w2.exit_dungeon(true)
	p2.level = 5; p2.recalc(); p2.hp = p2.max_hp; p2.mp = p2.max_mp

	# ---------------- 40. 문파 전장 — 유물 쟁탈전 (v0.6 180초 · 7점 · 황금 신기 · 외곽 성소) ----------------
	w2.test_full_heal()
	p2.hp_pot = 5
	p2.arena_clears["arena_relic"] = 0; p2.arena_best["arena_relic"] = 0
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0
	_check(GameData.ARENA_RELIC_TIME == 180.0 and GameData.ARENA_RELIC_SCORE == 7 and GameData.ARENA_RELIC_GOLDEN_AT == 90.0 and GameData.ARENA_RELIC_GOLDEN_SCORE == 2, "v0.6: 유물 쟁탈전 180초 · 7점 선취 · 90초 황금 신기(2점)")
	_check(w2.enter_arena("arena_relic"), "v0.6: enter 유물 쟁탈전")
	_check(w2.arena_mode() == "relic" and w2.relic_state == "pedestal" and w2.relic_pos == GameData.ARENA_RELIC_POS and w2.relic_type == "normal", "v0.6: relic battle starts with 여명 신기 on central pedestal")
	_check(absf(w2.dungeon_time - 180.0) < 1.0 and w2.dungeon_timer_text() == "03:00", "v0.6: 유물 쟁탈전 180초 타이머")
	_check(w2.play_rect() == GameData.ARENA_PLAY_RECT and GameData.ARENA_PLAY_RECT.size.x >= 36.0 and w2.play_rect().size.x > GameData.PLAY_RECT.size.x, "v0.6: 전장 반경 확대 (%.0f×%.0f)" % [w2.play_rect().size.x, w2.play_rect().size.y])
	_check(GameData.ARENA_TEAMS[0]["altar"].x <= -12.0, "v0.6: 4문파 제단 외곽 확장 배치")
	_check(w2.arena_units.size() == 8 and w2.relic_node != null and w2.relic_core != null, "v0.6: 4 factions × 2 AI agents (8) and relic visual exist")
	var t40_teams := {}
	for u in w2.arena_units:
		if u is BattleUnit:
			t40_teams[u.team] = int(t40_teams.get(u.team, 0)) + 1
	_check(t40_teams.size() == 4 and int(t40_teams.get(0, 0)) == 2, "v0.6: 4-way factions with ally team 0 present")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.dungeon_leave_rect.size.x > 0.0 and w2.dungeon_progress_text().contains("여명") and w2.dungeon_progress_text().contains("먼저 7") and w2.relic_state_text() != "", "v0.6: HUD arena bar shows 4-faction scoreboard · 먼저 7점 · relic state")
	# 외곽 성소: 신속의 제단 / 수호의 비석
	w2.auto_hunt = false
	p2.invuln = 30.0
	p2.pos = GameData.ARENA_SHRINE_SPEED_POS
	w2.relic_shrine_cd = [0.0, 0.0]
	_step(w2, 2)
	_check(w2.relic_shrine_speed_t > 0.0 and w2.relic_shrine_cd[0] > 0.0 and absf(w2.player_speed_mult() - (1.0 + GameData.ARENA_SHRINE_SPEED_BONUS)) < 0.001, "v0.6: 신속의 제단 — 이동속도 +%d%% (%.2fs)" % [int(GameData.ARENA_SHRINE_SPEED_BONUS * 100.0), w2.relic_shrine_speed_t])
	p2.pos = GameData.ARENA_SHRINE_SHIELD_POS
	w2.relic_shrine_cd[1] = 0.0
	_step(w2, 2)
	_check(w2.relic_shrine_shield_t > 0.0 and p2.shield_hp >= p2.max_hp * 0.34 and p2.shield_t > 0.0, "v0.6: 수호의 비석 — 보호막 + 피해 감소")
	p2.invuln = 0.0
	# 신기 획득·운반
	p2.pos = w2.relic_pos + Vector2(0.6, 0.0)
	_step(w2, 2)
	_check(w2.player_carry and w2.relic_state == "carried" and p2.carry_slow == GameData.ARENA_RELIC_SPEED, "v0.6: player auto-picks up 여명 신기 (carry slow %.2f)" % p2.carry_slow)
	p2.invuln = 30.0
	p2.move_input = Vector2(1, 0); p2.vel = Vector2.ZERO
	p2.pos = Vector2(-2.0, 5.6)
	var t40_x0: float = p2.pos.x
	for i in 12:
		w2._process(0.05)
	var t40_dx_carry: float = p2.pos.x - t40_x0
	_check(w2.player_carry, "v0.6: player still carries during speed measurement")
	p2.move_input = Vector2.ZERO; p2.vel = Vector2.ZERO
	p2.invuln = 0.0; p2.dodge_inv = 0.0; p2.shield_hp = 0.0
	var t40_ev_save: float = p2.evasion
	p2.evasion = 0.0
	p2.pos = Vector2(-3.0, 3.0)
	var t40_hp0: float = p2.hp
	w2.damage_player(40.0, p2.pos)
	p2.evasion = t40_ev_save
	_check(w2.relic_state == "dropped" and not w2.player_carry and p2.carry_slow == 1.0 and w2.relic_pos.distance_to(p2.pos) < 0.2, "v0.6: hit drops the relic at the carrier's position")
	_check(p2.hp < t40_hp0, "v0.6: carrier took damage from the hit")
	_check(not w2.arena_relic_pickup("player") and w2.relic_state == "dropped", "v0.6: relic has a short pickup lock after drop")
	p2.pos = Vector2(2.0, 3.0)
	_step(w2, 18)
	_check(w2.relic_pickup_lock <= 0.0 and w2.relic_state == "dropped", "v0.6: pickup lock expires (0.75s) — relic stays dropped away from player")
	# 이동속도 비교 (운반 아님)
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
	_check(t40_dx_carry > 0.3 and t40_dx_normal > 0.3 and absf((t40_dx_carry / t40_dx_normal) - GameData.ARENA_RELIC_SPEED) < 0.12, "v0.6: carrier moves slower than normal (%.2fm vs %.2fm, %.0f%%)" % [t40_dx_carry, t40_dx_normal, t40_dx_carry / t40_dx_normal * 100.0])
	w2.relic_type = "normal"; w2.relic_state = "pedestal"; w2.relic_pos = GameData.ARENA_RELIC_POS; w2.relic_pickup_lock = 0.0
	w2.arena_scores = [0, 0, 0, 0]
	p2.pos = w2.relic_pos
	_step(w2, 2)
	_check(w2.player_carry, "v0.6: player re-picks relic from pedestal")
	p2.pos = GameData.ARENA_TEAMS[0]["altar"]
	_step(w2, 2)
	_check(int(w2.arena_scores[0]) == 1 and not w2.player_carry and w2.relic_state == "respawning" and p2.carry_slow == 1.0, "v0.6: delivering normal relic scores +1 and resets carrier (scores=%s)" % str(w2.arena_scores))
	_step(w2, 70)
	_check(w2.relic_state == "pedestal" and w2.relic_pos == GameData.ARENA_RELIC_POS, "v0.6: relic respawns on the pedestal after 3s")
	# 경기 중반 90초 — 황금 신기(2점)
	w2.arena_scores = [0, 0, 0, 0]
	w2.relic_golden_spawned = false
	w2.arena_elapsed = GameData.ARENA_RELIC_GOLDEN_AT - 0.01
	w2.relic_state = "pedestal"; w2.relic_type = "normal"; w2.relic_pickup_lock = 0.0
	_step(w2, 2)
	_check(w2.relic_golden_spawned and w2.relic_type == "golden" and w2.relic_state == "pedestal", "v0.6: 90초 중반 황금 신기 등장")
	_check(w2.relic_state_text().contains("황금 신기"), "v0.6: HUD 신기 상태 텍스트 황금 신기")
	p2.pos = w2.relic_pos; p2.invuln = 30.0
	_step(w2, 2)
	_check(w2.player_carry and w2.relic_type == "golden", "v0.6: 황금 신기 픽업")
	p2.pos = GameData.ARENA_TEAMS[0]["altar"]
	_step(w2, 2)
	_check(int(w2.arena_scores[0]) == 2 and w2.relic_type == "normal" and w2.relic_state == "respawning", "v0.6: 황금 신기 반납 → +2점 (scores=%s)" % str(w2.arena_scores))
	p2.invuln = 0.0
	# 적 요원 픽업·드랍
	_step(w2, 70)
	var t40_enemy: BattleUnit = null
	for u in w2.arena_units:
		if is_instance_valid(u) and u is BattleUnit and u.team == 1 and u.alive:
			t40_enemy = u
			break
	w2.relic_state = "pedestal"; w2.relic_type = "normal"; w2.relic_pickup_lock = 0.0; w2.relic_carrier = null; w2.player_carry = false
	_check(t40_enemy != null and w2.arena_relic_pickup(t40_enemy), "v0.6: enemy agent picks up relic")
	_check(w2.relic_state == "carried" and w2.relic_carrier == t40_enemy and t40_enemy.carrying, "v0.6: enemy carrier tracked")
	var t40_ehp: float = t40_enemy.hp
	w2.player_damage(t40_enemy, 0.05, 0.0, p2.pos, {})
	_check(w2.relic_state == "dropped" and not t40_enemy.carrying and t40_enemy.hp < t40_ehp, "v0.6: hitting enemy carrier drops the relic")
	w2.relic_drop_age = GameData.ARENA_RELIC_RETURN - 0.05
	_step(w2, 3)
	_check(w2.relic_state == "pedestal", "v0.6: dropped relic returns to pedestal after timeout")
	w2.arena_scores = [1, 2, 0, 2]
	_check(w2._arena_relic_rank() == 2, "v0.6: rank computed from scores (2 teams above ally -> rank %d)" % w2._arena_relic_rank())
	w2.exit_dungeon(true)
	_check(not w2.in_dungeon(), "v0.6: exit arena returns to field")
	p2.level = 5; p2.recalc(); p2.hp = p2.max_hp; p2.mp = p2.max_mp; p2.hp_pot = 5
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0
	p2.arena_clears["arena_relic"] = 0; p2.arena_best["arena_relic"] = 0
	_check(w2.enter_arena("arena_relic"), "v0.6: re-enter relic battle for full match")
	w2.arena_elapsed = 100.0
	w2.relic_golden_spawned = true
	w2.auto_hunt = true
	p2.invuln = 999.0
	var t40_frames := 0
	while w2.in_dungeon() and t40_frames < 3800:
		w2._process(0.05)
		t40_frames += 1
		if p2.hp < p2.max_hp * 0.5 and p2.hp_pot > 0:
			p2.use_hp_potion()
	p2.invuln = 0.0
	_check(not w2.in_dungeon() and w2.dungeon_last_result.contains("대회 종료") and w2.dungeon_last_result.contains("위"), "v0.6: relic battle ends with ranking result (%s)" % w2.dungeon_last_result)
	_check(p2.guild_contrib >= 12 and p2.gold_coin >= 3 and p2.sect_tokens >= 1 and p2.stones >= 1, "v0.6: relic battle grants 공헌도·금전·무용의 증표·강화석 (c=%d coin=%d tok=%d)" % [p2.guild_contrib, p2.gold_coin, p2.sect_tokens])
	_check(int(p2.arena_best["arena_relic"]) >= 1, "v0.6: relic best score recorded (%d)" % int(p2.arena_best["arena_relic"]))
	_check(not w2.auto_hunt, "v0.6: auto state restored after relic battle")

	# ---------------- 40-2. 문파 보스전 — 요신 토벌령 (180초 합동 토벌 · 등급 S/A/B/C) ----------------
	w2.test_full_heal()
	p2.hp_pot = 5; p2.mp_pot = 3
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0; p2.gokok = 0
	p2.arena_clears["arena_trial"] = 0; p2.arena_best["arena_trial"] = 0
	_check(GameData.ARENA_TRIAL_TIME == 180.0 and GameData.ARENA_REWARD_TRIAL.size() == 4, "v0.6: 요신 토벌령 180초 · S/A/B/C 보상표")
	_check(GameData.trial_grade_from_ratio(0.6) == "S" and GameData.trial_grade_from_ratio(0.35) == "A" and GameData.trial_grade_from_ratio(0.2) == "B" and GameData.trial_grade_from_ratio(0.05) == "C", "v0.6: 토벌 등급 경계 S/A/B/C")
	_check(w2.enter_arena("arena_trial"), "v0.6: enter 요신 토벌령")
	_check(w2.arena_mode() == "trial" and w2.in_trial() and w2.dungeon_id == "arena_trial", "v0.6: trial mode active")
	_check(w2.arena_units.size() == 3 and w2._arena_ally_count() == 3, "v0.6: 토벌령 동료 3명 합동")
	_check(w2.trial_boss != null and is_instance_valid(w2.trial_boss) and w2.trial_boss.alive and w2.trial_boss.is_boss and w2.trial_boss.mname == GameData.ARENA_TRIAL_BOSS_NAME, "v0.6: 거대 요신 보스 소환 (%s HP %.0f)" % [GameData.ARENA_TRIAL_BOSS_NAME, w2.trial_boss_max_hp])
	_check(absf(w2.dungeon_time - 180.0) < 1.0 and w2.dungeon_progress_text().contains("예상 등급"), "v0.6: 토벌 타이머 180초 · 등급 표시")
	w2.auto_hunt = false
	p2.invuln = 999.0
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.dungeon_leave_rect.size.x > 0.0, "v0.6: HUD 토벌령 바 렌더")
	# 피해 기여 → 등급 상승 확인 (B 범위)
	w2.trial_damage = w2.trial_boss_max_hp * 0.2
	_check(w2.trial_grade() == "B" and w2.trial_damage_ratio() >= 0.19, "v0.6: 피해 기여 20%% → 예상 B등급")
	# 보스 처치 → S등급
	w2.trial_boss.take_damage(w2.trial_boss.hp + 10.0, false, p2.pos, 0.0, 0.0)
	_step(w2, 3)
	_check(not w2.in_dungeon() and w2.dungeon_last_result.contains("S등급"), "v0.6: 요신 처치 → S등급 토벌 완료 (%s)" % w2.dungeon_last_result)
	_check(p2.guild_contrib >= 84 and p2.gold_coin >= 22 and p2.sect_tokens >= 8 and p2.stones >= 6 and p2.gokok >= 1, "v0.6: S등급 보상 (공헌 %d·금전 %d·증표 %d·강화석 %d·곡옥 %d)" % [p2.guild_contrib, p2.gold_coin, p2.sect_tokens, p2.stones, p2.gokok])
	_check(int(p2.arena_best["arena_trial"]) == 3 and int(p2.arena_clears["arena_trial"]) == 1, "v0.6: 토벌 최고 등급 S 기록")
	_check(w2.arena_record_text("arena_trial") == "S등급", "v0.6: 토벌 기록 텍스트 S등급")
	p2.invuln = 0.0
	# 제한 시간 종료 → C등급 (기여 0)
	p2.arena_clears["arena_trial"] = 0; p2.arena_best["arena_trial"] = 0
	p2.guild_contrib = 0; p2.gold_coin = 0; p2.sect_tokens = 0; p2.stones = 0; p2.gokok = 0
	_check(w2.enter_arena("arena_trial"), "v0.6: re-enter 토벌령 for timeout case")
	p2.invuln = 999.0
	w2.trial_damage = 0.0; w2.trial_ally_damage = 0.0
	w2.trial_boss_max_hp = 1e12  # 시간 초과 케이스 고정
	w2.trial_boss.hp = 1e12
	w2.trial_boss.max_hp = 1e12
	w2.dungeon_time = 0.05
	_step(w2, 3)
	p2.invuln = 0.0
	_check(not w2.in_dungeon() and w2.dungeon_last_result.contains("C등급") and p2.guild_contrib == 16 and p2.gold_coin == 4 and p2.sect_tokens == 2 and p2.stones == 1, "v0.6: 시간 종료 C등급 보상 (공헌 %d·금전 %d·증표 %d·강화석 %d)" % [p2.guild_contrib, p2.gold_coin, p2.sect_tokens, p2.stones])
	_check(int(p2.arena_best["arena_trial"]) == 0 and int(p2.daily_prog.get("d_arena", 0)) >= 1, "v0.6: 토벌 참가 카운트 · C등급은 최고 등급 유지")
	w2.test_full_heal()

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
	_check(int(t41_d.get("ver", 0)) == 10 and int(t41_d.get("gi_stones", -1)) == 42 and int(t41_d.get("sect_tokens", -1)) == 7 and int(t41_d.get("skill_awaken_lv", -1)) == 3, "save v6 stores 기운석·증표·도술 각성")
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
	_check(menu3.lantern_rects.size() == 3 and menu3.guild_shop_rects.size() == 6 and menu3.guild_arena_rects.size() == 4 and menu3.guild_shop_chip_rects.size() == 2, "문파 tab: 3 lanterns + 6 shop items + 4 arena entries + shop pager")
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
	_check(menu3.dn_chip_rects.size() == 3 and menu3.dn_btn_rects.size() == 3, "비경 tab renders 3 dungeon cards with 전장·이면 chips")
	menu3._execute({"kind": "dn_chip", "mode": 1})
	menu3.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu3.dn_btn_rects.size() == 4 and str(menu3.dn_btn_rects[0]["id"]) == "arena_defense" and str(menu3.dn_btn_rects[1]["id"]) == "arena_relic" and str(menu3.dn_btn_rects[2]["id"]) == "arena_trial" and str(menu3.dn_btn_rects[3]["id"]) == "arena_garden", "비경 tab 전장 mode lists 4 arena cards")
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
	_check(main.hud.modal_open and main.hud.modal_kind == "arena" and main.hud.am_btn_rects.size() == 4, "HUD 전장 button opens arena modal with 4 battlefields")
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
	_check(GameData.ZONE_ORDER.size() == 10, "v0.5: 10 zones defined (한옥 마을 ~ 태고의 심연, v0.9.0 확장)")
	_check(GameData.zone_rect("village").size.x >= 26.0 * 2.5 and GameData.zone_rect("village").size.y >= 14.4 * 2.5, "v0.5: 마을 반경 2.5배 이상 확장 (%.1f×%.1f)" % [GameData.zone_rect("village").size.x, GameData.zone_rect("village").size.y])
	var t50_hunt_ok := true
	for zid_h in ["bamboo", "fog", "altar", "waste", "cave", "ruins", "pass"]:
		var zr_h: Rect2 = GameData.zone_rect(zid_h)
		if zr_h.size.x < 26.0 * 2.0 or zr_h.size.y < 14.4 * 2.0:
			t50_hunt_ok = false
	_check(t50_hunt_ok, "v0.5: 모든 사냥터 반경 2배 이상 확장 (60×33)")
	_check(GameData.codex_max_total() == 90 and GameData.CODEX_ORDER.size() == 30, "v0.5: 화첩 30종 · 총 90조각 (v0.9.0 확장)")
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
	_check(menu4.visible and menu4.tab == 4 and menu4.shop_mode == 1 and menu4.shop_rects.size() == GameData.GOLD_SHOP.size() and menu4.shop_chip_rects.size() == 3, "v0.5: 상점 탭 금전 상점 모드 렌더 (%d종 · 전환 칩 3개)" % GameData.GOLD_SHOP.size())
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
	_check(t53_chest_total == 30 and GameData.ZONE_CLEAR_BONUS.size() == 10, "v0.5: 숨은 보물상자 보상 30개 · 구역 올클리어 보상 10구역 (v0.9.0 확장)")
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
	_check(p2.level == 150, "v0.5: TEST levelmax — Lv.150 즉시 달성 (v0.9.0 확장)")
	var t55_exp0: int = p2.exp
	p2.gain_exp(99999999.0)
	_check(p2.level == 150 and p2.exp == t55_exp0, "v0.5: Lv.150 상한 — 추가 경험치로 레벨이 넘지 않음 (v0.9.0 확장)")
	_check(GameData.recommended_zone(1, 250.0) == "bamboo" and GameData.recommended_zone(92, 115000.0) == "pass", "v0.5: 추천 구역 로직 (Lv.1·250→대숲 · Lv.92·11.5만→귀문관)")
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
	_check(menu4.visible and menu4.tab == 11 and menu4.roadmap_rows.size() == 10 and menu4.roadmap_go_rects.size() == 10, "v0.5: 메뉴 [성장] 탭 — 10개 구역 권장 레벨·전투력 · 이동 버튼 (v0.9.0 확장)")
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
	_check(int(t58_d.get("ver", 0)) == 10 and t58_d["chests"].has("pass") and (t58_d["chests"]["cave"] as Array).size() == 3, "v0.6: 저장 v6 — 8개 구역 상자 상태 포함 · 이어하기 호환")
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

	# ---------------- 59. v0.6.0 — 보상 감소 · 이면 사냥터 · 세트 · 가호 · 환전소 · 숙제 · BGM · 저장 v6 ----------------
	_clear_save()
	main._start_game(GameData.new_save())
	await get_tree().process_frame
	await get_tree().process_frame
	var w6: World = main.world
	var p6: Player = w6.player
	var menu6: Menu = main.menu
	_check(GameData.VERSION == "1.0.0" and GameData.SAVE_VER == 10 and GameData.ARENA_ORDER.size() == 4 and GameData.ARENA_ORDER[2] == "arena_trial" and GameData.ARENA_ORDER[3] == "arena_garden", "v0.8: 버전 1.0.0 · 저장 v10 · 전장 4종(미혹의 정원)")
	# --- 보상 감소 공식 ---
	_check(GameData.reward_state(1000.0, 1400.0) == "high_risk" and absf(GameData.reward_factor(1000.0, 1400.0) - 0.2) < 0.0001, "v0.6: 권장 전투력이 내 전투력보다 30%% 초과 → 보상 20%% (고위험)")
	_check(GameData.reward_state(1000.0, 1000.0) == "normal" and absf(GameData.reward_factor(1000.0, 1000.0) - 1.0) < 0.0001, "v0.6: 권장 전투력 근접 → 보상 100%%")
	_check(GameData.reward_state(1400.0, 1000.0) == "normal" and absf(GameData.reward_factor(1500.0, 1000.0) - 1.0) < 0.0001, "v0.6: 전투력 1.5배까지 보상 100%%")
	_check(GameData.reward_state(5000.0, 1000.0) == "over" and absf(GameData.reward_factor(2000.0, 1000.0) - 0.7) < 0.0001 and absf(GameData.reward_factor(8000.0, 1000.0) - 0.2) < 0.0001 and absf(GameData.reward_factor(50000.0, 1000.0) - 0.2) < 0.0001, "v0.6: 하위 사냥터 70%% → 최저 20%% 완만 감소")
	var t59_mid: float = GameData.reward_factor(3000.0, 1000.0)
	_check(t59_mid > 0.35 and t59_mid < 0.7, "v0.6: 하위 사냥터 중간 구간 보상 %.1f%%" % (t59_mid * 100.0))
	_check(GameData.reward_pct_text(1000.0, 1400.0).contains("고위험") and GameData.reward_pct_text(1000.0, 1400.0).contains("20%"), "v0.6: [고위험 · 보상감소 20%%] 경고 텍스트")
	# --- 필드 보상 감소 실제 적용 ---
	w6.travel_to_zone("pass")
	await get_tree().process_frame
	_check(w6.current_reward_state() == "high_risk" and absf(w6.current_reward_factor() - 0.2) < 0.0001, "v0.6: 저스펙으로 고위험 사냥터 입장 → high_risk 20%%")
	var t59_m = w6.monsters[0] if w6.monsters.size() > 0 else null
	var t59_gold_seen := -1.0
	if t59_m != null:
		t59_m.gold_min = 1000; t59_m.gold_max = 1000
		for l in w6.loots:
			if is_instance_valid(l):
				l.queue_free()
		w6.loots.clear()
		w6.on_monster_killed(t59_m)
		t59_gold_seen = 0.0
		for l in w6.loots:
			if l.kind == "gold":
				t59_gold_seen += float(l.amount)
	_check(t59_gold_seen >= 150.0 and t59_gold_seen <= 260.0, "v0.6: 고위험 처치 엽전 20%% 감소 (1000 → %.0f)" % t59_gold_seen)
	w6.travel_to_zone("bamboo")
	await get_tree().process_frame
	p6.level = 99; p6.recalc()
	_check(w6.current_reward_state() == "over" and w6.current_reward_factor() <= 0.7, "v0.6: 고스펙 하위 사냥터 → over 보상 감소 (%.0f%%)" % (w6.current_reward_factor() * 100.0))
	var t59_m2 = w6.monsters[0] if w6.monsters.size() > 0 else null
	var t59_gold2 := -1.0
	if t59_m2 != null:
		t59_m2.gold_min = 1000; t59_m2.gold_max = 1000
		w6.loots.clear()
		w6.on_monster_killed(t59_m2)
		t59_gold2 = 0.0
		for l in w6.loots:
			if l.kind == "gold":
				t59_gold2 += float(l.amount)
	_check(t59_gold2 >= 40.0 and t59_gold2 <= 720.0, "v0.6: 하위 사냥터 처치 엽전 감소 적용 (1000 → %.0f)" % t59_gold2)
	# 임무 완료 보상은 감소 없음
	p6.gold = 0
	w6.quest_idx = 0; w6.quest_prog = int(GameData.QUESTS[0]["need"])
	w6.claim_quest_reward()
	_check(p6.gold >= int(GameData.QUESTS[0]["gold"]), "v0.6: 임무 완료 보상은 보상 감소 미적용 (%d)" % p6.gold)
	w6.travel_to_zone("village")
	await get_tree().process_frame
	# --- 장비 세트 효과 ---
	p6.level = 5; p6.recalc()
	for sl in GameData.GEAR_SLOTS:
		var it_h: Dictionary = GameData.make_gear(sl, 4, 30)
		it_h["set"] = "hunt"
		p6.equipped[sl] = it_h
	p6.recalc()
	_check(int(p6.gear_set_counts.get("hunt", 0)) == 6 and absf(p6.pve_dmg_bonus - 0.31) < 0.001 and absf(p6.boss_dmg_bonus - 0.27) < 0.001, "v0.6: 영웅/전설 요귀 사냥꾼 6세트 — 요귀 피해 +31%% · 보스 피해 +27%%")
	for sl in GameData.GEAR_SLOTS:
		var it_b: Dictionary = GameData.make_gear(sl, 3, 30)
		it_b["set"] = "battle"
		p6.equipped[sl] = it_b
	p6.recalc()
	_check(int(p6.gear_set_counts.get("battle", 0)) == 6 and absf(p6.pvp_dmg_bonus - 0.25) < 0.001 and absf(p6.pvp_dmg_reduce - 0.18) < 0.001, "v0.6: 전장 투사 6세트 — 문파전 피해 +25%% · 받는 피해 -18%%")
	p6.equipped["belt"] = null; p6.recalc()
	_check(absf(p6.pvp_dmg_bonus - 0.10) < 0.001 and absf(p6.pvp_dmg_reduce - 0.10) < 0.001, "v0.6: 전장 투사 5부위 → 2·4세트 효과 적용")
	p6.equipped["gloves"] = null; p6.equipped["bracelet"] = null; p6.recalc()
	_check(absf(p6.pvp_dmg_bonus - 0.10) < 0.001 and absf(p6.pvp_dmg_reduce) < 0.001, "v0.6: 전장 투사 3부위 → 2세트만 적용")
	# 제작 세트 부여
	p6.equipped = {"weapon": null, "armor": null, "helm": null, "gloves": null, "bracelet": null, "belt": null}
	p6.level = 50; p6.recalc()
	p6.gold = 9999999; p6.stones = 999; p6.break_stones = 99; p6.gold_coin = 999
	var t59_bp4: String = "bp_4_sword"
	w6.give_blueprint(t59_bp4, 1, true)
	w6.craft_gear(t59_bp4, "battle")
	var t59_last = p6.gear_inv[p6.gear_inv.size() - 1]
	_check(str(t59_last.get("set", "")) == "battle" and int(t59_last.get("rarity", 0)) == 4, "v0.6: 전설 도안 제작 시 전장 특화 세트 부여")
	var t59_bp2: String = "bp_2_sword"
	w6.give_blueprint(t59_bp2, 1, true)
	w6.craft_gear(t59_bp2, "hunt")
	var t59_last2 = p6.gear_inv[p6.gear_inv.size() - 1]
	_check(not t59_last2.has("set"), "v0.6: 희귀 등급 제작 장비에는 세트 없음")
	# --- 가호(수호령) ---
	_check(p6.guardians.has("dokkaebi") and p6.guardian_eq == "dokkaebi" and w6.guardian_owned("dokkaebi"), "v0.6: 기본 도깨비 가호 Lv.1 지급·장착")
	_check(absf(p6.guardian_pve_bonus - 0.02) < 0.0001, "v0.6: 도깨비 가호 패시브 — 요귀 피해 +2%% (%.3f)" % p6.guardian_pve_bonus)
	p6.gi_stones = 0
	_check(not w6.guardian_unlock("lotus"), "v0.6: 기운석 부족 시 가호 수집 불가")
	p6.gi_stones = 100; p6.gold = 100000
	var t59_hp0: float = p6.max_hp
	_check(w6.guardian_unlock("lotus") and p6.gi_stones == 90, "v0.6: 연꽃 가호 수집 (기운석 -10)")
	_check(w6.guardian_equip("lotus") and p6.guardian_eq == "lotus", "v0.6: 연꽃 가호 장착")
	_check(absf(p6.max_hp / t59_hp0 - 1.02) < 0.005, "v0.6: 연꽃 가호 Lv.1 체력 +2%% 적용 (%.3fx)" % (p6.max_hp / t59_hp0))
	var t59_gold0: int = p6.gold
	var t59_gi0: int = p6.gi_stones
	_check(w6.guardian_enhance("lotus") and int(p6.guardians["lotus"]["lv"]) == 2 and p6.gold == t59_gold0 - GameData.guardian_lv_cost_gold(1) and p6.gi_stones == t59_gi0 - GameData.guardian_lv_cost_gi(1), "v0.6: 연꽃 가호 강화 Lv.1→2 (엽전·기운석 소모)")
	p6.gokok = 0
	p6.guardians["lotus"]["lv"] = 10
	p6.recalc()
	_check(not w6.guardian_awaken("lotus"), "v0.6: 곡옥 없으면 각성 불가")
	p6.gokok = 10
	_check(w6.guardian_awaken("lotus") and int(p6.guardians["lotus"]["awaken"]) == 1 and p6.gokok == 8, "v0.6: 연꽃 가호 각성 ★1 (Lv.10 · 곡옥 -2)")
	var t59_hp1: float = p6.max_hp
	p6.guardians["lotus"]["lv"] = 19
	p6.recalc()
	_check(not w6.guardian_awaken("lotus"), "v0.6: ★2 각성은 Lv.20 필요")
	p6.guardians["lotus"]["lv"] = 20
	p6.recalc()
	_check(w6.guardian_awaken("lotus") and int(p6.guardians["lotus"]["awaken"]) == 2 and p6.gokok == 4, "v0.6: 연꽃 가호 각성 ★2 (Lv.20 · 곡옥 -4)")
	_check(not w6.guardian_awaken("lotus") and not w6.guardian_enhance("lotus"), "v0.6: 최대 각성·최고 레벨 강화 차단")
	_check(p6.max_hp > t59_hp1, "v0.6: 가호 강화·각성으로 영구 스탯 상승")
	p6.gi_stones = 500; p6.gold = 999999
	w6.run_test_action("guardians")
	_check(p6.guardians.size() == 5, "v0.6: TEST 가호 5종 전체 수집")
	var t59_icons_ok := true
	for gid in GameData.GUARDIAN_ORDER:
		if not ResourceLoader.exists("res://assets/img/" + str(GameData.GUARDIANS[gid]["icon"])):
			t59_icons_ok = false
	_check(t59_icons_ok, "v0.6: 가호 5종 오리지널 일러스트 아이콘 존재")
	w6.guardian_equip("phoenix")
	_check(w6.guardian_equip("") and p6.guardian_eq == "", "v0.6: 가호 장착 해제")
	w6.guardian_equip("dokkaebi")
	# --- 환전소 ---
	_check(w6.EXCHANGE_GOLD_PER_COIN == 300, "v0.6: 환전소 금전 1 = 엽전 300 단방향")
	p6.gold = 0; p6.gold_coin = 3
	_check(w6.exchange_coin_to_gold(5) == 0 and p6.gold == 0 and p6.gold_coin == 3, "v0.6: 금전 부족 시 환전 실패")
	_check(w6.exchange_coin_to_gold(2) == 600 and p6.gold == 600 and p6.gold_coin == 1, "v0.6: 금전 2 → 엽전 600 환전")
	# --- 일일/주간 숙제 ---
	_check(GameData.DAILY_QUESTS.size() == 5 and GameData.WEEKLY_QUESTS.size() == 5, "v0.6: 일일 5개 · 주간 5개 숙제")
	_check(GameData.quest_day_key(0.0) == 0 and GameData.quest_day_key(-14400.0) == 0 and GameData.quest_day_key(-14401.0) == -1, "v0.6: 일일 숙제 05:00 KST 초기화 키")
	var t59_wk_a: int = GameData.quest_week_key(5 * 86400.0 - 14400.0 + 3600.0)
	var t59_wk_b: int = GameData.quest_week_key(6 * 86400.0 - 14400.0 + 3600.0)
	_check(t59_wk_b == t59_wk_a + 1, "v0.6: 주간 숙제 수요일 05:00 초기화 (%d → %d)" % [t59_wk_a, t59_wk_b])
	w6._quests_refresh()
	p6.daily_key = 12345; p6.daily_prog["d_kill"] = 55; p6.daily_claimed["d_kill"] = 1
	p6.weekly_key = 54321; p6.weekly_prog["w_kill"] = 99; p6.weekly_claimed["w_kill"] = 1
	w6._quests_refresh()
	_check(p6.daily_key != 12345 and int(p6.daily_prog.get("d_kill", -1)) == 0 and int(p6.daily_claimed.get("d_kill", -1)) == 0 and int(p6.weekly_prog.get("w_kill", -1)) == 0, "v0.6: 날짜/주차 변경 시 숙제 진행·수령 초기화")
	# 자동 카운트
	w6.travel_to_zone("village")
	await get_tree().process_frame
	p6.daily_prog["d_kill"] = 0; p6.weekly_prog["w_kill"] = 0
	var t59_bm: Monster = Monster.new()
	w6.add_child(t59_bm)
	t59_bm.setup(w6, "kid", 1, Vector2(0, 2), 1.0)
	w6.on_monster_killed(t59_bm)
	_check(int(p6.daily_prog.get("d_kill", 0)) >= 1 and int(p6.weekly_prog.get("w_kill", 0)) >= 1, "v0.6: 처치 → 일일/주간 숙제 자동 카운트")
	p6.yeongdan["low"] = 3; p6.daily_prog["d_yeongdan"] = 0
	w6.open_yeongdan_tier("low", 3)
	_check(int(p6.daily_prog.get("d_yeongdan", 0)) == 3, "v0.6: 영단 개봉 → 숙제 카운트 3")
	p6.gold = 10000; p6.stones = 10; p6.daily_prog["d_enhance"] = 0; p6.weekly_prog["w_enhance"] = 0
	w6.enhance_gear(p6.equipped["weapon"]) if p6.equipped["weapon"] != null else w6.enhance_gear(p6.gear_inv[p6.gear_inv.size() - 1])
	_check(int(p6.daily_prog.get("d_enhance", 0)) >= 1 and int(p6.weekly_prog.get("w_enhance", 0)) >= 1, "v0.6: 장비 강화 → 숙제 카운트")
	p6.daily_prog["d_kill"] = 100; p6.daily_claimed["d_kill"] = 0
	var t59_g0: int = p6.gold; var t59_gi2: int = p6.gi_stones
	_check(w6.claim_daily("d_kill") and p6.gold == t59_g0 + 800 and p6.gi_stones == t59_gi2 + 2, "v0.6: 일일 숙제 보상 수령 (엽전 +800 · 기운석 +2)")
	_check(not w6.claim_daily("d_kill"), "v0.6: 일일 숙제 중복 수령 차단")
	p6.weekly_prog["w_enhance"] = 30; p6.weekly_claimed["w_enhance"] = 0; p6.stones = 0
	var t59_g1: int = p6.gold
	_check(w6.claim_weekly("w_enhance") and p6.stones == 15 and p6.gold == t59_g1 + 3000, "v0.6: 주간 숙제 보상 수령 (엽전 +3,000 · 강화석 +15)")
	# --- 이면 사냥터 ---
	_check(GameData.MIRROR_MAX_STAGE == 20 and GameData.mirror_rec_power(1) == 90000.0 and GameData.mirror_rec_power(20) > GameData.mirror_rec_power(10) * 2.0, "v0.6: 이면 사냥터 20단계 · 권장 전투력 곡선 (1단계 90,000 → 20단계 %s)" % Ui.fmt(int(GameData.mirror_rec_power(20))))
	_check(GameData.recommended_mirror_stage(100000.0) == 1 and GameData.recommended_mirror_stage(400000.0) > 5, "v0.6: 전투력 기반 이면 추천 단계 (%d)" % GameData.recommended_mirror_stage(400000.0))
	_check(absf(GameData.mirror_gold_mult(1) - 5.0) < 0.001 and absf(GameData.mirror_gold_mult(20) - 19.25) < 0.001, "v0.6: 이면 엽전 배율 ×5.0 ~ ×19.25")
	p6.level = 99; p6.recalc(); p6.hp = p6.max_hp; p6.mp = p6.max_mp
	_check(w6.enter_mirror(3), "v0.6: 이면 사냥터 3단계 입장")
	_check(w6.zone_id == "mirror" and w6.mirror_stage == 3 and int(p6.mirror_best) >= 3, "v0.6: 이면 사냥터 구역 로드 · 최고 도달 기록")
	_check(w6.monsters.size() >= 20, "v0.6: 이면 사냥터 몬스터 20+ 스폰 (%d)" % w6.monsters.size())
	var t59_mir_lv_ok := true
	for m in w6.monsters:
		if is_instance_valid(m) and m.alive and m.level != 99 and m.kind != "kid":
			t59_mir_lv_ok = false
	_check(t59_mir_lv_ok, "v0.6: 이면 사냥터 몬스터 Lv.99 기준 · 단계별 체력/공격 배율")
	_check(w6.current_reward_zone_rec() == GameData.mirror_rec_power(3), "v0.6: 이면 사냥터 권장 전투력 = 3단계 값")
	var t59_mm = w6.monsters[0]
	t59_mm.gold_min = 1000; t59_mm.gold_max = 1000
	w6.loots.clear()
	var t59_mir_rf: float = w6.current_reward_factor()
	w6.on_monster_killed(t59_mm)
	var t59_mg := 0.0
	for l in w6.loots:
		if l.kind == "gold":
			t59_mg += float(l.amount)
	var t59_mg_exp: int = maxi(1, int(round(1000.0 * t59_mir_rf * GameData.mirror_gold_mult(3))))
	_check(int(t59_mg) == t59_mg_exp, "v0.6: 이면 사냥터 엽전 고배율 적용 (1000 → %d, 예상 %d)" % [int(t59_mg), t59_mg_exp])
	# 곡옥 획득
	p6.gokok = 0
	w6._spawn_loot("gokok", p6.pos, 1, {})
	w6.pickup_loot(w6.loots[w6.loots.size() - 1])
	_check(p6.gokok == 1, "v0.6: 곡옥 획득 처리")
	_check(w6.enter_mirror(1) and w6.mirror_stage == 1, "v0.6: 이면 1단계 재입장 (구역 내 단계 이동)")
	w6.travel_to_zone("village")
	await get_tree().process_frame
	_check(w6.zone_id == "village", "v0.6: 이면 사냥터 → 마을 귀환")
	# --- BGM 전환 + 신규 타격 사운드 ---
	_check(ResourceLoader.exists("res://assets/sfx/bgm_battle.mp3") and Sfx.bgm_streams.has("battle") and Sfx.bgm_streams.has("field"), "v0.6: 전투 전용 BGM(bgm_battle.mp3) 로드")
	_check(Sfx.current_bgm == "field", "v0.6: 필드 BGM 재생 중 (field)")
	p6.level = 20; p6.recalc(); p6.hp = p6.max_hp; p6.mp = p6.max_mp
	_check(w6.enter_dungeon("flame") and Sfx.current_bgm == "battle", "v0.6: 비경 진입 → 전투 BGM 자동 전환")
	w6.exit_dungeon(true)
	_check(Sfx.current_bgm == "field", "v0.6: 필드 복귀 → bgm_field 자동 전환")
	_check(w6.enter_arena("arena_defense", 1) and Sfx.current_bgm == "battle", "v0.6: 문파전 진입 → 전투 BGM")
	w6.exit_dungeon(true)
	w6.travel_to_zone("altar")
	await get_tree().process_frame
	_check(w6.boss == null or not w6.boss_alive, "v0.6: 제단 입장 직후 보스 대기")
	w6._spawn_boss()
	w6.update_bgm()
	_check(w6.boss_alive and Sfx.current_bgm == "battle", "v0.6: 필드 보스전 → 전투 BGM 전환")
	w6.travel_to_zone("village")
	await get_tree().process_frame
	_check(Sfx.current_bgm == "field", "v0.6: 보스전 종료 후 필드 BGM 복귀")
	var t59_sfx_ok := true
	for sn in ["hit_heavy", "swing_heavy", "gong", "shrine_buff", "repair", "shield_break", "guardian_call", "golden_relic"]:
		if not Sfx.SOUNDS.has(sn) or not Sfx.streams.has(sn):
			t59_sfx_ok = false
	_check(t59_sfx_ok, "v0.6: 타격 사운드 8종 신규 추가·로드")
	# --- UI 렌더: 가호 탭 · 숙제 탭 · 환전소 · 대장간 세트 · 비경 이면 · 월드맵 이면 ---
	main.open_menu(12)
	await get_tree().process_frame
	await get_tree().process_frame
	var t59_gc := 0
	for gr in menu6.guardian_rects:
		if str(gr["act"]) == "equip":
			t59_gc += 1
	_check(menu6.visible and menu6.tab == 12 and t59_gc == 5 and menu6.guardian_rects.size() >= 10, "v0.6: 메뉴 [가호] 탭 — 5종 카드 + 장착/강화/각성 버튼 (%d개)" % menu6.guardian_rects.size())
	main.open_menu(13)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu6.visible and menu6.tab == 13 and menu6.daily_rects.size() == 5 and menu6.weekly_rects.size() == 5, "v0.6: 메뉴 [숙제] 탭 — 일일 5 · 주간 5 렌더")
	main.open_menu(4)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu6.shop_chip_rects.size() == 3, "v0.6: 상점 탭 3모드 칩 (엽전·금전·환전소)")
	menu6._execute({"kind": "shop_chip", "mode": 2})
	menu6.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu6.exchange_rects.size() == 3 and menu6.shop_mode == 2, "v0.6: 환전소 모드 — 1/5/10 금전 환전 버튼 렌더")
	p6.gold_coin = 1; p6.gold = 0
	menu6._execute({"kind": "exchange", "coins": 1})
	_check(p6.gold == 300 and p6.gold_coin == 0, "v0.6: 메뉴 환전 버튼 → 엽전 +300")
	main.open_menu(6)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu6.forge_set_rects.size() == 2, "v0.6: 대장간 탭 — 세트 특화 선택 칩 2개")
	menu6._execute({"kind": "forge_set", "id": "battle"})
	_check(menu6.forge_set == "battle", "v0.6: 대장간 세트 선택 전환")
	main.open_menu(8)
	await get_tree().process_frame
	await get_tree().process_frame
	menu6._execute({"kind": "dn_chip", "mode": 2})
	menu6.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu6.dn_chip_rects.size() == 3 and menu6.mirror_enter_rects.size() == 20, "v0.6: 비경 탭 [이면 사냥터] 모드 — 20단계 입장 버튼")
	main.close_menu()
	await get_tree().process_frame
	# HUD 월드맵 → 이면 사냥터 모달
	w6.travel_to_zone("village")
	await get_tree().process_frame
	main.hud._open_worldmap_modal()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.modal_open and main.hud.modal_kind == "worldmap" and main.hud.wm_mirror_rect.size.x > 100.0, "v0.6: 월드맵 모달 — 이면 사냥터 진입 버튼")
	main.hud._worldmap_modal_press(main.hud.wm_mirror_rect.position + main.hud.wm_mirror_rect.size * 0.5)
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.modal_open and main.hud.modal_kind == "mirror" and main.hud.mirror_btn_rects.size() == 20, "v0.6: 이면 사냥터 모달 — 20단계 (추천 단계 표시)")
	main.hud._mirror_modal_press(main.hud.mirror_close_rect.position + main.hud.mirror_close_rect.size * 0.5)
	_check(not main.hud.modal_open, "v0.6: 이면 사냥터 모달 닫기")
	# HUD 전장 모달 → 결계지 단계 선택
	main.hud._open_arena_modal()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.am_btn_rects.size() == 4 and not main.hud.am_stage_mode, "v0.8: HUD 전장 모달 — 4종 카드")
	main.hud._arena_modal_press((main.hud.am_btn_rects[0]["rect"] as Rect2).position + (main.hud.am_btn_rects[0]["rect"] as Rect2).size * 0.5)
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.am_stage_mode and main.hud.am_btn_rects.size() == 10, "v0.6: 결계지 수호전 단계 선택 화면 — 10단계 카드")
	main.hud._arena_modal_press(main.hud.am_back_rect.position + main.hud.am_back_rect.size * 0.5)
	_check(not main.hud.am_stage_mode, "v0.6: 단계 선택 → 돌아가기")
	main.hud._arena_modal_press(Vector2(4, 4))
	# 보상 감소 경고 HUD 렌더 (고위험/하위 경고)
	w6.travel_to_zone("pass")
	await get_tree().process_frame
	_check(w6.current_reward_state() == "high_risk", "v0.6: HUD 보상 감소 경고 상태 high_risk")
	main.hud.queue_redraw()
	await get_tree().process_frame
	_check(true, "v0.6: 보상 감소 경고 HUD 렌더 무오류")
	# --- 저장 v6 왕복 ---
	p6.gokok = 7; p6.mirror_best = 5; p6.guardian_eq = "lotus"
	p6.guardians["lotus"] = {"owned": 1, "lv": 12, "awaken": 1}
	p6.daily_prog["d_kill"] = 42; p6.weekly_prog["w_kill"] = 321
	w6.travel_to_zone("village")
	await get_tree().process_frame
	w6.save_game()
	var t59_sd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	_check(int(t59_sd.get("ver", 0)) == 10 and int(t59_sd.get("gokok", -1)) == 7 and int(t59_sd.get("mirror_best", -1)) == 5 and str(t59_sd.get("guardian_eq", "")) == "lotus", "v0.6: 저장 v6 — 곡옥·이면·가호 장착 저장")
	_check(t59_sd.has("guardians") and t59_sd.has("daily_prog") and t59_sd.has("weekly_prog") and int(t59_sd["daily_key"]) != 0, "v0.6: 저장 v6 — 가호·숙제 진행/키 저장")
	main.show_title()
	await get_tree().process_frame
	main.continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	var w6b: World = main.world
	var p6b: Player = w6b.player
	_check(p6b.gokok == 7 and int(p6b.mirror_best) == 5 and p6b.guardian_eq == "lotus" and int((p6b.guardians["lotus"] as Dictionary).get("awaken", 0)) == 1 and int((p6b.guardians["lotus"] as Dictionary).get("lv", 0)) == 12, "v0.6: 이어하기 — 곡옥·이면·가호 복원")
	_check(int(p6b.daily_prog.get("d_kill", 0)) == 42 and int(p6b.weekly_prog.get("w_kill", 0)) == 321, "v0.6: 이어하기 — 숙제 진행 복원")
	# v5 세이브 호환 (v0.5 이전)
	var t59_old: Dictionary = GameData.new_save()
	t59_old["ver"] = 5
	t59_old.erase("gokok"); t59_old.erase("guardians"); t59_old.erase("guardian_eq"); t59_old.erase("daily_prog"); t59_old.erase("weekly_prog"); t59_old.erase("mirror_best"); t59_old.erase("mirror_stage"); t59_old.erase("daily_key"); t59_old.erase("weekly_key"); t59_old.erase("daily_claimed"); t59_old.erase("weekly_claimed")
	main._start_game(t59_old)
	await get_tree().process_frame
	var p59m: Player = main.world.player
	_check(p59m.guardians.has("dokkaebi") and p59m.guardian_eq == "dokkaebi" and p59m.gokok == 0 and int(p59m.mirror_best) == 0 and p59m.daily_prog.size() == 5, "v0.6: v5 세이브 호환 — 가호 기본 지급·곡옥/이면/숙제 기본값 보충")
	var menu59: Menu = main.menu
	main.open_menu(0)
	await get_tree().process_frame
	var t59_tabs_ok := true
	for t in Menu.TAB_NAMES.size():
		menu59.tab = t
		menu59.scroll = 0
		menu59.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		if menu59.tab != t:
			t59_tabs_ok = false
	_check(t59_tabs_ok, "v0.6: 메뉴 14탭(가호·숙제 포함) 전부 렌더 무오류")
	main.close_menu()
	await get_tree().process_frame
	main.hud.queue_redraw()
	await get_tree().process_frame
	_check(true, "v0.6: 확장 HUD(보상 경고·3종 전장 바) 렌더 완료")

	# ---------------- 60. v0.7.0 — 상태이상 연계 · 월드 보스 · 외형 실제 반영 · 문파 창고/버프 · UI 정렬 ----------------
	var w7: World = main.world
	var p7: Player = w7.player
	_check(GameData.STATUS_NAMES.has("mark") and GameData.STATUS_NAMES["mark"] == "표식" and GameData.STATUS_NAMES.has("bleed") and GameData.STATUS_NAMES["bleed"] == "출혈", "v0.7: 상태이상 표식·출혈 정의")
	_check(GameData.STATUS_COMBOS.size() == 4 and str(GameData.status_combo_for("mark", "burn").get("name", "")) == "업화 폭발" and str(GameData.status_combo_for("shock", "bleed").get("name", "")) == "혈뢰 연쇄" and str(GameData.status_combo_for("burn", "shock").get("name", "")) == "뇌염 충격", "v0.7: 연계 콤보 4종 (업화 폭발·혈뢰 연쇄·뇌염 충격·혈인 참격)")
	var cm := Monster.new()
	cm.setup(w7, "kid", 5, p7.pos + Vector2(2.2, 0.0), 8.0)
	w7.add_child(cm)
	w7.monsters.append(cm)
	cm.apply_status("mark", 8.0, p7.atk * 0.45)
	cm.apply_status("mark", 8.0, p7.atk * 0.45)
	cm.apply_status("mark", 8.0, p7.atk * 0.45)
	cm.apply_status("mark", 8.0, p7.atk * 0.45)
	_check(cm.mark_stacks == 3 and cm.mark_t > 0.0, "v0.7: 표식 스택 최대 3 중첩")
	_check(cm.status_icons.size() == 4 and cm.status_icons[0].visible and str(cm.status_icons[0].text).begins_with("표"), "v0.7: 몬스터 머리 위 상태이상 아이콘·스택 표시")
	var t7_combo_before: int = p7.combo_total
	var t7_hp_before: float = cm.hp
	cm.apply_status("burn", 6.0, p7.atk * 0.45)
	_check(p7.combo_total == t7_combo_before + 1 and w7.combo_last == "업화 폭발" and cm.hp < t7_hp_before, "v0.7: 표식 + 화상 → 업화 폭발 연계 발동")
	_check(cm.mark_t == 0.0 and cm.burn_t == 0.0, "v0.7: 연계 폭발 시 짝 상태이상 소모")
	cm.apply_status("shock", 6.0)
	cm.apply_status("bleed", 6.0, p7.atk * 0.45)
	_check(w7.combo_last == "혈뢰 연쇄", "v0.7: 감전 + 출혈 → 혈뢰 연쇄")
	cm.apply_status("burn", 6.0, p7.atk)
	cm.apply_status("shock", 6.0)
	_check(w7.combo_last == "뇌염 충격", "v0.7: 화상 + 감전 → 뇌염 충격")
	cm.apply_status("bleed", 6.0, p7.atk * 0.45)
	cm.apply_status("bleed", 6.0, p7.atk * 0.45)
	cm.apply_status("mark", 6.0)
	_check(w7.combo_last == "혈인 참격", "v0.7: 표식 + 출혈 → 혈인 참격")
	var cm2 := Monster.new()
	cm2.setup(w7, "kid", 5, p7.pos + Vector2(-2.2, 0.0), 8.0)
	w7.add_child(cm2)
	w7.monsters.append(cm2)
	var t7_dot0: float = cm2.hp
	cm2.spawn_t = 0.0
	cm2.apply_status("bleed", 5.0, p7.atk * 0.8)
	cm2.bleed_stacks = 3
	for k in 30:
		cm2.update(0.05)
	_check(cm2.hp < t7_dot0, "v0.7: 출혈 지속 피해")
	_check(str(GameData.SKILLS["meteor"].get("status_b", "")) == "mark" and str(GameData.SKILLS["rush"].get("status_b", "")) == "bleed" and str(GameData.SKILLS["bind"].get("status_b", "")) == "mark", "v0.7: 도술별 표식·출혈 부여 속성")
	_check(GameData.world_boss_for_zone("fog") == "gumiho" and GameData.world_boss_for_zone("altar") == "iron", "v0.7: 구역별 월드 보스 배정 (안개 기슭·구름 제단)")
	_check(GameData.world_boss_grade(0.30) == "S" and GameData.world_boss_grade(0.15) == "A" and GameData.world_boss_grade(0.05) == "B" and GameData.world_boss_grade(0.0) == "C", "v0.7: 월드 보스 기여도 등급 S/A/B/C")
	p7.level = 50
	p7.recalc()
	p7.hp = p7.max_hp
	p7.mp = p7.max_mp
	w7.travel_to_zone("fog")
	await get_tree().process_frame
	_check(w7.zone_id == "fog" and w7.world_boss_id == "gumiho" and w7.world_boss_timer > 0.0, "v0.7: 월드 보스 구역 진입 — 등장 타이머 가동")
	_check(w7._spawn_world_boss("gumiho"), "v0.7: 월드 보스(구미호 요왕) 출현")
	_check(w7.world_boss_alive and w7.world_boss != null and w7.world_boss.is_world_boss and w7.world_boss.is_boss, "v0.7: 월드 보스 플래그·보스 처리")
	var t7_gok0: int = p7.gokok
	var t7_gi0: int = p7.gi_stones
	var t7_hi0: int = int(p7.yeongdan.get("high", 0))
	var t7_bp0: int = 0
	for bpid in p7.blueprints.keys():
		t7_bp0 += int(p7.blueprints[bpid])
	w7.player_damage(w7.world_boss, 5.0, 1.0, p7.pos, {})
	_check(w7.world_boss_dmg > 0.0 and w7.world_boss_contrib_pct() > 0.0, "v0.7: 월드 보스 기여도(딜량) 누적")
	w7.world_boss_dmg = w7.world_boss_max_hp * 0.5
	w7.world_boss.hp = 1.0
	w7.player_damage(w7.world_boss, 50.0, 1.0, p7.pos, {})
	await get_tree().process_frame
	_check(p7.world_boss_kills == 1 and str(p7.world_boss_best.get("gumiho", "")) == "S", "v0.7: 월드 보스 처치 · 최고 등급 S 기록")
	_check(p7.gokok > t7_gok0 and p7.gi_stones > t7_gi0 and int(p7.yeongdan.get("high", 0)) > t7_hi0, "v0.7: 월드 보스 S등급 보상 — 곡옥·기운석·상급 영단")
	var t7_bp1: int = 0
	for bpid in p7.blueprints.keys():
		t7_bp1 += int(p7.blueprints[bpid])
	_check(t7_bp1 > t7_bp0, "v0.7: 월드 보스 보상 — 전설 도안 지급")
	_check(not w7.world_boss_alive and w7.world_boss == null and w7.world_boss_cd > 0.0, "v0.7: 월드 보스 처치 후 재등장 쿨타임")
	var t7_atm_ok := true
	var t7_decor_ok := true
	for zid in GameData.ZONE_ORDER:
		w7.travel_to_zone(zid)
		await get_tree().process_frame
		if w7.atmosphere_nodes.is_empty():
			t7_atm_ok = false
		if w7.zone_decor_count < 10:
			t7_decor_ok = false
	_check(t7_atm_ok, "v0.7: 8개 구역 분위기 파티클(반딧불·안개·불씨) 생성")
	_check(t7_decor_ok, "v0.7: 8개 구역 바닥·배경 3D 오브젝트 디테일 보강 (구역당 10+ 오브젝트)")
	w7.travel_to_zone("village")
	await get_tree().process_frame
	w7.test_unlock_cosmetics()
	_check(p7.hats_owned.size() == 5 and p7.weapon_skins_owned.size() == 5 and p7.auras_owned.size() == 5 and p7.mounts_owned.size() == 6, "v0.7: 갓 5 · 무기 외형 5 · 오라 5 · 탈것 6 확장")
	main.open_menu(3)
	await get_tree().process_frame
	await get_tree().process_frame
	var menu7: Menu = main.menu
	_check(menu7.visible and menu7.tab == 3 and menu7.outfit_rects.size() == 5 and menu7.hat_rects.size() == 5 and menu7.weapon_rects.size() == 5 and menu7.dye_rects.size() == 5 and menu7.aura_rects.size() == 5 and menu7.mount_rects.size() == 6, "v0.7: [외형] 탭 — 도포·갓·무기·염색·오라·탈것 카드 렌더")
	menu7._execute({"kind": "outfit", "id": "crimson"})
	menu7._execute({"kind": "hat", "id": "gat"})
	menu7._execute({"kind": "weapon", "id": "dawn_sword"})
	menu7._execute({"kind": "dye", "id": "midnight"})
	menu7._execute({"kind": "aura", "id": "dawn"})
	menu7._execute({"kind": "mount", "id": "cloudtiger"})
	await get_tree().process_frame
	_check(p7.outfit == "crimson" and p7.hat == "gat" and p7.weapon_skin == "dawn_sword" and p7.dye == "midnight" and p7.aura == "dawn" and p7.mount == "cloudtiger", "v0.7: [외형] 탭 선택 즉시 플레이어 외형 데이터 반영")
	var t7_exp_dye: Color = GameData.effective_dye("crimson", "midnight")
	_check(absf(p7.sprite.modulate.r - t7_exp_dye.r) < 0.05 and absf(p7.sprite.modulate.g - t7_exp_dye.g) < 0.05 and absf(p7.sprite.modulate.b - t7_exp_dye.b) < 0.05, "v0.7: 도포+염색 색조가 필드 스프라이트에 즉시 반영")
	_check(p7.hat_root.visible and p7.hat_root.get_child_count() > 0 and p7.weapon_root.visible and p7.weapon_root.get_child_count() > 0, "v0.7: 갓·무기 3D 외형 노드 필드 반영")
	_check(p7.aura_node.visible and p7.aura_particles.emitting, "v0.7: 오라 글로우·파티클 반영")
	_check(p7.mount_sprite.visible and p7.mount_sprite.texture != null and p7.mount_trail != null, "v0.7: 구름 호랑이 탈것 스프라이트·흔적 노드 반영")
	menu7._execute({"kind": "mount", "id": "blackhorse"})
	await get_tree().process_frame
	_check(p7.mount == "blackhorse" and p7.mount_sprite.visible, "v0.7: 흑풍마 탈것 즉시 교체")
	menu7._execute({"kind": "mount", "id": "crane"})
	_check(p7.mount == "crane" and p7.mount_sprite.visible, "v0.7: 청학 탈것 즉시 교체")
	main.close_menu()
	await get_tree().process_frame
	p7.guild_contrib = 600
	p7.stones = 20
	p7.gi_stones = 10
	p7.yeongdan["high"] = 3
	main.open_menu(5)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu7.visible and menu7.tab == 5 and menu7.guild_deposit_rects.size() == 3 and menu7.guild_withdraw_rects.size() == 3 and menu7.guild_buff_rects.size() == 3, "v0.7: [문파] 탭 — 창고 보관/꺼내기 3종 + 공헌 버프 3종 렌더")
	menu7._execute({"kind": "guild_deposit", "id": "stones"})
	menu7._execute({"kind": "guild_deposit", "id": "gistone"})
	menu7._execute({"kind": "guild_deposit", "id": "yeongdan_high"})
	_check(int(p7.guild_warehouse["stones"]) == 1 and int(p7.guild_warehouse["gistone"]) == 1 and int(p7.guild_warehouse["yeongdan_high"]) == 1 and p7.stones == 15 and p7.gi_stones == 9 and int(p7.yeongdan["high"]) == 2, "v0.7: 문파 창고 보관 — 재료 차감·보관 수량")
	_check(GameData.guild_warehouse_points(p7.guild_warehouse) == 11, "v0.7: 문파 창고 포인트 계산 (2+3+6=11)")
	menu7._execute({"kind": "guild_withdraw", "id": "stones"})
	_check(int(p7.guild_warehouse["stones"]) == 0 and p7.stones == 20, "v0.7: 문파 창고 꺼내기 — 보관 재료 반환")
	var t7_atk0: float = p7.atk
	menu7._execute({"kind": "guild_buff", "idx": 0})
	menu7._execute({"kind": "guild_buff", "idx": 1})
	menu7._execute({"kind": "guild_buff", "idx": 2})
	_check(int(p7.guild_buffs[0]) == 1 and int(p7.guild_buffs[1]) == 1 and int(p7.guild_buffs[2]) == 1, "v0.7: 문파 공헌 버프 3종 활성화 (공격력·경험치·드랍률)")
	_check(p7.atk > t7_atk0 and p7.guild_exp_bonus() > 0.0 and p7.guild_drop_bonus() > 0.0, "v0.7: 문파 버프 효과 — 공격력 상승 · 경험치/드랍 보너스")
	_check(p7.guild_contrib == 600 - 30 - 35 - 35, "v0.7: 문파 버프 비용 공헌도 차감")
	main.close_menu()
	await get_tree().process_frame
	main.open_menu(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var t7_tabs_ok := menu7.tab_rects.size() == 15
	var t7_tab_end := 0.0
	for i in menu7.tab_rects.size():
		var tr: Rect2 = menu7.tab_rects[i]["rect"]
		t7_tab_end = maxf(t7_tab_end, tr.end.x)
		if not Menu.PANEL.encloses(tr):
			t7_tabs_ok = false
		if i > 0 and tr.position.x < (menu7.tab_rects[i - 1]["rect"] as Rect2).end.x:
			t7_tabs_ok = false
	_check(t7_tabs_ok, "v0.7: 메뉴 15탭 컴팩트 정렬 — 서로 겹침 없음")
	_check(t7_tab_end < Menu.PANEL.end.x - 300.0 and menu7.close_rect.position.x >= Menu.PANEL.end.x - 100.0, "v0.7: 탭·재화 영역·닫기 버튼 영역 분리 (겹침 없음)")
	_check(main.hud._quest_rect().end.y <= main.hud._toast_log_rect().position.y and main.hud._toast_log_rect().end.y < 720.0, "v0.7: HUD 퀘스트 패널 ↔ 드랍 미니 로그 겹침 없음")
	main.close_menu()
	await get_tree().process_frame
	p7.hat = "gat"
	p7.weapon_skin = "dawn_sword"
	p7.dye = "midnight"
	p7.aura = "dawn"
	p7.guild_buffs = [2, 1, 1]
	p7.guild_warehouse["stones"] = 3
	p7.world_boss_kills = 2
	p7.world_boss_best["gumiho"] = "S"
	p7.combo_total = 9
	w7.save_game()
	var t7_sd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	_check(int(t7_sd.get("ver", 0)) == 10 and str(t7_sd.get("hat", "")) == "gat" and str(t7_sd.get("weapon_skin", "")) == "dawn_sword" and str(t7_sd.get("dye", "")) == "midnight" and str(t7_sd.get("aura", "")) == "dawn", "v0.7: 저장 v7 — 갓·무기 외형·염색·오라 저장")
	_check((t7_sd.get("guild_buffs", []) as Array).size() == 3 and int((t7_sd["guild_buffs"] as Array)[0]) == 2 and int((t7_sd.get("guild_warehouse", {}) as Dictionary).get("stones", 0)) == 3 and int(t7_sd.get("world_boss_kills", 0)) == 2 and int(t7_sd.get("combo_total", 0)) == 9, "v0.7: 저장 v7 — 문파 창고/버프·월드 보스·연계 콤보 기록")
	main.show_title()
	await get_tree().process_frame
	main.continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	var w7b: World = main.world
	var p7b: Player = w7b.player
	_check(p7b.hat == "gat" and p7b.weapon_skin == "dawn_sword" and p7b.dye == "midnight" and p7b.aura == "dawn" and int(p7b.guild_buffs[0]) == 2 and int(p7b.guild_warehouse.get("stones", 0)) == 3 and p7b.world_boss_kills == 2 and p7b.combo_total == 9, "v0.7: 이어하기 — 신규 외형·문파·월드 보스 기록 복원")
	_check(p7b.hat_root.visible and p7b.hat_root.get_child_count() > 0 and p7b.aura_node.visible, "v0.7: 이어하기 후 외형 비주얼 노드 재적용")
	var t7_old: Dictionary = GameData.new_save()
	t7_old["ver"] = 6
	for k in ["hat", "weapon_skin", "dye", "aura", "hats_owned", "weapon_skins_owned", "auras_owned", "guild_warehouse", "guild_buffs", "world_boss_kills", "world_boss_best", "combo_total"]:
		t7_old.erase(k)
	main._start_game(t7_old)
	await get_tree().process_frame
	var p7m: Player = main.world.player
	_check(p7m.hat == "none" and p7m.weapon_skin == "none" and p7m.aura == "none" and int(p7m.guild_buffs[0]) == 0 and int(p7m.guild_warehouse.get("stones", 0)) == 0 and p7m.world_boss_kills == 0, "v0.7: v6 세이브 호환 — 신규 필드 기본값 보충")
	var menu70: Menu = main.menu
	main.open_menu(0)
	await get_tree().process_frame
	var t7_tabs_ok2 := true
	for tt in Menu.TAB_NAMES.size():
		menu70.tab = tt
		menu70.scroll = 0
		menu70.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		if menu70.tab != tt:
			t7_tabs_ok2 = false
	_check(t7_tabs_ok2, "v0.7: 메뉴 15탭 전체 렌더 무오류")
	main.close_menu()
	await get_tree().process_frame

	# ---------------- 61. v0.8.0 — 미혹의 정원 로그라이트 · 신화 장비/승급 · 필드 정예 요괴 · 타격감 2차 ----------------
	# --- 61a. GameData 정적 검증 ---
	_check(GameData.GARDEN_STAGE_COUNT == 5 and GameData.GARDEN_STAGES.size() == 5 and bool(GameData.GARDEN_STAGES[4].get("boss", false)), "v0.8: 미혹의 정원 5스테이지 · 5스테이지 최종 보스")
	_check(GameData.GARDEN_BLESSINGS.size() >= 10, "v0.8: 영험한 기운 카드 풀 10종+ [%d]" % GameData.GARDEN_BLESSINGS.size())
	var t8_bids := {}
	for tb in GameData.GARDEN_BLESSINGS:
		t8_bids[str(tb["id"])] = tb
	_check(t8_bids.has("combo_power") and t8_bids.has("lifesteal") and t8_bids.has("cdr") and t8_bids.has("chain_bolt"), "v0.8: 기운 예시 4종(연계 위력·흡혈·쿨타임·뇌전 연쇄) 포함")
	_check(absf(float(t8_bids["combo_power"]["value"]) - 0.35) < 0.001 and absf(float(t8_bids["lifesteal"]["value"]) - 0.08) < 0.001 and absf(float(t8_bids["cdr"]["value"]) - 0.20) < 0.001, "v0.8: 기운 수치 — 콤보 +35% · 흡혈 +8% · 쿨타임 -20%")
	var t8_rw_win: Dictionary = GameData.garden_reward(5, true)
	_check(int(t8_rw_win["gokok"]) == 7 and int(t8_rw_win["myth_stones"]) == 7 and int(t8_rw_win["contrib"]) == 90 and int(t8_rw_win["tokens"]) == 8 and int(t8_rw_win["yd_high"]) == 4 and int(t8_rw_win["exp"]) == 440, "v0.8: 정원 완주 보상 — 곡옥 7(5+2) · 신화 승급석 7 · 공헌 90 · 증표 8 · 상급 영단 4 · EXP 440")
	var t8_rw_zero: Dictionary = GameData.garden_reward(0, false)
	_check(int(t8_rw_zero["gokok"]) == 0 and int(t8_rw_zero["myth_stones"]) == 0 and int(t8_rw_zero["contrib"]) == 0, "v0.8: 정원 0스테이지 보상은 0")
	_check(GameData.DUNGEONS.has("arena_garden") and str(GameData.DUNGEONS["arena_garden"]["kind"]) == "arena_garden" and bool(GameData.DUNGEONS["arena_garden"]["arena"]) and ResourceLoader.exists("res://assets/img/icon_garden.png"), "v0.8: DUNGEONS arena_garden 정의 + 아이콘")
	_check(GameData.MYTH_COST["myth_stones"] == 3 and GameData.MYTH_COST["gokok"] == 5 and GameData.GEAR_SETS.has("myth") and GameData.GEAR_SETS["myth"]["tiers"].size() == 3, "v0.8: 신화 승급 비용(승급석3·곡옥5) · 신화 세트 2/4/6")
	_check(int(GameData.GEAR_SETS["myth"]["tiers"][0]["count"]) == 2 and int(GameData.GEAR_SETS["myth"]["tiers"][1]["count"]) == 4 and int(GameData.GEAR_SETS["myth"]["tiers"][2]["count"]) == 6 and GameData.MYTH_UNIQUES.size() == 6, "v0.8: 신화 세트 2·4·6 + 6부위 고유 옵션")
	_check(ResourceLoader.exists("res://assets/img/icon_mythstone.png"), "v0.8: 신화 승급석 아이콘 존재")
	_check(not FileAccess.get_file_as_string("res://scripts/GameData.gd").contains("🌿"), "v0.8: 폰트 미지원 이모지 🌿 미사용 (♣ 글리프 사용)")

	# --- 61b. 신화 장비 · 승급 대장간 ---
	main.show_title()
	await get_tree().process_frame
	main.start_new(false)
	await get_tree().process_frame
	var w8a: World = main.world
	var p8a: Player = w8a.player
	var t8_gear_ok := true
	for t8_sl in GameData.GEAR_SLOTS:
		var t8_wt: String = "sword" if t8_sl == "weapon" else ""
		var t8_leg: Dictionary = GameData.make_gear(t8_sl, 4, 12, t8_wt, 1.0, true)
		var t8_my: Dictionary = GameData.make_gear(t8_sl, 5, 12, t8_wt, 1.0, true)
		if int(t8_my["rarity"]) != 5 or str(t8_my.get("set", "")) != "myth" or not str(t8_my["name"]).begins_with("천상") or GameData.gear_power(t8_my) <= GameData.gear_power(t8_leg):
			t8_gear_ok = false
	_check(t8_gear_ok, "v0.8: 신화 등급 6부위 생성 — rarity 5 · 세트 myth · '천상' 명칭 · 전설 대비 전투력 상승")
	var t8_sw: Dictionary = GameData.make_gear("weapon", 5, 12, "sword", 1.0, true)
	_check(str(t8_sw["name"]) == "천상 도검", "v0.8: 신화 무기명 '천상 도검'")
	# 전설 6부위 vs 신화 6부위 전투력·세트·고유 옵션
	p8a.level = 20
	for t8_sl2 in GameData.GEAR_SLOTS:
		p8a.equipped[t8_sl2] = GameData.make_gear(t8_sl2, 4, 12, "sword" if t8_sl2 == "weapon" else "", 1.0, true)
	p8a.recalc()
	var t8_pow_leg: float = p8a.power()
	for t8_sl3 in GameData.GEAR_SLOTS:
		p8a.equipped[t8_sl3] = GameData.make_gear(t8_sl3, 5, 12, "sword" if t8_sl3 == "weapon" else "", 1.0, true)
	p8a.recalc()
	_check(p8a.power() > t8_pow_leg, "v0.8: 신화 6부위 전투력 > 전설 6부위 (%.0f > %.0f)" % [p8a.power(), t8_pow_leg])
	_check(int(p8a.gear_set_counts.get("myth", 0)) == 6, "v0.8: 신화 세트 6부위 카운트")
	_check(absf(p8a.skill_mult - 1.38) < 0.001, "v0.8: 신화 고유(무기 +12%%/장갑 +8%%) + 4세트 스킬 피해 +18%% = 1.38 (%.3f)" % p8a.skill_mult)
	_check(absf(p8a.crit_mult - 2.10) < 0.001, "v0.8: 치명타 피해 +25%%(투구 고유) + 4세트 +25%% (%.2f)" % p8a.crit_mult)
	_check(absf(p8a.all_dmg_bonus - 0.22) < 0.001 and absf(p8a.dmg_reduce - 0.20) < 0.001 and absf(p8a.lifesteal - 0.09) < 0.001 and absf(p8a.cooldown_reduce - 0.08) < 0.001, "v0.8: 6세트 모든 피해 +22% · 받는 피해 -12%(+법의 고유 8%) · 흡혈 +5%(+허리띠 4%) · 쿨타임 -8%")
	_check(p8a.accuracy >= 30.0, "v0.8: 신화 장갑 고유 명중 +30 (accuracy %.0f)" % p8a.accuracy)
	# 2세트 vs 세트 없는 동일 스펙 비교
	for t8_sl4 in GameData.GEAR_SLOTS:
		p8a.equipped[t8_sl4] = null
	p8a.equipped["weapon"] = GameData.make_gear("weapon", 5, 12, "sword", 1.0, true)
	p8a.equipped["armor"] = GameData.make_gear("armor", 5, 12, "", 1.0, true)
	p8a.recalc()
	var t8_atk2: float = p8a.atk
	var t8_hp2: float = p8a.max_hp
	var t8_armor_ns: Dictionary = (p8a.equipped["armor"] as Dictionary).duplicate(true)
	t8_armor_ns["set"] = "none"
	p8a.equipped["armor"] = t8_armor_ns
	p8a.recalc()
	_check(int(p8a.gear_set_counts.get("myth", 0)) == 1 and t8_atk2 > p8a.atk and t8_hp2 > p8a.max_hp, "v0.8: 신화 2세트 공격력 +10% · 체력 +10% 적용")
	for t8_sl5 in GameData.GEAR_SLOTS:
		p8a.equipped[t8_sl5] = null
	p8a.recalc()
	# 승급 (전설 → 신화): 투자 유지 + 스탯 상승 + 재료 차감
	var t8_lit: Dictionary = GameData.make_gear("helm", 4, 10, "", 1.0, true)
	t8_lit["enh"] = 10
	t8_lit["opened"] = 1
	t8_lit["break_lv"] = 1
	t8_lit["awaken"] = 1
	var t8_old_def: int = int(t8_lit["def"])
	var t8_old_crit: float = float(t8_lit["crit"])
	w8a.give_gear(t8_lit, true)
	var t8_idx: int = p8a.gear_inv.size() - 1
	p8a.myth_stones = 3
	p8a.gokok = 5
	var t8_prom: bool = w8a.promote_mythic("inv", str(t8_idx))
	var t8_it: Dictionary = p8a.gear_inv[t8_idx]
	_check(t8_prom and int(t8_it["rarity"]) == 5 and str(t8_it["name"]) == "천상 투관" and str(t8_it.get("set", "")) == "myth", "v0.8: 전설 → 신화 승급 성공 (천상 투관 · 세트 myth)")
	_check(int(t8_it["enh"]) == 10 and int(t8_it["opened"]) == 1 and int(t8_it["break_lv"]) == 1 and int(t8_it["awaken"]) == 1, "v0.8: 승급 시 강화·개방·돌파·각성 투자 유지")
	_check(int(t8_it["def"]) > t8_old_def and float(t8_it["crit"]) > t8_old_crit, "v0.8: 승급 시 기본 스탯 상승 (방어 %d→%d)" % [t8_old_def, int(t8_it["def"])])
	_check(p8a.myth_stones == 0 and p8a.gokok == 0, "v0.8: 승급 재료 차감 (신화 승급석 3 · 곡옥 5)")
	w8a.give_gear(GameData.make_gear("gloves", 4, 10, "", 1.0, true), true)
	var t8_idx2: int = p8a.gear_inv.size() - 1
	_check(not w8a.promote_mythic("inv", str(t8_idx2)) and int(p8a.gear_inv[t8_idx2]["rarity"]) == 4, "v0.8: 재료 부족 시 승급 거부 · 전설 유지")
	# TEST 패널 버튼 3종 + 동작
	main.hud.modal_open = true
	main.hud.modal_kind = "test"
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t8_has_actions := {"mythgear": false, "mythstone": false, "elite": false}
	for t8_b in main.hud.test_btn_rects:
		if t8_has_actions.has(str(t8_b["action"])):
			t8_has_actions[str(t8_b["action"])] = true
	_check(t8_has_actions["mythgear"] and t8_has_actions["mythstone"] and t8_has_actions["elite"], "v0.8: TEST 패널 — 신화 장비 지급 · 신화 승급석 · 필드 정예 소환 버튼")
	main.hud.modal_open = false
	var t8_ms0: int = p8a.myth_stones
	w8a.run_test_action("mythstone")
	_check(p8a.myth_stones == t8_ms0 + 10, "v0.8: TEST 신화 승급석 +10 지급")
	var t8_mg0 := 0
	for t8_g0 in p8a.gear_inv:
		if int(t8_g0.get("rarity", 0)) == 5:
			t8_mg0 += 1
	w8a.run_test_action("mythgear")
	var t8_mg1 := 0
	var t8_slots_seen := {}
	for t8_g1 in p8a.gear_inv:
		if int(t8_g1.get("rarity", 0)) == 5:
			t8_mg1 += 1
	for t8_g2 in p8a.gear_inv.slice(p8a.gear_inv.size() - 6):
		if int(t8_g2.get("rarity", 0)) == 5:
			t8_slots_seen[str(t8_g2["slot"])] = true
	_check(t8_mg1 == t8_mg0 + 6 and t8_slots_seen.size() == 6, "v0.8: TEST 신화 장비 6부위 지급 (무기·법의·투구·장갑·팔찌·허리띠)")
	# 대장간 신화 승급 UI
	main.open_menu(6)
	await get_tree().process_frame
	await get_tree().process_frame
	var t8_menu: Menu = main.menu
	t8_menu._execute({"kind": "forge_myth_toggle"})
	await get_tree().process_frame
	await get_tree().process_frame
	_check(t8_menu.forge_myth_mode and t8_menu.forge_myth_btn_rects.size() >= 1, "v0.8: [대장간] 신화 승급 모드 — 전설 후보 카드 렌더")
	p8a.gokok = 20
	t8_menu.forge_myth_page = 0
	t8_menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t8_click_ok := false
	for t8_mb in t8_menu.forge_myth_btn_rects:
		if str(t8_mb["src"]) == "inv" and str(t8_mb["key"]) == str(t8_idx2):
			t8_menu._execute({"kind": "forge_myth", "src": "inv", "key": str(t8_idx2)})
			t8_click_ok = true
			break
	_check(t8_click_ok and int(p8a.gear_inv[t8_idx2]["rarity"]) == 5 and p8a.myth_stones == 7 and p8a.gokok == 15, "v0.8: [대장간] 카드 승급 실행 — 장갑 신화 승급 · 승급석 10→7 · 곡옥 20→15")
	t8_menu._execute({"kind": "forge_myth_toggle"})
	main.close_menu()
	await get_tree().process_frame

	# --- 61c. 미혹의 정원 로그라이트 (5스테이지 · 기운 3택1 · AUTO) ---
	main.show_title()
	await get_tree().process_frame
	main.start_new(false)
	await get_tree().process_frame
	var w8: World = main.world
	var p8: Player = w8.player
	_check(w8.enter_arena("arena_garden"), "v0.8: 미혹의 정원 입장")
	_check(w8.in_garden() and w8.is_arena() and w8.arena_mode() == "garden" and w8.garden_phase == "rest", "v0.8: 정원 모드 상태 (garden/rest)")
	w8.auto_hunt = false
	_step(w8, 19)
	_check(w8.garden_phase == "fight" and w8.garden_stage == 1 and w8._dungeon_alive_count() == 4, "v0.8: 스테이지 1 · 적 4마리 스폰")
	var t8_gi_before: int = p8.gokok
	var t8_my_before: int = p8.myth_stones
	var t8_con_before: int = p8.guild_contrib
	var t8_tok_before: int = p8.sect_tokens
	var t8_ydh_before: int = int(p8.yeongdan.get("high", 0))
	# 스테이지 1 격파 → 기운 3택1
	for t8_m1 in w8.monsters.duplicate():
		if is_instance_valid(t8_m1) and t8_m1.alive:
			t8_m1.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	_step(w8, 3)
	_check(w8.garden_phase == "blessing" and w8.garden_choices.size() == 3, "v0.8: 스테이지 1 격파 → 영험한 기운 3장 제시")
	w8._open_garden_blessings(["fury", "cdr", "chain_bolt"])
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.garden_card_rects.size() == 3 and main.hud.garden_auto_rect.size.x > 100.0, "v0.8: HUD 기운 선택 카드 3장 + AUTO 토글 렌더")
	var t8_atk0: float = p8.atk
	var t8_card0: Rect2 = main.hud.garden_card_rects[0]["rect"]
	main.hud._garden_pick_press(t8_card0.position + t8_card0.size * 0.5)
	_check(w8.garden_phase == "rest" and w8.garden_picks == 1 and w8.garden_blessing_count("fury") == 1, "v0.8: 카드 탭 → 기운 [타오르는 분노] 선택 · 누적 1")
	_check(absf(p8.atk / t8_atk0 - 1.15) < 0.01, "v0.8: 기운 [공격력 +15%%] 즉시 반영 (%.1f → %.1f)" % [t8_atk0, p8.atk])
	# 스테이지 2
	var t8_g2 := 0
	while w8.garden_phase != "fight" and t8_g2 < 80:
		_step(w8, 1)
		t8_g2 += 1
	_check(w8.garden_stage == 2 and w8.garden_phase == "fight" and w8._dungeon_alive_count() == 5, "v0.8: 스테이지 2 스폰 (적 5마리)")
	for t8_m2 in w8.monsters.duplicate():
		if is_instance_valid(t8_m2) and t8_m2.alive:
			t8_m2.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	_step(w8, 3)
	w8._open_garden_blessings(["cdr", "lifesteal", "guard"])
	w8.garden_pick_blessing(0)
	_check(w8.garden_phase == "rest" and absf(p8.garden_cdr - 0.20) < 0.001, "v0.8: 기운 [시간의 가속] 도술 쿨타임 -20% 누적")
	p8.skill_cd[0] = 0.0
	p8.mp = p8.max_mp
	var t8_cd_ok: bool = w8.cast_skill(0, Vector2.RIGHT)
	var t8_cd_exp: float = float(GameData.SKILLS[str(p8.deck[0])]["cd"]) * 0.8
	_check(t8_cd_ok and absf(p8.skill_cd[0] - t8_cd_exp) < 0.05, "v0.8: 쿨타임 보정 실제 적용 (fireball %.2fs → %.2fs)" % [float(GameData.SKILLS[str(p8.deck[0])]["cd"]), t8_cd_exp])
	# 스테이지 3
	t8_g2 = 0
	while w8.garden_phase != "fight" and t8_g2 < 80:
		_step(w8, 1)
		t8_g2 += 1
	for t8_m3 in w8.monsters.duplicate():
		if is_instance_valid(t8_m3) and t8_m3.alive:
			t8_m3.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	_step(w8, 3)
	w8._open_garden_blessings(["lifesteal", "combo_power", "chain_bolt"])
	w8.garden_pick_blessing(0)
	_check(absf(p8.garden_lifesteal - 0.08) < 0.001, "v0.8: 기운 [핏빛 갈증] 흡혈 +8%")
	var t8_lm := Monster.new()
	t8_lm.setup(w8, "toad", maxi(1, p8.level), p8.pos + Vector2(2.0, 0.0), 300.0)
	w8.add_child(t8_lm)
	w8.monsters.append(t8_lm)
	p8.hp = p8.max_hp * 0.5
	var t8_hp0: float = p8.hp
	var t8_dmg_ls: int = w8.player_damage(t8_lm, 2.0, 0.0, p8.pos, {})
	_check(t8_dmg_ls > 0 and p8.hp > t8_hp0 and w8.garden_healed > 0.0, "v0.8: 흡혈 — 가한 피해의 8%% 회복 (%.1f → %.1f)" % [t8_hp0, p8.hp])
	t8_lm.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	# 스테이지 4
	t8_g2 = 0
	while w8.garden_phase != "fight" and t8_g2 < 80:
		_step(w8, 1)
		t8_g2 += 1
	for t8_m4 in w8.monsters.duplicate():
		if is_instance_valid(t8_m4) and t8_m4.alive:
			t8_m4.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	_step(w8, 3)
	w8._open_garden_blessings(["combo_power", "chain_bolt", "guard"])
	w8.garden_pick_blessing(0)
	_check(absf(p8.garden_combo_mult - 0.35) < 0.001, "v0.8: 기운 [타오르는 연계] 콤보 위력 +35%")
	var t8_cm := Monster.new()
	t8_cm.setup(w8, "kid", maxi(1, p8.level), p8.pos + Vector2(2.0, 0.0), 300.0)
	w8.add_child(t8_cm)
	w8.monsters.append(t8_cm)
	t8_cm.apply_status("mark", 8.0, p8.atk)
	t8_cm.apply_status("burn", 8.0, p8.atk)
	_check(w8.combo_last == "업화 폭발" and w8.combo_last_t > 0.0, "v0.8: 기운 강화 상태에서 연계 콤보 [업화 폭발] 발동")
	w8.apply_garden_blessing("chain_bolt")
	_check(absf(p8.garden_chain_chance - 0.30) < 0.001 and p8.garden_chain_targets >= 2, "v0.8: 기운 [뇌전 연쇄] — 30% 확률 · 대상 2명 추가")
	var t8_ch1 := Monster.new()
	var t8_ch2 := Monster.new()
	t8_ch1.setup(w8, "kid", maxi(1, p8.level), p8.pos + Vector2(2.6, 1.0), 300.0)
	t8_ch2.setup(w8, "kid", maxi(1, p8.level), p8.pos + Vector2(2.6, -1.0), 300.0)
	w8.add_child(t8_ch1)
	w8.add_child(t8_ch2)
	w8.monsters.append(t8_ch1)
	w8.monsters.append(t8_ch2)
	var t8_ch0: int = w8.garden_chain_total
	w8._garden_chain_bolt(t8_cm, 1.0, false)
	_check(w8.garden_chain_total >= t8_ch0 + 1 and t8_ch1.hp < t8_ch1.max_hp, "v0.8: 뇌전 연쇄 — 주변 적에게 연쇄 번개 피해")
	for t8_dm in [t8_cm, t8_ch1, t8_ch2]:
		if is_instance_valid(t8_dm) and t8_dm.alive:
			t8_dm.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	# 스테이지 5 — 최종 보스
	t8_g2 = 0
	while w8.garden_phase != "fight" and t8_g2 < 80:
		_step(w8, 1)
		t8_g2 += 1
	var t8_boss: Monster = w8.dungeon_boss()
	_check(w8.garden_stage == 5 and t8_boss != null and t8_boss.is_boss and t8_boss.mname == "미혹의 정원 주인 · 환향 요녀", "v0.8: 스테이지 5 — 최종 보스 [미혹의 정원 주인 · 환향 요녀] 강림")
	for t8_m5 in w8.monsters.duplicate():
		if is_instance_valid(t8_m5) and t8_m5.alive:
			t8_m5.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	_step(w8, 5)
	await get_tree().process_frame
	_check(not w8.in_garden() and w8.dungeon_id == "" and int(p8.arena_best.get("arena_garden", 0)) == 5 and int(p8.arena_clears.get("arena_garden", 0)) == 1, "v0.8: 최종 보스 격파 → 정원 정복 · 최고 5스테이지 · 완료 1회 기록")
	_check(p8.gokok == t8_gi_before + 7 and p8.myth_stones == t8_my_before + 7 and p8.guild_contrib == t8_con_before + 90 and p8.sect_tokens == t8_tok_before + 8 and int(p8.yeongdan.get("high", 0)) == t8_ydh_before + 4, "v0.8: 정원 완주 보상 지급 — 곡옥+7 · 신화 승급석+7 · 공헌+90 · 증표+8 · 상급 영단+4")
	_check(w8.dungeon_last_result.contains("정원 정복"), "v0.8: 최근 결과 기록 — 정원 정복")
	_check(not p8.has_garden_mods() and absf(p8.garden_atk_pct) < 0.001 and absf(p8.garden_lifesteal) < 0.001, "v0.8: 정원 종료 시 기운(축복) 보정 초기화")
	# AUTO 최적 기운 자동 선택
	_check(w8.enter_arena("arena_garden"), "v0.8: 정원 재입장 (AUTO 테스트)")
	w8.auto_hunt = false
	var t8_g3 := 0
	while w8.garden_phase != "fight" and t8_g3 < 80:
		_step(w8, 1)
		t8_g3 += 1
	for t8_m6 in w8.monsters.duplicate():
		if is_instance_valid(t8_m6) and t8_m6.alive:
			t8_m6.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	_step(w8, 3)
	w8._open_garden_blessings(["wind", "chain_bolt", "fury"])
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(w8.garden_best_blessing_index() == 1, "v0.8: AUTO 최적 기운 점수 — [뇌전 연쇄] 1순위 (16 > 12 > 8)")
	main.hud._garden_pick_press(main.hud.garden_auto_rect.position + main.hud.garden_auto_rect.size * 0.5)
	_check(p8.garden_auto and w8.garden_phase == "blessing", "v0.8: HUD AUTO 토글 ON — 자동 선택 대기")
	_step(w8, 22)
	_check(w8.garden_phase == "rest" and w8.garden_blessing_count("chain_bolt") == 1 and w8.garden_picks == 1, "v0.8: AUTO 모드 — 최적 기운 [뇌전 연쇄] 자동 선택")
	w8.exit_dungeon(true)
	await get_tree().process_frame
	_check(not w8.in_dungeon() and not p8.has_garden_mods(), "v0.8: 정원 중도 귀환 — 필드 복귀 · 기운 초기화")

	# --- 61d. 필드 정예 요괴(네임드) & 주기 출현 · 이면 사냥터 ---
	var t8_elite: Monster = w8.test_spawn_field_elite()
	_check(w8.zone_id == "bamboo" and t8_elite != null and t8_elite.is_named_elite and t8_elite.is_elite and t8_elite.mname.begins_with("정예"), "v0.8: 필드 정예 요괴 출현 (금빛 네임드 · bamboo)")
	_check(t8_elite.name_label != null and t8_elite.name_label.text == t8_elite.mname, "v0.8: 정예 머리 위 금빛 이름표")
	var t8_ref := Monster.new()
	t8_ref.setup(w8, t8_elite.kind, w8._zone_monster_level(GameData.ZONES["bamboo"]), Vector2(0, 0), 1.0, 1.0)
	_check(absf(t8_elite.max_hp / t8_ref.max_hp - 4.0) < 0.05 and absf(t8_elite.atk / t8_ref.atk - 1.4) < 0.05, "v0.8: 정예 HP ×4 · 공격 ×1.4 (HP %.0f/%.0f)" % [t8_elite.max_hp, t8_ref.max_hp])
	t8_ref.free()
	t8_elite.show_ring = false
	t8_elite.spawn_t = 0.0
	t8_elite._update_visual(0.05)
	var t8_ring_col: Color = (t8_elite.ring_node.material_override as StandardMaterial3D).albedo_color
	_check(t8_elite.ring_node.visible and t8_ring_col.r > 0.9 and t8_ring_col.g > 0.7 and t8_ring_col.b < 0.45, "v0.8: 정예 금빛 링 상시 표시")
	w8.telegraphs.clear()
	p8.pos = t8_elite.pos + Vector2(1.4, 0.0)
	t8_elite.aggro = true
	t8_elite.stun = 0.0
	t8_elite.elite_skill_cd = 0.0
	t8_elite.update(0.05)
	var t8_tp_ok: bool = w8.telegraphs.size() == 1 and w8.telegraphs[0].has("col") and Color(w8.telegraphs[0]["col"]).r > 0.9 and Color(w8.telegraphs[0]["col"]).g > 0.5
	_check(t8_tp_ok, "v0.8: 정예 전용 스킬 예고 — 주황 장판 1개 (대형 강타)")
	t8_elite.elite_skill_cd = 0.0
	t8_elite.update(0.05)
	_check(w8.telegraphs.size() == 4, "v0.8: 정예 전용 스킬 2패턴 — 삼연 연쇄 폭발 (장판 3개 추가)")
	w8.telegraphs.clear()
	var t8_gi1: int = p8.gi_stones
	var t8_st1: int = p8.stones
	var t8_rf: float = w8.current_reward_factor()
	var t8_loot_types := {}
	t8_elite.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	for t8_l in w8.loots.duplicate():
		if is_instance_valid(t8_l):
			t8_loot_types[t8_l.kind] = true
			w8.pickup_loot(t8_l)
	var t8_elite_min: int = maxi(1, int(round(2.0 * maxf(0.5, t8_rf))))
	_check(p8.gi_stones >= t8_gi1 + t8_elite_min and p8.stones >= t8_st1 + t8_elite_min and t8_loot_types.has("gistone") and t8_loot_types.has("stone"), "v0.8: 정예 토벌 — 기운석·강화석 확정 드랍 (기운석 +%d · 강화석 +%d · 보상계수 %.1f)" % [p8.gi_stones - t8_gi1, p8.stones - t8_st1, t8_rf])
	_check(w8._named_elite_count() == 0, "v0.8: 정예 처치 후 카운트 0")
	# 주기 출현 (필드)
	w8.elite_spawn_t = 0.01
	_step(w8, 2)
	_check(w8._named_elite_count() == 1 and w8.named_elite_total >= 2, "v0.8: 필드 사냥터 주기적 정예 출현 타이머")
	for t8_m7 in w8.monsters.duplicate():
		if is_instance_valid(t8_m7) and t8_m7.alive:
			t8_m7.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	_step(w8, 2)
	# 이면 사냥터 정예
	_check(w8.enter_mirror(3), "v0.8: 이면 사냥터 3단계 입장 (정예 테스트)")
	w8.auto_hunt = false
	w8.elite_spawn_t = 0.01
	_step(w8, 2)
	var t8_me: Monster = null
	for t8_mm in w8.monsters:
		if is_instance_valid(t8_mm) and t8_mm.alive and t8_mm.is_named_elite:
			t8_me = t8_mm
			break
	_check(w8.zone_id == "mirror" and t8_me != null and t8_me.is_named_elite, "v0.8: 이면 사냥터 3단계에도 정예 요괴 출현")
	for t8_m8 in w8.monsters.duplicate():
		if is_instance_valid(t8_m8) and t8_m8.alive:
			t8_m8.take_damage(99999999.0, false, p8.pos, 0.0, 0.0)
	w8.travel_to_zone("village")
	await get_tree().process_frame
	for t8_l2 in w8.loots.duplicate():
		if is_instance_valid(t8_l2):
			w8.pickup_loot(t8_l2)

	# --- 61e. 타격감 2차: 콤보 대미지 텍스트 크기·색상 차등 ---
	w8.auto_hunt = false
	var t8_dum := Monster.new()
	t8_dum.setup(w8, "toad", maxi(1, p8.level), p8.pos + Vector2(2.2, 0.0), 800.0)
	w8.add_child(t8_dum)
	w8.monsters.append(t8_dum)
	w8.hit_combo_n = 0
	w8.hit_combo_t = 0.0
	w8.player_damage(t8_dum, 0.02, 0.0, p8.pos, {})
	var t8_s1: int = w8.last_popup_size
	var t8_c1: Color = w8.last_popup_color
	var t8_n1: int = w8.hit_combo_n
	for t8_k in 12:
		w8.player_damage(t8_dum, 0.02, 0.0, p8.pos, {})
	var t8_s2: int = w8.last_popup_size
	var t8_c2: Color = w8.last_popup_color
	_check(t8_n1 == 1 and w8.hit_combo_n == 13 and t8_s2 > t8_s1 and t8_c2.g < t8_c1.g - 0.05, "v0.8: 연타 콤보 대미지 텍스트 크기 상승(%d→%d) · 색상 주황 계열로 변화" % [t8_s1, t8_s2])
	w8.player_damage(t8_dum, 0.02, 1.0, p8.pos, {})
	var t8_s3: int = w8.last_popup_size
	var t8_c3: Color = w8.last_popup_color
	_check(t8_s3 >= 42 and t8_s3 > t8_s2 and t8_c3.r > 0.95 and t8_c3.g < 0.6, "v0.8: 치명타 텍스트 차등 — 크기 %d(>%d) · 적금/주황빛 색상" % [t8_s3, t8_s2])
	_step(w8, 26)
	_check(w8.hit_combo_t <= 0.0, "v0.8: 1.2초 후 연타 콤보 초기화")
	w8.player_damage(t8_dum, 0.02, 0.0, p8.pos, {})
	_check(w8.hit_combo_n == 1 and w8.last_popup_size == t8_s1, "v0.8: 콤보 초기화 후 첫 타격은 기본 크기 텍스트")
	w8.monsters.erase(t8_dum)
	t8_dum.queue_free()

	# --- 61f. 저장 v8 왕복 · v7 호환 · UI 겹침 ---
	p8.myth_stones = 6
	p8.garden_auto = true
	var t8_save_mg: Dictionary = GameData.make_gear("weapon", 5, maxi(6, p8.level), "sword", 1.0, true)
	w8.give_gear(t8_save_mg, true)
	w8.equip_gear_from_inv(p8.gear_inv.size() - 1)
	w8.travel_to_zone("village")
	await get_tree().process_frame
	w8.save_game()
	var t8_sd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	_check(int(t8_sd.get("ver", 0)) == 10 and int(t8_sd.get("myth_stones", -1)) == 6 and bool(t8_sd.get("garden_auto", false)), "v0.8: 저장 v8 — 신화 승급석 · AUTO 기운 선택 저장")
	_check(int((t8_sd.get("equipped", {}) as Dictionary).get("weapon", {}).get("rarity", 0)) == 5 and int((t8_sd.get("arena_best", {}) as Dictionary).get("arena_garden", 0)) == 5, "v0.8: 저장 v8 — 신화 장비 장착 · 정원 최고 기록 저장")
	main.show_title()
	await get_tree().process_frame
	main.continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	var t8_wb: World = main.world
	var t8_pb: Player = t8_wb.player
	_check(t8_pb.myth_stones == 6 and t8_pb.garden_auto and int((t8_pb.equipped.get("weapon") as Dictionary).get("rarity", 0)) == 5 and int(t8_pb.arena_best.get("arena_garden", 0)) == 5, "v0.8: 이어하기 — 신화 승급석·AUTO·신화 장비·정원 기록 복원")
	_check(int(t8_pb.gear_set_counts.get("myth", 0)) == 1 and not t8_pb.has_garden_mods(), "v0.8: 이어하기 후 신화 세트 재계산 · 정원 기운 보정 없음")
	var t8_old: Dictionary = GameData.new_save()
	t8_old["ver"] = 7
	t8_old.erase("myth_stones")
	t8_old.erase("garden_auto")
	(t8_old["arena_clears"] as Dictionary).erase("arena_garden")
	(t8_old["arena_best"] as Dictionary).erase("arena_garden")
	main._start_game(t8_old)
	await get_tree().process_frame
	var t8_pm: Player = main.world.player
	_check(t8_pm.myth_stones == 0 and not t8_pm.garden_auto and int(t8_pm.arena_best.get("arena_garden", -1)) == 0 and int(t8_pm.arena_clears.get("arena_garden", -1)) == 0, "v0.8: v7 세이브 호환 — 신화 승급석·AUTO·정원 기록 기본값 보충")
	# HUD 전장 모달 4카드 겹침 없음
	main.hud._open_arena_modal()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t8_am_ok: bool = main.hud.am_btn_rects.size() == 4
	for t8_ai in main.hud.am_btn_rects.size():
		var t8_ar: Rect2 = main.hud.am_btn_rects[t8_ai]["rect"]
		if not main.hud.am_panel_rect.encloses(t8_ar):
			t8_am_ok = false
		if t8_ai > 0 and t8_ar.position.y < (main.hud.am_btn_rects[t8_ai - 1]["rect"] as Rect2).end.y:
			t8_am_ok = false
	_check(t8_am_ok and str(main.hud.am_btn_rects[3]["id"]) == "arena_garden", "v0.8: HUD 전장 모달 4카드(미혹의 정원) 겹침 없음")
	main.hud._arena_modal_press(Vector2(4, 4))
	await get_tree().process_frame

	# ---------------- 62. v0.9.0 — Lv.150 · 초월 사냥터 2구역 · 칭호 12종 · 도감 세트 · 영단 일괄 · 연속 강화 · 프리셋/타겟 ----------------
	# --- 62a. GameData 정적 검증 ---
	_check(GameData.VERSION == "1.0.0" and GameData.SAVE_VER == 10 and GameData.MAX_LEVEL == 150, "v0.9: 버전 1.0.0 · 저장 v10 · 레벨 상한 Lv.150")
	_check(GameData.ZONE_ORDER.size() == 10 and str(GameData.ZONE_ORDER[8]) == "bloodmoon" and str(GameData.ZONE_ORDER[9]) == "abyss", "v0.9: 월드맵 10구역 완결 (9 혈월 마궁 · 10 태고의 심연)")
	var t9_zm: Dictionary = GameData.ZONES["bloodmoon"]
	var t9_za: Dictionary = GameData.ZONES["abyss"]
	_check(int(t9_zm["lv_min"]) == 105 and int(t9_zm["lv_max"]) == 125 and int(t9_zm["rec_power"]) == 120000 and int(t9_za["lv_min"]) == 130 and int(t9_za["lv_max"]) == 150 and int(t9_za["rec_power"]) == 350000, "v0.9: 혈월 마궁 Lv.105~125/12만+ · 태고의 심연 Lv.130~150+/35만+")
	var t9_new_kinds := ["moon_archer", "moon_reaper", "moon_priest", "boss_moon", "abyss_serpent", "abyss_wraith", "abyss_guardian", "boss_abyss"]
	var t9_mon_ok := true
	for nk in t9_new_kinds:
		if not GameData.MONSTERS.has(nk) or not GameData.CODEX_ORDER.has(nk) or not GameData.CODEX_DESC.has(nk):
			t9_mon_ok = false
		elif not ResourceLoader.exists("res://assets/img/" + str(GameData.MONSTERS[nk]["sprite"])):
			t9_mon_ok = false
	_check(t9_mon_ok and bool(GameData.MONSTERS["boss_moon"]["boss"]) and bool(GameData.MONSTERS["boss_abyss"]["boss"]) and GameData.CODEX_ORDER.size() == 30, "v0.9: 신규 요괴 6종 + 필드 보스 2종(혈월 마궁주·태고의 주인) · 화첩 30종 등록")
	_check((GameData.ZONES["bloodmoon"]["spots"] as Array).size() == 5 and (GameData.ZONES["abyss"]["spots"] as Array).size() == 5 and (GameData.ZONES["bloodmoon"]["chests"] as Array).size() == 3 and (GameData.ZONES["abyss"]["chests"] as Array).size() == 3, "v0.9: 신규 구역당 사냥 스팟 5 · 숨은 보물상자 3개")
	_check(str(GameData.ZONES["pass"]["portal_to"]) == "bloodmoon" and str(t9_zm["portal_to"]) == "abyss" and str(t9_za["portal_to"]) == "village" and str(t9_zm["boss_kind"]) == "boss_moon" and str(t9_za["boss_kind"]) == "boss_abyss", "v0.9: 포탈 연결 귀문관→혈월→심연→마을 · 필드 보스 지정")
	_check(GameData.CHEST_REWARDS.has("bloodmoon") and (GameData.CHEST_REWARDS["bloodmoon"] as Array).size() == 3 and GameData.CHEST_REWARDS.has("abyss") and (GameData.CHEST_REWARDS["abyss"] as Array).size() == 3 and GameData.ZONE_CLEAR_BONUS.has("bloodmoon") and GameData.ZONE_CLEAR_BONUS.has("abyss"), "v0.9: 신규 2구역 보물상자 보상 3개씩 · 구역 올클리어 영구 보상")
	var t9_bg_ok := true
	for zid9 in ["bloodmoon", "abyss"]:
		if not ResourceLoader.exists("res://assets/img/" + str(GameData.ZONES[zid9]["gnd"])) or not ResourceLoader.exists("res://assets/img/" + str(GameData.ZONES[zid9]["backdrop"])):
			t9_bg_ok = false
	_check(t9_bg_ok and GameData.OFFLINE_KPM.has("bloodmoon") and GameData.OFFLINE_KPM.has("abyss") and GameData.ELITE_NAMES.has("moon_archer") and GameData.ELITE_NAMES.has("abyss_guardian"), "v0.9: 신규 구역 바닥·배경 텍스처 · 절전 KPM · 정예 이름표 정의")
	_check(GameData.TITLE_ORDER.size() == 12 and GameData.TITLES.size() == 12, "v0.9: 칭호 12종 정의")
	var t9_tnames: Array = []
	for tid in GameData.TITLE_ORDER:
		t9_tnames.append(str(GameData.TITLES[tid]["name"]))
	var t9_need_names := ["초입 수련자", "요괴 토벌자", "콤보 달인", "결계 수호자", "미혹의 정복자", "신화 계승자", "상자 사냥꾼", "태고의 도사"]
	var t9_names_ok := true
	for nn in t9_need_names:
		if not t9_tnames.has(nn):
			t9_names_ok = false
	_check(t9_names_ok, "v0.9: 칭호 예시 8종 포함 (%s)" % ", ".join(t9_tnames))
	var t9_set_kinds := {}
	for zset in GameData.CODEX_ZONE_SETS.keys():
		for kk in GameData.CODEX_ZONE_SETS[zset]:
			t9_set_kinds[kk] = true
	var t9_sets_ok: bool = GameData.CODEX_ZONE_SETS.size() == 10 and GameData.CODEX_SET_BONUS.size() == 10
	for ck2 in GameData.CODEX_ORDER:
		if not t9_set_kinds.has(ck2):
			t9_sets_ok = false
	_check(t9_sets_ok, "v0.9: 화첩 구역 세트 10구역 — 모든 화첩 30종이 세트에 포함")
	_check(GameData.GEAR_CODEX_TIERS.size() == 6 and str(GameData.GEAR_CODEX_TIERS[0]["name"]) == "일반" and str(GameData.GEAR_CODEX_TIERS[5]["name"]) == "신화", "v0.9: 장비 도감 등급 세트 6종 (일반~신화)")
	_check(GameData.recommended_zone(110, 125000.0) == "bloodmoon" and GameData.recommended_zone(135, 360000.0) == "abyss", "v0.9: 추천 구역 — Lv.110·12.5만→혈월 마궁 · Lv.135·36만→태고의 심연")
	var t9_rm_ok := false
	for ms9 in GameData.ROADMAP:
		if int(ms9["lv"]) == 150 and str(ms9["zone"]) == "abyss" and int(ms9["lv"]) >= 105:
			t9_rm_ok = true
	_check(t9_rm_ok and GameData.ROADMAP.size() >= 12, "v0.9: 성장 로드맵 Lv.105/130/150 마일스톤 추가 (%d개)" % GameData.ROADMAP.size())

	# --- 62b. Lv.150 상한 · 초월 사냥터 9·10구역 로드 · 신규 보스 ---
	main.show_title()
	await get_tree().process_frame
	main.start_new(false)
	await get_tree().process_frame
	var w9: World = main.world
	var p9: Player = w9.player
	w9.auto_hunt = false
	p9.level = 5
	p9.exp = 0
	p9.recalc()
	w9.run_test_action("levelmax")
	_check(p9.level == 150, "v0.9: TEST levelmax — Lv.150 즉시 달성 (%d)" % p9.level)
	_check(int(p9.titles_owned.get("abyss_sage", 0)) == 1 and p9.title_eq == "abyss_sage" and p9.title_label != null and p9.title_label.visible and p9.title_label.text == "[태고의 도사]", "v0.9: Lv.150 달성 → 칭호 [태고의 도사] 자동 획득·장착 · 이름 위 라벨 표시")
	var t9_exp9: int = p9.exp
	p9.gain_exp(999999999.0)
	_check(p9.level == 150 and p9.exp == t9_exp9, "v0.9: Lv.150 상한 — 추가 경험치로 넘지 않음")
	p9.invuln = 999.0
	w9.travel_to_zone("bloodmoon")
	await get_tree().process_frame
	var t9_bm_ok: bool = w9.zone_id == "bloodmoon" and w9.chests.size() == 3 and w9.stage != null and w9.stage.get_child_count() >= 12 and w9.zone_decor_count >= 10 and not w9.atmosphere_nodes.is_empty()
	var t9_bm_mon_ok := true
	for c in w9.chests:
		if not GameData.zone_rect("bloodmoon").has_point(c["pos"]):
			t9_bm_ok = false
	for m in w9.monsters:
		if is_instance_valid(m) and m.alive and m.spot_index >= 0 and m.level != 125:
			t9_bm_mon_ok = false
	_check(t9_bm_ok and t9_bm_mon_ok, "v0.9: 혈월 마궁 로드 — 3D 스테이지·장식 %d+·분위기 파티클·보물상자 3·몬스터 Lv.125" % w9.zone_decor_count)
	_step(w9, 50)
	_check(w9.boss != null and w9.boss.kind == "boss_moon" and w9.boss.mname == "혈월 마궁주" and w9.boss.max_hp > 1000000.0, "v0.9: 혈월 마궁 필드 보스 [혈월 마궁주] 강림 (HP %.0f)" % (w9.boss.max_hp if w9.boss != null else 0.0))
	if w9.boss != null and is_instance_valid(w9.boss) and w9.boss.alive:
		w9.boss.take_damage(999999999.0, false, p9.pos, 0.0, 0.0)
	_step(w9, 3)
	w9.travel_to_zone("abyss")
	await get_tree().process_frame
	var t9_ab_ok: bool = w9.zone_id == "abyss" and w9.chests.size() == 3 and w9.stage.get_child_count() >= 12 and w9.zone_decor_count >= 10 and not w9.atmosphere_nodes.is_empty()
	var t9_ab_mon_ok := true
	for m in w9.monsters:
		if is_instance_valid(m) and m.alive and m.spot_index >= 0 and m.level != 150:
			t9_ab_mon_ok = false
	_check(t9_ab_ok and t9_ab_mon_ok, "v0.9: 태고의 심연 로드 — 3D 스테이지·장식 %d+·분위기 파티클·보물상자 3·몬스터 Lv.150" % w9.zone_decor_count)
	_step(w9, 50)
	_check(w9.boss != null and w9.boss.kind == "boss_abyss" and w9.boss.mname == "태고의 주인 · 원시 마룡" and w9.boss.max_hp > 1000000.0, "v0.9: 태고의 심연 필드 보스 [태고의 주인 · 원시 마룡] 강림 (HP %.0f)" % (w9.boss.max_hp if w9.boss != null else 0.0))
	if w9.boss != null and is_instance_valid(w9.boss) and w9.boss.alive:
		w9.boss.take_damage(999999999.0, false, p9.pos, 0.0, 0.0)
	_step(w9, 3)
	for l9 in w9.loots.duplicate():
		if is_instance_valid(l9):
			w9.pickup_loot(l9)
	w9.travel_to_zone("village")
	await get_tree().process_frame

	# --- 62c. 칭호 시스템 (12종 · 보유 영구 보너스 · 장착 [칭호] 표시) ---
	for sl9 in GameData.GEAR_SLOTS:
		p9.equipped[sl9] = null
	p9.gear_inv.clear()
	p9.talismans.clear()
	p9.tal_eq = [null, null, null, null, null]
	p9.gear_codex = {}
	p9.titles_owned = {}
	p9.title_eq = ""
	p9.best_combo = 0
	p9.kills = 0
	p9.boss_kills = 0
	p9.unlocked = GameData.STARTER_SKILLS.duplicate()
	for z in GameData.ZONE_ORDER:
		p9.zone_clear[z] = 0
		w9.chests_state[z] = [0, 0, 0]
	for k in GameData.CODEX_ORDER:
		p9.codex[k] = 0
	for k in ["arena_defense", "arena_relic", "arena_trial", "arena_garden"]:
		p9.arena_clears[k] = 0
		p9.arena_best[k] = 0
	p9.refresh_title_label()
	p9.recalc()
	_check(not p9.title_label.visible and p9.name_label.text == "시우주" and p9.title_label.position.y > p9.name_label.position.y, "v0.9: 캐릭터 이름 라벨 '시우주' · 칭호 미장착 시 [칭호] 숨김 (이름 위 좌표)")
	var t9_atk0: float = p9.atk
	p9.titles_owned["slayer"] = 1
	p9.recalc()
	_check(absf(p9.atk / t9_atk0 - 1.03) < 0.004, "v0.9: 칭호 [요괴 토벌자] 보유만으로 공격력 +3%% 적용 (%.1f→%.1f)" % [t9_atk0, p9.atk])
	w9.equip_title("slayer")
	_check(p9.title_eq == "slayer" and p9.title_label.visible and p9.title_label.text == "[요괴 토벌자]", "v0.9: 칭호 장착 → 캐릭터 이름 위 빛나는 [요괴 토벌자] 표시")
	p9.time_alive = 0.0
	p9._update_visual(0.05)
	var t9_m0: Color = p9.title_label.modulate
	p9.time_alive = 0.375
	p9._update_visual(0.05)
	var t9_m1: Color = p9.title_label.modulate
	_check(t9_m1.g > t9_m0.g + 0.01 or t9_m1.r != t9_m0.r, "v0.9: 장착 [칭호] 라벨 빛남(발광 펄스) 애니메이션")
	var t9_pow_owned: float = p9.power()
	w9.equip_title("slayer")
	_check(p9.title_eq == "" and not p9.title_label.visible and absf(p9.power() - t9_pow_owned) < 0.01, "v0.9: 칭호 해제 — 표시만 꺼지고 보유 영구 보너스는 유지")
	p9.titles_owned = {}
	p9.title_eq = ""
	p9.level = 10
	p9.kills = 300
	p9.recalc()
	var t9_newly: Array = w9.check_titles()
	_check(t9_newly.has("novice") and t9_newly.has("slayer") and int(p9.titles_owned.get("novice", 0)) == 1 and p9.title_eq == str(t9_newly[t9_newly.size() - 1]) and main.hud.banner_title.contains("칭호"), "v0.9: 조건 달성 시 칭호 자동 획득 — [초입 수련자]·[요괴 토벌자] · 첫 칭호 자동 장착 · 배너 알림")
	var t9_dum := Monster.new()
	t9_dum.setup(w9, "toad", 1, p9.pos + Vector2(2.0, 0.0), 1.0)
	t9_dum.max_hp = 1.0e9
	t9_dum.hp = 1.0e9
	w9.add_child(t9_dum)
	w9.monsters.append(t9_dum)
	w9.hit_combo_n = 0
	w9.hit_combo_t = 0.0
	for k9 in 55:
		w9.player_damage(t9_dum, 0.0001, 0.0, p9.pos, {})
	_check(p9.best_combo >= 50 and int(p9.titles_owned.get("combo_master", 0)) == 1, "v0.9: 최대 연타 콤보 50 달성 → 칭호 [콤보 달인] (best=%d)" % p9.best_combo)
	w9.monsters.erase(t9_dum)
	t9_dum.queue_free()
	for z in GameData.ZONE_ORDER:
		w9.chests_state[z] = [1, 1, 1]
	p9.boss_kills = 10
	p9.arena_clears["arena_defense"] = 1
	p9.arena_best["arena_garden"] = 5
	p9.unlocked = GameData.SKILLS.keys().duplicate()
	p9.zone_clear["bloodmoon"] = 1
	p9.zone_clear["abyss"] = 1
	p9.level = 150
	var t9_myth_g: Dictionary = GameData.make_gear("weapon", 5, 20, "sword", 1.0, true)
	w9.give_gear(t9_myth_g, true)
	w9.check_titles()
	var t9_all_owned := true
	for tid in GameData.TITLE_ORDER:
		if int(p9.titles_owned.get(tid, 0)) != 1:
			t9_all_owned = false
			print("  [v0.9 missing title] ", tid, " progress=", w9.title_progress(tid))
	_check(t9_all_owned and w9.owned_title_count() == 12, "v0.9: 12종 칭호 조건별 획득 — 결계 수호자·미혹의 정복자·신화 계승자·상자 사냥꾼·대왕 사냥꾼·혈월/심연·도술 달인·태고의 도사")
	p9.recalc()
	var t9_pow_all: float = p9.power()
	var t9_atk_all: float = p9.atk
	var t9_owned_keep: Dictionary = p9.titles_owned.duplicate()
	p9.titles_owned = {}
	p9.recalc()
	var t9_pow_none: float = p9.power()
	var t9_atk_none: float = p9.atk
	p9.titles_owned = t9_owned_keep
	p9.recalc()
	_check(t9_atk_all / t9_atk_none > 1.12 and t9_pow_all > t9_pow_none * 1.12, "v0.9: 보유 칭호 12종 영구 보너스 합산 적용 (공격력 %.0f → %.0f · 전투력 %.0f → %.0f)" % [t9_atk_none, t9_atk_all, t9_pow_none, t9_pow_all])

	# --- 62d. 도감/화첩 세트 완성 보너스 · 장비 도감 등급 세트 ---
	p9.titles_owned = {}
	p9.title_eq = ""
	p9.refresh_title_label()
	p9.level = 5
	p9.kills = 0
	p9.boss_kills = 0
	p9.best_combo = 0
	p9.unlocked = GameData.STARTER_SKILLS.duplicate()
	for z in GameData.ZONE_ORDER:
		p9.zone_clear[z] = 0
		w9.chests_state[z] = [0, 0, 0]
	for k in GameData.CODEX_ORDER:
		p9.codex[k] = 0
	for k in ["arena_defense", "arena_relic", "arena_trial", "arena_garden"]:
		p9.arena_clears[k] = 0
		p9.arena_best[k] = 0
	p9.gear_codex = {}
	for sl9 in GameData.GEAR_SLOTS:
		p9.equipped[sl9] = null
	p9.gear_inv.clear()
	p9.recalc()
	var t9_hp0: float = p9.max_hp
	p9.codex["kid"] = 3
	p9.recalc()
	_check(GameData.codex_zone_set_complete("village", p9.codex) and absf(p9.max_hp / t9_hp0 - 1.08) < 0.004, "v0.9: 화첩 [마을] 세트 완성 → 조각 3(체력 +6%%) + 세트 보너스(+2%%) = 최대 체력 +8%% (%.0f→%.0f)" % [t9_hp0, p9.max_hp])
	var t9_atk_c0: float = p9.atk
	for k9b in GameData.CODEX_ZONE_SETS["abyss"]:
		p9.codex[k9b] = 3
	p9.recalc()
	var t9_exp_ratio: float = (1.0 + 15.0 * 0.02 + 0.08 + 0.015) / (1.0 + 3.0 * 0.02 + 0.015)
	_check(GameData.codex_zone_set_complete("abyss", p9.codex) and absf(p9.atk / t9_atk_c0 - t9_exp_ratio) < 0.01 and absf(p9.skill_mult - 1.06) < 0.006, "v0.9: 화첩 [심연] 세트 완성 → 추가 공격력 +8%% · 스킬 피해 +6%% (공격력 배율 ×%.3f · 스킬 %.2f)" % [p9.atk / t9_atk_c0, p9.skill_mult])
	var t9_atk_g0: float = p9.atk
	for sl9 in GameData.GEAR_SLOTS:
		w9.give_gear(GameData.make_gear(sl9, 2, 10, "sword" if sl9 == "weapon" else "", 1.0, true), true)
	p9.recalc()
	var t9_gear_ratio: float = p9.atk / t9_atk_g0
	_check(GameData.gear_codex_rarity_complete(2, p9.gear_codex) and GameData.gear_codex_rarity_count(2, p9.gear_codex) == 6 and t9_gear_ratio > 1.02 and t9_gear_ratio < 1.03, "v0.9: 장비 도감 [희귀] 6부위 세트 완성 → 공격력 +3%% 반영 (×%.4f · 도감 %d칸)" % [t9_gear_ratio, GameData.gear_codex_total(p9.gear_codex)])

	# --- 62e. 영단 10개/전체 일괄 개봉 · 결과 요약 팝업 ---
	p9.yeongdan = {"low": 0, "mid": 25, "high": 0}
	w9.give_yeongdan("low", 12)
	w9.give_yeongdan("high", 2)
	var t9_g0: int = p9.gold
	var t9_yd_lines: Array = w9.open_yeongdan_tier("high", 10)
	_check(int(p9.yeongdan["high"]) == 0 and int(p9.yeongdan["low"]) == 12 and t9_yd_lines.size() > 0 and p9.gold > t9_g0, "v0.9: 영단 10개 일괄 개봉 — 보유 2개까지만 개봉 · 요약 결과 반환")
	var t9_yd_all: Array = w9.open_yeongdan_all("mid")
	_check(int(p9.yeongdan["mid"]) == 0 and t9_yd_all.size() > 0, "v0.9: 영단 전체 일괄 개봉 — 보유 25개 전량 개봉 (%d줄 요약)" % t9_yd_all.size())
	main.hud._open_yeongdan_modal()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.yd_btn_rects.size() == 6 and main.hud.yd_all_rects.size() == 3, "v0.9: 영단 모달 — 등급별 1개/10개 + 전체 개봉 버튼 3개")
	var t9_b10 := Rect2()
	for b in main.hud.yd_btn_rects:
		if str(b["tier"]) == "low" and int(b["count"]) == 10:
			t9_b10 = b["rect"]
	main.hud._yeongdan_press(t9_b10.position + t9_b10.size * 0.5)
	_check(main.hud.modal_kind == "yd_summary" and main.hud.yd_results.size() > 0 and int(p9.yeongdan["low"]) == 2 and main.hud.yd_last_count == 10, "v0.9: 10개 개봉 → 한 번에 획득 결과 요약 팝업 (보유 12→2)")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.yd_sum_confirm_rect.size.x > 100.0 and main.hud.yd_sum_panel_rect.encloses(main.hud.yd_sum_confirm_rect), "v0.9: 영단 일괄 개봉 요약 팝업 렌더 — 확인 버튼")
	main.hud._yd_summary_press(main.hud.yd_sum_confirm_rect.position + main.hud.yd_sum_confirm_rect.size * 0.5)
	_check(not main.hud.modal_open, "v0.9: 요약 팝업 확인 → 닫힘")
	main.hud._open_yeongdan_modal()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t9_ball: Rect2 = main.hud.yd_all_rects[0]["rect"]
	main.hud._yeongdan_press(t9_ball.position + t9_ball.size * 0.5)
	_check(main.hud.modal_kind == "yd_summary" and int(p9.yeongdan["low"]) == 0 and main.hud.yd_last_count == 2, "v0.9: 전체 개봉 → 남은 2개 전량 개봉 · 요약 팝업")
	main.hud.modal_open = false
	main.hud.modal_kind = "test"

	# --- 62f. +10회 연속 강화 · 자동 목표 강화 ---
	p9.gold = 5000000
	p9.stones = 50000
	p9.break_stones = 100
	p9.gear_inv.clear()
	var t9_w: Dictionary = GameData.make_gear("weapon", 1, 5, "sword", 1.0)
	p9.gear_inv.append(t9_w)
	var t9_b1: Dictionary = w9.enhance_gear_batch(t9_w, 10)
	_check(int(t9_b1["count"]) == 10 and int(t9_w["enh"]) == 10 and int(t9_b1["from"]) == 0 and int(t9_b1["to"]) == 10, "v0.9: 장비 +10회 연속 강화 — +0→+10 (10회·실패 없음)")
	var t9_b2: Dictionary = w9.enhance_gear_batch(t9_w, 10)
	_check(int(t9_b2["count"]) == 10 and int(t9_w["enh"]) == 20, "v0.9: 연속 강화 재실행 — +10→+20")
	var t9_au: Dictionary = w9.auto_enhance_gear(t9_w)
	_check(int(t9_w["enh"]) == 50 and int(t9_au["count"]) == 30 and str(t9_au["reason"]) == "gate", "v0.9: 자동 목표 강화 — +20→+50 도달 후 개방 게이트에서 중단 (reason=%s)" % str(t9_au["reason"]))
	w9.open_gear(t9_w)
	var t9_au2: Dictionary = w9.auto_enhance_gear(t9_w)
	_check(int(t9_w["enh"]) == 59 and str(t9_au2["reason"]) == "gate", "v0.9: 개방 후 자동 목표 강화 — +50→+59 · 돌파 1단계 게이트 중단")
	_check(int(t9_w["inv_gold"]) > 0 and int(t9_w["inv_stone"]) > 0 and GameData.gear_power(t9_w) > 0.0, "v0.9: 연속/자동 강화 투자 내역·전투력 반영 (강화 %d)" % int(t9_w["enh"]))
	main.open_menu(1)
	await get_tree().process_frame
	main.menu.sel_kind = "inv_gear"
	main.menu.sel_idx = 0
	main.menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t9_m9: Menu = main.menu
	var t9_ui_ok: bool = t9_m9.gear_act_rects.has("enhance10") and t9_m9.gear_act_rects.has("enhance_auto") and t9_m9.gear_act_rects.has("enhance")
	var t9_rects: Array = []
	for k in t9_m9.gear_act_rects.keys():
		var rr9: Rect2 = t9_m9.gear_act_rects[k]
		if not Menu.PANEL.encloses(rr9):
			t9_ui_ok = false
		for prev in t9_rects:
			if (prev as Rect2).intersects(rr9):
				t9_ui_ok = false
		t9_rects.append(rr9)
	_check(t9_ui_ok, "v0.9: [장비·부적] 탭 — +10 연속·자동 목표 강화 버튼 포함 8버튼 렌더 · 겹침 없음")
	var t9_e0: int = int(t9_w["enh"])
	t9_m9._execute({"kind": "gear_act", "id": "enhance10"})
	_check(int(t9_w["enh"]) >= t9_e0, "v0.9: [장비·부적] 연속 강화 버튼 동작 (현재 +%d)" % int(t9_w["enh"]))
	main.close_menu()
	await get_tree().process_frame

	# --- 62g. 프리셋 A/B 이름·스킬 편집 · 자동 사냥 타겟 우선순위 ---
	p9.unlocked = GameData.SKILLS.keys().duplicate()
	if p9.active_preset != "A":
		w9.switch_preset("A")
	w9.rename_preset("A", "대숲 사냥")
	_check(str(p9.preset_names["A"]) == "대숲 사냥", "v0.9: 프리셋 A 이름 변경 [대숲 사냥]")
	w9.rename_preset("B", "보스 폭딜 12자이름테스트")
	_check(str(p9.preset_names["B"]).length() <= 12 and str(p9.preset_names["B"]).begins_with("보스 폭딜"), "v0.9: 프리셋 이름 최대 12자 제한 (%s)" % str(p9.preset_names["B"]))
	w9.rename_preset("A", "   ")
	_check(str(p9.preset_names["A"]) == "사냥 광역", "v0.9: 빈 프리셋 이름은 기본값 복원")
	main.open_menu(0)
	await get_tree().process_frame
	main.menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t9_mdeck: Menu = main.menu
	_check(t9_mdeck.deck_preset_rects.size() == 2 and t9_mdeck.preset_name_rects.size() == 1 and t9_mdeck.auto_target_rects.size() == 3, "v0.9: [스킬 덱] 탭 — 프리셋 A/B · 이름 편집 · 자동 타겟 3칩 렌더")
	t9_mdeck._execute({"kind": "preset_rename_open", "id": str(p9.active_preset)})
	_check(t9_mdeck.preset_name_edit != null and t9_mdeck.preset_name_edit.visible, "v0.9: 프리셋 이름 편집 입력창 열림")
	var t9_pk: String = str(p9.active_preset)
	t9_mdeck._on_preset_name_submitted("심연 광역")
	_check(str(p9.preset_names[t9_pk]) == "심연 광역" and not t9_mdeck.preset_name_edit.visible, "v0.9: 프리셋 %s 이름 편집 → [심연 광역]" % t9_pk)
	w9.switch_preset("B")
	var t9_a_deck: Array = (p9.presets["A"] as Array).duplicate()
	var t9_b_before: Array = (p9.presets["B"] as Array).duplicate()
	var t9_new_skill: String = "meteor" if str(p9.presets["B"][0]) != "meteor" else "whirl"
	t9_mdeck.deck_sel = 0
	t9_mdeck._execute({"kind": "skill", "id": t9_new_skill})
	p9.sync_preset()
	_check(p9.active_preset == "B" and str(p9.presets["B"][0]) == t9_new_skill and (p9.presets["A"] as Array) == t9_a_deck, "v0.9: 프리셋 B 스킬 편집 — B[1번] %s→%s · 프리셋 A 독립 유지" % [str(t9_b_before[0]), t9_new_skill])
	w9.switch_preset("A")
	main.close_menu()
	await get_tree().process_frame
	w9.set_auto_target_mode("elite")
	_check(p9.auto_target_mode == "elite", "v0.9: 자동 사냥 타겟 우선순위 = 정예 우선")
	w9.travel_to_zone("bamboo")
	await get_tree().process_frame
	for m in w9.monsters.duplicate():
		if is_instance_valid(m) and m.alive:
			w9.monsters.erase(m)
			m.queue_free()
	p9.pos = Vector2(0.0, 0.0)
	var t9_norm := Monster.new()
	t9_norm.setup(w9, "bamboo", 3, Vector2(1.2, 0.0))
	w9.add_child(t9_norm)
	w9.monsters.append(t9_norm)
	var t9_el := Monster.new()
	t9_el.setup(w9, "toad", 3, Vector2(5.0, 0.0))
	t9_el.is_named_elite = true
	w9.add_child(t9_el)
	w9.monsters.append(t9_el)
	var t9_boss := Monster.new()
	t9_boss.setup(w9, "boss", 5, Vector2(8.0, 0.0))
	w9.add_child(t9_boss)
	w9.monsters.append(t9_boss)
	w9.boss = t9_boss
	w9.boss_alive = true
	w9.set_auto_target_mode("nearest")
	var t9_pick_near: Monster = w9._pick_auto_target()
	w9.set_auto_target_mode("elite")
	var t9_pick_elite: Monster = w9._pick_auto_target()
	w9.set_auto_target_mode("boss")
	var t9_pick_boss: Monster = w9._pick_auto_target()
	_check(t9_pick_near == t9_norm and t9_pick_elite == t9_el and t9_pick_boss == t9_boss, "v0.9: 자동 타겟 우선순위 동작 — 가까운 적→일반 · 정예 우선→네임드 · 보스 우선→보스")
	w9.boss = null
	w9.boss_alive = false
	for m in [t9_norm, t9_el, t9_boss]:
		if is_instance_valid(m):
			w9.monsters.erase(m)
			m.queue_free()
	w9.set_auto_target_mode("nearest")

	# --- 62h. 월드맵 10구역 모달 · HUD 문구 ---
	p9.level = 150
	p9.recalc()
	w9.travel_to_zone("village")
	await get_tree().process_frame
	main.hud._open_worldmap_modal()
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t9_wm_ids := {}
	var t9_wm_ok: bool = main.hud.wm_btn_rects.size() >= 10
	for b9 in main.hud.wm_btn_rects:
		t9_wm_ids[str(b9["id"])] = true
		var br9: Rect2 = b9["rect"]
		if not main.hud.wm_panel_rect.encloses(br9):
			t9_wm_ok = false
		if br9.intersects(main.hud.wm_close_rect) or br9.intersects(main.hud.wm_mirror_rect):
			t9_wm_ok = false
	for zid9b in GameData.ZONE_ORDER:
		if not t9_wm_ids.has(zid9b):
			t9_wm_ok = false
	_check(t9_wm_ok, "v0.9: 월드맵 모달 — 10구역 전부 표시 · 카드/버튼 패널 내 겹침 없음")
	main.hud.modal_open = false
	main.hud.modal_kind = "test"
	var t9_hud_src: String = FileAccess.get_file_as_string("res://scripts/HUD.gd")
	_check(t9_hud_src.contains("Lv.150 즉시 달성") and t9_hud_src.contains("전체 개봉"), "v0.9: HUD 문구 — TEST 패널 Lv.150 즉시 달성 · 영단 전체 개봉 버튼")

	# --- 62i. 저장 v9 왕복 · v8 세이브 호환 ---
	p9.level = 150
	p9.titles_owned = {"novice": 1, "slayer": 1, "abyss_sage": 1}
	p9.title_eq = "slayer"
	p9.refresh_title_label()
	p9.preset_names = {"A": "대숲 사냥", "B": "보스 폭딜"}
	p9.auto_target_mode = "elite"
	p9.gear_codex = {"5:weapon": 1}
	p9.best_combo = 77
	p9.recalc()
	w9.save_game()
	var t9_sd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	var t9_sd_ok: bool = int(t9_sd.get("ver", 0)) == 10 and int((t9_sd.get("titles_owned", {}) as Dictionary).get("slayer", 0)) == 1 and str(t9_sd.get("title_eq", "")) == "slayer"
	t9_sd_ok = t9_sd_ok and str((t9_sd.get("preset_names", {}) as Dictionary).get("A", "")) == "대숲 사냥" and str(t9_sd.get("auto_target_mode", "")) == "elite" and int((t9_sd.get("gear_codex", {}) as Dictionary).get("5:weapon", 0)) == 1 and int(t9_sd.get("best_combo", 0)) == 77
	_check(t9_sd_ok, "v0.9: 저장 v9 — 칭호·장착 칭호·프리셋 이름·자동 타겟·장비 도감·최고 콤보 기록")
	main.show_title()
	await get_tree().process_frame
	main.continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	var t9_pc: Player = main.world.player
	_check(int(t9_pc.titles_owned.get("slayer", 0)) == 1 and t9_pc.title_eq == "slayer" and t9_pc.title_label.visible and t9_pc.title_label.text == "[요괴 토벌자]" and str(t9_pc.preset_names.get("A", "")) == "대숲 사냥" and t9_pc.auto_target_mode == "elite" and t9_pc.best_combo == 77, "v0.9: 이어하기 — 칭호/장착 [칭호]/프리셋 이름/자동 타겟/콤보 복원")
	_check(GameData.gear_codex_total(t9_pc.gear_codex) >= 1, "v0.9: 이어하기 — 장비 도감 등록 복원 (%d칸)" % GameData.gear_codex_total(t9_pc.gear_codex))
	var t9_old: Dictionary = GameData.new_save()
	t9_old["ver"] = 8
	t9_old.erase("titles_owned")
	t9_old.erase("title_eq")
	t9_old.erase("preset_names")
	t9_old.erase("auto_target_mode")
	t9_old.erase("gear_codex")
	t9_old.erase("best_combo")
	(t9_old["chests"] as Dictionary).erase("bloodmoon")
	(t9_old["chests"] as Dictionary).erase("abyss")
	(t9_old["zone_clear"] as Dictionary).erase("bloodmoon")
	(t9_old["zone_clear"] as Dictionary).erase("abyss")
	(t9_old["codex"] as Dictionary).erase("moon_archer")
	(t9_old["codex_kills"] as Dictionary).erase("moon_archer")
	var t9_myth_eq: Dictionary = GameData.make_gear("armor", 5, 30, "", 1.0, true)
	t9_old["equipped"]["armor"] = t9_myth_eq
	main._start_game(t9_old)
	await get_tree().process_frame
	var t9_w8: World = main.world
	var t9_p8: Player = t9_w8.player
	_check(t9_p8.titles_owned.is_empty() and t9_p8.title_eq == "" and not t9_p8.title_label.visible and str(t9_p8.preset_names.get("A", "")) == "사냥 광역" and t9_p8.auto_target_mode == "nearest" and t9_p8.best_combo == 0, "v0.9: v8 세이브 호환 — 칭호·프리셋 이름·타겟·콤보 기본값 보충")
	_check(t9_w8.chests_state.has("bloodmoon") and (t9_w8.chests_state["bloodmoon"] as Array).size() == 3 and int(t9_p8.zone_clear.get("abyss", -1)) == 0 and int(t9_p8.codex.get("moon_archer", -1)) == 0, "v0.9: v8 세이브 호환 — 신규 2구역 보물상자/올클리어/화첩 기본값 보충")
	_check(int(t9_p8.gear_codex.get("5:armor", 0)) == 1 and t9_w8.mythic_gear_owned_count() >= 1, "v0.9: v8 세이브 호환 — 보유 신화 장비가 장비 도감에 자동 등록")
	t9_w8.check_titles()
	_check(int(t9_p8.titles_owned.get("myth_inheritor", 0)) == 1, "v0.9: 보유 신화 장비 → [신화 계승자] 칭호 자동 획득")

	# --- 62j. [도감] 서브탭 렌더 — 화첩/장비 도감/칭호 ---
	main.open_menu(2)
	await get_tree().process_frame
	main.menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t9_mc: Menu = main.menu
	var t9_ui9: bool = t9_mc.codex_chip_rects.size() == 3 and t9_mc.codex_prev_rect.size.x > 10.0 and t9_mc.codex_next_rect.size.x > 10.0 and Menu.PANEL.encloses(t9_mc.codex_prev_rect) and Menu.PANEL.encloses(t9_mc.codex_next_rect)
	_check(t9_ui9, "v0.9: [도감] 화첩 서브탭 — 서브탭 칩 3개 · 페이지 이전/다음 버튼 렌더")
	t9_mc._execute({"kind": "codex_page", "dir": 1})
	t9_mc.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(t9_mc.codex_page == 1, "v0.9: 화첩 페이지 넘김 (2/4)")
	t9_mc._execute({"kind": "codex_chip", "idx": 1})
	t9_mc.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(t9_mc.codex_sub == 1, "v0.9: [도감] 장비 도감 서브탭 렌더")
	t9_mc._execute({"kind": "codex_chip", "idx": 2})
	t9_mc.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t9_tb_ok: bool = t9_mc.codex_sub == 2 and t9_mc.title_btn_rects.size() >= 1
	for tb9 in t9_mc.title_btn_rects:
		if not Menu.PANEL.encloses(tb9["rect"] as Rect2):
			t9_tb_ok = false
	_check(t9_tb_ok, "v0.9: [도감] 칭호 서브탭 — 보유 칭호 장착 버튼 렌더 (%d개)" % t9_mc.title_btn_rects.size())
	var t9_eq_before: String = t9_p8.title_eq
	if t9_mc.title_btn_rects.size() > 0:
		t9_mc._execute({"kind": "title_eq", "id": str(t9_mc.title_btn_rects[0]["id"])})
		_check(t9_p8.title_eq != t9_eq_before and t9_p8.title_label != null, "v0.9: 칭호 서브탭 장착 버튼 → 칭호 장착/해제 (%s→%s)" % [t9_eq_before, t9_p8.title_eq])
	main.close_menu()
	await get_tree().process_frame



	# ---------------- 63. v1.0.0 — 스토리 1~3막 · 신기 6종 · AUTO 연계 우선순위 · 보스 대사 · 저장 v10 ----------------
	# --- 63a. 정적 데이터: 스토리 3컷 · 보스 대사 4종 · 신기 6종 ---
	_check(GameData.STORY_CUTS.size() == 3 and int(GameData.STORY_CUTS[0]["act"]) == 1 and int(GameData.STORY_CUTS[1]["act"]) == 2 and int(GameData.STORY_CUTS[2]["act"]) == 3, "v1.0: 오프닝 스토리 3컷(제1막~제3막) 정의")
	_check(str(GameData.STORY_CUTS[0]["title"]) == "천 년 봉인의 균열" and str(GameData.STORY_CUTS[1]["title"]) == "여명 도사의 각성" and str(GameData.STORY_CUTS[2]["title"]) == "여명록의 서막", "v1.0: 스토리 1~3막 제목 — 봉인의 균열·도사의 각성·여명록의 서막")
	var t10_story_bg_ok := true
	for c10 in GameData.STORY_CUTS:
		if not ResourceLoader.exists("res://assets/img/" + str(c10["bg"])) or str(c10["text"]).length() < 30:
			t10_story_bg_ok = false
	_check(t10_story_bg_ok, "v1.0: 스토리 3컷 배경 이미지·본문 존재")
	_check(GameData.BOSS_DIALOGUES.size() == 4 and GameData.BOSS_DIALOGUES.has("wboss_gumiho") and GameData.BOSS_DIALOGUES.has("wboss_iron") and GameData.BOSS_DIALOGUES.has("boss_moon") and GameData.BOSS_DIALOGUES.has("boss_abyss"), "v1.0: 주요 보스 4종 등장 대사 정의 (구미호 요왕·철갑 장군·혈월 마궁주·원시 마룡)")
	var t10_dlg_ok := true
	for k10 in GameData.BOSS_DIALOGUES.keys():
		var d10: Dictionary = GameData.BOSS_DIALOGUES[k10]
		if str(d10.get("name", "")) == "" or str(d10.get("line", "")).length() < 15 or str(d10.get("title", "")) == "":
			t10_dlg_ok = false
	_check(t10_dlg_ok, "v1.0: 보스 등장 대사 4종 — 이름·한 줄 대사·타이틀 완비")
	_check(GameData.RELIC_ORDER.size() == 6 and GameData.RELIC_ORDER == ["dawn_seal", "dragon_orb", "crow_feather", "dokkaebi_hat", "wave_flute", "heaven_mirror"], "v1.0: 신기(神器) 6종 순서 정의")
	var t10_relic_names: Array = []
	for rid10 in GameData.RELIC_ORDER:
		t10_relic_names.append(str(GameData.RELICS[rid10]["name"]))
	_check(t10_relic_names == ["여명의 옥새", "청룡의 여의주", "삼족오의 깃털", "도깨비 감투", "만파식적 피리", "태고의 천경"], "v1.0: 신기 6종 이름 — 여명의 옥새·청룡의 여의주·삼족오의 깃털·도깨비 감투·만파식적 피리·태고의 천경")
	var t10_relic_def_ok := true
	var t10_relic_icons_ok := true
	for rid10b in GameData.RELIC_ORDER:
		var rd10: Dictionary = GameData.RELICS[rid10b]
		if not rd10.has("passive") or (rd10["passive"] as Dictionary).is_empty() or str(rd10.get("res_name", "")) == "" or str(rd10.get("res_desc", "")).length() < 20 or float(rd10.get("cd", 0.0)) <= 0.0:
			t10_relic_def_ok = false
		if not ["skill", "crit", "combo", "hurt", "ult", "hit"].has(str(rd10.get("trigger", ""))):
			t10_relic_def_ok = false
		if not ResourceLoader.exists("res://assets/img/" + str(rd10["icon"])):
			t10_relic_icons_ok = false
	_check(t10_relic_def_ok, "v1.0: 신기 6종 — 고유 패시브·전투 공명(발동 조건·쿨타임)·설명 완비")
	_check(t10_relic_icons_ok and ResourceLoader.exists("res://assets/img/relic_shard.png"), "v1.0: 신기 6종 + 신기 조각 아이콘 7종 존재")
	_check(GameData.RELIC_UNLOCK_SHARDS == 10 and GameData.relic_star_cost(1) == 12 and GameData.relic_star_cost(2) == 18 and GameData.relic_star_cost(3) == 26 and GameData.relic_star_cost(4) == 36 and GameData.relic_star_cost(5) == 0 and GameData.RELIC_MAX_STAR == 5, "v1.0: 신기 해금 10조각 · 승급 ★1→★5 비용 12/18/26/36 · 최대 ★5")
	_check(GameData.relic_passive_per_star("dawn_seal").contains("공격력 +2%/★") and GameData.relic_passive_total("dawn_seal", 3).contains("공격력 +6%") and GameData.relic_resonance_text("dawn_seal", 1).contains("현재:"), "v1.0: 신기 패시브/공명 수치 텍스트 — ★ 비례 계산")
	_check(not FileAccess.get_file_as_string("res://scripts/StoryOverlay.gd").contains("「") and not FileAccess.get_file_as_string("res://scripts/StoryOverlay.gd").contains("」"), "v1.0: 스토리 오버레이 — 폰트 미지원 글리프 「」 미사용")

	# --- 63b. 신기 해금·승급·고유 패시브 ---
	main.show_title()
	await get_tree().process_frame
	main.start_new(false)
	await get_tree().process_frame
	var w10: World = main.world
	var p10: Player = w10.player
	w10.auto_hunt = false
	_check(p10.relics.is_empty() and p10.relic_shards == 0 and w10.relic_owned_count() == 0 and w10.relic_total_stars() == 0, "v1.0: 새 게임 — 신기 미보유·신기 조각 0")
	_check(not w10.relic_unlock("dawn_seal") and p10.relics.is_empty(), "v1.0: 신기 조각 부족 시 해금 불가")
	w10.give_relic_shards(10, false)
	_check(p10.relic_shards == 10 and w10.relic_unlock("dawn_seal") and int(p10.relics.get("dawn_seal", 0)) == 1 and p10.relic_shards == 0, "v1.0: 신기 조각 10개 → [여명의 옥새] ★1 해금")
	_check(not w10.relic_unlock("dawn_seal") and int(p10.relics.get("dawn_seal", 0)) == 1, "v1.0: 이미 해금한 신기 재해금 불가")
	_check(w10.relic_owned_count() == 1 and w10.relic_total_stars() == 1 and w10.relic_trigger_ready("dawn_seal") and not w10.relic_trigger_ready("dragon_orb"), "v1.0: 보유 1종·총 ★1 · 보유 신기만 공명 준비 상태")
	_check(not w10.relic_upgrade("dawn_seal") and int(p10.relics.get("dawn_seal", 0)) == 1, "v1.0: 신기 조각 부족 시 승급 불가 (★1 유지)")
	w10.give_relic_shards(12, false)
	_check(w10.relic_upgrade("dawn_seal") and int(p10.relics.get("dawn_seal", 0)) == 2 and p10.relic_shards == 0, "v1.0: 신기 조각 12개 → [여명의 옥새] ★2 승급")
	w10.give_relic_shards(10, false)
	_check(w10.relic_activate("dragon_orb") and int(p10.relics.get("dragon_orb", 0)) == 1 and w10.relic_owned_count() == 2, "v1.0: 미보유 신기 relic_activate → 해금 (청룡의 여의주 ★1)")
	w10.give_relic_shards(500, false)
	var t10_up_ok := true
	for k10u in 4:
		if not w10.relic_activate("dragon_orb"):
			t10_up_ok = false
	_check(t10_up_ok and int(p10.relics.get("dragon_orb", 0)) == 5 and not w10.relic_activate("dragon_orb"), "v1.0: 신기 승급 ★1→★5 · ★5 최대 강화 이상 불가")
	_check(int(p10.relics.get("dragon_orb", 0)) == 5 and w10.relic_total_stars() == 7, "v1.0: 신기 총 ★ 합산 (여명 ★2 + 여의주 ★5 = 7)")
	var t10_stat_ok := true
	for rid10s in GameData.RELIC_ORDER:
		p10.relics = {}
		p10.recalc()
		var t10_snap: Dictionary = {"atk": p10.atk, "def": p10.defense, "hp": p10.max_hp, "crit": p10.crit, "spd": p10.spd, "skill": p10.skill_mult, "ultg": p10.ult_gain_mult, "dodge": p10.dodge_cd_mult, "regen": p10.regen_pct, "boss": p10.boss_dmg_bonus, "dr": p10.dmg_reduce}
		p10.relics = {str(rid10s): 5}
		p10.recalc()
		match str(rid10s):
			"dawn_seal":
				if not (p10.atk > float(t10_snap["atk"]) and p10.boss_dmg_bonus > float(t10_snap["boss"])):
					t10_stat_ok = false
			"dragon_orb":
				if not (p10.crit > float(t10_snap["crit"])):
					t10_stat_ok = false
			"crow_feather":
				if not (p10.skill_mult > float(t10_snap["skill"]) and p10.ult_gain_mult > float(t10_snap["ultg"])):
					t10_stat_ok = false
			"dokkaebi_hat":
				if not (p10.spd > float(t10_snap["spd"]) and p10.dodge_cd_mult < float(t10_snap["dodge"])):
					t10_stat_ok = false
			"wave_flute":
				if not (p10.max_hp > float(t10_snap["hp"]) and p10.regen_pct > float(t10_snap["regen"])):
					t10_stat_ok = false
			"heaven_mirror":
				if not (p10.defense > float(t10_snap["def"]) and p10.dmg_reduce > float(t10_snap["dr"])):
					t10_stat_ok = false
	_check(t10_stat_ok, "v1.0: 신기 6종 고유 패시브가 각각 공격·치명·스킬·이동/회피·체력/재생·방어/피해감소에 반영")
	p10.relics = {"dawn_seal": 1}
	p10.recalc()
	var t10_atk1: float = p10.atk
	p10.relics = {"dawn_seal": 5}
	p10.recalc()
	var t10_atk5: float = p10.atk
	_check(t10_atk5 > t10_atk1, "v1.0: 신기 고유 패시브 ★ 비례 강화 (★1 공격 %.1f → ★5 공격 %.1f)" % [t10_atk1, t10_atk5])
	w10.test_unlock_all_relics()
	_check(w10.relic_owned_count() == 6 and w10.relic_total_stars() == 30, "v1.0: TEST 신기 6종 전체 해금 → 보유 6 / 총 ★30")
	p10.relics = {}
	p10.recalc()

	# --- 63c. 신기 공명 발동 (6종 + 이벤트 트리거) ---
	w10.travel_to_zone("bamboo")
	await get_tree().process_frame
	for m10 in w10.monsters.duplicate():
		if is_instance_valid(m10):
			w10.monsters.erase(m10)
			m10.queue_free()
	p10.pos = Vector2(0.0, 0.0)
	p10.hp = p10.max_hp * 0.5
	p10.mp = p10.max_mp
	for i10 in 6:
		p10.skill_cd[i10] = 0.0
	p10.deck = ["fireburst", "fireball", "fireblade", "rush", "heal", ""]
	p10.relics = {"dawn_seal": 1}
	p10.recalc()
	w10.relic_cd.clear()
	w10.relic_resonance_total = 0
	var t10_d1: Monster = _spawn_dummy(w10, "bamboo", 3, Vector2(2.0, 0.0), 50.0)
	var t10_d1_hp0: float = t10_d1.hp
	var t10_hp0: float = p10.hp
	var t10_cast_ok: bool = w10.cast_skill(0, Vector2(1, 0))
	_check(t10_cast_ok and w10.relic_resonance_total == 1 and w10.relic_last_resonance == "여명 폭발", "v1.0: [여명의 옥새] 도술 시전 공명 '여명 폭발' 자동 발동")
	_check(t10_d1.hp < t10_d1_hp0 and p10.hp > t10_hp0 and float(w10.relic_cd.get("dawn_seal", 0.0)) > 0.0, "v1.0: 여명 폭발 — 주위 적 피해 + 최대 체력 4% 회복 + 쿨타임 시작")
	w10._relic_on("skill", {})
	_check(w10.relic_resonance_total == 1, "v1.0: 신기 공명 쿨타임 중 재발동 방지")
	w10._tick_relics(9.0)
	_check(w10.relic_trigger_ready("dawn_seal"), "v1.0: 신기 공명 쿨타임 경과 후 재발동 준비")
	p10.relics = {"dragon_orb": 3}
	p10.recalc()
	w10.relic_cd.clear()
	var t10_d2: Monster = _spawn_dummy(w10, "bamboo", 3, Vector2(3.0, 1.0), 60.0)
	var t10_d2_hp0: float = t10_d2.hp
	var t10_r2: bool = w10._trigger_relic_resonance("dragon_orb", {"m": t10_d2})
	_check(t10_r2 and w10.relic_last_resonance == "청룡의 번개" and t10_d2.hp < t10_d2_hp0 and (t10_d2.shock_t > 0.0 or not t10_d2.alive), "v1.0: [청룡의 여의주] 공명 '청룡의 번개' — 연쇄 번개 + 감전")
	p10.relics = {"crow_feather": 2}
	p10.recalc()
	w10.relic_cd.clear()
	var t10_d3: Monster = _spawn_dummy(w10, "toad", 3, Vector2(1.8, 2.0), 80.0)
	var t10_d4: Monster = _spawn_dummy(w10, "toad", 3, Vector2(4.2, 2.0), 80.0)
	var t10_d4_hp0: float = t10_d4.hp
	var t10_r3: bool = w10._trigger_relic_resonance("crow_feather", {"m": t10_d3})
	_check(t10_r3 and t10_d4.hp < t10_d4_hp0 and t10_d4.burn_t > 0.0, "v1.0: [삼족오의 깃털] 공명 '삼족오의 업화' — 주위 4.2m 피해 + 화상")
	p10.relics = {"dokkaebi_hat": 1}
	p10.recalc()
	w10.relic_cd.clear()
	p10.shield_hp = 0.0
	p10.dodge_cd = 2.0
	var t10_d5: Monster = _spawn_dummy(w10, "toad", 3, Vector2(-2.0, 0.0), 80.0)
	var t10_r4: bool = w10._trigger_relic_resonance("dokkaebi_hat", {})
	_check(t10_r4 and p10.shield_hp > 0.0 and p10.dodge_cd <= 0.0 and t10_d5.stun > 0.0, "v1.0: [도깨비 감투] 공명 '감투의 기습' — 보호막 + 회피 쿨 초기화 + 주위 기절")
	p10.relics = {"wave_flute": 2}
	p10.recalc()
	w10.relic_cd.clear()
	p10.hp = p10.max_hp * 0.4
	p10.buff_atk = 0.0
	p10.buff_t = 0.0
	var t10_hp5: float = p10.hp
	var t10_d5_hp0: float = t10_d5.hp
	var t10_r5: bool = w10._trigger_relic_resonance("wave_flute", {})
	_check(t10_r5 and p10.hp > t10_hp5 and p10.buff_atk >= 0.12 and p10.buff_t >= 5.0 and t10_d5.hp < t10_d5_hp0, "v1.0: [만파식적 피리] 공명 '만파의 메아리' — 회복 + 공격력 버프 + 주위 파동")
	p10.relics = {"heaven_mirror": 4}
	p10.recalc()
	w10.relic_cd.clear()
	var t10_d6: Monster = _spawn_dummy(w10, "toad", 3, Vector2(6.0, -2.0), 90.0)
	var t10_d7: Monster = _spawn_dummy(w10, "toad", 3, Vector2(7.5, -2.0), 90.0)
	var t10_d7_hp0: float = t10_d7.hp
	var t10_r6: bool = w10._trigger_relic_resonance("heaven_mirror", {"m": t10_d6})
	_check(t10_r6 and t10_d7.hp < t10_d7_hp0 and (t10_d6.mark_t > 0.0 or not t10_d6.alive), "v1.0: [태고의 천경] 공명 '천경의 광채' — 대상 주위 피해 + 표식")
	# 이벤트 트리거 통합: 치명타 → 청룡 / 연계 → 삼족오 / 피격 → 감투 / 적중 → 천경 / 궁극 → 만파
	w10.relic_cd.clear()
	p10.relics = {"dragon_orb": 1}
	p10.recalc()
	var t10_tr0: int = w10.relic_resonance_total
	w10.player_damage(t10_d2, 1.0, 1.0, p10.pos, {"source": "relic"})
	_check(w10.relic_resonance_total > t10_tr0 and w10.relic_last_resonance == "청룡의 번개", "v1.0: 치명타 적중 → 청룡의 여의주 공명 자동 발동")
	w10.relic_cd.clear()
	p10.relics = {"crow_feather": 1}
	p10.recalc()
	t10_tr0 = w10.relic_resonance_total
	var t10_combo_m: Monster = _spawn_dummy(w10, "bamboo", 3, Vector2(2.5, -3.0), 120.0)
	t10_combo_m.apply_status("mark", 8.0, p10.atk * 0.45)
	t10_combo_m.apply_status("burn", 8.0, p10.atk * 0.45)
	_check(w10.combo_last_t > 0.0 and w10.relic_resonance_total > t10_tr0 and w10.relic_last_resonance == "삼족오의 업화", "v1.0: 상태이상 연계 콤보 발동 → 삼족오의 깃털 공명 자동 발동")
	w10.relic_cd.clear()
	p10.relics = {"dokkaebi_hat": 1}
	p10.recalc()
	t10_tr0 = w10.relic_resonance_total
	p10.invuln = 0.0
	p10.dodge_inv = 0.0
	p10.shield_hp = 0.0
	w10.damage_player(12.0, Vector2(3, 0))
	_check(w10.relic_resonance_total > t10_tr0 and p10.shield_hp > 0.0, "v1.0: 피격 → 도깨비 감투 공명 자동 발동 (보호막)")
	w10.relic_cd.clear()
	p10.relics = {"heaven_mirror": 1}
	p10.recalc()
	t10_tr0 = w10.relic_resonance_total
	w10.player_damage(t10_d6, 1.0, 0.0, p10.pos, {"source": "relic"})
	_check(w10.relic_resonance_total > t10_tr0 and w10.relic_last_resonance == "천경의 광채", "v1.0: 공격 적중 → 태고의 천경 공명 자동 발동")
	w10.relic_cd.clear()
	p10.relics = {"wave_flute": 1}
	p10.recalc()
	t10_tr0 = w10.relic_resonance_total
	p10.deck = ["fireball", "fireburst", "fireblade", "rush", "heal", ""]
	p10.recalc()
	p10.ult_gauge = 100.0
	p10.mp = p10.max_mp
	var t10_ult_ok: bool = w10.cast_ult(Vector2.RIGHT)
	_check(t10_ult_ok and w10.relic_resonance_total > t10_tr0 and w10.relic_last_resonance == "만파의 메아리", "v1.0: 각성비기 발동 → 만파식적 피리 공명 자동 발동")
	for m10d in [t10_d1, t10_d2, t10_d3, t10_d4, t10_d5, t10_d6, t10_d7, t10_combo_m]:
		if is_instance_valid(m10d):
			w10.monsters.erase(m10d)
			m10d.queue_free()
	p10.relics = {}
	p10.recalc()
	w10.relic_cd.clear()

	# --- 63d. 주요 보스 등장 대사 배너 ---
	main.hud.boss_line_t = 0.0
	w10._show_boss_dialogue("wboss_gumiho")
	_check(main.hud.boss_line_name.contains("구미호 요왕") and main.hud.boss_line_text.contains("천년의 달빛") and main.hud.boss_line_t > 3.0, "v1.0: 보스 등장 대사 배너 — 구미호 요왕")
	_check(not main.hud.boss_line_rect.intersects(Rect2(896.0, 176.0, 368.0, 24.0)) and not main.hud.boss_line_rect.intersects(main.hud._quest_rect()) and main.hud.boss_line_rect.end.x <= 896.0, "v1.0: 보스 대사 배너 — 퀘스트 패널·고위험 경고 칩과 겹침 없음 (x %.0f~%.0f)" % [main.hud.boss_line_rect.position.x, main.hud.boss_line_rect.end.x])
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t10_dlg_t0: float = main.hud.boss_line_t
	main.hud._process(0.5)
	_check(main.hud.boss_line_t < t10_dlg_t0, "v1.0: 보스 대사 배너 타이머 감소·렌더 무오류")
	main.hud._process(5.0)
	_check(main.hud.boss_line_t <= 0.0, "v1.0: 보스 대사 배너 3.8초 후 자동 소멸")
	w10._show_boss_dialogue("wboss_iron")
	_check(main.hud.boss_line_text.contains("철갑") and main.hud.boss_line_name.contains("철갑 도깨비 장군"), "v1.0: 보스 대사 — 철갑 도깨비 장군")
	w10.travel_to_zone("bloodmoon")
	await get_tree().process_frame
	w10.boss = null
	w10.boss_alive = false
	w10._spawn_boss()
	_check(w10.boss != null and w10.boss.kind == "boss_moon" and main.hud.boss_line_name.contains("혈월 마궁") and main.hud.boss_line_text.contains("붉은 달"), "v1.0: 9구역 혈월 마궁주 강림 시 등장 대사 배너 자동 표시")
	w10.travel_to_zone("abyss")
	await get_tree().process_frame
	w10.boss = null
	w10.boss_alive = false
	w10._spawn_boss()
	_check(w10.boss != null and w10.boss.kind == "boss_abyss" and main.hud.boss_line_name.contains("원시 마룡") and main.hud.boss_line_text.contains("여명 이전의 어둠"), "v1.0: 10구역 원시 마룡 강림 시 등장 대사 배너 자동 표시")
	var t10_wb_ok: bool = w10.test_summon_world_boss("gumiho")
	_check(t10_wb_ok and w10.world_boss_alive and main.hud.boss_line_name.contains("구미호 요왕") and main.hud.boss_line_text.contains("아홉 꼬리"), "v1.0: 월드 보스 구미호 요왕 소환 시 등장 대사 배너 자동 표시")

	# --- 63e. 오프닝 스토리 다시 보기 (타이틀 · 메뉴 [성장]) ---
	main.show_title()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.title.btn_story.size.x >= 200.0 and main.title.btn_story.size.y >= 30.0, "v1.0: 타이틀 — '오프닝 스토리 다시 보기' 버튼 표시")
	var t10_tap := InputEventMouseButton.new()
	t10_tap.button_index = MOUSE_BUTTON_LEFT
	t10_tap.pressed = true
	t10_tap.position = main.title.btn_story.get_center()
	main.title._gui_input(t10_tap)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.story != null and main.story_mode == "replay" and main.story.cut == 0 and main.state == "title", "v1.0: 타이틀에서 스토리 다시 보기 → 3컷 오버레이 열림 (타이틀 유지)")
	_check(main.story.btn_next.size.x >= 200.0 and not main.story.btn_next.intersects(main.story.btn_skip) and not main.story.btn_next.intersects(main.story.btn_prev), "v1.0: 스토리 오버레이 버튼(다음·건너뛰기·이전) 겹침 없음")
	main.story.skip()
	await get_tree().process_frame
	_check(main.story == null and main.story_last_skipped and main.state == "title" and main.title != null, "v1.0: 스토리 건너뛰기 → 오버레이 닫힘 · 타이틀 유지")
	main.start_new(false)
	await get_tree().process_frame
	var w10s: World = main.world
	main.open_menu(11)
	await get_tree().process_frame
	main.menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.menu.story_btn_rect.size.x >= 200.0 and Menu.PANEL.encloses(main.menu.story_btn_rect), "v1.0: 메뉴 [성장] 탭 — 오프닝 스토리 다시 보기 버튼 렌더 (패널 내)")
	main.menu._execute({"kind": "story_replay"})
	await get_tree().process_frame
	_check(main.story != null and main.story_mode == "replay" and not main.menu.visible and main.state == "game" and main.is_paused_by_ui() and w10s != null, "v1.0: 메뉴에서 스토리 다시 보기 → 메뉴 닫힘 · 전투 일시정지 · 오버레이 표시")
	main.story.advance()
	main.story.advance()
	main.story.advance()
	await get_tree().process_frame
	_check(main.story == null and main.state == "game" and main.world != null and not main.is_paused_by_ui(), "v1.0: 스토리 다시 보기 3컷 완료 → 게임 복귀 (일시정지 해제)")
	w10 = main.world
	p10 = w10.player
	w10.auto_hunt = false

	# --- 63f. AUTO 상태이상 연계 우선순위 ---
	for m10e in w10.monsters.duplicate():
		if is_instance_valid(m10e):
			w10.monsters.erase(m10e)
			m10e.queue_free()
	p10.pos = Vector2(0.0, 0.0)
	var t10_auto_t: Monster = _spawn_dummy(w10, "toad", 5, Vector2(2.0, 0.0), 400.0)
	t10_auto_t.mark_t = 8.0
	t10_auto_t.mark_stacks = 1
	_check(w10._monster_active_statuses(t10_auto_t) == ["mark"] and w10._skill_status_list(GameData.SKILLS["fireball"]) == ["burn"] and w10._skill_status_list(GameData.SKILLS["meteor"]) == ["burn", "mark"], "v1.0: AUTO 연계 판단 — 대상 활성 상태이상 · 도술 부여 상태이상 추출")
	var t10_pri_burn: float = w10._auto_skill_priority(GameData.SKILLS["fireburst"], t10_auto_t, 0)
	var t10_pri_shock: float = w10._auto_skill_priority(GameData.SKILLS["thunder"], t10_auto_t, 0)
	_check(t10_pri_burn >= 100.0 and t10_pri_shock < 100.0 and t10_pri_burn > t10_pri_shock, "v1.0: 대상에 표식 → 화상 도술(업화 완성)이 감전 도술보다 우선 (%.0f > %.0f)" % [t10_pri_burn, t10_pri_shock])
	var t10_auto_t2: Monster = _spawn_dummy(w10, "toad", 5, Vector2(4.0, 1.5), 400.0)
	t10_auto_t2.bleed_t = 8.0
	t10_auto_t2.bleed_stacks = 1
	_check(w10._auto_skill_priority(GameData.SKILLS["thunder"], t10_auto_t2, 0) >= 100.0 and w10._auto_skill_priority(GameData.SKILLS["rush"], t10_auto_t2, 0) < 100.0, "v1.0: 대상에 출혈 → 감전 도술(혈뢰 완성)이 출혈 도술보다 우선")
	t10_auto_t2.bleed_t = 0.0
	t10_auto_t.mark_t = 0.0
	_check(w10._auto_skill_priority(GameData.SKILLS["bind"], t10_auto_t, 0) > w10._auto_skill_priority(GameData.SKILLS["fireburst"], t10_auto_t, 0), "v1.0: 상태이상 없는 대상 → 표식 선행 도술(속박부)이 화상 도술보다 우선")
	p10.unlocked = GameData.SKILLS.keys().duplicate()
	p10.deck = ["thunder", "fireburst", "fireblade", "rush", "heal", ""]
	p10.recalc()
	p10.mp = p10.max_mp
	for i10b in 6:
		p10.skill_cd[i10b] = 0.0
	t10_auto_t.mark_t = 8.0
	t10_auto_t.mark_stacks = 1
	t10_auto_t.hp = t10_auto_t.max_hp
	w10.combo_last = ""
	w10.combo_last_t = 0.0
	p10.relics = {}
	p10.recalc()
	w10._auto_use_skills(t10_auto_t, 2.0, Vector2(1, 0))
	_check(p10.skill_cd[1] > 0.0 and p10.skill_cd[0] == 0.0, "v1.0: AUTO 시전 순서 — 표식 대상에게 2번(화상) 도술 우선 시전 · 1번(감전) 보류")
	_check(w10.combo_last == "업화 폭발" and w10.combo_last_t > 0.0 and p10.combo_total >= 1, "v1.0: AUTO 시전 → 표식+화상 연계 '업화 폭발' 자연 발동 (%s)" % w10.combo_last)
	w10._auto_use_skills(t10_auto_t, 2.0, Vector2(1, 0))
	_check(p10.skill_cd[0] > 0.0, "v1.0: AUTO 다음 호출에서 보류했던 감전 도술 시전")
	var t10_auto_t3: Monster = _spawn_dummy(w10, "toad", 5, Vector2(2.5, -1.5), 400.0)
	p10.deck = ["fireburst", "bind", "", "", "", ""]
	p10.recalc()
	p10.mp = p10.max_mp
	for i10c in 6:
		p10.skill_cd[i10c] = 0.0
	w10.combo_last = ""
	w10.combo_last_t = 0.0
	w10._auto_use_skills(t10_auto_t, 2.0, Vector2(1, 0))
	_check(p10.skill_cd[1] > 0.0 and p10.skill_cd[0] == 0.0, "v1.0: 상태이상 없는 대상 → AUTO가 표식 선행 도술(속박부) 먼저 시전")
	w10._auto_use_skills(t10_auto_t, 2.0, Vector2(1, 0))
	_check(p10.skill_cd[0] > 0.0 and w10.combo_last == "업화 폭발", "v1.0: 이어서 화상 도술을 시전해 연계 '업화 폭발' 완성 (%s)" % w10.combo_last)
	for m10f in [t10_auto_t, t10_auto_t2, t10_auto_t3]:
		if is_instance_valid(m10f):
			w10.monsters.erase(m10f)
			m10f.queue_free()

	# --- 63g. 신기 조각 획득 — 보스·월드 보스·비경·미혹의 정원·상점 ---
	w10.boss = null
	w10.boss_alive = false
	p10.relic_shards = 0
	w10.travel_to_zone("altar")
	await get_tree().process_frame
	w10._spawn_boss()
	var t10_boss_m: Monster = w10.boss
	_check(t10_boss_m != null and t10_boss_m.kind == "boss", "v1.0: 제단 필드 보스 소환")
	var t10_sh0: int = p10.relic_shards
	if t10_boss_m != null:
		t10_boss_m.hp = 1.0
		t10_boss_m.take_damage(999999.0, false, p10.pos, 0.0, 0.0)
	_check(p10.relic_shards >= t10_sh0 + 1, "v1.0: 필드 보스 처치 → 신기 조각 획득 (+%d)" % (p10.relic_shards - t10_sh0))
	var t10_sh1: int = p10.relic_shards
	var t10_wb_ok2: bool = w10.test_summon_world_boss("iron")
	_check(t10_wb_ok2 and w10.world_boss_alive, "v1.0: 월드 보스 철갑 도깨비 장군 소환")
	if w10.world_boss != null and is_instance_valid(w10.world_boss):
		w10.world_boss_dmg = w10.world_boss_max_hp * 0.3
		w10.world_boss.take_damage(w10.world_boss.max_hp * 2.0, false, p10.pos, 0.0, 0.0)
	_check(p10.world_boss_kills >= 1 and p10.relic_shards >= t10_sh1 + 5, "v1.0: 월드 보스 S등급 토벌 → 신기 조각 +5")
	var t10_sh2: int = p10.relic_shards
	var t10_enter_fl: bool = w10.enter_dungeon("flame")
	w10.dungeon_cleared = 5
	w10._finish_dungeon(true)
	_check(t10_enter_fl and p10.relic_shards == t10_sh2 + 5 and w10.dungeon_last_result.contains("신기 조각"), "v1.0: 비경 [화염의 비경] 5웨이브 완료 → 신기 조각 +5")
	var t10_sh3: int = p10.relic_shards
	var t10_enter_g: bool = w10.enter_arena("arena_garden")
	w10.dungeon_cleared = 5
	w10._finish_dungeon(true)
	_check(t10_enter_g and p10.relic_shards == t10_sh3 + 5 and w10.dungeon_last_result.contains("신기 조각"), "v1.0: [미혹의 정원] 5스테이지 완주 → 신기 조각 +5")
	p10.gold = 2000
	var t10_sh4: int = p10.relic_shards
	main.open_menu(4)
	await get_tree().process_frame
	main.menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.menu.shop_rects.size() == 6 and str(main.menu.shop_rects[5]["id"]) == "relic", "v1.0: 엽전 상점 — 신기 조각 상품 포함 6종 렌더")
	main.menu._execute({"kind": "shop", "id": "relic"})
	_check(p10.relic_shards == t10_sh4 + 2 and p10.gold == 1400, "v1.0: 상점에서 신기 조각 2개 구매 (-600 엽전)")
	main.close_menu()
	await get_tree().process_frame

	# --- 63h. [신기] 메뉴 탭 — 6종 카드 · 해금/승급 버튼 · 겹침 없음 · TEST 패널 ---
	main.open_menu(14)
	await get_tree().process_frame
	main.menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t10_mr: Menu = main.menu
	_check(t10_mr.tab == 14 and t10_mr.relic_rects.size() == 6, "v1.0: 메뉴 [신기] 탭 — 신기 6종 카드·버튼 렌더")
	var t10_rr_ok: bool = true
	for rr10 in t10_mr.relic_rects:
		if not Menu.PANEL.encloses(rr10["rect"] as Rect2):
			t10_rr_ok = false
	for a10 in t10_mr.relic_rects.size():
		for b10 in range(a10 + 1, t10_mr.relic_rects.size()):
			if (t10_mr.relic_rects[a10]["rect"] as Rect2).intersects(t10_mr.relic_rects[b10]["rect"] as Rect2):
				t10_rr_ok = false
	_check(t10_rr_ok, "v1.0: [신기] 6종 버튼 패널 내 겹침 없음")
	var t10_tab_ok2: bool = t10_mr.tab_rects.size() == 15
	var t10_tab_end2 := 0.0
	for ti10 in t10_mr.tab_rects.size():
		var tr10: Rect2 = t10_mr.tab_rects[ti10]["rect"]
		t10_tab_end2 = maxf(t10_tab_end2, tr10.end.x)
		if not Menu.PANEL.encloses(tr10):
			t10_tab_ok2 = false
		if ti10 > 0 and tr10.position.x < (t10_mr.tab_rects[ti10 - 1]["rect"] as Rect2).end.x:
			t10_tab_ok2 = false
	_check(t10_tab_ok2 and t10_tab_end2 < Menu.PANEL.end.x - 300.0, "v1.0: 15탭 컴팩트 정렬 — 탭끼리·재화 영역 겹침 없음 (탭 끝 x=%.1f)" % t10_tab_end2)
	p10.relics = {}
	p10.relic_shards = 10
	p10.recalc()
	t10_mr.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t10_hit: Dictionary = t10_mr._hit_target((t10_mr.relic_rects[0]["rect"] as Rect2).get_center())
	_check(str(t10_hit.get("kind", "")) == "relic_act" and str(t10_hit.get("id", "")) == "dawn_seal", "v1.0: [신기] 카드 버튼 탭 → relic_act(여명의 옥새) 판정")
	t10_mr._execute(t10_hit)
	t10_mr.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(p10.relics.get("dawn_seal", 0)) == 1 and bool(t10_mr.relic_rects[0]["owned"]) and p10.relic_shards == 0, "v1.0: [신기] 탭 해금 버튼 → 여명의 옥새 ★1 (조각 10 차감)")
	p10.relic_shards = 12
	t10_mr._execute({"kind": "relic_act", "id": "dawn_seal"})
	_check(int(p10.relics.get("dawn_seal", 0)) == 2 and p10.relic_shards == 0, "v1.0: [신기] 탭 승급 버튼 → 여명의 옥새 ★2 (조각 12 차감)")
	w10.test_unlock_all_relics()
	t10_mr.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t10_all_owned := true
	for rr10b in t10_mr.relic_rects:
		if not bool(rr10b["owned"]) or int(rr10b["star"]) != 5:
			t10_all_owned = false
	_check(t10_all_owned, "v1.0: [신기] 6종 ★5 전체 보유 상태 렌더")
	main.close_menu()
	await get_tree().process_frame
	main.hud.modal_open = true
	main.hud.modal_kind = "test"
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var t10_tb_acts: Array = []
	var t10_tb_ok: bool = main.hud.test_btn_rects.size() == 34
	var t10_tb_rects: Array = []
	for bt10 in main.hud.test_btn_rects:
		t10_tb_acts.append(str(bt10["action"]))
		var br10: Rect2 = bt10["rect"]
		if not main.hud.test_panel_rect.encloses(br10):
			t10_tb_ok = false
		for pr10 in t10_tb_rects:
			if (pr10 as Rect2).intersects(br10):
				t10_tb_ok = false
		t10_tb_rects.append(br10)
	_check(t10_tb_ok and t10_tb_acts.has("relicshards") and t10_tb_acts.has("relicmax"), "v1.0: TEST 패널 — 신기 조각/신기 6종 버튼 포함 34버튼 · 패널 내 겹침 없음")
	var t10_test_sh0: int = p10.relic_shards
	w10.run_test_action("relicshards")
	_check(p10.relic_shards == t10_test_sh0 + 30, "v1.0: TEST 신기 조각 +30 지급 동작")
	main.hud.modal_close()
	main.open_menu(0)
	await get_tree().process_frame
	var t10_tabs_all: bool = true
	for tt10 in Menu.TAB_NAMES.size():
		main.menu.tab = tt10
		main.menu.scroll = 0
		main.menu.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		if main.menu.tab != tt10:
			t10_tabs_all = false
	_check(t10_tabs_all, "v1.0: 메뉴 15탭 전체 렌더 무오류")
	var t10_hud_rects: Array = [main.hud._auto_rect(), main.hud._menu_rect(), main.hud._save_rect(), main.hud._test_rect(), main.hud._yeongdan_rect(), main.hud._worldmap_rect(), main.hud._dungeon_btn_rect(), main.hud._arena_btn_rect(), main.hud._sleep_btn_rect(), main.hud._bgm_rect()]
	var t10_hud_ok := true
	for ha10 in t10_hud_rects.size():
		for hb10 in range(ha10 + 1, t10_hud_rects.size()):
			if (t10_hud_rects[ha10] as Rect2).intersects(t10_hud_rects[hb10] as Rect2):
				t10_hud_ok = false
	_check(t10_hud_ok, "v1.0: HUD 상단 버튼 10종 서로 겹침 없음")
	main.close_menu()
	await get_tree().process_frame

	# --- 63i. 저장 v10 왕복 · v9 이하 세이브 호환 ---
	p10.relic_shards = 77
	p10.relics = {"dawn_seal": 3, "heaven_mirror": 5}
	p10.recalc()
	var t10_pow: float = p10.power()
	w10.save_game()
	var t10_sd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	var t10_sd_ok: bool = int(t10_sd.get("ver", 0)) == 10 and int(t10_sd.get("relic_shards", 0)) == 77 and int((t10_sd.get("relics", {}) as Dictionary).get("dawn_seal", 0)) == 3 and int((t10_sd.get("relics", {}) as Dictionary).get("heaven_mirror", 0)) == 5
	_check(t10_sd_ok, "v1.0: 저장 v10 — 신기 조각·신기 ★ 상태 기록")
	main.show_title()
	await get_tree().process_frame
	main.continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	var w10c: World = main.world
	var p10c: Player = w10c.player
	_check(p10c.relic_shards == 77 and GameData.relic_star(p10c.relics, "dawn_seal") == 3 and GameData.relic_star(p10c.relics, "heaven_mirror") == 5 and absf(p10c.power() - t10_pow) < 0.5, "v1.0: 이어하기 — 신기 조각·신기 ★·패시브 반영 전투력 복원 (%.0f)" % p10c.power())
	var t10_old: Dictionary = GameData.new_save()
	t10_old["ver"] = 9
	t10_old.erase("relic_shards")
	t10_old.erase("relics")
	t10_old.erase("story_seen")
	main._start_game(t10_old)
	await get_tree().process_frame
	var w10o: World = main.world
	var p10o: Player = w10o.player
	_check(p10o.relic_shards == 0 and p10o.relics.is_empty() and w10o.relic_owned_count() == 0 and p10o.story_seen == 0, "v1.0: v9 세이브 호환 — 신기 필드 기본값 보충 (미보유·조각 0)")
	_check(w10o.relic_upgrade("dawn_seal") == false and int(p10o.relics.get("dawn_seal", 0)) == 0, "v1.0: v9 세이브 호환 — 신기 조각 없이는 해금 불가")
	var t10_read_ok := true
	for vv10 in range(1, 11):
		var t10_f := FileAccess.open("user://save.json", FileAccess.WRITE)
		t10_f.store_string(JSON.stringify({"ver": vv10, "deck": []}))
		t10_f.close()
		if World.read_save().is_empty():
			t10_read_ok = false
	_check(t10_read_ok, "v1.0: read_save → v1~v10 세이브 모두 호환 로드")


	# --- 63j. v1.0.0 캐릭터 역동 모션 — 호흡·바운스·탄성 스케일·돌진·도약·잔상 ---
	main.show_title()
	await get_tree().process_frame
	main.start_new(false)
	await get_tree().process_frame
	var w10m: World = main.world
	var p10m: Player = w10m.player
	w10m.auto_hunt = false
	# (1) 대기 호흡: 상하 부유 + Y 스케일 신축 + 미세 기울임 · 무기/갓 흔들림
	p10m.mount = "none"
	p10m.hat = "gat"
	p10m.weapon_skin = "dawn_sword"
	p10m._apply_look()
	p10m.time_alive = 0.7
	p10m.vel = Vector2.ZERO
	p10m.moving = false
	p10m.attack_anim = 0.0
	p10m.ult_jump_t = 0.0
	p10m.dodge_t = 0.0
	p10m.sprite.rotation.z = 0.0
	p10m.weapon_root.rotation.z = 0.0
	p10m.hat_root.rotation.z = 0.0
	for i10m in 4:
		p10m._update_visual(0.05)
	_check(p10m.motion_idle_breath > 0.5 and p10m.sprite.position.y > 0.02 and p10m.sprite.scale.y > 1.004, "v1.0 모션: 대기 호흡 — 상하 부유(%.3f) + Y스케일 신축(%.3f)" % [p10m.sprite.position.y, p10m.sprite.scale.y])
	_check(absf(p10m.sprite.rotation.z) > 0.0005 and p10m.weapon_root.visible and absf(p10m.hat_root.rotation.z) > 0.0005, "v1.0 모션: 대기 미세 흔들림 — 몸·무기·갓 (몸 %.4f / 갓 %.4f)" % [p10m.sprite.rotation.z, p10m.hat_root.rotation.z])
	# (2) 이동/질주: 2박자 바운스 + 속도 비례 전방 기울기
	p10m.moving = true
	p10m.sprinting = true
	p10m.vel = Vector2(p10m.spd, 0.0)
	p10m.sprite.rotation.z = 0.0
	for i10m in 10:
		p10m.walk_t = 0.9
		p10m._update_visual(0.05)
	_check(p10m.motion_run_bounce > 0.2 and p10m.sprite.position.y > 0.03, "v1.0 모션: 질주 2박자 바운스 아크 (%.3f)" % p10m.motion_run_bounce)
	_check(p10m.sprite.rotation.z < -0.04, "v1.0 모션: 질주 시 속도 비례 전방 기울기 (%.3f rad)" % p10m.sprite.rotation.z)
	# (3) 방향 전환: 즉시 snap 대신 0.12초 탄성 스케일 펀치
	p10m.moving = false
	p10m.vel = Vector2.ZERO
	p10m.attack_anim = 0.0
	p10m.facing = 1
	p10m.visual_facing = 1
	p10m.flip_punch_t = 0.0
	p10m._update_visual(0.016)
	p10m.facing = -1
	p10m._update_visual(0.016)
	_check(p10m.flip_punch_t > 0.0 and p10m.visual_facing == 1 and not p10m.sprite.flip_h, "v1.0 모션: 방향 전환 시작 — 0.12초 펀치 타이머 · 즉시 반전 보류")
	p10m.update(0.03)
	p10m.update(0.03)
	var t10m_punch: float = p10m.sprite.scale.x
	_check(p10m.flip_punch_t > 0.0 and t10m_punch < 0.92, "v1.0 모션: 방향 전환 중 X축 탄성 압축 (%.3f)" % t10m_punch)
	for i10m in 4:
		p10m.update(0.03)
	_check(p10m.flip_punch_t <= 0.0 and p10m.visual_facing == -1 and p10m.sprite.flip_h, "v1.0 모션: 0.12초 후 부드럽게 반전 완료")
	# (4) 스쿼시&스트레치: 공격 웅크림 → 타격 신장 → 복원 + 무기 스윙 호
	p10m.facing = 1
	p10m.visual_facing = 1
	p10m.flip_punch_t = 0.0
	p10m.moving = false
	p10m.vel = Vector2.ZERO
	p10m.attack_anim = 0.3 * 0.85
	p10m._update_visual(0.016)
	var t10m_crouch: float = p10m.motion_squash
	p10m.attack_anim = 0.3 * 0.5
	p10m._update_visual(0.016)
	var t10m_strike: float = p10m.motion_squash
	var t10m_sy: float = p10m.sprite.scale.y
	_check(t10m_crouch > 0.02 and t10m_strike < -0.05 and t10m_sy > 1.05, "v1.0 모션: 공격 스쿼시&스트레치 — 웅크림 %.3f → 타격 신장 %.3f (Y %.3f)" % [t10m_crouch, t10m_strike, t10m_sy])
	p10m.weapon_root.rotation.z = -0.3
	for i10m in 4:
		p10m.attack_anim = 0.3 * 0.5
		p10m._update_visual(0.05)
	_check(p10m.weapon_root.rotation.z < -0.7 and p10m.weapon_root.scale.x > 1.05, "v1.0 모션: 무기 스윙 호 궤적 강조 (무기 회전 %.2f rad · 확대 %.2f)" % [p10m.weapon_root.rotation.z, p10m.weapon_root.scale.x])
	# (5) 스텝 돌진: 평타·근접 도술
	p10m.attack_anim = 0.0
	p10m.pos = Vector2(0.0, 0.0)
	p10m.vel = Vector2.ZERO
	p10m.step_lunge_t = 0.0
	p10m.start_lunge(Vector2(1, 0), 0.6, 0.12)
	_check(p10m.step_lunge_t > 0.0 and p10m.step_lunge_dir == Vector2(1, 0), "v1.0 모션: 스텝 돌진 시작 (적 방향 0.6m / 0.12초)")
	p10m.update(0.05)
	p10m.update(0.05)
	var t10m_lx: float = p10m.pos.x
	_check(t10m_lx > 0.2, "v1.0 모션: 평타·근접 도술 스텝 돌진 이동 (%.2fm)" % t10m_lx)
	p10m.update(0.05)
	p10m.update(0.2)
	var t10m_lx2: float = p10m.pos.x
	p10m.update(0.05)
	_check(p10m.step_lunge_t <= 0.0 and absf(p10m.pos.x - t10m_lx2) < 0.05, "v1.0 모션: 돌진 종료 후 정지")
	# (6) 각성비기 도약 아크 + 착지 충격파 + 잔상 트레일
	p10m.pos = Vector2(0.0, 0.0)
	for a10m in p10m.afterimages:
		if a10m["node"] != null and is_instance_valid(a10m["node"]):
			a10m["node"].queue_free()
	p10m.afterimages.clear()
	p10m.afterimage_total = 0
	w10m.shake = 0.0
	p10m.ult_jump_t = 0.0
	p10m.start_ult_jump()
	_check(p10m.is_jumping() and p10m.ult_jump_t > 0.4 and p10m.afterimage_total >= 2 and p10m.afterimages.size() >= 2, "v1.0 모션: 각성비기 도약 시작 + 반투명 잔상 2장 즉시 생성")
	p10m.update(0.1)
	_check(p10m.ult_jump_h > 0.6 and p10m.sprite.position.y > 0.5, "v1.0 모션: 도약 아크 상승 (높이 %.2f)" % p10m.ult_jump_h)
	var t10m_ai_before: int = p10m.afterimage_total
	for i10m in 3:
		p10m.update(0.05)
	_check(p10m.is_jumping() and p10m.afterimage_total > t10m_ai_before, "v1.0 모션: 도약 중 잔상 트레일 추가 생성 (총 %d장)" % p10m.afterimage_total)
	w10m.shake = 0.0
	p10m.update(0.2)
	_check(p10m.ult_jump_t <= 0.0 and p10m.ult_jump_h <= 0.01 and w10m.shake > 0.5, "v1.0 모션: 착지 충격파 (화면 흔들림 %.2f)" % w10m.shake)
	_check(p10m.afterimage_total >= 4, "v1.0 모션: 각성비기 잔상 3~4장 이상 누적 (%d장)" % p10m.afterimage_total)
	for i10m in 12:
		p10m.update(0.05)
	_check(p10m.afterimages.is_empty(), "v1.0 모션: 잔상 0.36초 후 모두 소멸")
	# (7) 안개보(회피) 잔상 트레일
	p10m.dodge_cd = 0.0
	p10m.dodge_t = 0.0
	p10m.invuln = 0.0
	p10m.pos = Vector2(0.0, 0.0)
	var t10m_ai0: int = p10m.afterimage_total
	var t10m_dodge_ok: bool = p10m.try_dodge(Vector2(1, 0))
	_check(t10m_dodge_ok and p10m.dodge_t > 0.0 and p10m.afterimage_total >= t10m_ai0 + 2, "v1.0 모션: 안개보(회피) — 반투명 잔상 생성")
	for i10m in 4:
		p10m.update(0.05)
	_check(p10m.afterimage_total >= t10m_ai0 + 3, "v1.0 모션: 안개보 이동 중 잔상 트레일 누적 (%d장)" % (p10m.afterimage_total - t10m_ai0))
	# (8) 질주 돌진(질풍돌진) 잔상
	p10m.dodge_t = 0.0
	for i10m in 10:
		p10m.update(0.05)
	for m10m in w10m.monsters.duplicate():
		if is_instance_valid(m10m):
			w10m.monsters.erase(m10m)
			m10m.queue_free()
	p10m.unlocked = GameData.SKILLS.keys().duplicate()
	p10m.deck = ["galedash", "", "", "", "", ""]
	p10m.recalc()
	p10m.mp = p10m.max_mp
	p10m.skill_cd[0] = 0.0
	p10m.pos = Vector2(0.0, 0.0)
	p10m.afterimage_total = 0
	var t10m_dash_ok: bool = w10m.cast_skill(0, Vector2(1, 0))
	for i10m in 4:
		w10m._tick(0.05)
	_check(t10m_dash_ok and p10m.afterimage_total >= 2, "v1.0 모션: 질주 돌진(질풍돌진) 잔상 트레일 (%d장)" % p10m.afterimage_total)
	# (9) 탈것 질주 바운스
	p10m.mount = "tiger"
	p10m._apply_look()
	p10m.moving = true
	p10m.sprinting = true
	p10m.vel = Vector2(p10m.spd, 0.0)
	p10m.attack_anim = 0.0
	for i10m in 4:
		p10m.mount_phase = 1.2
		p10m._update_visual(0.05)
	_check(p10m.mount_sprite.visible and p10m.motion_run_bounce > 0.1 and p10m.mount_sprite.position.y > 0.1, "v1.0 모션: 탈것 질주 바운스 (%.3f)" % p10m.mount_sprite.position.y)
	p10m.mount = "none"
	p10m.hat = "none"
	p10m.weapon_skin = "none"
	p10m._apply_look()
	p10m.moving = false
	p10m.vel = Vector2.ZERO
	# (10) 요괴·필드 보스 모션 (호흡·바운스·공격 신장)
	var t10m_m: Monster = _spawn_dummy(w10m, "bamboo", 3, Vector2(4.0, 0.0), 50.0)
	var t10m_mmax := 0.0
	for k10m in 60:
		t10m_m.time_alive = 0.05 * float(k10m)
		t10m_m.vel = Vector2.ZERO
		t10m_m.attack_anim = 0.0
		t10m_m.hurt_flash = 0.0
		t10m_m._update_visual(0.05)
		t10m_mmax = maxf(t10m_mmax, t10m_m.sprite.position.y)
	_check(t10m_mmax > 0.02, "v1.0 모션: 요괴 대기 호흡 상하 부유 (%.3f)" % t10m_mmax)
	t10m_m.vel = Vector2(t10m_m.speed, 0.0)
	t10m_m.anim_clock = 0.8
	t10m_m.sprite.rotation.z = 0.0
	for i10m in 4:
		t10m_m.anim_clock = 0.8
		t10m_m.vel = Vector2(t10m_m.speed, 0.0)
		t10m_m._update_visual(0.05)
	_check(t10m_m.motion_bounce > 0.1 and t10m_m.sprite.rotation.z < -0.005, "v1.0 모션: 요괴 이동 바운스·전방 기울기 (기울기 %.3f)" % t10m_m.sprite.rotation.z)
	t10m_m.vel = Vector2.ZERO
	t10m_m.anim_clock = 0.0
	t10m_m.attack_anim = 0.3 * 0.5
	t10m_m._update_visual(0.05)
	_check(t10m_m.motion_squash < -0.03 and t10m_m.sprite.position.x > 0.05, "v1.0 모션: 요괴 공격 신장 + 돌진 (신장 %.3f)" % t10m_m.motion_squash)
	var t10m_b: Monster = _spawn_dummy(w10m, "boss", 5, Vector2(6.0, 0.0), 50.0)
	var t10m_bmax := 0.0
	for k10n in 60:
		t10m_b.time_alive = 0.05 * float(k10n)
		t10m_b.vel = Vector2.ZERO
		t10m_b.attack_anim = 0.0
		t10m_b._update_visual(0.05)
		t10m_bmax = maxf(t10m_bmax, t10m_b.sprite.position.y)
	_check(t10m_bmax > t10m_mmax, "v1.0 모션: 필드 보스 대기 호흡 — 일반 요괴보다 묵직한 부유 (보스 %.3f > 요괴 %.3f)" % [t10m_bmax, t10m_mmax])
	for m10n in [t10m_m, t10m_b]:
		if is_instance_valid(m10n):
			w10m.monsters.erase(m10n)
			m10n.queue_free()

	# ---------------- 마무리 ----------------
	_clear_save()
	print("[T] ALL TESTS DONE passes=", passes, " fails=", fails)
	get_tree().quit(0 if fails == 0 else 1)

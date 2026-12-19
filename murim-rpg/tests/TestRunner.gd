extends Node
## 자동 테스트: 타이틀 → 직업 선택 → 전투/자동사냥/보스/인벤토리/저장 전 과정을 헤드리스로 검증

var main
var fails := 0

func _ready() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	print("[T] state=", main.state)
	assert(main.title != null)

	# 직업 선택 화면
	main.show_select()
	await get_tree().process_frame
	print("[T] state=", main.state, " cards=", main.class_sel.card_rects.size())

	# 세 직업 모두 시작 및 기본 동작
	for cid in ["musa", "sulsa", "dosa"]:
		main.start_new(cid)
		await get_tree().process_frame
		var w: World = main.world
		print("[T] === class ", cid, " lvl=", w.player.level, " hp=", w.player.hp, "/", w.player.max_hp, " mp=", w.player.mp, " atk=", w.player.atk)
		# 기본 공격 / 스킬 3종 강제 시전
		for i in 3:
			w.player.mp = w.player.max_mp
			w.player.skill_cd[i] = 0.0
			var ok: bool = w.cast_skill(i, Vector2(1, 0))
			print("[T]   skill", i, " ", w.player.cdef["skills"][i]["name"], " -> ", ok)
			_step(w, 20, 0.05)
			if i == 1 and cid == "dosa":
				print("[T]   after heal hp=", int(w.player.hp))
		w.player.atk_cd = 0.0
		w.do_basic_attack(Vector2(1, 0))
		_step(w, 10, 0.05)
		# 2배속 자동사냥 60초
		w.auto_hunt = true
		w.player.hp = w.player.max_hp
		w.player.mp = w.player.max_mp
		w.player.hp_pot = 5
		w.player.mp_pot = 5
		var t0 := 0.0
		var boss_seen := false
		var max_level := 1
		for k in 1200:
			_step(w, 1, 0.05)
			t0 += 0.05
			if w.boss_alive and is_instance_valid(w.boss) and w.boss.alive:
				boss_seen = true
			max_level = maxi(max_level, w.player.level)
		print("[T]   after 60s auto: lvl=", w.player.level, " exp=", w.player.exp, " gold=", w.player.gold, " kills=", w.player.kills, " inv=", w.player.inventory.size(), " boss_seen=", boss_seen, " bossKills=", w.player.boss_kills, " hp=", int(w.player.hp), " mp=", int(w.player.mp), " dead=", w.player.dead, " monsters=", w.monsters.size(), " loots=", w.loots.size())
		# 인벤토리 열기 → 아이템 장착 → 일괄 판매
		main.open_inventory()
		await get_tree().process_frame
		print("[T]   inventory visible=", main.inventory.visible, " paused=", main.is_paused_by_ui())
		if w.player.inventory.size() > 0:
			var before_atk := w.player.atk
			w.equip_from_inventory(0)
			print("[T]   equipped: weapon=", w.player.equipped["weapon"] != null, " armor=", w.player.equipped["armor"] != null, " ring=", w.player.equipped["ring"] != null, " atk ", int(before_atk), "->", int(w.player.atk), " power=", int(w.player.power()))
		# 강제 아이템 지급 (등급별)
		for r in 4:
			w.give_item(GameData.make_item(["weapon", "armor", "ring"][r % 3], r, w.player.level + 1))
		var gold_before := w.player.gold
		var cnt := w.player.inventory.size()
		var sold: int = w.sell_all()
		print("[T]   sell_all items=", cnt, " +gold=", sold, " gold ", gold_before, "->", w.player.gold, " inv=", w.player.inventory.size())
		main.close_inventory()
		await get_tree().process_frame
		w.save_game()
		var sv: Dictionary = World.read_save()
		print("[T]   save keys=", sv.keys().size(), " class=", sv.get("class", "?"), " level=", sv.get("level", -1))
		# 이어하기
		main.return_to_title()
		await get_tree().process_frame
		print("[T]   title again save=", not main.title.save.is_empty())
		main.continue_game()
		await get_tree().process_frame
		print("[T]   continued class=", main.world.player.class_id, " lvl=", main.world.player.level, " gold=", main.world.player.gold)
		# 정리: 저장 파일 삭제는 하지 않음(마지막 도사 저장 유지)
		if cid != "dosa":
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))

	# 사망 → 부활 확인
	var w2: World = main.world
	w2.auto_hunt = false
	# 그리기 코드 전 상태 연습 (보스 + 자동사냥 + 토스트 + 가방)
	w2.give_item(GameData.make_item("weapon", 3, 5))
	w2.give_item(GameData.make_item("armor", 2, 5))
	w2.give_item(GameData.make_item("ring", 1, 5))
	w2.player.gold = 123456
	w2._spawn_boss()
	w2.auto_hunt = true
	for i in 6:
		w2._process(0.05)
		main.hud.queue_redraw()
		await get_tree().process_frame
	main.hud.toast("토스트 테스트 메시지", Ui.GOLD)
	main.open_inventory()
	for i in 3:
		main.inventory.queue_redraw()
		await get_tree().process_frame
	main.inventory.scroll = 1
	main.inventory.queue_redraw()
	await get_tree().process_frame
	await _test_inventory_pointer(main, w2)
	main.close_inventory()
	await get_tree().process_frame
	await _test_manual_auto_aim(main, w2)
	await _test_v020(main, w2)
	w2.auto_hunt = false
	w2.player.take_damage(999999.0)
	for i in 3:
		main.hud.queue_redraw()
		await get_tree().process_frame
	print("[T] dead overlay drawn, dead=", w2.player.dead)
	_step(w2, 70, 0.05)
	print("[T] after death/revive: dead=", w2.player.dead, " hp=", int(w2.player.hp), "/", int(w2.player.max_hp))
	await _test_save_compat_and_growth(main)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	print("[T] ALL TESTS DONE fails=", fails)
	get_tree().quit(0)

func _step(w: World, frames: int, dt: float) -> void:
	for i in frames:
		w._process(dt)

# ---------------- 수동 공격/스킬 자동 조준 테스트 ----------------

func _clear_monsters(w: World) -> void:
	for m in w.monsters:
		if is_instance_valid(m):
			m.queue_free()
	w.monsters.clear()
	w.boss = null
	w.boss_alive = false

func _clear_projectiles(w: World) -> void:
	for pr in w.projectiles:
		if is_instance_valid(pr):
			pr.queue_free()
	w.projectiles.clear()

func _spawn_test_monster(w: World, pos: Vector2) -> Monster:
	var m := Monster.new()
	m.setup(w, "boar", 1, pos)
	w.add_child(m)
	w.monsters.append(m)
	m.speed = 0.0
	m.aggro = false
	m.home = pos
	m.wander_target = pos
	return m

func _test_manual_auto_aim(main, w: World) -> void:
	var p: Player = w.player
	w.auto_hunt = false
	w.dash_t = -1.0
	w.boss_cd = 999.0
	w.boss_timer = 0.0
	w.kills_for_boss = 0
	# 테스트 중 구역 몬스터가 새로 스폰되지 않게 예약 타이머를 밀어둔다
	for zi in GameData.SPAWN_ZONES.size():
		w._spawn_timers[zi] = 999.0
	p.dead = false
	p.hp = p.max_hp
	p.mp = p.max_mp
	p.atk_cd = 0.0
	for i in 3:
		p.skill_cd[i] = 0.0
	p.position = Vector2(960.0, 840.0)
	p.facing = 1
	p.aim = Vector2(1, 0)
	print("[T] --- manual auto-aim tests: class=", p.class_id, " atk_kind=", p.cdef["atk_kind"], " atk_range=", p.cdef["atk_range"])
	_check(p.cdef["atk_kind"] == "ranged", "test class uses ranged basic attack")

	# 1) 원거리 평타: 오른쪽을 바라보는(facing=1) 상태에서 왼쪽 200px의 적을 자동 조준해 명중
	_clear_monsters(w)
	_clear_projectiles(w)
	var m1: Monster = _spawn_test_monster(w, p.global_position + Vector2(-200, 0))
	var hp1_before: float = m1.hp
	w.do_basic_attack(Vector2(1, 0))
	_check(p.facing == -1, "ranged basic turns toward nearest enemy (facing=%d)" % p.facing)
	var bolt_ok := false
	if w.projectiles.size() > 0:
		bolt_ok = (w.projectiles[w.projectiles.size() - 1].dir as Vector2).dot(Vector2(-1, 0)) > 0.99
	_check(bolt_ok, "ranged basic projectile aimed at nearest enemy")
	_step(w, 20, 0.05)
	_check(m1.hp < hp1_before or not m1.alive, "ranged basic auto-aim hits nearest enemy (hp %.0f -> %.0f)" % [hp1_before, m1.hp])

	# 2) 범위(550px) 밖의 적만 있으면 자동 조준하지 않고 기존 방향으로 발사
	_clear_monsters(w)
	_clear_projectiles(w)
	_step(w, 1, 0.05)
	_clear_projectiles(w)
	var m_far: Monster = _spawn_test_monster(w, p.global_position + Vector2(-600, 0))
	p.atk_cd = 0.0
	p.facing = 1
	p.aim = Vector2(1, 0)
	w.do_basic_attack(Vector2(1, 0))
	_check(p.facing == 1, "enemy beyond 550px does not trigger auto-aim (facing=%d)" % p.facing)
	var far_dir_ok := false
	if w.projectiles.size() > 0:
		far_dir_ok = (w.projectiles[w.projectiles.size() - 1].dir as Vector2).dot(Vector2(1, 0)) > 0.99
	_check(far_dir_ok, "no enemy in range: projectile keeps original direction")
	_clear_monsters(w)
	_clear_projectiles(w)

	# 3) 방향성 원거리 스킬(도사 영혼검진): 반대편 적을 자동 조준해 명중
	p.mp = p.max_mp
	for i in 3:
		p.skill_cd[i] = 0.0
	p.facing = 1
	p.aim = Vector2(1, 0)
	var m2: Monster = _spawn_test_monster(w, p.global_position + Vector2(-220, 0))
	var hp2_before: float = m2.hp
	var cast_ok: bool = w.cast_skill(2, Vector2(1, 0))
	_check(cast_ok, "directional skill (soulsword) cast ok")
	_check(p.facing == -1, "directional skill turns toward nearest enemy (facing=%d)" % p.facing)
	var wave_ok := false
	if w.projectiles.size() > 0:
		wave_ok = (w.projectiles[w.projectiles.size() - 1].dir as Vector2).dot(Vector2(-1, 0)) > 0.99
	_check(wave_ok, "directional skill aimed at nearest enemy")
	_step(w, 20, 0.05)
	_check(m2.hp < hp2_before or not m2.alive, "directional skill auto-aim hits nearest enemy (hp %.0f -> %.0f)" % [hp2_before, m2.hp])

	# 정리: 스폰 타이머/보스 타이머 원복
	_clear_monsters(w)
	_clear_projectiles(w)
	for zi in GameData.SPAWN_ZONES.size():
		w._spawn_timers[zi] = 0.0
	w.boss_cd = 0.0
	await get_tree().process_frame
	print("[T] manual auto-aim tests done fails=", fails)

# ---------------- 가방(인벤토리) 포인터 입력 테스트 ----------------

func _check(cond: bool, label: String) -> void:
	if cond:
		print("[T]   PASS ", label)
	else:
		fails += 1
		print("[T]   FAIL ", label)

func _touch_ev(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	return e

func _drag_ev(index: int, pos: Vector2, rel: Vector2) -> InputEventScreenDrag:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = rel
	return e

func _mouse_btn(pos: Vector2, pressed: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	return e

func _mouse_move(pos: Vector2, rel: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	return e

func _tap_touch(ui, pos: Vector2) -> void:
	ui._gui_input(_touch_ev(0, pos, true))
	ui._gui_input(_touch_ev(0, pos, false))

func _test_inventory_pointer(main, w: World) -> void:
	var ui: Inventory = main.inventory
	var p: Player = w.player
	p.inventory.clear()
	p.equipped["weapon"] = null
	p.equipped["armor"] = null
	p.equipped["ring"] = null
	p.recalc()
	var it_w0: Dictionary = GameData.make_item("weapon", 0, 5)
	var it_a1: Dictionary = GameData.make_item("armor", 1, 5)
	var it_r2: Dictionary = GameData.make_item("ring", 2, 5)
	var it_w3: Dictionary = GameData.make_item("weapon", 3, 5)
	var it_a3: Dictionary = GameData.make_item("armor", 3, 5)
	var it_r0: Dictionary = GameData.make_item("ring", 0, 5)
	var it_w1: Dictionary = GameData.make_item("weapon", 1, 5)
	for it in [it_w0, it_a1, it_r2, it_w3, it_a3, it_r0, it_w1]:
		p.inventory.append(it)
	ui.open()
	ui.scroll = 0
	ui.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	print("[T] --- inventory pointer tests: rows=", ui.row_rects.size(), " slots=", ui.equip_slot_rects.size(), " opt=", ui.btn_optimize)
	_check(ui.row_rects.size() == 5, "list shows 5 rows")
	_check(ui.equip_slot_rects.size() == 3, "3 equip slots drawn")
	_check(ui.btn_optimize.size.x > 0.0, "optimize button laid out")

	# 1) 터치 드래그(스크롤): 누를 때/뗄 때 아이템이 절대 장착되지 않아야 한다 (제보 버그)
	var rr0: Rect2 = ui.row_rects[0]["rect"]
	var start: Vector2 = rr0.position + Vector2(rr0.size.x * 0.38, rr0.size.y * 0.5)
	var inv_n0: int = p.inventory.size()
	ui._gui_input(_touch_ev(0, start, true))
	_check(p.equipped["weapon"] == null and is_same(p.inventory[0], it_w0) and p.inventory.size() == inv_n0, "touch down on row does not equip")
	for i in 6:
		ui._gui_input(_drag_ev(0, start + Vector2(0, -12.0 * (i + 1)), Vector2(0, -12)))
	ui._gui_input(_touch_ev(0, start + Vector2(0, -72.0), false))
	_check(p.equipped["weapon"] == null and is_same(p.inventory[0], it_w0) and p.inventory.size() == inv_n0, "touch drag up does not equip")
	_check(ui.scroll == 1, "touch drag up scrolls one row (scroll=%d)" % ui.scroll)

	# 2) 마우스 드래그(장착 버튼 위에서 시작): 장착되지 않고 스크롤만 된다
	ui.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var eq0: Rect2 = ui.row_rects[0]["equip"]
	var mstart: Vector2 = eq0.position + eq0.size * 0.5
	ui._gui_input(_mouse_btn(mstart, true))
	ui._gui_input(_mouse_move(mstart + Vector2(0, -30), Vector2(0, -30)))
	ui._gui_input(_mouse_move(mstart + Vector2(0, -60), Vector2(0, -30)))
	ui._gui_input(_mouse_btn(mstart + Vector2(0, -60), false))
	_check(p.equipped["weapon"] == null and p.inventory.size() == inv_n0, "mouse drag from equip button does not equip")
	_check(ui.scroll == 2, "mouse drag scrolls to row 2 (scroll=%d)" % ui.scroll)

	# 3) 짧은 탭: 보유 장비 행을 탭하면 그 아이템만 장착된다 (scroll=2 -> 행 0 = it_r2)
	ui.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var tap_rr: Rect2 = ui.row_rects[0]["rect"]
	var tap_pos: Vector2 = tap_rr.position + Vector2(tap_rr.size.x * 0.38, tap_rr.size.y * 0.5)
	var inv_n1: int = p.inventory.size()
	_tap_touch(ui, tap_pos)
	_check(is_same(p.equipped["ring"], it_r2) and p.inventory.size() == inv_n1 - 1, "short tap equips the tapped row item")
	_check(ui.scroll <= maxi(0, p.inventory.size() - Inventory.VISIBLE_ROWS), "scroll clamped after equip")

	# 4) 장착 슬롯: 드래그해도 해제되지 않고, 탭하면 해제된다
	ui.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var ring_card: Rect2 = ui.equip_slot_rects[2]["rect"]
	var card_pos: Vector2 = ring_card.position + ring_card.size * 0.5
	var inv_n2: int = p.inventory.size()
	ui._gui_input(_touch_ev(0, card_pos, true))
	for i in 4:
		ui._gui_input(_drag_ev(0, card_pos + Vector2(0, -10.0 * (i + 1)), Vector2(0, -10)))
	ui._gui_input(_touch_ev(0, card_pos + Vector2(0, -40.0), false))
	_check(is_same(p.equipped["ring"], it_r2) and p.inventory.size() == inv_n2, "drag from equip slot does not unequip")
	_tap_touch(ui, card_pos)
	_check(p.equipped["ring"] == null and p.inventory.size() == inv_n2 + 1, "short tap on equip slot unequips")

	# 5) 최적 장착: 슬롯별 최고 전투력 장비를 한 번에 장착, 이후에는 변경 없음
	ui.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(w.count_optimizable_slots() == 3, "3 slots optimizable before optimize")
	var opt_pos: Vector2 = ui.btn_optimize.position + ui.btn_optimize.size * 0.5
	_tap_touch(ui, opt_pos)
	var best_ok: bool = is_same(p.equipped["weapon"], it_w3) and is_same(p.equipped["armor"], it_a3) and is_same(p.equipped["ring"], it_r2)
	_check(best_ok, "optimize equips best item for every slot")
	_check(w.count_optimizable_slots() == 0, "no slot optimizable after optimize (inv=%d)" % p.inventory.size())
	var before_opt_n: int = p.inventory.size()
	ui.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_tap_touch(ui, opt_pos)
	_check(p.inventory.size() == before_opt_n and is_same(p.equipped["weapon"], it_w3) and is_same(p.equipped["armor"], it_a3) and is_same(p.equipped["ring"], it_r2), "optimize tap again equips nothing and keeps gear")

	# 6) 닫기 버튼: 드래그로는 닫히지 않고, 짧은 탭으로 닫힌다
	var close_pos: Vector2 = ui.btn_close.position + ui.btn_close.size * 0.5
	ui._gui_input(_touch_ev(0, close_pos, true))
	ui._gui_input(_drag_ev(0, close_pos + Vector2(0, -30), Vector2(0, -30)))
	ui._gui_input(_touch_ev(0, close_pos + Vector2(0, -30), false))
	_check(ui.visible, "drag starting on close button does not close")
	_tap_touch(ui, close_pos)
	_check(not ui.visible, "short tap on close button closes")
	ui.open()
	ui.queue_redraw()
	await get_tree().process_frame
	print("[T] inventory pointer tests done fails=", fails)

# ---------------- v0.2.0: 가이드 퀘스트 / 타겟 링 / TEST 패널 / 세이브 호환·성장 곡선 ----------------

func _total_exp(p: Player) -> int:
	var t: int = p.exp
	for lv in range(1, p.level):
		t += GameData.exp_needed(lv)
	return t

func _spawn_named(w: World, kind: String, pos: Vector2, lvl: int = 1) -> Monster:
	var m := Monster.new()
	m.setup(w, kind, lvl, pos)
	w.add_child(m)
	w.monsters.append(m)
	m.speed = 0.0
	m.aggro = false
	m.spawn_t = 0.0
	return m

func _kill_monster(w: World, kind: String, lvl: int = 1) -> void:
	var m := _spawn_named(w, kind, w.player.global_position + Vector2(140, 0), lvl)
	m.take_damage(999999.0, false, w.player.global_position)

func _find_item_index(p: Player, name_substr: String) -> int:
	for i in p.inventory.size():
		if str(p.inventory[i].get("name", "")) == name_substr:
			return i
	return -1

func _find_item(p: Player, name_substr: String) -> Dictionary:
	var idx: int = _find_item_index(p, name_substr)
	return p.inventory[idx] if idx >= 0 else {}

func _clear_loots(w: World) -> void:
	for l in w.loots:
		if is_instance_valid(l):
			l.queue_free()
	w.loots.clear()

func _test_v020(main, w: World) -> void:
	var p: Player = w.player
	w.auto_hunt = false
	w.target_monster = null
	p.dead = false
	p.hp = p.max_hp
	p.mp = p.max_mp
	p.atk_cd = 0.0
	p.invuln = 0.0
	w.dash_t = -1.0
	_clear_monsters(w)
	_clear_projectiles(w)
	_clear_loots(w)
	for zi in GameData.SPAWN_ZONES.size():
		w._spawn_timers[zi] = 999.0
	w.boss_cd = 999.0
	w.boss_timer = 0.0
	w.kills_for_boss = 0
	p.position = Vector2(960.0, 840.0)
	# 퀘스트 초기화
	w.quest_idx = 0
	w.quest_prog = 0
	w.quest_guide_kind = ""
	w.quest_auto_tap = false
	p.equipped["weapon"] = null
	p.equipped["armor"] = null
	p.equipped["ring"] = null
	p.inventory.clear()
	p.hp_pot = 5
	p.mp_pot = 3
	p.gold = 100
	p.recalc()
	p.hp = p.max_hp
	p.mp = p.max_mp
	w._quest_refresh_auto(true)
	print("[T] --- v0.2.0 quest / target / TEST tests")
	_check(w.quest_idx == 0 and str(w.quest_def()["title"]) == "초입 수련", "quest 0 is 초입 수련")
	_check(not w.quest_is_done(), "quest 0 not done initially")

	# 1) 초입 수련: 요괴 멧돼지 5마리 (다른 종은 카운트 안 됨)
	_kill_monster(w, "spider", 1)
	_check(w.quest_prog == 0, "non-target kill does not advance boar quest (prog=%d)" % w.quest_prog)
	for i in 4:
		_kill_monster(w, "boar", 1)
	_check(w.quest_prog == 4 and not w.quest_is_done(), "4 boar kills -> 4/5 not done")
	_kill_monster(w, "boar", 1)
	_check(w.quest_prog == 5 and w.quest_is_done(), "5 boar kills -> quest done")
	var exp0: int = _total_exp(p)
	var gold0: int = p.gold
	var ok1: bool = w.claim_quest_reward()
	_check(ok1 and p.gold == gold0 + 100, "quest1 gold +100 (%d -> %d)" % [gold0, p.gold])
	_check(_total_exp(p) == exp0 + 60, "quest1 exp +60 (total %d -> %d)" % [exp0, _total_exp(p)])
	var q1_item: Dictionary = _find_item(p, "청강도")
	_check(not q1_item.is_empty() and int(q1_item["rarity"]) == 1 and str(q1_item["slot"]) == "weapon", "quest1 grants [고급] 청강도")
	_check(w.quest_idx == 1 and str(w.quest_def()["title"]) == "장비 갖추기" and w.quest_prog == 0, "quest advances to 장비 갖추기")
	_check(not w.quest_is_done(), "equip quest not done before equipping")

	# 2) 장비 갖추기: 가방에서 장비 장착 → 완료
	var idx: int = _find_item_index(p, "청강도")
	w.equip_from_inventory(idx)
	_check(w.quest_is_done() and w.quest_prog == 1, "equipping gear completes 장비 갖추기")
	var gold1: int = p.gold
	var pot1: int = p.hp_pot
	var exp1: int = _total_exp(p)
	var ok2: bool = w.claim_quest_reward()
	_check(ok2 and p.gold == gold1 + 120 and p.hp_pot == pot1 + 5 and _total_exp(p) == exp1 + 80, "quest2 rewards: HP potion 5 + 120 G + EXP 80")
	_check(w.quest_idx == 2 and str(w.quest_def()["title"]) == "거미 소굴 정리", "quest advances to 거미 소굴 정리")

	# 장비를 이미 장착 중인 상태에서 장비 퀘스트로 진입하면 즉시 완료
	var keep_idx: int = w.quest_idx
	w.quest_idx = 1
	w.quest_prog = 0
	w._quest_refresh_auto(true)
	_check(w.quest_is_done(), "equip quest auto-completes when gear already equipped")
	w.quest_idx = keep_idx
	w.quest_prog = 0

	# 3) 거미 소굴 정리: 독혈 거미 8마리
	for i in 8:
		_kill_monster(w, "spider", 2)
	var exp2: int = _total_exp(p)
	var gold2: int = p.gold
	_check(w.quest_is_done() and w.quest_prog == 8, "8 spider kills completes 거미 소굴 정리")
	w.claim_quest_reward()
	var q3_item: Dictionary = _find_item(p, "흑철 갑주")
	_check(p.gold == gold2 + 180 and _total_exp(p) == exp2 + 140, "quest3 rewards: 180 G + EXP 140 (gold %d->%d, exp %d->%d)" % [gold2, p.gold, exp2, _total_exp(p)])
	_check(not q3_item.is_empty() and int(q3_item["rarity"]) == 1 and str(q3_item["slot"]) == "armor", "quest3 grants [고급] 흑철 갑주")
	_check(w.quest_idx == 3 and str(w.quest_def()["title"]) == "흑풍 산적 토벌", "quest advances to 흑풍 산적 토벌")

	# 4) 흑풍 산적 토벌: 흑풍 산적 10마리
	for i in 10:
		_kill_monster(w, "bandit", 3)
	var exp3: int = _total_exp(p)
	var gold3: int = p.gold
	_check(w.quest_is_done() and w.quest_prog == 10, "10 bandit kills completes 흑풍 산적 토벌")
	w.claim_quest_reward()
	var q4_item: Dictionary = _find_item(p, "청옥 호반지")
	_check(p.gold == gold3 + 300 and _total_exp(p) == exp3 + 240, "quest4 rewards: 300 G + EXP 240 (gold %d->%d, exp %d->%d)" % [gold3, p.gold, exp3, _total_exp(p)])
	_check(not q4_item.is_empty() and int(q4_item["rarity"]) == 2 and str(q4_item["slot"]) == "ring", "quest4 grants [희귀] 청옥 호반지")
	_check(w.quest_idx == 4 and str(w.quest_def()["title"]) == "고성의 위협", "quest advances to 고성의 위협")

	# 5) 고성의 위협: 혈마거인 1회 처치
	w._spawn_boss()
	var boss_m: Monster = w.boss
	_check(boss_m != null and boss_m.alive and boss_m.kind == "boss", "boss spawned for quest")
	boss_m.take_damage(9999999.0, false, p.global_position)
	_check(w.quest_is_done() and w.quest_prog == 1, "boss kill completes 고성의 위협")
	var exp4: int = _total_exp(p)
	var gold4: int = p.gold
	w.claim_quest_reward()
	var q5_item: Dictionary = _find_item(p, "천마 참월도")
	_check(p.gold == gold4 + 800 and _total_exp(p) == exp4 + 500, "quest5 rewards: 800 G + EXP 500")
	_check(not q5_item.is_empty() and int(q5_item["rarity"]) == 3 and str(q5_item["slot"]) == "weapon", "quest5 grants [영웅] 천마 참월도")
	_check(w.quest_idx == 5 and str(w.quest_def()["title"]) == "무림 정예 토벌" and bool(w.quest_def().get("repeat", false)), "quest advances to repeat 무림 정예 토벌")

	# 6) 반복 임무: 아무 몬스터 15마리 → 250 G + EXP 200, 무한 반복
	for i in 8:
		_kill_monster(w, "boar", 5)
	for i in 7:
		_kill_monster(w, "spider", 5)
	_check(w.quest_is_done() and w.quest_prog == 15, "15 mixed kills complete repeat quest")
	var exp5: int = _total_exp(p)
	var gold5: int = p.gold
	w.claim_quest_reward()
	_check(p.gold == gold5 + 250 and _total_exp(p) == exp5 + 200, "repeat quest rewards 250 G + EXP 200")
	_check(w.quest_idx == 5 and w.quest_prog == 0 and not w.quest_is_done(), "repeat quest resets for infinite loop")
	for i in 15:
		_kill_monster(w, "bandit", 5)
	_check(w.quest_is_done(), "repeat quest counts any kind (second loop)")
	w.claim_quest_reward()
	_check(w.quest_idx == 5 and w.quest_prog == 0, "repeat quest stays at index 5 after second claim")
	_clear_loots(w)

	# 7) 원터치 길잡이: 처치 퀘스트 탭 → 구역 자동 이동 + AUTO 사냥
	w.quest_idx = 0
	w.quest_prog = 0
	w.auto_hunt = false
	w.quest_guide_kind = ""
	w.quest_auto_tap = false
	_clear_monsters(w)
	p.position = Vector2(960.0, 840.0)
	p.dead = false
	p.hp = p.max_hp
	p.mp = p.max_mp
	p.atk_cd = 0.0
	w.boss_cd = 999.0
	w.boss_timer = -10000.0
	w.quest_panel_tapped()
	_check(w.auto_hunt and w.quest_guide_kind == "boar" and w.quest_auto_tap, "tapping kill quest starts AUTO guide (goal=boar)")
	var d0: float = p.global_position.distance_to(Vector2(520, 760))
	_step(w, 20, 0.05)
	var d1: float = p.global_position.distance_to(Vector2(520, 760))
	_check(d1 < d0 - 8.0, "guide auto-moves toward target zone (dist %.0f -> %.0f)" % [d0, d1])
	# 길잡이는 목표 종류를 우선 추적 (가까운 다른 종이 있어도)
	var sp_near: Monster = _spawn_named(w, "spider", p.global_position + Vector2(60, -70), 1)
	var bo_far: Monster = _spawn_named(w, "boar", p.global_position + Vector2(-260, 0), 1)
	w.auto_think = 0.0
	_step(w, 1, 0.05)
	_check(w.auto_target == bo_far and sp_near.alive, "guide prefers the quest target kind over closer other monster")
	var prog0: int = w.quest_prog
	var killed_ok := false
	for i in 240:
		_step(w, 1, 0.05)
		if w.quest_prog > prog0:
			killed_ok = true
			break
	_check(killed_ok, "guide AUTO hunt kills target and advances quest (prog %d -> %d)" % [prog0, w.quest_prog])
	w.auto_hunt = false
	_step(w, 1, 0.05)
	_check(w.quest_guide_kind == "" and not w.quest_auto_tap, "turning AUTO off clears quest guide")
	_clear_monsters(w)

	# 8) 장비 퀘스트 탭 → 가방 자동 오픈
	w.quest_idx = 1
	w.quest_prog = 0
	p.equipped["weapon"] = null
	p.equipped["armor"] = null
	p.equipped["ring"] = null
	p.recalc()
	w.quest_panel_tapped()
	await get_tree().process_frame
	_check(main.inventory.visible, "tapping equip quest opens inventory")
	main.close_inventory()
	await get_tree().process_frame

	# 9) 완료된 퀘스트 탭 → 보상 수령
	w.quest_idx = 0
	w.quest_prog = 5
	p.gold = 0
	w.quest_panel_tapped()
	_check(p.gold == 100 and w.quest_idx == 1 and w.quest_prog == 0, "tapping completed quest claims reward (gold=%d idx=%d)" % [p.gold, w.quest_idx])
	_clear_loots(w)

	# 10) 타겟 링 + 상단 타겟 정보
	w.auto_hunt = false
	w.quest_guide_kind = ""
	_clear_monsters(w)
	w.target_monster = null
	w.boss_cd = 999.0
	w.boss_timer = -10000.0
	p.position = Vector2(960.0, 840.0)
	p.facing = 1
	p.atk_cd = 0.0
	p.dead = false
	p.hp = p.max_hp
	p.mp = p.max_mp
	w.quest_idx = 0
	w.quest_prog = 0
	var m_t: Monster = _spawn_named(w, "boar", p.global_position + Vector2(200, 0), 1)
	_step(w, 1, 0.05)
	w.do_basic_attack(Vector2(1, 0))
	_check(w.target_monster == m_t and m_t.show_ring, "manual attack auto-aim sets target ring on nearest monster")
	var tb: Dictionary = main.hud._target_bar_data()
	_check(not tb.is_empty() and str(tb["name"]) == "요괴 멧돼지" and float(tb["ratio"]) > 0.0, "top target info shows name and hp")
	var m_other: Monster = _spawn_named(w, "spider", p.global_position + Vector2(-320, 0), 1)
	_check(not m_other.show_ring, "non-target monster has no ring")
	m_t.take_damage(999999.0, false, p.global_position)
	_check(not m_t.show_ring and w.target_monster == null, "target ring removed and target cleared on kill")
	_check(main.hud._target_bar_data().is_empty(), "target info hidden when no target")
	# 보스 출현 중에는 보스 체력바 우선
	w._spawn_boss()
	_step(w, 2, 0.05)
	w._set_target(m_other)
	_check(main.hud._target_bar_data().is_empty(), "boss bar takes priority over normal target info")
	w.boss.take_damage(9999999.0, false, p.global_position)
	_step(w, 2, 0.05)
	_clear_monsters(w)
	# AUTO 사냥 타겟 링
	var m_a: Monster = _spawn_named(w, "bandit", p.global_position + Vector2(300, 0), 30)
	w.auto_hunt = true
	w.auto_think = 0.0
	_step(w, 2, 0.05)
	_check(w.auto_target == m_a and w.target_monster == m_a and m_a.show_ring, "auto hunt target gets target ring")
	w.auto_hunt = false
	_step(w, 60, 0.05)
	_check(w.target_monster == null and not m_a.show_ring, "target ring clears after AUTO off and idle 3s")
	_clear_monsters(w)

	# 11) TEST 패널 (HUD 버튼 → 모달 → 지급 기능)
	w.auto_hunt = false
	p.dead = false
	p.hp = p.max_hp
	p.mp = p.max_mp
	p.gold = 0
	p.inventory.clear()
	var trc: Vector2 = main.hud._test_rect().position + main.hud._test_rect().size * 0.5
	main.hud._press(trc, -1)
	_check(main.hud.test_modal_open, "tapping TEST button opens test modal")
	_check(main.is_paused_by_ui(), "test modal pauses the game")
	main.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.hud.test_btn_rects.size() == 6, "test modal has 6 action buttons")
	var b0: Rect2 = main.hud.test_btn_rects[0]["rect"]
	main.hud._gui_input(_touch_ev(0, b0.position + b0.size * 0.5, true))
	main.hud._gui_input(_touch_ev(0, b0.position + b0.size * 0.5, false))
	_check(p.gold == 1000, "TEST +1,000 G grants gold (gold=%d)" % p.gold)
	var lv_before: int = p.level
	var b1: Rect2 = main.hud.test_btn_rects[1]["rect"]
	main.hud._test_modal_press(b1.position + b1.size * 0.5)
	_check(p.level == lv_before + 1, "TEST level up (+1 Lv) (%d -> %d)" % [lv_before, p.level])
	var b2: Rect2 = main.hud.test_btn_rects[2]["rect"]
	main.hud._test_modal_press(b2.position + b2.size * 0.5)
	var hero_slots := {}
	for it in p.inventory:
		if int(it["rarity"]) == 3:
			hero_slots[str(it["slot"])] = true
	_check(p.inventory.size() == 3 and hero_slots.has("weapon") and hero_slots.has("armor") and hero_slots.has("ring"), "TEST hero items grants 3 rarity-3 items (weapon/armor/ring)")
	_clear_monsters(w)
	w.boss = null
	w.boss_alive = false
	var b3: Rect2 = main.hud.test_btn_rects[3]["rect"]
	main.hud._test_modal_press(b3.position + b3.size * 0.5)
	_check(w.boss_alive and w.boss != null and is_instance_valid(w.boss) and w.boss.kind == "boss" and w.boss.alive, "TEST spawn boss summons 혈마거인 immediately")
	main.hud._test_modal_press(b3.position + b3.size * 0.5)
	var boss_cnt := 0
	for m in w.monsters:
		if is_instance_valid(m) and m.alive and m.kind == "boss":
			boss_cnt += 1
	_check(boss_cnt == 1, "TEST spawn boss does not duplicate existing boss (count=%d)" % boss_cnt)
	p.hp = 1.0
	p.mp = 0.0
	var b4: Rect2 = main.hud.test_btn_rects[4]["rect"]
	main.hud._test_modal_press(b4.position + b4.size * 0.5)
	_check(is_equal_approx(p.hp, p.max_hp) and is_equal_approx(p.mp, p.max_mp), "TEST full heal restores HP/MP")
	var hp0: int = p.hp_pot
	var mp0: int = p.mp_pot
	var b5: Rect2 = main.hud.test_btn_rects[5]["rect"]
	main.hud._test_modal_press(b5.position + b5.size * 0.5)
	_check(p.hp_pot == hp0 + 10 and p.mp_pot == mp0 + 10, "TEST potions +10 (hp %d->%d, mp %d->%d)" % [hp0, p.hp_pot, mp0, p.mp_pot])
	var pos_before: Vector2 = p.position
	p.move_input = Vector2(1, 0)
	w._process(0.05)
	p.move_input = Vector2.ZERO
	_check(p.position.distance_to(pos_before) < 0.01, "world is paused while test modal open")
	var cr: Rect2 = main.hud.test_close_rect
	main.hud._test_modal_press(cr.position + cr.size * 0.5)
	_check(not main.hud.test_modal_open and not main.is_paused_by_ui(), "test modal closes via 닫기 button")
	var trc2: Vector2 = main.hud._test_rect().position + main.hud._test_rect().size * 0.5
	main.hud._press(trc2, -1)
	main.hud._test_modal_press(Vector2(20, 400))
	_check(not main.hud.test_modal_open, "test modal closes on outside tap")
	# 정리
	if w.boss != null and is_instance_valid(w.boss):
		w.boss.queue_free()
	w.boss = null
	w.boss_alive = false
	_clear_monsters(w)
	_clear_projectiles(w)
	_clear_loots(w)
	w.target_monster = null
	for zi in GameData.SPAWN_ZONES.size():
		w._spawn_timers[zi] = 0.0
	w.boss_cd = 0.0
	print("[T] v0.2.0 quest/target/TEST tests done fails=", fails)

func _test_save_compat_and_growth(main) -> void:
	print("[T] --- save compatibility tests")
	# (1) v0.1.1 이전 세이브(퀘스트 키 없음, ver 1)와 호환
	var legacy := {
		"ver": 1, "class": "musa", "level": 4, "exp": 12, "gold": 345,
		"hp_pot": 7, "mp_pot": 2,
		"equipped": {"weapon": null, "armor": null, "ring": null},
		"inventory": [GameData.make_item("weapon", 0, 3)],
		"kills": 21, "boss_kills": 0, "playtime": 123.0, "hp": -1.0, "mp": -1.0,
		"pos": [960.0, 840.0], "auto": false,
	}
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	var sv_old: Dictionary = World.read_save()
	_check(not sv_old.is_empty() and not sv_old.has("quest_idx"), "legacy v0.1.1 save loads without quest keys")
	main.continue_game()
	await get_tree().process_frame
	var wl: World = main.world
	_check(wl.player.level == 4 and wl.player.gold == 345, "legacy save keeps level/gold (lv=%d gold=%d)" % [wl.player.level, wl.player.gold])
	_check(wl.quest_idx == 0 and wl.quest_prog == 0, "legacy save starts quest at 0/0 (idx=%d prog=%d)" % [wl.quest_idx, wl.quest_prog])
	_check(str(wl.quest_def()["title"]) == "초입 수련", "legacy save quest title = 초입 수련")

	# (2) 현재 세이브: quest_idx/quest_prog 저장 및 이어하기 복원
	wl.quest_idx = 3
	wl.quest_prog = 5
	wl.auto_hunt = false
	wl.player.hp = wl.player.max_hp
	wl.save_game()
	var sv_new: Dictionary = World.read_save()
	_check(int(sv_new.get("quest_idx", -1)) == 3 and int(sv_new.get("quest_prog", -1)) == 5, "save.json stores quest_idx/quest_prog")
	main.continue_game()
	await get_tree().process_frame
	_check(main.world.quest_idx == 3 and main.world.quest_prog == 5, "continue restores quest progress (idx=%d prog=%d)" % [main.world.quest_idx, main.world.quest_prog])

	# (3) 장비를 이미 장착한 세이브가 장비 퀘스트에서 이어지면 즉시 완료
	var wr: World = main.world
	wr.quest_idx = 1
	wr.quest_prog = 0
	wr.player.equipped["weapon"] = GameData.make_item("weapon", 0, 3)
	wr.player.recalc()
	wr.save_game()
	main.continue_game()
	await get_tree().process_frame
	_check(main.world.quest_is_done() and main.world.quest_idx == 1, "save at equip quest with gear equipped auto-completes on load")

	# (4) 성장 곡선 시뮬레이션 — 퀘스트를 순서대로 따라갈 때 Lv.10 도달 시간
	print("[T] --- quest growth curve simulation (fresh musa)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main.start_new("musa")
	await get_tree().process_frame
	var w: World = main.world
	var p: Player = w.player
	var t_sim := 0.0
	var level10_t := -1.0
	var claimed := 0
	var quest_log: Array = []
	var guard := 0
	# 메인 퀘스트 5개를 모두 완료하고 Lv.10 에 도달할 때까지, 또는 10분(600초)까지 시뮬레이션
	while t_sim < 600.0 and guard < 13000 and not (claimed >= 5 and p.level >= 10):
		guard += 1
		var q: Dictionary = w.quest_def()
		if w.quest_prog >= int(q["need"]):
			var title_before: String = str(q["title"])
			if w.claim_quest_reward():
				claimed += 1
				quest_log.append("%s @%.0fs Lv.%d" % [title_before, t_sim, p.level])
				if p.level >= 10 and level10_t < 0.0:
					level10_t = t_sim
			continue
		if q["type"] == "equip":
			w.optimize_equip()
			_step(w, 1, 0.05)
			t_sim += 0.05
			continue
		if not w.auto_hunt or w.quest_guide_kind == "":
			w.quest_panel_tapped()
		_step(w, 1, 0.05)
		t_sim += 0.05
		if p.level >= 10 and level10_t < 0.0:
			level10_t = t_sim
	print("[T]   growth sim: t=%.1fs level=%d claimed=%d level10_t=%.1fs" % [t_sim, p.level, claimed, level10_t])
	for line in quest_log:
		print("[T]     quest ", line)
	_check(claimed >= 5, "following quests completes 5 main quests (claimed=%d, t=%.0fs)" % [claimed, t_sim])
	_check(level10_t >= 0.0 and level10_t <= 600.0, "quest-following reaches Lv.10+ within 10 min (level10_t=%.0fs, t=%.0fs, Lv.%d)" % [level10_t, t_sim, p.level])
	main.hud.queue_redraw()
	await get_tree().process_frame
	print("[T] save compatibility & growth tests done fails=", fails)

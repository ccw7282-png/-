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
	w2.auto_hunt = false
	w2.player.take_damage(999999.0)
	for i in 3:
		main.hud.queue_redraw()
		await get_tree().process_frame
	print("[T] dead overlay drawn, dead=", w2.player.dead)
	_step(w2, 70, 0.05)
	print("[T] after death/revive: dead=", w2.player.dead, " hp=", int(w2.player.hp), "/", int(w2.player.max_hp))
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

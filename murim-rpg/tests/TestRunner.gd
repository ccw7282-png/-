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
	main.close_inventory()
	await get_tree().process_frame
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

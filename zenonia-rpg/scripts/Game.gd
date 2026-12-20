extends Node
## 《크로노 블레이드: 시공의 각성》 v0.1.0 — 메인 컨트롤러 (상태: title / class_select / game)

var state := "title"
var title = null
var class_select = null
var world: World = null
var hud = null
var menu = null
var ui_layer: CanvasLayer = null
var paused := false
var locked_input := false
var socket_stone := {}
var socket_from_idx := -1
var tower_best_floor := 1
var selected_class := "red"
var last_test_msg := ""
var menu_closed_at := -10000

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	show_title()

func show_title() -> void:
	state = "title"
	paused = false
	_clear_game_nodes()
	if ui_layer != null: ui_layer.queue_free(); ui_layer = null
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	title = load("res://scripts/TitleScreen.gd").new()
	ui_layer.add_child(title)
	title.setup(self)
	Sfx.play_bgm("bgm_title")

func _clear_game_nodes() -> void:
	if world != null: world.queue_free(); world = null
	if hud != null: hud.queue_free(); hud = null
	if menu != null: menu.queue_free(); menu = null
	if title != null: title.queue_free(); title = null
	if class_select != null: class_select.queue_free(); class_select = null
	title = null; class_select = null

func start_class_select() -> void:
	Sfx.play("click")
	if title != null: title.visible = false
	if class_select == null:
		class_select = load("res://scripts/ClassSelect.gd").new()
		ui_layer.add_child(class_select)
		class_select.setup(self)
	class_select.visible = true

func back_to_title() -> void:
	if class_select != null: class_select.visible = false
	if title != null: title.visible = true

func start_new(class_id: String) -> void:
	Sfx.play("click")
	selected_class = class_id
	_clear_game_nodes()
	_build_game({"cls": class_id})

func continue_game() -> void:
	var sv: Dictionary = World.read_save()
	if sv.is_empty(): return
	Sfx.play("click")
	_clear_game_nodes()
	_build_game(sv)

func has_save() -> bool:
	return not World.read_save().is_empty()

func save_summary() -> Dictionary:
	var sv: Dictionary = World.read_save()
	if sv.is_empty(): return {}
	var cls: String = str(sv.get("cls", "red"))
	return {"cls": cls, "level": int(sv.get("level", 1)), "name": GameData.CLASSES[cls]["name"], "hero": GameData.CLASSES[cls]["hero"], "map": str(GameData.MAPS.get(str(sv.get("map_id", "village")), {}).get("name", "아르카 마을"))}

func _build_game(save: Dictionary) -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	world = World.new()
	add_child(world)
	world.setup(self, save)
	hud = load("res://scripts/HUD.gd").new()
	ui_layer.add_child(hud)
	hud.setup(world, self)
	world.hud = hud
	hud.on_map_changed()
	menu = load("res://scripts/Menu.gd").new()
	ui_layer.add_child(menu)
	menu.setup(self)
	state = "game"
	paused = false
	world.paused_sim = false
	world.player.set_process(true)
	tower_best_floor = world.player.tower_floor
	if not save.has("level"):
		world.toast("%s — %s 모험 시작! 좌하단 패드로 이동, 우하단 평타/스킬" % [world.player.data["hero"], world.player.data["name"]])
	else:
		world.toast("%s 이어하기 — Lv.%d %s" % [world.player.data["hero"], world.player.level, str(GameData.MAPS.get(world.map_id, {}).get("name", ""))])

func is_ui_blocked() -> bool:
	return state != "game" or paused or (menu != null and menu.visible) or (title != null and title.visible) or (class_select != null and class_select.visible)

func open_menu(tab: String = "equip") -> void:
	if state != "game" or world == null or world.player == null or world.player.dead: return
	if menu == null or menu.visible: return
	menu.open(tab)
	paused = true
	world.paused_sim = true
	world.player.set_process(false)
	for m in world.monsters:
		if is_instance_valid(m): m.set_process(false)
	if world.boss != null and is_instance_valid(world.boss): world.boss.set_process(false)

func open_blackmarket() -> void:
	if state != "game" or world == null or world.player == null or world.player.dead: return
	open_menu("shop")
	if menu != null: menu.shop_mode = "black"

func close_menu() -> void:
	if menu != null: menu.close()
	menu_closed_at = Time.get_ticks_msec()
	paused = false
	if world != null:
		world.paused_sim = false
		if world.player != null: world.player.set_process(true)
		for m in world.monsters:
			if is_instance_valid(m): m.set_process(true)
		if world.boss != null and is_instance_valid(world.boss): world.boss.set_process(true)

func open_tower_dialog() -> void:
	if world == null: return
	var f: int = maxi(1, world.player.tower_floor)
	world.enter_tower(f)
	world.toast("시공의 틈 %d층 입장 — 웨이브를 클리어하고 북쪽 포탈로 올라가세요" % f)

func open_hell_dialog() -> void:
	if world == null: return
	var p: Player = world.player
	if not p.hell_unlocked:
		world.toast("헬 모드는 최종보스 제르바토스 격파 후 개방됩니다")
		return
	p.hell = not p.hell
	world.save_game()
	world.travel_to_map("village")
	world.toast("헬 모드 %s — 모든 지역 몬스터 Lv.+%d" % ["ON" if p.hell else "OFF", GameData.HELL_LEVEL_OFFSET])

func warp_to_map(id: String) -> void:
	if world == null: return
	close_menu()
	if id == "tower":
		world.enter_tower(maxi(1, world.player.tower_floor if world.player.tower_floor > 1 else 1))
	else:
		world.travel_to_map(id)

func record_tower_floor(f: int) -> void:
	tower_best_floor = maxi(tower_best_floor, f)

# ============================================================ TEST 패널 액션
func test_action(act: String, arg: String = "") -> void:
	if world == null or world.player == null: return
	var p: Player = world.player
	match act:
		"lv1": p.gain_exp(float(GameData.exp_to_next(p.level)))
		"lv10":
			for i in 10: p.gain_exp(float(GameData.exp_to_next(p.level)))
		"lv70":
			while p.level < 70: p.gain_exp(float(GameData.exp_to_next(p.level)))
		"lv99":
			while p.level < 99: p.gain_exp(float(GameData.exp_to_next(p.level)))
		"lv120":
			while p.level < 120: p.gain_exp(float(GameData.exp_to_next(p.level)))
		"materials20":
			for mk in GameData.MATERIALS.keys(): p.materials[mk] = int(p.materials.get(mk, 0)) + 20
		"books_all":
			for r in GameData.RECIPES: p.books[r["book"]] = int(p.books.get(r["book"], 0)) + 3
		"black_refresh": p.refresh_black_stock(true)
		"arena_up": p.arena_rating += 100
		"alloc_all":
			var ak: String = str({"red": "str", "luka": "dex", "arin": "int", "teo": "dex"}.get(p.cls, "str"))
			if p.stat_points > 0:
				p.alloc[ak] = int(p.alloc.get(ak, 0)) + p.stat_points
				p.stat_points = 0
				p.recalc(); p.heal_all()
		"gold_big": p.gold += 1000000; p.check_titles(); world.stats_changed_emit()
		"zen10000": p.zen += 10000
		"zen1000": p.zen += 1000
		"statp": p.stat_points += 50
		"skillp": p.skill_points += 50
		"stat_reset": p.reset_stats()
		"skill_reset": p.reset_skills()
		"ident20": p.consumables["scroll_identify"] = int(p.consumables.get("scroll_identify", 0)) + 20
		"recovery10": p.consumables["scroll_recovery"] = int(p.consumables.get("scroll_recovery", 0)) + 10
		"protect10": p.consumables["protect_ore"] = int(p.consumables.get("protect_ore", 0)) + 10
		"potions": p.consumables["potion_hp_s"] = int(p.consumables.get("potion_hp_s", 0)) + 50; p.consumables["potion_sp_s"] = int(p.consumables.get("potion_sp_s", 0)) + 50
		"revive5": p.consumables["revive_scroll"] = int(p.consumables.get("revive_scroll", 0)) + 5
		"give_rare": _give_gear("rare", p.level)
		"give_unique": _give_gear("unique", p.level)
		"give_legend": _give_gear("legend", p.level)
		"give_legend_weapon": _equip_new(p.make_item(mini(99, maxi(p.level, 20)), "legend", "weapon", "", p.cls, false))
		"set_bravery", "set_blessing", "set_master", "set_fighter", "set_glory", "set_radiance", "set_dawn", "set_despair", "set_hope", "set_reaper":
			var sid: String = act.substr(4)
			_give_set(sid)
		"stone_absorb":
			_give_stone({"type": "hp_absorb", "name": "강화석 · 피흡의 강화석", "rarity": "unique", "level": maxi(1, p.level), "value": 12.5, "slot": "stone", "stat": "hp_absorb", "unit": "%", "desc": "HP 흡수 +12.5%"})
			_give_stone({"type": "sp_absorb", "name": "강화석 · 엠흡의 강화석", "rarity": "unique", "level": maxi(1, p.level), "value": 12.5, "slot": "stone", "stat": "sp_absorb", "unit": "%", "desc": "SP 흡수 +12.5%"})
		"stone_speed":
			_give_stone({"type": "speed", "name": "강화석 · 가속의 강화석", "rarity": "unique", "level": maxi(1, p.level), "value": 12.0, "slot": "stone", "stat": "speed", "unit": "%", "desc": "이동속도 +12%"})
			_give_stone({"type": "all_stat", "name": "강화석 · 올스탯의 강화석", "rarity": "legend", "level": maxi(1, p.level), "value": 25.0, "slot": "stone", "stat": "all_stat", "unit": "", "desc": "올스탯 +25"})
		"skill_stones":
			for k in ["stone_int", "stone_all", "stone_crit", "stone_cdr"]:
				if not p.fairy.has("stones_owned"): p.fairy["stones_owned"] = []
				if not (k in p.fairy["stones_owned"]): p.fairy["stones_owned"].append(k)
			p.recalc()
		"fairy50": p.fairy["lv"] = 50; p.check_titles(); p.recalc()
		"fairy_elem_cycle":
			var order := ["fire", "water", "thunder", "holy"]
			var i: int = (order.find(str(p.fairy["elem"])) + 1) % 4
			p.fairy["elem"] = order[i]; p.fairy["rune"] = "rune_" + order[i]
			if not ("rune_" + order[i] in p.fairy.get("runes_owned", [])): p.fairy["runes_owned"].append("rune_" + order[i])
			p.recalc()
		"titles_all":
			for id in GameData.TITLES.keys():
				if not (id in p.titles_unlocked): p.titles_unlocked.append(id)
		"heal_all": p.dead = false; p.heal_all()
		"skills_max":
			for s in GameData.skill_list(p.cls):
				p.skill_lv[s["id"]] = 10
			for s in GameData.SKILLS["passive"]:
				p.passive_lv[s["id"]] = 10
			var ids: Array = []
			for s in GameData.skill_list(p.cls): ids.append(s["id"])
			for k in 4:
				p.skill_slots[k] = ids[k] if k < ids.size() else ""
			p.recalc()
		"unlock_maps":
			for mid in GameData.MAPS.keys():
				if not (mid in p.unlocked_maps): p.unlocked_maps.append(mid)
			p.hell_unlocked = true
		"hell_unlock": p.hell_unlocked = true
		"hell_toggle":
			if p.hell_unlocked:
				p.hell = not p.hell
				close_menu()
				world.travel_to_map("village")
				world.toast("헬 모드 %s" % ("ON" if p.hell else "OFF"))
			else:
				world.toast("먼저 헬 모드 해금이 필요합니다")
		"boss_megaroks", "boss_lampire", "boss_roadagon", "boss_radgal", "boss_kenkai", "boss_bardan", "boss_tartalos", "boss_basmoth", "boss_bahager", "boss_kumgar", "boss_jerbatos", "boss_morge":
			var bid: String = act.substr(5)
			var target_map := ""
			for mid in GameData.MAPS.keys():
				if str(GameData.MAPS[mid].get("boss", "")) == bid: target_map = mid; break
			if target_map != "":
				close_menu()
				world.travel_to_map(target_map)
				world.toast("보스 직행: %s" % GameData.BOSSES[bid]["name"])
		"tower1": close_menu(); world.enter_tower(1)
		"tower25": close_menu(); world.enter_tower(25)
		"tower31": close_menu(); world.enter_tower(31)
		"cls_red", "cls_luka", "cls_arin", "cls_teo":
			close_menu()
			_change_class(act.substr(4))
		"auto_toggle": world.toggle_auto()
		"save": world.save_game(); last_test_msg = "세이브 완료"
		"wipe":
			close_menu()
			var abs_path: String = ProjectSettings.globalize_path(GameData.SAVE_PATH)
			if FileAccess.file_exists(GameData.SAVE_PATH): DirAccess.remove_absolute(abs_path)
			show_title()
			return
	p.check_titles()
	world.stats_changed_emit()
	if hud != null: hud.refresh_quest_hint()

func _give_gear(rarity: String, item_lv: int) -> void:
	var p: Player = world.player
	for slot in GameData.SLOTS:
		var it: Dictionary = p.make_item(item_lv, rarity, slot, "", p.cls, false)
		_equip_new(it)

func _give_set(sid: String) -> void:
	var p: Player = world.player
	var lv: int = int(GameData.SETS[sid]["lv"])
	for slot in GameData.SLOTS:
		var it: Dictionary = p.make_item(lv, "unique", slot, sid, p.cls, false)
		_equip_new(it)

func _give_stone(st: Dictionary) -> void:
	var p: Player = world.player
	if not p.add_item(st): world.toast("가방이 가득 찼습니다")

func _equip_new(it: Dictionary) -> void:
	var p: Player = world.player
	# 기존 장착품은 가방으로
	var old = p.equipment[it["slot"]]
	if old != null:
		if p.inventory.size() >= p.inv_size: p.inventory.append(old)
		else: p.inventory.append(old)
	p.equipment[it["slot"]] = it
	p.recalc()

func _change_class(new_cls: String) -> void:
	var p: Player = world.player
	if p.cls == new_cls:
		world.toast("이미 %s 직업입니다" % GameData.CLASSES[new_cls]["name"])
		return
	var sv: Dictionary = p.to_save()
	# 무기는 다른 직업 장비가 되므로 가방으로 돌려놓는다
	if p.equipment["weapon"] != null:
		p.inventory.append(p.equipment["weapon"])
		sv["equipment"]["weapon"] = null
	sv["cls"] = new_cls
	var new_p := Player.new()
	new_p.setup(world, new_cls)
	new_p.from_save(sv)
	world.later_queue.clear()   # 이전 플레이어를 캡처한 예약 람다 정리
	world.remove_child(p); p.queue_free()
	world.add_child(new_p)
	world.player = new_p
	var act: Array = []
	for s in GameData.skill_list(new_cls): act.append(s["id"])
	new_p.skill_slots = [act[0], act[1], act[2] if new_p.level >= 5 else "", act[3] if new_p.level >= 15 else ""]
	for s in GameData.skill_list(new_cls):
		if int(s["unlock"]) <= 1: new_p.skill_lv[s["id"]] = 1
	new_p.recalc()
	world.toast("직업 변경: %s — %s" % [new_p.data["hero"], new_p.data["name"]])
	world.stats_changed_emit()

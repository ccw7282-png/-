class_name World
extends Node2D
## 월드 — 맵 로딩(타일 베이크)/전투/보스 패턴/스킬/드랍/AUTO/세이브

var game = null
var hud = null
var player: Player = null
var fx: Fx
var camera: Camera2D
var bg_sprite: Sprite2D

var map_id := "village"
var map_def: Dictionary = {}
var map_seed := 1
var lv_min := 1
var lv_max := 5

var monsters: Array = []
var boss: Monster = null
var projectiles: Array = []
var loots: Array = []
var hazards: Array = []
var telegraphs: Array = []
var later_queue: Array = []
var npcs: Array = []
var active_portals: Array = []
var portal_cd := 0.0
var npc_cd := 0.0

var spawn_t := 0.0
var dead_t := 0.0
var auto_hunt := false
var auto_skill := true
var auto_think := 0.0
var auto_roam := Vector2.ZERO
var auto_roam_t := 0.0
var auto_stuck_t := 0.0
var auto_last := Vector2.ZERO
var auto_potion_check := 0.0
var target_monster: Monster = null
var target_t := 0.0
var hitstop := 0.0
var shake := 0.0
var save_t := 0.0
var fairy_t := 0.0
var angel_cd := 0.0
var tower_wave := 0
var tower_cleared := false
var tower_wave_delay := 0.0
var paused_sim := false
var projectile_uid := 1
var music_override := ""
var _main_bgm := ""
var props: Array = []

func setup(p_game, save: Dictionary) -> void:
	game = p_game
	bg_sprite = Sprite2D.new()
	bg_sprite.centered = false
	bg_sprite.z_index = -100
	bg_sprite.z_as_relative = false
	add_child(bg_sprite)
	fx = Fx.new()
	add_child(fx)
	fx.setup(self)
	player = Player.new()
	player.setup(self, str(save.get("cls", "red")) if not save.is_empty() else "red")
	add_child(player)
	if save.has("level"):
		player.from_save(save)
	camera = Camera2D.new()
	add_child(camera)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.limit_left = 0; camera.limit_top = 0; camera.limit_right = GameData.WORLD_W; camera.limit_bottom = GameData.WORLD_H
	camera.make_current()
	var start_map := player.map_id
	if not GameData.MAPS.has(start_map): start_map = "village"
	load_map(start_map, "", player.tower_floor if start_map == "tower" else 0, save.has("level"))

# ============================================================ 맵 로드
func clear_entities() -> void:
	for m in monsters:
		if is_instance_valid(m): m.queue_free()
	monsters.clear()
	if boss != null and is_instance_valid(boss): boss.queue_free()
	boss = null
	projectiles.clear(); loots.clear(); hazards.clear(); telegraphs.clear(); later_queue.clear()
	target_monster = null

func load_map(id: String, arrive_dir: String = "", floor_override: int = 0, keep_pos: bool = false) -> void:
	clear_entities()
	map_id = id
	player.map_id = id
	map_def = GameData.map_def(id)
	var mm: Dictionary = GameData.MAPS.get(id, GameData.MAPS["village"])
	map_seed = absi(hash(id + ("_f%d" % floor_override if id == "tower" else ""))) % 9973
	var hell_off: int = GameData.HELL_LEVEL_OFFSET if (player.hell and not id.begins_with("graveyard")) else 0
	if id == "tower":
		player.tower_floor = maxi(1, floor_override if floor_override > 0 else player.tower_floor)
		lv_min = Balance.tower_mob_level(player.tower_floor)
		lv_max = lv_min + (0 if player.tower_floor >= 31 else 2)
	else:
		lv_min = int(mm["lv"][0]) + hell_off
		lv_max = int(mm["lv"][1]) + hell_off
	if not (id in player.unlocked_maps): player.unlocked_maps.append(id)
	tower_wave = 0; tower_cleared = false; tower_wave_delay = 0.6
	_build_portals()
	bake_bg(str(mm.get("theme", "village")))
	_build_npcs()
	_build_props(str(mm.get("theme", "village")))
	# 위치
	if keep_pos:
		pass
	elif arrive_dir != "":
		var opp: String = GameData.OPPOSITE.get(arrive_dir, "S")
		var gp: Vector2 = GameData.GATE_POS[opp]
		var inside := Vector2.ZERO
		match opp:
			"N": inside = Vector2(0, 110)
			"S": inside = Vector2(0, -120)
			"W": inside = Vector2(120, 0)
			"E": inside = Vector2(-130, 0)
		player.position = gp + inside
	else:
		player.position = Vector2(GameData.WORLD_W * 0.5, GameData.WORLD_H * 0.62)
	player.position.x = clampf(player.position.x, 100.0, GameData.WORLD_W - 100.0)
	player.position.y = clampf(player.position.y, 140.0, GameData.WORLD_H - 80.0)
	camera.position = player.position
	camera.reset_smoothing()
	# 스폰
	if id == "tower":
		_spawn_tower_wave()
	else:
		var count := int(mm.get("count", 0))
		for i in count:
			_spawn_random_monster()
		if mm.has("boss"):
			_spawn_boss(str(mm["boss"]))
	# BGM
	var bgm: String = str(mm.get("bgm", "bgm_field"))
	if id == "village": bgm = "bgm_village"
	Sfx.play_bgm(bgm)
	portal_cd = 0.9
	npc_cd = 1.0
	save_game()
	stats_changed_emit()
	quest_event("map", id)
	if hud != null:
		hud.on_map_changed()
	if not keep_pos:
		toast("%s  (Lv.%d ~ %d)" % [str(mm["name"]) + (" %d층" % player.tower_floor if id == "tower" else ""), lv_min, lv_max])

func stats_changed_emit() -> void:
	if player != null:
		player.stats_changed.emit()
		Sfx.set_boss_mode(boss != null and boss.is_alive())

func theme_tex(path: String) -> Texture2D:
	return load(path)

func _h(x: int, y: int, salt: int = 0) -> int:
	var v: int = (x * 73856093) ^ (y * 19349663) ^ (map_seed * 83492791) ^ (salt * 2654435761)
	v = absi(v)
	return (v ^ (v >> 13)) % 1000

func bake_bg(theme: String) -> void:
	## v0.2.0: AI 생성 seamless 타일텍스처로 사전 베이크된 월드 배경(1664x960) 사용
	var path := "res://assets/img/bg_%s.jpg" % theme
	if ResourceLoader.exists(path):
		bg_sprite.texture = load(path)
		bg_sprite.position = Vector2.ZERO
	elif ResourceLoader.exists("res://assets/img/tiles_%s.png" % theme):
		bg_sprite.texture = load("res://assets/img/tiles_%s.png" % theme)

func _clear_props() -> void:
	for s in props:
		if is_instance_valid(s): s.queue_free()
	props.clear()

func _add_prop(_theme: String, nm: String, x: float, y: float, sc: float = 0.62) -> void:
	var path := "res://assets/img/obj_%s.png" % nm
	if not ResourceLoader.exists(path): return
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = true
	var th: float = float(s.texture.get_height())
	s.scale = Vector2(sc, sc)
	s.position = Vector2(x, y)
	s.offset = Vector2(0, -th * 0.5 + 5.0 / sc)
	s.z_index = int(y)
	add_child(s)
	props.append(s)

func _build_props(theme: String) -> void:
	_clear_props()
	var fixed: Array = []
	match theme:
		"village":
			fixed = [["house_smith", 340, 500, 0.86], ["house_shop", 1330, 520, 0.86], ["house_small", 610, 355, 0.68], ["house_small", 1080, 790, 0.7],
				["crate", 520, 520, 0.58], ["crate", 1210, 545, 0.58], ["lantern", 695, 350, 0.58], ["lantern", 705, 612, 0.58], ["lantern", 985, 350, 0.58], ["lantern", 975, 612, 0.58]]
		"mine": fixed = [["crate", 1090, 520, 0.58], ["crystal", 620, 330, 0.62], ["rock_a", 1050, 330, 0.66]]
		"castle": fixed = [["crate", 1100, 520, 0.58], ["lantern", 695, 350, 0.58], ["lantern", 975, 612, 0.58], ["ruin_pillar", 610, 300, 0.7], ["ruin_pillar", 1060, 320, 0.7]]
		"tower": fixed = [["tower_obelisk", 600, 330, 0.66], ["tower_obelisk", 1070, 330, 0.66], ["tower_obelisk", 600, 700, 0.66], ["tower_obelisk", 1070, 700, 0.66]]
		"sealed": fixed = [["crystal", 610, 320, 0.66], ["crystal", 1060, 330, 0.66], ["ruin_pillar", 620, 690, 0.7], ["ruin_pillar", 1050, 690, 0.7]]
		"graveyard": fixed = [["gravestone", 600, 340, 0.6], ["gravestone", 1060, 340, 0.6], ["gravestone", 660, 680, 0.6], ["gravestone", 1020, 680, 0.6], ["tree_dead", 570, 520, 0.72], ["tree_dead", 1100, 520, 0.72]]
		"volcano": fixed = [["lava_vent", 620, 330, 0.62], ["lava_vent", 1060, 660, 0.62], ["rock_a", 1080, 330, 0.66]]
		"airship": fixed = [["crate", 630, 360, 0.58], ["crate", 1040, 360, 0.58], ["crate", 630, 630, 0.58], ["crate", 1040, 630, 0.58], ["lantern", 700, 300, 0.55], ["lantern", 970, 660, 0.55]]
		"outland": fixed = [["tree_dead", 600, 330, 0.74], ["tree_dead", 1070, 670, 0.74], ["rock_a", 1060, 330, 0.68], ["ruin_pillar", 630, 670, 0.68]]
		"canyon": fixed = [["rock_a", 620, 330, 0.7], ["rock_a", 1060, 670, 0.7], ["ruin_pillar", 1080, 330, 0.68], ["tree_dead", 600, 690, 0.66]]
		"forest": fixed = [["tree_a", 600, 340, 0.8], ["tree_b", 1060, 340, 0.74], ["bush", 660, 680, 0.62], ["tree_a", 1040, 690, 0.74]]
	for f in fixed:
		_add_prop(theme, str(f[0]), float(f[1]), float(f[2]), float(f[3]))
	var layout := {
		"village": ["tree_a", "tree_b", "bush", "bush"],
		"mine": ["rock_a", "rock_a", "crystal", "crate"],
		"forest": ["tree_a", "tree_b", "tree_b", "bush", "bush", "rock_a"],
		"canyon": ["rock_a", "rock_a", "tree_dead"],
		"castle": ["ruin_pillar", "lantern", "crate"],
		"volcano": ["rock_a", "lava_vent", "rock_a"],
		"airship": ["crate", "lantern"],
		"outland": ["tree_dead", "rock_a", "rock_a"],
		"sealed": ["crystal", "ruin_pillar", "rock_a"],
		"graveyard": ["gravestone", "tree_dead", "gravestone"],
		"tower": ["tower_obelisk", "crystal"],
	}
	var pool: Array = layout.get(theme, ["rock_a", "bush"])
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(map_id + "_" + theme)) % 2147483647
	var want: int = 20
	var tries := 0
	while want > 0 and tries < 300:
		tries += 1
		var x: float = rng.randf_range(150.0, GameData.WORLD_W - 150.0)
		var y: float = rng.randf_range(190.0, GameData.WORLD_H - 90.0)
		if absf(x - GameData.WORLD_W * 0.5) < 168.0: continue
		if absf(y - GameData.WORLD_H * 0.5) < 148.0: continue
		var bad := false
		for f2 in fixed:
			if Vector2(x, y).distance_to(Vector2(float(f2[1]), float(f2[2]))) < 150.0: bad = true; break
		if not bad:
			for n in npcs:
				if n["pos"].distance_to(Vector2(x, y)) < 120.0: bad = true; break
		if not bad:
			for g in active_portals:
				if g["pos"].distance_to(Vector2(x, y)) < 150.0: bad = true; break
		if bad: continue
		var nm: String = str(pool[rng.randi() % pool.size()])
		var sc: float = 0.78 if nm.begins_with("tree") else (0.66 if nm in ["ruin_pillar", "crystal", "lava_vent", "gravestone", "tower_obelisk"] else 0.6)
		_add_prop(theme, nm, x, y, sc)
		want -= 1

func _tile_coords(idx: int) -> Vector2i:
	match idx:
		0, 1, 2, 3: return Vector2i(idx, 0)
		4, 5: return Vector2i(idx, 0)
		6, 7: return Vector2i(idx, 0)
		8, 9, 10, 11: return Vector2i(idx - 8, 1)
		12, 13, 14, 15: return Vector2i(idx - 8, 1)
		_: return Vector2i(0, 0)

func _blend(dst: Image, src: Image, src_rect: Rect2i, dst_pos: Vector2i) -> void:
	dst.blend_rect(src, src_rect, dst_pos)

func _build_npcs() -> void:
	npcs.clear()
	if map_id == "village":
		# v0.3.0: 시작 카메라(플레이어 832,595) 기준 HUD 패널·토스트·건물과 겹치지 않는 라벨 배치
		npcs = [
			{"id": "smith", "kind": "smith", "name": "대장장이 그렌", "pos": Vector2(455, 680), "color": Color(0.95, 0.55, 0.3), "mark": "제련·진화·조합"},
			{"id": "shop", "kind": "shop", "name": "잡화상 리아", "pos": Vector2(1132, 585), "color": Color(0.4, 0.85, 0.55), "mark": "물약·식별주문서", "label_below": true},
			{"id": "elder", "kind": "elder", "name": "촌장 로웬", "pos": Vector2(600, 700), "color": Color(0.85, 0.75, 1.0), "mark": "여행 안내"},
			{"id": "tower", "kind": "tower", "name": "시공의 틈 수호자", "pos": Vector2(657, 545), "color": Color(0.45, 0.8, 1.0), "mark": "무한층 도전"},
			{"id": "save", "kind": "save", "name": "기억의 수정", "pos": Vector2(1032, 545), "color": Color(0.55, 0.95, 1.0), "mark": "세이브"},
			{"id": "hellguide", "kind": "hellguide", "name": "차원 안내인", "pos": Vector2(297, 595), "color": Color(0.9, 0.4, 0.6), "mark": "헬 모드", "label_below": true},
			{"id": "black", "kind": "black", "name": "암상인 그림", "pos": Vector2(647, 840), "color": Color(0.65, 0.35, 0.75), "mark": "Lv.90+ 장비·세트", "label_below": true},
		]
	elif map_id == "deva_square" or map_id == "deva_b":
		npcs = [{"id": "smith2", "kind": "smith", "name": "대장장이 발트", "pos": Vector2(520, 420), "color": Color(0.95, 0.55, 0.3), "mark": "제련·진화·강화석"},
			{"id": "shop2", "kind": "shop", "name": "상인 미라", "pos": Vector2(1150, 520), "color": Color(0.4, 0.85, 0.55), "mark": "물약·식별주문서"}]
	elif map_id == "carmen_square":
		npcs = [{"id": "smith3", "kind": "smith", "name": "대장장이 카엘", "pos": Vector2(520, 430), "color": Color(0.95, 0.55, 0.3), "mark": "제련·진화·강화석"},
			{"id": "shop3", "kind": "shop", "name": "상인 세라", "pos": Vector2(1150, 520), "color": Color(0.4, 0.85, 0.55), "mark": "물약·식별주문서"}]

func _build_portals() -> void:
	active_portals.clear()
	var mm: Dictionary = GameData.MAPS.get(map_id, {})
	var exits: Dictionary = mm.get("exits", {})
	for d in exits.keys():
		if map_id == "tower" and d == "S": continue
		var e = exits[d]
		var to := ""; var req := ""
		if typeof(e) == TYPE_DICTIONARY:
			to = str(e.get("to", "")); req = str(e.get("req", ""))
		else:
			to = str(e)
		var open := _req_met(req)
		var label := ""
		var tmm: Dictionary = GameData.MAPS.get(to, {})
		if to != "":
			label = str(tmm.get("name", to))
		if not open:
			label += " (잠김)"
		active_portals.append({"dir": d, "to": to, "req": req, "open": open, "pos": _gate_center(d), "label": label, "color": Color(0.45, 0.8, 1.0) if open else Color(0.7, 0.35, 0.35)})
	if map_id == "tower":
		var f: int = player.tower_floor
		active_portals.append({"dir": "N", "to": "__tower_next__", "req": "", "open": tower_cleared, "pos": _gate_center("N"), "label": ("다음 층 (%d층)" % (f + 1)) if tower_cleared else "층 클리어 필요", "color": Color(1.0, 0.85, 0.4) if tower_cleared else Color(0.7, 0.35, 0.35)})
		active_portals.append({"dir": "S", "to": "__tower_prev__" if f > 1 else "village", "req": "", "open": true, "pos": _gate_center("S"), "label": ("아래 층 (%d층)" % (f - 1)) if f > 1 else "마을 귀환", "color": Color(0.45, 0.8, 1.0)})

func _gate_center(d: String) -> Vector2:
	var gp: Vector2 = GameData.GATE_POS[d]
	match d:
		"N": return Vector2(GameData.WORLD_W * 0.5, 64)
		"S": return Vector2(GameData.WORLD_W * 0.5, GameData.WORLD_H - 56)
		"W": return Vector2(58, GameData.WORLD_H * 0.5)
		"E": return Vector2(GameData.WORLD_W - 56, GameData.WORLD_H * 0.5)
	return gp

func _req_met(req: String) -> bool:
	if req == "": return true
	if req == "hell": return player.hell_unlocked or player.hell
	if req.begins_with("boss:"):
		var bid: String = req.substr(5)
		return int(player.boss_kills.get(bid, 0)) > 0
	if req.begins_with("lv:"):
		return player.level >= int(req.substr(3))
	return true

func active_gates() -> Array:
	var out: Array = []
	for e in active_portals:
		out.append({"pos": e["pos"], "label": e["label"], "open": e["open"], "color": e["color"]})
	return out

# ============================================================ 스폰
func _random_interior(min_dist_player: float = 280.0) -> Vector2:
	for _i in 30:
		var pos := Vector2(randf_range(200, GameData.WORLD_W - 200), randf_range(220, GameData.WORLD_H - 140))
		if player != null and pos.distance_to(player.position) < min_dist_player: continue
		return pos
	return Vector2(GameData.WORLD_W * 0.5, 300)

func _spawn_random_monster() -> Monster:
	var ids: Array = map_def.get("monsters", [])
	if ids.is_empty(): return null
	var mid: String = str(ids[randi() % ids.size()])
	var lv: int = randi_range(lv_min, lv_max)
	var m := Monster.new()
	m.setup(self, mid, lv, _random_interior())
	add_child(m)
	monsters.append(m)
	return m

func on_boss_pattern(_b, _pat: String) -> void:
	pass

func quest_event(event: String, value: String = "", amount: int = 1) -> void:
	if player == null: return
	var done: Array = player.quest_event(event, value, amount)
	for entry in done:
		var q: Dictionary = entry["q"]
		var rw: Dictionary = q.get("rw", {})
		toast("퀘스트 완료 [%s] %s — %dG · EXP %d · 식별주문서 %d" % [str(q["ch"]), str(q["title"]), int(rw.get("gold", 0)), int(rw.get("exp", 0)), int(rw.get("ident", 0))])
		spawn_float_text(player.position + Vector2(0, -112), "QUEST CLEAR!", Color(1.0, 0.9, 0.4), 1.2)
		Sfx.play("clear")
	if done.size() > 0 and hud != null: hud.refresh_quest_hint()

func _spawn_boss(id: String, lv_override: int = 0) -> Monster:
	var def: Dictionary = GameData.BOSSES[id]
	var lv: int = lv_override if lv_override > 0 else int(def["lv"])
	if lv_override <= 0 and player.hell and not map_id.begins_with("graveyard") and id != "tower_guardian":
		lv += GameData.HELL_LEVEL_OFFSET
	var pos := Vector2(GameData.WORLD_W * 0.5, 250.0)
	boss = Monster.new()
	boss.setup(self, id, lv, pos)
	add_child(boss)
	boss.denied_t = 1.2
	music_override = "bgm_boss"
	Sfx.play_bgm("bgm_boss")
	Sfx.play("boss_roar")
	add_shake(14.0)
	if hud != null:
		hud.show_boss_banner(str(def["name"]), str(def["epithet"]))
	toast("BOSS: %s — %s" % [def["name"], def["epithet"]])
	return boss

func _spawn_tower_wave() -> void:
	var f: int = player.tower_floor
	var boss_floor: bool = Balance.tower_is_boss_floor(f)
	tower_wave += 1
	if tower_wave == 1:
		var n: int = clampi(5 + int(f / 3.0), 5, 11)
		var ids: Array = map_def.get("monsters", ["imp"])
		for i in n:
			var m := Monster.new()
			m.setup(self, str(ids[randi() % ids.size()]), lv_min + (0 if f >= 31 else randi() % 2), _random_interior(220.0))
			# v0.3.0: 31층+ Lv.120 상한 이후에는 층별 HP/공격 배율로 완만하게 강화
			if f >= 31:
				m.max_hp = round(m.max_hp * Balance.tower_mob_hp_scale(f)); m.hp = m.max_hp
				m.att = round(m.att * Balance.tower_mob_att_scale(f))
			add_child(m); monsters.append(m)
		toast("시공의 틈 %d층 — 1웨이브" % f)
	elif tower_wave == 2 and boss_floor:
		var lv: int = Balance.tower_boss_level(f)
		var b := _spawn_boss("tower_guardian", lv)
		if f >= 31:
			b.display_name = "심연의 수호자"
		b.max_hp = round(Balance.tower_boss_hp(f))
		b.att = round(Balance.tower_boss_att(f))
		b.hp = b.max_hp
	else:
		# 클리어
		tower_cleared = true
		_build_portals()
		Sfx.play("clear")
		toast("층 클리어! 북쪽 포탈로 다음 층으로")
		# 첫 클리어 보상
		quest_event("tower", str(f))
		if f in GameData.TOWER_SETS:
			var sid: String = GameData.TOWER_SETS[f]
			_drop_item(player.position + Vector2(randf_range(-40, 40), 50), player.make_item(int(GameData.SETS[sid]["lv"]), "unique", GameData.SLOTS[randi() % GameData.SLOTS.size()], sid, player.cls, true))
		if f >= 31:
			_drop_item(player.position + Vector2(randf_range(-50, 50), 60), player.make_item(90, "legend", GameData.SLOTS[randi() % GameData.SLOTS.size()], GameData.TOWER_TOP_SET, player.cls, true))
		if game != null: game.record_tower_floor(f)
	if hud != null: hud.refresh_quest_hint()

# ============================================================ 메인 루프
func _process(delta: float) -> void:
	if paused_sim or game == null or game.state != "game": return
	var dt := delta
	if hitstop > 0.0:
		hitstop -= delta
		dt *= 0.06
	# later queue
	for it in later_queue: it["t"] -= dt
	var ready: Array = []
	for it in later_queue:
		if it["t"] <= 0.0: ready.append(it)
	for it in ready:
		later_queue.erase(it)
		if it.has("fn"): it["fn"].call()
	# timers
	if portal_cd > 0.0: portal_cd -= delta
	if npc_cd > 0.0: npc_cd -= delta
	if shake > 0.0: shake = maxf(0.0, shake - delta * 42.0)
	_tick_telegraphs(dt)
	_tick_hazards(dt)
	_tick_projectiles(dt)
	_tick_loots(dt)
	_tick_player_control(delta)
	_tick_monsters(dt)
	_tick_spawning(delta)
	_tick_portals()
	_tick_npcs()
	_tick_angel(dt)
	_tick_fairy(dt)
	_tick_auto(dt)
	_tick_dead(delta)
	# camera
	if player != null:
		var target_pos: Vector2 = player.position + Vector2(0, -26)
		camera.position = camera.position.lerp(target_pos, minf(1.0, delta * 8.0))
		if shake > 0.0:
			camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
		else:
			camera.offset = Vector2.ZERO
	save_t += delta
	if save_t > 25.0:
		save_t = 0.0
		save_game()

func later(t: float, fn) -> void:
	later_queue.append({"t": t, "fn": fn})

func add_shake(v: float) -> void:
	shake = maxf(shake, v)

func toast(text: String) -> void:
	if hud != null: hud.toast(text)

func spawn_float_text(pos: Vector2, text: String, color: Color = Color(1, 1, 1), scale: float = 1.0) -> void:
	fx.spawn_text(pos, text, color, scale)

func spawn_slash_fx(pos: Vector2, dir: Vector2, color: Color, radius: float, arc_deg: float = 130.0) -> void:
	fx.spawn_slash(pos, dir, color, radius, arc_deg)

# ============================================================ 플레이어 조작
func _move_input() -> Vector2:
	var v := Vector2.ZERO
	if hud != null:
		v = hud.joy_vec
	if v.length() < 0.15:
		v = Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1.0
	if v.length() > 1.0: v = v.normalized()
	return v

func _tick_player_control(delta: float) -> void:
	if player.dead: return
	var v := _move_input()
	if auto_hunt and auto_roam_t > -900.0:
		# AUTO 중에는 auto가 조종 (수동 조작 시 AUTO 해제되지 않고 우선권만 양보)
		pass
	if v.length() > 0.15 and not auto_hunt:
		player.facing = v.normalized()
		player.is_moving = true
		var spd: float = player.move_speed()
		if player.atk_t > 0.0: spd *= 0.45
		if player.status["shrink"] > 0.0: spd *= 0.6
		if player.status["stun"] <= 0.0:
			player.position += v * spd * delta
			player.position.x = clampf(player.position.x, 96.0, GameData.WORLD_W - 96.0)
			player.position.y = clampf(player.position.y, 120.0, GameData.WORLD_H - 76.0)
	# 키보드 단축키
	if Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_SPACE):
		kb_attack()
	if _just(KEY_K):
		player.try_dash(_move_input())
	if _just(KEY_1): cast_slot(0)
	if _just(KEY_2): cast_slot(1)
	if _just(KEY_3): cast_slot(2)
	if _just(KEY_4): cast_slot(3)
	if _just(KEY_Q): use_potion("potion_hp_s")
	if _just(KEY_T): toggle_auto()
	if _just(KEY_F): interact_nearest()
	for kk in kb_prev.keys(): kb_prev[kk] = Input.is_key_pressed(kk)

var kb_prev := {}
func _just(key: int) -> bool:
	var now: bool = Input.is_key_pressed(key)
	var r: bool = now and not bool(kb_prev.get(key, false))
	kb_prev[key] = now
	return r

func kb_attack() -> void:
	if player.dead: return
	var dir: Vector2 = _auto_aim_dir()
	if dir == Vector2.ZERO: dir = player.facing
	player.try_attack(dir)

func _auto_aim_dir() -> Vector2:
	## 수동 평타/스킬 자동 조준: 범위 내 최근접 몬스터 방향
	var rng: float = 420.0 if player.data["attack"] == "ranged" else 200.0
	var best: Monster = null; var bd := rng
	for m in _alive_monsters():
		var d: float = m.position.distance_to(player.position)
		if d < bd:
			bd = d; best = m
	if best != null: return (best.position - player.position).normalized()
	return Vector2.ZERO

func on_ui_attack() -> void:
	if game != null and game.is_ui_blocked(): return
	kb_attack()

func on_ui_dash() -> void:
	if game != null and game.is_ui_blocked(): return
	var v := _move_input()
	player.try_dash(v if v.length() > 0.15 else player.facing)

func cast_slot(i: int) -> void:
	if game != null and game.is_ui_blocked(): return
	if player.dead or i < 0 or i >= 4: return
	var id: String = player.skill_slots[i]
	if id == "": 
		toast("빈 스킬 슬롯입니다 (스킬 탭에서 장착)")
		return
	var why: String = player.can_cast(id)
	if why != "":
		if why != "x":
			Sfx.play("error")
			toast("사용 불가: %s" % why)
		return
	var dir: Vector2 = _auto_aim_dir()
	if dir == Vector2.ZERO: dir = player.facing
	player.cast_skill(id, dir)

func use_potion(kind: String) -> void:
	if player.dead: return
	if player.use_potion(kind):
		Sfx.play("potion")
	else:
		Sfx.play("error")

func toggle_auto() -> void:
	auto_hunt = not auto_hunt
	auto_think = 0.0
	auto_roam_t = 0.0
	if hud != null: hud.set_auto_label(auto_hunt)
	toast("AUTO 사냥 " + ("ON" if auto_hunt else "OFF"))

func interact_nearest() -> void:
	for n in npcs:
		if n["pos"].distance_to(player.position) < 130.0:
			_do_npc(n); return

func _tick_npcs() -> void:
	if npc_cd > 0.0 or player.dead: return
	for n in npcs:
		if n["pos"].distance_to(player.position) < 62.0:
			npc_cd = 1.5
			_do_npc(n)
			return

func _do_npc(n: Dictionary) -> void:
	if game == null: return
	match str(n["kind"]):
		"smith": game.open_menu("smith")
		"shop": game.open_menu("shop")
		"elder": game.open_menu("map")
		"save": save_game(); Sfx.play("chest"); toast("세이브 완료!")
		"tower": game.open_tower_dialog()
		"hellguide": game.open_hell_dialog()
		"black": game.open_blackmarket()

# ============================================================ 시간/틱
func _tick_telegraphs(dt: float) -> void:
	for tg in telegraphs: tg["t"] += dt
	var done: Array = []
	for tg in telegraphs:
		if tg["t"] >= tg["delay"] and not tg.get("done", false):
			tg["done"] = true
			_resolve_telegraph(tg)
			done.append(tg)
	for tg in done: telegraphs.erase(tg)

func boss_telegraph(shape: String, pos: Vector2, radius: float, delay: float, dmg: float, opts: Dictionary = {}) -> void:
	var tg := {"shape": shape, "pos": pos, "radius": radius, "delay": delay, "t": 0.0, "dmg": dmg, "color": opts.get("color", Color(1.0, 0.3, 0.2)), "kind": opts.get("kind", ""), "opts": opts, "done": false}
	if opts.has("origin"): tg["origin"] = opts["origin"]
	if opts.has("angle"): tg["angle"] = float(opts["angle"])
	if opts.has("width"): tg["width"] = float(opts["width"])
	if opts.has("arc"): tg["arc"] = float(opts["arc"])
	telegraphs.append(tg)

func _resolve_telegraph(tg: Dictionary) -> void:
	var hit := false
	var ppos: Vector2 = player.position
	var kind: String = str(tg.get("kind", ""))
	match tg["shape"]:
		"circle", "nova":
			var c: Vector2 = tg["pos"]
			var d: float = c.distance_to(ppos)
			if tg["shape"] == "nova":
				hit = d <= float(tg["radius"])
			else:
				hit = d <= float(tg["radius"]) + 14.0
				if kind == "rock" or kind == "pillar" or kind == "spike":
					hit = d <= float(tg["radius"]) * 0.92 + 10.0
		"line":
			var o: Vector2 = tg["origin"]; var dir := Vector2.from_angle(float(tg["angle"])); var rel: Vector2 = ppos - o
			var along: float = rel.dot(dir); var perp: float = absf(rel.x * dir.y - rel.y * dir.x)
			hit = along >= 0.0 and along <= float(tg["radius"]) and perp <= float(tg["width"]) * 0.5 + 14.0
		"cone":
			var o2: Vector2 = tg["origin"]; var rel2: Vector2 = ppos - o2
			var dist2: float = rel2.length()
			if dist2 <= float(tg["radius"]) + 14.0:
				var ang_diff: float = absf(angle_difference(float(tg["angle"]), rel2.angle()))
				hit = ang_diff <= deg_to_rad(float(tg.get("arc", 60.0)) * 0.5) + 0.12
		"cross":
			var c2: Vector2 = tg["pos"]; var rel3: Vector2 = ppos - c2; var hw: float = float(tg.get("width", 56.0)) * 0.5 + 12.0
			if absf(rel3.x) <= float(tg["radius"]) and absf(rel3.y) <= hw: hit = true
			if absf(rel3.y) <= float(tg["radius"]) and absf(rel3.x) <= hw: hit = true
	# 시각 효과
	match kind:
		"firepool", "pillar", "rock", "spike", "slam", "blackflash", "nova":
			fx.spawn_particles(tg["pos"], tg["color"], 16, 360.0, 8.0)
			fx.spawn_ring(tg["pos"], tg["color"], tg["radius"] * 0.3, tg["radius"] * 1.1, 0.35, 8.0)
			Sfx.play("explosion" if kind in ["firepool", "blackflash"] else "hit_heavy")
			add_shake(12.0 if kind in ["blackflash", "slam", "nova"] else 6.0)
	if kind == "firepool" or kind == "curse":
		hazards.append({"kind": "pool" if kind == "firepool" else "curse", "pos": tg["pos"], "radius": float(tg["radius"]) * 0.85, "t": 0.0, "life": 2.6, "tick_t": 0.0, "dmg": float(tg["dmg"]) * 0.35, "team": "enemy", "color": tg["color"]})
		return
	if kind == "shrink" or kind == "heal" or kind == "roar":
		if hit and kind == "shrink":
			player.status["shrink"] = 6.0
			player.status["silence"] = 6.0
			player.recalc()
			spawn_float_text(ppos + Vector2(0, -70), "축소 저주! 스킬 봉인", Color(1.0, 0.4, 0.9), 1.1)
			Sfx.play("stun")
		if hit and kind == "heal":
			player.take_damage(float(tg["dmg"]), tg["pos"], {"dodgeable": false})
		if hit and kind == "roar":
			player.take_damage(float(tg["dmg"]), tg["pos"], {"dodgeable": false})
			player.status["stun"] = 0.6
		return
	if hit:
		player.take_damage(float(tg["dmg"]), tg["pos"] if tg.has("pos") else Vector2.ZERO, {"dodgeable": true})
		if kind == "curse":
			player.status["slow"] = 3.0
		if tg.get("opts", {}).get("status", "") == "slow":
			player.status["slow"] = 3.0
		player.recalc()
	elif kind == "spike":
		fx.spawn_particles(tg["pos"], tg["color"], 6, 200.0, 5.0)

func _tick_hazards(dt: float) -> void:
	for h in hazards:
		h["t"] += dt
		h["tick_t"] -= dt
		if h["kind"] == "tornado":
			var dir: Vector2 = (player.position - h["pos"])
			if dir.length() > 1.0: dir = dir.normalized()
			h["pos"] += dir * 128.0 * dt
			h["pos"].x = clampf(h["pos"].x, 110.0, GameData.WORLD_W - 110.0)
			h["pos"].y = clampf(h["pos"].y, 140.0, GameData.WORLD_H - 80.0)
		if h["tick_t"] <= 0.0:
			h["tick_t"] = 0.5 if h["kind"] != "tornado" else 0.45
			if h["team"] == "enemy":
				if player.position.distance_to(h["pos"]) <= float(h["radius"]) + 16.0 and not player.dead and h["kind"] != "tornado":
					player.take_damage(float(h["dmg"]), h["pos"], {"dodgeable": false})
				if player.position.distance_to(h["pos"]) <= float(h["radius"]) + 16.0 and not player.dead:
					if h["kind"] == "tornado":
						player.take_damage(float(h["dmg"]) * 0.5, h["pos"], {"dodgeable": false})
						if player.invincible_t <= 0.0 and player.dash_t <= 0.0:
							player.status["stun"] = 0.55
							var kb: Vector2 = (player.position - h["pos"]).normalized()
							player.position += kb * 46.0
			else:
				for m in _alive_monsters():
					if m.position.distance_to(h["pos"]) <= float(h["radius"]) + 26.0:
						m.take_damage(float(h["dmg"]), false, h["pos"], "bleed", 0.25, 3.0)
	hazards = hazards.filter(func(x): return x["t"] < x["life"])

func _tick_projectiles(dt: float) -> void:
	for pr in projectiles:
		pr["life"] -= dt
		# v0.3.0: 잔상 트레일 기록(최근 9점)
		if not pr.has("trail"): pr["trail"] = []
		pr["trail"].append(pr["pos"])
		if pr["trail"].size() > 9: pr["trail"].pop_front()
		if pr.get("homing", false):
			var tgt: Vector2 = pr["pos"] + pr["vel"]
			if pr["team"] == "enemy":
				tgt = player.position
			else:
				var bd := 99999.0
				for hm in _alive_monsters():
					var hd: float = hm.position.distance_to(pr["pos"])
					if hd < bd: bd = hd; tgt = hm.position
			var want: Vector2 = (tgt - pr["pos"]).normalized() * float(pr["speed"])
			pr["vel"] = pr["vel"].lerp(want, minf(1.0, dt * (2.4 if pr["team"] == "enemy" else 5.0)))
		if pr.get("arc_to", null) != null:
			# 수류탄 포물선 단순화: 목표까지 이동
			var to: Vector2 = pr["arc_to"] - pr["pos"]
			if to.length() <= float(pr["speed"]) * dt + 6.0:
				pr["pos"] = pr["arc_to"]
				pr["life"] = 0.0
				_on_projectile_hit(pr, null)
				continue
			pr["vel"] = to.normalized() * float(pr["speed"])
		pr["pos"] += pr["vel"] * dt
		if pr["pos"].x < 40.0 or pr["pos"].x > GameData.WORLD_W - 40.0 or pr["pos"].y < 60.0 or pr["pos"].y > GameData.WORLD_H - 30.0:
			pr["life"] = 0.0
			continue
		# 충돌
		if pr["team"] == "player":
			for m in _alive_monsters():
				if m.position.distance_to(pr["pos"]) <= float(pr["radius"]) + 30.0 * m.size_scale:
					if pr.get("pierce", 0) >= 0 and not (m in pr.get("hit_list", [])):
						pr["hit_list"].append(m)
						_on_projectile_hit(pr, m)
						if int(pr.get("pierce", 0)) <= 0:
							pr["life"] = 0.0
							break
						pr["pierce"] = int(pr["pierce"]) - 1
		else:
			if not player.dead and player.position.distance_to(pr["pos"]) <= float(pr["radius"]) + 22.0:
				player.take_damage(float(pr["dmg"]), pr["pos"])
				fx.spawn_particles(pr["pos"], pr["color"], 6, 180.0, 5.0)
				pr["life"] = 0.0
	projectiles = projectiles.filter(func(x): return x["life"] > 0.0)

func _on_projectile_hit(pr: Dictionary, m) -> void:
	var dmg: float = float(pr["dmg"])
	var col: Color = pr["color"]
	if pr.get("explode", false):
		fx.spawn_ring(pr["pos"], col, 30.0, float(pr["radius"]) * 1.15, 0.35, 8.0)
		fx.spawn_particles(pr["pos"], col, 14, 320.0, 7.0)
		Sfx.play("explosion")
		for mm in _alive_monsters():
			if mm.position.distance_to(pr["pos"]) <= float(pr["radius"]) + 25.0:
				_player_deal_damage(mm, dmg, pr.get("status", ""), pr.get("chance", 0.0), pr.get("status_len", 0.0), pr["pos"])
		add_shake(6.0)
		return
	if m != null:
		_player_deal_damage(m, dmg, pr.get("status", ""), pr.get("chance", 0.0), pr.get("status_len", 0.0), pr["pos"])
		if str(pr.get("kind", "")) == "fairy_holy":
			player.heal(player.max_hp * 0.02)
		if float(pr.get("knock", 0.0)) > 0.0:
			m.knock += pr["vel"].normalized() * float(pr["knock"])
		fx.spawn_particles(pr["pos"], col, 5, 160.0, 4.0)

func spawn_player_projectile(pos: Vector2, dir: Vector2, dmg: float, speed: float, kind: String, color: Color, opts: Dictionary = {}) -> void:
	var pr := {"pos": pos, "vel": dir.normalized() * speed, "dmg": dmg, "radius": float(opts.get("radius", 14.0)), "life": float(opts.get("life", 0.8)), "kind": kind, "team": "player", "color": color, "pierce": int(opts.get("pierce", 0)), "hit_list": [], "speed": speed, "trail": [], "seed": randf() * 20.0}
	for k in ["explode", "status", "chance", "status_len", "knock", "homing", "arc_to"]:
		if opts.has(k): pr[k] = opts[k]
	projectiles.append(pr)
	projectile_uid += 1

func spawn_enemy_projectile(pos: Vector2, dir: Vector2, dmg: float, speed: float, kind: String, color: Color) -> void:
	var pr := {"pos": pos + dir.normalized() * 36.0, "vel": dir.normalized() * speed, "dmg": dmg, "radius": 16.0, "life": 4.0, "kind": kind, "team": "enemy", "color": color, "pierce": 0, "hit_list": [], "speed": speed, "trail": [], "seed": randf() * 20.0}
	if kind == "homing": pr["homing"] = true
	projectiles.append(pr)

func spawn_tornado(pos: Vector2, dmg: float, life: float) -> void:
	hazards.append({"kind": "tornado", "pos": pos, "radius": 95.0, "t": 0.0, "life": life, "tick_t": 0.0, "dmg": dmg, "team": "enemy", "color": Color(1.0, 0.55, 0.2)})

func spawn_phantom(pos: Vector2, hp_ratio: float) -> void:
	if boss == null or not is_instance_valid(boss): return
	pos.x = clampf(pos.x, 140.0, GameData.WORLD_W - 140.0); pos.y = clampf(pos.y, 160.0, GameData.WORLD_H - 120.0)
	var ph := Monster.new()
	ph.setup(self, boss.mid, boss.level, pos)
	ph.max_hp = round(boss.max_hp * hp_ratio); ph.hp = ph.max_hp
	ph.is_phantom = true
	ph.sprite.modulate = Color(0.7, 0.6, 0.9, 0.9)
	ph.sprite.scale = boss.sprite.scale * 0.8
	ph.boss_patterns = ["boss_spikes", "boss_cone"]
	ph.display_name = "환영"
	add_child(ph)
	monsters.append(ph)
	ph.add_to_group("phantoms")

func _tick_loots(dt: float) -> void:
	for l in loots:
		l["t"] += dt
		if l.get("v", Vector2.ZERO).length() > 1.0:
			l["pos"] += l["v"] * dt
			l["v"] = l["v"].lerp(Vector2.ZERO, minf(1.0, dt * 8.0))
		var magnet: float = 150.0 if not auto_hunt else 340.0
		var d: float = l["pos"].distance_to(player.position)
		if l["t"] > 0.3 and d < magnet:
			l["pos"] = l["pos"].lerp(player.position, minf(1.0, dt * (6.0 if not auto_hunt else 9.0)))
		if l["t"] > 0.3 and d < 44.0:
			_pickup_loot(l)
			l["picked"] = true
	loots = loots.filter(func(x): return not x.get("picked", false))

func _pickup_loot(l: Dictionary) -> void:
	match str(l["kind"]):
		"gold":
			var amt: int = int(l["amount"])
			player.gold += amt
			Sfx.play("coin")
			if player.check_titles().size() > 0: _title_toast()
		"zen":
			player.zen += int(l["amount"])
			Sfx.play("coin")
			spawn_float_text(player.position + Vector2(0, -70), "ZEN +%d" % int(l["amount"]), Color(0.8, 0.55, 1.0), 1.1)
		"item":
			if player.add_item(l["item"]):
				Sfx.play("pickup")
				var it: Dictionary = l["item"]
				var rc: Color = GameData.RARITY_COLOR.get(it.get("rarity", "normal"), Color(1, 1, 1))
				spawn_float_text(player.position + Vector2(0, -74), ("[미확인] " if bool(it.get("unidentified", false)) else "") + str(it["name"]), rc, 1.0)
			else:
				toast("인벤토리가 가득 찼습니다 — 가방 상단 [선택 등급 일괄 판매/합성]으로 정리하세요")
				l["picked"] = false
				l["t"] = 0.0
	stats_changed_emit()

func _title_toast() -> void:
	pass

func drop_loot(pos: Vector2, kind: String, amount: int = 0, item: Dictionary = {}) -> void:
	var ang := randf() * TAU
	var v := Vector2.from_angle(ang) * randf_range(90.0, 180.0)
	loots.append({"kind": kind, "pos": pos + Vector2(randf_range(-14, 14), randf_range(-10, 10)), "v": v, "t": 0.0, "amount": amount, "item": item})

func _drop_item(pos: Vector2, item: Dictionary) -> void:
	loots.append({"kind": "item", "pos": pos + Vector2(randf_range(-24, 24), randf_range(-16, 16)), "v": Vector2(randf_range(-70, 70), randf_range(-40, 40)), "t": 0.0, "amount": 0, "item": item})

# ============================================================ 몬스터 틱/보상
func _alive_monsters() -> Array:
	var out: Array = []
	for m in monsters:
		if is_instance_valid(m) and not m.dead: out.append(m)
	if boss != null and is_instance_valid(boss) and not boss.dead: out.append(boss)
	return out

func _tick_monsters(_dt: float) -> void:
	monsters = monsters.filter(func(m): return is_instance_valid(m))
	if boss != null and not is_instance_valid(boss): boss = null

func _tick_spawning(delta: float) -> void:
	if map_id == "tower":
		if not tower_cleared:
			if _alive_monsters().is_empty():
				tower_wave_delay -= delta
				if tower_wave_delay <= 0.0:
					tower_wave_delay = 1.0
					_spawn_tower_wave()
		return
	spawn_t = spawn_t - delta
	if spawn_t <= 0.0:
		spawn_t = 3.2
		var cnt := int(map_def.get("count", 0))
		if cnt > 0 and _alive_monsters().size() < cnt and not player.dead:
			_spawn_random_monster()

func on_monster_hit(_m, _dmg: int, _crit: bool) -> void:
	hitstop = maxf(hitstop, 0.035)
	add_shake(3.0)

func on_monster_killed(m: Monster) -> void:
	if is_phantom(m):
		monsters.erase(m)
		return
	var lv: int = m.level
	var is_b: bool = m.is_boss
	# 경험치
	player.gain_exp(m.exp_reward)
	# 골드
	var g: float = m.gold_reward * (1.0 + player.gold_gain / 100.0)
	var n_gold: int = 1 if not is_b else 5
	for i in n_gold:
		drop_loot(m.position, "gold", maxi(1, int(round(g / float(n_gold)))))
	# ZEN
	var zen_amt := 0
	if is_b:
		zen_amt = int(m.def.get("zen", 5))
		var first: bool = int(player.boss_kills.get(m.boss_id, 0)) == 0
		if not first: zen_amt = maxi(1, int(zen_amt / 2))
	else:
		if randf() < 0.02: zen_amt = randi_range(1, 3)
	if zen_amt > 0: drop_loot(m.position + Vector2(0, 10), "zen", zen_amt)
	# 아이템 드랍
	if is_b:
		player.boss_kills[m.boss_id] = int(player.boss_kills.get(m.boss_id, 0)) + 1
		# 보스 확정 드랍 2개
		var bw: Array = GameData.boss_rarity_weights(lv)
		for i in 2:
			var r: String = GameData.RARITIES[GameData.pick_weighted(bw)]
			var slot: String = GameData.SLOTS[randi() % GameData.SLOTS.size()]
			_drop_item(m.position, player.make_item(lv, r, slot, "", player.cls, true))
		# 세트 드랍
		var sid: String = str(m.def.get("set", ""))
		if sid != "" and randf() < float(m.def.get("set_chance", 0.5)):
			var slot2: String = GameData.SLOTS[randi() % GameData.SLOTS.size()]
			_drop_item(m.position, player.make_item(int(GameData.SETS[sid]["lv"]), "unique", slot2, sid, player.cls, true))
		if m.boss_id == "jerbatos":
			if not player.hell_unlocked:
				player.hell_unlocked = true
				player.hell = false
				toast("최종보스 격파! 헬 모드 해금 — 아르카 마을의 차원 안내인/서쪽 차원문 이용")
			Sfx.play("clear")
		if m.boss_id == "kumgar" and randf() < 0.6:
			_drop_item(m.position, player.make_item(lv, "legend", GameData.SLOTS[randi() % GameData.SLOTS.size()], "", player.cls, true))
		if music_override != "":
			music_override = ""
			Sfx.play_bgm(str(map_def.get("bgm", "bgm_field")))
		Sfx.play("boss_roar")
		toast("%s 격파!" % m.display_name)
		if boss == m: boss = null
		var dead_boss_id: int = m.get_instance_id()
		later(1.6, func():
			if is_instance_id_valid(dead_boss_id):
				var db = instance_from_id(dead_boss_id)
				if db != null and is_instance_valid(db): db.queue_free()
		)
	else:
		# 일반 몹 드랍 (Lv.90+ 급감)
		var chance: float = 0.24 * (1.0 + player.item_drop / 100.0) * (2.0 if player.drop_boost_t > 0.0 else 1.0)
		if randf() < chance:
			var w: Array = GameData.rarity_weights(lv)
			var r2: String = GameData.RARITIES[GameData.pick_weighted(w)]
			var slot3: String = GameData.SLOTS[randi() % GameData.SLOTS.size()]
			_drop_item(m.position, player.make_item(lv, r2, slot3, "", player.cls, true))
		if randf() < 0.06:
			_drop_item(m.position, player.make_item(lv, "normal", GameData.SLOTS[randi() % GameData.SLOTS.size()], "", player.cls, true))
	# v0.2.0 조합 재료 드랍 + 조합서 드랍(보스)
	var mat_id: String = _roll_material(lv, is_b)
	if mat_id != "":
		player.add_material(mat_id, 1)
		spawn_float_text(m.position + Vector2(0, -40), "%s +1" % str(GameData.MATERIALS[mat_id]["name"]), Color(0.75, 0.95, 1.0), 0.95)
	if is_b and randf() < 0.25:
		var bk: String = _roll_book(lv)
		if bk != "":
			player.add_book(bk, 1)
			toast("조합서 획득: %s" % str(GameData.recipe_for_book(bk)["book_name"]))
	# v0.2.0 퀘스트 진행
	quest_event("kill", m.mid)
	quest_event("kill_region", str(map_def.get("region", "")))
	if is_b: quest_event("boss", m.boss_id)
	# 페어리 경험치 / 레벨
	var fexp := (26 if is_b else 8) * (1.0 + float(lv) / 20.0)
	player.fairy["exp"] = int(player.fairy.get("exp", 0)) + int(round(fexp))
	while int(player.fairy["lv"]) < GameData.FAIRY_MAX_LEVEL and int(player.fairy["exp"]) >= _fairy_next(int(player.fairy["lv"])):
		player.fairy["exp"] -= _fairy_next(int(player.fairy["lv"]))
		player.fairy["lv"] = int(player.fairy["lv"]) + 1
		toast("페어리 Lv.%d 달성!" % int(player.fairy["lv"]))
	if not is_b:
		monsters.erase(m)
	player.kills += 1
	player.check_titles()
	stats_changed_emit()
	if hud != null: hud.refresh_quest_hint()

func _fairy_next(lv: int) -> int:
	return 60 + lv * 34

func _roll_material(lv: int, is_boss: bool) -> String:
	var chance: float = (1.0 if is_boss else 0.20) * (1.0 + player.item_drop / 100.0)
	if randf() > chance: return ""
	var tier: int = 0
	if lv >= 90: tier = 4
	elif lv >= 75: tier = 3
	elif lv >= 60: tier = 2
	elif lv >= 30: tier = 1
	var pools := [["iron_scrap", "beast_hide"], ["mana_crystal", "iron_scrap"], ["spirit_dust", "mana_crystal"], ["dragon_scale", "spirit_dust"], ["demon_core", "dragon_scale"]]
	var arr: Array = pools[tier]
	return str(arr[randi() % arr.size()])

func _roll_book(lv: int) -> String:
	var cands: Array = []
	for r in GameData.RECIPES:
		if int(r["lv"]) <= lv + 15: cands.append(r["book"])
	if cands.is_empty(): cands.append(GameData.RECIPES[0]["book"])
	return str(cands[randi() % cands.size()])

func is_phantom(m) -> bool:
	return m != null and is_instance_valid(m) and m.is_phantom

# ============================================================ 플레이어 전투
func on_player_attack_start(step: int, dir: Vector2) -> void:
	if player.data["attack"] == "ranged":
		Sfx.play("gun" if player.cls == "luka" else "psy")
	else:
		Sfx.play("swing")
	# 평타 궤적 이펙트 (타격 시점에 슬래시) + 발사/휘두름 순간의 전조 링
	var col: Color = player.data["color"]
	if str(player.data["attack"]) == "melee":
		fx.spawn_ring(player.position + Vector2(0, -6), col, 12.0, 54.0 + step * 8.0, 0.2, 4.0)
		fx.spawn_slash(player.position + Vector2(0, -8), dir, col, float(player.data["range"]) + 30.0, 150.0 if step < 3 else 190.0, "slash" if step < 3 else "heavy")
	else:
		# 원거리: 총구/기공 발사 섬광
		fx.spawn_ring(player.position + Vector2(0, -10) + dir * 26.0, col, 6.0, 34.0 + step * 5.0, 0.16, 3.0)
		fx.spawn_particles(player.position + Vector2(0, -10) + dir * 22.0, col.lerp(Color(1, 1, 1), 0.4), 4, 150.0, 3.5)

func on_player_dash(dir: Vector2) -> void:
	Sfx.play("dash")
	fx.spawn_ring(player.position, Color(0.7, 0.9, 1.0), 10.0, 60.0, 0.25, 4.0)
	fx.spawn_particles(player.position, Color(0.8, 0.95, 1.0), 8, 160.0, 5.0)

var dash_fx_cd := 0.0
func on_dash_step() -> void:
	dash_fx_cd -= 0.016
	if dash_fx_cd <= 0.0:
		dash_fx_cd = 0.04
		fx.spawn_particles(player.position + Vector2(0, 6), Color(0.8, 0.95, 1.0, 0.8), 2, 60.0, 4.0)

func _crit_roll() -> bool:
	return randf() * 100.0 < clampf(player.crit, 0.0, 80.0)

func _player_deal_damage(m: Monster, amount: float, status_kind: String = "", status_chance: float = 0.0, status_len: float = 0.0, from_pos: Vector2 = Vector2.ZERO) -> int:
	if m == null or not is_instance_valid(m) or m.dead: return 0
	var crit := _crit_roll()
	var dealt: int = m.take_damage(amount, crit, from_pos if from_pos != Vector2.ZERO else player.position, status_kind, status_chance, status_len)
	if dealt > 0:
		# v0.3.0: 타격 충격점 스파크
		var hit_pos: Vector2 = m.position + Vector2(0, -8.0 * m.size_scale)
		fx.spawn_particles(hit_pos, Color(1.0, 0.9, 0.62) if not crit else Color(1.0, 0.82, 0.3), 4 if not crit else 7, 190.0 if not crit else 280.0, 3.6 if not crit else 5.0)
		if crit:
			fx.spawn_ring(hit_pos, Color(1.0, 0.85, 0.35), 6.0, 42.0, 0.2, 3.5)
		if player.hp_absorb > 0.0: player.hp = minf(player.max_hp, player.hp + dealt * player.hp_absorb / 100.0)
		if player.sp_absorb > 0.0: player.sp = minf(player.max_sp, player.sp + dealt * player.sp_absorb / 100.0)
		if crit: Sfx.play("crit")
		if target_monster == null or not is_instance_valid(target_monster) or target_monster.dead: target_monster = m
	return dealt

func _hit_cone(radius: float, arc_deg: float, dmg: float, dir: Vector2, status_kind: String = "", chance: float = 0.0, status_len: float = 0.0, knock: float = 0.0) -> int:
	var hits := 0
	var center_ang: float = dir.angle()
	for m in _alive_monsters():
		var rel: Vector2 = m.position - player.position
		var dist: float = rel.length() - 22.0 * m.size_scale
		if dist > radius + 30.0 * m.size_scale: continue
		if arc_deg < 359.0:
			var ad: float = absf(angle_difference(center_ang, rel.angle()))
			if ad > deg_to_rad(arc_deg * 0.5) and dist > 46.0: continue
		_player_deal_damage(m, dmg, status_kind, chance, status_len, player.position)
		if knock > 0.0: m.knock += rel.normalized() * knock
		hits += 1
	return hits

func player_basic_hit(dir: Vector2, mult: float, finisher: bool) -> void:
	var atk_type: String = str(player.data["attack"])
	var col: Color = player.data["color"]
	if atk_type == "melee":
		var dmg: float = player.att * mult
		var hits := _hit_cone(float(player.data["range"]) + 34.0, 150.0 if not finisher else 190.0, dmg, dir, "", 0.0, 0.0, 120.0 if finisher else 10.0)
		fx.spawn_slash(player.position + Vector2(0, -8), dir, col, float(player.data["range"]) + 44.0, 150.0 if not finisher else 200.0, "slash" if not finisher else "heavy")
		if finisher:
			fx.spawn_ring(player.position + dir * 62.0 + Vector2(0, -8), col, 20.0, 96.0, 0.26, 7.0)
		if hits > 0:
			Sfx.play("hit_heavy" if finisher else "hit")
			fx.spawn_particles(player.position + dir * 60.0, col, 8 if finisher else 6, 260.0 if finisher else 220.0, 5.5)
			hitstop = maxf(hitstop, 0.05 if finisher else 0.03)
	else:
		var dmg2: float = player.att * mult
		if player.cls == "luka":
			if finisher:
				for a in [-16.0, 0.0, 16.0]:
					spawn_player_projectile(player.position + Vector2(0, -10), Vector2.from_angle(dir.angle() + deg_to_rad(a)), dmg2, 1150.0, "bullet", Color(1.0, 0.85, 0.4), {"radius": 13.0, "life": 0.55, "knock": 40.0})
			else:
				spawn_player_projectile(player.position + Vector2(0, -10), dir, dmg2, 1200.0, "bullet", Color(1.0, 0.85, 0.4), {"radius": 12.0, "life": 0.55, "knock": 20.0})
		else:
			# arin psi orb
			spawn_player_projectile(player.position + Vector2(0, -10), dir, dmg2, 820.0, "orb", Color(0.35, 0.92, 1.0), {"radius": 24.0 if finisher else 17.0, "life": 0.55, "pierce": 1 if finisher else 0})
		Sfx.play("gun" if player.cls == "luka" else "psy")

func on_player_cast(s: Dictionary, lv: int, dir: Vector2) -> void:
	var mult: float = GameData.skill_mult(s, lv)
	var dmg: float = player.att * mult
	var status_kind: String = str(s.get("status", ""))
	var chance: float = float(s.get("chance", 0.0))
	var status_len: float = float(s.get("status_len", 0.0))
	var col: Color = player.data["color"]
	var fx_key: String = str(s.get("fx", ""))
	var ppos: Vector2 = player.position
	spawn_float_text(ppos + Vector2(0, -96), s["name"], col, 1.05)
	# v0.3.0: 스킬 발동 오라 링(이중 회전 룬 링 + 상승 파티클)
	fx.spawn_cast_aura(ppos, col)
	match fx_key:
		"cone":
			var hits := _hit_cone(float(s.get("radius", 150.0)) + 20.0, float(s.get("arc", 150.0)), dmg, dir, status_kind, chance, status_len, 60.0)
			fx.spawn_slash(ppos + Vector2(0, -8), dir, col, float(s.get("radius", 150.0)) + 60.0, float(s.get("arc", 150.0)) + 30.0)
			fx.spawn_particles(ppos + dir * 70.0, col, 12, 320.0, 6.0)
			fx.spawn_ring(ppos + dir * 70.0, col, 20.0, float(s.get("radius", 150.0)), 0.3, 6.0)
			Sfx.play("swing"); if hits > 0: Sfx.play("hit_heavy"); add_shake(8.0)
		"cone_multi":
			for i in int(s.get("hits", 3)):
				later(0.13 * i, func():
					_hit_cone(float(s.get("radius", 170.0)) + 20.0, float(s.get("arc", 160.0)), dmg, dir, status_kind, chance, status_len, 40.0)
					fx.spawn_slash(ppos + Vector2(0, -8), dir, col, float(s.get("radius", 170.0)) + 50.0 + i * 12.0, float(s.get("arc", 160.0)) + 20.0)
					fx.spawn_ring(ppos + dir * 80.0, col, 30.0, float(s.get("radius", 170.0)) + i * 16.0, 0.25, 7.0)
				)
			Sfx.play("swing"); add_shake(9.0); hitstop = maxf(hitstop, 0.06)
		"charge":
			var start_pos: Vector2 = ppos
			player.dash_t = 0.17
			player.dash_dir = dir
			player.invincible_t = maxf(player.invincible_t, 1.0)
			fx.spawn_beam(start_pos, ppos + dir * 230.0, col, 74.0, 0.3)
			Sfx.play("dash")
			for i in int(s.get("hits", 1)):
				later(0.05 + 0.06 * i, func():
					var c := player.position + dir * 50.0
					for m in _alive_monsters():
						if m.position.distance_to(c) < float(s.get("radius", 100.0)) + 40.0 + 30.0 * m.size_scale:
							_player_deal_damage(m, dmg, status_kind, chance, status_len, player.position)
							m.knock += dir * 160.0
					fx.spawn_ring(c, col, 20.0, float(s.get("radius", 100.0)) + 30.0, 0.25, 8.0)
					fx.spawn_particles(c, col, 9, 260.0, 6.0)
				)
			add_shake(10.0)
		"spin":
			for i in int(s.get("hits", 2)):
				later(0.14 * i, func():
					_hit_cone(float(s.get("radius", 165.0)), 360.0, dmg, dir, status_kind, chance, status_len, 90.0)
					fx.spawn_slash(ppos + Vector2(0, -8), dir.rotated(i * 0.7), col, float(s.get("radius", 165.0)) + 40.0, 360.0)
					Sfx.play("swing")
				)
			Sfx.play("hit_heavy"); add_shake(10.0)
		"blood_circle":
			var cpos: Vector2 = ppos + dir * 120.0
			cpos.x = clampf(cpos.x, 110.0, GameData.WORLD_W - 110.0); cpos.y = clampf(cpos.y, 140.0, GameData.WORLD_H - 100.0)
			var ticks: int = int(s.get("hits", 8))
			var r: float = float(s.get("radius", 150.0))
			hazards.append({"kind": "blood", "pos": cpos, "radius": r, "t": 0.0, "life": float(ticks) * 0.5, "tick_t": 0.0, "dmg": dmg, "team": "player", "color": Color(1.0, 0.25, 0.35), "status": status_kind, "chance": chance})
			Sfx.play("fire")
		"shots", "shots_big":
			var n: int = int(s.get("hits", 2))
			var big: bool = fx_key == "shots_big"
			for i in n:
				later(0.09 * i, func():
					spawn_player_projectile(player.position + Vector2(0, -10), dir, dmg, 1250.0, "bullet", Color(1.0, 0.8, 0.35), {"radius": 22.0 if big else 15.0, "life": 0.55, "knock": float(s.get("knock", 40.0)), "status": status_kind, "chance": chance, "status_len": status_len})
					fx.spawn_particles(player.position + dir * 40.0, Color(1.0, 0.85, 0.4), 5, 180.0, 4.0)
					Sfx.play("gun")
				)
		"grenade":
			var target_pos: Vector2 = ppos + dir * 280.0
			target_pos.x = clampf(target_pos.x, 110.0, GameData.WORLD_W - 110.0); target_pos.y = clampf(target_pos.y, 140.0, GameData.WORLD_H - 100.0)
			spawn_player_projectile(ppos + Vector2(0, -10), dir, dmg, 620.0, "grenade", Color(1.0, 0.7, 0.25), {"radius": float(s.get("radius", 150.0)), "life": 3.0, "explode": true, "arc_to": target_pos, "status": status_kind, "chance": chance})
			Sfx.play("swing")
		"beam":
			var length: float = float(s.get("radius", 560.0))
			var half_w: float = tan(deg_to_rad(float(s.get("arc", 22.0)) * 0.5)) * length * 0.5 + 26.0
			var endp: Vector2 = ppos + dir * length
			fx.spawn_beam(ppos + Vector2(0, -8), endp, col, half_w * 2.0, 0.32)
			fx.spawn_particles(endp, col, 12, 260.0, 7.0)
			var dirn: Vector2 = dir
			for m in _alive_monsters():
				var rel: Vector2 = m.position - ppos
				var along: float = rel.dot(dirn)
				var perp: float = absf(rel.x * dirn.y - rel.y * dirn.x)
				if along >= -20.0 and along <= length and perp <= half_w + 20.0 * m.size_scale:
					_player_deal_damage(m, dmg, status_kind, chance, status_len, ppos)
			Sfx.play("thunder"); add_shake(10.0); hitstop = maxf(hitstop, 0.05)
		"orbs":
			var n2: int = int(s.get("hits", 3))
			for i in n2:
				later(0.07 * i, func():
					var a2: float = dir.angle() + deg_to_rad(-14.0 + 14.0 * i)
					spawn_player_projectile(player.position + Vector2(0, -10), Vector2.from_angle(a2), dmg, 900.0, "orb", Color(0.35, 0.92, 1.0), {"radius": 22.0, "life": 0.55, "pierce": 1, "status": status_kind, "chance": chance, "status_len": status_len})
					Sfx.play("psy")
				)
		"blink":
			var origin: Vector2 = ppos
			fx.spawn_ring(origin, col, 16.0, 150.0, 0.3, 8.0)
			fx.spawn_particles(origin, col, 14, 280.0, 6.0)
			for m in _alive_monsters():
				if m.position.distance_to(origin) <= float(s.get("radius", 150.0)) + 30.0 * m.size_scale:
					_player_deal_damage(m, dmg, status_kind, chance, status_len, origin)
			var np: Vector2 = ppos + dir * 220.0
			np.x = clampf(np.x, 110.0, GameData.WORLD_W - 110.0); np.y = clampf(np.y, 140.0, GameData.WORLD_H - 100.0)
			player.position = np
			fx.spawn_ring(np, col, 16.0, 120.0, 0.3, 8.0)
			Sfx.play("magic")
		"aoe_forward":
			var c2: Vector2 = ppos + dir * 140.0
			c2.x = clampf(c2.x, 120.0, GameData.WORLD_W - 120.0); c2.y = clampf(c2.y, 150.0, GameData.WORLD_H - 100.0)
			for i in int(s.get("hits", 1)):
				later(0.16 * i, func():
					var r2: float = float(s.get("radius", 170.0))
					for m in _alive_monsters():
						if m.position.distance_to(c2) <= r2 + 28.0 * m.size_scale:
							_player_deal_damage(m, dmg, status_kind, chance, status_len, c2)
					fx.spawn_ring(c2, col, 30.0, r2, 0.35, 10.0)
					fx.spawn_particles(c2, col, 16, 340.0, 8.0)
					fx.spawn_slash(c2, dir.rotated(i * 0.9), col, r2, 360.0)
					Sfx.play("hit_heavy")
				)
			add_shake(12.0)
		"chain":
			var targets: Array = []
			for m in _alive_monsters():
				if m.position.distance_to(ppos) <= float(s.get("radius", 520.0)):
					targets.append(m)
			targets.sort_custom(func(a, b): return a.position.distance_to(ppos) < b.position.distance_to(ppos))
			var pts: Array = [ppos + Vector2(0, -10)]
			var max_t: int = mini(targets.size(), 4)
			for i in max_t:
				var tm: Monster = targets[i]
				pts.append(tm.position + Vector2(0, -12))
				_player_deal_damage(tm, dmg * (1.0 if i == 0 else 0.8), status_kind, chance, status_len, ppos)
				fx.spawn_particles(tm.position + Vector2(0, -12), col, 7, 200.0, 5.0)
			fx.spawn_bolt(pts, Color(0.75, 0.85, 1.0), 0.35)
			Sfx.play("thunder"); add_shake(8.0)
			if max_t == 0:
				fx.spawn_bolt([ppos + Vector2(0, -10), ppos + dir * 120.0], Color(0.75, 0.85, 1.0), 0.3)
		"nova":
			var r3: float = float(s.get("radius", 600.0))
			fx.spawn_ring(ppos, col, 40.0, r3, 0.5, 14.0)
			fx.spawn_ring(ppos, Color(1, 1, 1), 20.0, r3 * 0.7, 0.4, 8.0)
			fx.spawn_slash(ppos, dir, col, r3 * 0.55, 360.0)
			for m in _alive_monsters():
				if m.position.distance_to(ppos) <= r3 + 20.0:
					_player_deal_damage(m, dmg, status_kind, chance, status_len, ppos)
			add_shake(18.0); hitstop = maxf(hitstop, 0.08)
			Sfx.play("explosion")
		"heal":
			var pct_amt: float = mult * 100.0
			var heal_amt: float = player.max_hp * clampf(pct_amt / 100.0, 0.05, 0.9)
			player.heal(heal_amt)
			spawn_float_text(ppos + Vector2(0, -84), "+%d HP" % int(heal_amt), Color(0.45, 1.0, 0.6), 1.15)
			fx.spawn_ring(ppos, Color(0.5, 1.0, 0.7), 20.0, 160.0, 0.5, 8.0)
			fx.spawn_particles(ppos, Color(0.6, 1.0, 0.7), 16, 220.0, 6.0)
			Sfx.play("heal")
		"archangel":
			player.angel_t = 15.0
			angel_cd = 0.6
			fx.spawn_ring(ppos, Color(1.0, 0.95, 0.6), 20.0, 200.0, 0.6, 10.0)
			Sfx.play("holy")
	# 시전 직후 SP/쿨 상태 갱신
	stats_changed_emit()

func _tick_fairy(dt: float) -> void:
	if player == null or player.dead: return
	fairy_t -= dt
	if fairy_t > 0.0: return
	var best: Monster = null; var bd := 460.0
	for m in _alive_monsters():
		if m.is_boss: bd = maxf(bd, 520.0)
		var d: float = m.position.distance_to(player.position)
		if d < bd: bd = d; best = m
	if best == null: return
	var elem: String = str(player.fairy.get("elem", "fire"))
	var lv: int = int(player.fairy.get("lv", 1))
	var info: Dictionary = GameData.FAIRY_ELEMENTS.get(elem, {})
	fairy_t = maxf(0.55, GameData.FAIRY_COOLDOWN - float(lv) * 0.024)
	if str(player.fairy.get("rune", "")) == "rune_" + elem: fairy_t *= 0.85
	var fpos: Vector2 = player.position + Vector2(cos(fx.time * 1.6) * 52.0, -58.0 + sin(fx.time * 2.2) * 10.0)
	var dmg: float = player.att * GameData.FAIRY_BASE_ATT_PCT * (1.0 + float(lv) * 0.03)
	var col: Color = info.get("color", Color(1, 1, 1))
	var dir: Vector2 = (best.position + Vector2(0, -10) - fpos).normalized()
	spawn_player_projectile(fpos, dir, dmg, 760.0, "fairy_" + elem, col, {"radius": 14.0, "life": 1.6, "homing": true, "status": str(info.get("status", "")), "chance": float(info.get("chance", 0.0)), "status_len": float(info.get("status_len", 0.0))})
	fx.spawn_particles(fpos, col, 4, 90.0, 3.0)

func _tick_angel(dt: float) -> void:
	if player.angel_t > 0.0:
		angel_cd -= dt
		if angel_cd <= 0.0:
			angel_cd = 0.9
			var best: Monster = null; var bd := 520.0
			for m in _alive_monsters():
				var d: float = m.position.distance_to(player.position)
				if d < bd: bd = d; best = m
			if best != null:
				var apos: Vector2 = player.position + Vector2(cos(fx.time * 1.4) * 90.0, -80.0)
				var best_id: int = best.get_instance_id()
				later(0.25, func():
					if is_instance_id_valid(best_id):
						var bm = instance_from_id(best_id)
						if bm != null and is_instance_valid(bm) and not bm.dead:
							_player_deal_damage(bm, player.att * 1.1, "", 0.0, 0.0, apos)
							fx.spawn_particles(bm.position + Vector2(0, -12), Color(1.0, 0.95, 0.6), 8, 240.0, 6.0)
							fx.spawn_beam(apos, bm.position, Color(1.0, 0.95, 0.7), 26.0, 0.22)
							Sfx.play("holy")
				)

func on_player_hurt(dmg: float, from_pos: Vector2, _opts: Dictionary = {}) -> void:
	Sfx.play("hurt")
	add_shake(8.0)
	fx.spawn_particles(player.position + Vector2(0, -20), Color(1.0, 0.4, 0.4), 8, 220.0, 5.0)
	player.status["bleed"] = 0.0 if dmg < player.max_hp * 0.1 else player.status["bleed"]

func reflect_damage(from_pos: Vector2, amount: float) -> void:
	for m in _alive_monsters():
		if m.position.distance_to(from_pos) < 200.0 or m.position.distance_to(player.position) < 180.0:
			_player_deal_damage(m, amount, "", 0.0, 0.0, player.position)

func on_player_level_up(ups: int) -> void:
	Sfx.play("levelup")
	fx.spawn_ring(player.position, Color(1.0, 0.9, 0.4), 20.0, 220.0, 0.7, 12.0)
	fx.spawn_particles(player.position, Color(1.0, 0.9, 0.5), 30, 320.0, 8.0)
	spawn_float_text(player.position + Vector2(0, -100), "LEVEL UP!  Lv.%d" % player.level, Color(1.0, 0.92, 0.4), 1.5)
	toast("레벨 업! Lv.%d — 스탯 포인트 +%d, 스킬 포인트 +%d" % [player.level, 3 * ups, ups])
	player.heal_all()
	player.check_titles()
	stats_changed_emit()
	if hud != null: hud.on_level_up()

func on_player_died() -> void:
	Sfx.play("death")
	dead_t = 2.4
	add_shake(16.0)
	if int(player.consumables.get("revive_scroll", 0)) > 0:
		player.consumables["revive_scroll"] -= 1
		player.revive(0.5)
		Sfx.play("revive")
		toast("부활 주문서 사용 — 제자리에서 부활!")
		fx.spawn_ring(player.position, Color(0.5, 1.0, 0.8), 20.0, 240.0, 0.8, 12.0)
		dead_t = 0.0
		return
	toast("쓰러졌습니다… 잠시 후 아르카 마을에서 부활합니다")
	if auto_hunt: toggle_auto()

func _tick_dead(delta: float) -> void:
	if not player.dead: return
	dead_t -= delta
	if dead_t <= 0.0:
		player.dead = false
		player.position = Vector2(GameData.WORLD_W * 0.5, GameData.WORLD_H * 0.64)
		load_map("village", "", 0, false)
		player.revive(0.5)
		toast("아르카 마을에서 부활했습니다")

# ============================================================ AUTO 사냥
func _tick_auto(delta: float) -> void:
	if not auto_hunt or player.dead or player.status["stun"] > 0.0: return
	if player.status["shrink"] > 0.0:
		# 축소 상태: 도망
		var away: Vector2 = Vector2.ZERO
		for m in _alive_monsters():
			var d: float = m.position.distance_to(player.position)
			if d < 260.0: away += (player.position - m.position).normalized() * (260.0 - d)
		if away.length() > 1.0:
			player.position += away.normalized() * player.move_speed() * 0.6 * delta
			_clamp_player()
		return
	# 자동 물약
	auto_potion_check -= delta
	if auto_potion_check <= 0.0:
		auto_potion_check = 0.25
		if player.hp < player.max_hp * float(player.auto_potion_pct) / 100.0:
			if not player.use_potion("potion_hp_s"): player.use_potion("potion_hp_m")
		if player.sp < player.max_sp * 0.25:
			player.use_potion("potion_sp_s")
	# 타겟 선택
	auto_think -= delta
	if target_monster == null or not is_instance_valid(target_monster) or target_monster.dead or auto_think <= 0.0:
		auto_think = 0.5
		target_monster = _pick_auto_target()
	var atk_range: float = float(player.data["range"]) * (0.62 if str(player.data["attack"]) == "ranged" else 0.72)
	if target_monster != null:
		var to: Vector2 = target_monster.position - player.position
		var dist: float = to.length()
		var dir: Vector2 = to.normalized()
		player.facing = dir
		if dist > atk_range + 10.0:
			var spd: float = player.move_speed() * 0.95
			player.position += dir * spd * delta
			player.is_moving = true
			_clamp_player()
		else:
			if player.atk_t <= 0.0: player.try_attack(dir)
		# 자동 스킬
		if auto_skill:
			_auto_cast(dir, dist)
	else:
		# 로밍
		auto_roam_t -= delta
		if auto_roam_t <= 0.0 or player.position.distance_to(auto_roam) < 60.0:
			auto_roam_t = 2.6
			auto_roam = Vector2(randf_range(240, GameData.WORLD_W - 240), randf_range(260, GameData.WORLD_H - 160))
		var d2: Vector2 = auto_roam - player.position
		if d2.length() > 20.0:
			player.position += d2.normalized() * player.move_speed() * 0.85 * delta
			player.facing = d2.normalized()
			player.is_moving = true
			_clamp_player()
		# 포탈 옆이면 안으로 이동
		for g in active_portals:
			if player.position.distance_to(g["pos"]) < 90.0:
				var inw: Vector2 = (Vector2(GameData.WORLD_W * 0.5, GameData.WORLD_H * 0.55) - player.position).normalized()
				player.position += inw * 200.0 * delta
				_clamp_player()

func _clamp_player() -> void:
	player.position.x = clampf(player.position.x, 110.0, GameData.WORLD_W - 110.0)
	player.position.y = clampf(player.position.y, 140.0, GameData.WORLD_H - 90.0)

func _pick_auto_target() -> Monster:
	var best: Monster = null; var bd := 1400.0
	for m in _alive_monsters():
		var d: float = m.position.distance_to(player.position)
		if m.is_boss: d *= 0.7
		if d < bd:
			bd = d; best = m
	return best

func _auto_cast(dir: Vector2, dist: float) -> void:
	for slot in player.skill_slots:
		var id: String = str(slot)
		if id == "" or player.can_cast(id) != "": continue
		var s: Dictionary = GameData.find_skill(id)
		if s.is_empty(): continue
		var is_self: bool = str(s.get("fx", "")) in ["heal", "archangel"]
		var is_buff: bool = str(s.get("fx", "")) in ["none"]
		if is_self:
			if id == "teo_cure" and player.hp > player.max_hp * 0.55: continue
			if id == "teo_archangel" and player.angel_t > 0.0: continue
		elif dist > float(s.get("radius", 200.0)) + (520.0 if str(s.get("fx", "")) in ["nova", "chain", "mental"] else 60.0):
			# 화면급 스킬은 거리 무시
			if not (str(s.get("fx", "")) in ["nova", "chain"]): continue
		player.cast_skill(id, dir)
		return

# ============================================================ 포탈/맵 이동
func _tick_portals() -> void:
	if portal_cd > 0.0 or player.dead: return
	for g in active_portals:
		if g["pos"].distance_to(player.position) < 56.0:
			if not g["open"]:
				portal_cd = 1.2
				var req: String = str(g.get("req", ""))
				if map_id == "tower": toast("아직 층 클리어 전입니다 — 남은 적을 모두 처치하세요")
				elif req == "hell": toast("헬 모드 해금 후 개방됩니다 (최종보스 제르바토스 격파)")
				else: toast("아직 개방되지 않은 길입니다 (%s)" % req)
				return
			_travel(g["to"])
			return

func _travel(to: String) -> void:
	if to == "__tower_next__":
		portal_cd = 1.0
		Sfx.play("portal")
		fx.spawn_ring(player.position, Color(0.6, 0.9, 1.0), 20.0, 160.0, 0.4, 8.0)
		if game != null: game.record_tower_floor(player.tower_floor)
		load_map("tower", "N", player.tower_floor + 1, false)
		return
	if to == "__tower_prev__":
		portal_cd = 1.0
		Sfx.play("portal")
		load_map("tower", "S", player.tower_floor - 1, false)
		return
	if not GameData.MAPS.has(to):
		toast("이동할 수 없는 지역입니다")
		return
	portal_cd = 1.0
	Sfx.play("portal")
	fx.spawn_ring(player.position, Color(0.6, 0.9, 1.0), 20.0, 160.0, 0.4, 8.0)
	var arrive := ""
	for e in active_portals:
		if e["to"] == to: arrive = str(e["dir"]); break
	load_map(to, arrive, 0, false)

func travel_to_map(to: String) -> void:
	## 월드맵 강제 이동(TEST/워프)
	portal_cd = 1.0
	load_map(to, "", 0, false)
	if to == "tower": load_map("tower", "", 1, false)

func enter_tower(floor_no: int) -> void:
	load_map("tower", "", maxi(1, floor_no), false)

# ============================================================ 세이브
func save_game() -> void:
	if game == null or game.state != "game" or player == null: return
	var data := {"v": GameData.VERSION, "player": player.to_save(), "ts": Time.get_unix_time_from_system()}
	var f := FileAccess.open(GameData.SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()

static func read_save() -> Dictionary:
	if not FileAccess.file_exists(GameData.SAVE_PATH): return {}
	var f := FileAccess.open(GameData.SAVE_PATH, FileAccess.READ)
	if f == null: return {}
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY: return {}
	if not parsed.has("player"): return {}
	# JSON 숫자는 float → int 정리
	var pd: Dictionary = parsed["player"]
	return _normalize_ints(pd)

static func _normalize_ints(d):
	if typeof(d) == TYPE_DICTIONARY:
		for k in d.keys():
			d[k] = _normalize_ints(d[k])
		return d
	if typeof(d) == TYPE_ARRAY:
		for i in d.size(): d[i] = _normalize_ints(d[i])
		return d
	if typeof(d) == TYPE_FLOAT and d == floor(d) and absf(d) < 1e12:
		return int(d)
	return d

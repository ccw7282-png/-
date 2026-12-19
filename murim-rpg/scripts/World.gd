class_name World
extends Node2D
## 사냥터 월드 — 전투 / 몬스터 / 보스 / 드랍 / 자동사냥 / 저장

var game = null
var player: Player
var hud = null
var fx: Fx
var camera: Camera2D
var bg: Sprite2D

var monsters: Array = []
var projectiles: Array = []
var loots: Array = []
var delayed: Array = []
var boss: Monster = null
var boss_alive := false
var boss_cd := 0.0
var boss_timer := 0.0
var kills_for_boss := 0
var boss_kill_bonus := 0.0

var auto_hunt := false
var auto_target: Monster = null
var auto_think := 0.0
var auto_roam_target := Vector2.ZERO
var auto_roam_t := 0.0
var auto_stuck_t := 0.0
var auto_last_pos := Vector2.ZERO

var shake := 0.0
var combo_count := 0
var combo_t := 0.0
var dash_t := -1.0
var dash_dir := Vector2.ZERO
var dash_hit: Array = []
var dash_speed := 1500.0
var fire_field: Array = []
var player_poison := 0.0
var poison_tick := 0.0
var save_t := 0.0
var npc_shout_t := 12.0

## 가이드 퀘스트 상태 (save.json 에 저장되어 이어하기 지원)
var quest_idx := 0
var quest_prog := 0
## 퀘스트 패널 탭으로 지정된 길잡이 대상 몬스터 kind ("" 이면 길잡이 없음, "*" 아무 몬스터, "boss" 보스)
var quest_guide_kind := ""
## 퀘스트 패널 탭으로 AUTO가 시작되었는지 (보상 수령 시 AUTO 종료 판단용)
var quest_auto_tap := false

## 현재 플레이어가 공격/자동조준/자동사냥/추적 중인 몬스터 (타겟 링 + 상단 타겟 정보용)
var target_monster: Monster = null
var target_t := 0.0

## 수동 공격/스킬 자동 조준 범위 (근거리 / 원거리)
const AIM_RANGE_MELEE := 220.0
const AIM_RANGE_RANGED := 550.0

func setup(p_game, class_id: String, save: Dictionary) -> void:
	game = p_game
	y_sort_enabled = true
	bg = Sprite2D.new()
	bg.texture = load("res://assets/img/field_bg.jpg")
	bg.position = Vector2(960, 540)
	bg.z_index = -100
	bg.z_as_relative = false
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(bg)

	fx = Fx.new()
	add_child(fx)

	player = Player.new()
	player.setup(self, class_id)
	add_child(player)
	if not save.is_empty():
		player.apply_save(save)
		if save.has("pos"):
			player.position = Vector2(float(save["pos"][0]), float(save["pos"][1]))
			player.position.x = clampf(player.position.x, GameData.PLAY_RECT.position.x, GameData.PLAY_RECT.end.x)
			player.position.y = clampf(player.position.y, GameData.PLAY_RECT.position.y + 20.0, GameData.PLAY_RECT.end.y + 20.0)
		auto_hunt = bool(save.get("auto", false))
		boss_kill_bonus = float(player.boss_kills) * 0.3
		# v0.2.0: 퀘스트 상태 이어하기 (v0.1.0/v0.1.1 세이브에는 없는 키라 기본값 0으로 시작)
		quest_idx = clampi(int(save.get("quest_idx", 0)), 0, GameData.QUESTS.size() - 1)
		quest_prog = maxi(0, int(save.get("quest_prog", 0)))
	else:
		player.recalc()
		player.hp = player.max_hp
		player.mp = player.max_mp
		player.position = Vector2(960, 840)
		quest_idx = 0
		quest_prog = 0
	quest_prog = clampi(quest_prog, 0, int(quest_def()["need"]))
	# 이미 장비를 장착 중이면 장비 퀘스트는 즉시 완료 상태
	_quest_refresh_auto(true)

	camera = Camera2D.new()
	add_child(camera)
	camera.position = player.position
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(GameData.WORLD_SIZE.x)
	camera.limit_bottom = int(GameData.WORLD_SIZE.y)
	camera.make_current()

	# 초기 몬스터 배치
	for zi in GameData.SPAWN_ZONES.size():
		var z: Dictionary = GameData.SPAWN_ZONES[zi]
		for i in int(z["max"]):
			_spawn_monster(z)

func _spawn_monster(zone: Dictionary) -> Monster:
	var c: Vector2 = zone["center"]
	var r: float = float(zone["radius"])
	var a := randf() * TAU
	var rr := sqrt(randf()) * r * 0.85
	var p := c + Vector2(cos(a), sin(a) * 0.6) * rr
	var pr: Rect2 = GameData.PLAY_RECT
	p.x = clampf(p.x, pr.position.x + 30.0, pr.end.x - 30.0)
	p.y = clampf(p.y, pr.position.y + 15.0, pr.end.y + 15.0)
	var m := Monster.new()
	m.setup(self, zone["kind"], player.level, p)
	add_child(m)
	months_append(m)
	return m

func months_append(m: Monster) -> void:
	monsters.append(m)

func _count_kind(kind: String) -> int:
	var n := 0
	for m in monsters:
		if is_instance_valid(m) and m.alive and m.kind == kind:
			n += 1
	return n

func _process(delta: float) -> void:
	if game == null or player == null:
		return
	if game.is_paused_by_ui():
		delta = 0.0
	# 지연 액션
	var i := delayed.size() - 1
	while i >= 0:
		var d: Dictionary = delayed[i]
		d["t"] -= delta
		if d["t"] <= 0.0:
			delayed.remove_at(i)
			var o = d["obj"]
			if o != null and is_instance_valid(o):
				o.callv(d["method"], d["args"])
		i -= 1

	if delta > 0.0:
		_tick(delta)

	# 카메라
	camera.position = player.position + Vector2(0, -36)
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
	shake = maxf(0.0, shake - 42.0 * delta)

func _tick(delta: float) -> void:
	player.update(delta)

	# 타겟이 죽었거나 사라졌으면 타겟 링/정보 해제 — 수동 공격 후에는 잠시 유지 후 해제
	if target_monster != null:
		if not is_instance_valid(target_monster) or not target_monster.alive:
			_set_target(null)
		elif auto_hunt and auto_target == target_monster:
			target_t = 2.5
		else:
			target_t -= delta
			if target_t <= 0.0:
				_set_target(null)

	# 대시 스킬 처리
	if dash_t > 0.0:
		dash_t -= delta
		player.position += dash_dir * dash_speed * delta
		var pr: Rect2 = GameData.PLAY_RECT
		player.position.x = clampf(player.position.x, pr.position.x, pr.end.x)
		player.position.y = clampf(player.position.y, pr.position.y + 20.0, pr.end.y + 20.0)
		fx.sparks(player.global_position + Vector2(0, -50), Color(1.0, 0.66, 0.35), 3, 120.0, 5.0, true)
		for m in monsters:
			if is_instance_valid(m) and m.alive and not dash_hit.has(m):
				if m.global_position.distance_to(player.global_position) < 105.0 + m.height * 0.2:
					dash_hit.append(m)
					player_damage(m, 3.0, player.crit, player.global_position + Vector2(0, -50))
					m.apply_stun(0.9)
					m.knock += dash_dir * 360.0
		if dash_t <= 0.0:
			player.input_locked = 0.0
			fx.slash(player.global_position + Vector2(0, -60), dash_dir.angle(), 120.0, 150.0, Color(1.0, 0.7, 0.3), 0.3, 22.0, 260.0)
			add_shake(7.0)

	if player.dead:
		if player.dead_t <= 0.0:
			_respawn_player()
	else:
		if auto_hunt:
			_auto_hunt(delta)
		else:
			player.auto_move = Vector2.ZERO
			if quest_guide_kind != "" or quest_auto_tap:
				# AUTO를 끄면 길잡이 해제
				quest_guide_kind = ""
				quest_auto_tap = false
				_set_target(null)
		# 독 피해
		if player_poison > 0.0:
			player_poison -= delta
			poison_tick -= delta
			if poison_tick <= 0.0:
				poison_tick = 1.0
				var pd: float = maxf(1.0, player.max_hp * 0.02)
				player.hp -= pd
				fx.popup(player.global_position + Vector2(0, -150), "-%d" % int(pd), Color(0.55, 0.95, 0.35), 20)
				if player.hp <= 0.0:
					player.hp = 0.0
					player.dead = true
					player.dead_t = 2.6
					on_player_died()

	combo_t = maxf(0.0, combo_t - delta)

	# 몬스터 업데이트
	var mi := monsters.size() - 1
	while mi >= 0:
		var m = monsters[mi]
		if not is_instance_valid(m) or m.is_queued_for_deletion():
			monsters.remove_at(mi)
		else:
			m.update(delta)
		mi -= 1

	# 투사체 업데이트
	var pi := projectiles.size() - 1
	while pi >= 0:
		var p = projectiles[pi]
		if not is_instance_valid(p) or p.dead or p.is_queued_for_deletion():
			projectiles.remove_at(pi)
		else:
			p.update(delta)
		pi -= 1

	# 전리품 업데이트
	for l in loots.duplicate():
		if is_instance_valid(l):
			l.update(delta)

	# 불기둥 지대
	var fi := fire_field.size() - 1
	while fi >= 0:
		var f: Dictionary = fire_field[fi]
		f["t"] += delta
		f["next"] -= delta
		if f["next"] <= 0.0 and int(f["pulses"]) > 0:
			f["next"] = 0.55
			f["pulses"] = int(f["pulses"]) - 1
			_fire_pulse(f)
		if int(f["pulses"]) <= 0 and f["next"] <= -0.2:
			fire_field.remove_at(fi)
		fi -= 1

	# 구역별 리스폰
	for zi in GameData.SPAWN_ZONES.size():
		var z: Dictionary = GameData.SPAWN_ZONES[zi]
		if _count_kind(z["kind"]) < int(z["max"]):
			_spawn_timers[zi] = _spawn_timers.get(zi, 0.0) - delta
			if _spawn_timers[zi] <= 0.0:
				_spawn_timers[zi] = randf_range(1.6, 3.2)
				_spawn_monster(z)
		else:
			_spawn_timers[zi] = 1.2

	# 보스 등장
	if boss_alive and (boss == null or not is_instance_valid(boss) or not boss.alive):
		boss_alive = false
	boss_cd = maxf(0.0, boss_cd - delta)
	boss_timer += delta
	if not boss_alive and boss_cd <= 0.0 and not player.dead:
		if kills_for_boss >= 18 or boss_timer >= 75.0:
			_spawn_boss()
	if not boss_alive:
		pass

	# 자동 저장
	save_t += delta
	if save_t >= 8.0:
		save_t = 0.0
		save_game()

var _spawn_timers := {}

func _respawn_player() -> void:
	player.dead = false
	player.hp = player.max_hp * 0.6
	player.mp = player.max_mp * 0.5
	player.invuln = 2.0
	player.position = Vector2(960, 840)
	player.sprite.rotation = 0.0
	fx.ring(player.global_position, 70.0, Ui.GOLD, 0.5, 5.0)

func _spawn_boss() -> void:
	boss_alive = true
	kills_for_boss = 0
	boss_timer = 0.0
	boss_cd = 30.0
	var m := Monster.new()
	m.setup(self, "boss", player.level, Vector2(960, 640), 1.0 + boss_kill_bonus)
	add_child(m)
	monsters.append(m)
	boss = m
	fx.ring(m.global_position + Vector2(0, -100), 90.0, Color(0.9, 0.2, 0.15), 0.8, 10.0, 220.0)
	fx.glow(m.global_position + Vector2(0, -100), 160.0, Color(0.85, 0.15, 0.1), 0.7)
	fx.popup(m.global_position + Vector2(0, -340), "혈마거인 강림!", Color(1.0, 0.45, 0.35), 34, true)
	add_shake(13.0)
	Sfx.play("boss_roar", 0.0)
	if hud != null:
		hud.toast("필드 보스 [혈마거인]이 강림했습니다! 상단 체력바를 확인하세요")

func _fire_pulse(f: Dictionary) -> void:
	var c: Vector2 = f["center"]
	var rad: float = f["radius"]
	fx.glow(c + Vector2(0, -20), rad, Color(1.0, 0.45, 0.12), 0.55)
	fx.ring(c, rad * 0.4, Color(1.0, 0.55, 0.15), 0.5, 9.0, 150.0)
	for k in 6:
		var a := randf() * TAU
		var r := randf() * rad * 0.8
		fx.pillar(c + Vector2(cos(a) * r, sin(a) * r * 0.55), randf_range(34.0, 60.0), Color(1.0, 0.5, 0.12), 0.45)
	for m in monsters:
		if is_instance_valid(m) and m.alive:
			var mc: Vector2 = m.global_position
			if mc.distance_to(c) < rad + m.height * 0.15:
				player_damage(m, 1.1, player.crit, c)
	add_shake(5.0)
	Sfx.play("fire", -4.0, 0.8)

# ---------------- 전투 ----------------

func add_shake(v: float) -> void:
	shake = maxf(shake, v)

func _later(t: float, obj, method: String, args: Array) -> void:
	delayed.append({"t": t, "obj": obj, "method": method, "args": args})

func player_damage(m: Monster, mult: float, crit_chance: float, from_pos: Vector2) -> int:
	if m == null or not is_instance_valid(m) or not m.alive:
		return 0
	var is_crit: bool = randf() < crit_chance
	var base: float = player.atk * mult
	if is_crit:
		base *= 1.6
	var dmg: float = maxf(1.0, base - m.defense * 0.75)
	dmg *= randf_range(0.93, 1.07)
	var final := int(round(dmg))
	m.take_damage(float(final), is_crit, from_pos, 90.0 if m.is_boss else 150.0, 0.0)
	var hit_pos := Vector2(m.global_position.x, m.global_position.y - m.height * 0.5)
	if is_crit:
		fx.popup(m.global_position + Vector2(0, -m.height - 8), str(final) + "!", Color(1.0, 0.78, 0.22), 36, true)
		fx.sparks(hit_pos, Color(1.0, 0.85, 0.4), 10, 280.0, 5.0, true)
		add_shake(4.5)
		Sfx.play("crit", -3.0, randf_range(0.94, 1.08))
	else:
		fx.popup(m.global_position + Vector2(0, -m.height - 6), str(final), Color(1.0, 0.98, 0.92), 25, false)
		fx.sparks(hit_pos, Color(1.0, 0.95, 0.85), 5, 180.0, 3.5, false)
		Sfx.play("hit", -7.0, randf_range(0.9, 1.15))
	return final

func damage_player(dmg: float, from_pos: Vector2) -> void:
	if player.dead:
		return
	player.take_damage(dmg)
	player.last_hurt_time = player.time_alive

func apply_poison() -> void:
	player_poison = 3.5
	if poison_tick <= 0.0:
		poison_tick = 0.8

func _cone_hits(origin: Vector2, dir: Vector2, radius: float, arc_deg: float) -> Array:
	var out: Array = []
	var base_ang := dir.angle()
	for m in monsters:
		if not is_instance_valid(m) or not m.alive:
			continue
		var rel: Vector2 = (m.global_position + Vector2(0, -m.height * 0.35)) - origin
		var d: float = rel.length()
		if d > radius + m.height * 0.22:
			continue
		if d < 55.0 or absf(angle_difference(base_ang, rel.angle())) <= deg_to_rad(arc_deg * 0.5 + 10.0):
			out.append(m)
	return out

func _nearest_monsters(from: Vector2, count: int, max_dist: float) -> Array:
	var arr: Array = []
	for m in monsters:
		if is_instance_valid(m) and m.alive:
			var d: float = m.global_position.distance_to(from)
			if d <= max_dist:
				arr.append({"m": m, "d": d})
	arr.sort_custom(func(a, b): return a["d"] < b["d"])
	var out: Array = []
	for i in mini(count, arr.size()):
		out.append(arr[i]["m"])
	return out

## 자동 조준: aim_range 안의 가장 가까운 살아 있는 몬스터 방향. 범위 안에 적이 없으면 ZERO.
func _auto_aim_dir(aim_range: float) -> Vector2:
	if aim_range <= 0.0 or player == null:
		return Vector2.ZERO
	var near: Array = _nearest_monsters(player.global_position, 1, aim_range)
	if near.is_empty():
		return Vector2.ZERO
	var d: Vector2 = near[0].global_position - player.global_position
	if d.length() < 1.0:
		return Vector2.ZERO
	return d.normalized()

## 범위 안의 가장 가까운 살아 있는 몬스터 1마리 (없으면 null)
func _nearest_monster(from: Vector2, max_dist: float) -> Monster:
	var near: Array = _nearest_monsters(from, 1, max_dist)
	if near.is_empty():
		return null
	return near[0]

## 타겟 변경 — 이전 타겟의 링을 끄고 새 타겟에 붉은 타겟 링을 켠다.
func _set_target(m: Monster) -> void:
	if target_monster != null and is_instance_valid(target_monster) and target_monster != m:
		target_monster.show_ring = false
	if m != null and is_instance_valid(m) and m.alive:
		if target_monster != m:
			target_monster = m
			m.show_ring = true
		target_t = 2.5
	else:
		target_monster = null
		target_t = 0.0

func do_basic_attack(dir: Vector2) -> void:
	if player.dead or player.atk_cd > 0.0 or dash_t > 0.0:
		return
	var c: Dictionary = player.cdef
	# 수동 발동 시 사거리 안에 적이 있으면 가장 가까운 적을 자동 조준한다. 없으면 기존 방향 유지.
	if not auto_hunt:
		var aim_range: float = AIM_RANGE_MELEE
		if c["atk_kind"] == "ranged":
			aim_range = maxf(AIM_RANGE_RANGED, float(c["atk_range"]))
		var near_m: Monster = _nearest_monster(player.global_position, aim_range)
		if near_m != null:
			var auto_dir: Vector2 = _auto_aim_dir(aim_range)
			if auto_dir != Vector2.ZERO:
				dir = auto_dir
			_set_target(near_m)
	if dir.length() < 0.01:
		dir = Vector2(player.facing, 0)
	dir = dir.normalized()
	player.face_toward(dir)
	player.atk_cd = c["atk_cd"]
	player.attack_anim = 0.2
	var origin: Vector2 = player.global_position + Vector2(0, -55)
	if c["atk_kind"] == "melee":
		if combo_t > 0.0:
			combo_count = (combo_count + 1) % 3
		else:
			combo_count = 0
		combo_t = 0.85
		var mult: float = c["atk_mult"] * [1.0, 1.0, 1.4][combo_count]
		var col := Color(1.0, 0.85, 0.6) if combo_count == 2 else Color(1.0, 0.95, 0.85)
		fx.slash(origin, dir.angle(), 100.0, 120.0, col, 0.2, 18.0 if combo_count == 2 else 13.0, 170.0)
		Sfx.play("swing", -5.0, 1.0 + combo_count * 0.12)
		for m in _cone_hits(origin, dir, float(c["atk_range"]), 118.0):
			player_damage(m, mult, player.crit, player.global_position)
		if combo_count == 2:
			add_shake(3.5)
			player.position += dir * 10.0
	else:
		var p := Projectile.new()
		p.world = self
		p.style = "bolt"
		p.dir = dir
		p.speed = 760.0
		p.life = float(c["atk_range"]) / 760.0
		p.mult = c["atk_mult"]
		p.radius = 11.0
		p.crit_chance = player.crit
		p.color = Color(0.72, 0.5, 1.0) if player.class_id == "sulsa" else Color(1.0, 0.88, 0.45)
		p.source = "basic"
		p.position = player.global_position + Vector2(0, -70) + dir * 34.0
		add_child(p)
		projectiles.append(p)
		Sfx.play("swing", -9.0, 1.35)

func cast_skill(idx: int, dir: Vector2) -> bool:
	if player.dead or idx < 0 or idx >= 3 or dash_t > 0.0:
		return false
	if player.skill_cd[idx] > 0.0:
		return false
	var s: Dictionary = player.cdef["skills"][idx]
	if player.mp < float(s["mp"]):
		if hud != null and not auto_hunt:
			hud.toast("마나가 부족합니다")
			Sfx.play("click", -8.0)
		return false
	player.mp -= float(s["mp"])
	player.skill_cd[idx] = float(s["cd"])
	var kind: String = s["kind"]
	# 수동 발동 시 스킬 성격에 맞는 범위 안의 가장 가까운 적을 자동 조준 (없으면 기존 방향)
	if not auto_hunt:
		var aim_range := 0.0
		match kind:
			"melee_multi":
				aim_range = AIM_RANGE_MELEE
			"dash":
				aim_range = maxf(AIM_RANGE_MELEE, float(s.get("range", 0.0)))
			"proj_aoe", "multi_proj", "wave", "chain_strike":
				aim_range = AIM_RANGE_RANGED
		if aim_range > 0.0:
			var near_m: Monster = _nearest_monster(player.global_position, aim_range)
			if near_m != null:
				var auto_dir: Vector2 = _auto_aim_dir(aim_range)
				if auto_dir != Vector2.ZERO:
					dir = auto_dir
				_set_target(near_m)
	if dir.length() < 0.01:
		dir = Vector2(player.facing, 0)
	dir = dir.normalized()
	player.face_toward(dir)
	var origin: Vector2 = player.global_position
	match kind:
		"heal":
			var amt: float = player.max_hp * float(s["pct"])
			player.hp = minf(player.max_hp, player.hp + amt)
			player.potion_anim = 0.4
			fx.ring(origin + Vector2(0, -40), 70.0, Color(0.4, 1.0, 0.6), 0.6, 7.0, 90.0)
			fx.glow(origin + Vector2(0, -60), 80.0, Color(0.35, 1.0, 0.55), 0.6)
			fx.popup(origin + Vector2(0, -160), "+%d" % int(amt), Ui.GREEN, 30)
			fx.sparks(origin + Vector2(0, -60), Color(0.5, 1.0, 0.65), 14, 160.0, 4.0)
			Sfx.play("heal", -1.0)
		"melee_multi":
			player.attack_anim = 0.38
			var hits: int = int(s["hits"])
			for h in hits:
				_later(0.02 + h * 0.11, self, "_slash3_hit", [dir, s, h])
			Sfx.play("swing", -3.0, 0.9)
		"aoe_self":
			player.attack_anim = 0.3
			var rad: float = float(s["radius"])
			var near_aoe: Monster = _nearest_monster(origin, rad + 40.0)
			if near_aoe != null:
				_set_target(near_aoe)
			fx.slash(origin + Vector2(0, -55), 0.0, rad * 0.8, 360.0, Color(1.0, 0.75, 0.35), 0.3, 22.0, 220.0)
			fx.ring(origin + Vector2(0, -40), rad * 0.35, Color(1.0, 0.6, 0.3), 0.4, 10.0, 140.0)
			add_shake(6.0)
			Sfx.play("swing", -1.0, 0.6)
			Sfx.play("hit", -2.0, 0.7)
			for m in monsters:
				if is_instance_valid(m) and m.alive:
					var mc: Vector2 = m.global_position
					if mc.distance_to(origin) <= rad + m.height * 0.18:
						player_damage(m, float(s["mult"]), player.crit, origin)
						if not m.is_boss:
							m.knock += (mc - origin).normalized() * 300.0
		"dash":
			var dist: float = float(s["range"])
			var pr: Rect2 = GameData.PLAY_RECT
			var endp: Vector2 = origin + dir * dist
			endp.x = clampf(endp.x, pr.position.x, pr.end.x)
			endp.y = clampf(endp.y, pr.position.y + 20.0, pr.end.y + 20.0)
			var real_dist: float = origin.distance_to(endp)
			dash_dir = dir
			dash_t = maxf(0.08, real_dist / dash_speed)
			dash_hit.clear()
			player.input_locked = dash_t + 0.05
			player.auto_move = Vector2.ZERO
			fx.slash(origin + Vector2(0, -55), dir.angle(), 90.0, 100.0, Color(1.0, 0.7, 0.3), 0.3, 22.0, 240.0)
			Sfx.play("dash", -1.0)
		"proj_aoe":
			var p := Projectile.new()
			p.world = self
			p.style = "fireball"
			p.dir = dir
			p.speed = float(s["speed"])
			p.life = float(s["range"]) / p.speed
			p.mult = float(s["mult"])
			p.radius = 20.0
			p.aoe_radius = float(s["radius"])
			p.crit_chance = player.crit
			p.color = Color(1.0, 0.55, 0.15)
			p.source = "skill"
			p.position = origin + Vector2(0, -70) + dir * 36.0
			add_child(p)
			projectiles.append(p)
			Sfx.play("fire", -4.0)
		"chain_strike":
			var targets: Array = _nearest_monsters(origin, int(s["count"]), float(s["range"]))
			if targets.is_empty():
				player.mp += float(s["mp"])
				player.skill_cd[idx] = 0.5
				if hud != null and not auto_hunt:
					hud.toast("낙뢰를 내릴 적이 없습니다")
				return false
			_set_target(targets[0])
			Sfx.play("lightning", -1.0)
			if hud != null:
				hud.flash_screen(Color(0.75, 0.65, 1.0, 0.45), 0.22)
			for ti in targets.size():
				_later(0.03 + ti * 0.09, self, "_chain_hit", [targets[ti], s])
		"field":
			var cpos: Vector2 = player.global_position
			var pr2: Rect2 = GameData.PLAY_RECT
			cpos.x = clampf(cpos.x, pr2.position.x + 120.0, pr2.end.x - 120.0)
			cpos.y = clampf(cpos.y, pr2.position.y + 80.0, pr2.end.y)
			fire_field.append({"center": cpos, "radius": float(s["radius"]), "t": 0.0, "pulses": int(s["pulses"]), "next": 0.0})
			var near_field: Monster = _nearest_monster(player.global_position, float(s["radius"]))
			if near_field != null:
				_set_target(near_field)
			fx.telegraph(cpos, float(s["radius"]), Color(1.0, 0.45, 0.12), 0.5)
			Sfx.play("fire", 0.0, 0.65)
			add_shake(8.0)
			if hud != null:
				hud.flash_screen(Color(1.0, 0.55, 0.2, 0.35), 0.25)
		"multi_proj":
			var cnt: int = int(s["count"])
			var targets2: Array = _nearest_monsters(origin + Vector2(0, -50), cnt, float(s["range"]) + 120.0)
			if targets2.size() > 0:
				_set_target(targets2[0])
			var base_ang := dir.angle()
			for k in cnt:
				var p2 := Projectile.new()
				p2.world = self
				p2.style = "talisman"
				var a2: float = base_ang + deg_to_rad(lerpf(-18.0, 18.0, float(k) / maxf(1.0, float(cnt - 1))))
				p2.dir = Vector2.from_angle(a2)
				if k < targets2.size():
					p2.target = targets2[k]
					p2.homing = true
				elif targets2.size() > 0:
					p2.target = targets2[k % targets2.size()]
					p2.homing = true
				p2.speed = float(s["speed"])
				p2.life = float(s["range"]) / p2.speed
				p2.mult = float(s["mult"])
				p2.radius = 15.0
				p2.crit_chance = player.crit
				p2.color = Color(1.0, 0.85, 0.35)
				p2.source = "skill"
				p2.position = origin + Vector2(0, -70) + Vector2.from_angle(a2) * 30.0
				add_child(p2)
				projectiles.append(p2)
			Sfx.play("talisman", -2.0)
		"wave":
			var p3 := Projectile.new()
			p3.world = self
			p3.style = "wave"
			p3.dir = dir
			p3.speed = 760.0
			p3.width = float(s["width"])
			p3.life = float(s["range"]) / p3.speed
			p3.mult = float(s["mult"])
			p3.radius = 40.0
			p3.pierce = 99
			p3.crit_chance = player.crit
			p3.color = Color(0.35, 0.95, 0.9)
			p3.source = "skill"
			p3.position = origin + Vector2(0, -60) + dir * 46.0
			add_child(p3)
			projectiles.append(p3)
			player.attack_anim = 0.3
			Sfx.play("talisman", -1.0, 0.55)
			add_shake(3.0)
	return true

func _slash3_hit(dir: Vector2, s: Dictionary, h: int) -> void:
	if player.dead:
		return
	# 각 타격마다 가장 가까운 적 쪽으로 살짝 보정
	var near: Array = _nearest_monsters(player.global_position, 1, 260.0)
	if near.size() > 0:
		var nd: Vector2 = (near[0].global_position - player.global_position)
		if nd.length() > 1.0:
			dir = nd.normalized()
			if absf(dir.x) > 0.15:
				player.facing = 1 if dir.x > 0.0 else -1
	player.aim = dir
	var origin: Vector2 = player.global_position + Vector2(0, -55)
	var side := 1.0 if h % 2 == 0 else -1.0
	fx.slash(origin, dir.angle() + 0.22 * side, 104.0 + h * 14.0, 125.0, Color(1.0, 0.55 + h * 0.14, 0.35 + h * 0.15), 0.22, 18.0, 190.0)
	player.position += dir * 16.0
	Sfx.play("swing", -6.0, 1.0 + h * 0.15)
	for m in _cone_hits(origin, dir, float(s["range"]) + h * 12.0, float(s["arc"])):
		player_damage(m, float(s["mult"]), player.crit, player.global_position)
	if h == 2:
		add_shake(5.0)

func _chain_hit(m, s: Dictionary) -> void:
	if m == null or not is_instance_valid(m) or not m.alive:
		return
	var top: Vector2 = m.global_position + Vector2(randf_range(-30.0, 30.0), -420.0)
	var hitp: Vector2 = m.global_position + Vector2(0, -m.height * 0.45)
	fx.lightning(top, hitp, Color(0.82, 0.72, 1.0), 0.32)
	fx.sparks(hitp, Color(0.9, 0.85, 1.0), 10, 300.0, 4.5, true)
	fx.ring(hitp, 24.0, Color(0.8, 0.7, 1.0), 0.3, 5.0, 60.0)
	add_shake(4.0)
	player_damage(m, float(s["mult"]), player.crit, hitp)

# ---------------- 자동사냥 ----------------

func _auto_hunt(delta: float) -> void:
	player.auto_move = Vector2.ZERO
	if player.dead:
		return
	# 물약 자동 복용
	if player.hp < player.max_hp * 0.4 and player.hp_pot > 0:
		player.use_hp_potion()
	if player.mp < player.max_mp * 0.22 and player.mp_pot > 0:
		player.use_mp_potion()

	auto_think -= delta
	if auto_think <= 0.0:
		auto_think = 0.12
		auto_target = _pick_auto_target()
		_set_target(auto_target)

	var t: Monster = auto_target
	if t != null and (not is_instance_valid(t) or not t.alive):
		t = null
		auto_target = null
		_set_target(null)

	if dash_t > 0.0:
		return

	if t == null:
		# 적이 없으면 다음 구역으로 이동
		auto_roam_t -= delta
		if auto_roam_t <= 0.0 or auto_roam_target == Vector2.ZERO:
			auto_roam_t = 2.2
			auto_roam_target = _pick_roam_point()
		var dr: Vector2 = auto_roam_target - player.global_position
		if dr.length() > 24.0:
			player.auto_move = dr.normalized() * 0.9
		return

	var tp: Vector2 = t.global_position
	var d: Vector2 = tp - player.global_position
	var dist: float = d.length()
	var dirn: Vector2 = d / maxf(dist, 0.001)
	player.aim = dirn
	if absf(dirn.x) > 0.1:
		player.facing = 1 if dirn.x > 0.0 else -1

	# 스킬 자동 사용
	_auto_use_skills(t, dist, dirn)

	# 이동 / 기본 공격
	var reach: float = float(player.cdef["atk_range"]) - 26.0
	if player.cdef["atk_kind"] == "melee":
		reach = 104.0
	if dist > reach:
		player.auto_move = dirn
		# 끼임 방지
		auto_stuck_t += delta
		if auto_stuck_t > 1.2:
			if player.global_position.distance_to(auto_last_pos) < 12.0:
				player.auto_move = Vector2(-dirn.y, dirn.x) * 0.9
				auto_roam_t = 0.0
			auto_last_pos = player.global_position
			auto_stuck_t = 0.0
	else:
		player.auto_move = Vector2.ZERO
		if player.atk_cd <= 0.0:
			do_basic_attack(dirn)

func _pick_auto_target() -> Monster:
	var best: Monster = null
	var best_score := 1e9
	var ppos: Vector2 = player.global_position
	# 길잡이 퀘스트 진행 중에는 목표 종류의 몬스터만 우선 추적한다. ("*" 나 "boss" 는 전체 대상)
	var want: String = quest_guide_kind
	var filter_kind: bool = want != "" and want != "*" and want != "boss"
	for m in monsters:
		if not is_instance_valid(m) or not m.alive:
			continue
		if filter_kind and m.kind != want:
			continue
		var d: float = m.global_position.distance_to(ppos)
		var score: float = d
		if m.is_boss:
			score *= 0.6
		if score < best_score:
			best_score = score
			best = m
	return best

func _pick_roam_point() -> Vector2:
	if quest_guide_kind != "":
		var gc: Vector2 = _guide_roam_center()
		if gc != Vector2.INF:
			return gc + Vector2(randf_range(-36.0, 36.0), randf_range(-22.0, 22.0))
	var alive_zones: Array = []
	for z in GameData.SPAWN_ZONES:
		var c: Vector2 = z["center"]
		if c.distance_to(player.global_position) > 120.0:
			alive_zones.append(c)
	if alive_zones.size() > 0 and randf() < 0.85:
		var c2: Vector2 = alive_zones[randi() % alive_zones.size()]
		return c2 + Vector2(randf_range(-60.0, 60.0), randf_range(-40.0, 40.0))
	var r: Rect2 = GameData.PLAY_RECT
	return Vector2(randf_range(r.position.x + 80.0, r.end.x - 80.0), randf_range(r.position.y + 60.0, r.end.y))

func _auto_use_skills(t: Monster, dist: float, dirn: Vector2) -> void:
	var skills: Array = player.cdef["skills"]
	for i in 3:
		if player.skill_cd[i] > 0.0:
			continue
		var s: Dictionary = skills[i]
		if player.mp < float(s["mp"]):
			continue
		var kind: String = s["kind"]
		var ok := false
		match kind:
			"heal":
				ok = player.hp < player.max_hp * 0.62
			"melee_multi":
				ok = dist < 135.0
			"aoe_self":
				ok = dist < 150.0
			"dash":
				ok = dist > 120.0 and dist < 330.0
			"proj_aoe", "multi_proj":
				ok = dist < 400.0
			"chain_strike":
				ok = dist < 470.0
			"field":
				ok = dist < 230.0
			"wave":
				ok = dist > 70.0 and dist < 390.0
		if ok:
			cast_skill(i, dirn)

# ---------------- 처치 / 드랍 ----------------

func on_monster_killed(m: Monster) -> void:
	var pos: Vector2 = m.global_position
	if target_monster == m:
		_set_target(null)
	_quest_on_kill(m)
	var cx: Vector2 = pos + Vector2(0, -m.height * 0.45)
	Sfx.play("death", -3.0, 1.0 if not m.is_boss else 0.6)
	fx.sparks(cx, Color(1.0, 0.75, 0.4), 12 if not m.is_boss else 30, 260.0 if not m.is_boss else 460.0, 4.5, true)
	fx.glow(cx, m.height * 0.55, Color(1.0, 0.6, 0.3), 0.35)
	if m.is_boss:
		player.boss_kills += 1
		boss_alive = false
		boss = null
		boss_kill_bonus = float(player.boss_kills) * 0.3
		kills_for_boss = 0
		boss_timer = 0.0
		boss_cd = 35.0
		add_shake(16.0)
		fx.ring(cx, 100.0, Color(1.0, 0.5, 0.3), 0.8, 12.0, 260.0)
		fx.popup(pos + Vector2(0, -m.height - 20), "혈마거인 처치!", Color(1.0, 0.8, 0.3), 34, true)
		if hud != null:
			hud.toast("혈마거인 처치! 보스 전리품이 쏟아집니다!")
			hud.flash_screen(Color(1.0, 0.85, 0.5, 0.5), 0.35)
	else:
		player.kills += 1
		kills_for_boss += 1

	# 경험치
	player.gain_exp(m.exp_val)
	fx.popup(pos + Vector2(0, -m.height - 34), "EXP +%d" % int(m.exp_val), Color(0.62, 0.86, 1.0), 19)

	# 금화
	var total_gold: int = randi_range(m.gold_min, m.gold_max)
	if m.is_boss:
		total_gold = int(total_gold * 1.0)
		var piles: int = 5
		for k in piles:
			_spawn_loot("gold", pos, int(total_gold / piles), {})
	else:
		var piles2: int = 1 if total_gold < 14 else 2
		for k in piles2:
			_spawn_loot("gold", pos, int(total_gold / piles2), {})

	# 물약
	if m.is_boss:
		_spawn_loot("hp", pos, 2, {})
		_spawn_loot("mp", pos, 2, {})
	else:
		if randf() < 0.20:
			_spawn_loot("hp", pos, 1, {})
		if randf() < 0.14:
			_spawn_loot("mp", pos, 1, {})

	# 장비
	if m.is_boss:
		for k in 3:
			_spawn_loot("item", pos, 0, GameData.roll_item(player.level + 1, 0.32))
		var slot_names := ["weapon", "armor", "ring"]
		var ensured: Dictionary = GameData.make_item(slot_names[randi() % 3], 2 + (1 if randf() < 0.35 else 0), player.level + 2)
		_spawn_loot("item", pos, 0, ensured)
	else:
		if randf() < 0.30:
			_spawn_loot("item", pos, 0, GameData.roll_item(player.level, 0.0))

func _spawn_loot(kind: String, pos: Vector2, amount: int, item: Dictionary) -> void:
	var l := Loot.new()
	add_child(l)
	l.setup(self, kind, pos + Vector2(randf_range(-16.0, 16.0), randf_range(-8.0, 8.0)), amount, item)
	loots.append(l)

func pickup_loot(l: Loot) -> void:
	loots.erase(l)
	match l.kind:
		"gold":
			player.gold += l.amount
			Sfx.play("coin", -6.0, randf_range(0.95, 1.1))
		"hp":
			player.hp_pot += l.amount
			Sfx.play("potion", -5.0)
			if hud != null:
				hud.toast("체력 물약 +%d" % l.amount)
		"mp":
			player.mp_pot += l.amount
			Sfx.play("potion", -5.0, 1.1)
			if hud != null:
				hud.toast("마나 물약 +%d" % l.amount)
		"item":
			give_item(l.item)

func give_item(item: Dictionary) -> void:
	if player.inventory.size() >= 40:
		player.gold += int(item.get("price", 10))
		if hud != null:
			hud.toast("가방이 가득 차 [%s] %s 자동 판매 (+%s G)" % [GameData.RARITY_NAMES[int(item["rarity"])], item["name"], Ui.fmt(int(item.get("price", 10)))])
		Sfx.play("coin", -4.0)
		return
	player.inventory.append(item)
	var better: bool = _item_is_upgrade(item)
	if hud != null:
		var txt: String = "획득: [%s] %s" % [GameData.RARITY_NAMES[int(item["rarity"])], item["name"]]
		if better:
			txt += "  ▲전투력 상승!"
			hud.bag_pulse = 1.0
		hud.toast(txt, GameData.RARITY_COLORS[int(item["rarity"])])
	Sfx.play("click", -5.0, 1.3)

func _item_is_upgrade(item: Dictionary) -> bool:
	var slot: String = item["slot"]
	var cur = player.equipped.get(slot, null)
	var cur_power: float = GameData.item_power(cur) if cur != null else 0.0
	return GameData.item_power(item) > cur_power

## 슬롯별로 현재 장착보다 전투력이 높은 보유 장비가 있는 슬롯 수 (0이면 최적 장착 불필요)
func count_optimizable_slots() -> int:
	var n := 0
	for slot in ["weapon", "armor", "ring"]:
		var cur = player.equipped.get(slot, null)
		var cur_p: float = GameData.item_power(cur) if cur != null else 0.0
		for it in player.inventory:
			if it["slot"] == slot and GameData.item_power(it) > cur_p + 0.5:
				n += 1
				break
	return n

## 슬롯(무기/갑옷/반지)별로 보유 장비 중 전투력이 가장 높은 아이템을 찾아 한 번에 장착한다.
## 장착한 개수를 반환 (0이면 이미 최고 장비 장착 중).
func optimize_equip() -> int:
	var equipped_n := 0
	for _pass in 4:
		var any := false
		for slot in ["weapon", "armor", "ring"]:
			var cur = player.equipped.get(slot, null)
			var best_p: float = GameData.item_power(cur) if cur != null else 0.0
			var best_idx := -1
			for i in player.inventory.size():
				var it: Dictionary = player.inventory[i]
				if it["slot"] != slot:
					continue
				var pw: float = GameData.item_power(it)
				if pw > best_p + 0.5:
					best_p = pw
					best_idx = i
			if best_idx >= 0:
				equip_from_inventory(best_idx)
				equipped_n += 1
				any = true
		if not any:
			break
	if hud != null:
		if equipped_n > 0:
			hud.toast("최적 장착 완료 — %d개 슬롯을 더 강한 장비로 교체했습니다" % equipped_n, Ui.GOLD)
		else:
			hud.toast("이미 최고 전투력 장비를 장착 중입니다")
	return equipped_n

func on_level_up(_ups: int) -> void:
	var pos: Vector2 = player.global_position
	fx.ring(pos + Vector2(0, -40), 60.0, Ui.GOLD, 0.8, 8.0, 130.0)
	fx.glow(pos + Vector2(0, -60), 100.0, Color(1.0, 0.85, 0.4), 0.7)
	fx.sparks(pos + Vector2(0, -70), Color(1.0, 0.9, 0.5), 20, 260.0, 5.0, true)
	fx.popup(pos + Vector2(0, -175), "LEVEL UP!  Lv.%d" % player.level, Ui.GOLD, 36, true)
	Sfx.play("levelup", 0.0)
	add_shake(5.0)
	if hud != null:
		hud.toast("레벨 업! Lv.%d — 스탯 상승 및 체력·마나 완전 회복" % player.level, Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.9, 0.5, 0.35), 0.3)

func on_player_died() -> void:
	Sfx.play("death", 0.0, 0.7)
	add_shake(10.0)
	if hud != null:
		hud.toast("쓰러졌습니다... 잠시 후 성채 중앙에서 다시 일어납니다")
		hud.damage_vignette()

# ---------------- 인벤토리 동작 ----------------

func equip_from_inventory(index: int) -> bool:
	if index < 0 or index >= player.inventory.size():
		return false
	var it: Dictionary = player.inventory[index]
	var slot: String = it["slot"]
	var old = player.equipped.get(slot, null)
	player.equipped[slot] = it
	player.inventory.remove_at(index)
	if old != null:
		player.inventory.append(old)
	player.recalc()
	Sfx.play("click", -2.0, 1.1)
	if hud != null:
		hud.toast("[%s] %s 장착!" % [GameData.RARITY_NAMES[int(it["rarity"])], it["name"]], GameData.RARITY_COLORS[int(it["rarity"])])
	_quest_on_equip()
	save_game()
	return true

func unequip_slot(slot: String) -> void:
	var old = player.equipped.get(slot, null)
	if old == null:
		return
	if player.inventory.size() >= 40:
		if hud != null:
			hud.toast("가방이 가득 차 해제할 수 없습니다")
		return
	player.equipped[slot] = null
	player.inventory.append(old)
	player.recalc()
	Sfx.play("click", -2.0, 0.9)
	save_game()

func sell_all() -> int:
	var total := 0
	for it in player.inventory:
		total += int(it.get("price", 0))
	player.inventory.clear()
	player.gold += total
	if total > 0:
		Sfx.play("coin", 0.0)
		if hud != null:
			hud.toast("가방의 장비를 모두 판매했습니다 (+%s G)" % Ui.fmt(total), Ui.GOLD)
	else:
		if hud != null:
			hud.toast("판매할 장비가 없습니다")
	save_game()
	return total

func sell_index(index: int) -> void:
	if index < 0 or index >= player.inventory.size():
		return
	var it: Dictionary = player.inventory[index]
	player.inventory.remove_at(index)
	player.gold += int(it.get("price", 0))
	Sfx.play("coin", -4.0)
	if hud != null:
		hud.toast("[%s] 판매 (+%s G)" % [it["name"], Ui.fmt(int(it.get("price", 0)))])
	save_game()

# ---------------- 가이드 퀘스트 ----------------

func quest_def() -> Dictionary:
	return GameData.QUESTS[clampi(quest_idx, 0, GameData.QUESTS.size() - 1)]

func quest_is_done() -> bool:
	return quest_prog >= int(quest_def()["need"])

func _has_any_equipped() -> bool:
	for s in ["weapon", "armor", "ring"]:
		if player.equipped.get(s, null) != null:
			return true
	return false

## 퀘스트 진입/로드 시 자동 판정 (장비 퀘스트: 이미 장착 중이면 즉시 완료)
func _quest_refresh_auto(silent: bool = false) -> void:
	var q: Dictionary = quest_def()
	if q["type"] == "equip" and quest_prog < int(q["need"]) and _has_any_equipped():
		quest_prog = int(q["need"])
		if not silent:
			_quest_completed_notify()

func _quest_completed_notify() -> void:
	var q: Dictionary = quest_def()
	if hud != null:
		hud.toast("퀘스트 목표 달성! [%s] — 퀘스트 패널을 탭해 보상을 받으세요" % q["title"], Ui.GOLD)
		hud.quest_done_pulse = 1.0
	Sfx.play("click", -2.0, 1.4)

func _quest_on_kill(m: Monster) -> void:
	var q: Dictionary = quest_def()
	if q["type"] != "kill" or quest_is_done():
		return
	var tgt: String = str(q["target"])
	if tgt != "*" and tgt != m.kind:
		return
	quest_prog = mini(int(q["need"]), quest_prog + 1)
	if quest_is_done():
		_quest_completed_notify()

func _quest_on_equip() -> void:
	var q: Dictionary = quest_def()
	if q["type"] == "equip" and not quest_is_done() and _has_any_equipped():
		quest_prog = int(q["need"])
		_quest_completed_notify()

## 목표 달성된 퀘스트 보상을 수령하고 다음 단계로 진행한다.
func claim_quest_reward() -> bool:
	if not quest_is_done():
		return false
	var q: Dictionary = quest_def()
	var lvl_now: int = player.level
	var reward_parts: Array = []
	var gold_amt: int = int(q.get("gold", 0))
	if gold_amt > 0:
		player.gold += gold_amt
		reward_parts.append("%s G" % Ui.fmt(gold_amt))
	var hp_amt: int = int(q.get("hp_pot", 0))
	if hp_amt > 0:
		player.hp_pot += hp_amt
		reward_parts.append("체력 물약 %d개" % hp_amt)
	var mp_amt: int = int(q.get("mp_pot", 0))
	if mp_amt > 0:
		player.mp_pot += mp_amt
		reward_parts.append("마나 물약 %d개" % mp_amt)
	for it_def in q.get("items", []):
		var ilvl: int = maxi(int(it_def.get("ilvl", 1)), lvl_now)
		var item: Dictionary = GameData.make_item(str(it_def["slot"]), int(it_def["rarity"]), ilvl)
		give_item(item)
		reward_parts.append("[%s] %s" % [GameData.RARITY_NAMES[int(item["rarity"])], item["name"]])
		if hud != null:
			hud.bag_pulse = 1.0
	var exp_amt: int = int(q.get("exp", 0))
	if exp_amt > 0:
		reward_parts.append("EXP %d" % exp_amt)
		player.gain_exp(float(exp_amt))
	var claimed_title: String = str(q["title"])
	if bool(q.get("repeat", false)):
		quest_prog = 0
	else:
		quest_idx = mini(quest_idx + 1, GameData.QUESTS.size() - 1)
		quest_prog = 0
	# 보상 수령 시 길잡이 해제 — 퀘스트 패널 탭으로 시작한 AUTO였다면 함께 종료
	quest_guide_kind = ""
	if quest_auto_tap:
		quest_auto_tap = false
		if auto_hunt:
			auto_hunt = false
		player.auto_move = Vector2.ZERO
	_set_target(null)
	_quest_refresh_auto(false)
	if hud != null:
		hud.toast("퀘스트 보상 수령! [%s]  →  %s" % [claimed_title, " · ".join(reward_parts)], Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.85, 0.45, 0.22), 0.3)
	Sfx.play("coin", -1.0)
	Sfx.play("levelup", -8.0, 1.2)
	save_game()
	return true

## 퀘스트 패널 원터치: 목표 달성이면 보상 수령, 장비 퀘스트는 가방 열기, 처치 퀘스트는 구역으로 자동 이동 + AUTO 사냥.
func quest_panel_tapped() -> void:
	if quest_is_done():
		claim_quest_reward()
		return
	var q: Dictionary = quest_def()
	if q["type"] == "equip":
		if game != null:
			game.open_inventory()
		if hud != null:
			hud.toast("가방에서 장비를 탭해 1개 이상 장착하세요", Ui.GOLD)
		Sfx.play("click", -3.0)
		return
	quest_guide_kind = str(q["target"])
	auto_hunt = true
	quest_auto_tap = true
	auto_target = null
	auto_think = 0.0
	auto_roam_t = 0.0
	auto_stuck_t = 0.0
	if hud != null:
		hud.auto_pulse = 1.0
		if str(q["target"]) == "*":
			hud.toast("[%s] 길잡이 시작 — 자동 이동·사냥을 시작합니다 (AUTO)" % q["title"], Ui.GOLD)
		else:
			hud.toast("[%s] 길잡이 시작 — %s 구역으로 자동 이동·사냥합니다 (AUTO)" % [q["title"], q["target_name"]], Ui.GOLD)
	Sfx.play("click", -2.0, 1.15)

## 길잡이 퀘스트의 안내 구역 중심 좌표
func _guide_roam_center() -> Vector2:
	var want: String = quest_guide_kind
	if want == "boss":
		return Vector2(960, 640)
	var best := Vector2.INF
	var bd := 1e9
	for z in GameData.SPAWN_ZONES:
		if want == "*" or str(z["kind"]) == want:
			var c: Vector2 = z["center"]
			var d: float = c.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = c
	return best

# ---------------- 개발자 테스트 기능 (TEST 모달) ----------------

func run_test_action(action: String) -> void:
	match action:
		"gold":
			test_grant_gold()
		"level":
			test_level_up()
		"hero_items":
			test_give_hero_items()
		"boss":
			test_spawn_boss()
		"heal":
			test_full_heal()
		"potion":
			test_give_potions()
		_:
			pass

func test_grant_gold(amount: int = 1000) -> void:
	player.gold += amount
	if hud != null:
		hud.toast("TEST: +%s G 지급" % Ui.fmt(amount), Ui.GOLD)
	Sfx.play("coin", -3.0)

func test_level_up() -> bool:
	if player.level >= 99:
		return false
	player.gain_exp(float(GameData.exp_needed(player.level)))
	if hud != null:
		hud.toast("TEST: 즉시 레벨업 (+1 Lv) → Lv.%d" % player.level, Ui.GOLD)
	return true

func test_give_hero_items() -> int:
	var ilvl: int = maxi(player.level + 2, 5)
	for s in ["weapon", "armor", "ring"]:
		give_item(GameData.make_item(s, 3, ilvl))
	if hud != null:
		hud.toast("TEST: 영웅 장비 3종(무기·갑옷·반지) 지급", Ui.GOLD)
	return 3

func test_spawn_boss() -> void:
	if boss_alive and boss != null and is_instance_valid(boss) and boss.alive:
		if hud != null:
			hud.toast("TEST: 혈마거인이 이미 출현 중입니다")
		return
	boss_cd = 0.0
	_spawn_boss()

func test_full_heal() -> void:
	if not player.dead:
		player.hp = player.max_hp
		player.mp = player.max_mp
	if hud != null:
		hud.toast("TEST: HP/MP 완전 회복")
	Sfx.play("heal", -3.0)

func test_give_potions(n: int = 10) -> void:
	player.hp_pot += n
	player.mp_pot += n
	if hud != null:
		hud.toast("TEST: 체력·마나 물약 +%d개" % n)
	Sfx.play("potion", -4.0)

# ---------------- 저장 ----------------

func save_game() -> void:
	if player == null or player.dead or player.hp <= 0.0:
		return
	var d: Dictionary = player.to_save()
	d["pos"] = [player.position.x, player.position.y]
	d["auto"] = auto_hunt
	d["ver"] = 2
	d["quest_idx"] = quest_idx
	d["quest_prog"] = quest_prog
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()

static func read_save() -> Dictionary:
	if not FileAccess.file_exists("user://save.json"):
		return {}
	var f := FileAccess.open("user://save.json", FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary and parsed.has("class") and GameData.CLASSES.has(parsed["class"]):
		return parsed
	return {}

class_name BattleUnit
extends Monster
## v0.4.0 문파 전장 AI 캐릭터 — 아군/적 문파 요원 (결계지 수호전 동료 · 유물 쟁탈전 4파전)
## Monster를 상속해 플레이어 도술·타겟팅 시스템을 그대로 공유한다 (아군은 player_damage가 무시).

var team := 0
var role := "fighter"
var carrying := false
var team_color := Color(1, 1, 1)
var team_name := ""
var home_altar := Vector2.ZERO
var guard_side := 1.0
var windup_b := -1.0
var walk_clock := 0.0
var ai_target = null
var special_cd := 0.0

func setup_unit(p_world, p_team: int, p_role: String, p_level: int, p_pos: Vector2, side: float = 1.0, hp_mul: float = 1.0) -> void:
	world = p_world
	team = p_team
	role = p_role
	guard_side = side
	is_ally = team == 0
	var base_kind: String = "bamboo" if is_ally else "hunter"
	setup(p_world, base_kind, p_level, p_pos, 1.0)
	var tm: Dictionary = GameData.ARENA_TEAMS[clampi(team, 0, GameData.ARENA_TEAMS.size() - 1)]
	team_color = tm["color"]
	team_name = str(tm["name"])
	home_altar = tm["altar"]
	kind = "sect_unit"
	mname = ("문파 동료" if is_ally else "%s 요원" % str(tm["short"]))
	if role == "runner":
		mname += "·운반"
	is_boss = false
	is_elite = false
	ranged = false
	level = maxi(1, p_level)
	var lv: float = float(level - 1)
	max_hp = (560.0 + 130.0 * lv) * hp_mul
	atk = (19.0 + 4.2 * lv) * (1.0 if role == "fighter" else 0.85)
	defense = 3.0 + 1.2 * lv
	speed = 4.8 if role == "runner" else 4.2
	# v0.6.0 문파 동료 3역할: 수호형(keeper) · 광역술사(mage) · 치유형(healer)
	var role_label := ""
	match role:
		"keeper":
			role_label = "수호형"
			max_hp *= 1.35
			defense *= 1.5
			speed = 4.2
		"mage":
			role_label = "광역술사"
			max_hp *= 0.8
			atk *= 1.25
			defense *= 0.7
			speed = 3.9
		"healer":
			role_label = "치유형"
			max_hp *= 0.85
			atk *= 0.7
			defense *= 0.7
			speed = 4.0
	if is_ally and role_label != "":
		mname = "문파 동료·%s" % role_label
	elif str(role).begins_with("enemy"):
		mname = str(GameData.ARENA_TEAMS[clampi(team, 0, 3)]["short"]) + " 요원"
	hp = max_hp
	special_cd = 0.6
	exp_val = 0.0
	gold_min = 0
	gold_max = 0
	height = 3.0
	radius = 0.62
	base_scale = 0.96
	base_tint = tm["tint"]
	# 영웅 8프레임 시트로 교체 + 문파 색조
	var tex: Texture2D = Ui.texture("res://assets/img/char_hero_sheet.png")
	if tex != null:
		sprite.texture = tex
		if tex.get_width() >= tex.get_height() * 4:
			sprite.hframes = 8
			sprite.frame = 6
		var th: float = maxf(1.0, float(tex.get_height()))
		sprite.pixel_size = height / th
		sprite.offset = Vector2(0, th * 0.5)
	sprite.modulate = base_tint
	# 머리 위 이름표
	var lbl := Label3D.new()
	lbl.text = mname
	lbl.font = Ui.sans()
	lbl.font_size = 16
	lbl.outline_size = 7
	lbl.modulate = team_color.lightened(0.2)
	lbl.outline_modulate = Color(0.03, 0.02, 0.02)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.fixed_size = true
	lbl.pixel_size = 0.00095
	lbl.position = Vector3(0, height + 0.62, 0)
	add_child(lbl)
	radius = 0.62
	scale = Vector3.ONE
	atk_cd = randf_range(0.35, 1.0)
	windup_b = -1.0
	ring_node.visible = true
	_ring_sync()
	_apply_pos()

func _step_move(dir: Vector2, spd_v: float, delta: float) -> void:
	windup_b = -1.0
	super._step_move(dir, spd_v, delta)

func _ring_sync() -> void:
	if ring_node == null:
		return
	ring_node.visible = alive
	if not alive:
		return
	var rm: StandardMaterial3D = ring_node.material_override
	if carrying:
		var pul: float = 0.75 + 0.25 * sin(time_alive * 6.0)
		rm.albedo_color = Color(1.0, 0.86, 0.38, 0.75 + 0.25 * pul)
		var rr: float = radius + 1.0 + 0.15 * pul
		ring_node.scale = Vector3(rr, 1.0, rr)
	else:
		rm.albedo_color = Color(team_color.r, team_color.g, team_color.b, 0.8)
		var rr2: float = radius + 0.68
		ring_node.scale = Vector3(rr2, 1.0, rr2)

func update(delta: float) -> void:
	time_alive += delta
	if not alive:
		dead_t -= delta
		var a: float = clampf(dead_t / 0.5, 0.0, 1.0)
		sprite.modulate = Color(base_tint.r, base_tint.g, base_tint.b, a)
		sprite.rotation.z = lerpf(sprite.rotation.z, deg_to_rad(70.0 * facing), clampf(10.0 * delta, 0.0, 1.0))
		shadow.visible = false
		ring_node.visible = false
		hpbar.visible = false
		position.y = lerpf(position.y, 0.6, clampf(6.0 * delta, 0.0, 1.0))
		if dead_t <= 0.0:
			queue_free()
		return
	if spawn_t > 0.0:
		spawn_t -= delta
		var st: float = clampf(1.0 - spawn_t / 0.35, 0.0, 1.0)
		sprite.modulate = Color(base_tint.r, base_tint.g, base_tint.b, st)
		_apply_pos()
		return
	hurt_flash = maxf(0.0, hurt_flash - delta)
	hit_bar_t = maxf(0.0, hit_bar_t - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	attack_anim = maxf(0.0, attack_anim - delta)
	stun = maxf(0.0, stun - delta)
	shock_t = maxf(0.0, shock_t - delta)
	curse_t = maxf(0.0, curse_t - delta)
	bind_t = maxf(0.0, bind_t - delta)
	if burn_t > 0.0:
		burn_t -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 1.0
			if world != null and burn_dps > 0.0:
				world.player_dot(self, burn_dps, Color(1.0, 0.55, 0.25), "화상")
		if burn_t <= 0.0:
			burn_dps = 0.0
	if knock.length() > 0.05:
		pos += knock * delta
		knock = knock.move_toward(Vector2.ZERO, 16.0 * delta)
		_clamp_pos()
	if is_ally and hp < max_hp:
		hit_bar_t = maxf(hit_bar_t, 1.2)
	if world == null or world.player == null:
		return
	if stun > 0.0:
		windup_b = -1.0
		_stop_move(delta)
		_ring_visual(delta)
		return
	var mode: String = str(world.arena_mode())
	if mode == "relic" or mode == "arena_relic":
		_ai_relic(delta)
	elif mode == "defense" or mode == "arena_defense":
		_ai_defense(delta)
	elif mode == "trial":
		_ai_trial(delta)
	else:
		_stop_move(delta)
	_ring_visual(delta)

func _ring_visual(delta: float) -> void:
	_update_visual(delta)
	_ring_sync()
	if alive:
		ring_node.visible = true
	_apply_pos()

# ---------------- 결계지 수호전: 동료 AI ----------------

func _ai_defense(delta: float) -> void:
	if not is_ally:
		_stop_move(delta)
		return
	special_cd = maxf(0.0, special_cd - delta)
	var guard_pos: Vector2 = world.arena_lantern_pos + (Vector2(0.0, 2.6) if role == "healer" else Vector2(guard_side * (4.4 if role == "keeper" else 3.2), 1.0))
	var target: Monster = null
	var best := 12.5 if role != "keeper" else 14.0
	for m in world.monsters:
		if not is_instance_valid(m) or not m.alive or m.is_ally or m is BattleUnit:
			continue
		var d: float = m.pos.distance_to(pos)
		if d < best:
			best = d
			target = m
	if role == "healer":
		ai_target = target
		# 치유형: 석등 주변 대기 → 석등 수리 + 최저 체력 아군/플레이어 치유
		if special_cd <= 0.0:
			special_cd = 2.2
			_heal_cast()
		var to_g: Vector2 = guard_pos - pos
		if to_g.length() > 0.55:
			_step_move(to_g.normalized(), speed * 0.85, delta)
		elif target != null and target.pos.distance_to(pos) < 2.4:
			_stop_move(delta)
			_do_attack_target(target, delta)
		else:
			_stop_move(delta)
		if hp < max_hp:
			hp = minf(max_hp, hp + max_hp * 0.03 * delta)
		return
	if role == "mage":
		# 광역술사: 후방에서 범위 도술 집중 포격
		ai_target = target
		if target != null and special_cd <= 0.0 and pos.distance_to(target.pos) <= 13.0:
			special_cd = 1.6
			_mage_cast(target)
		if target != null:
			var to_t: Vector2 = target.pos - pos
			if absf(to_t.x) > 0.1:
				facing = 1 if to_t.x > 0.0 else -1
			if pos.distance_to(guard_pos) > 5.5:
				var to_g2: Vector2 = guard_pos - pos
				_step_move(to_g2.normalized(), speed, delta)
			else:
				_stop_move(delta)
		else:
			var to_g3: Vector2 = guard_pos - pos
			if to_g3.length() > 0.5:
				_step_move(to_g3.normalized(), speed * 0.8, delta)
			else:
				_stop_move(delta)
		if hp < max_hp:
			hp = minf(max_hp, hp + max_hp * 0.025 * delta)
		return
	# 수호형 (기본 전투) — 결계 관문으로 나가 적을 막는다
	if target != null:
		ai_target = target
		var to_t2: Vector2 = target.pos - pos
		var dist: float = to_t2.length()
		if absf(to_t2.x) > 0.1:
			facing = 1 if to_t2.x > 0.0 else -1
		var reach: float = 2.1 + target.radius
		if dist > reach:
			_step_move(to_t2.normalized(), speed, delta)
		else:
			_stop_move(delta)
			_do_attack_target(target, delta)
	else:
		ai_target = null
		var to_g4: Vector2 = guard_pos - pos
		if to_g4.length() > 0.45:
			_step_move(to_g4.normalized(), speed * 0.8, delta)
		else:
			_stop_move(delta)
	if hp < max_hp:
		hp = minf(max_hp, hp + max_hp * 0.025 * delta)

## 광역술사 — 대상 주변 2.8m 범위에 번개 도술
func _mage_cast(target: Monster) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		return
	attack_anim = 0.3
	var c: Vector2 = target.pos
	world.fx.ring(c, 2.8, Color(0.72, 0.62, 1.0), 0.35, 0.2, 2.4)
	world.fx.pillar(c, 0.9, Color(0.8, 0.7, 1.0), 0.35, 4.2)
	world.fx.slash(c, 0.0, 2.8, 360.0, Color(0.78, 0.66, 1.0, 0.5), 0.22, 12.0, 60.0)
	Sfx.play("lightning", -8.0, 1.1)
	for m in world.monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit):
			if m.pos.distance_to(c) <= 2.8 + m.radius:
				world.arena_unit_hit(self, m, 0.8)

## 치유형 — 석등과 아군 치유
func _heal_cast() -> void:
	var did_any := false
	if world.arena_lantern_max > 0.0 and world.arena_lantern_hp < world.arena_lantern_max:
		world.heal_lantern(world.arena_lantern_max * 0.025, true)
		did_any = true
	var weakest: Monster = null
	for u in world.arena_units:
		if is_instance_valid(u) and u.alive and u.team == 0 and u.hp < u.max_hp * 0.92:
			if weakest == null or (u.hp / u.max_hp) < (weakest.hp / weakest.max_hp):
				weakest = u
	if weakest != null:
			weakest.hp = minf(weakest.max_hp, weakest.hp + weakest.max_hp * 0.14)
			world.fx.ring(weakest.pos, 1.1, Color(0.62, 0.95, 0.72), 0.35, 0.18, 2.2)
			world.fx.popup(weakest.pos + Vector2(0, -weakest.height - 0.2), "+치유", Color(0.65, 0.98, 0.75), 18, false)
			did_any = true
	if did_any:
		Sfx.play("heal", -10.0, 1.2)
		attack_anim = 0.25

## 요신 토벌령 — 동료 3명이 거대 요신과 합동 전투
func _ai_trial(delta: float) -> void:
	if not is_ally:
		_stop_move(delta)
		return
	special_cd = maxf(0.0, special_cd - delta)
	var boss_m = world.trial_boss
	var target: Monster = null
	if boss_m != null and is_instance_valid(boss_m) and boss_m.alive:
		target = boss_m
	else:
		for m in world.monsters:
			if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit):
				target = m
				break
	if role == "healer":
		if special_cd <= 0.0:
			special_cd = 2.0
			_heal_cast_trial()
		var anchor: Vector2 = Vector2(0.0, 3.4) + Vector2(guard_side * 2.0, 0.0)
		var to_a: Vector2 = anchor - pos
		if to_a.length() > 0.8:
			_step_move(to_a.normalized(), speed * 0.85, delta)
		else:
			_stop_move(delta)
		if hp < max_hp:
			hp = minf(max_hp, hp + max_hp * 0.03 * delta)
		return
	if target == null:
		_stop_move(delta)
		return
	ai_target = target
	var to_t: Vector2 = target.pos - pos
	if absf(to_t.x) > 0.1:
		facing = 1 if to_t.x > 0.0 else -1
	if role == "mage":
		if special_cd <= 0.0 and to_t.length() <= 14.0:
			special_cd = 1.5
			_mage_cast(target)
		if to_t.length() > 8.5:
			_step_move(to_t.normalized(), speed, delta)
		else:
			_stop_move(delta)
	else:
		var reach: float = 2.2 + target.radius
		if to_t.length() > reach:
			_step_move(to_t.normalized(), speed, delta)
		else:
			_stop_move(delta)
			_do_attack_target(target, delta)
	if hp < max_hp:
		hp = minf(max_hp, hp + max_hp * 0.025 * delta)

func _heal_cast_trial() -> void:
	var pl = world.player
	var did_any := false
	if pl != null and not pl.dead and pl.hp < pl.max_hp * 0.92:
		pl.hp = minf(pl.max_hp, pl.hp + pl.max_hp * 0.06)
		world.fx.ring(pl.pos, 1.2, Color(0.62, 0.95, 0.72), 0.4, 0.18, 2.2)
		world.fx.popup(pl.pos + Vector2(0, -4.0), "+치유", Color(0.65, 0.98, 0.75), 20, false)
		did_any = true
	var weakest: Monster = null
	for u in world.arena_units:
		if is_instance_valid(u) and u.alive and u.team == 0 and u.hp < u.max_hp * 0.92:
			if weakest == null or (u.hp / u.max_hp) < (weakest.hp / weakest.max_hp):
				weakest = u
	if weakest != null:
		weakest.hp = minf(weakest.max_hp, weakest.hp + weakest.max_hp * 0.15)
		world.fx.ring(weakest.pos, 1.1, Color(0.62, 0.95, 0.72), 0.35, 0.18, 2.2)
		did_any = true
	if did_any:
		Sfx.play("heal", -10.0, 1.2)
		attack_anim = 0.25

# ---------------- 유물 쟁탈전: 4파전 AI ----------------

func _ai_relic(delta: float) -> void:
	if not alive:
		return
	if carrying:
		var to_home: Vector2 = home_altar - pos
		if absf(to_home.x) > 0.1:
			facing = 1 if to_home.x > 0.0 else -1
		if to_home.length() < 1.6:
			_stop_move(delta)
			world.arena_relic_deliver(team)
			return
		_step_move(to_home.normalized(), speed * GameData.ARENA_RELIC_SPEED * _shrine_speed_mult(), delta)
		return
	var tgt = _pick_relic_target()
	ai_target = tgt
	var rstate: String = str(world.relic_state)
	var want_relic: bool = role == "runner" and (rstate == "pedestal" or rstate == "dropped") and world.relic_pickup_lock <= 0.0 and not world.player_carry
	if want_relic:
		var rp: Vector2 = world.relic_pos
		var to_r: Vector2 = rp - pos
		if absf(to_r.x) > 0.1:
			facing = 1 if to_r.x > 0.0 else -1
		if to_r.length() < 1.55:
			_stop_move(delta)
			if world.arena_relic_pickup(self):
				return
			if rstate == "pedestal":
				# 아직 여의치 않으면 곁에서 한 명씩 교전
				if tgt != null:
					_engage_relic_target(tgt, delta)
		else:
			_step_move(to_r.normalized(), speed, delta)
			if tgt != null and tgt is BattleUnit and tgt.pos.distance_to(pos) < 2.6:
				_do_attack_target(tgt, delta)
		return
	if tgt != null:
		_engage_relic_target(tgt, delta)
		return
	# 대기: 중앙(또는 낙하한 신기) 주변을 맴돈다
	var anchor: Vector2 = world.relic_pos if rstate != "carried" else Vector2.ZERO
	var ang: float = time_alive * 0.5 + float(team) * 1.57 + guard_side
	var hover: Vector2 = anchor + Vector2(cos(ang), sin(ang) * 0.7) * 3.4
	var to_a: Vector2 = hover - pos
	if to_a.length() > 0.7:
		_step_move(to_a.normalized(), speed * 0.72, delta)
	else:
		_stop_move(delta)
	if is_ally and hp < max_hp:
		hp = minf(max_hp, hp + max_hp * 0.02 * delta)

func _engage_relic_target(tgt, delta: float) -> void:
	var tp: Vector2 = tgt.pos
	var to_t: Vector2 = tp - pos
	var dist: float = to_t.length()
	if absf(to_t.x) > 0.1:
		facing = 1 if to_t.x > 0.0 else -1
	if dist > 2.2:
		_step_move(to_t.normalized(), speed * _shrine_speed_mult(), delta)
	else:
		_stop_move(delta)
		if tgt is BattleUnit:
			_do_attack_target(tgt, delta)
		else:
			_attack_player(delta)

func _shrine_speed_mult() -> float:
	if team == 0 and world != null and float(world.relic_shrine_speed_t) > 0.0:
		return 1.0 + GameData.ARENA_SHRINE_SPEED_BONUS
	return 1.0

func _pick_relic_target():
	var best = null
	var best_score := 1e9
	var ppos: Vector2 = pos
	for u in world.arena_units:
		if not is_instance_valid(u) or not u.alive or u.team == team:
			continue
		var d: float = u.pos.distance_to(ppos)
		if d > 9.0:
			continue
		var sc: float = d * (0.55 if u.carrying else 1.0)
		if sc < best_score:
			best_score = sc
			best = u
	if team != 0:
		var pl = world.player
		if pl != null and not pl.dead:
			var dp: float = pl.pos.distance_to(ppos)
			if dp <= 9.0:
				# 운반 중인 플레이어를 최우선 추격
				var psc: float = dp * (0.5 if world.player_carry else 1.0)
				if psc < best_score:
					best_score = psc
					best = pl
	return best

func _do_attack_target(target, delta: float) -> void:
	if windup_b < 0.0:
		if atk_cd <= 0.0:
			windup_b = 0.24
			atk_cd = 1.05
			attack_anim = 0.3
			var dir: Vector2 = (target.pos - pos).normalized() if target.pos.distance_to(pos) > 0.05 else Vector2(float(facing), 0)
			world.fx.slash(pos, dir.angle(), 1.9, 110.0, Color(team_color.r, team_color.g, team_color.b, 0.55), 0.2, 9.0, 60.0)
			Sfx.play("swing", -11.0, 0.85)
	else:
		windup_b -= delta
		if windup_b <= 0.0:
			windup_b = -1.0
			if target != null and is_instance_valid(target) and target.alive:
				if target.pos.distance_to(pos) <= 3.3 + target.radius:
					world.arena_unit_hit(self, target)

func _attack_player(delta: float) -> void:
	var pl = world.player
	if pl == null or pl.dead:
		windup_b = -1.0
		return
	if windup_b < 0.0:
		if atk_cd <= 0.0:
			windup_b = 0.26
			atk_cd = 1.15
			attack_anim = 0.3
			var dir: Vector2 = (pl.pos - pos).normalized() if pl.pos.distance_to(pos) > 0.05 else Vector2(float(facing), 0)
			world.fx.slash(pos, dir.angle(), 1.9, 110.0, Color(team_color.r, team_color.g, team_color.b, 0.55), 0.2, 9.0, 60.0)
			Sfx.play("swing", -11.0, 0.85)
	else:
		windup_b -= delta
		if windup_b <= 0.0:
			windup_b = -1.0
			if pl != null and not pl.dead and pl.pos.distance_to(pos) <= 3.1:
				world.damage_player(atk, pos)

func die() -> void:
	if not alive:
		return
	alive = false
	vel = Vector2.ZERO
	show_ring = false
	dead_t = 0.5
	windup = -1.0
	windup_b = -1.0
	ai_target = null
	if ring_node != null:
		ring_node.visible = false
	if hpbar != null:
		hpbar.visible = false
	if world != null:
		world.on_battle_unit_killed(self)

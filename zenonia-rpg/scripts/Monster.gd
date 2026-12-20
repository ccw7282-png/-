class_name Monster
extends CharacterBody2D
## 일반 몬스터 + 보스 (패턴/텔레그래프/상태이상)

var world = null
var mid := ""
var def: Dictionary = {}
var is_boss := false
var display_name := ""
var level := 1
var hp := 100.0
var max_hp := 100.0
var att := 10.0
var armor := 0.0
var exp_reward := 10.0
var gold_reward := 5.0
var speed := 90.0
var atk_range := 56.0
var ranged := false
var dead := false
var dying_t := 0.0
var sprite: Sprite2D
var size_px := 96
var size_scale := 1.0
var base_scale := Vector2.ONE
var anim_row := 0
var anim_t := 0.0
var anim_fps := 8.0
var state := "idle"     # idle / chase / windup / attack / cast / hurt
var state_t := 0.0
var atk_cd := 0.0
var attack_windup := 0.0
var attack_point := 0.0
var attack_fired := false
var hurt_t := 0.0
var stun_t := 0.0
var slow_t := 0.0
var burn_t := 0.0
var bleed_t := 0.0
var dot_dps := 0.0
var knock := Vector2.ZERO
var facing := Vector2(1, 0)
var aggro_t := 0.0
var home := Vector2.ZERO
var wander_t := 0.0
var wander_dir := Vector2.ZERO
var target = null
# --- boss
var boss_id := ""
var boss_patterns: Array = []
var pattern_i := 0
var pattern_t := 1.5
var pattern_cd := 2.2
var busy_t := 0.0
var invincible_t := 0.0
var air_t := 0.0
var super_buff_t := 0.0
var regen_t := 0.0
var shrink_used := false
var buff_used := false
var phantom_used := false
var charge_vec := Vector2.ZERO
var charge_t := 0.0
var charge_hit := false
var is_phantom := false
var denied_t := 0.0
var aura_color := Color(1, 0.3, 0.3)
var last_hp_bar_t := 0.0
var pool_id := -1
var hit_flash := 0.0

func setup(p_world, id: String, lv: int, pos: Vector2) -> void:
	world = p_world
	mid = id
	level = lv
	home = pos
	position = pos
	add_to_group("monsters")
	z_index = int(pos.y)
	if GameData.BOSSES.has(id) or id == "tower_guardian":
		is_boss = true
		boss_id = id
		_setup_boss()
	else:
		_setup_monster()

func _sprite_init(tex_path: String, frame_size: int, _cols: int, _rows: int, scale: float) -> void:
	sprite = Sprite2D.new()
	if ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path)
	else:
		sprite.texture = load("res://assets/img/mon_zombie_miner.png")
	sprite.centered = true
	sprite.scale = Vector2(scale, scale)
	base_scale = Vector2(scale, scale)
	size_px = frame_size
	sprite.position = Vector2(0, -(float(frame_size) * 0.5 - 3.0) * scale)
	add_child(sprite)

func _apply_mob_scale(sc: float) -> void:
	sprite.scale = Vector2(sc, sc)
	base_scale = Vector2(sc, sc)
	size_scale = sc
	sprite.position = Vector2(0, -(float(size_px) * 0.5 - 3.0) * sc)

func _setup_monster() -> void:
	def = GameData.monster_def(mid)
	display_name = def["name"]
	# 스프라이트 존재 확인 (undead_tower → fallback)
	var tex := "res://assets/img/mon_%s.png" % mid
	if not ResourceLoader.exists(tex): tex = "res://assets/img/mon_wraith.png"
	_sprite_init(tex, 192, 1, 1, 1.0)
	var hellish: bool = world != null and (str(world.map_id).begins_with("graveyard") or (world.player != null and world.player.hell))
	var hell_mul: float = GameData.HELL_HP_MULT if hellish else 1.0
	var hell_att: float = GameData.HELL_ATT_MULT if hellish else 1.0
	max_hp = round((44.0 + level * 15.0 + pow(level, 1.62)) * float(def["hp"]) * Balance.MOB_HP_SCALE * hell_mul)
	att = round((7.0 + level * 3.3 + pow(level, 1.15) * 0.5) * float(def["att"]) * Balance.att_scale(level) * hell_att)
	armor = level * 2.4
	speed = float(def["spd"])
	atk_range = float(def["range"])
	ranged = bool(def["ranged"])
	exp_reward = round((12.0 + level * 6.0 + pow(level, 1.35)) * (GameData.HELL_EXP_MULT if hellish else 1.0))
	gold_reward = round(4.0 + level * 3.0)
	hp = max_hp
	attack_windup = 0.42
	pattern_t = randf_range(0.4, 1.4)
	_apply_mob_scale(0.56 if float(def.get("hp", 1.0)) < 1.6 else 0.70)

func _setup_boss() -> void:
	def = GameData.BOSSES[boss_id]
	display_name = def["name"]
	_sprite_init("res://assets/img/boss_%s.png" % boss_id, 384, 1, 1, 0.78)
	size_scale = 0.78
	max_hp = float(def["hp"]) * Balance.BOSS_HP_MULT
	if level > int(def["lv"]) and boss_id != "tower_guardian":
		max_hp *= float(level) / float(def["lv"])
	att = float(def["att"]) * Balance.BOSS_ATT_MULT
	if level > int(def["lv"]) and boss_id != "tower_guardian":
		att *= float(level) / float(def["lv"])
	armor = level * 3.6
	speed = float(def["speed"])
	atk_range = 190.0
	exp_reward = float(def["exp"])
	gold_reward = float(def["gold"])
	boss_patterns = def["patterns"].duplicate()
	hp = max_hp
	attack_windup = 0.5
	pattern_t = 1.8
	aura_color = def.get("color", Color(1, 0.3, 0.3))
	z_index = int(position.y)
	add_to_group("boss")

func is_alive() -> bool:
	return not dead

func take_damage(amount: float, crit: bool = false, from_pos: Vector2 = Vector2.ZERO, status_kind: String = "", status_chance: float = 0.0, status_len: float = 0.0) -> int:
	if dead: return 0
	if invincible_t > 0.0:
		world.spawn_float_text(position + Vector2(randf_range(-16, 16), -size_px * size_scale * 0.5), "무적", Color(0.8, 0.8, 1.0))
		return 0
	var d: float = maxf(1.0, amount * (100.0 / (100.0 + armor * 0.42)))
	if crit: d *= 1.0 + (world.player.critdmg if world.player != null else 50.0) / 100.0
	if super_buff_t > 0.0: pass
	d = round(d)
	hp -= d
	hit_flash = 0.14
	last_hp_bar_t = 3.0
	world.spawn_float_text(position + Vector2(randf_range(-18, 18), -size_px * size_scale * 0.55), str(int(d)) + ("!" if crit else ""), Color(1.0, 0.92, 0.3) if crit else Color(1, 1, 1), 1.25 if crit else 1.0)
	if status_kind != "" and status_chance > 0.0 and randf() < status_chance and status_len > 0.0 and not is_boss or (status_kind != "" and is_boss and randf() < status_chance * 0.45 and status_len > 0.0):
		apply_status(status_kind, status_len, amount * 0.25)
	# v0.3.0: 넉백 강화(일반 220 / 보스 소폭 24) + 피격 충격 링·스파크
	if from_pos != Vector2.ZERO:
		if not is_boss:
			knock += (position - from_pos).normalized() * (220.0 if not crit else 280.0)
		else:
			knock += (position - from_pos).normalized() * 24.0
	if world != null and world.fx != null:
		world.fx.spawn_ring(position + Vector2(0, -8.0 * size_scale), Color(1.0, 0.92, 0.7), 8.0, 34.0 if not crit else 48.0, 0.18, 3.0)
		world.fx.spawn_particles(position + Vector2(0, -10.0 * size_scale), Color(1.0, 0.86, 0.55), 5 if not crit else 9, 230.0 if not crit else 320.0, 4.2 if not crit else 5.6)
	if hp <= 0.0:
		_die()
	else:
		if not is_boss and state == "idle": aggro_t = 5.0
	world.on_monster_hit(self, int(d), crit)
	return int(d)

func apply_status(kind: String, length: float, dps: float = 0.0) -> void:
	match kind:
		"stun", "shock":
			if is_boss: stun_t = maxf(stun_t, length * 0.35)
			else: stun_t = maxf(stun_t, length)
		"slow":
			slow_t = maxf(slow_t, length * (0.5 if is_boss else 1.0))
		"burn":
			burn_t = maxf(burn_t, length); dot_dps = maxf(dot_dps, dps if dps > 0.0 else att * 0.35)
		"bleed":
			bleed_t = maxf(bleed_t, length); dot_dps = maxf(dot_dps, dps if dps > 0.0 else att * 0.35)

func _die() -> void:
	if dead: return
	dead = true
	dying_t = 0.45
	state = "dead"
	world.on_monster_killed(self)

func _process(delta: float) -> void:
	if dead:
		dying_t -= delta
		sprite.modulate.a = clampf(dying_t / 0.45, 0.0, 1.0)
		sprite.scale = sprite.scale.lerp(Vector2(0.4, 0.4), minf(1.0, delta * 8.0))
		if dying_t <= 0.0: queue_free()
		return
	anim_t += delta
	if hit_flash > 0.0:
		hit_flash -= delta
		sprite.modulate = Color(2.4, 2.15, 2.05)
	else:
		sprite.modulate = Color(1, 1, 1)
		if super_buff_t > 0.0: sprite.modulate = Color(1.4, 0.8, 0.8)
		elif invincible_t > 0.0: sprite.modulate = Color(0.75, 0.8, 1.0, 0.8)
	if last_hp_bar_t > 0.0: last_hp_bar_t -= delta
	# 상태이상
	if burn_t > 0.0 or bleed_t > 0.0:
		if burn_t > 0.0: burn_t -= delta
		if bleed_t > 0.0: bleed_t -= delta
		var dd: float = dot_dps * delta * (100.0 / (100.0 + armor * 0.42))
		hp -= dd
		if randf() < delta * 1.6:
			world.spawn_float_text(position + Vector2(randf_range(-20, 20), -size_px * size_scale * 0.45), str(int(maxf(1.0, dd * 6.0))), Color(1.0, 0.55, 0.25) if burn_t > 0.0 else Color(1.0, 0.3, 0.35), 0.9)
		if hp <= 0.0:
			_die(); return
	if slow_t > 0.0: slow_t = maxf(0.0, slow_t - delta)
	if invincible_t > 0.0: invincible_t = maxf(0.0, invincible_t - delta)
	if super_buff_t > 0.0:
		super_buff_t -= delta
		hp = minf(max_hp, hp + max_hp * 0.07 * delta)
		if super_buff_t <= 0.0: world.spawn_float_text(position + Vector2(0, -size_px * 0.6), "버프 종료", Color(0.8, 0.8, 1.0))
	if atk_cd > 0.0: atk_cd -= delta
	if hurt_t > 0.0: hurt_t -= delta
	if knock.length() > 4.0:
		position += knock * delta
		knock = knock.lerp(Vector2.ZERO, minf(1.0, delta * 7.5))
		_clamp()
	if stun_t > 0.0:
		stun_t -= delta
		velocity = Vector2.ZERO
		_set_anim(3, 2, 6.0, 0)
		return
	if is_boss:
		_boss_process(delta)
	else:
		_monster_process(delta)
	# v0.3.0: 피격 순간 뒤로 젖혀지는 반동 스쿼시&스트레치
	if hit_flash > 0.0:
		var hk: float = clampf(hit_flash / 0.14, 0.0, 1.0)
		sprite.scale = sprite.scale * Vector2(1.0 + 0.11 * hk, 1.0 - 0.09 * hk)
		sprite.position += Vector2(-knock.x * 0.012 * hk, 0.0)

func _clamp() -> void:
	position.x = clampf(position.x, 100.0, GameData.WORLD_W - 100.0)
	position.y = clampf(position.y, 130.0, GameData.WORLD_H - 70.0)

func _set_anim(row: int, frames: int, fps: float, _extra: int = 0) -> void:
	anim_row = row
	anim_fps = fps
	sprite.flip_h = facing.x < 0.0
	var sgn: float = 1.0 if facing.x >= 0.0 else -1.0
	var sc: Vector2 = base_scale
	var pos_y: float = -(float(size_px) * 0.5 - 3.0) * base_scale.y
	var rot := 0.0
	match row:
		0:
			var ph: float = anim_t * fps
			pos_y += sin(ph) * 2.2 * base_scale.y
			sc = base_scale * Vector2(1.0 + 0.012 * sin(ph + 1.0), 1.0 + 0.018 * sin(ph))
		1:
			var ph1: float = anim_t * fps
			pos_y -= absf(sin(ph1)) * 5.0 * base_scale.y
			rot = sin(ph1) * 0.07 * sgn
			sc = base_scale * Vector2(1.03, 0.97)
		2:
			var ph2: float = anim_t * fps
			rot = 0.10 * sgn
			sc = base_scale * Vector2(1.06, 0.94)
			pos_y -= (2.0 + sin(ph2 * 2.0) * 1.5) * base_scale.y
		3:
			var ph3: float = anim_t * 28.0
			rot = sin(ph3) * 0.10 * sgn
			sc = base_scale * Vector2(1.05, 0.92)
			pos_y += 2.0 * base_scale.y
	sprite.rotation = rot
	sprite.scale = sc
	sprite.position = Vector2(0, pos_y)
	z_index = int(position.y)

func _monster_process(delta: float) -> void:
	var p = world.player
	if p == null: return
	var to_p: Vector2 = p.position - position
	var dist: float = to_p.length()
	var dir: Vector2 = to_p / maxf(dist, 1.0)
	if dist < 620.0 or aggro_t > 0.0:
		if aggro_t > 0.0: aggro_t -= delta
		if state == "windup":
			state_t += delta
			_set_anim(2, 4, 6.0)
			velocity = Vector2.ZERO
			if not attack_fired and state_t >= attack_windup:
				attack_fired = true
				if not ranged:
					if dist <= atk_range + 46.0 and not p.dead:
						p.take_damage(att, position, {"dodgeable": true})
						world.spawn_slash_fx(p.position, (position - p.position).normalized(), Color(1.0, 0.5, 0.4), 70.0)
				else:
					world.spawn_enemy_projectile(position + dir * 24.0, dir, att * 1.0, 300.0, "enemy_orb", Color(1.0, 0.5, 0.35))
			if state_t >= attack_windup + 0.25:
				state = "chase"; state_t = 0.0; atk_cd = randf_range(1.1, 1.7)
		elif state == "hurt":
			state_t += delta
			if state_t > 0.25: state = "chase"
		else:
			facing = dir
			if dist > atk_range * (0.85 if ranged else 0.9) and dist < 700.0:
				var spd: float = speed * (1.0 - (0.35 if slow_t > 0.0 else 0.0))
				if dist < 22.0: spd = 0.0
				velocity = dir * spd
				position += velocity * delta
				_clamp()
				state = "chase"
				_set_anim(1, 4, 9.0)
			else:
				velocity = Vector2.ZERO
				state = "chase"
				_set_anim(0, 4, 5.0)
				if atk_cd <= 0.0 and dist <= atk_range + 70.0:
					state = "windup"; state_t = 0.0; attack_fired = false
	else:
		# 배회
		if aggro_t <= 0.0 and dist >= 620.0 and dist < 1200.0:
			aggro_t = 2.5
		if hurt_t > 0.0: return
		wander_t -= delta
		if wander_t <= 0.0:
			wander_t = randf_range(1.6, 3.4)
			var home_dir: Vector2 = home - position
			if home_dir.length() > 260.0:
				wander_dir = home_dir.normalized()
			elif randf() < 0.4:
				wander_dir = Vector2.ZERO
			else:
				wander_dir = Vector2.from_angle(randf() * TAU)
		if wander_dir == Vector2.ZERO:
			_set_anim(0, 4, 5.0)
		else:
			facing = wander_dir
			position += wander_dir * speed * 0.45 * delta
			_clamp()
			_set_anim(1, 4, 7.0)

# ============================================================ 보스
func _boss_process(delta: float) -> void:
	var p = world.player
	if p == null: return
	var to_p: Vector2 = p.position - position
	var dist: float = to_p.length()
	var dir: Vector2 = to_p / maxf(dist, 1.0)
	# 공중 무적 상승
	if air_t > 0.0:
		air_t -= delta
		invincible_t = maxf(invincible_t, 0.2)
		if air_t <= 0.0:
			invincible_t = 0.0
			world.spawn_float_text(position + Vector2(0, -size_px * 0.5), "강림!", Color(1.0, 0.6, 0.4))
			var n := 3 if boss_id == "tartalos" else 2
			for i in n:
				var off := Vector2(randf_range(-220, 220), randf_range(-160, 160))
				if i == 0: off = Vector2.ZERO
				var tpos: Vector2 = p.position + off
				tpos.x = clampf(tpos.x, 130.0, GameData.WORLD_W - 130.0); tpos.y = clampf(tpos.y, 150.0, GameData.WORLD_H - 100.0)
				world.boss_telegraph("circle", tpos, 130.0, 0.85, att * 1.6, {"kind": "firepool", "color": Color(1.0, 0.35, 0.15)})
		z_index = int(position.y) + 400
		_set_anim(2, 4, 5.0)
		return
	# 돌진 진행
	if charge_t > 0.0:
		charge_t -= delta
		position += charge_vec * delta
		_clamp()
		if not charge_hit and p.position.distance_to(position) < 120.0 + size_px * 0.2:
			charge_hit = true
			p.take_damage(att * 1.25, position, {"dodgeable": true})
			world.add_shake(14.0)
		if charge_t <= 0.0:
			charge_vec = Vector2.ZERO
			busy_t = 0.4
		z_index = int(position.y)
		_set_anim(3, 4, 12.0)
		return
	if busy_t > 0.0:
		busy_t -= delta
		velocity = Vector2.ZERO
		_set_anim(2, 4, 5.0)
		return
	# 특수 조건: 체력 25% 축소 저주 (타르탈로스)
	if boss_patterns.has("boss_shrink") and not shrink_used and hp <= max_hp * 0.25:
		shrink_used = true
		_do_shrink()
		return
	# 특수 조건: 30% 분신 (제르바토스)
	if boss_patterns.has("boss_phantom") and not phantom_used and hp <= max_hp * 0.30:
		phantom_used = true
		_do_phantom()
		return
	# 특수 조건: 50% 초월 버프 (제르바토스)
	if boss_patterns.has("boss_superbuff") and not buff_used and hp <= max_hp * 0.55:
		buff_used = true
		super_buff_t = 8.0
		world.spawn_float_text(position + Vector2(0, -size_px * 0.55), "초월 버프!", Color(1.0, 0.3, 0.4), 1.2)
		world.boss_telegraph("circle", position, 210.0, 0.6, att * 0.8, {"kind": "nova", "color": Color(1.0, 0.2, 0.4)})
		busy_t = 1.2
		return
	# 패턴 타이머
	pattern_t -= delta
	if pattern_t <= 0.0 and dist < 900.0:
		pattern_t = pattern_cd * (0.8 if super_buff_t > 0.0 else 1.0)
		_execute_pattern(p, dir, dist)
		return
	facing = dir
	# 추격 이동
	var desired_range := 230.0
	if dist > desired_range:
		position += dir * (speed * (0.55 if super_buff_t > 0.0 else 0.42) * (0.72 if slow_t > 0.0 else 1.0)) * delta
		_clamp()
		_set_anim(1, 4, 8.0)
	else:
		_set_anim(0, 4, 5.0)
	# 거리 멀면 회복 (원작: 보스는 거리가 멀면 체력 회복)
	if dist > 760.0:
		regen_t += delta
		if regen_t > 1.0:
			regen_t = 0.0
			hp = minf(max_hp, hp + max_hp * 0.005)
			world.spawn_float_text(position + Vector2(0, -size_px * 0.5), "+%d" % int(max_hp * 0.005), Color(0.5, 1.0, 0.5), 0.85)
	else:
		regen_t = 0.0

func _execute_pattern(p, dir: Vector2, dist: float) -> void:
	var pat: String = boss_patterns[pattern_i % boss_patterns.size()]
	pattern_i += 1
	busy_t = 0.7
	world.on_boss_pattern(self, pat)
	match pat:
		"boss_slam":
			var tp: Vector2 = p.position.lerp(position + dir * 160.0, 0.35)
			world.boss_telegraph("circle", tp, 150.0, 0.9, att * 1.35, {"kind": "slam", "color": Color(1.0, 0.3, 0.2)})
		"boss_rocks":
			for i in 3:
				var tp2: Vector2 = p.position + Vector2(randf_range(-150, 150), randf_range(-110, 110))
				world.boss_telegraph("circle", tp2, 95.0, 0.65 + i * 0.32, att * 0.95, {"kind": "rock"})
		"boss_charge":
			_do_charge(p)
		"boss_thorns":
			for i in 4:
				var ang: float = i * TAU / 4.0 + randf() * 0.8
				var tp3: Vector2 = p.position + Vector2.from_angle(ang) * (60.0 if i > 0 else 0.0)
				world.boss_telegraph("circle", tp3, 105.0, 0.75 + i * 0.12, att * 0.95, {"kind": "thorn", "color": Color(0.5, 1.0, 0.4)})
		"boss_spit":
			for i in 3:
				var a2: float = dir.angle() + deg_to_rad(-28 + i * 28)
				world.spawn_enemy_projectile(position, Vector2.from_angle(a2), att * 0.8, 340.0, "enemy_orb", Color(0.6, 1.0, 0.35))
		"boss_cross":
			world.boss_telegraph("cross", p.position, 420.0, 0.95, att * 1.4, {"kind": "cross", "width": 60.0})
		"boss_orbs":
			for i in 7:
				var a3: float = i * TAU / 7.0 + randf() * 0.3
				world.spawn_enemy_projectile(position, Vector2.from_angle(a3), att * 0.75, 240.0, "enemy_orb", aura_color)
		"boss_nova":
			world.boss_telegraph("nova", position, 320.0, 0.85, att * 1.3, {"kind": "nova", "color": aura_color})
		"boss_pillars":
			for i in 5:
				var a4: float = randf() * TAU; var r4: float = randf_range(90, 300)
				var tp4: Vector2 = p.position + Vector2.from_angle(a4) * r4 * 0.6
				tp4.x = clampf(tp4.x, 120.0, GameData.WORLD_W - 120.0); tp4.y = clampf(tp4.y, 140.0, GameData.WORLD_H - 100.0)
				world.boss_telegraph("circle", tp4, 100.0, 0.7 + i * 0.18, att * 1.05, {"kind": "pillar", "color": Color(1.0, 0.45, 0.15)})
		"boss_fan5":
			for i in 5:
				var a5: float = dir.angle() + deg_to_rad(-44 + i * 22)
				world.spawn_enemy_projectile(position, Vector2.from_angle(a5), att * 0.75, 330.0, "enemy_orb", Color(1.0, 0.55, 0.2))
		"boss_spikes":
			for i in 5:
				var tp5: Vector2 = p.position + Vector2(randf_range(-120, 120), randf_range(-90, 90))
				world.boss_telegraph("circle", tp5, 90.0, 0.55 + i * 0.26, att * 1.05, {"kind": "spike", "color": Color(0.8, 0.4, 1.0)})
		"boss_cone":
			world.boss_telegraph("cone", p.position, 360.0, 0.95, att * 1.45, {"origin": position, "angle": dir.angle(), "arc": 70.0, "color": Color(1.0, 0.35, 0.2)})
		"boss_roar":
			world.add_shake(16.0)
			world.boss_telegraph("circle", position, 230.0, 0.6, att * 0.9, {"kind": "roar", "color": Color(1.0, 0.7, 0.3)})
			for i in 6:
				var a6: float = i * TAU / 6.0
				world.spawn_enemy_projectile(position, Vector2.from_angle(a6), att * 0.6, 280.0, "enemy_orb", Color(1.0, 0.8, 0.3))
		"boss_curse":
			for i in 3:
				var tp6: Vector2 = p.position + Vector2(randf_range(-170, 170), randf_range(-120, 120))
				world.boss_telegraph("circle", tp6, 120.0, 0.8 + i * 0.15, att * 0.8, {"kind": "curse", "status": "slow", "color": Color(0.6, 0.3, 1.0)})
		"boss_heal":
			var amt: float = max_hp * 0.12
			hp = minf(max_hp, hp + amt)
			world.spawn_float_text(position + Vector2(0, -size_px * 0.5), "회복 +%d" % int(amt), Color(0.5, 1.0, 0.6), 1.1)
			world.boss_telegraph("circle", position, 170.0, 0.6, att * 0.7, {"kind": "heal", "color": Color(0.4, 0.8, 1.0)})
		"boss_tri_orbs":
			for i in 3:
				world.later(0.25 * i, func():
					if not is_inside_tree(): return
					var pl: Player = world.player if world != null else null
					if pl == null or pl.dead: return
					world.spawn_enemy_projectile(position, (pl.position - position).normalized(), att * 0.85, 360.0, "homing", Color(1.0, 0.5, 0.3))
				)
		"boss_air_pools":
			air_t = 1.5
			invincible_t = 9.0
			world.spawn_float_text(position + Vector2(0, -size_px * 0.5), "공중 상승 — 무적!", Color(0.8, 0.7, 1.0), 1.1)
		"boss_tornado":
			world.spawn_tornado(position + dir * 80.0, att * 0.85, 4.5)
		"boss_sweep":
			world.boss_telegraph("line", p.position, 620.0, 1.0, att * 1.6, {"origin": position, "angle": dir.angle(), "width": 90.0, "color": Color(0.7, 0.5, 1.0)})
			position = p.position - dir * 300.0
			position.x = clampf(position.x, 140.0, GameData.WORLD_W - 140.0); position.y = clampf(position.y, 160.0, GameData.WORLD_H - 100.0)
		"boss_shrink":
			world.boss_telegraph("circle", position, 210.0, 0.7, att * 0.9, {"kind": "shrink", "color": Color(1.0, 0.2, 0.8)})
		"boss_superbuff":
			super_buff_t = 8.0
		"boss_blackflash":
			world.boss_telegraph("circle", position, 320.0, 1.15, att * 2.2, {"kind": "blackflash", "color": Color(0.7, 0.2, 1.0)})
		"boss_phantom":
			_do_phantom()

func _do_charge(p) -> void:
	var dir: Vector2 = (p.position - position).normalized()
	world.boss_telegraph("line", p.position, 460.0, 0.75, att * 1.15, {"origin": position, "angle": dir.angle(), "width": 110.0, "color": Color(1.0, 0.4, 0.25), "dash_boss": true})
	charge_vec = dir * 900.0
	charge_t = 0.42
	charge_hit = false

func _do_shrink() -> void:
	busy_t = 1.4
	world.spawn_float_text(position + Vector2(0, -size_px * 0.55), "축소의 저주!!", Color(1.0, 0.3, 0.9), 1.3)
	world.boss_telegraph("circle", position, 230.0, 1.1, att * 0.8, {"kind": "shrink", "color": Color(1.0, 0.2, 0.8)})

func _do_phantom() -> void:
	busy_t = 1.2
	world.spawn_float_text(position + Vector2(0, -size_px * 0.55), "환영 소환!", Color(1.0, 0.4, 0.5), 1.2)
	world.spawn_phantom(position + Vector2(140, 40), 0.35)

func _draw() -> void:
	if dead: return
	if is_boss:
		# 보스 그림자 + 오라 링
		var c: Color = aura_color
		draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.0, 0.34))
		draw_circle(Vector2.ZERO, 86.0, Color(0, 0, 0, 0.42))
		draw_arc(Vector2.ZERO, 92.0 + sin(anim_t * 3.0) * 4.0, 0, TAU, 28, Color(c.r, c.g, c.b, 0.55), 5.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if super_buff_t > 0.0:
			draw_arc(Vector2(0, 10), 140.0, 0, TAU, 32, Color(1.0, 0.2, 0.3, 0.7), 6.0)
		return
	# 일반 몹 발밑 타원 그림자
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 24.0 * size_scale, Color(0, 0, 0, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 일반 몹 체력바
	if last_hp_bar_t > 0.0 and hp < max_hp:
		var w := 58.0
		var top: float = -size_px * size_scale * 0.62 - 26.0
		draw_rect(Rect2(-w / 2, top, w, 7), Color(0.08, 0.06, 0.1, 0.85))
		draw_rect(Rect2(-w / 2 + 1, top + 1, (w - 2) * clampf(hp / max_hp, 0.0, 1.0), 5), Color(0.95, 0.25, 0.25))
	if stun_t > 0.0:
		draw_arc(Vector2(0, -size_px * size_scale * 0.62 - 12), 14.0, 0, TAU, 12, Color(1.0, 0.9, 0.3, 0.9), 3.0)

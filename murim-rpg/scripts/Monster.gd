class_name Monster
extends Node2D
## 일반 몬스터 / 필드 보스

var world = null
var kind := "boar"
var mdef: Dictionary = {}
var mname := ""
var level := 1
var max_hp := 100.0
var hp := 100.0
var atk := 10.0
var defense := 0.0
var speed := 100.0
var exp_val := 10.0
var gold_min := 5
var gold_max := 10
var is_boss := false

var alive := true
var aggro := false
var stun := 0.0
var slow_t := 0.0
var hurt_flash := 0.0
var hit_bar_t := 0.0
var knock := Vector2.ZERO
var atk_cd := 0.0
var windup := -1.0
var attack_anim := 0.0
var facing := 1
var home := Vector2.ZERO
var wander_target := Vector2.ZERO
var wander_t := 0.0
var time_alive := 0.0
var dead_t := 0.0
var spawn_t := 0.0
var height := 120.0
var shadow_w := 50.0
var base_scale := 1.0
var enraged := false
var boss_skill_cd := 3.5
var slam_t := -1.0
var slam_pos := Vector2.ZERO
var slam_radius := 180.0
var is_summon := false
## 플레이어가 현재 공격/자동조준/자동사냥 중인 타겟이면 발밑에 붉은 타겟 링을 그린다.
var show_ring := false

var sprite: Sprite2D
var mat: ShaderMaterial
var rng := RandomNumberGenerator.new()

const ATTACK_RANGE_PAD := 26.0

func setup(p_world, p_kind: String, p_level: int, p_pos: Vector2, hp_bonus: float = 1.0) -> void:
	world = p_world
	kind = p_kind
	mdef = GameData.MONSTERS[kind]
	mname = mdef["name"]
	level = maxi(1, p_level)
	is_boss = mdef.get("is_boss", false)
	rng.seed = hash(str(p_pos) + str(Time.get_ticks_usec()))
	var lv := float(level - 1)
	max_hp = mdef["hp"] * (1.0 + 0.17 * lv) * hp_bonus
	if is_boss:
		max_hp = mdef["hp"] * (1.0 + 0.22 * lv) * hp_bonus
	hp = max_hp
	atk = mdef["atk"] * (1.0 + 0.10 * lv)
	defense = mdef["def"] * (1.0 + 0.08 * lv)
	speed = mdef["spd"]
	exp_val = mdef["exp"] * (1.0 + 0.06 * lv)
	gold_min = int(mdef["gold"][0] * (1.0 + 0.1 * lv))
	gold_max = int(mdef["gold"][1] * (1.0 + 0.1 * lv))
	home = p_pos
	position = p_pos
	wander_target = p_pos
	height = mdef["height"]
	shadow_w = mdef["shadow"]
	base_scale = 1.0 if is_boss else rng.randf_range(0.94, 1.08)

	sprite = Sprite2D.new()
	var tex: Texture2D = Ui.texture(mdef["sprite"])
	sprite.texture = tex
	var th: float = float(tex.get_height())
	sprite.scale = Vector2.ONE * (height / th) * base_scale
	sprite.offset = Vector2(0, -th * 0.5)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/flash.gdshader")
	sprite.material = mat
	add_child(sprite)
	z_index = 0
	z_as_relative = false
	spawn_t = 0.45
	sprite.modulate = Color(1, 1, 1, 0)
	scale = Vector2(1.15, 1.15)
	atk_cd = rng.randf_range(0.4, 1.0)

func hp_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)

func take_damage(dmg: float, is_crit: bool, from_pos: Vector2, knock_power: float = 0.0, stun_time: float = 0.0, fx_color: Color = Color(1, 1, 0.85)) -> void:
	if not alive:
		return
	hp -= dmg
	hurt_flash = 0.16
	hit_bar_t = 3.0
	aggro = true
	if knock_power > 0.0:
		var dir := (global_position - from_pos).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2(1, 0)
		knock += dir * knock_power
	if stun_time > 0.0 and not is_boss:
		stun = maxf(stun, stun_time)
		windup = -1.0
	if is_boss and not enraged and hp_ratio() < 0.4:
		enraged = true
		atk *= 1.2
		speed *= 1.25
		slam_t = -1.0
		boss_skill_cd = 1.2
		if world != null:
			world.fx.popup(global_position + Vector2(0, -height - 30), "혈마 폭주!", Ui.RED, 30, true)
			world.fx.ring(global_position, 120.0, Color(1.0, 0.2, 0.15), 0.6, 8.0, 160.0)
			world.add_shake(10.0)
			Sfx.play("boss_roar", 0.0, 0.9)
	if hp <= 0.0:
		hp = 0.0
		die()

func die() -> void:
	if not alive:
		return
	alive = false
	show_ring = false
	dead_t = 0.5
	windup = -1.0
	slam_t = -1.0
	if world != null:
		world.on_monster_killed(self)

func apply_stun(t: float) -> void:
	if is_boss:
		stun = maxf(stun, t * 0.35)
	else:
		stun = maxf(stun, t)
	windup = -1.0

func update(delta: float) -> void:
	time_alive += delta
	if not alive:
		dead_t -= delta
		var a: float = clampf(dead_t / 0.5, 0.0, 1.0)
		sprite.modulate = Color(1, 1, 1, a)
		sprite.rotation = lerpf(sprite.rotation, deg_to_rad(70.0 * facing), 10.0 * delta)
		sprite.position.y = 4.0
		if dead_t <= 0.0:
			queue_free()
		return
	if spawn_t > 0.0:
		spawn_t -= delta
		var st: float = clampf(1.0 - spawn_t / 0.45, 0.0, 1.0)
		sprite.modulate = Color(1, 1, 1, st)
		scale = Vector2.ONE * lerpf(1.15, 1.0, st)
		return

	hurt_flash = maxf(0.0, hurt_flash - delta)
	hit_bar_t = maxf(0.0, hit_bar_t - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	attack_anim = maxf(0.0, attack_anim - delta)
	stun = maxf(0.0, stun - delta)
	slow_t = maxf(0.0, slow_t - delta)
	if knock.length() > 2.0:
		position += knock * delta
		knock = knock.move_toward(Vector2.ZERO, 1100.0 * delta)

	if stun > 0.0:
		_update_visual(delta)
		return
	var player: Player = world.player
	var pp: Vector2 = player.global_position
	var to_p: Vector2 = pp - global_position
	var dist: float = to_p.length()
	var atk_range: float = float(mdef["atk_range"]) + ATTACK_RANGE_PAD
	var aggro_range: float = float(mdef["aggro"])
	if player.dead:
		aggro = false

	# 보스 광역 공격 텔레그래프 처리
	if slam_t >= 0.0:
		slam_t -= delta
		if slam_t <= 0.0:
			slam_t = -1.0
			var dp: float = player.global_position.distance_to(slam_pos)
			world.fx.ring(slam_pos, slam_radius, Color(1.0, 0.25, 0.15), 0.45, 10.0, 70.0)
			world.fx.sparks(slam_pos, Color(1.0, 0.4, 0.2), 22, 420.0, 6.0, true)
			world.fx.xmark(slam_pos, 40.0, Color(1, 0.3, 0.2, 0.8), 0.45)
			world.add_shake(12.0)
			Sfx.play("slam", 0.0)
			if dp < slam_radius and not player.dead:
				world.damage_player(atk * 1.7, slam_pos)
		_update_visual(delta)
		return

	if is_boss:
		boss_skill_cd = maxf(0.0, boss_skill_cd - delta)
		if aggro or dist < aggro_range:
			aggro = true
		if aggro and not player.dead:
			if absf(to_p.x) > 8.0:
				facing = 1 if to_p.x > 0.0 else -1
			if boss_skill_cd <= 0.0 and dist < 520.0:
				# 혈폭 (광역)
				boss_skill_cd = 6.0 if not enraged else 4.5
				slam_pos = player.global_position
				slam_t = 0.85
				world.fx.telegraph(slam_pos, slam_radius, Color(1.0, 0.2, 0.15), 0.85)
				Sfx.play("boss_roar", -4.0, 1.15)
			elif dist > 190.0:
				position += to_p.normalized() * speed * delta
			elif windup < 0.0 and atk_cd <= 0.0:
				_start_attack(atk_range)
			elif windup >= 0.0:
				_tick_attack(delta)
		else:
			_wander(delta)
		_update_visual(delta)
		return

	if not aggro and dist < aggro_range:
		aggro = true
	if aggro and not player.dead:
		if absf(to_p.x) > 6.0:
			facing = 1 if to_p.x > 0.0 else -1
		if dist > atk_range:
			var sp: float = speed * (0.55 if slow_t > 0.0 else 1.0)
			position += to_p.normalized() * sp * delta
		elif windup < 0.0 and atk_cd <= 0.0:
			_start_attack(atk_range)
		if windup >= 0.0:
			_tick_attack(delta)
		if dist > aggro_range * 1.7:
			aggro = false
	else:
		_wander(delta)
	_update_visual(delta)

func _start_attack(atk_range: float) -> void:
	windup = 0.24
	atk_cd = float(mdef["atk_cd"])
	attack_anim = 0.3
	world.fx.slash(global_position + Vector2(0, -height * 0.45), 0.0 if facing > 0 else PI, atk_range * 0.72, 110.0, Color(1.0, 0.55, 0.35, 0.7), 0.2, 12.0, 120.0)
	Sfx.play("swing", -9.0, 0.8)

func _tick_attack(delta: float) -> void:
	windup -= delta
	if windup <= 0.0:
		windup = -1.0
		var player: Player = world.player
		if player == null or player.dead:
			return
		var dist: float = player.global_position.distance_to(global_position)
		var atk_range: float = float(mdef["atk_range"]) + ATTACK_RANGE_PAD + 18.0
		if dist <= atk_range:
			world.damage_player(atk, global_position)
			if kind == "spider":
				world.apply_poison()

func _wander(delta: float) -> void:
	wander_t -= delta
	if wander_t <= 0.0:
		wander_t = rng.randf_range(1.6, 3.8)
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(30.0, 150.0)
		wander_target = home + Vector2(cos(a), sin(a) * 0.6) * r
		wander_target.x = clampf(wander_target.x, GameData.PLAY_RECT.position.x + 20.0, GameData.PLAY_RECT.end.x - 20.0)
		wander_target.y = clampf(wander_target.y, GameData.PLAY_RECT.position.y + 15.0, GameData.PLAY_RECT.end.y + 15.0)
	var d: Vector2 = wander_target - global_position
	if d.length() > 6.0:
		position += d.normalized() * minf(speed * 0.32, d.length() / delta * 0.6) * delta
		if absf(d.x) > 4.0:
			facing = 1 if d.x > 0.0 else -1

func _update_visual(delta: float) -> void:
	sprite.flip_h = facing < 0
	var bob: float = 0.0
	if stun > 0.0:
		bob = 0.0
	var lunge := 0.0
	if attack_anim > 0.0:
		lunge = sin(clampf(attack_anim / 0.3, 0.0, 1.0) * PI) * 14.0 * facing
	sprite.position = Vector2(lunge, -bob)
	sprite.modulate = Color(1, 1, 1, 1)
	if enraged:
		sprite.modulate = Color(1.18, 0.86, 0.84, 1)
	if hurt_flash > 0.0:
		mat.set_shader_parameter("flash_color", Color(1, 1, 1))
		mat.set_shader_parameter("flash", clampf(hurt_flash / 0.16, 0.0, 1.0) * 0.75)
	else:
		mat.set_shader_parameter("flash", 0.0)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, shadow_w, Color(0, 0, 0, 0.32))
	if show_ring and alive:
		# 타겟 링 — 은은한 펄스 애니메이션 (붉은색 이중 링)
		var pul: float = 0.5 + 0.5 * sin(time_alive * 6.0)
		var rr: float = shadow_w * 1.25 + 18.0 + 4.0 * pul
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 48, Color(1.0, 0.20, 0.15, 0.55 + 0.35 * pul), 5.0, true)
		draw_arc(Vector2.ZERO, rr - 9.0, 0.0, TAU, 48, Color(1.0, 0.48, 0.32, 0.28 + 0.24 * pul), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not alive:
		return
	if stun > 0.0:
		# 기절 별 표시
		var t: float = time_alive * 6.0
		for i in 3:
			var a := t + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 26.0, -height * 0.98 + sin(a) * 6.0), 5.0, Color(1.0, 0.9, 0.3, 0.9))
	if not is_boss and hit_bar_t > 0.0 and hp < max_hp:
		var w := 84.0 if height < 130.0 else 96.0
		var y: float = -height - 22.0
		var r := Rect2(-w * 0.5, y, w, 9.0)
		draw_style_box(Ui.sb(Color(0, 0, 0, 0.72), Color(0, 0, 0, 0.8), 4, 1), r)
		draw_style_box(Ui.sb(Color(0.9, 0.22, 0.18), Color(1.0, 0.5, 0.45), 4, 0), Rect2(r.position, Vector2(maxf(w * hp_ratio(), 7.0), 9.0)))
	if is_boss:
		# 보스 머리 위 왕관 표식
		var bob := sin(time_alive * 3.0) * 3.0
		var cy := -height - 36.0 + bob
		var pts := PackedVector2Array([Vector2(-18, cy + 10), Vector2(-12, cy - 8), Vector2(-4, cy + 4), Vector2(4, cy - 8), Vector2(12, cy + 4), Vector2(18, cy + 10)])
		draw_polyline(pts, Color(1.0, 0.82, 0.3), 4.0, true)

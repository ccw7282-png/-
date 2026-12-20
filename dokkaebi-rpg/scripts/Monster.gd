class_name Monster
extends Node3D
## 일반 요괴 / 정예 / 필드 보스 (2.5D 빌드: 3D 월드 위 2D 빌보드 스프라이트)

var world = null
var kind := "kid"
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
var is_elite := false
var is_named_elite := false
var elite_skill_cd := 0.0
var elite_pattern := 0
var name_label: Label3D = null
var ranged := false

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
var radius := 0.5
var shadow_w := 50.0
var base_scale := 1.0
var enraged := false
var boss_skill_cd := 3.0
var boss_pattern_i := 0
var show_ring := false
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var anim_clock := 0.0
# v1.0.0 — 역동 모션 (호흡·바운스·스쿼시&스트레치·방향 전환 펀치)
var visual_facing := 1
var flip_punch_t := 0.0
var motion_breath := 0.0
var motion_bounce := 0.0
var motion_squash := 0.0
# v0.4.0 전장용 확장 필드
var is_ally := false
var base_tint := Color(1, 1, 1, 1)
var siege_mode := false
# v0.5.0 스팟 몰이사냥: 어느 사냥 스팟 무리에서 나온 몬스터인지 (-1 = 스팟 아님)
var spot_index := -1

# 상태이상
var burn_t := 0.0
var burn_dps := 0.0
var burn_tick := 0.0
var burn_stacks := 1
var shock_t := 0.0
var curse_t := 0.0
var bind_t := 0.0
# v0.7.0 — 표식 · 출혈 스택 + 월드 보스 플래그
var mark_t := 0.0
var mark_stacks := 0
var bleed_t := 0.0
var bleed_dps := 0.0
var bleed_tick := 0.0
var bleed_stacks := 0
var is_world_boss := false
var status_icons: Array = []

var sprite: Sprite3D
var shadow: MeshInstance3D
var ring_node: MeshInstance3D
var hpbar: Node3D
var hpbar_bg: MeshInstance3D
var hpbar_fill: MeshInstance3D
var _shake_off := 0.0

func setup(p_world, p_kind: String, p_level: int, p_pos: Vector2, hp_bonus: float = 1.0, atk_bonus: float = 1.0) -> void:
	world = p_world
	kind = p_kind
	mdef = GameData.MONSTERS[kind]
	mname = mdef["name"]
	level = maxi(1, p_level)
	is_boss = bool(mdef.get("boss", false))
	is_elite = bool(mdef.get("elite", false))
	ranged = bool(mdef.get("ranged", false))
	var lv := float(level - 1)
	# v0.5.0 — Lv.1~99 스탯 스케일 (hp·atk·def)
	max_hp = float(mdef["hp"]) * GameData.monster_hp_mult(level) * hp_bonus
	if is_boss:
		max_hp = max_hp * 1.4
	hp = max_hp
	atk = float(mdef["atk"]) * GameData.monster_atk_mult(level) * (1.15 if is_elite else 1.0) * atk_bonus
	defense = float(mdef["def"]) * GameData.monster_def_mult(level)
	speed = float(mdef["spd"])
	exp_val = float(mdef["exp"]) * (1.0 + 0.06 * lv)
	gold_min = int(float(mdef["gold"][0]) * (1.0 + 0.1 * lv))
	gold_max = int(float(mdef["gold"][1]) * (1.0 + 0.1 * lv))
	home = p_pos
	pos = p_pos
	wander_target = p_pos
	height = float(mdef["h"])
	radius = float(mdef.get("radius", 0.6))
	shadow_w = float(mdef.get("shadow", 0.6))
	base_scale = 1.0 if is_boss else randf_range(0.95, 1.07)
	if is_elite:
		base_scale = 1.08

	var spr_file: String = str(mdef["sprite"])
	var sheet_file: String = spr_file.replace(".png", "_sheet.png")
	var tex: Texture2D = Ui.texture("res://assets/img/" + sheet_file) if ResourceLoader.exists("res://assets/img/" + sheet_file) else Ui.texture("res://assets/img/" + spr_file)
	sprite = Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = false
	sprite.double_sided = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.4
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if tex != null and (ResourceLoader.exists("res://assets/img/" + sheet_file) or tex.get_width() >= tex.get_height() * 4):
		sprite.hframes = 8
		sprite.frame = 6
	var th: float = maxf(1.0, float(tex.get_height()))
	sprite.pixel_size = height * base_scale / th
	sprite.offset = Vector2(0, th * 0.5)
	add_child(sprite)

	shadow = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	shadow.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = Ui.texture("res://assets/img/shadow.png")
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadow.material_override = sm
	shadow.rotation.x = -PI * 0.5
	shadow.position = Vector3(0, 0.03, 0)
	shadow.scale = Vector3(shadow_w * 2.0, 1.0, shadow_w * 2.0 * 0.72)
	add_child(shadow)

	ring_node = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 36
	tm.ring_segments = 4
	ring_node.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rm.albedo_color = Color(1.0, 0.22, 0.16, 0.9)
	ring_node.material_override = rm
	ring_node.position = Vector3(0, 0.07, 0)
	ring_node.visible = false
	add_child(ring_node)

	# 머리 위 미니 체력바
	hpbar = Node3D.new()
	hpbar.position = Vector3(0, height * base_scale + 0.45, 0)
	hpbar.visible = false
	add_child(hpbar)
	var bw := 2.0 if not is_boss else 3.4
	hpbar_bg = _bar_quad(bw, 0.2, Color(0.02, 0.02, 0.02, 0.82))
	hpbar.add_child(hpbar_bg)
	hpbar_fill = _bar_quad(bw, 0.16, Color(0.92, 0.22, 0.18, 1.0))
	hpbar_fill.position.z = 0.02
	hpbar.add_child(hpbar_fill)

	spawn_t = 0.45
	is_world_boss = bool(mdef.get("world_boss", false))
	# v0.7.0 — 머리 위 상태이상 아이콘·스택 표시 (표식·화상·감전·출혈)
	var icon_keys := ["mark", "burn", "shock", "bleed"]
	for ii in icon_keys.size():
		var lb := Label3D.new()
		lb.text = ""
		lb.font = Ui.sans()
		lb.font_size = 30
		lb.outline_size = 10
		lb.outline_modulate = Color(0.02, 0.015, 0.015)
		lb.modulate = GameData.STATUS_COLORS[icon_keys[ii]]
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.fixed_size = true
		lb.pixel_size = 0.00095
		lb.no_depth_test = true
		lb.position = Vector3((float(ii) - 1.5) * 0.95, height * base_scale + 1.08, 0.0)
		lb.visible = false
		add_child(lb)
		status_icons.append(lb)
	sprite.modulate = Color(1, 1, 1, 0)
	scale = Vector3.ONE * 1.15
	atk_cd = randf_range(0.5, 1.1)
	_apply_pos()

## v0.8.0 — 필드 정예 요괴(네임드): HP ×4 · 공격 ×1.4 · 금빛 링 · 이름표 · 전용 스킬 예고
func mark_named_elite(display_name: String) -> void:
	is_named_elite = true
	is_elite = true
	mname = display_name
	max_hp *= GameData.ELITE_HP_MULT
	hp = max_hp
	atk *= GameData.ELITE_ATK_MULT
	base_scale = 1.26
	if sprite != null and height > 0.0:
		var th: float = maxf(1.0, float(sprite.texture.get_height())) if sprite.texture != null else 120.0
		sprite.pixel_size = height * base_scale / th
	if hpbar != null:
		hpbar.position.y = height * base_scale + 0.55
		hpbar.scale = Vector3(1.35, 1.35, 1.0)
	if hpbar_fill != null:
		var fm: StandardMaterial3D = hpbar_fill.material_override
		if fm != null:
			fm.albedo_color = Color(1.0, 0.8, 0.28, 1.0)
	base_tint = Color(1.12, 1.04, 0.86, 1.0)
	elite_skill_cd = 2.4
	# 머리 위 이름표 (금빛)
	name_label = Label3D.new()
	name_label.text = mname
	name_label.font = Ui.serif()
	name_label.font_size = 32
	name_label.outline_size = 10
	name_label.modulate = Color(1.0, 0.86, 0.4)
	name_label.outline_modulate = Color(0.08, 0.04, 0.02)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.fixed_size = true
	name_label.pixel_size = 0.00095
	name_label.no_depth_test = true
	name_label.position = Vector3(0, height * base_scale + 1.15, 0.0)
	add_child(name_label)
	for lb in status_icons:
		if lb != null:
			lb.position.y = height * base_scale + 1.5

func _bar_quad(w: float, h: float, col: Color) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.set_meta("bar_w", w)
	return mi

func _apply_pos() -> void:
	position = Vector3(pos.x, 0.0, pos.y)

func hp_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)

func has_status() -> bool:
	return burn_t > 0.0 or shock_t > 0.0 or curse_t > 0.0 or bind_t > 0.0 or mark_t > 0.0 or bleed_t > 0.0

func status_dmg_mult() -> float:
	var m := 1.0
	if shock_t > 0.0:
		m += 0.25
	if curse_t > 0.0:
		m += 0.20
	if mark_t > 0.0:
		m += 0.08 * float(maxi(1, mark_stacks))
	return m

## v0.7.0 — 상태이상 스택 개수 (HUD·아이콘 표시용)
func status_stacks(status: String) -> int:
	match status:
		"mark": return mark_stacks if mark_t > 0.0 else 0
		"burn": return burn_stacks if burn_t > 0.0 else 0
		"shock": return 1 if shock_t > 0.0 else 0
		"bleed": return bleed_stacks if bleed_t > 0.0 else 0
	return 0

func apply_status(status: String, duration: float, dps: float = 0.0) -> void:
	if not alive or status == "":
		return
	var before := {"mark": mark_t > 0.0, "burn": burn_t > 0.0, "shock": shock_t > 0.0, "bleed": bleed_t > 0.0}
	match status:
		"burn":
			burn_t = maxf(burn_t, duration)
			burn_dps = maxf(burn_dps, dps)
			burn_tick = minf(burn_tick if burn_tick > 0.0 else 0.6, 0.6)
			burn_stacks = mini(int(GameData.STATUS_MAX_STACKS.get("burn", 3)), (burn_stacks if burn_t > 0.0 else 0) + 1)
		"shock":
			shock_t = maxf(shock_t, duration)
		"curse":
			curse_t = maxf(curse_t, duration)
		"bind":
			bind_t = maxf(bind_t, duration)
			stun = maxf(stun, duration)
			windup = -1.0
		"mark":
			mark_t = maxf(mark_t, duration)
			mark_stacks = mini(int(GameData.STATUS_MAX_STACKS.get("mark", 3)), (mark_stacks if before["mark"] else 0) + 1)
		"bleed":
			bleed_t = maxf(bleed_t, duration)
			bleed_dps = maxf(bleed_dps, dps)
			bleed_tick = minf(bleed_tick if bleed_tick > 0.0 else 0.8, 0.8)
			bleed_stacks = mini(int(GameData.STATUS_MAX_STACKS.get("bleed", 5)), (bleed_stacks if before["bleed"] else 0) + 1)
	# v0.7.0 — 상태이상 연계 콤보 판정: 이번 부여로 짝 상태이상이 모두 활성되면 폭발
	if world != null and world.player != null:
		var after := {"mark": mark_t > 0.0, "burn": burn_t > 0.0, "shock": shock_t > 0.0, "bleed": bleed_t > 0.0}
		for c in GameData.STATUS_COMBOS:
			var a: String = str(c["a"])
			var b: String = str(c["b"])
			if not (bool(after.get(a, false)) and bool(after.get(b, false))):
				continue
			var trig := false
			if status == a and bool(before.get(b, false)):
				trig = true
			elif status == b and bool(before.get(a, false)):
				trig = true
			if not trig:
				continue
			_clear_status(a)
			_clear_status(b)
			world.trigger_status_combo(self, c)
			break
	_update_status_icons()

func _clear_status(st: String) -> void:
	match st:
		"mark":
			mark_t = 0.0
			mark_stacks = 0
		"burn":
			burn_t = 0.0
			burn_dps = 0.0
			burn_stacks = 1
		"shock":
			shock_t = 0.0
		"bleed":
			bleed_t = 0.0
			bleed_dps = 0.0
			bleed_stacks = 0

func take_damage(dmg: float, is_crit: bool, from_pos: Vector2, knock_power: float = 0.0, stun_time: float = 0.0) -> void:
	if not alive:
		return
	hp -= dmg
	hurt_flash = 0.16
	hit_bar_t = 3.0
	aggro = true
	if is_named_elite:
		knock_power *= 0.3
		stun_time *= 0.5
	if knock_power > 0.0 and not is_boss:
		var dir := (pos - from_pos).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2(1, 0)
		knock += dir * knock_power
	if stun_time > 0.0:
		stun = maxf(stun, stun_time * (0.35 if is_boss else 1.0))
		windup = -1.0
	if is_boss and not enraged and hp_ratio() < 0.4:
		enraged = true
		atk *= 1.2
		speed *= 1.2
		boss_skill_cd = 1.0
		if world != null:
			world.fx.popup(pos + Vector2(0, -height - 0.4), "혈월 폭주!", Ui.RED, 34, true)
			world.fx.ring(pos, 2.5, Color(1.0, 0.2, 0.15), 0.6, 0.3, 3.0)
			world.add_shake(0.9)
			Sfx.play("boss_roar", 0.0, 0.9)
	if hp <= 0.0:
		hp = 0.0
		die()

func die() -> void:
	if not alive:
		return
	alive = false
	vel = Vector2.ZERO
	show_ring = false
	dead_t = 0.5
	windup = -1.0
	for lb in status_icons:
		if lb != null and is_instance_valid(lb):
			lb.visible = false
	if name_label != null and is_instance_valid(name_label):
		name_label.visible = false
	if ring_node != null:
		ring_node.visible = false
	if hpbar != null:
		hpbar.visible = false
	if world != null:
		world.on_monster_killed(self)

func _step_move(dir: Vector2, speed: float, delta: float) -> void:
	# 부드러운 가속(관성)
	vel = vel.lerp(dir * speed, clampf(8.5 * delta, 0.0, 1.0))
	pos += vel * delta
	_clamp_pos()

func _stop_move(delta: float) -> void:
	# 부드러운 감속
	vel = vel.lerp(Vector2.ZERO, clampf(11.0 * delta, 0.0, 1.0))
	if vel.length() < 0.05:
		vel = Vector2.ZERO
	if vel != Vector2.ZERO:
		pos += vel * delta
		_clamp_pos()

func apply_stun(t: float) -> void:
	if is_boss:
		stun = maxf(stun, t * 0.35)
	else:
		stun = maxf(stun, t)
	windup = -1.0

## v1.0.0 — 공격 예고(웅크림) 중 여부
func wound_up_now() -> bool:
	return windup >= 0.0 and alive

func update(delta: float) -> void:
	time_alive += delta
	if not alive:
		dead_t -= delta
		var a: float = clampf(dead_t / 0.5, 0.0, 1.0)
		sprite.modulate = Color(1, 1, 1, a)
		sprite.rotation.z = lerpf(sprite.rotation.z, deg_to_rad(70.0 * facing), clampf(10.0 * delta, 0.0, 1.0))
		sprite.position.y = 0.12
		shadow.visible = false
		if dead_t <= 0.0:
			queue_free()
		return
	if spawn_t > 0.0:
		spawn_t -= delta
		var st: float = clampf(1.0 - spawn_t / 0.45, 0.0, 1.0)
		sprite.modulate = Color(1, 1, 1, st)
		scale = Vector3.ONE * lerpf(1.15, 1.0, st)
		_apply_pos()
		return

	hurt_flash = maxf(0.0, hurt_flash - delta)
	hit_bar_t = maxf(0.0, hit_bar_t - delta)
	flip_punch_t = maxf(0.0, flip_punch_t - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	attack_anim = maxf(0.0, attack_anim - delta)
	stun = maxf(0.0, stun - delta)
	slow_t = maxf(0.0, slow_t - delta)
	shock_t = maxf(0.0, shock_t - delta)
	curse_t = maxf(0.0, curse_t - delta)
	bind_t = maxf(0.0, bind_t - delta)
	# 화상 도트
	if burn_t > 0.0:
		burn_t -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 1.0
			if world != null and burn_dps > 0.0:
				world.player_dot(self, burn_dps * (0.6 + 0.4 * float(burn_stacks)), Color(1.0, 0.55, 0.25), "화상")
		if burn_t <= 0.0:
			burn_dps = 0.0
			burn_stacks = 1
	# v0.7.0 — 표식·출혈 지속시간/도트
	if mark_t > 0.0:
		mark_t -= delta
		if mark_t <= 0.0:
			mark_stacks = 0
	if bleed_t > 0.0:
		bleed_t -= delta
		bleed_tick -= delta
		if bleed_tick <= 0.0:
			bleed_tick = 1.0
			if world != null and bleed_dps > 0.0:
				world.player_dot(self, bleed_dps * (0.5 + 0.3 * float(bleed_stacks)), Color(0.92, 0.2, 0.24), "출혈")
		if bleed_t <= 0.0:
			bleed_dps = 0.0
			bleed_stacks = 0
	if knock.length() > 0.05:
		pos += knock * delta
		knock = knock.move_toward(Vector2.ZERO, 16.0 * delta)
		_clamp_pos()

	if stun > 0.0:
		vel = vel.lerp(Vector2.ZERO, clampf(12.0 * delta, 0.0, 1.0))
		_update_visual(delta)
		_apply_pos()
		return
	if world == null or world.player == null:
		return
	if siege_mode:
		_update_siege(delta)
		_update_visual(delta)
		_apply_pos()
		return
	var pl: Player = world.player
	var pp: Vector2 = pl.pos
	var to_p: Vector2 = pp - pos
	var dist: float = to_p.length()
	var atk_range: float = float(mdef["atk_range"])
	var aggro_range: float = float(mdef["aggro"])
	# v0.5.0 — 한옥 마을은 안전지대: 마을 도깨비 새끼는 먼저 덤비지 않는다 (먼저 공격 당했을 때만 반격)
	if bool(mdef.get("passive", false)) and world.zone_id == "village" and not world.in_dungeon() and hurt_flash <= 0.0 and not aggro:
		aggro_range = 1.0
	if pl.dead:
		aggro = false

	if is_boss:
		boss_skill_cd = maxf(0.0, boss_skill_cd - delta)
		if not aggro and dist < aggro_range:
			aggro = true
		if aggro and not pl.dead:
			if absf(to_p.x) > 0.1:
				facing = 1 if to_p.x > 0.0 else -1
			if boss_skill_cd <= 0.0 and dist < 14.0:
				boss_skill_cd = 6.0 if not enraged else 4.2
				boss_pattern_i += 1
				if boss_pattern_i % 3 == 0 and enraged:
					# 혈염 우박: 3연속 장판
					for k in 3:
						var off := Vector2(randf_range(-1.5, 1.5) + (k - 1) * 2.2, randf_range(-1.0, 1.0))
						world.spawn_telegraph(pp + off, 2.6, 0.85 + k * 0.35, atk * 1.5, self)
					world.fx.popup(pos + Vector2(0, -height - 0.3), "혈염 우박!", Color(1.0, 0.45, 0.35), 30, true)
					Sfx.play("boss_roar", -3.0, 1.2)
				else:
					# 혈폭: 거대 원형 장판 (빨간 경고 → 폭발). 안개보로 무적 회피 가능
					world.spawn_telegraph(pp, 3.4 if not enraged else 3.9, 0.95, atk * 1.9, self)
					Sfx.play("boss_roar", -4.0, 1.1)
			elif dist > 4.2:
				_step_move(to_p.normalized(), speed, delta)
			else:
				_stop_move(delta)
				if windup < 0.0 and atk_cd <= 0.0:
					_start_attack(atk_range)
				elif windup >= 0.0:
					_tick_attack(delta, atk_range, to_p)
		else:
			_stop_move(delta)
			_wander(delta)
		_update_visual(delta)
		_apply_pos()
		return

	if not aggro and dist < aggro_range:
		aggro = true
	if aggro and not pl.dead:
		if absf(to_p.x) > 0.1:
			facing = 1 if to_p.x > 0.0 else -1
		var keep: float = atk_range * (0.85 if ranged else 1.0)
		if dist > keep:
			var sp: float = speed * (0.55 if slow_t > 0.0 else 1.0)
			_step_move(to_p.normalized(), sp, delta)
		else:
			_stop_move(delta)
			if windup < 0.0 and atk_cd <= 0.0 and (not ranged or dist <= atk_range + 0.8):
				_start_attack(atk_range)
		if windup >= 0.0:
			_tick_attack(delta, atk_range, to_p)
		# v0.8.0 — 정예 요괴 전용 스킬 예고 (금빛/주황 장판 → 폭발)
		if is_named_elite and not pl.dead:
			elite_skill_cd = maxf(0.0, elite_skill_cd - delta)
			if elite_skill_cd <= 0.0 and dist < 11.5:
				elite_skill_cd = GameData.ELITE_SKILL_CD + randf_range(-0.5, 0.9)
				elite_pattern += 1
				_cast_elite_skill(pp, to_p)
		if dist > aggro_range * 1.7:
			aggro = false
	else:
		_wander(delta)
	_update_visual(delta)
	_apply_pos()

## v0.8.0 — 정예 전용 스킬 예고: 홀수 번째 대형 강타 · 짝수 번째 삼연 연쇄 폭발
func _cast_elite_skill(pp: Vector2, to_p: Vector2) -> void:
	if world == null:
		return
	var ecol := Color(1.0, 0.66, 0.18)
	if elite_pattern % 2 == 1:
		world.spawn_telegraph(pp, GameData.ELITE_TELEGRAPH_RADIUS, 0.95, atk * 1.6, self, ecol)
		world.fx.popup(pos + Vector2(0, -height - 0.45), "정예 강타 예고!", ecol.lightened(0.2), 28, true)
		world.fx.ring(pos, 1.5, ecol, 0.45, 0.26, 2.6)
		Sfx.play("boss_roar", -7.0, 1.38)
	else:
		var d2: Vector2 = to_p.normalized() if to_p.length() > 0.1 else Vector2(1, 0)
		var side := Vector2(-d2.y, d2.x)
		var offs := [Vector2.ZERO, d2 * 2.4 + side * 1.2, d2 * 2.4 - side * 1.2]
		for k in 3:
			world.spawn_telegraph(pp + offs[k], 2.2, 0.8 + 0.25 * float(k), atk * 1.15, self, ecol)
		world.fx.popup(pos + Vector2(0, -height - 0.45), "정예 삼연격 예고!", ecol.lightened(0.15), 28, true)
		world.fx.ring(pos, 1.3, ecol, 0.45, 0.22, 2.4)
		Sfx.play("boss_roar", -8.0, 1.22)

func _clamp_pos() -> void:
	var r: Rect2 = world.play_rect() if world != null else GameData.PLAY_RECT
	pos.x = clampf(pos.x, r.position.x + 0.4, r.end.x - 0.4)
	pos.y = clampf(pos.y, r.position.y + 0.4, r.end.y - 0.4)

## v0.4.0 결계지 수호전 — 중앙 수호 석등으로 몰려가 공격한다 (플레이어가 아니라 석등이 목표)
func _update_siege(delta: float) -> void:
	var lp: Vector2 = world.arena_lantern_pos
	var to_l: Vector2 = lp - pos
	var dist: float = to_l.length()
	if absf(to_l.x) > 0.1:
		facing = 1 if to_l.x > 0.0 else -1
	if world.arena_lantern_hp <= 0.0 or world.player.dead:
		_stop_move(delta)
		return
	aggro = true
	var atk_range: float = float(mdef["atk_range"]) + 1.9
	if dist > atk_range:
		var sp: float = speed * (0.55 if slow_t > 0.0 else 1.0)
		_step_move(to_l.normalized(), sp, delta)
	else:
		_stop_move(delta)
		if windup < 0.0 and atk_cd <= 0.0:
			windup = 0.34 if not ranged else 0.5
			atk_cd = float(mdef["atk_cd"])
			attack_anim = 0.3
			if not ranged:
				world.fx.slash(pos, (lp - pos).angle(), 2.3, 100.0, Color(1.0, 0.5, 0.35, 0.55), 0.2, 10.0, 60.0)
			Sfx.play("swing", -10.0, 0.8)
		elif windup >= 0.0:
			windup -= delta
			if windup <= 0.0:
				windup = -1.0
				if world != null and world.arena_lantern_hp > 0.0:
					if ranged:
						world.fx.sparks(lp + Vector2(randf_range(-0.5, 0.5), 0.3), Color(0.6, 0.85, 1.0), 6, 3.0, 0.2, true)
					world.damage_lantern(atk)

func _start_attack(atk_range: float) -> void:
	windup = 0.26 if not ranged else 0.42
	atk_cd = float(mdef["atk_cd"])
	attack_anim = 0.3
	if not ranged:
		world.fx.slash(pos, 0.0 if facing > 0 else PI, atk_range * 0.8, 100.0, Color(1.0, 0.5, 0.35, 0.55), 0.2, 10.0, 60.0)
	Sfx.play("swing", -10.0, 0.8)

func _tick_attack(delta: float, atk_range: float, to_p: Vector2) -> void:
	windup -= delta
	if windup <= 0.0:
		windup = -1.0
		var pl: Player = world.player
		if pl == null or pl.dead:
			return
		if ranged:
			var d: Vector2 = (pl.pos - pos).normalized()
			world.spawn_enemy_projectile(pos, d, 9.5, atk, Color(0.55, 0.8, 1.0) if kind == "wraith" else Color(1.0, 0.35, 0.3))
		else:
			var dist: float = pl.pos.distance_to(pos)
			if dist <= atk_range + 0.5:
				world.damage_player(atk, pos)
				if kind == "toad":
					world.apply_player_slow(2.0)

func _wander(delta: float) -> void:
	wander_t -= delta
	if wander_t <= 0.0:
		wander_t = randf_range(1.8, 4.0)
		var a := randf_range(0.0, TAU)
		var r := randf_range(0.6, 2.8)
		wander_target = home + Vector2(cos(a), sin(a) * 0.7) * r
		var pr: Rect2 = world.play_rect() if world != null else GameData.PLAY_RECT
		wander_target.x = clampf(wander_target.x, pr.position.x + 0.6, pr.end.x - 0.6)
		wander_target.y = clampf(wander_target.y, pr.position.y + 0.6, pr.end.y - 0.6)
	var d: Vector2 = wander_target - pos
	if d.length() > 0.15:
		_step_move(d.normalized(), minf(speed * 0.3, d.length() / maxf(delta, 0.001) * 0.6), delta)
		if absf(d.x) > 0.05:
			facing = 1 if d.x > 0.0 else -1
	else:
		_stop_move(delta)

func _update_status_icons() -> void:
	if status_icons.is_empty():
		return
	var keys := ["mark", "burn", "shock", "bleed"]
	for i in status_icons.size():
		var lb = status_icons[i]
		if lb == null or not is_instance_valid(lb):
			continue
		var key: String = keys[i] if i < keys.size() else ""
		var stk: int = status_stacks(key)
		if stk <= 0 or not alive:
			lb.visible = false
			continue
		lb.visible = true
		var ch: String = str(GameData.STATUS_ICON_CHARS.get(key, "?"))
		lb.text = ("%s×%d" % [ch, stk]) if stk > 1 else ch
		lb.modulate = GameData.STATUS_COLORS.get(key, Color(1, 1, 1))

func _update_visual(delta: float) -> void:
	# v1.0.0 — 방향 전환 탄성 스케일 펀치 (0.10초)
	if facing != visual_facing:
		if flip_punch_t <= 0.0:
			flip_punch_t = 0.10
		if flip_punch_t <= 0.05:
			visual_facing = facing
	elif flip_punch_t <= 0.0:
		visual_facing = facing
	sprite.flip_h = visual_facing < 0
	var cur_spd: float = vel.length()
	var spd_ratio: float = clampf(cur_spd / maxf(speed, 0.1), 0.0, 1.0)
	var moving_now: bool = cur_spd > 0.25
	var fsign: float = float(visual_facing)
	# 다중 프레임 애니메이션 (0..3 보행, 4..5 공격, 6 대기)
	if moving_now:
		anim_clock += delta * (4.0 + cur_spd * 1.5)
	var fr := 6
	var atk_phase := 0.0
	if attack_anim > 0.0:
		atk_phase = clampf(1.0 - attack_anim / 0.3, 0.0, 1.0)
		fr = 4 if attack_anim > 0.14 else 5
	elif moving_now:
		fr = posmod(int(anim_clock), 4)
	if sprite.hframes > 1:
		sprite.frame = fr
	var lunge := 0.0
	if attack_anim > 0.0:
		lunge = sin(clampf(attack_anim / 0.3, 0.0, 1.0) * PI) * (0.46 if is_boss else (0.40 if is_elite else 0.34)) * fsign
	if hurt_flash > 0.0:
		_shake_off = randf_range(-0.1, 0.1)
	else:
		_shake_off = 0.0
	var idle_now: bool = (not moving_now) and attack_anim <= 0.0 and alive
	var bounce: float = 0.0
	var sq: float = 0.0
	var tilt_t: float = 0.0
	if moving_now:
		# 2박자 바운스 아크 + 속도 비례 전진 기울기
		var b_arc: float = pow(absf(sin(anim_clock * 1.1)), 1.25)
		motion_bounce = b_arc * spd_ratio
		bounce = b_arc * (0.15 + (0.05 if is_boss else 0.0)) * spd_ratio
		sq = (b_arc - 0.5) * 0.07 * spd_ratio
		tilt_t = (0.055 + 0.045 * spd_ratio) * spd_ratio * fsign
	else:
		motion_bounce = 0.0
	if idle_now:
		# v1.0.0 — 대기 호흡 (보스·정예는 더 묵직하고 느리게)
		var b_amp: float = 0.065 if is_boss else (0.05 if is_elite else 0.04)
		var b_spd: float = 1.7 if is_boss else 2.25
		var br: float = sin(time_alive * b_spd + float(get_instance_id() % 11) * 0.35)
		motion_breath = br
		bounce += (0.5 + 0.5 * br) * b_amp * 1.6
		sq += -br * b_amp * 0.7
		tilt_t += sin(time_alive * 1.3 + float(get_instance_id() % 5) * 0.3) * 0.012 * fsign
	else:
		motion_breath = 0.0
	if attack_anim > 0.0:
		# v1.0.0 — 웅크림(예고) → 타격 신장 → 복원
		if atk_phase < 0.30:
			sq += 0.06 * sin(atk_phase / 0.30 * PI * 0.5)
		elif atk_phase < 0.62:
			sq += -0.10 * sin((atk_phase - 0.30) / 0.32 * PI)
		else:
			sq += 0.045 * sin((atk_phase - 0.62) / 0.38 * PI)
		tilt_t += 0.16 * sin(atk_phase * PI) * fsign
	if wound_up_now():
		sq += 0.04
	if hurt_flash > 0.0:
		# 피격 순간 납작해지는 반동
		sq += 0.09 * clampf(hurt_flash / 0.16, 0.0, 1.0)
	motion_squash = sq
	var punch: float = sin(clampf(flip_punch_t / 0.10, 0.0, 1.0) * PI)
	sprite.position = Vector3(lunge + _shake_off, bounce, 0.0)
	sprite.rotation.z = lerpf(sprite.rotation.z, -tilt_t, clampf(10.0 * delta, 0.0, 1.0))
	sprite.scale = Vector3((1.0 + sq) * (1.0 - 0.28 * punch), (1.0 - sq) * (1.0 + 0.10 * punch), 1.0)
	var col := base_tint
	if burn_t > 0.0:
		col = col.lerp(Color(1.35, 0.72, 0.5, 1.0), 0.55)
	if shock_t > 0.0:
		col = col.lerp(Color(0.85, 0.72, 1.35, 1.0), 0.5)
	if curse_t > 0.0:
		col = col.lerp(Color(1.25, 0.6, 1.25, 1.0), 0.45)
	if bleed_t > 0.0:
		col = col.lerp(Color(1.35, 0.55, 0.58, 1.0), 0.42)
	if mark_t > 0.0:
		col = col.lerp(Color(1.28, 1.18, 0.82, 1.0), 0.32)
	if enraged:
		col = col.lerp(Color(1.3, 0.8, 0.8, 1.0), 0.35)
	if hurt_flash > 0.0:
		col = Color(1.9, 1.9, 1.9, 1.0)
	sprite.modulate = col
	_update_status_icons()
	ring_node.visible = show_ring
	if show_ring:
		var pul: float = 0.5 + 0.5 * sin(time_alive * 6.0)
		var rr: float = maxf(radius + 0.55, shadow_w + 0.35) + 0.12 * pul
		ring_node.scale = Vector3(rr, 1.0, rr)
		var rm: StandardMaterial3D = ring_node.material_override
		rm.albedo_color = Color(1.0, 0.22, 0.16, 0.6 + 0.35 * pul)
	# v0.8.0 — 정예 요괴 금빛 링 (항상 표시 · 맥동)
	if is_named_elite and alive:
		var gpul: float = 0.5 + 0.5 * sin(time_alive * 5.5)
		var grr: float = maxf(radius + 0.72, shadow_w + 0.45) + 0.16 * gpul
		ring_node.visible = true
		ring_node.scale = Vector3(grr, 1.0, grr)
		var gmat: StandardMaterial3D = ring_node.material_override
		gmat.albedo_color = Color(1.0, 0.8, 0.26, 0.72 + 0.28 * gpul)
	# 미니 체력바
	var show_bar: bool = (not is_boss or (world != null and world.in_dungeon())) and hit_bar_t > 0.0 and hp < max_hp and alive
	hpbar.visible = show_bar
	if show_bar and hpbar_fill != null:
		var bw: float = float(hpbar_fill.get_meta("bar_w"))
		var ratio: float = hp_ratio()
		hpbar_fill.scale.x = maxf(0.02, ratio)
		hpbar_fill.position.x = -bw * 0.5 * (1.0 - ratio) + 0.0

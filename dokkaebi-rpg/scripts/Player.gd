class_name Player
extends Node3D
## 플레이어 (여명 도사) — 2.5D 빌보드 스프라이트 + 능력치/회피기/외형/탈것

const HERO_H := 3.3

var world = null
var level := 1
var exp := 0
var gold := 0
var hp_pot := 5
var mp_pot := 3
var kills := 0
var boss_kills := 0
var playtime := 0.0
var evade_count := 0

var unlocked: Array = []
var deck: Array = []
var ult_gauge := 100.0
var equipped := {"weapon": null, "armor": null}
var gear_inv: Array = []
var talismans: Array = []
var tal_eq: Array = [null, null, null, null, null]
var outfit := "default"
var mount := "none"
var outfits_owned: Array = ["default"]
var mounts_owned: Array = ["none"]
var codex := {}
var codex_kills := {}

# ---- derived ----
var max_hp := 260.0
var max_mp := 100.0
var atk := 30.0
var defense := 10.0
var spd := 5.3
var crit := 0.08
var crit_mult := 1.6
var skill_mult := 1.0
var ult_mult := 1.0
var heal_mult := 1.0
var ult_gain_mult := 1.0
var dodge_cd_mult := 1.0
var move_mult := 1.0
var evade_bonus := 25.0
var regen_pct := 0.0
var has_evade_ult_bonus := false
var buff_atk := 0.0
var buff_t := 0.0
var buff_def := 0.0
var shield_hp := 0.0
var shield_t := 0.0

# ---- runtime ----
var hp := 260.0
var mp := 100.0
var pos := Vector2.ZERO
var move_input := Vector2.ZERO
var auto_move := Vector2.ZERO
var input_locked := 0.0
var facing := 1
var aim := Vector2(1, 0)
var atk_cd := 0.0
var skill_cd := [0.0, 0.0, 0.0, 0.0, 0.0]
var dodge_cd := 0.0
var dodge_inv := 0.0
var dodge_t := 0.0
var dodge_age := 9.0
var dodge_dir := Vector2.RIGHT
var dodge_in_danger := false
var dead := false
var dead_t := 0.0
var invuln := 0.0
var hurt_flash := 0.0
var attack_anim := 0.0
var potion_anim := 0.0
var walk_t := 0.0
var moving := false
var levelup_glow := 0.0
var time_alive := 0.0
var last_hurt_time := -10.0
var last_dodge_time := -10.0

var sprite: Sprite3D
var mount_sprite: Sprite3D
var shadow: MeshInstance3D
var ring_node: MeshInstance3D
var _hero_tex: Texture2D

func setup(p_world) -> void:
	world = p_world
	_hero_tex = Ui.texture("res://assets/img/char_hero.png")
	sprite = make_billboard(_hero_tex, HERO_H, true)
	add_child(sprite)
	mount_sprite = make_billboard(Ui.texture("res://assets/img/mount_tiger.png"), 2.3, true)
	mount_sprite.visible = false
	add_child(mount_sprite)
	# 발밑 그림자
	shadow = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	shadow.mesh = qm
	shadow.material_override = _shadow_mat()
	shadow.rotation.x = -PI * 0.5
	shadow.position = Vector3(0, 0.035, 0)
	shadow.scale = Vector3(1.7, 1.0, 1.1)
	add_child(shadow)
	# 발밑 계열 링
	ring_node = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 28
	tm.ring_segments = 4
	ring_node.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.85, 0.5, 0.55)
	ring_node.material_override = m
	ring_node.position = Vector3(0, 0.05, 0)
	ring_node.scale = Vector3(1.05, 1.0, 1.05)
	add_child(ring_node)
	_apply_look()

func _shadow_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Ui.texture("res://assets/img/shadow.png")
	m.albedo_color = Color(1, 1, 1, 1)
	m.no_depth_test = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func make_billboard(tex: Texture2D, h: float, discard: bool = true) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = false
	s.double_sided = true
	s.centered = true
	if discard:
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.alpha_scissor_threshold = 0.4
	else:
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var th: float = maxf(1.0, float(tex.get_height()))
	s.pixel_size = h / th
	s.offset = Vector2(0, th * 0.5)
	return s

func _apply_look() -> void:
	var od: Dictionary = GameData.OUTFITS.get(outfit, GameData.OUTFITS["default"])
	var dye: Color = od["dye"]
	sprite.modulate = dye
	var md: Dictionary = GameData.MOUNTS.get(mount, GameData.MOUNTS["none"])
	if str(md["sprite"]) != "":
		mount_sprite.texture = Ui.texture("res://assets/img/" + str(md["sprite"]))
		var th: float = maxf(1.0, float(mount_sprite.texture.get_height()))
		mount_sprite.pixel_size = float(md["h"]) / th
		mount_sprite.offset = Vector2(0, th * 0.5)
		mount_sprite.visible = true
		mount_sprite.modulate = dye.lerp(Color(1, 1, 1), 0.55)
		sprite.position = Vector3(0, 0.72, 0)
		shadow.scale = Vector3(2.4, 1.0, 1.5)
	else:
		mount_sprite.visible = false
		sprite.position = Vector3(0, 0, 0)
		shadow.scale = Vector3(1.7, 1.0, 1.1)
	var rm: StandardMaterial3D = ring_node.material_override
	var fam := GameData.synergy_family(deck)
	var c: Color = GameData.family_color(fam) if fam != "" else Color(1.0, 0.85, 0.5)
	rm.albedo_color = Color(c.r, c.g, c.b, 0.5)

func apply_save(save: Dictionary) -> void:
	level = int(save.get("level", 1))
	exp = int(save.get("exp", 0))
	gold = int(save.get("gold", 0))
	hp_pot = int(save.get("hp_pot", 5))
	mp_pot = int(save.get("mp_pot", 3))
	kills = int(save.get("kills", 0))
	boss_kills = int(save.get("boss_kills", 0))
	playtime = float(save.get("playtime", 0.0))
	evade_count = int(save.get("evade_count", 0))
	unlocked = []
	for id in save.get("unlocked", GameData.STARTER_SKILLS):
		if GameData.SKILLS.has(str(id)) and not unlocked.has(str(id)):
			unlocked.append(str(id))
	deck = []
	for id in save.get("deck", GameData.STARTER_DECK):
		var sid := str(id)
		if sid != "" and (not unlocked.has(sid) or GameData.SKILLS.has(sid)):
			deck.append(sid if unlocked.has(sid) else "")
		else:
			deck.append("")
	while deck.size() < GameData.DECK_SIZE:
		deck.append("")
	if deck.size() > GameData.DECK_SIZE:
		deck.resize(GameData.DECK_SIZE)
	ult_gauge = clampf(float(save.get("ult_gauge", 100.0)), 0.0, 100.0)
	var eq: Dictionary = save.get("equipped", {})
	for sl in GameData.GEAR_SLOTS:
		var it = eq.get(sl, null)
		equipped[sl] = it if (it is Dictionary and not it.is_empty()) else null
	gear_inv = []
	for it in save.get("gear_inv", []):
		if it is Dictionary and not it.is_empty():
			gear_inv.append(it)
	talismans = []
	for it in save.get("talismans", []):
		if it is Dictionary and not it.is_empty():
			talismans.append(it)
	var teq: Array = save.get("tal_eq", [null, null, null, null, null])
	for i in GameData.TAL_SLOTS:
		var t = teq[i] if i < teq.size() else null
		tal_eq[i] = t if (t is Dictionary and not t.is_empty()) else null
	outfit = str(save.get("outfit", "default"))
	if not GameData.OUTFITS.has(outfit):
		outfit = "default"
	outfits_owned = []
	for o in save.get("outfits_owned", ["default"]):
		if GameData.OUTFITS.has(str(o)) and not outfits_owned.has(str(o)):
			outfits_owned.append(str(o))
	if not outfits_owned.has(outfit):
		outfits_owned.append("default")
		outfit = "default"
	mount = str(save.get("mount", "none"))
	if not GameData.MOUNTS.has(mount):
		mount = "none"
	mounts_owned = []
	for mm in save.get("mounts_owned", ["none"]):
		if GameData.MOUNTS.has(str(mm)) and not mounts_owned.has(str(mm)):
			mounts_owned.append(str(mm))
	if not mounts_owned.has(mount):
		mounts_owned.append("none")
		mount = "none"
	codex = {}
	var sc: Dictionary = save.get("codex", {})
	for k in GameData.CODEX_ORDER:
		codex[k] = clampi(int(sc.get(k, 0)), 0, GameData.CODEX_MAX)
	codex_kills = {}
	var sk: Dictionary = save.get("codex_kills", {})
	for k in GameData.CODEX_ORDER:
		codex_kills[k] = int(sk.get(k, 0))
	recalc()
	var sh: float = float(save.get("hp", -1.0))
	var sm: float = float(save.get("mp", -1.0))
	hp = max_hp if sh < 0.0 else clampf(sh, 1.0, max_hp)
	mp = max_mp if sm < 0.0 else clampf(sm, 0.0, max_mp)
	_apply_look()

func to_save() -> Dictionary:
	return {
		"ver": 1, "level": level, "exp": exp, "gold": gold, "hp_pot": hp_pot, "mp_pot": mp_pot,
		"kills": kills, "boss_kills": boss_kills, "playtime": playtime, "evade_count": evade_count,
		"unlocked": unlocked.duplicate(), "deck": deck.duplicate(), "ult_gauge": ult_gauge,
		"equipped": {"weapon": equipped.get("weapon", null), "armor": equipped.get("armor", null)},
		"gear_inv": gear_inv.duplicate(true),
		"talismans": talismans.duplicate(true), "tal_eq": tal_eq.duplicate(true),
		"outfit": outfit, "mount": mount, "outfits_owned": outfits_owned.duplicate(), "mounts_owned": mounts_owned.duplicate(),
		"codex": codex.duplicate(), "codex_kills": codex_kills.duplicate(),
		"hp": hp, "mp": mp,
	}

## 능력치 재계산 (레벨 + 장비 + 부적 세트 + 도감)
func recalc() -> void:
	var b: Dictionary = GameData.base_stats(level)
	var e_atk := 0.0
	var e_def := 0.0
	var e_hp := 0.0
	var e_crit := 0.0
	for sl in GameData.GEAR_SLOTS:
		var it = equipped.get(sl, null)
		if it != null:
			e_atk += float(it.get("atk", 0))
			e_def += float(it.get("def", 0))
			e_hp += float(it.get("hp", 0))
	# 부적 개별 능력치
	var t_atk := 0.0
	var t_hp := 0.0
	var t_def := 0.0
	var t_crit := 0.0
	var set_counts := {}
	for i in GameData.TAL_SLOTS:
		var t = tal_eq[i]
		if t != null:
			t_atk += float(t.get("atk", 0))
			t_hp += float(t.get("hp", 0))
			t_def += float(t.get("def", 0))
			t_crit += float(t.get("crit", 0))
			var sid: String = str(t.get("set", ""))
			set_counts[sid] = int(set_counts.get(sid, 0)) + 1
	# 세트 효과
	crit_mult = 1.6
	skill_mult = 1.0
	ult_mult = 1.0
	heal_mult = 1.0
	ult_gain_mult = 1.0
	dodge_cd_mult = 1.0
	move_mult = 1.0
	evade_bonus = 25.0
	regen_pct = 0.0
	has_evade_ult_bonus = false
	var atk_mult := 1.0
	var hp_mult := 1.0
	if int(set_counts.get("rabbit", 0)) >= 2:
		move_mult += 0.08
		dodge_cd_mult -= 0.15
	if int(set_counts.get("rabbit", 0)) >= 3:
		evade_bonus = 40.0
		has_evade_ult_bonus = true
	if int(set_counts.get("lotus", 0)) >= 2:
		heal_mult += 0.20
	if int(set_counts.get("lotus", 0)) >= 3:
		regen_pct = 0.012
	if int(set_counts.get("dokkaebi", 0)) >= 2:
		atk_mult += 0.08
	if int(set_counts.get("dokkaebi", 0)) >= 3:
		skill_mult += 0.15
	if int(set_counts.get("butterfly", 0)) >= 2:
		t_crit += 0.08
	if int(set_counts.get("butterfly", 0)) >= 3:
		crit_mult += 0.30
	if int(set_counts.get("phoenix", 0)) >= 2:
		ult_gain_mult += 0.25
	if int(set_counts.get("phoenix", 0)) >= 3:
		ult_mult += 0.30
	# 도감 영구 보너스
	var shards: int = GameData.codex_total_shards(codex)
	atk_mult += float(shards) * float(GameData.CODEX_BONUS_PER["atk_pct"])
	hp_mult += float(shards) * float(GameData.CODEX_BONUS_PER["hp_pct"])
	var codex_crit: float = float(shards) * float(GameData.CODEX_BONUS_PER["crit"])
	max_hp = (float(b["max_hp"]) + e_hp + t_hp) * hp_mult
	max_mp = float(b["max_mp"])
	atk = (float(b["atk"]) + e_atk + t_atk) * atk_mult
	defense = float(b["def"]) + e_def + t_def
	spd = float(b["spd"]) * move_mult
	crit = float(b["crit"]) + e_crit + t_crit + codex_crit
	hp = minf(hp, max_hp)
	mp = minf(mp, max_mp)
	_apply_look()

func power() -> float:
	return atk * 3.0 + defense * 2.2 + max_hp * 0.32 + crit * 420.0

func active_ult_family() -> String:
	return GameData.synergy_family(deck)

func gain_exp(amount: float) -> void:
	if amount <= 0.0:
		return
	exp += int(amount)
	var ups := 0
	while exp >= GameData.exp_needed(level) and level < 99:
		exp -= GameData.exp_needed(level)
		level += 1
		ups += 1
	recalc()
	if ups > 0:
		hp = max_hp
		mp = max_mp
		levelup_glow = 1.2
		if world != null:
			world.on_level_up(ups)

func add_ult_gauge(amount: float) -> void:
	ult_gauge = clampf(ult_gauge + amount * ult_gain_mult, 0.0, 100.0)

func in_buff_atk() -> float:
	return buff_atk if buff_t > 0.0 else 0.0

func is_invulnerable() -> bool:
	return invuln > 0.0 or dodge_inv > 0.0

func take_damage(dmg: float) -> float:
	if dead or is_invulnerable():
		return 0.0
	var reduced: float = maxf(1.0, dmg - (defense + buff_def) * 0.6)
	if shield_hp > 0.0:
		var absorbed: float = minf(shield_hp, reduced)
		shield_hp -= absorbed
		reduced -= absorbed
		if world != null:
			world.fx.popup(pos, "보호막 -%d" % int(round(absorbed)), Color(0.55, 0.85, 1.0), 20)
	if reduced <= 0.0:
		invuln = 0.25
		return 0.0
	hp -= reduced
	invuln = 0.25
	hurt_flash = 0.22
	if world != null:
		world.fx.popup(pos, "-%d" % int(round(reduced)), Ui.RED, 26)
		world.fx.sparks(pos, Color(1.0, 0.32, 0.26), 6, 4.5, 0.18)
		world.add_shake(0.35)
		if world.hud != null:
			world.hud.damage_vignette()
		Sfx.play("hurt", -5.0)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		dead_t = 2.6
		if world != null:
			world.on_player_died()
	return reduced

func use_hp_potion() -> bool:
	if hp_pot <= 0 or dead:
		if world != null and not dead and world.hud != null:
			world.hud.toast("체력 물약이 부족합니다!")
			Sfx.play("click", -8.0)
		return false
	if hp >= max_hp - 0.5:
		return false
	hp_pot -= 1
	var amt: float = (max_hp * 0.45 + 40.0) * heal_mult
	hp = minf(max_hp, hp + amt)
	potion_anim = 0.35
	Sfx.play("potion", -2.0)
	if world != null:
		world.fx.popup(pos, "+%d" % int(amt), Ui.GREEN, 26)
		world.fx.ring(pos, 1.2, Ui.GREEN, 0.4)
	return true

func use_mp_potion() -> bool:
	if mp_pot <= 0 or dead:
		if world != null and not dead and world.hud != null:
			world.hud.toast("마나 물약이 부족합니다!")
			Sfx.play("click", -8.0)
		return false
	if mp >= max_mp - 0.5:
		return false
	mp_pot -= 1
	var amt: float = max_mp * 0.5 + 20.0
	mp = minf(max_mp, mp + amt)
	potion_anim = 0.35
	Sfx.play("potion", -2.0, 1.15)
	if world != null:
		world.fx.popup(pos, "+%d" % int(amt), Ui.BLUE, 24)
		world.fx.ring(pos, 1.2, Ui.BLUE, 0.4)
	return true

func heal_amount(amount: float, show: bool = true) -> float:
	var before := hp
	hp = minf(max_hp, hp + amount)
	var got: float = hp - before
	if show and got > 0.5 and world != null:
		world.fx.popup(pos, "+%d" % int(round(got)), Ui.GREEN, 28)
	return got

func face_toward(dir: Vector2) -> void:
	if dir.length() < 0.01:
		return
	aim = dir.normalized()
	if absf(aim.x) > 0.15:
		facing = 1 if aim.x > 0.0 else -1

func get_inp() -> Vector2:
	if input_locked > 0.0 or dead:
		return Vector2.ZERO
	if move_input.length() > 0.08:
		return move_input.limit_length(1.0)
	return auto_move.limit_length(1.0)

## 안개보 (회피기): 무적 판정 + 짧은 도약. 성공하면 회피 보너스.
func try_dodge(dir: Vector2) -> bool:
	if dead or dodge_cd > 0.0 or dodge_t > 0.0:
		return false
	if dir.length() < 0.05:
		dir = Vector2(-facing, 0)
	dodge_dir = dir.normalized()
	dodge_cd = 2.2 * dodge_cd_mult
	dodge_inv = 0.55
	dodge_t = 0.24
	dodge_age = 0.0
	input_locked = 0.0
	last_dodge_time = time_alive
	# 위험 장판 안에서 회피기를 썼는지 기록
	dodge_in_danger = false
	if world != null and world.is_in_telegraph(pos, 0.4):
		dodge_in_danger = true
	world.fx.ring(pos, 0.8, Color(0.55, 0.85, 1.0), 0.35, 0.12, 2.2)
	world.fx.glow(pos, 1.8, Color(0.5, 0.75, 1.0), 0.3)
	world.fx.popup(pos, "안개보!", Color(0.75, 0.92, 1.0), 22)
	Sfx.play("dash", -3.0)
	return true

func on_perfect_dodge() -> void:
	evade_count += 1
	add_ult_gauge(evade_bonus)
	dodge_cd = maxf(0.0, dodge_cd * 0.5)
	if world != null:
		world.fx.popup(pos, "회피 성공!  궁극 +%d" % int(round(evade_bonus * ult_gain_mult)), Color(0.6, 0.95, 1.0), 30, true)
		world.fx.ring(pos, 1.0, Color(0.6, 0.95, 1.0), 0.45, 0.14, 2.6)
		world.fx.slash(pos, aim.angle(), 1.6, 200.0, Color(0.65, 0.9, 1.0), 0.28, 10.0, 80.0)
		world.add_shake(0.25)
		Sfx.play("talisman", -2.0, 1.25)
		if world.hud != null:
			world.hud.evade_pulse = 1.0

func update(delta: float) -> void:
	time_alive += delta
	if dead:
		dead_t -= delta
		sprite.modulate = Color(0.55, 0.55, 0.62, 0.7)
		sprite.rotation.z = lerpf(sprite.rotation.z, deg_to_rad(80.0 * facing), 8.0 * delta)
		if mount_sprite.visible:
			mount_sprite.modulate = Color(0.5, 0.5, 0.55, 0.5)
		_apply_pos()
		return
	playtime += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	for i in GameData.DECK_SIZE:
		skill_cd[i] = maxf(0.0, skill_cd[i] - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	dodge_inv = maxf(0.0, dodge_inv - delta)
	dodge_age += delta
	invuln = maxf(0.0, invuln - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	input_locked = maxf(0.0, input_locked - delta)
	attack_anim = maxf(0.0, attack_anim - delta)
	potion_anim = maxf(0.0, potion_anim - delta)
	levelup_glow = maxf(0.0, levelup_glow - delta)
	shield_t = maxf(0.0, shield_t - delta)
	if shield_t <= 0.0:
		shield_hp = 0.0
	buff_t = maxf(0.0, buff_t - delta)
	if buff_t <= 0.0:
		buff_atk = 0.0
		buff_def = 0.0
	if regen_pct > 0.0:
		hp = minf(max_hp, hp + max_hp * regen_pct * delta)

	if dodge_t > 0.0:
		dodge_t -= delta
		pos += dodge_dir * 23.0 * delta
		if world != null and int(time_alive * 60.0) % 3 == 0:
			world.fx.sparks(pos, Color(0.6, 0.82, 1.0), 1, 1.5, 0.22, true)
		_clamp_pos()
		if dodge_t <= 0.0:
			dodge_t = 0.0
		_update_visual(delta)
		_apply_pos()
		return

	var inp := get_inp()
	moving = inp.length() > 0.08
	if moving:
		pos += inp * spd * delta
		if absf(inp.x) > 0.1:
			facing = 1 if inp.x > 0.0 else -1
		walk_t += delta * 11.0
		hp = minf(max_hp, hp + max_hp * 0.004 * delta)
		mp = minf(max_mp, mp + max_mp * 0.012 * delta)
	else:
		walk_t = lerpf(walk_t, 0.0, 10.0 * delta)
		hp = minf(max_hp, hp + max_hp * 0.015 * delta)
		mp = minf(max_mp, mp + max_mp * 0.035 * delta)
	_clamp_pos()
	_update_visual(delta)
	_apply_pos()

func _clamp_pos() -> void:
	var r: Rect2 = GameData.PLAY_RECT
	pos.x = clampf(pos.x, r.position.x, r.end.x)
	pos.y = clampf(pos.y, r.position.y, r.end.y)

func _apply_pos() -> void:
	position = Vector3(pos.x, 0.0, pos.y)

func _update_visual(delta: float) -> void:
	sprite.flip_h = facing < 0
	mount_sprite.flip_h = facing < 0
	var bob: float = absf(sin(walk_t)) * 0.12 if moving else sin(time_alive * 2.2) * 0.03
	var lunge := 0.0
	if attack_anim > 0.0:
		lunge = sin(clampf(attack_anim / 0.2, 0.0, 1.0) * PI) * 0.35 * facing
	var tilt: float = sin(walk_t) * 0.03 if moving else 0.0
	var base_y := 0.72 if mount_sprite.visible else 0.0
	sprite.position = Vector3(lunge, base_y + bob, 0.0)
	sprite.rotation.z = lerpf(sprite.rotation.z, tilt, 12.0 * delta)
	if mount_sprite.visible:
		mount_sprite.position = Vector3(lunge * 0.5, bob * 0.4, 0.0)
	var od: Dictionary = GameData.OUTFITS.get(outfit, GameData.OUTFITS["default"])
	var dye: Color = od["dye"]
	var col := Color(dye.r, dye.g, dye.b, 1.0)
	if invuln > 0.0 and hurt_flash <= 0.0:
		col = Color(1.0, 0.82, 0.82, 0.92)
	if hurt_flash > 0.0:
		col = Color(1.0, 0.45, 0.4, 1.0)
	elif potion_anim > 0.0:
		col = Color(0.55, 1.0, 0.7, 1.0)
	elif dodge_inv > 0.0:
		col = Color(0.6, 0.85, 1.0, 0.72)
	sprite.modulate = col
	ring_node.visible = true
	var sc: float = 1.05 + (0.25 if levelup_glow > 0.0 else 0.0)
	ring_node.scale = Vector3(sc, 1.0, sc)
	if levelup_glow > 0.0:
		var a: float = clampf(levelup_glow / 1.2, 0.0, 1.0)
		var rm: StandardMaterial3D = ring_node.material_override
		rm.albedo_color = Color(1.0, 0.85, 0.35, a * 0.9)

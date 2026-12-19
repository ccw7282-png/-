class_name Player
extends Node2D
## 플레이어 캐릭터

var world = null
var class_id := "musa"
var cdef: Dictionary = {}

var level := 1
var exp := 0
var gold := 0
var hp := 100.0
var mp := 50.0
var max_hp := 100.0
var max_mp := 50.0
var atk := 10.0
var defense := 0.0
var spd := 200.0
var crit := 0.05

var hp_pot := 5
var mp_pot := 3
var equipped := {"weapon": null, "armor": null, "ring": null}
var inventory: Array = []
var kills := 0
var boss_kills := 0
var playtime := 0.0

var sprite: Sprite2D
var mat: ShaderMaterial
var move_input := Vector2.ZERO
var auto_move := Vector2.ZERO
var input_locked := 0.0
var facing := 1
var aim := Vector2(1, 0)
var atk_cd := 0.0
var skill_cd: Array = [0.0, 0.0, 0.0]
var hurt_flash := 0.0
var invuln := 0.0
var attack_anim := 0.0
var potion_anim := 0.0
var dead := false
var dead_t := 0.0
var walk_t := 0.0
var moving := false
var levelup_glow := 0.0
var last_hurt_time := -10.0
var time_alive := 0.0
var _sprite_h := 150.0

func setup(p_world, p_class: String) -> void:
	world = p_world
	class_id = p_class
	cdef = GameData.class_def(class_id)
	sprite = Sprite2D.new()
	var tex: Texture2D = Ui.texture(cdef["sprite"])
	sprite.texture = tex
	var th: float = float(tex.get_height())
	sprite.scale = Vector2.ONE * (_sprite_h / th)
	sprite.offset = Vector2(0, -th * 0.5)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/flash.gdshader")
	sprite.material = mat
	add_child(sprite)
	z_index = 0
	z_as_relative = false

func apply_save(save: Dictionary) -> void:
	level = int(save.get("level", 1))
	exp = int(save.get("exp", 0))
	gold = int(save.get("gold", 0))
	hp_pot = int(save.get("hp_pot", 5))
	mp_pot = int(save.get("mp_pot", 3))
	kills = int(save.get("kills", 0))
	boss_kills = int(save.get("boss_kills", 0))
	playtime = float(save.get("playtime", 0.0))
	var eq: Dictionary = save.get("equipped", {})
	for s in ["weapon", "armor", "ring"]:
		var it = eq.get(s, null)
		equipped[s] = it if (it is Dictionary and not it.is_empty()) else null
	inventory = []
	for it in save.get("inventory", []):
		if it is Dictionary and not it.is_empty():
			inventory.append(it)
	recalc()
	var sh: float = float(save.get("hp", -1.0))
	var sm: float = float(save.get("mp", -1.0))
	hp = max_hp if sh < 0.0 else clampf(sh, 1.0, max_hp)
	mp = max_mp if sm < 0.0 else clampf(sm, 0.0, max_mp)

func to_save() -> Dictionary:
	return {
		"class": class_id, "level": level, "exp": exp, "gold": gold,
		"hp_pot": hp_pot, "mp_pot": mp_pot,
		"equipped": {"weapon": equipped["weapon"], "armor": equipped["armor"], "ring": equipped["ring"]},
		"inventory": inventory.duplicate(true),
		"kills": kills, "boss_kills": boss_kills, "playtime": playtime,
		"hp": hp, "mp": mp,
	}

func recalc() -> void:
	var b: Dictionary = GameData.base_stats(class_id, level)
	var e_atk := 0.0
	var e_def := 0.0
	var e_hp := 0.0
	var e_crit := 0.0
	for s in ["weapon", "armor", "ring"]:
		var it = equipped[s]
		if it != null:
			e_atk += float(it.get("atk", 0))
			e_def += float(it.get("def", 0))
			e_hp += float(it.get("hp", 0))
			e_crit += float(it.get("crit", 0))
	max_hp = b["max_hp"] + e_hp
	max_mp = b["max_mp"]
	atk = b["atk"] + e_atk
	defense = b["def"] + e_def
	spd = b["spd"]
	crit = b["crit"] + e_crit / 100.0
	hp = minf(hp, max_hp)
	mp = minf(mp, max_mp)

func power() -> float:
	return atk * 3.0 + defense * 2.0 + max_hp * 0.3 + crit * 400.0

func gain_exp(amount: float) -> void:
	if amount <= 0.0:
		return
	exp += int(amount)
	var ups := 0
	while exp >= GameData.exp_needed(level) and level < 99:
		exp -= GameData.exp_needed(level)
		level += 1
		ups += 1
	if ups > 0:
		recalc()
		hp = max_hp
		mp = max_mp
		levelup_glow = 1.2
		if world != null:
			world.on_level_up(ups)
	else:
		recalc()

func take_damage(dmg: float) -> void:
	if dead or invuln > 0.0:
		return
	var reduced: float = maxf(1.0, dmg - defense * 0.6)
	hp -= reduced
	invuln = 0.25
	hurt_flash = 0.22
	if world != null:
		world.fx.popup(global_position + Vector2(0, -140), "-%d" % int(round(reduced)), Ui.RED, 24)
		world.fx.sparks(global_position + Vector2(0, -70), Color(1.0, 0.3, 0.25), 6, 180.0, 4.0)
		world.add_shake(4.5)
		world.hud.damage_vignette()
	if hp <= 0.0:
		hp = 0.0
		dead = true
		dead_t = 2.6
		if world != null:
			world.on_player_died()

func use_hp_potion() -> bool:
	if hp_pot <= 0 or dead:
		if world != null and not dead:
			world.hud.toast("체력 물약이 부족합니다!")
			Sfx.play("click", -8.0)
		return false
	if hp >= max_hp - 0.5:
		return false
	hp_pot -= 1
	var amt: float = max_hp * 0.45 + 40.0
	hp = minf(max_hp, hp + amt)
	potion_anim = 0.35
	Sfx.play("potion", -2.0)
	if world != null:
		world.fx.popup(global_position + Vector2(0, -150), "+%d" % int(amt), Ui.GREEN, 26)
		world.fx.ring(global_position, 52.0, Ui.GREEN, 0.4, 4.0)
	return true

func use_mp_potion() -> bool:
	if mp_pot <= 0 or dead:
		if world != null and not dead:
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
		world.fx.popup(global_position + Vector2(0, -150), "+%d" % int(amt), Ui.BLUE, 24)
		world.fx.ring(global_position, 52.0, Ui.BLUE, 0.4, 4.0)
	return true

func get_inp() -> Vector2:
	if input_locked > 0.0 or dead:
		return Vector2.ZERO
	if move_input.length() > 0.08:
		return move_input.limit_length(1.0)
	return auto_move.limit_length(1.0)

## 주어진 방향을 바라보게 한다 (조준 백터 갱신 + 좌우 반전)
func face_toward(dir: Vector2) -> void:
	if dir.length() < 0.01:
		return
	aim = dir.normalized()
	if absf(aim.x) > 0.15:
		facing = 1 if aim.x > 0.0 else -1

func update(delta: float) -> void:
	time_alive += delta
	if dead:
		dead_t -= delta
		sprite.modulate = Color(0.55, 0.55, 0.6, 0.65)
		sprite.rotation = lerpf(sprite.rotation, deg_to_rad(80.0 * facing), 8.0 * delta)
		return
	playtime += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	for i in 3:
		skill_cd[i] = maxf(0.0, skill_cd[i] - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	invuln = maxf(0.0, invuln - delta)
	input_locked = maxf(0.0, input_locked - delta)
	attack_anim = maxf(0.0, attack_anim - delta)
	potion_anim = maxf(0.0, potion_anim - delta)
	levelup_glow = maxf(0.0, levelup_glow - delta)

	var inp := get_inp()
	moving = inp.length() > 0.08
	if moving:
		position += inp * spd * delta
		if absf(inp.x) > 0.1:
			facing = 1 if inp.x > 0.0 else -1
		walk_t += delta * 11.0
		hp = minf(max_hp, hp + max_hp * 0.006 * delta)
		mp = minf(max_mp, mp + max_mp * 0.012 * delta)
	else:
		walk_t = lerpf(walk_t, 0.0, 10.0 * delta)
		hp = minf(max_hp, hp + max_hp * 0.02 * delta)
		mp = minf(max_mp, mp + max_mp * 0.035 * delta)

	var r: Rect2 = GameData.PLAY_RECT
	position.x = clampf(position.x, r.position.x, r.end.x)
	position.y = clampf(position.y, r.position.y + 20.0, r.end.y + 20.0)

	# 시각 효과
	sprite.flip_h = facing < 0
	var bob: float = absf(sin(walk_t)) * 5.0 if moving else sin(time_alive * 2.2) * 1.2
	var lunge := 0.0
	if attack_anim > 0.0:
		lunge = sin(clampf(attack_anim / 0.2, 0.0, 1.0) * PI) * 18.0 * facing
	var tilt: float = sin(walk_t) * 0.035 if moving else 0.0
	sprite.position = Vector2(lunge, -bob)
	sprite.rotation = lerpf(sprite.rotation, tilt, 12.0 * delta)
	if dead:
		sprite.rotation = deg_to_rad(80.0 * facing)
	var base_col := Color(1, 1, 1, 1)
	if invuln > 0.0 and hurt_flash <= 0.0:
		base_col = Color(1, 0.82, 0.82, 0.9)
	sprite.modulate = base_col
	var fl: float = 0.0
	if hurt_flash > 0.0:
		fl = clampf(hurt_flash / 0.22, 0.0, 1.0)
	elif potion_anim > 0.0:
		fl = 0.45
		mat.set_shader_parameter("flash_color", Color(0.4, 1.0, 0.6) if hp < max_hp * 0.99 else Color(0.4, 0.7, 1.0))
	if fl > 0.0:
		if hurt_flash > 0.0:
			mat.set_shader_parameter("flash_color", Color(1.0, 0.35, 0.3))
		mat.set_shader_parameter("flash", fl)
	else:
		mat.set_shader_parameter("flash", 0.0)
	queue_redraw()

func _draw() -> void:
	# 발밑 그림자
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 40.0, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if levelup_glow > 0.0:
		var a: float = clampf(levelup_glow / 1.2, 0.0, 1.0)
		draw_arc(Vector2(0, -20), 60.0 + (1.0 - a) * 70.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.35, a), 5.0, true)
	if dead:
		return
	# 발밑 직업 색 링
	var cc: Color = cdef.get("color", Ui.GOLD)
	draw_arc(Vector2(0, 2), 44.0, 0.0, TAU, 28, Color(cc.r, cc.g, cc.b, 0.35), 3.0, true)

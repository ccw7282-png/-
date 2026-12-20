class_name Loot
extends Node3D
## 전리품 (엽전 / 물약 / 장비 / 부적) — 2.5D 빌보드

var world = null
var kind := "gold"          # gold, hp, mp, gear, talisman
var amount := 0
var item: Dictionary = {}
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var age := 0.0
var picked := false
var color := Color(1.0, 0.85, 0.3)
var sprite: Sprite3D
var shadow: MeshInstance3D
var rarity := 0
var base_y := 0.35

func setup(p_world, p_kind: String, p_pos: Vector2, p_amount: int = 0, p_item: Dictionary = {}) -> void:
	world = p_world
	kind = p_kind
	amount = p_amount
	item = p_item
	pos = p_pos
	var a := randf() * TAU
	vel = Vector2(cos(a), sin(a) * 0.6) * randf_range(2.2, 4.6)
	var tex: Texture2D = null
	if kind == "gold":
		tex = Ui.texture("res://assets/img/loot_coin.png")
		color = Color(1.0, 0.86, 0.4)
	elif kind == "goldcoin":
		tex = Ui.texture("res://assets/img/loot_goldcoin.png")
		color = Color(1.0, 0.74, 0.22)
	elif kind == "hp":
		tex = Ui.texture("res://assets/img/loot_hp.png")
		color = Color(1.0, 0.5, 0.5)
	elif kind == "mp":
		tex = Ui.texture("res://assets/img/loot_mp.png")
		color = Color(0.55, 0.75, 1.0)
	elif kind == "talisman":
		rarity = int(item.get("rarity", 0))
		color = GameData.RARITY_COLORS[rarity]
		tex = Ui.texture("res://assets/img/" + str(GameData.TAL_SETS.get(str(item.get("set", "rabbit")), GameData.TAL_SETS["rabbit"])["icon"]))
	elif kind == "stone":
		tex = Ui.texture("res://assets/img/icon_stone.png")
		color = Color(1.0, 0.82, 0.45)
	elif kind == "breakstone":
		tex = Ui.texture("res://assets/img/icon_breakstone.png")
		color = Color(1.0, 0.55, 0.5)
	elif kind == "gistone":
		tex = Ui.texture("res://assets/img/icon_gi.png")
		color = Color(0.55, 0.94, 0.88)
	elif kind == "gokok":
		tex = Ui.texture("res://assets/img/icon_gi.png")
		color = Color(1.0, 0.86, 0.4)
	elif kind == "mythstone":
		tex = Ui.texture("res://assets/img/icon_mythstone.png")
		color = Color(1.0, 0.72, 0.96)
	elif kind == "yeongdan":
		var tier: String = str(item.get("tier", "low"))
		color = GameData.YEONGDAN_COLORS.get(tier, Color(0.45, 0.9, 0.55))
		tex = Ui.texture("res://assets/img/" + str(GameData.YEONGDAN_ICONS.get(tier, "icon_yeongdan_low.png")))
	else:
		rarity = int(item.get("rarity", 0))
		color = GameData.RARITY_COLORS[rarity]
		tex = Ui.texture("res://assets/img/" + str(GameData.GEAR_ICONS.get(str(item.get("slot", "weapon")), "icon_weapon.png")))
	sprite = Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var th: float = maxf(1.0, float(tex.get_height()))
	var hh := 0.72 if kind != "gold" else 0.6
	sprite.pixel_size = hh / th
	sprite.offset = Vector2(0, th * 0.5)
	sprite.modulate = Color(1, 1, 1, 0.0)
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
	shadow.position = Vector3(0, 0.025, 0)
	shadow.scale = Vector3(0.9, 1.0, 0.7)
	add_child(shadow)
	position = Vector3(pos.x, 0, pos.y)

func update(delta: float) -> void:
	if picked or world == null or world.player == null:
		return
	age += delta
	if vel.length() > 0.1:
		pos += vel * delta
		vel = vel.move_toward(Vector2.ZERO, 14.0 * delta)
	var player: Player = world.player
	var dist: float = pos.distance_to(player.pos)
	var magnet_r: float = 3.6
	if world.auto_hunt:
		magnet_r = 40.0
	if age > 0.3 and dist < magnet_r and not player.dead:
		var step: float = (9.0 + (1.0 - clampf(dist / magnet_r, 0.0, 1.0)) * 10.0) * delta
		pos = pos.move_toward(player.pos, step)
		if pos.distance_to(player.pos) < 0.55:
			picked = true
			world.pickup_loot(self)
			queue_free()
			return
	if age > 45.0:
		queue_free()
		return
	var bob: float = sin(age * 4.0 + pos.x) * 0.12
	sprite.position = Vector3(0, base_y + bob, 0)
	sprite.modulate = Color(1, 1, 1, clampf(age / 0.2, 0.0, 1.0))
	position = Vector3(pos.x, 0, pos.y)

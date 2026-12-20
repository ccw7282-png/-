class_name Projectile
extends Node3D
## 플레이어가 발사하는 투사체 (기본 부적검 기 / 화염구 / 령부 / 검기) — 2.5D

var world = null
var style := "bolt"        # bolt, fireball, talisman, wave
var pos := Vector2.ZERO
var dir := Vector2.RIGHT
var speed := 13.0
var life := 1.0
var mult := 1.0
var radius := 0.45
var width := 2.6
var aoe_radius := 0.0
var target: Monster = null
var homing := false
var pierce := 0
var hit_list: Array = []
var color := Color(1.0, 0.6, 0.3)
var crit_chance := 0.08
var dead := false
var age := 0.0
var spin := 0.0
var source := "basic"
var fam := ""
var status := ""
var status_t := 0.0
var status_b := ""
var status_b_t := 0.0
var bonus_status := 0.0
var is_ult := false
var trail_t := 0.0
var node: MeshInstance3D
var mat: StandardMaterial3D

func setup(p_world) -> void:
	world = p_world
	node = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	node.mesh = qm
	mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = Ui.texture("res://assets/img/glow.png")
	mat.albedo_color = color
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	node.material_override = mat
	add_child(node)
	_sync(0.0)

func _sync(delta: float) -> void:
	var h: float = 1.25
	var sc: float = radius * 2.6
	match style:
		"fireball": sc = radius * 4.2
		"wave": sc = width * 0.55
		"talisman": sc = radius * 2.6
		_: sc = radius * 2.4
	node.scale = Vector3(sc, sc, 1.0)
	node.position = Vector3(pos.x, h, pos.y)
	node.rotation.z += delta * spin

func update(delta: float) -> void:
	if dead:
		return
	age += delta
	life -= delta
	if life <= 0.0:
		if aoe_radius > 0.0 and style == "fireball":
			_explode(pos)
		else:
			dead = true
			queue_free()
		return
	if homing and target != null and is_instance_valid(target) and target.alive:
		var want: Vector2 = (target.pos - pos).normalized()
		dir = dir.slerp(want, clampf(11.0 * delta, 0.0, 1.0)).normalized()
	pos += dir * speed * delta
	trail_t -= delta
	if trail_t <= 0.0:
		trail_t = 0.05 if style == "fireball" else 0.09
		if style == "fireball":
			world.fx.sparks(pos, Color(1.0, 0.55, 0.2), 1, 1.0, 0.32, true)
		elif style == "wave":
			world.fx.sparks(pos, color, 1, 0.8, 0.3, true)
	var perp := Vector2(-dir.y, dir.x)
	for m in world.monsters:
		if not is_instance_valid(m) or not m.alive or hit_list.has(m) or m.is_ally:
			continue
		var hit := false
		if style == "wave":
			var rel: Vector2 = m.pos - pos
			if absf(rel.dot(dir)) < 0.9 and absf(rel.dot(perp)) < width * 0.5 + m.radius + 0.5:
				hit = true
		else:
			if m.pos.distance_to(pos) < radius + m.radius + 0.35:
				hit = true
		if hit:
			hit_list.append(m)
			_hit_monster(m)
			if dead:
				break
	_sync(delta)

func _opts() -> Dictionary:
	return {"fam": fam, "status": status, "status_t": status_t, "status_b": status_b, "status_b_t": status_b_t, "bonus_status": bonus_status, "ult": is_ult, "source": source}

func _hit_monster(m: Monster) -> void:
	world.player_damage(m, mult, crit_chance, pos, _opts())
	if style == "fireball" and aoe_radius > 0.0:
		_explode(pos)
		return
	if style == "talisman" or style == "bolt":
		world.fx.sparks(pos, color, 5, 3.6, 0.16, true)
	if style == "wave":
		world.fx.sparks(pos, color, 6, 4.0, 0.2, true)
		world.add_shake(0.18)
	if pierce > 0:
		pierce -= 1
	else:
		dead = true
		queue_free()

func _explode(p: Vector2) -> void:
	if dead:
		return
	dead = true
	world.fx.glow(p, aoe_radius * 1.3, Color(1.0, 0.5, 0.16), 0.4)
	world.fx.ring(p, aoe_radius * 0.45, Color(1.0, 0.6, 0.2), 0.35, 0.16, 2.2)
	world.fx.pillar(p, 0.7, Color(1.0, 0.55, 0.18), 0.4, 3.4)
	world.fx.sparks(p, Color(1.0, 0.65, 0.2), 16, 6.5, 0.26, true)
	world.add_shake(0.4)
	Sfx.play("fire", -3.0)
	for m in world.monsters:
		if not is_instance_valid(m) or not m.alive or m.is_ally:
			continue
		if m.pos.distance_to(p) <= aoe_radius + m.radius and not hit_list.has(m):
			hit_list.append(m)
			world.player_damage(m, mult, crit_chance, p, _opts())
	queue_free()

class_name Projectile
extends Node2D
## 플레이어가 발사하는 투사체 (기본 원거리 공격 / 화염구 / 령부 / 검기)

var world = null
var style := "bolt"        # bolt, fireball, talisman, wave
var dir := Vector2.RIGHT
var speed := 650.0
var life := 1.0
var mult := 1.0
var radius := 14.0
var width := 120.0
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
var source := "basic"      # basic, skill
var trail: Array = []
var trail_t := 0.0

func _ready() -> void:
	z_index = 20
	z_as_relative = false

func update(delta: float) -> void:
	if dead:
		return
	age += delta
	life -= delta
	spin += delta * 9.0
	if life <= 0.0:
		if aoe_radius > 0.0 and style == "fireball":
			_explode(global_position)
		dead = true
		return
	if homing and target != null and is_instance_valid(target) and target.alive:
		var want: Vector2 = (target.global_position + Vector2(0, -target.height * 0.45) - global_position).normalized()
		dir = dir.slerp(want, clampf(10.0 * delta, 0.0, 1.0)).normalized()
		if dir == Vector2.ZERO:
			dir = want
	position += dir * speed * delta

	trail_t -= delta
	if trail_t <= 0.0:
		trail_t = 0.025
		trail.append(global_position)
		if trail.size() > 9:
			trail.pop_front()

	var monsters: Array = world.monsters
	var perp := Vector2(-dir.y, dir.x)
	for m in monsters:
		if not is_instance_valid(m) or not m.alive or hit_list.has(m):
			continue
		var mc: Vector2 = m.global_position + Vector2(0, -m.height * 0.42)
		var hit := false
		if style == "wave":
			var rel: Vector2 = mc - global_position
			if absf(rel.dot(dir)) < 46.0 and absf(rel.dot(perp)) < width * 0.5 + 26.0:
				hit = true
		else:
			if mc.distance_to(global_position) < radius + m.height * 0.26 + 10.0:
				hit = true
		if hit:
			hit_list.append(m)
			_hit_monster(m)
			if dead:
				break
	queue_redraw()

func _hit_monster(m: Monster) -> void:
	var dmg: float = world.player_damage(m, mult, crit_chance, global_position)
	if style == "fireball" and aoe_radius > 0.0:
		_explode(global_position)
		return
	if style == "soulwave" or style == "talisman" or style == "bolt":
		world.fx.sparks(global_position, color, 5, 190.0, 3.5, true)
	if pierce > 0:
		pierce -= 1
	else:
		dead = true
		queue_free()

func _explode(pos: Vector2) -> void:
	if dead:
		return
	dead = true
	world.fx.glow(pos, aoe_radius * 1.15, Color(1.0, 0.55, 0.15), 0.4)
	world.fx.ring(pos, aoe_radius * 0.4, Color(1.0, 0.6, 0.2), 0.35, 8.0, 90.0)
	world.fx.sparks(pos, Color(1.0, 0.65, 0.2), 16, 360.0, 5.0, true)
	world.fx.sparks(pos, Color(1.0, 0.9, 0.5), 8, 220.0, 4.0)
	world.add_shake(5.0)
	Sfx.play("fire", -3.0)
	for m in world.monsters:
		if not is_instance_valid(m) or not m.alive:
			continue
		var mc: Vector2 = m.global_position + Vector2(0, -m.height * 0.35)
		if mc.distance_to(pos) <= aoe_radius + m.height * 0.2 and not hit_list.has(m):
			hit_list.append(m)
			world.player_damage(m, mult, crit_chance, pos)
	queue_free()

func _draw() -> void:
	if style == "wave":
		# 영혼검진: 초승달 모양 검기
		draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
		var c1 := Color(color.r, color.g, color.b, 0.85)
		var c2 := Color(1, 1, 1, 0.9)
		draw_arc(Vector2(-34, 0), width * 0.55, -1.15, 1.15, 32, Color(color.r, color.g, color.b, 0.35), 26.0, true)
		draw_arc(Vector2(-34, 0), width * 0.55, -1.05, 1.05, 32, c1, 12.0, true)
		draw_arc(Vector2(-34, 0), width * 0.55, -0.9, 0.9, 28, c2, 4.0, true)
		return
	# 잔상
	for i in trail.size():
		var tp: Vector2 = trail[i] - position
		var a: float = float(i + 1) / float(trail.size() + 1)
		draw_circle(tp, radius * 0.75 * a, Color(color.r, color.g, color.b, 0.22 * a))
	match style:
		"fireball":
			draw_circle(Vector2.ZERO, radius * 1.9, Color(1.0, 0.4, 0.1, 0.28))
			draw_circle(Vector2.ZERO, radius * 1.25, Color(1.0, 0.55, 0.15, 0.75))
			draw_circle(Vector2.ZERO, radius * 0.75, Color(1.0, 0.85, 0.4, 0.95))
			draw_circle(Vector2.ZERO, radius * 0.35, Color(1.0, 1.0, 0.9, 1.0))
		"talisman":
			draw_set_transform(Vector2.ZERO, spin, Vector2.ONE)
			draw_rect(Rect2(-10, -16, 20, 32), Color(1.0, 0.88, 0.35, 1.0))
			draw_rect(Rect2(-7, -12, 14, 5), Color(0.85, 0.15, 0.1, 1.0))
			draw_rect(Rect2(-7, -2, 14, 3), Color(0.85, 0.15, 0.1, 1.0))
			draw_rect(Rect2(-4, 5, 8, 8), Color(0.85, 0.15, 0.1, 1.0))
			draw_rect(Rect2(-10, -16, 20, 32), Color(1.0, 0.95, 0.7, 0.9), false, 2.0)
		_:
			var c: Color = color
			draw_circle(Vector2.ZERO, radius * 1.6, Color(c.r, c.g, c.b, 0.3))
			draw_circle(Vector2.ZERO, radius * 0.95, c)
			draw_circle(Vector2.ZERO, radius * 0.5, Color(1, 1, 1, 0.95))

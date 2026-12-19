class_name Loot
extends Node2D
## 전리품 (금화 / 물약 / 장비)

var world = null
var kind := "gold"          # gold, hp, mp, item
var amount := 0
var item: Dictionary = {}
var vel := Vector2.ZERO
var age := 0.0
var picked := false
var base_y := 0.0
var color := Color(1.0, 0.85, 0.3)
var tex: Texture2D = null
var rarity := 0

func setup(p_world, p_kind: String, p_pos: Vector2, p_amount: int = 0, p_item: Dictionary = {}) -> void:
	world = p_world
	kind = p_kind
	amount = p_amount
	item = p_item
	position = p_pos
	base_y = p_pos.y
	var a := randf() * TAU
	vel = Vector2(cos(a), sin(a) * 0.5) * randf_range(70.0, 150.0)
	z_index = 5
	z_as_relative = false
	if kind == "item":
		tex = Ui.texture(GameData.SLOT_ICONS[item["slot"]])
		rarity = int(item.get("rarity", 0))
		color = GameData.RARITY_COLORS[rarity]
	elif kind == "hp":
		color = Color(1.0, 0.32, 0.3)
	elif kind == "mp":
		color = Color(0.4, 0.65, 1.0)

func update(delta: float) -> void:
	if picked or world == null or world.player == null:
		return
	age += delta
	if vel.length() > 4.0:
		position += vel * delta
		vel = vel.move_toward(Vector2.ZERO, 420.0 * delta)
	# 마그네틱: 자동사냥 중에는 넓게, 평소에는 가까이
	var player: Player = world.player
	var dist: float = global_position.distance_to(player.global_position)
	var magnet_r: float = 230.0
	if world.auto_hunt:
		magnet_r = 800.0
	if age > 0.35 and dist < magnet_r and not player.dead:
		var target: Vector2 = player.global_position + Vector2(0, -40)
		var step: float = (640.0 + (1.0 - clampf(dist / magnet_r, 0.0, 1.0)) * 420.0) * delta
		global_position = global_position.move_toward(target, step)
		if global_position.distance_to(target) < 26.0:
			picked = true
			world.pickup_loot(self)
			queue_free()
			return
	# 45초 후 사라짐
	if age > 45.0:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var bob: float = sin(age * 4.0 + position.x * 0.05) * 4.0
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 22.0 if kind != "item" else 26.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var c := color
	match kind:
		"gold":
			draw_circle(Vector2(0, -10 + bob), 12.0, Color(0.9, 0.7, 0.15, 0.35))
			draw_circle(Vector2(0, -10 + bob), 9.0, Color(1.0, 0.84, 0.3))
			draw_circle(Vector2(0, -10 + bob), 5.0, Color(1.0, 0.95, 0.65))
			draw_arc(Vector2(0, -10 + bob), 9.0, 0.0, TAU, 16, Color(0.55, 0.38, 0.08), 2.0, true)
		"hp", "mp":
			# 물약 병
			draw_circle(Vector2(0, -12 + bob), 13.0, Color(c.r, c.g, c.b, 0.3))
			draw_rect(Rect2(-8, -16 + bob, 16, 16), c)
			draw_rect(Rect2(-4, -23 + bob, 8, 7), Color(0.85, 0.82, 0.75))
			draw_rect(Rect2(-3, -25 + bob, 6, 3), Color(0.5, 0.35, 0.2))
			draw_rect(Rect2(-6, -14 + bob, 4, 6), Color(1, 1, 1, 0.5))
		"item":
			# 등급 광선
			var rr: float = 2.0 + rarity * 2.0
			draw_rect(Rect2(-14, -70 + bob, 28, 68), Color(c.r, c.g, c.b, 0.16))
			draw_circle(Vector2(0, -12 + bob), 24.0, Color(c.r, c.g, c.b, 0.25))
			draw_arc(Vector2(0, -12 + bob), 25.0, 0.0, TAU, 24, Color(c.r, c.g, c.b, 0.8), rr, true)
			if tex != null:
				draw_texture_rect(tex, Rect2(-20, -32 + bob, 40, 40), false)

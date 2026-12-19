class_name Fx
extends Node2D
## 파티클 / 데미지 숫자 / 검기 / 낙뢰 등 모든 타격 이펙트를 즉시 그리기로 처리

var items: Array = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	z_index = 60
	z_as_relative = false
	rng.seed = 12345

func _process(delta: float) -> void:
	var i := items.size() - 1
	while i >= 0:
		var it: Dictionary = items[i]
		it["life"] -= delta
		if it["life"] <= 0.0:
			items.remove_at(i)
		else:
			match it["type"]:
				"num":
					it["pos"] += Vector2(it["vx"] * delta, it["vy"] * delta)
					it["vy"] += 120.0 * delta
					it["vx"] *= 0.94
				"spark":
					it["pos"] += it["vel"] * delta
					it["vel"] *= (1.0 - 3.2 * delta)
					it["vel"].y += 140.0 * delta
				"slash":
					it["radius"] += it.get("grow", 260.0) * delta
		i -= 1
	if items.size() > 0:
		queue_redraw()

func _draw() -> void:
	var f := Ui.sans()
	for it in items:
		var t: float = clampf(it["life"] / it["max_life"], 0.0, 1.0)
		match it["type"]:
			"num":
				var size: int = it["size"]
				var col: Color = it["color"]
				col.a = minf(1.0, t * 2.2)
				var pop: float = 1.0 + 0.35 * clampf((it["max_life"] - it["life"]) / 0.09, 0.0, 1.0) if it.get("crit", false) else 1.0
				var txt: String = it["text"]
				var fs := int(size * pop)
				var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var p: Vector2 = it["pos"] - Vector2(w * 0.5, 0)
				draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.05, 0.02, 0.02, col.a))
				draw_string(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			"spark":
				var col2: Color = it["color"]
				col2.a = t
				var p2: Vector2 = it["pos"]
				var s: float = it["size"] * (0.4 + 0.6 * t)
				draw_circle(p2, s, col2)
				if it.get("trail", false):
					draw_line(p2, p2 - it["vel"] * 0.035, col2, s * 1.1, true)
			"ring":
				var col3: Color = it["color"]
				col3.a = t * 0.9
				var r: float = it["radius"] + (1.0 - t) * it.get("grow", 40.0)
				draw_arc(it["pos"], r, 0.0, TAU, 48, col3, it.get("width", 5.0) * t + 1.0, true)
			"slash":
				var col4: Color = it["color"]
				col4.a = t * 0.95
				var ang: float = it["angle"]
				var half: float = deg_to_rad(it["arc"]) * 0.5
				draw_arc(it["pos"], it["radius"], ang - half, ang + half, 28, col4, it.get("width", 16.0) * (0.35 + 0.65 * t), true)
				var col5 := Color(1, 1, 1, t * 0.85)
				draw_arc(it["pos"], it["radius"], ang - half * 0.86, ang + half * 0.86, 24, col5, it.get("width", 16.0) * 0.3 * t + 1.0, true)
			"glow":
				var col6: Color = it["color"]
				col6.a = t * 0.55
				draw_circle(it["pos"], it["radius"] * (1.15 - 0.3 * t), col6)
				var col7 := Color(col6.r, col6.g, col6.b, t * 0.85)
				draw_arc(it["pos"], it["radius"] * (1.15 - 0.3 * t) * 0.92, 0.0, TAU, 32, col7, 3.0, true)
			"lightning":
				var col8: Color = it["color"]
				col8.a = minf(1.0, t * 1.6)
				var pts: PackedVector2Array = it["points"]
				if pts.size() >= 2:
					draw_polyline(pts, Color(col8.r, col8.g, col8.b, col8.a * 0.45), 14.0, true)
					draw_polyline(pts, col8, 5.0, true)
					draw_polyline(pts, Color(1, 1, 1, col8.a), 2.0, true)
			"pillar":
				var col9: Color = it["color"]
				col9.a = t * 0.8
				var rad: float = it["radius"]
				var h: float = 190.0 * (0.5 + 0.5 * t)
				var c: Vector2 = it["pos"]
				draw_rect(Rect2(c.x - rad * 0.55, c.y - h, rad * 1.1, h), Color(col9.r, col9.g, col9.b, col9.a * 0.5))
				draw_rect(Rect2(c.x - rad * 0.25, c.y - h * 1.1, rad * 0.5, h * 1.1), Color(1.0, 0.9, 0.55, col9.a * 0.7))
				draw_circle(Vector2(c.x, c.y), rad * (0.95 + 0.15 * (1.0 - t)), Color(col9.r, col9.g, col9.b, col9.a * 0.35))
				draw_arc(Vector2(c.x, c.y), rad, 0.0, TAU, 32, Color(col9.r, col9.g, col9.b, col9.a), 4.0, true)
			"xmark":
				var col10: Color = it["color"]
				col10.a = t
				var c2: Vector2 = it["pos"]
				var r2: float = it["radius"]
				draw_line(c2 + Vector2(-r2, -r2), c2 + Vector2(r2, r2), col10, it.get("width", 5.0), true)
				draw_line(c2 + Vector2(-r2, r2), c2 + Vector2(r2, -r2), col10, it.get("width", 5.0), true)
			"telegraph":
				var col11: Color = it["color"]
				var c3: Vector2 = it["pos"]
				var r3: float = it["radius"]
				var prog: float = 1.0 - t
				draw_circle(c3, r3, Color(col11.r, col11.g, col11.b, 0.12 + 0.10 * prog))
				draw_circle(c3, r3 * prog, Color(col11.r, col11.g, col11.b, 0.22))
				draw_arc(c3, r3, 0.0, TAU, 48, Color(col11.r, col11.g, col11.b, 0.85), 4.0, true)
				draw_arc(c3, r3 * prog, 0.0, TAU, 40, Color(1.0, 0.85, 0.7, 0.8), 3.0, true)

func _add(it: Dictionary) -> void:
	it["max_life"] = it["life"]
	items.append(it)

func popup(pos: Vector2, text: String, color: Color, size: int = 26, crit: bool = false) -> void:
	_add({"type": "num", "pos": pos + Vector2(rng.randf_range(-14, 14), rng.randf_range(-8, 4)), "text": text, "color": color, "size": size, "crit": crit, "life": 0.85 if crit else 0.7, "vx": rng.randf_range(-22, 22), "vy": -115.0 if crit else -92.0})

func sparks(pos: Vector2, color: Color, count: int = 8, speed: float = 230.0, size: float = 4.0, trail: bool = false) -> void:
	for i in count:
		var a := rng.randf_range(0.0, TAU)
		var sp := speed * rng.randf_range(0.35, 1.0)
		_add({"type": "spark", "pos": pos + Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10)), "vel": Vector2(cos(a), sin(a) * 0.8 - 0.25) * sp, "color": color, "size": size * rng.randf_range(0.6, 1.3), "life": rng.randf_range(0.22, 0.5), "trail": trail})

func ring(pos: Vector2, radius: float, color: Color, life: float = 0.35, width: float = 5.0, grow: float = 46.0) -> void:
	_add({"type": "ring", "pos": pos, "radius": radius, "color": color, "life": life, "width": width, "grow": grow})

func slash(pos: Vector2, angle: float, radius: float, arc_deg: float, color: Color, life: float = 0.22, width: float = 16.0, grow: float = 200.0) -> void:
	_add({"type": "slash", "pos": pos, "angle": angle, "radius": radius, "arc": arc_deg, "color": color, "life": life, "width": width, "grow": grow})

func glow(pos: Vector2, radius: float, color: Color, life: float = 0.4) -> void:
	_add({"type": "glow", "pos": pos, "radius": radius, "color": color, "life": life})

func lightning(from: Vector2, to: Vector2, color: Color, life: float = 0.3) -> void:
	var pts := PackedVector2Array()
	var n := 8
	var dir := to - from
	var perp := Vector2(-dir.y, dir.x).normalized()
	for i in n + 1:
		var t := float(i) / n
		var p := from.lerp(to, t)
		if i > 0 and i < n:
			p += perp * rng.randf_range(-26.0, 26.0)
		pts.append(p)
	_add({"type": "lightning", "points": pts, "color": color, "life": life})

func pillar(pos: Vector2, radius: float, color: Color, life: float = 0.5) -> void:
	_add({"type": "pillar", "pos": pos, "radius": radius, "color": color, "life": life})

func xmark(pos: Vector2, radius: float, color: Color, life: float = 0.35) -> void:
	_add({"type": "xmark", "pos": pos, "radius": radius, "color": color, "life": life})

func telegraph(pos: Vector2, radius: float, color: Color, life: float = 0.8) -> void:
	_add({"type": "telegraph", "pos": pos, "radius": radius, "color": color, "life": life})

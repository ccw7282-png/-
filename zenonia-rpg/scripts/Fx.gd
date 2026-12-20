class_name Fx
extends Node2D
## 이펙트/텔레그래프/투사체/드랍/포탈/NPC 렌더 (월드 좌표계, 최상단)

var world = null
var font: Font
var font_b: Font
var texts: Array = []       # {pos, text, color, t, life, scale, vy}
var slashes: Array = []     # {pos, dir, color, radius, arc, t, life, kind}
var beams: Array = []       # {p0, p1, color, width, t, life}
var bolts: Array = []       # {pts, color, t, life}
var particles: Array = []   # {pos, vel, color, size, t, life}
var rings: Array = []       # {pos, color, r, r2, t, life, width}
var afterimages: Array = [] # {tex, pos, flip, rot, scale, color, t, life}
var npc_tex := {}
var portal_tex: Texture2D = null
var time := 0.0

func setup(p_world) -> void:
	world = p_world
	z_index = 2000
	z_as_relative = false
	font = load("res://assets/fonts/NotoSansKR.ttf")
	font_b = font
	for k in ["smith", "shop", "elder", "tower", "save", "hellguide", "black"]:
		var p := "res://assets/img/npc_%s.png" % k
		if ResourceLoader.exists(p): npc_tex[k] = load(p)
	if ResourceLoader.exists("res://assets/img/obj_portal.png"):
		portal_tex = load("res://assets/img/obj_portal.png")

func spawn_afterimage(tex: Texture2D, pos: Vector2, flip: bool, rot: float, scale: float, color: Color, life: float = 0.2) -> void:
	if tex == null: return
	afterimages.append({"tex": tex, "pos": pos, "flip": flip, "rot": rot, "scale": scale, "color": color, "t": 0.0, "life": life})
	if afterimages.size() > 36: afterimages.pop_front()

func spawn_text(pos: Vector2, text: String, color: Color = Color(1, 1, 1), scale: float = 1.0) -> void:
	texts.append({"pos": pos, "text": text, "color": color, "t": 0.0, "life": 0.85, "scale": scale, "vx": randf_range(-18, 18)})
	if texts.size() > 60: texts.pop_front()

func spawn_slash(pos: Vector2, dir: Vector2, color: Color, radius: float, arc_deg: float = 130.0, kind: String = "slash") -> void:
	slashes.append({"pos": pos, "dir": dir.angle(), "color": color, "radius": radius, "arc": deg_to_rad(arc_deg), "t": 0.0, "life": 0.24, "kind": kind})

func spawn_beam(p0: Vector2, p1: Vector2, color: Color, width: float, life: float = 0.28) -> void:
	beams.append({"p0": p0, "p1": p1, "color": color, "width": width, "t": 0.0, "life": life})

func spawn_bolt(pts: Array, color: Color, life: float = 0.3) -> void:
	bolts.append({"pts": pts, "color": color, "t": 0.0, "life": life})

func spawn_particles(pos: Vector2, color: Color, n: int = 8, spd: float = 240.0, size: float = 5.0) -> void:
	for _i in n:
		var a := randf() * TAU
		var v := Vector2.from_angle(a) * randf_range(spd * 0.4, spd)
		particles.append({"pos": pos, "vel": v, "color": color, "size": randf_range(size * 0.5, size), "t": 0.0, "life": randf_range(0.25, 0.55)})
	if particles.size() > 220: particles = particles.slice(particles.size() - 220)

func spawn_ring(pos: Vector2, color: Color, r: float, r2: float, life: float = 0.4, width: float = 6.0, style: String = "plain") -> void:
	rings.append({"pos": pos, "color": color, "r": r, "r2": r2, "t": 0.0, "life": life, "width": width, "style": style})

func spawn_cast_aura(pos: Vector2, color: Color) -> void:
	## v0.3.0: 스킬 발동 오라 — 이중 링 + 회전 룬 틱 + 상승 불꽃 파티클
	spawn_ring(pos + Vector2(0, 6), color, 18.0, 118.0, 0.42, 9.0, "cast")
	spawn_ring(pos + Vector2(0, 6), Color(1, 1, 1), 8.0, 72.0, 0.30, 5.0, "cast")
	for i in 10:
		var a := randf() * TAU
		var v := Vector2.from_angle(a) * randf_range(40.0, 130.0) + Vector2(0, -randf_range(60.0, 150.0))
		particles.append({"pos": pos + Vector2(randf_range(-18, 18), randf_range(-26, 6)), "vel": v, "color": color.lerp(Color(1, 1, 1), 0.35), "size": randf_range(3.0, 6.0), "t": 0.0, "life": randf_range(0.3, 0.6)})

func _process(delta: float) -> void:
	time += delta
	for t in texts:
		t["t"] += delta; t["pos"].y -= 46.0 * delta; t["pos"].x += float(t["vx"]) * delta
	texts = texts.filter(func(t): return t["t"] < t["life"])
	for s in slashes: s["t"] += delta
	slashes = slashes.filter(func(s): return s["t"] < s["life"])
	for b in beams: b["t"] += delta
	beams = beams.filter(func(b): return b["t"] < b["life"])
	for b in bolts: b["t"] += delta
	bolts = bolts.filter(func(b): return b["t"] < b["life"])
	for r in rings: r["t"] += delta
	rings = rings.filter(func(r): return r["t"] < r["life"])
	for a in afterimages: a["t"] += delta
	afterimages = afterimages.filter(func(a): return a["t"] < a["life"])
	for p in particles:
		p["t"] += delta; p["pos"] += p["vel"] * delta; p["vel"] *= (1.0 - 2.6 * delta)
	particles = particles.filter(func(p): return p["t"] < p["life"])
	queue_redraw()

func _draw() -> void:
	if world == null: return
	_draw_gates()
	_draw_npcs()
	_draw_hazards()
	_draw_telegraphs()
	_draw_loots()
	_draw_projectiles()
	_draw_afterimages()
	_draw_player_skill_fx()
	_draw_effects()
	_draw_texts()

func _draw_gates() -> void:
	for g in world.active_gates():
		var pos: Vector2 = g["pos"]
		var col: Color = g.get("color", Color(0.45, 0.8, 1.0))
		var open: bool = bool(g.get("open", true))
		if not open: col = Color(0.6, 0.3, 0.3)
		var pulse := 0.5 + 0.5 * sin(time * 3.4 + pos.x * 0.01)
		draw_set_transform(pos + Vector2(0, 22), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 54.0 + pulse * 6.0, Color(col.r, col.g, col.b, 0.30))
		draw_arc(Vector2.ZERO, 56.0, 0, TAU, 24, Color(col.r, col.g, col.b, 0.85), 4.0)
		draw_arc(Vector2.ZERO, 40.0, time * 1.6, time * 1.6 + PI * 1.2, 16, Color(1, 1, 1, 0.5), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if portal_tex != null:
			var ps := 0.64
			var pw: float = float(portal_tex.get_width()) * ps
			var ph: float = float(portal_tex.get_height()) * ps
			var bob := sin(time * 2.2 + pos.x * 0.01) * 1.6
			var tint := Color(1, 1, 1, 1) if open else Color(0.62, 0.42, 0.46, 0.92)
			draw_texture_rect(portal_tex, Rect2(pos.x - pw * 0.5, pos.y + 34.0 - ph + bob, pw, ph), false, tint)
		else:
			draw_circle(pos, 40.0, Color(col.r, col.g, col.b, 0.5))
		var label: String = g["label"]
		var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var ly: float = maxf(26.0, pos.y - 108.0)
		draw_string_outline(font, Vector2(pos.x - tw * 0.5, ly), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0.05, 0.04, 0.1, 0.9))
		draw_string(font, Vector2(pos.x - tw * 0.5, ly), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.92, 0.96, 1.0))

func _draw_npcs() -> void:
	for n in world.npcs:
		var pos: Vector2 = n["pos"]
		var col: Color = n.get("color", Color(1.0, 0.85, 0.4))
		var bob := sin(time * 2.0 + pos.x * 0.02) * 2.0
		var kind: String = str(n.get("kind", ""))
		var tex: Texture2D = npc_tex.get(kind)
		# 발밑 반투명 타원 그림자
		draw_set_transform(pos + Vector2(0, 6), 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, 30.0, Color(0, 0, 0, 0.36))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var top_y := pos.y - 108.0
		if tex != null:
			var sc := 0.5 if kind != "save" else 0.46
			var dw: float = float(tex.get_width()) * sc
			var dh: float = float(tex.get_height()) * sc
			var dx: float = pos.x - dw * 0.5
			var dy: float = pos.y + 8.0 - dh + bob
			draw_texture_rect(tex, Rect2(dx, dy, dw, dh), false)
			top_y = dy + 2.0
		else:
			draw_circle(pos + Vector2(0, 4 + bob), 20.0, col)
			draw_arc(pos + Vector2(0, 4 + bob), 20.0, 0, TAU, 20, Color(0.08, 0.06, 0.14), 4.0)
			draw_circle(pos + Vector2(0, -22 + bob), 15.0, Color(1.0, 0.86, 0.7))
			draw_arc(pos + Vector2(0, -22 + bob), 15.0, 0, TAU, 18, Color(0.08, 0.06, 0.14), 4.0)
			if kind in ["smith", "shop", "elder", "tower", "hellguide"]:
				draw_rect(Rect2(pos.x - 16, pos.y - 40 + bob, 32, 8), col.darkened(0.3))
			draw_circle(pos + Vector2(-5, -23 + bob), 2.4, Color(0.1, 0.08, 0.16))
			draw_circle(pos + Vector2(5, -23 + bob), 2.4, Color(0.1, 0.08, 0.16))
		var label: String = n["name"]
		var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		# v0.3.0: NPC별 라벨 오프셋/위치(위·아래·좌우) + 가독성 배경 플레이트
		var ldx: float = float(n.get("label_dx", 0.0))
		var ldy: float = float(n.get("label_dy", 0.0))
		var below: bool = bool(n.get("label_below", false))
		var side: String = str(n.get("label_side", ""))
		var lx: float = pos.x + ldx
		var ly: float = (pos.y + 44.0 + ldy) if below else (top_y - 28.0 + ldy)
		var lalign: String = "center"
		if side == "right":
			lx = pos.x + 62.0 + tw * 0.5 + ldx; ly = top_y + 22.0 + ldy; lalign = "right"
		elif side == "left":
			lx = pos.x - 62.0 - tw * 0.5 + ldx; ly = top_y + 22.0 + ldy; lalign = "left"
		var plate := Rect2(lx - tw * 0.5 - 8.0, ly - 15.5, tw + 16.0, 22.0)
		draw_style_box(_npc_plate(), plate)
		draw_string_outline(font, Vector2(lx - tw * 0.5, ly), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 3, Color(0.05, 0.04, 0.1, 0.9))
		draw_string(font, Vector2(lx - tw * 0.5, ly), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.95, 0.75))
		if n.get("mark", "") != "":
			var mk: String = n["mark"]
			var w2: float = font.get_string_size(mk, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var my: float = (ly + 18.0) if below else (ly + 19.0)
			var mx: float = lx - w2 * 0.5
			draw_string_outline(font, Vector2(mx, my), mk, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0.05, 0.04, 0.1, 0.85))
			draw_string(font, Vector2(mx, my), mk, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.72, 0.95, 1.0, 0.95))

var _plate_box: StyleBoxFlat = null
func _npc_plate() -> StyleBoxFlat:
	if _plate_box == null:
		_plate_box = StyleBoxFlat.new()
		_plate_box.bg_color = Color(0.05, 0.05, 0.11, 0.62)
		_plate_box.border_color = Color(0.95, 0.82, 0.45, 0.45)
		_plate_box.set_border_width_all(1)
		_plate_box.set_corner_radius_all(6)
	return _plate_box

func _draw_telegraphs() -> void:
	for tg in world.telegraphs:
		var k: float = clampf(float(tg["t"]) / maxf(float(tg["delay"]), 0.01), 0.0, 1.0)
		var col: Color = tg["color"]
		var pulse := 0.5 + 0.5 * sin(time * 18.0)
		match tg["shape"]:
			"circle", "nova":
				var pos: Vector2 = tg["pos"]; var r: float = tg["radius"]
				draw_set_transform(pos, 0.0, Vector2(1.0, 0.62))
				draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.16 + 0.12 * k))
				draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(col.r, col.g, col.b, 0.9), 4.0)
				draw_arc(Vector2.ZERO, r * k, 0, TAU, 40, Color(1.0, 0.9, 0.85, 0.85), 5.0 + pulse * 2.0)
				draw_arc(Vector2.ZERO, r * maxf(0.02, k - 0.08), 0, TAU, 36, Color(1, 0.35, 0.3, 0.5), 3.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				if tg.get("kind", "") == "firepool":
					draw_arc(pos + Vector2(0, 10), r * 0.9, 0, TAU, 30, Color(1.0, 0.5, 0.1, 0.35), 3.0)
			"line":
				var o: Vector2 = tg["origin"]; var ang: float = tg["angle"]; var ln: float = tg["radius"]; var wd: float = tg["width"]
				var d := Vector2.from_angle(ang)
				var n := Vector2(-d.y, d.x)
				var pts := PackedVector2Array([o + n * wd * 0.5, o + d * ln + n * wd * 0.5, o + d * ln - n * wd * 0.5, o - n * wd * 0.5])
				draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.2 + 0.14 * k))
				draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(col.r, col.g, col.b, 0.9), 4.0)
				var p2 := o + d * ln * k
				draw_line(o, p2, Color(1.0, 0.8, 0.75, 0.55), wd * 0.5)
			"cone":
				var o2: Vector2 = tg["origin"]; var ang2: float = tg["angle"]; var ln2: float = tg["radius"]; var arc2: float = deg_to_rad(float(tg.get("arc", 60.0)))
				var pts2 := PackedVector2Array([o2])
				var steps := 14
				for i in steps + 1:
					var a := ang2 - arc2 * 0.5 + arc2 * float(i) / float(steps)
					pts2.append(o2 + Vector2.from_angle(a) * ln2)
				draw_colored_polygon(pts2, Color(col.r, col.g, col.b, 0.2 + 0.12 * k))
				draw_polyline(PackedVector2Array([o2, o2 + Vector2.from_angle(ang2 - arc2 * 0.5) * ln2]), Color(col.r, col.g, col.b, 0.9), 4.0)
				draw_polyline(PackedVector2Array([o2, o2 + Vector2.from_angle(ang2 + arc2 * 0.5) * ln2]), Color(col.r, col.g, col.b, 0.9), 4.0)
				draw_arc(o2, ln2 * k, ang2 - arc2 * 0.5, ang2 + arc2 * 0.5, 18, Color(1.0, 0.85, 0.8, 0.7), 4.0)
			"cross":
				var cpos: Vector2 = tg["pos"]; var ln3: float = tg["radius"]; var wd3: float = float(tg.get("width", 56.0))
				for i in 2:
					if i == 0:
						draw_rect(Rect2(cpos.x - ln3, cpos.y - wd3 * 0.5, ln3 * 2.0, wd3), Color(col.r, col.g, col.b, 0.22 + 0.1 * k))
						draw_rect(Rect2(cpos.x - ln3 * k, cpos.y - wd3 * 0.5, ln3 * 2.0 * k, wd3), Color(1.0, 0.8, 0.75, 0.3))
					else:
						draw_rect(Rect2(cpos.x - wd3 * 0.5, cpos.y - ln3, wd3, ln3 * 2.0), Color(col.r, col.g, col.b, 0.22 + 0.1 * k))
						draw_rect(Rect2(cpos.x - wd3 * 0.5, cpos.y - ln3 * k, wd3, ln3 * 2.0 * k), Color(1.0, 0.8, 0.75, 0.3))
				draw_rect(Rect2(cpos.x - ln3, cpos.y - wd3 * 0.5, ln3 * 2.0, wd3), Color(col.r, col.g, col.b, 0.8), false, 3.0)
				draw_rect(Rect2(cpos.x - wd3 * 0.5, cpos.y - ln3, wd3, ln3 * 2.0), Color(col.r, col.g, col.b, 0.8), false, 3.0)

func _draw_hazards() -> void:
	for h in world.hazards:
		var pos: Vector2 = h["pos"]; var r: float = h["radius"]; var col: Color = h["color"]
		var k: float = clampf(float(h["t"]) / maxf(float(h["life"]), 0.01), 0.0, 1.0)
		draw_set_transform(pos, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.22))
		draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(col.r, col.g, col.b, 0.85), 4.0)
		if h["kind"] == "tornado":
			for i in 3:
				var rr := r * (0.4 + 0.28 * i)
				draw_arc(Vector2.ZERO + Vector2(0, -30 - i * 26), rr, time * 9.0 + i, time * 9.0 + i + 4.2, 14, Color(col.r, col.g, col.b, 0.8), 5.0)
		elif h["kind"] == "blood":
			draw_circle(Vector2.ZERO, r * 0.7 * (1.0 - k * 0.2), Color(0.9, 0.1, 0.2, 0.16))
			for i in 6:
				var a := i * TAU / 6.0 + time * 1.5
				draw_circle(Vector2.from_angle(a) * r * 0.55, 9.0, Color(1.0, 0.25, 0.35, 0.7))
		else:
			draw_circle(Vector2.ZERO, r * 0.65 * (0.9 + 0.1 * sin(time * 12.0)), Color(1.0, 0.6, 0.2, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_loots() -> void:
	for l in world.loots:
		var pos: Vector2 = l["pos"]
		var t: float = l["t"]
		var pop: float = clampf(t / 0.25, 0.0, 1.0)
		var bob := sin(time * 4.0 + pos.x * 0.05) * 3.0
		if l["kind"] == "gold":
			draw_circle(pos + Vector2(0, 10), 9.0, Color(0, 0, 0, 0.25))
			draw_circle(pos + Vector2(0, -4 + bob), 9.0 * pop, Color(1.0, 0.84, 0.25))
			draw_arc(pos + Vector2(0, -4 + bob), 9.0 * pop, 0, TAU, 14, Color(0.5, 0.35, 0.05), 2.0)
		elif l["kind"] == "zen":
			draw_circle(pos + Vector2(0, -4 + bob), 11.0 * pop, Color(0.65, 0.35, 1.0))
			draw_arc(pos + Vector2(0, -4 + bob), 11.0 * pop, 0, TAU, 14, Color(1, 1, 1, 0.8), 2.0)
			var zt := "Z"
			draw_string(font, pos + Vector2(-6, 1 + bob), zt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
		elif l["kind"] == "item":
			var it: Dictionary = l["item"]
			var rc: Color = GameData.RARITY_COLOR.get(it.get("rarity", "normal"), Color(1, 1, 1))
			draw_circle(pos + Vector2(0, 10), 12.0, Color(0, 0, 0, 0.25))
			draw_circle(pos + Vector2(0, -6 + bob), 20.0, Color(rc.r, rc.g, rc.b, 0.22))
			var pts := PackedVector2Array([pos + Vector2(0, -16 + bob), pos + Vector2(10, -6 + bob), pos + Vector2(0, 6 + bob), pos + Vector2(-10, -6 + bob)])
			draw_colored_polygon(pts, rc)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.08, 0.06, 0.14), 2.5)
			var nm: String = ("? " if bool(it.get("unidentified", false)) else "") + str(it.get("name", "장비"))
			var tw: float = font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string_outline(font, pos + Vector2(-tw * 0.5, -24 + bob), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.05, 0.04, 0.1, 0.9))
			draw_string(font, pos + Vector2(-tw * 0.5, -24 + bob), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, rc)

func _proj_style(p: Dictionary) -> String:
	var kind: String = str(p.get("kind", ""))
	if kind.begins_with("fairy_"): return kind.substr(6)
	match kind:
		"bullet": return "bullet"
		"orb": return "psi"
		"grenade": return "flame"
		"beam": return "glow"
	if str(p.get("team", "enemy")) == "player": return "glow"
	var col: Color = p.get("color", Color(1.0, 0.5, 0.3))
	var h: float = col.h * 360.0
	if h < 32.0 or h >= 330.0: return "flame"
	if h < 75.0: return "holy"
	if h < 165.0: return "venom"
	if h < 215.0: return "frost"
	if h < 300.0: return "dark"
	return "flame"

func _style_color(st: String, col: Color) -> Color:
	match st:
		"flame": return Color(1.0, 0.45, 0.12).lerp(col, 0.45)
		"dark": return Color(0.62, 0.22, 1.0).lerp(col, 0.5)
		"thunder": return Color(0.45, 0.8, 1.0).lerp(col, 0.35)
		"frost", "water": return Color(0.4, 0.85, 1.0).lerp(col, 0.35)
		"holy": return Color(1.0, 0.88, 0.45).lerp(col, 0.4)
		"venom": return Color(0.45, 1.0, 0.35).lerp(col, 0.45)
		"psi": return Color(0.35, 0.92, 1.0).lerp(col, 0.4)
		"bullet": return Color(1.0, 0.8, 0.3).lerp(col, 0.35)
	return col

func _draw_proj_trail(p: Dictionary, st: String, col: Color, r: float) -> void:
	var trail: Array = p.get("trail", [])
	var hc: Color = _style_color(st, col)
	var n: int = trail.size()
	for i in n:
		var k: float = float(i + 1) / float(n + 1)
		var tp: Vector2 = trail[i]
		var tr: float = r * (0.32 + 0.85 * k)
		draw_circle(tp, tr * 1.85, Color(hc.r, hc.g, hc.b, 0.07 * k))
		draw_circle(tp, tr * 0.95, Color(hc.r, hc.g, hc.b, 0.22 * k))
		match st:
			"flame":
				if i % 2 == 0:
					draw_circle(tp + Vector2(sin(time * 20.0 + i * 1.7), cos(time * 17.0 + i)) * r * 0.55, r * 0.34, Color(1.0, 0.82, 0.36, 0.55 * k))
			"dark":
				draw_circle(tp, tr * 0.68, Color(0.1, 0.02, 0.18, 0.45 * k))
				draw_arc(tp, tr * 1.15, time * 3.0 + i, time * 3.0 + i + 2.0, 10, Color(hc.r, hc.g, hc.b, 0.35 * k), 2.0)
			"thunder":
				if i % 2 == 1:
					var off := Vector2(sin(i * 3.1 + time * 30.0), cos(i * 2.3 + time * 27.0)) * r * 0.95
					draw_polyline(PackedVector2Array([tp, tp + off * 0.5 + Vector2(randf_range(-4, 4), randf_range(-4, 4)), tp + off]), Color(0.78, 0.92, 1.0, 0.6 * k), 2.0)
			"psi":
				if i % 2 == 0:
					draw_arc(tp, tr * 1.3, time * 8.0 + i, time * 8.0 + i + 1.6, 8, Color(0.65, 0.96, 1.0, 0.38 * k), 2.0)
			"frost", "water", "holy":
				if i % 2 == 0:
					draw_circle(tp + Vector2.from_angle(time * 2.0 + i * 1.3) * r * 0.85, r * 0.24, Color(0.9, 0.98, 1.0, 0.5 * k))
			"venom":
				if i % 2 == 0:
					draw_circle(tp + Vector2(randf_range(-r, r), randf_range(-r, r)) * 0.6, r * 0.2, Color(0.85, 1.0, 0.6, 0.5 * k))

func _draw_projectiles() -> void:
	for p in world.projectiles:
		var pos: Vector2 = p["pos"]; var r: float = p["radius"]
		var col: Color = p["color"]
		var vel: Vector2 = p["vel"]
		var dir: Vector2 = vel.normalized() if vel.length() > 1.0 else Vector2.RIGHT
		var st: String = _proj_style(p)
		var seed_v: float = float(p.get("seed", 0.0))
		var pulse: float = 0.5 + 0.5 * sin(time * 11.0 + seed_v)
		var hc: Color = _style_color(st, col)
		_draw_proj_trail(p, st, col, r)
		# 후광 (3중 글로우)
		draw_circle(pos, r * (2.55 + 0.25 * pulse), Color(hc.r, hc.g, hc.b, 0.10))
		draw_circle(pos, r * (1.88 + 0.18 * pulse), Color(hc.r, hc.g, hc.b, 0.17))
		draw_circle(pos, r * 1.32, Color(hc.r, hc.g, hc.b, 0.30))
		match st:
			"flame":
				for i in 3:
					var a: float = dir.angle() + PI + sin(time * 16.0 + i * 2.1 + seed_v) * 0.55
					var tip: Vector2 = pos + Vector2.from_angle(a) * r * (1.65 + 0.4 * sin(time * 13.0 + i * 1.9))
					var side: Vector2 = Vector2.from_angle(a + PI * 0.5) * r * 0.55
					draw_colored_polygon(PackedVector2Array([pos + side, tip, pos - side]), Color(1.0, 0.55 + 0.12 * i, 0.12, 0.5))
				draw_circle(pos, r * 0.98, col)
				draw_circle(pos, r * 0.82, Color(1.0, 0.72, 0.25, 0.95))
				draw_circle(pos, r * 0.5, Color(1.0, 0.97, 0.82))
				draw_arc(pos, r * 0.98, 0, TAU, 18, Color(0.5, 0.12, 0.02, 0.75), 2.5)
			"dark":
				draw_circle(pos, r * 1.05, Color(0.15, 0.04, 0.27, 0.96))
				draw_circle(pos, r * 0.78, Color(0.36, 0.1, 0.55, 0.95))
				draw_arc(pos, r * 1.03, time * 3.0 + seed_v, time * 3.0 + seed_v + PI * 1.25, 16, Color(0.85, 0.5, 1.0, 0.9), 3.0)
				draw_arc(pos, r * 0.72, -time * 4.2, -time * 4.2 + PI * 0.9, 12, Color(1.0, 0.75, 1.0, 0.85), 2.5)
				draw_circle(pos, r * 0.34, Color(1.0, 0.86, 1.0, 0.95))
				for i in 2:
					var ang: float = time * 5.0 * (1.0 if i == 0 else -1.0) + seed_v + PI * i
					draw_circle(pos + Vector2.from_angle(ang) * r * 1.45, r * 0.24, Color(0.78, 0.42, 1.0, 0.88))
			"thunder":
				draw_circle(pos, r * 1.0, Color(0.45, 0.72, 1.0, 0.92))
				draw_circle(pos, r * 0.62, Color(0.93, 0.98, 1.0))
				for i in 3:
					var a0: float = randf() * TAU
					var p1: Vector2 = pos + Vector2.from_angle(a0) * r * (1.25 + 0.4 * pulse)
					var mid: Vector2 = (pos + p1) * 0.5 + Vector2(randf_range(-6, 6), randf_range(-6, 6))
					var lp := PackedVector2Array([pos + Vector2.from_angle(a0) * r * 0.4, mid, p1])
					draw_polyline(lp, Color(0.78, 0.93, 1.0, 0.9), 2.6)
					draw_polyline(lp, Color(1, 1, 1, 0.85), 1.2)
				draw_arc(pos, r * 1.28 + 3.0 * sin(time * 20.0 + seed_v), 0, TAU, 14, Color(0.78, 0.9, 1.0, 0.65), 2.0)
			"frost", "water":
				draw_circle(pos, r * 0.95, col)
				draw_circle(pos, r * 0.65, Color(0.85, 0.97, 1.0, 0.95))
				for i in 3:
					var a2: float = time * 3.0 + i * TAU / 3.0 + seed_v
					var c2: Vector2 = pos + Vector2.from_angle(a2) * r * 1.3
					var s2: float = r * 0.32
					var dd: Vector2 = Vector2.from_angle(a2 + PI * 0.5) * s2
					var ff: Vector2 = Vector2.from_angle(a2) * s2 * 1.2
					draw_colored_polygon(PackedVector2Array([c2 + dd, c2 + ff, c2 - dd, c2 - ff]), Color(0.82, 0.96, 1.0, 0.88))
				draw_arc(pos, r * 1.26, time * 2.0 + seed_v, time * 2.0 + seed_v + PI, 12, Color(0.78, 0.95, 1.0, 0.62), 2.0)
			"holy":
				draw_circle(pos, r * 0.98, Color(1.0, 0.9, 0.55, 0.95))
				draw_circle(pos, r * 0.6, Color(1, 1, 0.95))
				var l: float = r * (1.45 + 0.2 * pulse)
				draw_line(pos - Vector2(l, 0), pos + Vector2(l, 0), Color(1, 1, 0.9, 0.7), 2.5)
				draw_line(pos - Vector2(0, l), pos + Vector2(0, l), Color(1, 1, 0.9, 0.7), 2.5)
			"venom":
				draw_circle(pos, r, col)
				draw_circle(pos, r * 0.78, Color(0.7, 1.0, 0.45, 0.9))
				draw_circle(pos, r * 0.4, Color(0.95, 1.0, 0.85))
				for i in 3:
					var a3: float = time * 2.6 + i * TAU / 3.0 + seed_v
					draw_circle(pos + Vector2.from_angle(a3) * r * 1.15, r * 0.2, Color(0.8, 1.0, 0.5, 0.85))
				draw_arc(pos, r * 1.26, time * 2.5, time * 2.5 + PI * 1.4, 14, Color(0.65, 1.0, 0.5, 0.75), 2.5)
			"psi":
				draw_circle(pos, r * 0.95, Color(0.2, 0.65, 0.95, 0.9))
				draw_circle(pos, r * 0.62, Color(0.65, 0.95, 1.0))
				draw_circle(pos, r * 0.3, Color(1, 1, 1))
				for i in 2:
					var off2: float = time * (6.0 if i == 0 else -5.0) + i * PI + seed_v
					draw_arc(pos, r * (1.05 + 0.1 * i), off2, off2 + PI * 1.1, 14, Color(0.82, 0.97, 1.0, 0.88), 2.6)
			"bullet":
				for i in 4:
					var q: Vector2 = pos - dir * r * (0.9 * i)
					draw_circle(q, r * (1.0 - 0.2 * i), Color(1.0, 0.8, 0.35, 0.55 - 0.12 * i))
				draw_circle(pos, r * 0.95, col)
				draw_circle(pos, r * 0.55, Color(1, 0.98, 0.85))
				var perp: Vector2 = Vector2(-dir.y, dir.x) * r * 0.5
				draw_colored_polygon(PackedVector2Array([pos + perp, pos + dir * r * 1.85, pos - perp]), Color(1.0, 0.95, 0.7, 0.85))
			_: 
				draw_circle(pos, r, col)
				draw_circle(pos, r * 0.6, Color(1, 1, 1, 0.9))
		if str(p.get("kind", "")) == "homing":
			var rr: float = r + 7.0 + 2.0 * sin(time * 12.0 + seed_v)
			draw_arc(pos, rr, time * 4.0 + seed_v, time * 4.0 + seed_v + PI * 1.2, 20, Color(1.0, 0.92, 0.7, 0.78), 2.5)
			draw_arc(pos, rr, time * 4.0 + PI + seed_v, time * 4.0 + PI + seed_v + PI * 0.8, 14, Color(hc.r, hc.g, hc.b, 0.55), 2.0)

func _draw_afterimages() -> void:
	for a in afterimages:
		var k: float = clampf(float(a["t"]) / maxf(0.01, float(a["life"])), 0.0, 1.0)
		var c: Color = a["color"]
		c.a *= (1.0 - k)
		var tex: Texture2D = a["tex"]
		var sc: float = float(a["scale"])
		var sx: float = -sc if bool(a["flip"]) else sc
		draw_set_transform(a["pos"], float(a["rot"]), Vector2(sx, sc))
		draw_texture_rect(tex, Rect2(-tex.get_width() * 0.5, -tex.get_height() * 0.5, tex.get_width(), tex.get_height()), false, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_player_skill_fx() -> void:
	# 성기사 대천사 소환
	if world.player != null and world.player.angel_t > 0.0:
		var p: Player = world.player
		var ang := time * 1.4
		var apos: Vector2 = p.position + Vector2(cos(ang) * 90.0, -80.0 + sin(ang * 0.7) * 14.0)
		draw_circle(apos, 64.0, Color(1.0, 0.95, 0.6, 0.18))
		for s in [-1, 1]:
			var wp := PackedVector2Array([apos + Vector2(s * 14, -6), apos + Vector2(s * 64, -46), apos + Vector2(s * 52, -4), apos + Vector2(s * 30, 16)])
			draw_colored_polygon(wp, Color(1.0, 0.97, 0.8, 0.92))
			draw_polyline(PackedVector2Array([wp[0], wp[1], wp[2], wp[3], wp[0]]), Color(0.35, 0.25, 0.1), 3.0)
		draw_circle(apos + Vector2(0, 2), 20.0, Color(1.0, 0.92, 0.7))
		draw_arc(apos + Vector2(0, 2), 20.0, 0, TAU, 16, Color(0.35, 0.25, 0.1), 3.0)

func _draw_effects() -> void:
	for s in slashes:
		var k: float = clampf(float(s["t"]) / float(s["life"]), 0.0, 1.0)
		var col: Color = s["color"]
		var r: float = s["radius"] * (0.72 + 0.28 * k)
		var a: float = s["dir"]
		var arc: float = s["arc"]
		var heavy: bool = str(s.get("kind", "slash")) in ["heavy", "finisher"]
		var wmul: float = 1.25 if heavy else 1.0
		if arc >= TAU - 0.05:
			# 360도 회전 베기: 3중 링 + 소용돌이 칼날
			draw_arc(s["pos"], r, a + k * 3.0, a + k * 3.0 + TAU * 0.92, 40, Color(col.r, col.g, col.b, 0.30 * (1.0 - k)), 26.0 * wmul * (1.0 - k) + 5.0)
			draw_arc(s["pos"], r, a + k * 3.0, a + k * 3.0 + TAU * 0.92, 40, Color(col.r, col.g, col.b, 0.9 * (1.0 - k)), 16.0 * wmul * (1.0 - k) + 3.0)
			draw_arc(s["pos"], r * 0.82, a - k * 2.4, a - k * 2.4 + TAU * 0.8, 34, Color(1, 1, 1, 0.72 * (1.0 - k)), 8.0 * wmul * (1.0 - k) + 2.0)
			draw_arc(s["pos"], r * 1.06, a + k * 5.0, a + k * 5.0 + TAU * 0.45, 24, Color(col.r, col.g, col.b, 0.65 * (1.0 - k)), 4.0 * (1.0 - k) + 1.5)
		else:
			var a0: float = a - arc * 0.5 + arc * k * 0.5
			var a1: float = a - arc * 0.5 + arc * (0.22 + k * 0.78)
			# 1) 초승달(크레센트) 궤적 폴리곤 — 양끝이 뾰족해지고 안쪽이 파여 들어가는 검기
			var n := 16
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			var thick: float = r * (0.50 if not heavy else 0.62)
			for i in n + 1:
				var t: float = float(i) / float(n)
				var ang: float = lerpf(a0, a1, t)
				var taper: float = sin(t * PI)
				outer.append(s["pos"] + Vector2.from_angle(ang) * r)
				inner.append(s["pos"] + Vector2.from_angle(ang) * (r - thick * taper))
			var poly := PackedVector2Array()
			for q in outer: poly.append(q)
			for i in range(n, -1, -1): poly.append(inner[i])
			draw_colored_polygon(poly, Color(col.r, col.g, col.b, 0.78 * (1.0 - k)))
			# 2) 부드러운 외곽 글로우 + 메인 아크 + 흰색 심
			draw_arc(s["pos"], r, a0, a1, 28, Color(col.r, col.g, col.b, 0.30 * (1.0 - k * 0.7)), 30.0 * wmul * (1.0 - k) + 8.0)
			draw_arc(s["pos"], r, a0, a1, 28, Color(col.r, col.g, col.b, 0.95 * (1.0 - k * 0.8)), 16.0 * wmul * (1.0 - k) + 4.0)
			draw_arc(s["pos"], r * 0.9, a0, a1, 24, Color(1, 1, 1, 0.8 * (1.0 - k)), 6.0 * (1.0 - k) + 2.0)
			# 3) 칼날 끝 스파크
			var ea: float = a1
			var ep: Vector2 = s["pos"] + Vector2.from_angle(ea) * r * (0.95 + 0.15 * k)
			draw_circle(ep, 7.0 * (1.0 - k) + 2.0, Color(1, 1, 0.92, 0.75 * (1.0 - k)))
			var ea2: float = a0
			var ep2: Vector2 = s["pos"] + Vector2.from_angle(ea2) * r
			draw_circle(ep2, 5.0 * (1.0 - k) + 1.5, Color(col.r, col.g, col.b, 0.55 * (1.0 - k)))
	for b in beams:
		var k2: float = clampf(float(b["t"]) / float(b["life"]), 0.0, 1.0)
		var col2: Color = b["color"]
		draw_line(b["p0"], b["p1"], Color(col2.r, col2.g, col2.b, 0.55 * (1.0 - k2)), b["width"] * (1.0 - k2 * 0.6))
		draw_line(b["p0"], b["p1"], Color(1, 1, 1, 0.85 * (1.0 - k2)), maxf(2.0, b["width"] * 0.25 * (1.0 - k2)))
	for b in bolts:
		var k3: float = clampf(float(b["t"]) / float(b["life"]), 0.0, 1.0)
		var col3: Color = b["color"]
		var pts: Array = b["pts"]
		for i in range(pts.size() - 1):
			var p0: Vector2 = pts[i]; var p1: Vector2 = pts[i + 1]
			var mid: Vector2 = (p0 + p1) * 0.5 + Vector2(randf_range(-16, 16), randf_range(-16, 16))
			draw_polyline(PackedVector2Array([p0, mid, p1]), Color(col3.r, col3.g, col3.b, 0.9 * (1.0 - k3)), 5.0)
			draw_polyline(PackedVector2Array([p0, mid, p1]), Color(1, 1, 1, 0.9 * (1.0 - k3)), 2.0)
	for r in rings:
		var k4: float = clampf(float(r["t"]) / float(r["life"]), 0.0, 1.0)
		var col4: Color = r["color"]
		var rr: float = lerp(float(r["r"]), float(r["r2"]), k4)
		var rw: float = float(r["width"])
		if str(r.get("style", "plain")) == "cast":
			draw_arc(r["pos"], rr, 0, TAU, 44, Color(col4.r, col4.g, col4.b, 0.26 * (1.0 - k4)), rw * (1.0 - k4 * 0.5) * 2.4)
			draw_arc(r["pos"], rr, 0, TAU, 44, Color(col4.r, col4.g, col4.b, 0.95 * (1.0 - k4)), rw * (1.0 - k4 * 0.5))
			draw_arc(r["pos"], rr, time * 6.0, time * 6.0 + PI * 1.3, 26, Color(1, 1, 1, 0.82 * (1.0 - k4)), maxf(2.0, rw * 0.36))
			draw_arc(r["pos"], rr * 0.8, -time * 4.0, -time * 4.0 + PI * 0.9, 20, Color(col4.r, col4.g, col4.b, 0.6 * (1.0 - k4)), maxf(1.6, rw * 0.26))
			for i in 8:
				var ra: float = i * TAU / 8.0 + time * 2.0
				draw_circle(r["pos"] + Vector2.from_angle(ra) * rr, maxf(1.8, 3.6 * (1.0 - k4)), Color(1, 0.97, 0.85, 0.72 * (1.0 - k4)))
		else:
			draw_arc(r["pos"], rr, 0, TAU, 36, Color(col4.r, col4.g, col4.b, 0.22 * (1.0 - k4)), rw * (1.0 - k4 * 0.5) * 2.2)
			draw_arc(r["pos"], rr, 0, TAU, 32, Color(col4.r, col4.g, col4.b, 0.85 * (1.0 - k4)), rw * (1.0 - k4 * 0.5))
			draw_arc(r["pos"], rr * 0.96, 0, TAU, 24, Color(1, 1, 1, 0.4 * (1.0 - k4)), maxf(1.5, rw * 0.25))
	for p in particles:
		var k5: float = clampf(float(p["t"]) / float(p["life"]), 0.0, 1.0)
		var c5: Color = p["color"]
		draw_circle(p["pos"], p["size"] * (1.0 - k5 * 0.6), Color(c5.r, c5.g, c5.b, 1.0 - k5))

func _draw_texts() -> void:
	for t in texts:
		var k: float = clampf(float(t["t"]) / float(t["life"]), 0.0, 1.0)
		var sz: int = int(22 * float(t["scale"]) * (1.25 - 0.25 * k))
		var txt: String = str(t["text"])
		var col: Color = t["color"]
		col.a = 1.0 - k * k
		var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string_outline(font, t["pos"] + Vector2(-w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, Color(0.04, 0.03, 0.08, col.a))
		draw_string(font, t["pos"] + Vector2(-w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

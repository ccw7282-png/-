class_name Fx
extends Node3D
## 3D 이펙트 매니저 — 데미지 숫자(Label3D), 스파크, 링, 참격, 번개, 기둥, 장판 경고
## 모든 좌표는 논리 2D(x, z)를 받아 3D 월드로 변환한다.

var items: Array = []
var rng := RandomNumberGenerator.new()
var tex_glow: Texture2D
var tex_slash: Texture2D

func _ready() -> void:
	rng.seed = 12345
	tex_glow = Ui.texture("res://assets/img/glow.png")
	tex_slash = Ui.texture("res://assets/img/slash.png")

func _p(pos: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(pos.x, y, pos.y)

func _process(delta: float) -> void:
	var i := items.size() - 1
	while i >= 0:
		var it: Dictionary = items[i]
		it["life"] -= delta
		if it["life"] <= 0.0:
			for n in it["nodes"]:
				if is_instance_valid(n):
					n.queue_free()
			items.remove_at(i)
		else:
			_tick_item(it, delta)
		i -= 1

func _tick_item(it: Dictionary, delta: float) -> void:
	var t: float = clampf(it["life"] / it["max_life"], 0.0, 1.0)
	match it["type"]:
		"num":
			var n: Node3D = it["nodes"][0]
			it["pos"] += Vector3(it["vx"] * delta, it["vy"] * delta, 0.0)
			it["vy"] += 2.2 * delta
			it["vx"] *= 0.94
			n.position = it["pos"]
			var lbl: Label3D = n
			var c: Color = it["color"]
			c.a = minf(1.0, t * 2.4)
			lbl.modulate = c
			var age: float = it["max_life"] - it["life"]
			lbl.outline_modulate = Color(0.04, 0.02, 0.02, c.a)
			if it.get("crit", false):
				var pop: float = 1.0 + 0.4 * clampf(1.0 - age / 0.1, 0.0, 1.0)
				lbl.font_size = int(float(it["size"]) * pop)
		"spark":
			var n2: Node3D = it["nodes"][0]
			it["vel"] += Vector3(0, -2.6 * delta, 0)
			it["vel"] *= (1.0 - 2.6 * delta)
			n2.position += it["vel"] * delta
			var m: StandardMaterial3D = it["mats"][0]
			var c2: Color = it["color"]
			c2.a = t
			m.albedo_color = c2
			n2.scale = Vector3.ONE * float(it["size"]) * (0.5 + 0.5 * t)
		"ring":
			var n3: Node3D = it["nodes"][0]
			var rad: float = it["radius"] + (1.0 - t) * it["grow"]
			n3.scale = Vector3(rad, 1.0, rad)
			var m3: StandardMaterial3D = it["mats"][0]
			var c3: Color = it["color"]
			c3.a = t * 0.92
			m3.albedo_color = c3
		"slash":
			var n4: Node3D = it["nodes"][0]
			var sc: float = it["radius"] * (1.0 + (1.0 - t) * 0.35)
			n4.scale = Vector3(sc, sc, sc)
			var m4: StandardMaterial3D = it["mats"][0]
			var c4: Color = it["color"]
			c4.a = t * 0.95
			m4.albedo_color = c4
		"glow":
			var n5: Node3D = it["nodes"][0]
			var s5: float = it["radius"] * (1.25 - 0.3 * t)
			n5.scale = Vector3(s5, s5, 1.0)
			var m5: StandardMaterial3D = it["mats"][0]
			var c5: Color = it["color"]
			c5.a = t * 0.62
			m5.albedo_color = c5
		"pillar":
			var n6: Node3D = it["nodes"][0]
			var h: float = it["height"] * (0.55 + 0.45 * t)
			n6.scale = Vector3(it["radius"] * 1.1, h, it["radius"] * 1.1)
			n6.position = _p(it["pos"], h * 0.5)
			var m6: StandardMaterial3D = it["mats"][0]
			var c6: Color = it["color"]
			c6.a = t * 0.85
			m6.albedo_color = c6
		"telegraph":
			var inner: Node3D = it["nodes"][1]
			var prog: float = 1.0 - t
			var rad3: float = it["radius"] * prog
			inner.scale = Vector3(maxf(rad3, 0.05), 1.0, maxf(rad3, 0.05))
			var m7: StandardMaterial3D = it["mats"][1]
			var c7: Color = it["color"]
			c7.a = 0.30 + 0.15 * prog
			m7.albedo_color = c7
			var m8: StandardMaterial3D = it["mats"][0]
			var c8: Color = it["color"]
			c8.a = 0.26
			m8.albedo_color = c8
		"xmark":
			for n7 in it["nodes"]:
				n7.scale = Vector3.ONE * (0.4 + 0.6 * t)
			for mm in it["mats"]:
				var c9: Color = it["color"]
				c9.a = t
				mm.albedo_color = c9
		"flash_ring":
			var n8: Node3D = it["nodes"][0]
			var sc8: float = it["radius"] * (1.0 + (1.0 - t) * it["grow"])
			n8.scale = Vector3(sc8, 1.0, sc8 * it.get("sqz", 1.0))
			var m9: StandardMaterial3D = it["mats"][0]
			var c10: Color = it["color"]
			c10.a = t
			m9.albedo_color = c10

func _add(it: Dictionary) -> void:
	it["max_life"] = it["life"]
	items.append(it)

func _flat_mat(color: Color, additive: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m

# ---------------- 데미지 숫자 ----------------
func popup(pos: Vector2, text: String, color: Color, size: int = 26, crit: bool = false, p_y: float = -1.0) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = Ui.sans()
	lbl.font_size = size
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.outline_modulate = Color(0.04, 0.02, 0.02, 1.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.fixed_size = true
	lbl.pixel_size = 0.0011
	lbl.no_depth_test = true
	lbl.render_priority = 5
	lbl.outline_render_priority = 4
	var base_y: float = (2.4 if p_y < 0.0 else p_y) + rng.randf_range(-0.15, 0.25)
	var p := _p(pos + Vector2(rng.randf_range(-0.4, 0.4), 0.0), base_y)
	lbl.position = p
	add_child(lbl)
	_add({"type": "num", "nodes": [lbl], "pos": p, "text": text, "color": color, "size": size, "crit": crit,
		"life": 0.9 if crit else 0.72, "vx": rng.randf_range(-0.6, 0.6), "vy": 3.2 if crit else 2.5})

# ---------------- 스파크 ----------------
func sparks(pos: Vector2, color: Color, count: int = 8, speed: float = 5.0, size: float = 0.2, trail: bool = false) -> void:
	for i in count:
		var a := rng.randf_range(0.0, TAU)
		var sp := speed * rng.randf_range(0.35, 1.0)
		var mesh := QuadMesh.new()
		mesh.size = Vector2(1.0, 1.0)
		var m := _flat_mat(color, true)
		m.albedo_texture = tex_glow
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		var p := _p(pos + Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25)), 1.3 + rng.randf_range(-0.15, 0.35))
		mi.position = p
		mi.scale = Vector3.ONE * size * rng.randf_range(0.6, 1.3)
		add_child(mi)
		_add({"type": "spark", "nodes": [mi], "mats": [m], "vel": Vector3(cos(a) * sp, rng.randf_range(1.0, 3.2), sin(a) * sp * 0.7),
			"color": color, "size": size * rng.randf_range(0.6, 1.3), "life": rng.randf_range(0.22, 0.5), "trail": trail})

# ---------------- 글로우 ----------------
func glow(pos: Vector2, radius: float, color: Color, life: float = 0.4, y: float = 0.08) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.0, 1.0)
	var m := _flat_mat(Color(color.r, color.g, color.b, 0.62), true)
	m.albedo_texture = tex_glow
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.rotation.x = -PI * 0.5
	mi.position = _p(pos, y)
	mi.scale = Vector3(radius, radius, 1.0)
	add_child(mi)
	_add({"type": "glow", "nodes": [mi], "mats": [m], "radius": radius, "color": color, "life": life})

# ---------------- 링 (바닥) ----------------
func ring(pos: Vector2, radius: float, color: Color, life: float = 0.35, width: float = 0.14, grow: float = 1.8, y: float = 0.09) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 6
	var m := _flat_mat(Color(color.r, color.g, color.b, 0.9), true)
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = m
	mi.position = _p(pos, y)
	mi.scale = Vector3(radius, 1.0, radius)
	add_child(mi)
	_add({"type": "ring", "nodes": [mi], "mats": [m], "radius": radius, "grow": radius * grow, "color": color, "life": life, "width": width})

# ---------------- 참격 아크 ----------------
func slash(pos: Vector2, angle: float, radius: float, arc_deg: float, color: Color, life: float = 0.22, width: float = 16.0, grow: float = 200.0) -> void:
	var pivot := Node3D.new()
	pivot.position = _p(pos, 1.15)
	pivot.rotation.y = -angle
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = tex_slash
	m.albedo_color = Color(color.r, color.g, color.b, 0.95)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.rotation.x = -PI * 0.5
	pivot.add_child(mi)
	add_child(pivot)
	var sc: float = radius * 1.05
	pivot.scale = Vector3(sc, sc, sc)
	_add({"type": "slash", "nodes": [pivot], "mats": [m], "radius": sc, "color": color, "life": life})

# ---------------- 기둥 폭발 ----------------
func pillar(pos: Vector2, radius: float, color: Color, life: float = 0.45, height: float = 4.2) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 12
	cm.rings = 1
	var m := _flat_mat(Color(color.r, color.g, color.b, 0.8), true)
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = m
	mi.position = _p(pos, height * 0.5)
	mi.scale = Vector3(radius * 1.1, height, radius * 1.1)
	add_child(mi)
	_add({"type": "pillar", "nodes": [mi], "mats": [m], "pos": pos, "radius": radius, "height": height, "color": color, "life": life})

# ---------------- 낙뢰 ----------------
func lightning(from: Vector2, to: Vector2, color: Color, life: float = 0.32) -> void:
	# 위에서 내리꽂는 번개 기둥 + 임팩트
	var d: float = maxf(0.5, from.distance_to(to))
	var dirv: Vector2 = (to - from).normalized()
	var steps := 6
	for i in steps:
		var tt: float = float(i) / float(steps - 1)
		var p: Vector2 = from.lerp(to, tt) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.2, 0.2)) * (1.0 - tt)
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.0, 2.6)
		mi.mesh = qm
		var m := _flat_mat(color, true)
		m.albedo_texture = tex_glow
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mi.material_override = m
		mi.position = _p(p, 3.0)
		mi.scale = Vector3(0.9, 1.4, 1.0)
		add_child(mi)
		_add({"type": "spark", "nodes": [mi], "mats": [m], "vel": Vector3.ZERO, "color": color, "size": 1.0, "life": life * rng.randf_range(0.7, 1.0)})
	ring(to, 0.6, color, 0.3, 0.1, 3.2)
	glow(to, 2.2, color, 0.3)
	sparks(to, color, 10, 6.0, 0.24, true)

# ---------------- 장판 경고 ----------------
func telegraph(pos: Vector2, radius: float, color: Color, life: float = 0.85) -> void:
	var outer_m := _flat_mat(Color(color.r, color.g, color.b, 0.26), true)
	var outer := _make_disc(radius, outer_m)
	outer.position = _p(pos, 0.05)
	add_child(outer)
	var inner_m := _flat_mat(Color(color.r, color.g, color.b, 0.32), true)
	var inner := _make_disc(radius, inner_m)
	inner.position = _p(pos, 0.07)
	add_child(inner)
	# 테두리 링
	var tm := TorusMesh.new()
	tm.inner_radius = 0.955
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 4
	var rim_m := _flat_mat(Color(color.r, color.g, color.b, 0.95), true)
	var rim := MeshInstance3D.new()
	rim.mesh = tm
	rim.material_override = rim_m
	rim.position = _p(pos, 0.1)
	rim.scale = Vector3(radius, 1.0, radius)
	add_child(rim)
	_add({"type": "telegraph", "nodes": [outer, inner, rim], "mats": [outer_m, inner_m, rim_m], "radius": radius, "color": color, "life": life})

func _make_disc(radius: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.03
	cm.radial_segments = 40
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.scale = Vector3(radius, 1.0, radius)
	return mi

# ---------------- X 표식 ----------------
func xmark(pos: Vector2, radius: float, color: Color, life: float = 0.4) -> void:
	var m := _flat_mat(Color(color.r, color.g, color.b, 0.9), true)
	var nodes: Array = []
	var mats: Array = []
	for k in 2:
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * 2.0, 0.05, radius * 0.22)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = m
		mi.position = _p(pos, 0.12)
		mi.rotation.y = (PI * 0.25 if k == 0 else -PI * 0.25)
		add_child(mi)
		nodes.append(mi)
		mats.append(m)
	_add({"type": "xmark", "nodes": nodes, "mats": mats, "color": color, "life": life})

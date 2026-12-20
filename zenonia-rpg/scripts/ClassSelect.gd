extends Control
## 직업 선택 — 4직업 카드 (일러스트 · 특성 · 주스탯 · 스킬 미리보기) → 시작

var game = null
var font: Font
var tex := {}
var hotspots: Array = []
var selected := "red"
var time := 0.0

func setup(p_game) -> void:
	game = p_game
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = load("res://assets/fonts/NotoSansKR.ttf")
	for cid in GameData.CLASS_ORDER:
		tex["class_" + cid] = load("res://assets/img/class_%s.png" % cid)
		tex["portrait_" + cid] = load("res://assets/img/portrait_%s.png" % cid)

func _process(delta: float) -> void:
	time += delta
	if visible: queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or game == null: return
	if event is InputEventScreenTouch and event.pressed: _press(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: _press(event.position)

func _press(pos: Vector2) -> void:
	for h in hotspots:
		if (h["rect"] as Rect2).has_point(pos):
			Sfx.play("click")
			if h["act"] == "pick":
				selected = str(h["arg"])
			elif h["act"] == "start":
				game.start_new(selected)
			elif h["act"] == "back":
				game.back_to_title()
			return

func _sb(bg_c: Color, border: Color, bw: int, r: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_c; sb.border_color = border; sb.set_border_width_all(bw); sb.set_corner_radius_all(r)
	return sb

func _wrap(text: String, size: int, max_w: float) -> Array:
	var out: Array = []
	var cur := ""
	for ch in text:
		if ch == "\n":
			out.append(cur); cur = ""; continue
		var test: String = cur + ch
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w and cur != "":
			out.append(cur); cur = ch
		else:
			cur = test
	if cur != "": out.append(cur)
	return out

func _draw() -> void:
	hotspots.clear()
	# 배경
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.045, 0.04, 0.1, 1.0))
	for i in 9:
		draw_circle(Vector2(160 + i * 140, 90 + sin(i * 1.7) * 60), 130 + (i % 3) * 30, Color(0.12 + (i % 3) * 0.03, 0.1, 0.24, 0.35))
	draw_rect(Rect2(0, 0, 1280, 72), Color(0.08, 0.07, 0.16, 0.95))
	draw_string_outline(font, Vector2(40, 48), "직업 선택 — 4인의 주인공", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0.05, 0.03, 0.08, 0.9))
	draw_string(font, Vector2(40, 48), "직업 선택 — 4인의 주인공", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.9, 0.55))
	var sub := "원작 제노니아5의 4직업 스탯 공식·스킬 계수·무적기를 그대로 재현 — 외형과 이름은 오리지널"
	draw_string(font, Vector2(44, 66), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.78, 0.84, 1.0))
	# 카드 4장
	for i in 4:
		var cid: String = GameData.CLASS_ORDER[i]
		var d: Dictionary = GameData.CLASSES[cid]
		var r := Rect2(36 + i * 305, 86, 292, 552)
		var sel: bool = cid == selected
		var col: Color = d["color"]
		draw_style_box(_sb(Color(0.1, 0.11, 0.22, 0.97) if not sel else Color(0.15, 0.16, 0.3, 0.99), Color(1.0, 0.9, 0.45) if sel else Color(0.35, 0.4, 0.58), 4 if sel else 2, 14), r)
		# 일러스트 영역
		draw_style_box(_sb(Color(0.07, 0.08, 0.16, 1.0), Color(col.r, col.g, col.b, 0.6), 2, 10), Rect2(r.position.x + 10, r.position.y + 10, 272, 232))
		var ct: Texture2D = tex.get("class_" + cid)
		if ct != null:
			var tw: float = ct.get_width(); var th: float = ct.get_height()
			var sc: float = minf(262.0 / tw, 222.0 / th)
			var dw := tw * sc; var dh := th * sc
			draw_texture_rect(ct, Rect2(r.position.x + 10 + (272 - dw) * 0.5, r.position.y + 10 + (232 - dh) * 0.5, dw, dh), false)
		# 이름
		draw_string(font, Vector2(r.position.x + 18, r.position.y + 268), str(d["hero"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.92, 0.62))
		draw_string(font, Vector2(r.position.x + 18 + font.get_string_size(str(d["hero"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 10, r.position.y + 268), str(d["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
		draw_string(font, Vector2(r.position.x + 18, r.position.y + 292), "무기: %s · 주스탯: %s" % [d["weapon"], d["main_stat"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.88, 1.0))
		draw_string(font, Vector2(r.position.x + 18, r.position.y + 312), str(d["role"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.68, 0.9, 1.0))
		var lines: Array = _wrap(str(d["desc"]), 12, 256.0)
		for li in lines.size():
			draw_string(font, Vector2(r.position.x + 18, r.position.y + 336 + li * 17), str(lines[li]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.82, 0.85, 0.96))
		# 스킬 미리보기
		var y := r.position.y + 336 + lines.size() * 17 + 8
		draw_string(font, Vector2(r.position.x + 18, y), "핵심 스킬", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.86, 0.45)); y += 8
		for s in GameData.skill_list(cid):
			y += 20
			var sdef: Dictionary = s
			var inv: String = " [무적]" if bool(sdef.get("invinc", false)) else ""
			draw_string(font, Vector2(r.position.x + 18, y), "Lv.%d  %s%s" % [int(sdef["unlock"]), str(sdef["name"]), inv], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.95, 1.0) if not inv.is_empty() else Color(0.85, 0.88, 0.98))
		# 기본 스탯
		var b: Dictionary = d["base"]
		draw_string(font, Vector2(r.position.x + 18, r.position.y + 532), "STR %d  DEX %d  CON %d  INT %d" % [int(b["str"]), int(b["dex"]), int(b["con"]), int(b["int"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.9, 0.7))
		hotspots.append({"kind": "rect", "rect": r, "act": "pick", "arg": cid})
	# 하단 버튼
	var sd: Dictionary = GameData.CLASSES[selected]
	draw_style_box(_sb(Color(0.08, 0.09, 0.18, 0.95), Color(0.5, 0.55, 0.75), 2, 10), Rect2(36, 650, 760, 56))
	draw_string(font, Vector2(54, 684), "선택: %s — %s   |   %s" % [sd["hero"], sd["name"], sd["desc"]], HORIZONTAL_ALIGNMENT_LEFT, 820, 14, Color(1, 0.95, 0.85))
	var br := Rect2(812, 650, 250, 56)
	draw_style_box(_sb(Color(0.6, 0.24, 0.2), Color(1.0, 0.86, 0.45), 3, 10), br)
	draw_string(font, Vector2(br.position.x + 56, br.position.y + 37), "이 직업으로 시작", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.97, 0.9))
	hotspots.append({"kind": "rect", "rect": br, "act": "start"})
	var bk := Rect2(1072, 650, 172, 56)
	draw_style_box(_sb(Color(0.2, 0.24, 0.4), Color(0.55, 0.6, 0.8), 2, 10), bk)
	draw_string(font, Vector2(bk.position.x + 50, bk.position.y + 36), "뒤로", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.93, 1.0))
	hotspots.append({"kind": "rect", "rect": bk, "act": "back"})

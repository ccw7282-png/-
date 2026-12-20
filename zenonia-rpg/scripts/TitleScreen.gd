extends Control
## 타이틀 화면 — AI 키아트 배경 + 로고 + 새로 시작 / 이어하기

var game = null
var font: Font
var font_serif: Font
var bg: Texture2D
var hotspots: Array = []
var time := 0.0
var sparkles: Array = []

func setup(p_game) -> void:
	game = p_game
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = load("res://assets/fonts/NotoSansKR.ttf")
	font_serif = load("res://assets/fonts/NotoSerifKR.ttf")
	bg = load("res://assets/img/title_bg.jpg")
	for i in 36:
		sparkles.append({"x": randf(), "y": randf(), "s": randf_range(0.5, 1.6), "ph": randf() * TAU, "sp": randf_range(0.04, 0.14)})

func _process(delta: float) -> void:
	time += delta
	for s in sparkles:
		s["y"] -= float(s["sp"]) * delta * 0.25
		if s["y"] < -0.02: s["y"] = 1.02; s["x"] = randf()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or game == null: return
	if event is InputEventScreenTouch and event.pressed: _press(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: _press(event.position)

func _press(pos: Vector2) -> void:
	for h in hotspots:
		if (h["rect"] as Rect2).has_point(pos):
			Sfx.play("click")
			if h["act"] == "new": game.start_class_select()
			elif h["act"] == "continue": game.continue_game()
			return

func _sb(bg_c: Color, border: Color, bw: int, r: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_c; sb.border_color = border; sb.set_border_width_all(bw); sb.set_corner_radius_all(r)
	return sb

func _draw() -> void:
	hotspots.clear()
	var w := 1280.0; var h := 720.0
	if bg != null: draw_texture_rect(bg, Rect2(0, 0, w, h), false)
	# 상/하단 그라데이션
	for i in 8:
		draw_rect(Rect2(0, i * 14.0, w, 14.0), Color(0.03, 0.02, 0.08, 0.42 - i * 0.045))
		draw_rect(Rect2(0, h - (i + 1) * 22.0, w, 22.0), Color(0.03, 0.02, 0.08, 0.08 + i * 0.11))
	for s in sparkles:
		var a: float = 0.35 + 0.35 * sin(time * 2.0 + float(s["ph"]))
		draw_circle(Vector2(float(s["x"]) * w, float(s["y"]) * h), float(s["s"]) * 2.2, Color(1.0, 0.9, 0.6, a))
	# 로고
	draw_string_outline(font_serif, Vector2(640 - 250, 150), "크로노 블레이드", HORIZONTAL_ALIGNMENT_LEFT, -1, 86, 16, Color(0.12, 0.05, 0.1, 0.95))
	draw_string(font_serif, Vector2(640 - 250, 150), "크로노 블레이드", HORIZONTAL_ALIGNMENT_LEFT, -1, 86, Color(1.0, 0.86, 0.42))
	draw_string_outline(font, Vector2(640 - 92, 204), "시공의 각성", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 8, Color(0.1, 0.05, 0.12, 0.95))
	draw_string(font, Vector2(640 - 92, 204), "시공의 각성", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(0.92, 0.96, 1.0))
	# 태그라인
	var tag := "4직업 · 6대 세트 · 제련·진화·강화석 · 시공의 틈 무한층 · 거대 보스 레이드"
	var tw: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string_outline(font, Vector2(640 - tw * 0.5, 244), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0.06, 0.04, 0.1, 0.9))
	draw_string(font, Vector2(640 - tw * 0.5, 244), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.95, 0.8))
	# 버튼
	var defs: Array = [["새로 시작", Rect2(480, 500, 320, 62), "new", Color(0.6, 0.24, 0.2), Color(1.0, 0.86, 0.45)]]
	if game.has_save():
		defs.append(["이어하기", Rect2(480, 572, 320, 50), "continue", Color(0.18, 0.34, 0.52), Color(0.6, 0.9, 1.0)])
	for d in defs:
		var r: Rect2 = d[1]
		draw_style_box(_sb(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.3), 0, 14), Rect2(r.position.x, r.position.y + 5, r.size.x, r.size.y))
		draw_style_box(_sb(d[3], d[4], 3, 12), r)
		var fs: int = 26 if d[2] == "new" else 21
		draw_string(font, Vector2(r.position.x + r.size.x * 0.5 - font.get_string_size(d[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, r.position.y + r.size.y * 0.5 + fs * 0.36), d[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.97, 0.9))
		hotspots.append({"kind": "rect", "rect": r, "act": d[2]})
	if game.has_save():
		var sm: Dictionary = game.save_summary()
		var stxt := "저장된 모험: %s · Lv.%d · %s" % [str(sm.get("name", "")), int(sm.get("level", 1)), str(sm.get("map", ""))]
		var sw: float = font.get_string_size(stxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string_outline(font, Vector2(640 - sw * 0.5, 646), stxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0.05, 0.04, 0.1, 0.9))
		draw_string(font, Vector2(640 - sw * 0.5, 646), stxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85, 0.95, 1.0))
	var ver := "v%s  ·  Original IP Action RPG  ·  © 2026" % GameData.VERSION
	draw_string_outline(font, Vector2(1216 - font.get_string_size(ver, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, 706), ver, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0.04, 0.03, 0.08, 0.9))
	draw_string(font, Vector2(1216 - font.get_string_size(ver, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, 706), ver, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.78, 0.9))

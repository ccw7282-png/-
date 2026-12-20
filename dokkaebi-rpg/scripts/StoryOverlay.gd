class_name StoryOverlay
extends Control
## v1.0.0 — 오프닝 스토리 3컷 (제1막~제3막) · 건너뛰기 · 타이틀/메뉴에서 다시 보기

var game = null
var cut := 0
var time := 0.0
var fade := 0.0
var btn_next := Rect2()
var btn_skip := Rect2()
var btn_prev := Rect2()
var _texs: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_texs.clear()
	for c in GameData.STORY_CUTS:
		_texs.append(Ui.texture("res://assets/img/" + str(c["bg"])))

func _process(delta: float) -> void:
	time += delta
	fade = minf(1.0, fade + delta * 2.6)
	queue_redraw()

func cut_count() -> int:
	return GameData.STORY_CUTS.size()

func current_cut() -> Dictionary:
	if GameData.STORY_CUTS.is_empty():
		return {}
	return GameData.STORY_CUTS[clampi(cut, 0, GameData.STORY_CUTS.size() - 1)]

func advance() -> void:
	if cut + 1 < cut_count():
		cut += 1
		fade = 0.0
		Sfx.play("click", -3.0, 1.15)
	else:
		finish(false)

func prev_cut() -> void:
	if cut > 0:
		cut -= 1
		fade = 0.0
		Sfx.play("click", -5.0, 0.95)

func skip() -> void:
	finish(true)

func finish(skipped: bool) -> void:
	Sfx.play("click", -2.0, 1.1)
	if game != null:
		game.story_finished(skipped)

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2(-1, -1)
	var pressed := false
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
		pressed = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pos = event.position
		pressed = true
	if not pressed:
		return
	accept_event()
	if btn_skip.has_point(pos):
		skip()
	elif btn_prev.size.x > 1.0 and btn_prev.has_point(pos):
		prev_cut()
	elif btn_next.has_point(pos):
		advance()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				skip()
				get_viewport().set_input_as_handled()
			KEY_LEFT:
				prev_cut()
				get_viewport().set_input_as_handled()
			KEY_SPACE, KEY_ENTER, KEY_RIGHT:
				advance()
				get_viewport().set_input_as_handled()

func _draw() -> void:
	var c: Dictionary = current_cut()
	if c.is_empty():
		return
	var acc: Color = c.get("accent", Ui.GOLD)
	# 배경 (화면 덮기)
	var idx: int = clampi(cut, 0, _texs.size() - 1) if _texs.size() > 0 else -1
	if idx >= 0 and _texs[idx] != null:
		var tex: Texture2D = _texs[idx]
		var ts: Vector2 = tex.get_size()
		var sc: float = maxf(size.x / maxf(ts.x, 1.0), size.y / maxf(ts.y, 1.0))
		var ds: Vector2 = ts * sc
		draw_texture_rect(tex, Rect2((size.x - ds.x) * 0.5, (size.y - ds.y) * 0.5, ds.x, ds.y), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.04, 1.0))
	# 어둠 오버레이 (가독성)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.52))
	draw_rect(Rect2(0, 0, size.x, 190), Color(0.02, 0.012, 0.012, 0.72))
	draw_rect(Rect2(0, size.y - 300, size.x, 300), Color(0.02, 0.012, 0.012, 0.82))
	# 장식 프레임
	var fr := Rect2(46, 34, size.x - 92, size.y - 68)
	draw_rect(fr, Color(acc.r, acc.g, acc.b, 0.35), false, 2.0)
	draw_line(Vector2(46, 118), Vector2(size.x - 46, 118), Color(acc.r, acc.g, acc.b, 0.45), 1.5)
	# 상단: 작품명 · 막 표시
	Ui.ltext(self, Vector2(70, 48), "도깨비전 : 여명록", 22, Ui.GOLD, Ui.serif(), 3)
	Ui.rtext(self, Vector2(size.x - 70, 50), "오프닝 스토리  %d / %d" % [cut + 1, cut_count()], 18, Color(0.92, 0.86, 0.74), Ui.sans(), 3)
	# 막 표시
	var act_txt: String = "%s · %s" % [str(c["act_title"]), str(c["sub"])]
	Ui.ctext(self, Rect2(0, 150, size.x, 34), act_txt, 24, acc.lightened(0.25), Ui.serif(), 5)
	# 제목
	Ui.ctext(self, Rect2(0, 196, size.x, 96), str(c["title"]), 72, Color(1.0, 0.9, 0.68), Ui.serif(), 10, Color(0.12, 0.04, 0.02, 0.95))
	# 본문 (페이드 인)
	var a: float = clampf(fade, 0.0, 1.0)
	var body_col := Color(0.96, 0.92, 0.84, a)
	_draw_wrapped_center(str(c["text"]), 334.0, 980.0, 25, body_col, 42)
	# 진행 점
	var dots_w: float = float(cut_count()) * 34.0
	for i in cut_count():
		var dc := Vector2(size.x * 0.5 - dots_w * 0.5 + 17.0 + i * 34.0, size.y - 190.0)
		if i == cut:
			draw_circle(dc, 9.0, acc)
			draw_arc(dc, 13.0, 0.0, TAU, 20, Color(acc.r, acc.g, acc.b, 0.55), 2.0, true)
		elif i < cut:
			draw_circle(dc, 6.0, Color(acc.r, acc.g, acc.b, 0.85))
		else:
			draw_circle(dc, 6.0, Color(0.55, 0.5, 0.44, 0.7))
	# 버튼: 이전 · 다음(마지막은 여명록 펼치기) · 건너뛰기
	var by := size.y - 140.0
	btn_skip = Rect2(size.x - 210.0, size.y - 112.0, 164.0, 44.0)
	Ui.button(self, btn_skip, "건너뛰기 ▶▶", {"size": 16})
	btn_prev = Rect2(size.x * 0.5 - 330.0, by, 150.0, 56.0)
	if cut > 0:
		Ui.button(self, btn_prev, "◀ 이전", {"size": 18})
	else:
		btn_prev = Rect2()
	btn_next = Rect2(size.x * 0.5 - 150.0, by, 300.0, 56.0)
	var last: bool = cut >= cut_count() - 1
	Ui.button(self, btn_next, "여명록 펼치기  ▶" if last else "다음 이야기  ▶", {"size": 22 if last else 21, "primary": true})
	# 하단 안내
	Ui.ctext(self, Rect2(0, size.y - 56.0, size.x, 24), "화면의 버튼 · Enter/Space로 진행 · ESC로 건너뛰기", 13, Color(0.8, 0.74, 0.64, 0.9), Ui.sans(), 2)

func _draw_wrapped_center(text: String, y: float, max_w: float, sz: int, color: Color, line_h: int) -> float:
	var f: Font = Ui.sans()
	for para in text.split("\n"):
		var cur := ""
		for ch in para:
			if f.get_string_size(cur + ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w and cur != "":
				Ui.ctext(self, Rect2(0, y, size.x, sz + 10), cur, sz, color, f, 4)
				y += line_h
				cur = ch
			else:
				cur += ch
		Ui.ctext(self, Rect2(0, y, size.x, sz + 10), cur, sz, color, f, 4)
		y += line_h
	return y

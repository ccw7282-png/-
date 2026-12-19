class_name ClassSelect
extends Control
## 직업 선택 화면 — 무사 / 술사 / 도사

var game = null
var tex: Texture2D
var selected := ""
var card_rects: Array = []
var btn_start := Rect2()
var btn_back := Rect2()
var t := 0.0
var anim := {}
var tex_sprite := {}
var tex_skills := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex = Ui.texture("res://assets/img/title_bg.jpg")
	for cid in GameData.CLASS_ORDER:
		anim[cid] = 0.0
		var cd: Dictionary = GameData.class_def(cid)
		tex_sprite[cid] = Ui.texture(cd["sprite"])
		var arr: Array = []
		for s in cd["skills"]:
			arr.append(Ui.texture(s["icon"]))
		tex_skills[cid] = arr

func _process(delta: float) -> void:
	t += delta
	for cid in anim.keys():
		var target := 1.0 if cid == selected else 0.0
		anim[cid] = move_toward(anim[cid], target, delta * 6.0)
	queue_redraw()

func _input_pos(event: InputEvent) -> Variant:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		return event.position
	if event is InputEventScreenTouch and event.pressed:
		return event.position
	return null

func _gui_input(event: InputEvent) -> void:
	var pos = _input_pos(event)
	if pos == null:
		return
	pos = pos as Vector2
	if btn_back.has_point(pos):
		Sfx.play("click", -3.0)
		game.show_title()
		accept_event()
		return
	for c in card_rects:
		if (c["rect"] as Rect2).has_point(pos):
			if selected != c["id"]:
				selected = c["id"]
				Sfx.play("click", -2.0, 1.1)
			accept_event()
			return
	if selected != "" and btn_start.has_point(pos):
		Sfx.play("click", 0.0, 0.95)
		game.start_new(selected)
		accept_event()
		return
	# 키보드 1/2/3 도 지원
	if event is InputEventKey and event.pressed and not event.echo:
		pass

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			selected = "musa"
		elif event.keycode == KEY_2:
			selected = "sulsa"
		elif event.keycode == KEY_3:
			selected = "dosa"
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			if selected != "":
				game.start_new(selected)
		elif event.keycode == KEY_ESCAPE:
			game.show_title()

func _draw() -> void:
	if tex != null:
		var ts := tex.get_size()
		var sc: float = maxf(size.x / ts.x, size.y / ts.y)
		var ds := ts * sc
		draw_texture_rect(tex, Rect2((size.x - ds.x) * 0.5, (size.y - ds.y) * 0.5, ds.x, ds.y), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.018, 0.015, 0.80))
	# 헤더
	Ui.ctext(self, Rect2(0, 10, size.x, 54), "직 업  선 택", 44, Ui.GOLD, Ui.serif(), 6)
	Ui.ctext(self, Rect2(0, 64, size.x, 24), "세 무림 중 하나를 골라 혈풍의 고성에 입문하세요", 18, Ui.TEXT, Ui.sans(), 3)
	# 뒤로가기 버튼
	btn_back = Rect2(22, 20, 116, 48)
	Ui.button(self, btn_back, "← 뒤로", {"size": 19})

	var cw := 350.0
	var ch := 498.0
	var gap := 24.0
	var total: float = 3.0 * cw + 2.0 * gap
	var x0: float = (size.x - total) * 0.5
	# 카드 공간이 부족하면 축소 배치
	var max_h: float = size.y - 240.0
	if ch > max_h:
		ch = max_h
	var y0 := 98.0
	card_rects.clear()
	for i in 3:
		var cid: String = GameData.CLASS_ORDER[i]
		var cd: Dictionary = GameData.class_def(cid)
		var card := Rect2(x0 + i * (cw + gap), y0, cw, ch)
		card_rects.append({"rect": card, "id": cid})
		_draw_card(card, cid, cd, anim[cid] > 0.02)

	# 시작 버튼
	var bw := 380.0
	var bh := 62.0
	btn_start = Rect2(size.x * 0.5 - bw * 0.5, size.y - 78.0, bw, bh)
	if selected == "":
		Ui.button(self, btn_start, "직업을 선택하세요", {"disabled": true, "size": 25})
	else:
		var sd: Dictionary = GameData.class_def(selected)
		Ui.button(self, btn_start, "%s(으)로 무림 입문" % sd["name"], {"primary": true, "size": 26})

func _draw_card(card: Rect2, cid: String, cd: Dictionary, is_sel: bool) -> void:
	var col: Color = cd["color"]
	var a: float = anim.get(cid, 0.0)
	var bg := Color(0.08, 0.062, 0.052, 0.94)
	var border := Ui.GOLD if is_sel else Color(0.5, 0.42, 0.28, 0.6)
	Ui.panel(self, card, bg, border, 14, 4 if is_sel else 2, 6)
	if is_sel:
		# 선택 광택
		draw_style_box(Ui.sb(Color(col.r, col.g, col.b, 0.16), Color(0, 0, 0, 0), 14, 0), card)
		Ui.panel(self, card, Color(0, 0, 0, 0), Ui.GOLD, 14, 5)
	var cx := card.position.x + card.size.x * 0.5
	var portrait_h := 214.0
	var portrait_cy := card.position.y + 14.0 + portrait_h * 0.5
	# 은은한 배경 원
	draw_circle(Vector2(cx, portrait_cy + 6), 96.0, Color(col.r, col.g, col.b, 0.16 + 0.10 * a))
	draw_arc(Vector2(cx, portrait_cy + 6), 98.0, 0.0, TAU, 44, Color(col.r, col.g, col.b, 0.45), 3.0, true)
	# 캐릭터
	var texc: Texture2D = tex_sprite.get(cid, null)
	if texc != null:
		var th: float = portrait_h - 6.0
		var tw: float = texc.get_width() * th / texc.get_height()
		if tw > card.size.x - 30.0:
			tw = card.size.x - 30.0
			th = texc.get_height() * tw / texc.get_width()
		draw_texture_rect(texc, Rect2(cx - tw * 0.5, card.position.y + 12.0 + (portrait_h - th), tw, th), false)
	# 이름
	var ny := card.position.y + portrait_h + 14.0
	Ui.ctext(self, Rect2(card.position.x, ny, card.size.x, 40), cd["name"], 34, col.lightened(0.25), Ui.serif(), 5)
	Ui.ctext(self, Rect2(card.position.x, ny + 42.0, card.size.x, 22), cd["title"], 16, Ui.GOLD, Ui.sans(), 2)
	# 스탯 바
	var labels := ["체력", "공격", "방어", "속도"]
	var bars: Array = cd["stat_bars"]
	var by := ny + 72.0
	for k in 4:
		var ry: float = by + k * 22.0
		Ui.ltext(self, Vector2(card.position.x + 24, ry), labels[k], 14, Ui.TEXT_DIM)
		var bar_r := Rect2(card.position.x + 66, ry + 4.0, 190.0, 11.0)
		Ui.bar(self, bar_r, float(bars[k]), Color(col.r, col.g, col.b, 0.95), Color(0.03, 0.025, 0.02, 0.9), 4)
	# 스킬 3개
	var sy := by + 4 * 22.0 + 8.0
	draw_line(Vector2(card.position.x + 20, sy - 4.0), Vector2(card.end.x - 20, sy - 4.0), Color(0.7, 0.55, 0.3, 0.35), 1.0)
	var skills: Array = cd["skills"]
	var sw: float = (card.size.x - 40.0) / 3.0
	for si in 3:
		var s: Dictionary = skills[si]
		var scx: float = card.position.x + 20.0 + sw * (si + 0.5)
		var icon: Texture2D = null
		var iarr: Array = tex_skills.get(cid, [])
		if si < iarr.size():
			icon = iarr[si]
		var isz := 50.0
		if icon != null:
			draw_texture_rect(icon, Rect2(scx - isz * 0.5, sy + 4.0, isz, isz), false)
		Ui.ctext(self, Rect2(scx - sw * 0.5, sy + 56.0, sw, 18), s["name"], 14, Ui.TEXT, Ui.sans(), 2)
	# 선택 표시
	if is_sel:
		var tag := Rect2(card.position.x + card.size.x - 92.0, card.position.y + 10.0, 80.0, 28.0)
		draw_style_box(Ui.sb(Color(0.6, 0.14, 0.1, 0.95), Ui.GOLD, 14, 2), tag)
		Ui.ctext(self, tag, "선택", 15, Ui.GOLD)

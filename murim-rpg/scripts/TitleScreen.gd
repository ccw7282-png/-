class_name TitleScreen
extends Control
## 타이틀 화면

var game = null
var tex: Texture2D
var save: Dictionary = {}
var t := 0.0
var btn_continue := Rect2()
var btn_new := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex = Ui.texture("res://assets/img/title_bg.jpg")
	save = World.read_save()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pos = event.position
		pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
		pressed = true
	if not pressed:
		return
	if not save.is_empty() and btn_continue.has_point(pos):
		Sfx.play("click", -2.0)
		game.continue_game()
		accept_event()
	elif btn_new.has_point(pos):
		Sfx.play("click", -2.0)
		game.show_select()
		accept_event()

func _draw() -> void:
	# 배경 (cover)
	if tex != null:
		var ts := tex.get_size()
		var sc: float = maxf(size.x / ts.x, size.y / ts.y)
		var ds := ts * sc
		draw_texture_rect(tex, Rect2((size.x - ds.x) * 0.5, (size.y - ds.y) * 0.5, ds.x, ds.y), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.01, 0.01, 0.25))
	# 하단 그라데이션
	for i in 8:
		var a: float = 0.05 + i * 0.045
		draw_rect(Rect2(0, size.y - 300.0 + i * 37.5, size.x, 38.0), Color(0.02, 0.01, 0.01, a))
	# 상단 어둡게
	draw_rect(Rect2(0, 0, size.x, 90), Color(0.02, 0.01, 0.01, 0.45))

	var fade: float = clampf(t / 0.9, 0.0, 1.0)
	var cy := size.y * 0.30
	# 타이틀 문양
	var title_col := Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, fade)
	var title_col2 := Color(1.0, 0.42, 0.33, fade)
	var f := Ui.serif()
	var ts1: int = 104
	var w1: float = f.get_string_size("무림전기", HORIZONTAL_ALIGNMENT_LEFT, -1, ts1).x
	var w2: float = f.get_string_size(" : 혈풍", HORIZONTAL_ALIGNMENT_LEFT, -1, ts1).x
	var total_w: float = w1 + w2
	var sx: float = size.x * 0.5 - total_w * 0.5
	var ty: float = cy + f.get_ascent(ts1)
	# 그림자
	draw_string_outline(f, Vector2(sx + 4, ty + 5), "무림전기", HORIZONTAL_ALIGNMENT_LEFT, -1, ts1, 18, Color(0, 0, 0, 0.6 * fade))
	draw_string_outline(f, Vector2(sx + 4, ty + 5), " : 혈풍", HORIZONTAL_ALIGNMENT_LEFT, -1, ts1, 18, Color(0, 0, 0, 0.6 * fade))
	draw_string_outline(f, Vector2(sx, ty), "무림전기", HORIZONTAL_ALIGNMENT_LEFT, -1, ts1, 12, Color(0.18, 0.06, 0.03, fade))
	draw_string_outline(f, Vector2(sx + w1, ty), " : 혈풍", HORIZONTAL_ALIGNMENT_LEFT, -1, ts1, 12, Color(0.2, 0.02, 0.02, fade))
	draw_string(f, Vector2(sx, ty), "무림전기", HORIZONTAL_ALIGNMENT_LEFT, -1, ts1, title_col)
	draw_string(f, Vector2(sx + w1, ty), " : 혈풍", HORIZONTAL_ALIGNMENT_LEFT, -1, ts1, title_col2)
	# 부제
	var sub_y := ty + 28.0
	Ui.ctext(self, Rect2(0, sub_y, size.x, 34), "2D 쿼터뷰 무협 액션 RPG   ·   제1장  혈풍의 고성", 24, Color(0.96, 0.9, 0.78, fade), Ui.sans(), 5)
	# 장식선
	draw_line(Vector2(size.x * 0.5 - 250, sub_y + 44), Vector2(size.x * 0.5 + 250, sub_y + 44), Color(0.9, 0.72, 0.35, 0.6 * fade), 2.0)
	Ui.ctext(self, Rect2(0, sub_y + 54, size.x, 26), "무사 · 술사 · 도사  세 직업, 자동사냥, 필드 보스 혈마거인", 17, Color(0.85, 0.8, 0.7, fade * 0.95), Ui.sans(), 3)

	# 버튼
	var bw := 400.0
	var bh := 66.0
	var bx := size.x * 0.5 - bw * 0.5
	if not save.is_empty():
		var by := size.y - 250.0
		btn_continue = Rect2(bx, by, bw, bh)
		Ui.button(self, btn_continue, "이어하기", {"primary": true, "size": 28})
		var cd: Dictionary = GameData.class_def(str(save.get("class", "musa")))
		var info := "%s  Lv.%d   ·   금화 %s G   ·   처치 %s" % [cd["name"], int(save.get("level", 1)), Ui.fmt(int(save.get("gold", 0))), Ui.fmt(int(save.get("kills", 0)))]
		Ui.ctext(self, Rect2(0, by + bh + 4.0, size.x, 24), info, 17, Color(0.92, 0.86, 0.72), Ui.sans(), 3)
		btn_new = Rect2(bx, by + 100.0, bw, bh)
		Ui.button(self, btn_new, "새로 시작", {"size": 26})
	else:
		var by2 := size.y - 210.0
		btn_new = Rect2(bx, by2, bw, bh)
		Ui.button(self, btn_new, "무림 입문", {"primary": true, "size": 28})
		Ui.ctext(self, Rect2(0, by2 + bh + 10.0, size.x, 24), "직업을 선택해 새로운 무림 여정을 시작합니다", 17, Color(0.9, 0.84, 0.72), Ui.sans(), 3)
		btn_continue = Rect2()
	# 하단 버전
	Ui.ctext(self, Rect2(0, size.y - 34.0, size.x, 22), "v0.1.0   ·   1단계 체험판   ·   Godot 4.8", 15, Color(0.75, 0.7, 0.62, 0.85))

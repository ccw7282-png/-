class_name TitleScreen
extends Control
## 타이틀 화면

var game = null
var save: Dictionary = {}
var tex_bg: Texture2D
var time := 0.0
var btn_continue := Rect2()
var btn_new := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex_bg = Ui.texture("res://assets/img/title_bg.jpg")
	save = World.read_save()

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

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
	if not save.is_empty() and btn_continue.has_point(pos):
		Sfx.play("click", -2.0, 1.1)
		game.continue_game()
	elif btn_new.has_point(pos):
		Sfx.play("click", -2.0, 1.1)
		game.start_new()

func _draw() -> void:
	# 배경
	if tex_bg != null:
		draw_texture_rect(tex_bg, Rect2(Vector2.ZERO, size), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.03, 0.42))
	draw_rect(Rect2(0, 0, size.x, 150), Color(0.02, 0.015, 0.02, 0.55))
	draw_rect(Rect2(0, size.y - 150, size.x, 150), Color(0.02, 0.015, 0.02, 0.62))
	# 제목
	var glow: float = 0.5 + 0.5 * sin(time * 2.0)
	Ui.ctext(self, Rect2(0, 32, size.x, 86), "도깨비전 : 여명록", 70, Color(1.0, 0.88, 0.55), Ui.serif(), 12, Color(0.15, 0.05, 0.02, 0.95))
	Ui.ctext(self, Rect2(0, 116, size.x, 30), "K-판타지 2.5D 액션 RPG  ·  여명의 도사가 되어 요괴를 베어라", 20, Color(0.95, 0.9, 0.8), Ui.sans(), 5)
	Ui.rtext(self, Vector2(size.x - 18, size.y - 26), "v%s  ·  오리지널 한국 설화 세계관" % GameData.VERSION, 14, Color(0.8, 0.75, 0.65), Ui.sans(), 3)
	# 특징 패널
	var pr := Rect2(size.x * 0.5 - 420.0, 168.0, 840.0, 300.0)
	Ui.panel(self, pr, Color(0.05, 0.04, 0.035, 0.78), Color(0.85, 0.68, 0.32, 0.8), 16, 2, 6)
	Ui.ltext(self, Vector2(pr.position.x + 28, pr.position.y + 16), "초반부터 시원한 손맛 · 무직업 자유 도술 덱", 23, Ui.GOLD, Ui.serif(), 3)
	var feats: Array = [
		["무직업 4계열 도술 덱", "화력·질풍·주술·수호 16종 도술을 5칸에 자유 조합 — 같은 계열 3개 → 각성비기(궁극기) 자동 개방!"],
		["안개보 회피 · 후판정 보스전", "보스의 붉은 장판 경고를 안개보의 무적 판정으로 피하면 회피 성공! 궁극 게이지 보너스."],
		["2.5D 하이브리드", "3D 한옥 마을·대나무숲·안개 고개·혈월 제단 위에 2D 빌보드 캐릭터, 시점 회전(◀ ▶) 지원."],
		["탐험 · 수집 · 꾸미기", "구석의 숨은 보물상자 · 요괴 도감(화첩) 영구 보너스 · 부적 세트 · 능력치 없는 외형/탈것."],
		["원터치 가이드 · AUTO", "퀘스트 패널을 탭하면 자동 이동·사냥, AUTO 자동사냥, 언제든 TEST 패널로 풀 테스트."],
	]
	for i in feats.size():
		var yy := pr.position.y + 58.0 + i * 46.0
		draw_circle(Vector2(pr.position.x + 38.0, yy + 12.0), 5.0, Color(1.0, 0.82, 0.38))
		Ui.ltext(self, Vector2(pr.position.x + 54.0, yy - 2.0), str(feats[i][0]), 17, Ui.GOLD, Ui.serif(), 2)
		Ui.ltext(self, Vector2(pr.position.x + 246.0, yy), str(feats[i][1]), 14, Ui.TEXT, Ui.sans(), 2)
	# 버튼
	var by := 496.0
	if not save.is_empty():
		btn_continue = Rect2(size.x * 0.5 - 230.0, by, 460.0, 66.0)
		Ui.button(self, btn_continue, "이어하기   (Lv.%d · %s · %s)" % [int(save.get("level", 1)), str(GameData.ZONES.get(str(save.get("zone", "village")), GameData.ZONES["village"])["name"]), Ui.fmt(int(save.get("gold", 0))) + " G"], {"size": 21, "primary": true})
		btn_new = Rect2(size.x * 0.5 - 230.0, by + 78.0, 460.0, 52.0)
		Ui.button(self, btn_new, "새로 시작", {"size": 19})
	else:
		btn_continue = Rect2()
		btn_new = Rect2(size.x * 0.5 - 230.0, by + 16.0, 460.0, 68.0)
		Ui.button(self, btn_new, "여명록 펼치기  ▶", {"size": 26, "primary": true})
		Ui.ctext(self, Rect2(0, by + 92.0, size.x, 24.0), "처음 시작합니다 — 같은 계열 도술 3개가 기본 장착되어 각성비기 [천화폭렬]을 바로 쓸 수 있습니다!", 15, Color(0.95, 0.86, 0.62), Ui.sans(), 3)
	Ui.ctext(self, Rect2(0, size.y - 44.0, size.x, 22.0), "모든 콘텐츠는 오리지널 제작물이며, 특정 상용 게임의 명칭·스토리·이미지를 사용하지 않습니다.", 13, Color(0.72, 0.68, 0.6), Ui.sans(), 3)


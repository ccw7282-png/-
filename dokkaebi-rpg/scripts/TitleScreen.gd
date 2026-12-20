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
	Ui.ltext(self, Vector2(pr.position.x + 28, pr.position.y + 16), "초반부터 시원한 손맛 · 문파 전장 3종 · 가호 · 이면 사냥터 · 숙제", 22, Ui.GOLD, Ui.serif(), 3)
	var feats: Array = [
		["문파 전장 3종", "결계지 수호전(180초·1~10단계·성소 2곳·동료 3명·보스) · 유물 쟁탈전(180초·7점·황금 신기) · 요신 토벌령(S~C 등급)."],
		["가호(수호령) 5종", "도깨비·연꽃·월토끼·나비·봉황 수집·장착·강화·각성 — 영구 스탯 + 전투 패시브, 곡옥 각성."],
		["이면 사냥터 · 전투력 밸런스", "고스펙 무한 도전 1~20단계 · 권장 전투력 기반 보상 감소 · 요귀/전장 2·4·6세트 장비."],
		["일일·주간 숙제 · 환전소", "일일 5종·주간 5종 자동 카운트 보상 · 금전 1 = 엽전 300 단방향 환전소."],
		["도술 6돌파 · 비경 3종 · 2.5D", "특수 도술·각성 · 비경 3종·대장간·거래소 · +50 강화→개방→돌파→각성 · 8시간 오프라인 정산."],
	]
	for i in feats.size():
		var yy := pr.position.y + 58.0 + i * 46.0
		draw_circle(Vector2(pr.position.x + 38.0, yy + 12.0), 5.0, Color(1.0, 0.82, 0.38))
		Ui.ltext(self, Vector2(pr.position.x + 54.0, yy - 2.0), str(feats[i][0]), 17, Ui.GOLD, Ui.serif(), 2)
		Ui.ltext(self, Vector2(pr.position.x + 246.0, yy), str(feats[i][1]), 13, Ui.TEXT, Ui.sans(), 2)
	# 버튼
	var by := 496.0
	if not save.is_empty():
		btn_continue = Rect2(size.x * 0.5 - 230.0, by, 460.0, 66.0)
		Ui.button(self, btn_continue, "이어하기   (Lv.%d · %s · %s)" % [int(save.get("level", 1)), str(GameData.ZONES.get(str(save.get("zone", "village")), GameData.ZONES["village"])["name"]), Ui.fmt(int(save.get("gold", 0))) + " 엽전"], {"size": 21, "primary": true})
		btn_new = Rect2(size.x * 0.5 - 230.0, by + 78.0, 460.0, 52.0)
		Ui.button(self, btn_new, "새로 시작", {"size": 19})
	else:
		btn_continue = Rect2()
		btn_new = Rect2(size.x * 0.5 - 230.0, by + 16.0, 460.0, 68.0)
		Ui.button(self, btn_new, "여명록 펼치기  ▶", {"size": 26, "primary": true})
		Ui.ctext(self, Rect2(0, by + 92.0, size.x, 24.0), "처음 시작합니다 — 같은 계열 도술 3개가 기본 장착되어 각성비기 [천화폭렬]을 바로 쓸 수 있습니다!", 15, Color(0.95, 0.86, 0.62), Ui.sans(), 3)
	Ui.ctext(self, Rect2(0, size.y - 44.0, size.x, 22.0), "모든 콘텐츠는 오리지널 제작물이며, 특정 상용 게임의 명칭·스토리·이미지를 사용하지 않습니다.", 13, Color(0.72, 0.68, 0.6), Ui.sans(), 3)


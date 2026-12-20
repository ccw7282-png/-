extends Node
## 루트 — 타이틀 ↔ 게임(2.5D 월드 + HUD + 메뉴 모달) 전환 및 저장 연결

var ui: CanvasLayer
var ui3d: CanvasLayer
var title: TitleScreen = null
var world: World = null
var hud: HUD = null
var menu: Menu = null
var state := "boot"
# v1.0.0 — 오프닝 스토리 3컷 오버레이
var story: StoryOverlay = null
var story_mode := ""
var story_last_skipped := false
var story_last_cuts := 0

func _ready() -> void:
	Ui.warmup()
	ui3d = CanvasLayer.new()
	ui3d.layer = 5
	add_child(ui3d)
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	show_title()

func _clear_screens() -> void:
	if title != null:
		title.queue_free()
		title = null
	if story != null:
		story.queue_free()
		story = null

func _clear_game() -> void:
	if menu != null:
		menu.queue_free()
		menu = null
	if hud != null:
		hud.queue_free()
		hud = null
	if world != null:
		world.queue_free()
		world = null

func show_title() -> void:
	_clear_game()
	_clear_screens()
	story_mode = ""
	state = "title"
	title = TitleScreen.new()
	title.game = self
	ui.add_child(title)

## v1.0.0 — 오프닝 스토리 3컷 표시 (mode: "new" = 새 게임 시작 전 / "replay" = 타이틀·메뉴에서 다시 보기)
func show_story(mode: String = "replay") -> void:
	if story != null:
		story.queue_free()
		story = null
	story_mode = mode
	story_last_skipped = false
	story_last_cuts = 0
	if mode == "new":
		state = "story"
	else:
		if menu != null:
			menu.close()
	story = StoryOverlay.new()
	story.game = self
	ui.add_child(story)

## 오프닝 스토리 종료(끝까지 보기 또는 건너뛰기)
func story_finished(skipped: bool = false) -> void:
	story_last_skipped = skipped
	story_last_cuts = story.cut + 1 if story != null else 0
	if story != null:
		story.queue_free()
		story = null
	if story_mode == "new":
		story_mode = ""
		_start_game({})
	else:
		story_mode = ""
		if state == "story":
			show_title()
		elif world != null:
			world.save_game()

func start_new(with_story: bool = true) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	if with_story:
		show_story("new")
	else:
		_start_game({})

func continue_game() -> void:
	var s: Dictionary = World.read_save()
	if s.is_empty():
		start_new()
		return
	_start_game(s)

func _start_game(save: Dictionary) -> void:
	_clear_game()
	_clear_screens()
	state = "game"
	# 오프라인 자동사냥 경과 시간 (마지막 저장 시각 비교 · 최대 8시간)
	var offline_elapsed := 0.0
	if not save.is_empty() and save.has("saved_at"):
		var ts := int(save.get("saved_at", 0))
		if ts > 0:
			offline_elapsed = maxf(0.0, Time.get_unix_time_from_system() - float(ts))
	world = World.new()
	add_child(world)
	world.setup(self, save)
	hud = HUD.new()
	hud.world = world
	hud.game = self
	ui.add_child(hud)
	world.hud = hud
	menu = Menu.new()
	menu.world = world
	menu.game = self
	ui.add_child(menu)
	if save.is_empty():
		world.player.story_seen = 1
		hud.toast("여명의 도사여, 요괴를 베고 각성비기를 깨워라! (퀘스트 패널을 탭하세요)", Ui.GOLD)
	else:
		hud.toast("이어하기 완료 — ◆ %s ◆" % str(GameData.ZONES[world.zone_id]["name"]), Ui.GOLD)
	if offline_elapsed >= GameData.OFFLINE_MIN_SEC:
		world.offer_offline_settlement(offline_elapsed)
	world.save_game()

func in_game() -> bool:
	return state == "game" and world != null

func open_menu(tab: int = 0) -> void:
	if state == "game" and menu != null:
		menu.open(tab)

func open_shop(mode: int = 0) -> void:
	open_menu(4)
	if menu != null:
		menu.set_shop_mode(mode)

func close_menu() -> void:
	if menu != null:
		menu.close()
	if world != null:
		world.save_game()

func is_paused_by_ui() -> bool:
	return story != null or (menu != null and menu.visible) or (hud != null and hud.modal_open) or state != "game"

func return_to_title() -> void:
	if world != null:
		world.save_game()
	show_title()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if world != null and world.player != null:
			world.save_game()
			if what == NOTIFICATION_WM_GO_BACK_REQUEST and state == "game":
				show_title()

func _exit_tree() -> void:
	if world != null and world.player != null:
		world.save_game()

extends Node
## 루트 — 타이틀 ↔ 게임(2.5D 월드 + HUD + 메뉴 모달) 전환 및 저장 연결

var ui: CanvasLayer
var ui3d: CanvasLayer
var title: TitleScreen = null
var world: World = null
var hud: HUD = null
var menu: Menu = null
var state := "boot"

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
	state = "title"
	title = TitleScreen.new()
	title.game = self
	ui.add_child(title)

func start_new() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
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
		hud.toast("여명의 도사여, 요괴를 베고 각성비기를 깨워라! (퀘스트 패널을 탭하세요)", Ui.GOLD)
	else:
		hud.toast("이어하기 완료 — ◆ %s ◆" % str(GameData.ZONES[world.zone_id]["name"]), Ui.GOLD)
	world.save_game()

func in_game() -> bool:
	return state == "game" and world != null

func open_menu(tab: int = 0) -> void:
	if state == "game" and menu != null:
		menu.open(tab)

func open_shop() -> void:
	open_menu(4)

func close_menu() -> void:
	if menu != null:
		menu.close()
	if world != null:
		world.save_game()

func is_paused_by_ui() -> bool:
	return (menu != null and menu.visible) or (hud != null and hud.modal_open) or state != "game"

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

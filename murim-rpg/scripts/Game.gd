extends Node
## 루트 — 화면 전환 (타이틀 → 직업 선택 → 게임) 및 저장 연결

var ui: CanvasLayer
var title: TitleScreen = null
var class_sel: ClassSelect = null
var world: World = null
var hud: HUD = null
var inventory: Inventory = null
var state := "boot"

func _ready() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	show_title()

func _clear_screens() -> void:
	if title != null:
		title.queue_free()
		title = null
	if class_sel != null:
		class_sel.queue_free()
		class_sel = null

func _clear_game() -> void:
	if inventory != null:
		inventory.queue_free()
		inventory = null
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

func show_select() -> void:
	_clear_screens()
	state = "select"
	class_sel = ClassSelect.new()
	class_sel.game = self
	ui.add_child(class_sel)

func start_new(class_id: String) -> void:
	_start_game(class_id, {})

func continue_game() -> void:
	var s: Dictionary = World.read_save()
	if s.is_empty():
		show_select()
		return
	_start_game(str(s["class"]), s)

func _start_game(class_id: String, save: Dictionary) -> void:
	_clear_game()
	_clear_screens()
	state = "game"
	world = World.new()
	add_child(world)
	world.setup(self, class_id, save)
	hud = HUD.new()
	hud.world = world
	hud.game = self
	ui.add_child(hud)
	world.hud = hud
	inventory = Inventory.new()
	inventory.world = world
	inventory.game = self
	ui.add_child(inventory)
	if save.is_empty():
		hud.toast("환영합니다, %s! 성채 마당의 요괴들을 처치하며 강해지세요" % world.player.cdef["name"], Ui.GOLD)
	if world.auto_hunt:
		hud.toast("자동사냥이 켜진 상태로 이어집니다 (AUTO 버튼으로 끄기)")
	world.save_game()

func in_game() -> bool:
	return state == "game" and world != null

func open_inventory() -> void:
	if state == "game" and inventory != null:
		inventory.open()

func close_inventory() -> void:
	if inventory != null:
		inventory.close()
	if world != null:
		world.save_game()

func is_paused_by_ui() -> bool:
	return (inventory != null and inventory.visible) or (hud != null and hud.test_modal_open)

func return_to_title() -> void:
	if world != null:
		world.save_game()
	show_title()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if world != null and world.player != null:
			world.save_game()
			if what == NOTIFICATION_WM_GO_BACK_REQUEST:
				show_title()

func _exit_tree() -> void:
	if world != null and world.player != null:
		world.save_game()

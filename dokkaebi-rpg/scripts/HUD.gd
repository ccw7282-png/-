class_name HUD
extends Control
## 인게임 HUD — 상태바 / 퀘스트 / 조이스틱 / 스킬 5칸 + 각성비기 + 안개보 / AUTO / 지역 이동 / TEST 모달

var world: World
var game = null

var joy_active := false
var joy_touch_id := -999
var joy_origin := Vector2.ZERO
var joy_pos := Vector2.ZERO
var joy_vec := Vector2.ZERO

var toasts: Array = []
var bag_pulse := 0.0
var flash_a := 0.0
var flash_max := 0.2
var flash_col := Color(1, 1, 1, 1)
var vignette := 0.0
var hint_t := 12.0
var auto_pulse := 0.0
var ult_pulse := 0.0
var evade_pulse := 0.0
var press_fx := {}
var time := 0.0
var quest_done_pulse := 0.0
var banner_title := ""
var banner_sub := ""
var banner_t := 0.0
var banner_col := Ui.GOLD
# v1.0.0 — 주요 보스 등장 대사 배너
var boss_line_name := ""
var boss_line_text := ""
var boss_line_t := 0.0
var boss_line_max := 3.8
var boss_line_col := Ui.GOLD
var boss_line_rect := Rect2(360.0, 176.0, 532.0, 54.0)
var modal_open := false
var modal_kind := "test"
var test_tab := 0
var test_btn_rects: Array = []
var test_close_rect := Rect2()
var test_panel_rect := Rect2()
var yd_btn_rects: Array = []
var yd_close_rect := Rect2()
var yd_exchange_rect := Rect2()
var yd_panel_rect := Rect2()
var yd_results: Array = []
var yd_reveal_n := 0
var yd_anim_t := 0.0
var yd_last_tier := ""
var yd_last_count := 0
var yd_open_flash := 0.0
# v0.9.0 — 영단 전체 일괄 개봉 + 결과 요약 팝업
var yd_all_rects: Array = []
var yd_sum_confirm_rect := Rect2()
var yd_sum_panel_rect := Rect2()
var dm_btn_rects: Array = []
var dm_close_rect := Rect2()
var dm_panel_rect := Rect2()
var dungeon_leave_rect := Rect2()
var offline_btn_rect := Rect2()
var offline_panel_rect := Rect2()
var offline_reward: Dictionary = {}
var am_btn_rects: Array = []
var am_close_rect := Rect2()
var am_panel_rect := Rect2()
# ---- v0.5.0 월드맵(구역 선택) 모달 · 드랍 미니 로그 ----
var wm_btn_rects: Array = []
var wm_close_rect := Rect2()
var wm_panel_rect := Rect2()
# ---- v0.6.0 이면 사냥터 모달 · 결계지 단계 선택 ----
var wm_mirror_rect := Rect2()
var mirror_btn_rects: Array = []
var mirror_close_rect := Rect2()
var mirror_panel_rect := Rect2()
var am_stage_mode := false
var am_back_rect := Rect2()
# ---- v0.8.0 미혹의 정원 영험한 기운 선택 카드 ----
var garden_card_rects: Array = []
var garden_auto_rect := Rect2()
var garden_panel_rect := Rect2()
var toast_draw_rects: Array = []
var _skill_tex: Array = []
var _ult_tex: Texture2D = null
var _ult_fam_cached := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_refresh_textures()
	set_process(true)

func _refresh_textures() -> void:
	if world == null or world.player == null:
		return
	_skill_tex.clear()
	for i in GameData.MAX_DECK:
		var sid := str(world.player.deck[i]) if i < world.player.deck.size() else ""
		if sid != "" and GameData.SKILLS.has(sid):
			_skill_tex.append(Ui.texture("res://assets/img/" + str(GameData.SKILLS[sid]["icon"])))
		else:
			_skill_tex.append(null)
	var fam: String = world.player.active_ult_family()
	if fam != "":
		_ult_tex = Ui.texture(GameData.ult_icon_path(fam))
	else:
		_ult_tex = null
	_ult_fam_cached = fam

func banner(title: String, sub: String = "", col: Color = Ui.GOLD) -> void:
	banner_title = title
	banner_sub = sub
	banner_col = col
	banner_t = 2.6

## v1.0.0 — 보스 등장 대사 배너 (한 줄 대사 + 이름표)
func boss_dialogue(bname: String, line: String, col: Color = Ui.GOLD) -> void:
	boss_line_name = bname
	boss_line_text = line
	boss_line_col = col
	boss_line_t = 3.8
	boss_line_max = 3.8

func modal_close() -> void:
	modal_open = false

func _process(delta: float) -> void:
	time += delta
	if world == null:
		return
	bag_pulse = maxf(0.0, bag_pulse - delta)
	flash_a = maxf(0.0, flash_a - delta)
	vignette = maxf(0.0, vignette - delta)
	hint_t = maxf(0.0, hint_t - delta)
	auto_pulse = maxf(0.0, auto_pulse - delta)
	ult_pulse = maxf(0.0, ult_pulse - delta)
	evade_pulse = maxf(0.0, evade_pulse - delta)
	quest_done_pulse = maxf(0.0, quest_done_pulse - delta)
	banner_t = maxf(0.0, banner_t - delta)
	boss_line_t = maxf(0.0, boss_line_t - delta)
	yd_open_flash = maxf(0.0, yd_open_flash - delta)
	if modal_open and modal_kind == "yeongdan" and yd_reveal_n < yd_results.size():
		yd_anim_t += delta
		while yd_anim_t >= 0.11 and yd_reveal_n < yd_results.size():
			yd_anim_t -= 0.11
			yd_reveal_n += 1
			var res: Dictionary = yd_results[yd_reveal_n - 1]
			yd_open_flash = 0.22
			Sfx.play("coin" if str(res.get("kind", "")) == "gold" else "click", -5.0, 0.95 + 0.04 * float(yd_reveal_n))
		if yd_reveal_n >= yd_results.size():
			Sfx.play("talisman", -3.0, 1.25)
	# 덱/궁극 아이콘 변경 감지
	var fam_now: String = world.player.active_ult_family()
	if fam_now != _ult_fam_cached:
		_refresh_textures()
	for k in press_fx.keys():
		press_fx[k] -= delta
		if press_fx[k] <= 0.0:
			press_fx.erase(k)
	var i := toasts.size() - 1
	while i >= 0:
		toasts[i]["t"] -= delta
		if toasts[i]["t"] <= 0.0:
			toasts.remove_at(i)
		i -= 1

	if modal_open or (game != null and game.is_paused_by_ui()):
		queue_redraw()
		return
	if world.sleep_mode:
		queue_redraw()
		return
	var k := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		k.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		k.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		k.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		k.y += 1.0
	if k.length() > 0.1:
		if world.auto_hunt:
			_set_auto(false, true)
			toast("자동사냥 해제 (수동 조작)")
		world.set_move_screen(k.normalized())
		joy_active = false
	elif not joy_active:
		world.set_move_screen(Vector2.ZERO)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if world == null or game == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if modal_open:
			if event.keycode == KEY_ESCAPE:
				if modal_kind == "offline":
					world.claim_offline_reward()
					modal_open = false
				else:
					modal_open = false
			return
		if world.sleep_mode:
			world.set_sleep(false)
			return
		if game.is_paused_by_ui() or not game.in_game():
			return
		match event.keycode:
			KEY_SPACE:
				world.do_basic_attack(world.aim_world(Vector2.ZERO))
			KEY_1:
				world.cast_skill(0, world.aim_world(Vector2.ZERO))
			KEY_2:
				world.cast_skill(1, world.aim_world(Vector2.ZERO))
			KEY_3:
				world.cast_skill(2, world.aim_world(Vector2.ZERO))
			KEY_4:
				world.cast_skill(3, world.aim_world(Vector2.ZERO))
			KEY_5:
				world.cast_skill(4, world.aim_world(Vector2.ZERO))
			KEY_R:
				world.cast_ult(world.aim_world(Vector2.ZERO))
			KEY_SHIFT:
				_try_dodge()
			KEY_F:
				world.player.use_hp_potion()
			KEY_G:
				world.player.use_mp_potion()
			KEY_T:
				_set_auto(not world.auto_hunt)
			KEY_B:
				game.open_menu(0)
			KEY_Q:
				world.rotate_camera(-1)
			KEY_E:
				world.rotate_camera(1)
			KEY_ESCAPE:
				game.open_menu(0)

func _set_auto(on: bool, silent: bool = false) -> void:
	world.auto_hunt = on
	auto_pulse = 1.0
	Sfx.play("click", -3.0, 1.2 if on else 0.85)
	if not silent:
		toast("자동사냥 ON — 주변 요괴를 알아서 사냥합니다" if on else "자동사냥 OFF", Ui.GREEN if on else Ui.TEXT_DIM)
	if not on:
		world.player.auto_move = Vector2.ZERO
		world.auto_target = null

func toast(text: String, color: Color = Ui.TEXT) -> void:
	toasts.append({"text": text, "color": color, "t": 3.6, "max": 3.6})
	# v0.5.0 — 컴팩트 미니 로그(최대 4줄)
	if toasts.size() > 4:
		toasts.pop_front()

func flash_screen(color: Color, dur: float = 0.25) -> void:
	flash_col = color
	flash_a = dur
	flash_max = dur

func damage_vignette() -> void:
	vignette = 0.75

func _try_dodge() -> void:
	var d := world.player.move_input
	if d.length() < 0.15:
		d = Vector2(cos(world.cam_yaw), -sin(world.cam_yaw)) * float(world.player.facing)
	world.player.try_dodge(d)

# ---------------- 레이아웃 ----------------

func _joy_center() -> Vector2:
	return Vector2(150.0, 566.0)

func _attack_center() -> Vector2:
	return Vector2(size.x - 110.0, size.y - 110.0)

func _dodge_center() -> Vector2:
	return Vector2(size.x - 218.0, size.y - 60.0)

func _ult_center() -> Vector2:
	return Vector2(size.x - 146.0, size.y - 270.0)

func _skill_centers() -> Array:
	return [Vector2(size.x - 294.0, size.y - 120.0), Vector2(size.x - 296.0, size.y - 232.0), Vector2(size.x - 396.0, size.y - 300.0), Vector2(size.x - 518.0, size.y - 284.0), Vector2(size.x - 606.0, size.y - 198.0), Vector2(size.x - 716.0, size.y - 292.0)]

func _preset_rects() -> Array:
	return [Rect2(size.x - 16.0 - 168.0 * 2.0 - 6.0, 122.0, 168.0, 46.0), Rect2(size.x - 16.0 - 168.0, 122.0, 168.0, 46.0)]

func _potion_auto_rect() -> Rect2:
	return Rect2(432.0, size.y - 124.0, 136.0, 34.0)

func _yeongdan_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 132.0 - 8.0 - 104.0 - 8.0 - 72.0 - 8.0 - 72.0 - 8.0 - 78.0, 12.0, 78.0, 52.0)

func _hp_pot_center() -> Vector2:
	return Vector2(size.x - 668.0, size.y - 70.0)

func _mp_pot_center() -> Vector2:
	return Vector2(size.x - 668.0, size.y - 148.0)

func _auto_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 132.0, 12.0, 132.0, 52.0)

func _menu_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 132.0 - 8.0 - 104.0, 12.0, 104.0, 52.0)

func _save_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 132.0 - 8.0 - 104.0 - 8.0 - 72.0, 12.0, 72.0, 52.0)

func _test_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 132.0 - 8.0 - 104.0 - 8.0 - 72.0 - 8.0 - 72.0, 12.0, 72.0, 52.0)

func _zone_rects() -> Array:
	# v0.5.0 — 8개 구역은 [월드맵] 버튼 하나로 묶어 깔끔하게 선택
	return [_worldmap_rect()]

## v0.5.0 월드맵 / 구역 선택 버튼
func _worldmap_rect() -> Rect2:
	return Rect2(832.0, 72.0, 432.0, 42.0)

## v0.5.0 드랍 미니 로그 영역 — 퀘스트 패널 아래 좌측 (화면 중앙 반경 350px 밖 · 272px 폭)
func _toast_log_rect() -> Rect2:
	return Rect2(14.0, 380.0, 272.0, 92.0)

func _rot_left_rect() -> Rect2:
	return Rect2(size.x - 60.0, 286.0, 48.0, 56.0)

func _rot_right_rect() -> Rect2:
	return Rect2(size.x - 60.0, 348.0, 48.0, 56.0)

func _quest_rect() -> Rect2:
	return Rect2(14.0, 178.0, 334.0, 192.0)

func _context_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 170.0, size.y - 86.0, 340.0, 50.0)

func _dungeon_btn_rect() -> Rect2:
	return Rect2(432.0, 72.0, 112.0, 42.0)

func _arena_btn_rect() -> Rect2:
	return Rect2(552.0, 72.0, 112.0, 42.0)

func _sleep_btn_rect() -> Rect2:
	return Rect2(672.0, 72.0, 112.0, 42.0)

## v0.4.1 — BGM ON/OFF 토글 버튼 (절전 버튼과 지역 이동 버튼 사이)
func _bgm_rect() -> Rect2:
	return Rect2(792.0, 72.0, 36.0, 42.0)

# ---------------- 입력 ----------------

func _gui_input(event: InputEvent) -> void:
	if world == null or game == null:
		return
	if modal_open:
		if event is InputEventScreenTouch and event.pressed:
			_modal_press(event.position)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_modal_press(event.position)
			accept_event()
		return
	# v0.8.0 — 미혹의 정원 기운 카드 선택 (3택1)
	if world.in_garden() and world.garden_phase == "blessing":
		if event is InputEventScreenTouch and event.pressed:
			_garden_pick_press(event.position)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_garden_pick_press(event.position)
			accept_event()
		return
	if world.sleep_mode:
		if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or event is InputEventScreenDrag:
			world.set_sleep(false)
			accept_event()
		return
	if game.is_paused_by_ui():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.position, event.index)
		else:
			_release(event.index)
		accept_event()
	elif event is InputEventScreenDrag:
		_drag(event.position, event.index)
		accept_event()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event.position, -1)
			else:
				_release(-1)
			accept_event()
	elif event is InputEventMouseMotion:
		if joy_active and joy_touch_id == -1:
			_drag(event.position, -1)

func _press(pos: Vector2, id: int) -> void:
	var p: Player = world.player
	if _dungeon_btn_rect().has_point(pos):
		Sfx.play("click", -3.0)
		_reset_joy()
		if world.is_arena():
			toast("전장 진행 중 — 상단 [나가기]를 누르면 필드로 돌아갑니다")
		elif world.in_dungeon():
			toast("비경 진행 중 — 상단 [나가기]를 누르면 필드로 돌아갑니다")
		else:
			_open_dungeon_modal()
		return
	if _arena_btn_rect().has_point(pos):
		Sfx.play("click", -3.0)
		_reset_joy()
		if world.in_dungeon():
			toast("이미 비경·전장에 입장해 있습니다 — 상단 [나가기]로 귀환" if world.is_arena() else "비경 진행 중 — 상단 [나가기]를 누르면 필드로 돌아갑니다")
		else:
			_open_arena_modal()
		return
	if _sleep_btn_rect().has_point(pos):
		_reset_joy()
		world.set_sleep(true)
		return
	if _bgm_rect().has_point(pos):
		Sfx.set_music_on(not Sfx.music_on)
		Sfx.play("click", -3.0)
		toast("배경음악 켜짐" if Sfx.music_on else "배경음악 꺼짐", Ui.GOLD if Sfx.music_on else Ui.TEXT_DIM)
		return
	if world.in_dungeon() and dungeon_leave_rect.has_point(pos) and dungeon_leave_rect.size.x > 0.0:
		Sfx.play("click", -3.0)
		_reset_joy()
		world.exit_dungeon(true)
		return
	if _test_rect().has_point(pos):
		Sfx.play("click", -3.0)
		modal_open = true
		modal_kind = "test"
		_reset_joy()
		return
	if _yeongdan_rect().has_point(pos):
		Sfx.play("click", -3.0)
		_open_yeongdan_modal()
		_reset_joy()
		return
	var prs: Array = _preset_rects()
	if (prs[0] as Rect2).has_point(pos):
		world.switch_preset("A")
		return
	if (prs[1] as Rect2).has_point(pos):
		world.switch_preset("B")
		return
	if _potion_auto_rect().has_point(pos):
		world.cycle_potion_auto()
		return
	if _save_rect().has_point(pos):
		Sfx.play("click", -3.0)
		world.save_game()
		toast("게임을 저장했습니다", Ui.GREEN)
		return
	if _menu_rect().has_point(pos):
		Sfx.play("click", -3.0)
		_reset_joy()
		game.open_menu(0)
		return
	if _auto_rect().has_point(pos):
		_set_auto(not world.auto_hunt)
		return
	if _worldmap_rect().has_point(pos):
		Sfx.play("click", -3.0)
		_reset_joy()
		_open_worldmap_modal()
		return
	if _rot_left_rect().has_point(pos):
		world.rotate_camera(-1)
		return
	if _rot_right_rect().has_point(pos):
		world.rotate_camera(1)
		return
	if _quest_rect().has_point(pos):
		world.quest_panel_tapped()
		return
	var ctx: Dictionary = world.near_context()
	if not ctx.is_empty() and _context_rect().has_point(pos):
		world.context_tapped()
		return
	if p.dead:
		return
	# 스킬 슬롯 (기본 5칸 + 문파 통찰 석등 해금 시 6칸)
	var scs: Array = _skill_centers()
	var slots: int = p.deck_slots()
	for i in slots:
		if pos.distance_to(scs[i]) <= 46.0:
			press_fx["skill%d" % i] = 0.15
			world.cast_skill(i, world.aim_world(joy_vec if joy_active else Vector2.ZERO))
			return
	if pos.distance_to(_ult_center()) <= 54.0:
		press_fx["ult"] = 0.18
		world.cast_ult(world.aim_world(joy_vec if joy_active else Vector2.ZERO))
		return
	if pos.distance_to(_dodge_center()) <= 48.0:
		press_fx["dodge"] = 0.15
		var d := world.player.move_input
		if d.length() < 0.15:
			d = Vector2(cos(world.cam_yaw), -sin(world.cam_yaw)) * float(p.facing)
		p.try_dodge(d)
		return
	if pos.distance_to(_attack_center()) <= 74.0:
		press_fx["attack"] = 0.12
		world.do_basic_attack(world.aim_world(joy_vec if joy_active else Vector2.ZERO))
		return
	if pos.distance_to(_hp_pot_center()) <= 38.0:
		press_fx["hp"] = 0.15
		p.use_hp_potion()
		return
	if pos.distance_to(_mp_pot_center()) <= 38.0:
		press_fx["mp"] = 0.15
		p.use_mp_potion()
		return
	# 조이스틱 (화면 왼쪽 영역)
	if pos.x < size.x * 0.44 and pos.y > size.y * 0.3:
		joy_active = true
		joy_touch_id = id
		joy_origin = pos
		joy_pos = pos
		joy_vec = Vector2.ZERO
		return

func _reset_joy() -> void:
	joy_active = false
	joy_touch_id = -999
	joy_vec = Vector2.ZERO
	if world != null:
		world.set_move_screen(Vector2.ZERO)

func _drag(pos: Vector2, id: int) -> void:
	if not joy_active or id != joy_touch_id:
		return
	var d: Vector2 = pos - joy_origin
	if d.length() > 76.0:
		joy_origin = pos - d.normalized() * 76.0
		d = pos - joy_origin
	joy_pos = joy_origin + d
	joy_vec = (d / 60.0).limit_length(1.0)
	if joy_vec.length() > 0.18:
		if world.auto_hunt:
			_set_auto(false, true)
			toast("자동사냥 해제 (수동 조작)")
		world.set_move_screen(joy_vec)
	else:
		world.set_move_screen(Vector2.ZERO)

func _release(id: int) -> void:
	if joy_active and id == joy_touch_id:
		joy_active = false
		joy_touch_id = -999
		joy_vec = Vector2.ZERO
		world.set_move_screen(Vector2.ZERO)

# ---------------- 그리기 ----------------

func _draw() -> void:
	if world == null or world.player == null:
		return
	var p: Player = world.player
	if world.sleep_mode:
		_draw_sleep_overlay()
		return
	_draw_vignette()
	_draw_status(p)
	_draw_quest_panel()
	if world.in_dungeon():
		_draw_dungeon_bar()
	else:
		_draw_boss_bar()
		_draw_target_bar()
	_draw_preset_buttons(p)
	_draw_top_buttons(p)
	_draw_joystick()
	_draw_action_buttons(p)
	_draw_potion_auto_chip(p)
	_draw_context_button()
	_draw_toasts()
	_draw_hints(p)
	_draw_boss_dialogue()
	_draw_banner()
	if flash_a > 0.0 and flash_max > 0.0:
		var a: float = clampf(flash_a / flash_max, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(flash_col.r, flash_col.g, flash_col.b, flash_col.a * a))
	if p.dead:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.0, 0.0, 0.55))
		Ui.ctext(self, Rect2(0, size.y * 0.5 - 70, size.x, 60), "쓰 러 졌 다", 54, Color(1.0, 0.4, 0.35), Ui.serif(), 8)
		Ui.ctext(self, Rect2(0, size.y * 0.5 + 4, size.x, 30), "잠시 후 구역 입구에서 다시 일어납니다  %.1f" % maxf(0.0, p.dead_t), 22, Ui.TEXT, Ui.sans(), 4)
	if world.in_garden() and world.garden_phase == "blessing":
		_draw_garden_pick()
	if modal_open:
		if modal_kind == "yeongdan":
			_draw_yeongdan_modal()
		elif modal_kind == "yd_summary":
			_draw_yd_summary_modal()
		elif modal_kind == "dungeon":
			_draw_dungeon_modal()
		elif modal_kind == "offline":
			_draw_offline_modal()
		elif modal_kind == "arena":
			_draw_arena_modal()
		elif modal_kind == "worldmap":
			_draw_worldmap_modal()
		elif modal_kind == "mirror":
			_draw_mirror_modal()
		else:
			_draw_test_modal()

## v0.8.0 — 영험한 기운 3택1 카드 선택 연출
func _draw_garden_pick() -> void:
	if not world.in_garden() or world.garden_phase != "blessing":
		return
	var p: Player = world.player
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.02, 0.07, 0.62))
	var w := 1040.0
	var h := 470.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5 - 6.0, w, h)
	garden_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.06, 0.045, 0.095, 0.985), Color(0.72, 0.52, 1.0), 16, 2, 8)
	Ui.ltext(self, Vector2(x + 24.0, y + 12.0), "영험한 기운 — 3장 중 1장 선택", 27, Color(0.86, 0.72, 1.0), Ui.serif(), 3)
	var sd: Dictionary = GameData.GARDEN_STAGES[clampi(world.garden_stage - 1, 0, GameData.GARDEN_STAGE_COUNT - 1)]
	Ui.ltext(self, Vector2(x + 24.0, y + 48.0), "%s 격파 보상 · 누적 기운 %d개 · 선택한 기운은 이번 연전 내내 중첩됩니다" % [str(sd["title"]), world.garden_picks], 13, Ui.TEXT_DIM)
	# AUTO 최적 기운 자동 선택 토글
	garden_auto_rect = Rect2(x + w - 296.0, y + 16.0, 272.0, 40.0)
	var on: bool = p.garden_auto
	Ui.panel(self, garden_auto_rect, Color(0.2, 0.32, 0.16, 0.95) if on else Color(0.12, 0.1, 0.09, 0.95), Color(0.55, 1.0, 0.62) if on else Color(0.48, 0.42, 0.34), 9, 2 if on else 1, 0)
	Ui.ctext(self, garden_auto_rect, "AUTO 최적 기운 자동 선택 · %s" % ("ON" if on else "OFF"), 14, Color(0.82, 1.0, 0.86) if on else Ui.TEXT_DIM, Ui.serif(), 1)
	garden_card_rects.clear()
	var defs: Array = world.garden_choice_defs()
	var cw := 318.0
	var ch := 330.0
	var gap := 14.0
	var sx := x + (w - (cw * 3.0 + gap * 2.0)) * 0.5
	var sy := y + 92.0
	for i in defs.size():
		if i >= 3:
			break
		var b: Dictionary = defs[i]
		if b.is_empty():
			continue
		var col: Color = b.get("color", Color(0.82, 0.68, 1.0))
		var cr := Rect2(sx + float(i) * (cw + gap), sy, cw, ch)
		Ui.panel(self, cr, Color(col.r * 0.16 + 0.035, col.g * 0.14 + 0.03, col.b * 0.2 + 0.055, 0.98), col, 14, 2, 5)
		Ui.panel(self, Rect2(cr.position.x + 12.0, cr.position.y + 12.0, cr.size.x - 24.0, 84.0), Color(col.r * 0.3, col.g * 0.24, col.b * 0.36, 0.95), Color(col.r, col.g, col.b, 0.8), 10, 1, 0)
		Ui.ctext(self, Rect2(cr.position.x + 12.0, cr.position.y + 12.0, cr.size.x - 24.0, 84.0), str(b.get("glyph", "★")), 52, col.lightened(0.3), Ui.serif(), 2)
		Ui.ctext(self, Rect2(cr.position.x + 10.0, cr.position.y + 106.0, cr.size.x - 20.0, 34.0), str(b["name"]), 24, col.lightened(0.25), Ui.serif(), 2)
		var owned: int = world.garden_blessing_count(str(b["id"]))
		if owned > 0:
			Ui.ctext(self, Rect2(cr.position.x + 10.0, cr.position.y + 140.0, cr.size.x - 20.0, 22.0), "보유 중첩 ×%d → ×%d" % [owned, owned + 1], 13, Ui.GOLD, Ui.sans(), 1)
		else:
			Ui.ctext(self, Rect2(cr.position.x + 10.0, cr.position.y + 140.0, cr.size.x - 20.0, 22.0), "새로운 기운", 13, Color(0.72, 0.68, 0.86), Ui.sans(), 1)
		var dy := _wrap_text(Vector2(cr.position.x + 18.0, cr.position.y + 172.0), str(b["desc"]), cr.size.x - 36.0, 16, Ui.TEXT, 24)
		var br := Rect2(cr.position.x + 26.0, cr.end.y - 58.0, cr.size.x - 52.0, 42.0)
		Ui.panel(self, br, Color(0.22, 0.16, 0.3, 0.95), col, 9, 2, 0)
		Ui.ctext(self, br, "이 기운 받기", 17, col.lightened(0.25), Ui.serif(), 1)
		garden_card_rects.append({"rect": cr, "idx": i})
	Ui.ctext(self, Rect2(x, y + h - 34.0, w, 24.0), "카드를 탭하면 즉시 적용 · 다음 스테이지로 이어집니다 (전투는 멈춰 있음)", 12, Ui.TEXT_DIM)

func _garden_pick_press(pos: Vector2) -> void:
	if world == null or world.player == null:
		return
	if garden_auto_rect.has_point(pos):
		var p: Player = world.player
		p.garden_auto = not p.garden_auto
		if p.garden_auto:
			world.garden_pick_t = 0.25
			toast("AUTO — 가장 좋은 기운을 자동으로 선택합니다", Color(0.82, 1.0, 0.86))
		else:
			toast("AUTO 기운 자동 선택 해제", Ui.TEXT_DIM)
		Sfx.play("click", -4.0)
		return
	for c in garden_card_rects:
		if (c["rect"] as Rect2).has_point(pos):
			if world.garden_pick_blessing(int(c["idx"])):
				Sfx.play("click", -3.0, 1.15)
			return

func _draw_vignette() -> void:
	if vignette <= 0.0:
		return
	var a: float = clampf(vignette / 0.75, 0.0, 1.0) * 0.55
	var c := Color(0.8, 0.05, 0.03, a)
	var th := 46.0
	draw_rect(Rect2(0, 0, size.x, th), c)
	draw_rect(Rect2(0, size.y - th, size.x, th), c)
	draw_rect(Rect2(0, 0, th, size.y), c)
	draw_rect(Rect2(size.x - th, 0, th, size.y), c)

func _draw_status(p: Player) -> void:
	var panel := Rect2(14, 12, 368, 112)
	Ui.panel(self, panel, Ui.INK, Ui.GOLD_DIM, 12, 2, 4)
	Ui.ltext(self, Vector2(28, 16), "여명 도사", 25, Ui.GOLD, Ui.serif(), 3)
	Ui.ltext(self, Vector2(146, 21), "Lv.%d" % p.level, 21, Ui.TEXT, Ui.sans(), 3)
	Ui.rtext(self, Vector2(370, 24), "전투력 %s" % Ui.fmt(int(p.power())), 16, Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	var hp_r := Rect2(26, 54, 344, 21)
	Ui.bar(self, hp_r, p.hp / p.max_hp, Color(0.82, 0.19, 0.17), Color(0.05, 0.02, 0.02, 0.88), 6)
	if p.shield_hp > 0.0:
		var sw: float = clampf(p.shield_hp / p.max_hp, 0.0, 1.0) * hp_r.size.x
		draw_rect(Rect2(hp_r.position.x + 2, hp_r.position.y + 1, sw - 4, 5), Color(0.55, 0.82, 1.0, 0.85))
	Ui.ctext(self, hp_r, "HP  %s / %s%s" % [Ui.fmt(int(ceil(p.hp))), Ui.fmt(int(p.max_hp)), ("   보호막 %d" % int(p.shield_hp)) if p.shield_hp > 0.0 else ""], 15, Color(1, 0.96, 0.9), Ui.sans(), 3)
	var mp_r := Rect2(26, 78, 344, 17)
	Ui.bar(self, mp_r, p.mp / p.max_mp, Color(0.2, 0.45, 0.9), Color(0.03, 0.04, 0.08, 0.88), 5)
	Ui.ctext(self, mp_r, "MP  %s / %s" % [Ui.fmt(int(p.mp)), Ui.fmt(int(p.max_mp))], 13, Color(0.9, 0.95, 1.0), Ui.sans(), 3)
	var need: int = GameData.exp_needed(p.level)
	var exp_r := Rect2(26, 100, 254, 6)
	Ui.bar(self, exp_r, float(p.exp) / float(need), Color(0.95, 0.78, 0.3), Color(0.05, 0.04, 0.03, 0.88), 3)
	Ui.rtext(self, Vector2(370, 94), "EXP %d%%" % int(clampf(float(p.exp) / float(need), 0.0, 1.0) * 100.0), 13, Ui.TEXT_DIM)
	# v0.6.0 — 전투력 기반 보상 감소 경고 (고위험/하위 사냥터)
	if not world.in_dungeon():
		var rtxt: String = GameData.reward_pct_text(p.power(), world.current_reward_zone_rec())
		if rtxt != "":
			var st: String = world.current_reward_state()
			var wc: Color = Color(1.0, 0.45, 0.38) if st == "high_risk" else Color(1.0, 0.8, 0.4)
			var wr := Rect2(size.x - 16.0 - 368.0, 176.0, 368.0, 24.0)
			Ui.panel(self, wr, Color(0.18, 0.06, 0.05, 0.92) if st == "high_risk" else Color(0.16, 0.12, 0.05, 0.92), wc, 7, 1, 0)
			Ui.ctext(self, wr, "%s  권장 전투력 %s" % [rtxt, Ui.fmt(int(world.current_reward_zone_rec()))], 13, wc, Ui.sans(), 2)
	# 엽전 / 금전 / 처치 / 화첩
	draw_circle(Vector2(31, 141), 10.0, Color(0.35, 25.0 / 100.0, 0.05))
	draw_circle(Vector2(31, 141), 8.5, Color(1.0, 0.82, 0.3))
	draw_circle(Vector2(31, 141), 5.0, Color(1.0, 0.94, 0.65))
	Ui.ltext(self, Vector2(48, 131), "엽전 %s" % Ui.fmt(p.gold), 17, Ui.GOLD, Ui.sans(), 3)
	Ui.ltext(self, Vector2(154, 132), "금전 %d" % p.gold_coin, 16, Color(1.0, 0.8, 0.35), Ui.sans(), 3)
	Ui.rtext(self, Vector2(382, 132), "강화 %d · 돌파 %d" % [p.stones, p.break_stones], 13, Color(0.9, 0.82, 0.68), Ui.sans(), 3)
	Ui.ltext(self, Vector2(16, 158), "도감 +%d%%  ·  처치 %s  ·  화첩 %d/%d  ·  회피 %d회" % [GameData.codex_total_shards(p.codex) * 2, Ui.fmt(p.kills), GameData.codex_total_shards(p.codex), GameData.codex_max_total(), p.evade_count], 12, Color(0.85, 0.8, 0.68), Ui.sans(), 3)

func _draw_quest_panel() -> void:
	var q: Dictionary = world.quest_def()
	var done: bool = world.quest_is_done()
	var r := _quest_rect()
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var repeat_q: bool = bool(q.get("repeat", false))
	var pulse: float = 0.5 + 0.5 * sin(time * 5.5)
	if done:
		var glow: float = 0.5 * pulse + clampf(quest_done_pulse, 0.0, 1.0)
		draw_style_box(Ui.sb(Color(1.0, 0.82, 0.35, 0.10 + 0.12 * glow), Color(1.0, 0.86, 0.42, 0.30 + 0.45 * glow), 16, 3, 0), r.grow(2.0 + 3.0 * glow))
		Ui.panel(self, r, Color(0.14, 0.10, 0.04, 0.90), Color(1.0, 0.84, 0.38, 0.85 + 0.15 * pulse), 12, 3, 6)
	else:
		Ui.panel(self, r, Color(0.05, 0.04, 0.033, 0.68), Color(0.76, 0.62, 0.33, 0.72), 12, 2, 3)
	Ui.ltext(self, Vector2(x + 14, y + 8), "가이드 퀘스트", 15, Color(1.0, 0.9, 0.55) if done else Ui.GOLD, Ui.serif(), 2)
	var step_txt: String = "무한 반복" if repeat_q else "%d / %d" % [world.quest_idx + 1, GameData.QUEST_MAIN_COUNT]
	Ui.rtext(self, Vector2(x + w - 14, y + 11), step_txt, 13, Color(1.0, 0.88, 0.55) if done else Ui.TEXT_DIM, Ui.sans(), 2)
	Ui.ltext(self, Vector2(x + 14, y + 28), str(q["title"]), 22, Color(1.0, 0.9, 0.62) if done else Ui.GOLD, Ui.serif(), 3)
	var need: int = int(q["need"])
	var prog: int = mini(world.quest_prog, need)
	_clip(Vector2(x + 14, y + 60), str(q["desc"]), 236.0, 15, Ui.TEXT)
	Ui.rtext(self, Vector2(x + w - 14, y + 60), "달성!" if done else "%d / %d" % [prog, need], 15, Ui.GREEN if done else Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	var bar_r := Rect2(x + 14, y + 85, w - 28, 7)
	Ui.bar(self, bar_r, float(prog) / float(maxi(1, need)), Color(1.0, 0.8, 0.3) if done else Color(0.86, 0.68, 0.3), Color(0.04, 0.03, 0.025, 0.9), 4)
	var parts: Array = []
	if int(q.get("gold", 0)) > 0:
		parts.append("%s 엽전" % Ui.fmt(int(q["gold"])))
	if int(q.get("hp_pot", 0)) > 0:
		parts.append("체력약 %d" % int(q["hp_pot"]))
	if int(q.get("mp_pot", 0)) > 0:
		parts.append("마나약 %d" % int(q["mp_pot"]))
	if int(q.get("exp", 0)) > 0:
		parts.append("EXP %d" % int(q["exp"]))
	_clip(Vector2(x + 14, y + 98), "보상  " + " · ".join(parts), w - 28.0, 13, Color(0.95, 0.85, 0.62))
	var item_names: Array = GameData.quest_reward_item_names(q)
	if item_names.size() > 0:
		var rc: Color = GameData.RARITY_COLORS[int(q["items"][0]["rarity"])]
		_clip(Vector2(x + 14, y + 118), "장비  " + " · ".join(item_names), w - 28.0, 13, rc)
	elif str(q.get("skill", "")) != "":
		_clip(Vector2(x + 14, y + 118), "도술  [%s] 해금" % GameData.skill_name(str(q["skill"])), w - 28.0, 13, Ui.GOLD)
	elif q.has("talisman"):
		_clip(Vector2(x + 14, y + 118), "부적  %s" % str(GameData.TAL_SETS[str(q["talisman"])]["name"]), w - 28.0, 13, GameData.TAL_SETS[str(q["talisman"])]["color"])
	var foot := Rect2(x + 10, y + h - 42, w - 20, 30)
	if done:
		Ui.panel(self, foot, Color(1.0, 0.80, 0.32, 0.92 + 0.08 * pulse), Color(1.0, 0.95, 0.7), 8, 2, 4)
		Ui.ctext(self, foot, "보상 받기  ▶", 17, Color(0.16, 0.09, 0.02), Ui.serif(), 0)
	else:
		Ui.panel(self, foot, Color(0.10, 0.08, 0.055, 0.82), Color(0.6, 0.5, 0.28, 0.6), 8, 1, 0)
		var hint_txt := "탭 → 길잡이 자동 이동 · AUTO 사냥"
		if str(q["type"]) == "ult":
			hint_txt = "탭 → 각성비기 버튼 안내"
		elif str(q["type"]) == "chest":
			hint_txt = "탭 → 숨은 보물상자로 자동 이동"
		elif str(q.get("zone", "")) != world.zone_id and str(q.get("zone", "")) != "":
			hint_txt = "탭 → %s로 이동 · AUTO" % str(GameData.ZONES[str(q["zone"])]["name"])
		elif world.auto_hunt and world.quest_auto_tap:
			hint_txt = "● 길잡이 진행 중 — 자동 이동·사냥"
		_clip(Vector2(x + 18, y + h - 39), hint_txt, w - 36.0, 13, Ui.GREEN if (world.auto_hunt and world.quest_auto_tap) else Color(0.9, 0.8, 0.58), true)

func _wrap_text(pos: Vector2, text: String, max_w: float, sz: int, color: Color, line_h: int = 18) -> float:
	var f: Font = Ui.sans()
	var y := pos.y
	var lines: Array = []
	var cur := ""
	for ch in text:
		if ch == "\n":
			lines.append(cur)
			cur = ""
			continue
		if f.get_string_size(cur + ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w and cur != "":
			lines.append(cur)
			cur = ch
		else:
			cur += ch
	if cur != "":
		lines.append(cur)
	for ln in lines:
		draw_string(f, Vector2(pos.x, y + f.get_ascent(sz)), ln, HORIZONTAL_ALIGNMENT_LEFT, max_w, sz, color)
		y += line_h
	return y

func _clip(pos: Vector2, text: String, max_w: float, sz: int, color: Color, center: bool = false) -> void:
	var f: Font = Ui.sans()
	var y := pos.y + f.get_ascent(sz)
	if center:
		draw_string(f, Vector2(pos.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, max_w, sz, color)
	else:
		draw_string(f, Vector2(pos.x, y), text, HORIZONTAL_ALIGNMENT_LEFT, max_w, sz, color)

func _draw_boss_bar() -> void:
	var is_wb: bool = world.world_boss_alive
	if not is_wb and not world.boss_alive:
		return
	var b = world.world_boss if is_wb else world.boss
	if b == null or not is_instance_valid(b) or not b.alive:
		return
	var w := 500.0
	var x := size.x * 0.5 - w * 0.5
	var title_str: String = "%s   Lv.%d%s" % [str(b.mname), b.level, "   [혈월 폭주]" if b.enraged else ""]
	var title_col := Color(1.0, 0.72, 0.55)
	var edge_col := Color(0.75, 0.2, 0.16)
	var fill_col := Color(0.88, 0.16, 0.13)
	if is_wb:
		title_str = "월드 보스 · %s   Lv.%d   기여도 %d%% (%s등급)" % [str(b.mname), b.level, int(round(world.world_boss_contrib_pct() * 100.0)), world.world_boss_grade_now()]
		title_col = Color(1.0, 0.84, 0.46)
		edge_col = Color(0.88, 0.62, 0.2)
		fill_col = Color(0.92, 0.5, 0.14)
	Ui.ctext(self, Rect2(x, 114, w, 26), title_str, 18, title_col, Ui.serif(), 4)
	var bar_r := Rect2(x, 146, w, 24)
	Ui.panel(self, Rect2(x - 8, 144, w + 16, 28), Color(0.05, 0.02, 0.02, 0.9), edge_col, 8, 2, 3)
	Ui.bar(self, bar_r, b.hp_ratio(), fill_col, Color(0.06, 0.02, 0.02, 0.9), 5)
	draw_rect(Rect2(bar_r.position.x + 3, bar_r.position.y + 3, (bar_r.size.x - 6) * b.hp_ratio(), 4), Color(1, 0.75, 0.55, 0.35))
	if is_wb:
		for th in [GameData.WORLD_BOSS_THRESH_B, GameData.WORLD_BOSS_THRESH_A, GameData.WORLD_BOSS_THRESH_S]:
			var tx: float = bar_r.position.x + bar_r.size.x * float(th)
			draw_line(Vector2(tx, bar_r.position.y), Vector2(tx, bar_r.end.y), Color(1.0, 0.9, 0.5, 0.6), 1.5)
	Ui.ctext(self, bar_r, "%s / %s" % [Ui.fmt(int(ceil(b.hp))), Ui.fmt(int(b.max_hp))], 15, Color(1, 0.95, 0.9), Ui.sans(), 3)

func _target_bar_data() -> Dictionary:
	if world.boss_alive and world.boss != null and is_instance_valid(world.boss) and world.boss.alive:
		return {}
	var t: Monster = world.target_monster
	if t == null or not is_instance_valid(t) or not t.alive or t.is_boss:
		return {}
	var st_txt := ""
	if t.mark_t > 0.0: st_txt += " 표식×%d" % t.mark_stacks
	if t.burn_t > 0.0: st_txt += " 화상×%d" % t.burn_stacks
	if t.shock_t > 0.0: st_txt += " 감전"
	if t.bleed_t > 0.0: st_txt += " 출혈×%d" % t.bleed_stacks
	if t.curse_t > 0.0: st_txt += " 저주"
	if t.bind_t > 0.0 or t.stun > 0.0: st_txt += " 속박"
	return {"name": t.mname, "level": t.level, "hp": t.hp, "max_hp": t.max_hp, "ratio": t.hp_ratio(), "st": st_txt}

func _draw_target_bar() -> void:
	var d: Dictionary = _target_bar_data()
	if d.is_empty():
		return
	var left_bound := 392.0
	var right_bound := size.x - 462.0
	var w: float = clampf(right_bound - left_bound, 220.0, 340.0)
	var x: float = clampf(size.x * 0.5 - w * 0.5, left_bound, maxf(left_bound, right_bound - w))
	Ui.panel(self, Rect2(x - 8, 8, w + 16, 66), Color(0.05, 0.03, 0.025, 0.80), Color(0.72, 0.28, 0.22, 0.85), 10, 2, 3)
	Ui.ctext(self, Rect2(x, 12, w, 22), "%s   Lv.%d%s" % [d["name"], int(d["level"]), str(d["st"])], 19, Color(1.0, 0.80, 0.68), Ui.serif(), 3)
	var bar_r := Rect2(x, 42, w, 20)
	Ui.bar(self, bar_r, float(d["ratio"]), Color(0.86, 0.2, 0.16), Color(0.07, 0.02, 0.02, 0.9), 5)
	Ui.ctext(self, bar_r, "%s / %s" % [Ui.fmt(int(ceil(float(d["hp"])))), Ui.fmt(int(float(d["max_hp"])))], 13, Color(1, 0.95, 0.9), Ui.sans(), 3)

func _draw_preset_buttons(p: Player) -> void:
	var prs: Array = _preset_rects()
	var labels: Array = ["A", "B"]
	var roles: Array = [str(p.preset_names.get("A", "사냥 광역")), str(p.preset_names.get("B", "보스 단일"))]
	for i in 2:
		var r: Rect2 = prs[i]
		var key: String = labels[i]
		var on: bool = p.active_preset == key
		var bg: Color = Color(0.34, 0.22, 0.08, 0.95) if on else Color(0.10, 0.085, 0.07, 0.88)
		Ui.panel(self, r, bg, Ui.GOLD if on else Color(0.45, 0.37, 0.24), 10, 2 if on else 1, 2)
		draw_circle(Vector2(r.position.x + 20.0, r.position.y + 23.0), 6.0, Ui.GOLD if on else Color(0.45, 0.4, 0.32))
		Ui.ltext(self, Vector2(r.position.x + 32.0, r.position.y + 4.0), "프리셋 %s" % key, 17, Ui.GOLD if on else Ui.TEXT, Ui.serif(), 2)
		Ui.rtext(self, Vector2(r.end.x - 10.0, r.position.y + 9.0), str(roles[i]), 12, Ui.TEXT_DIM if not on else Color(1.0, 0.9, 0.68), Ui.sans(), 2)
		Ui.ltext(self, Vector2(r.position.x + 32.0, r.position.y + 24.0), "장착 중" if on else "탭하여 전환", 11, Ui.GREEN if on else Color(0.7, 0.62, 0.5), Ui.sans(), 1)

func _draw_potion_auto_chip(p: Player) -> void:
	var r := _potion_auto_rect()
	var pct: int = p.potion_auto_pct
	var on: bool = pct > 0
	Ui.panel(self, r, Color(0.20, 0.08, 0.07, 0.9) if on else Color(0.1, 0.1, 0.1, 0.78), Color(0.95, 0.5, 0.45) if on else Color(0.42, 0.4, 0.36), 9, 2 if on else 1, 2)
	Ui.ctext(self, r, "물약 자동 %s" % ("%d%%" % pct if on else "끄기"), 14, Color(1.0, 0.86, 0.82) if on else Ui.TEXT_DIM, Ui.sans(), 2)

func _draw_top_buttons(p: Player) -> void:
	var ar := _auto_rect()
	var on: bool = world.auto_hunt
	var bg := Color(0.12, 0.42, 0.22, 0.95) if on else Color(0.14, 0.11, 0.09, 0.95)
	var border := Color(0.45, 0.95, 0.55) if on else Ui.GOLD_DIM
	Ui.panel(self, ar, bg, border, 10, 2, 3)
	var dot_c := Color(0.5, 1.0, 0.55) if on else Color(0.45, 0.42, 0.38)
	draw_circle(Vector2(ar.position.x + 20, ar.position.y + 26), 7.0, dot_c)
	Ui.ltext(self, Vector2(ar.position.x + 33, ar.position.y + 11), "AUTO", 20, Color(0.9, 1.0, 0.9) if on else Ui.TEXT, Ui.sans(), 2)
	Ui.rtext(self, Vector2(ar.end.x - 10, ar.position.y + 15), "ON" if on else "OFF", 15, dot_c, Ui.sans(), 2)
	var mr := _menu_rect()
	Ui.panel(self, mr, Color(0.16, 0.12, 0.09, 0.95), Ui.GOLD if (bag_pulse > 0.0) else Ui.GOLD_DIM, 10, 2, 3)
	Ui.ctext(self, mr, "메뉴", 20, Ui.TEXT, Ui.sans(), 2)
	if bag_pulse > 0.0:
		draw_circle(Vector2(mr.end.x - 10, mr.position.y + 10), 7.0 * (1.0 + 0.25 * absf(sin(time * 8.0))), Color(1.0, 0.3, 0.25))
	var sr := _save_rect()
	Ui.panel(self, sr, Color(0.12, 0.10, 0.09, 0.95), Ui.GOLD_DIM, 10, 2, 3)
	Ui.ctext(self, sr, "저장", 18, Ui.TEXT_DIM, Ui.sans(), 2)
	var ts := _test_rect()
	Ui.panel(self, ts, Color(0.11, 0.09, 0.13, 0.95), Color(0.62, 0.58, 0.88, 0.9), 10, 2, 3)
	Ui.ctext(self, ts, "TEST", 17, Color(0.84, 0.80, 1.0), Ui.sans(), 2)
	# 영단(요괴 구슬) 버튼
	var yr := _yeongdan_rect()
	var yd_total: int = int(p.yeongdan.get("low", 0)) + int(p.yeongdan.get("mid", 0)) + int(p.yeongdan.get("high", 0))
	Ui.panel(self, yr, Color(0.13, 0.10, 0.16, 0.95), Color(0.78, 0.58, 1.0) if yd_total > 0 else Color(0.42, 0.36, 0.48), 10, 2, 3)
	Ui.ctext(self, yr, "영단", 17, Color(0.9, 0.82, 1.0) if yd_total > 0 else Ui.TEXT_DIM, Ui.sans(), 2)
	if yd_total > 0:
		var pulse: float = 0.65 + 0.35 * absf(sin(time * 5.0))
		draw_circle(Vector2(yr.end.x - 9.0, yr.position.y + 9.0), 10.0, Color(0.55, 0.32, 0.9, 0.95))
		Ui.ctext(self, Rect2(yr.end.x - 19.0, yr.position.y - 2.0, 20.0, 20.0), str(mini(yd_total, 99)), 11, Color(1, 0.96, 1.0), Ui.sans(), 0)
		if pulse > 0.8:
			draw_arc(Vector2(yr.end.x - 9.0, yr.position.y + 9.0), 12.0, 0.0, TAU, 18, Color(0.75, 0.55, 1.0, 0.7), 2.0, true)
	# v0.5.0 월드맵 버튼 — 8개 구역 선택 모달 (현재 구역·상자 달성도 표시)
	var wmr := _worldmap_rect()
	var zd_now: Dictionary = GameData.ZONES.get(world.zone_id, GameData.ZONES["village"])
	var opened_now := 0
	for v in world.chests_state.get(world.zone_id, [0, 0, 0]):
		if int(v) == 1:
			opened_now += 1
	Ui.panel(self, wmr, Color(0.13, 0.11, 0.07, 0.94), Color(0.82, 0.68, 0.36), 9, 2, 2)
	draw_circle(Vector2(wmr.position.x + 20.0, wmr.position.y + 21.0), 6.0, Color(0.55, 0.85, 1.0))
	Ui.ltext(self, Vector2(wmr.position.x + 34.0, wmr.position.y + 3.0), "월드맵", 15, Color(0.85, 0.93, 1.0), Ui.serif(), 2)
	Ui.ltext(self, Vector2(wmr.position.x + 34.0, wmr.position.y + 21.0), "◆ %s  ·  상자 %d/3  ·  %d개 구역" % [str(zd_now["name"]), opened_now, GameData.ZONE_ORDER.size()], 11, Color(0.95, 0.85, 0.62), Ui.sans(), 1)
	Ui.rtext(self, Vector2(wmr.end.x - 10.0, wmr.position.y + 10.0), "구역 선택 ▶", 12, Ui.GOLD, Ui.sans(), 1)
	# 시점 회전
	var rl := _rot_left_rect()
	var rr := _rot_right_rect()
	for k in 2:
		var r: Rect2 = rl if k == 0 else rr
		Ui.panel(self, r, Color(0.1, 0.09, 0.08, 0.86), Color(0.55, 0.46, 0.3, 0.85), 10, 2, 2)
		Ui.ctext(self, r, "◀" if k == 0 else "▶", 22, Ui.TEXT, Ui.sans(), 2)
	Ui.ctext(self, Rect2(size.x - 72.0, 404.0, 72.0, 16.0), "시점 회전", 12, Ui.TEXT_DIM, Ui.sans(), 2)
	# 비경 · 전장 · 절전 버튼 (지역 이동 줄 왼쪽)
	var dbr := _dungeon_btn_rect()
	var in_dg: bool = world.in_dungeon() and not world.is_arena()
	Ui.panel(self, dbr, Color(0.30, 0.12, 0.08, 0.95) if in_dg else Color(0.13, 0.09, 0.08, 0.92), Color(1.0, 0.55, 0.3) if in_dg else Color(0.58, 0.42, 0.28), 9, 2 if in_dg else 1, 2)
	Ui.ctext(self, dbr, "비경", 16, Color(1.0, 0.8, 0.6) if in_dg else Ui.TEXT, Ui.serif(), 2)
	var abr := _arena_btn_rect()
	var in_ar: bool = world.is_arena()
	Ui.panel(self, abr, Color(0.10, 0.22, 0.32, 0.95) if in_ar else Color(0.09, 0.12, 0.16, 0.92), Color(0.55, 0.85, 1.0) if in_ar else Color(0.36, 0.5, 0.6), 9, 2 if in_ar else 1, 2)
	Ui.ctext(self, abr, "전장", 16, Color(0.78, 0.92, 1.0) if in_ar else Ui.TEXT, Ui.serif(), 2)
	var sbr := _sleep_btn_rect()
	var sl_on: bool = world.sleep_mode
	Ui.panel(self, sbr, Color(0.08, 0.12, 0.24, 0.95) if sl_on else Color(0.09, 0.10, 0.14, 0.92), Color(0.55, 0.75, 1.0) if sl_on else Color(0.4, 0.46, 0.58), 9, 2 if sl_on else 1, 2)
	Ui.ctext(self, sbr, "절전", 16, Color(0.82, 0.9, 1.0) if sl_on else Ui.TEXT, Ui.serif(), 2)
	# BGM 토글 (v0.4.1) — 켜짐: 금색 테두리/음표 색, 꺼짐: 회색
	var br := _bgm_rect()
	var bgm_on: bool = Sfx.music_on
	Ui.panel(self, br, Color(0.22, 0.16, 0.07, 0.95) if bgm_on else Color(0.10, 0.095, 0.09, 0.9), Color(0.95, 0.8, 0.42) if bgm_on else Color(0.42, 0.38, 0.34), 9, 2 if bgm_on else 1, 2)
	Ui.ctext(self, Rect2(br.position.x, br.position.y + 2.0, br.size.x, 20.0), "BGM", 11, Color(1.0, 0.9, 0.62) if bgm_on else Color(0.6, 0.55, 0.48), Ui.sans(), 2)
	Ui.ctext(self, Rect2(br.position.x, br.position.y + 21.0, br.size.x, 18.0), "ON" if bgm_on else "OFF", 12, Color(0.72, 0.98, 0.72) if bgm_on else Color(0.58, 0.5, 0.46), Ui.sans(), 2)

func _draw_dungeon_bar() -> void:
	if not world.in_dungeon():
		return
	if world.is_arena():
		_draw_arena_bar()
		return
	var dd: Dictionary = world.dungeon_def()
	var ac: Color = dd["accent"]
	var w := 378.0
	var x := 392.0
	var r := Rect2(x, 8.0, w, 62.0)
	Ui.panel(self, r, Color(0.05, 0.04, 0.035, 0.92), Color(ac.r, ac.g, ac.b, 0.9), 10, 2, 3)
	Ui.ltext(self, Vector2(x + 12.0, 8.0), str(dd["name"]), 19, ac.lightened(0.15), Ui.serif(), 2)
	Ui.rtext(self, Vector2(x + w - 78.0, 13.0), world.dungeon_timer_text(), 19, Ui.GOLD, Ui.sans(), 2)
	dungeon_leave_rect = Rect2(x + w - 70.0, 9.0, 60.0, 30.0)
	Ui.button(self, dungeon_leave_rect, "나가기", {"size": 13})
	var bm: Monster = world.dungeon_boss()
	if bm != null:
		var bar_r := Rect2(x + 12.0, 39.0, w - 24.0, 18.0)
		Ui.bar(self, bar_r, bm.hp_ratio(), Color(0.88, 0.16, 0.13), Color(0.06, 0.02, 0.02, 0.9), 5)
		Ui.ctext(self, bar_r, "%s  %s / %s" % [bm.mname, Ui.fmt(int(ceil(bm.hp))), Ui.fmt(int(bm.max_hp))], 12, Color(1, 0.95, 0.9), Ui.sans(), 3)
	else:
		Ui.ltext(self, Vector2(x + 12.0, 38.0), world.dungeon_progress_text(), 13, Ui.TEXT, Ui.sans(), 1)

## v0.4.0 / v0.6.0 문파 전장 상단 바 — 결계지 수호전(석등 HP·보호막·성소·단계) / 유물 쟁탈전(4파전·황금 신기) / 요신 토벌령(등급)
func _draw_arena_bar() -> void:
	if not world.is_arena():
		return
	var dd: Dictionary = world.dungeon_def()
	var ac: Color = dd["accent"]
	var w := 378.0
	var x := 392.0
	var r := Rect2(x, 8.0, w, 62.0)
	Ui.panel(self, r, Color(0.04, 0.05, 0.06, 0.93), Color(ac.r, ac.g, ac.b, 0.92), 10, 2, 3)
	var mode: String = world.arena_mode()
	var title_txt: String = str(dd["name"])
	if mode == "defense":
		title_txt = "결계지 수호전 %d단계" % world.arena_defense_stage
	Ui.ltext(self, Vector2(x + 10.0, 3.0), title_txt, 16, ac.lightened(0.15), Ui.serif(), 2)
	Ui.rtext(self, Vector2(x + w - 66.0, 6.0), world.dungeon_timer_text(), 16, Ui.GOLD, Ui.sans(), 2)
	dungeon_leave_rect = Rect2(x + w - 58.0, 4.0, 50.0, 23.0)
	Ui.button(self, dungeon_leave_rect, "나가기", {"size": 11})
	if mode == "garden":
		var bm: Monster = world.dungeon_boss()
		if bm != null:
			var bar_r := Rect2(x + 10.0, 28.0, w - 20.0, 15.0)
			Ui.bar(self, bar_r, bm.hp_ratio(), Color(0.82, 0.42, 1.0), Color(0.05, 0.02, 0.06, 0.9), 5)
			Ui.ctext(self, bar_r, "%s  %s / %s" % [bm.mname, Ui.fmt(int(ceil(bm.hp))), Ui.fmt(int(ceil(bm.max_hp)))], 11, Color(1, 0.95, 1.0), Ui.sans(), 3)
		else:
			_clip(Vector2(x + 10.0, 27.0), world.dungeon_progress_text(), w - 20.0, 11, Color(0.92, 0.84, 1.0))
		_clip(Vector2(x + 10.0, 45.0), "기운: " + world.garden_mods_summary(), w - 20.0, 10, Color(0.78, 0.68, 1.0))
	elif mode == "defense":
		var pct: float = world.arena_lantern_pct()
		var bar_r := Rect2(x + 10.0, 25.0, 160.0, 15.0)
		var lc: Color = Color(0.55, 0.85, 1.0) if pct > 0.35 else Color(1.0, 0.55, 0.4)
		Ui.bar(self, bar_r, pct, lc, Color(0.03, 0.04, 0.06, 0.9), 5)
		var sup: float = world.arena_lantern_shield_pct()
		if sup > 0.0:
			draw_rect(Rect2(bar_r.position.x + 2.0, bar_r.position.y + 1.0, (bar_r.size.x - 4.0) * sup, 3.0), Color(0.62, 0.9, 1.0, 0.9))
		Ui.ctext(self, bar_r, "석등 %d / %d" % [int(ceil(world.arena_lantern_hp)), int(ceil(world.arena_lantern_max))], 11, Color(1, 0.96, 0.92), Ui.sans(), 3)
		Ui.ltext(self, Vector2(x + 178.0, 22.0), "웨이브 %d · 처치 %d · 동료 %d명" % [world.arena_wave_n, world.arena_defense_kills, world._arena_ally_count()], 11, Ui.TEXT, Ui.sans(), 2)
		var timers: String = "성소 %ds/%ds · 수리 %s · 보호막 %d%%" % [int(ceil(maxf(0.0, float(world.arena_sanctum_t[0])))), int(ceil(maxf(0.0, float(world.arena_sanctum_t[1])))), ("등장!" if world.arena_repair_active else "%ds" % int(ceil(maxf(0.0, world.arena_repair_t)))), int(round(sup * 100.0))]
		Ui.ltext(self, Vector2(x + 178.0, 36.0), timers, 10, Color(0.82, 0.9, 1.0), Ui.sans(), 1)
		var sub_txt: String = "180초 사수 · 성소 2곳 · 중간 정예 관문장 · 마지막 30초 거대 보스"
		if world.arena_boss_spawned:
			sub_txt = "거대 문파 보스 난입! 석등을 지켜내세요"
		elif world.arena_elite_spawned:
			sub_txt = "정예 관문장 출현 — 성소로 아군 전체 버프를 받으세요"
		Ui.ltext(self, Vector2(x + 10.0, 49.0), sub_txt, 10, Ui.TEXT_DIM, Ui.sans(), 1)
	elif mode == "trial":
		var bm: Monster = world.trial_boss
		var bar_r := Rect2(x + 10.0, 29.0, w - 20.0, 14.0)
		var ratio: float = 0.0
		var bname: String = GameData.ARENA_TRIAL_BOSS_NAME
		var bhp: float = 0.0
		if bm != null and is_instance_valid(bm):
			ratio = clampf(bm.hp / maxf(bm.max_hp, 1.0), 0.0, 1.0)
			bname = bm.mname
			bhp = maxf(0.0, bm.hp)
		Ui.bar(self, bar_r, ratio, Color(0.95, 0.42, 0.22), Color(0.06, 0.02, 0.02, 0.9), 5)
		Ui.ctext(self, bar_r, "%s  %s / %s" % [bname, Ui.fmt(int(ceil(bhp))), Ui.fmt(int(ceil(world.trial_boss_max_hp)))], 10, Color(1, 0.95, 0.9), Ui.sans(), 3)
		var gtxt: String = world.trial_grade()
		var gc: Color = GameData.trial_grade_color(gtxt)
		Ui.ltext(self, Vector2(x + 10.0, 46.0), "기여도 %d%% · 예상 등급 %s · 처치 %d · 동료 %d명" % [int(round(world.trial_damage_ratio() * 100.0)), gtxt, world.dungeon_kills, world._arena_ally_count()], 11, gc, Ui.sans(), 2)
	else:
		for i in 4:
			var tm: Dictionary = GameData.ARENA_TEAMS[i]
			var tc: Color = tm["color"]
			var cr := Rect2(x + 6.0 + i * 92.0, 27.0, 88.0, 22.0)
			var mine: bool = i == 0
			Ui.panel(self, cr, Color(tc.r * 0.28, tc.g * 0.28, tc.b * 0.28, 0.96) if mine else Color(0.08, 0.075, 0.07, 0.92), tc if mine else Color(tc.r, tc.g, tc.b, 0.55), 6, 2 if mine else 1, 0)
			Ui.ctext(self, cr, "%s %d" % [str(tm["short"]), int(world.arena_scores[i])], 13, tc.lightened(0.2), Ui.serif() if mine else Ui.sans(), 2 if mine else 1)
		var buf_txt: String = ""
		if world.relic_shrine_speed_t > 0.0:
			buf_txt += "신속 %ds " % int(ceil(world.relic_shrine_speed_t))
		if world.relic_shrine_shield_t > 0.0:
			buf_txt += "수호 %ds " % int(ceil(world.relic_shrine_shield_t))
		Ui.ltext(self, Vector2(x + 8.0, 48.0), "%s  ·  먼저 %d점 %s" % [world.relic_state_text(), GameData.ARENA_RELIC_SCORE, ("· " + buf_txt) if buf_txt != "" else ""], 10, Color(1.0, 0.88, 0.6), Ui.sans(), 1)

func _draw_sleep_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.012, 0.025, 0.94))
	var c := Vector2(size.x * 0.5, size.y * 0.5)
	var pulse: float = 0.5 + 0.5 * sin(time * 1.4)
	draw_circle(c + Vector2(0, -190), 110.0, Color(0.7, 0.82, 1.0, 0.05 + 0.03 * pulse))
	draw_arc(c + Vector2(0, -190), 110.0, 0.0, TAU, 48, Color(0.65, 0.78, 1.0, 0.18), 2.0, true)
	var w := 860.0
	var x := size.x * 0.5 - w * 0.5
	Ui.ctext(self, Rect2(x, 78.0, w, 48.0), "절 전 모 드", 42, Color(0.78, 0.86, 1.0), Ui.serif(), 8)
	var zone_name: String = str(GameData.ZONES.get(world.zone_id, GameData.ZONES["village"])["name"])
	Ui.ctext(self, Rect2(x, 134.0, w, 26.0), "현재 구역  ◆  %s  ◆" % zone_name, 20, Ui.TEXT_DIM, Ui.sans(), 3)
	var stats: Array = [
		["분당 처치 수", "%.1f 마리/분" % world.kills_per_min(), Color(1.0, 0.86, 0.55)],
		["시간당 영단 획득량", "%.1f 개/시간" % world.yeongdan_per_hour(), Color(0.78, 0.66, 1.0)],
		["누적 경험치 (EXP)", "+%s" % Ui.fmt(int(world.sleep_exp)), Color(0.62, 0.86, 1.0)],
		["누적 엽전", "+%s" % Ui.fmt(world.sleep_gold), Ui.GOLD],
	]
	var cw := 380.0
	var ch := 120.0
	for i in stats.size():
		var col: int = i % 2
		var row: int = int(i / 2.0)
		var cr := Rect2(x + col * (cw + 20.0), 196.0 + row * (ch + 18.0), cw, ch)
		Ui.panel(self, cr, Color(0.07, 0.09, 0.15, 0.92), Color(0.42, 0.55, 0.8, 0.75), 14, 2, 0)
		Ui.ctext(self, Rect2(cr.position.x, cr.position.y + 14.0, cw, 24.0), str(stats[i][0]), 16, Color(0.7, 0.78, 0.92), Ui.sans(), 2)
		Ui.ctext(self, Rect2(cr.position.x, cr.position.y + 46.0, cw, 48.0), str(stats[i][1]), 32, stats[i][2], Ui.serif(), 3)
	Ui.ctext(self, Rect2(x, 472.0, w, 24.0), "절전 시간  %s    ·    세션 처치 %d    ·    세션 영단 %d" % [_fmt_hms(world.sleep_time), world.sleep_kills, world.sleep_yd], 15, Ui.TEXT_DIM, Ui.sans(), 2)
	Ui.ctext(self, Rect2(x, 506.0, w, 24.0), "자동사냥 중 · 요괴를 처치하며 재화를 모으는 중입니다", 14, Color(0.58, 0.82, 0.65), Ui.sans(), 2)
	var blink: float = 0.55 + 0.45 * absf(sin(time * 2.6))
	Ui.ctext(self, Rect2(x, 590.0, w, 30.0), "화면을 탭하거나 밀어서 절전 해제", 20, Color(0.85, 0.9, 1.0, 0.55 + 0.45 * blink), Ui.sans(), 2)

func _fmt_hms(sec: float) -> String:
	var s: int = int(sec)
	return "%02d:%02d:%02d" % [int(s / 3600.0), int(s % 3600 / 60), s % 60]

func _draw_joystick() -> void:
	var base := _joy_center()
	var active := joy_active
	var alpha: float = 1.0 if active else 0.62
	draw_circle(base, 84.0, Color(0.05, 0.04, 0.035, 0.42 * alpha))
	draw_arc(base, 84.0, 0.0, TAU, 48, Color(1.0, 0.86, 0.55, 0.45 * alpha), 3.0, true)
	draw_arc(base, 58.0, 0.0, TAU, 40, Color(1.0, 0.86, 0.55, 0.18 * alpha), 2.0, true)
	for i in 4:
		var a := i * PI * 0.5
		var d := Vector2(cos(a), sin(a))
		draw_line(base + d * 68.0, base + d * 76.0, Color(1.0, 0.86, 0.55, 0.5 * alpha), 3.0, true)
	var knob: Vector2 = joy_pos if active else base
	draw_circle(knob, 36.0, Color(0.16, 0.12, 0.09, 0.85))
	draw_circle(knob, 32.0, Color(0.85, 0.68, 0.32, 0.75 if active else 0.55))
	draw_circle(knob, 18.0, Color(1.0, 0.9, 0.65, 0.55))
	if active:
		draw_arc(knob, 36.0, 0.0, TAU, 32, Color(1.0, 0.9, 0.6, 0.9), 3.0, true)

func _draw_round_btn(c: Vector2, r: float, bg: Color, border: Color, bw: float = 4.0) -> void:
	draw_circle(c, r + 5.0, Color(0.04, 0.03, 0.025, 0.55))
	draw_circle(c, r, bg)
	draw_arc(c, r, 0.0, TAU, 48, border, bw, true)

func _draw_action_buttons(p: Player) -> void:
	var a := _attack_center()
	var press: float = clampf((press_fx.get("attack", 0.0)) / 0.12, 0.0, 1.0)
	var ar := 60.0 * (1.0 - 0.06 * press)
	_draw_round_btn(a, ar, Color(0.16, 0.11, 0.08, 0.95), Color(0.93, 0.76, 0.37, 0.95), 4.0)
	var atex: Texture2D = Ui.texture("res://assets/img/icon_attack.png")
	if atex != null:
		draw_texture_rect(atex, Rect2(a.x - 40, a.y - 44, 80, 80), false)
	Ui.ctext(self, Rect2(a.x - 50, a.y + ar - 24, 100, 18), "공격", 14, Color(1, 0.94, 0.8), Ui.sans(), 3)

	# 스킬 슬롯 (기본 5칸 + 문파 해금 6칸)
	var scs: Array = _skill_centers()
	var slots: int = p.deck_slots()
	for i in slots:
		var c: Vector2 = scs[i]
		var sid := str(p.deck[i]) if i < p.deck.size() else ""
		var r := 38.0
		var cd: float = p.skill_cd[i]
		var pf: float = clampf((press_fx.get("skill%d" % i, 0.0)) / 0.15, 0.0, 1.0)
		var rr := r * (1.0 - 0.07 * pf)
		if sid == "" or not GameData.SKILLS.has(sid):
			_draw_round_btn(c, rr, Color(0.09, 0.08, 0.07, 0.85), Color(0.36, 0.32, 0.26, 0.8), 3.0)
			Ui.ctext(self, Rect2(c.x - 30, c.y - 12, 60, 24), "+", 24, Color(0.5, 0.45, 0.38))
			continue
		var s: Dictionary = GameData.SKILLS[sid]
		var bt_lv: int = p.skill_bt_level(sid)
		if bt_lv > 0:
			s = GameData.skill_effective(sid, bt_lv)
		var cdmax: float = maxf(0.01, float(s["cd"]))
		var mp_ok: bool = p.mp >= float(s["mp"])
		var fc: Color = GameData.family_color(str(s["fam"]))
		_draw_round_btn(c, rr, Color(0.13, 0.10, 0.08, 0.95), fc if (cd <= 0.0 and mp_ok) else Color(0.45, 0.4, 0.34, 0.85), 3.5)
		var ic: Texture2D = _skill_tex[i] if i < _skill_tex.size() else null
		if ic != null:
			var isz := rr * 1.62
			var tint := Color(1, 1, 1, 1.0)
			if cd > 0.0:
				tint = Color(0.5, 0.5, 0.5, 0.75)
			elif not mp_ok:
				tint = Color(0.45, 0.55, 0.8, 0.8)
			draw_texture_rect(ic, Rect2(c.x - isz * 0.5, c.y - isz * 0.5, isz, isz), false, tint)
			draw_arc(c, rr - 2.0, 0.0, TAU, 36, Color(0.06, 0.05, 0.04, 0.9), 4.0, true)
		if cd > 0.0:
			var frac: float = clampf(cd / cdmax, 0.0, 1.0)
			draw_arc(c, rr + 4.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), 40, Color(1.0, 0.82, 0.4, 0.95), 4.0, true)
			draw_circle(c, rr - 3.0, Color(0, 0, 0, 0.42))
			var cd_txt: String = "%.1f" % cd if cd < 10.0 else "%d" % int(ceil(cd))
			Ui.ctext(self, Rect2(c.x - r, c.y - 18, r * 2, 36), cd_txt, 24, Color(1, 1, 1), Ui.sans(), 4)
		elif not mp_ok:
			draw_circle(c, rr - 3.0, Color(0.05, 0.1, 0.3, 0.4))
		_clip(Vector2(c.x - 46, c.y + rr - 4), str(s["name"]), 92.0, 13, Color(1, 0.96, 0.86), true)
		Ui.ctext(self, Rect2(c.x - 40, c.y + rr + 11, 80, 14), "%d MP" % int(s["mp"]), 11, Color(0.55, 0.78, 1.0) if mp_ok else Color(1.0, 0.45, 0.4), Ui.sans(), 3)
		if bt_lv > 0:
			var maxed: bool = bt_lv >= GameData.SKILL_BREAK_MAX
			var bc2 := Vector2(c.x + rr * 0.74, c.y - rr * 0.74)
			draw_circle(bc2, 12.0, Color(1.0, 0.78, 0.25) if maxed else Color(0.16, 0.12, 0.06))
			draw_arc(bc2, 12.0, 0.0, TAU, 20, Color(1.0, 0.86, 0.45), 2.0, true)
			Ui.ctext(self, Rect2(bc2.x - 12, bc2.y - 9, 24, 18), "+%d" % bt_lv, 11, Color(0.2, 0.1, 0.02) if maxed else Color(1.0, 0.9, 0.5), Ui.sans(), 1)

	# 각성비기 (궁극기)
	var uc := _ult_center()
	var fam: String = p.active_ult_family()
	var upress: float = clampf((press_fx.get("ult", 0.0)) / 0.18, 0.0, 1.0)
	var ur := 46.0 * (1.0 - 0.07 * upress)
	var ready: bool = fam != "" and p.ult_gauge >= 100.0
	var pul: float = 0.5 + 0.5 * sin(time * 6.0)
	if ready:
		draw_arc(uc, ur + 9.0 + 4.0 * pul, 0.0, TAU, 44, Color(1.0, 0.88, 0.45, 0.35 + 0.35 * pul), 5.0, true)
	var ucol: Color = GameData.family_color(fam) if fam != "" else Color(0.4, 0.38, 0.34)
	_draw_round_btn(uc, ur, Color(0.15, 0.12, 0.08, 0.96) if fam != "" else Color(0.1, 0.09, 0.08, 0.9), (ucol.lightened(0.3) if ready else ucol), 4.5)
	if _ult_tex != null:
		var usz := ur * 1.6
		draw_texture_rect(_ult_tex, Rect2(uc.x - usz * 0.5, uc.y - usz * 0.5, usz, usz), false, Color(1, 1, 1, 1) if ready else Color(0.55, 0.55, 0.55, 0.8))
		draw_arc(uc, ur - 2.0, 0.0, TAU, 38, Color(0.06, 0.05, 0.04, 0.9), 4.0, true)
	else:
		Ui.ctext(self, Rect2(uc.x - 40, uc.y - 20, 80, 20), "각성", 15, Color(0.5, 0.47, 0.42))
		Ui.ctext(self, Rect2(uc.x - 40, uc.y + 0, 80, 20), "비기", 15, Color(0.5, 0.47, 0.42))
	# 게이지 원형
	var gfrac: float = clampf(p.ult_gauge / 100.0, 0.0, 1.0)
	draw_arc(uc, ur + 4.0, -PI * 0.5, -PI * 0.5 + TAU * gfrac, 44, Color(1.0, 0.82, 0.38, 0.95) if fam != "" else Color(0.4, 0.37, 0.32), 5.0, true)
	if fam != "":
		var u: Dictionary = GameData.ULTIMATES[fam]
		Ui.ctext(self, Rect2(uc.x - 52, uc.y + ur - 2, 104, 16), str(u["name"]), 13, ucol.lightened(0.3), Ui.sans(), 3)
		Ui.ctext(self, Rect2(uc.x - 40, uc.y - ur - 20, 80, 16), "READY!" if ready else "%d%%" % int(p.ult_gauge), 13, Color(1.0, 0.9, 0.5) if ready else Ui.TEXT_DIM, Ui.sans(), 3)
	else:
		Ui.ctext(self, Rect2(uc.x - 50, uc.y + ur + 2, 100, 16), "계열 3개 필요", 12, Ui.TEXT_DIM, Ui.sans(), 3)
	if ult_pulse > 0.0:
		draw_arc(uc, ur + 12.0, 0.0, TAU, 40, Color(1.0, 0.9, 0.5, clampf(ult_pulse, 0.0, 1.0) * 0.8), 4.0, true)

	# 안개보 (회피기)
	var dcn := _dodge_center()
	var dcd: float = p.dodge_cd
	var dmax: float = 2.2 * p.dodge_cd_mult
	var dr := 40.0
	_draw_round_btn(dcn, dr, Color(0.08, 0.14, 0.22, 0.95), Color(0.55, 0.85, 1.0) if dcd <= 0.0 else Color(0.35, 0.42, 0.5), 3.5)
	var dic: Texture2D = Ui.texture("res://assets/img/icon_dodge.png")
	if dic != null:
		draw_texture_rect(dic, Rect2(dcn.x - 31, dcn.y - 31, 62, 62), false, Color(1, 1, 1, 1) if dcd <= 0.0 else Color(0.5, 0.5, 0.55, 0.75))
	if dcd > 0.0:
		draw_circle(dcn, dr - 3.0, Color(0, 0, 0, 0.42))
		Ui.ctext(self, Rect2(dcn.x - 40, dcn.y - 16, 80, 32), "%.1f" % dcd, 22, Color(1, 1, 1), Ui.sans(), 4)
		draw_arc(dcn, dr + 3.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - clampf(dcd / dmax, 0.0, 1.0)), 36, Color(0.55, 0.85, 1.0, 0.9), 4.0, true)
	Ui.ctext(self, Rect2(dcn.x - 46, dcn.y + dr - 2, 92, 16), "안개보", 13, Color(0.8, 0.93, 1.0), Ui.sans(), 3)
	if evade_pulse > 0.0:
		draw_arc(dcn, dr + 10.0 * (1.2 - evade_pulse), 0.0, TAU, 36, Color(0.6, 0.95, 1.0, clampf(evade_pulse, 0.0, 1.0)), 4.0, true)

	# 물약
	_draw_potion(_hp_pot_center(), "hp", p.hp_pot, Color(0.95, 0.25, 0.22), "HP", press_fx.get("hp", 0.0) > 0.0)
	_draw_potion(_mp_pot_center(), "mp", p.mp_pot, Color(0.3, 0.55, 1.0), "MP", press_fx.get("mp", 0.0) > 0.0)
	# 상태이상/버프 표시
	var by := _attack_center().y - 190.0
	if p.buff_t > 0.0 or p.shield_hp > 0.0:
		Ui.ctext(self, Rect2(size.x - 420.0, by, 280.0, 20.0), "%s%s" % [("공격 +%d%%  " % int(p.buff_atk * 100.0)) if p.buff_t > 0.0 else "", ("보호막 %d" % int(p.shield_hp)) if p.shield_hp > 0.0 else ""], 14, Color(0.7, 0.95, 1.0), Ui.sans(), 3)

func _draw_potion(c: Vector2, _kind: String, count: int, col: Color, label: String, pressed: bool) -> void:
	var r := 31.0
	draw_circle(c, r + 3.0, Color(0.04, 0.03, 0.025, 0.55))
	draw_circle(c, r, Color(0.14, 0.11, 0.09, 0.95))
	draw_arc(c, r, 0.0, TAU, 36, Color(1, 1, 1, 0.75) if pressed else Color(0.85, 0.7, 0.4, 0.9), 3.0, true)
	var a := 1.0 if count > 0 else 0.35
	draw_circle(Vector2(c.x, c.y + 4.0), 11.0, Color(col.r, col.g, col.b, a))
	draw_circle(Vector2(c.x - 4.0, c.y + 0.0), 4.0, Color(1, 1, 1, 0.45 * a))
	draw_rect(Rect2(c.x - 4.0, c.y - 13.0, 8.0, 7.0), Color(0.82, 0.78, 0.7, a))
	draw_rect(Rect2(c.x - 6.0, c.y - 16.0, 12.0, 4.0), Color(0.45, 0.32, 0.2, a))
	Ui.ctext(self, Rect2(c.x - 28, c.y - 34, 56, 16), label, 13, col.lightened(0.25), Ui.sans(), 3)
	Ui.ctext(self, Rect2(c.x + 8, c.y + 4, 34, 24), "×%d" % count, 16, Color(1, 1, 1) if count > 0 else Color(0.6, 0.55, 0.5), Ui.sans(), 4)

func _draw_context_button() -> void:
	var ctx: Dictionary = world.near_context()
	if ctx.is_empty():
		return
	var r := _context_rect()
	var pul: float = 0.5 + 0.5 * sin(time * 5.0)
	Ui.panel(self, r, Color(0.12, 0.10, 0.06, 0.94), Color(1.0, 0.84, 0.4, 0.7 + 0.3 * pul), 12, 2, 4)
	Ui.ctext(self, r, str(ctx["text"]), 19, Ui.GOLD, Ui.serif(), 2)

func _modal_press(pos: Vector2) -> void:
	match modal_kind:
		"yeongdan": _yeongdan_press(pos)
		"yd_summary": _yd_summary_press(pos)
		"dungeon": _dungeon_modal_press(pos)
		"offline": _offline_modal_press(pos)
		"arena": _arena_modal_press(pos)
		"worldmap": _worldmap_modal_press(pos)
		"mirror": _mirror_modal_press(pos)
		_: _test_modal_press(pos)

# ---------------- v0.5.0 월드맵(8개 구역 선택 · 1클릭 축지술) 모달 ----------------

func _open_worldmap_modal() -> void:
	modal_open = true
	modal_kind = "worldmap"
	_reset_joy()

func _worldmap_modal_press(pos: Vector2) -> void:
	if wm_close_rect.has_point(pos) or not wm_panel_rect.has_point(pos):
		modal_open = false
		Sfx.play("click", -4.0)
		return
	if wm_mirror_rect.has_point(pos):
		Sfx.play("click", -3.0, 1.1)
		_open_mirror_modal()
		return
	for b in wm_btn_rects:
		if (b["rect"] as Rect2).has_point(pos):
			var zid: String = str(b["id"])
			modal_open = false
			if world.in_dungeon():
				toast("비경에서는 구역 이동을 할 수 없습니다 — [나가기]로 필드 귀환")
				return
			if zid != world.zone_id:
				world.travel_to_zone(zid)
				Sfx.play("portal", -3.0)
			else:
				Sfx.play("click", -4.0)
			return

func _draw_worldmap_modal() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.78))
	var p: Player = world.player
	var w := 1120.0
	var h := 640.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	wm_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.06, 0.055, 0.065, 0.985), Ui.GOLD, 16, 2, 8)
	Ui.ltext(self, Vector2(x + 24, y + 12), "월드맵 — 구역 선택 (축지술)", 28, Ui.GOLD, Ui.serif(), 3)
	Ui.ltext(self, Vector2(x + 24, y + 48), "권장 레벨·전투력을 확인하고 1클릭으로 이동하세요  ·  현재 Lv.%d · 전투력 %s  ·  보물상자 %d/%d" % [p.level, Ui.fmt(int(p.power())), _wm_chest_total(), GameData.ZONE_ORDER.size() * 3], 13, Ui.TEXT_DIM)
	var rec_z: String = GameData.recommended_zone(p.level, p.power())
	var cw := (w - 40.0 - 14.0) * 0.5
	var ch := 92.0
	wm_btn_rects.clear()
	for i in GameData.ZONE_ORDER.size():
		var zid2: String = str(GameData.ZONE_ORDER[i])
		var zd: Dictionary = GameData.ZONES[zid2]
		var col_i: int = i % 2
		var row: int = int(i / 2.0)
		var cr := Rect2(x + 20.0 + col_i * (cw + 14.0), y + 80.0 + row * (ch + 6.0), cw, ch)
		var cur: bool = zid2 == world.zone_id
		var is_rec: bool = zid2 == rec_z
		var safe: bool = bool(zd.get("safe", false))
		var rec: float = float(zd.get("rec_power", 0.0))
		var can_go: bool = safe or (p.level >= int(zd.get("lv_min", 1)) - 2 and p.power() >= rec)
		var acc: Color = zd.get("accent", Ui.GOLD)
		var bg := Color(0.13, 0.11, 0.075, 0.96) if cur else (Color(0.085, 0.105, 0.085, 0.95) if is_rec else Color(0.09, 0.08, 0.075, 0.94))
		var bd: Color = Ui.GOLD if cur else (Color(0.5, 0.95, 0.62) if is_rec else Color(acc.r, acc.g, acc.b, 0.55))
		Ui.panel(self, cr, bg, bd, 12, 3 if cur else 2, 0)
		# 순서 배지
		draw_circle(Vector2(cr.position.x + 30.0, cr.position.y + 30.0), 17.0, Color(acc.r * 0.3, acc.g * 0.3, acc.b * 0.3, 0.95))
		draw_arc(Vector2(cr.position.x + 30.0, cr.position.y + 30.0), 17.0, 0.0, TAU, 24, acc, 2.5, true)
		Ui.ctext(self, Rect2(cr.position.x + 12.0, cr.position.y + 17.0, 36.0, 26.0), str(i + 1), 18, acc.lightened(0.25), Ui.serif(), 0)
		Ui.ltext(self, Vector2(cr.position.x + 56.0, cr.position.y + 4.0), str(zd["name"]), 19, acc.lightened(0.2), Ui.serif(), 2)
		Ui.ltext(self, Vector2(cr.position.x + 56.0, cr.position.y + 29.0), str(zd["sub"]), 11, Ui.TEXT)
		var lv_min: int = int(zd.get("lv_min", 1))
		var lv_max: int = int(zd.get("lv_max", GameData.MAX_LEVEL))
		var lv_txt: String = "Lv.%d~%d" % [lv_min, lv_max] if not safe else "안전지대"
		var power_txt: String = "권장 전투력 %s" % Ui.fmt(int(rec)) if not safe else "NPC 8명 · 상점·대장간·문파"
		var warn_txt: String = ""
		if not safe:
			warn_txt = GameData.reward_pct_text(p.power(), rec)
		Ui.ltext(self, Vector2(cr.position.x + 56.0, cr.position.y + 46.0), "%s  ·  %s %s" % [lv_txt, power_txt, warn_txt], 12, Ui.GOLD if can_go or safe else Color(0.9, 0.6, 0.5), Ui.sans(), 1)
		var opened_n := 0
		for v in world.chests_state.get(zid2, [0, 0, 0]):
			if int(v) == 1:
				opened_n += 1
		var cleared: bool = int(p.zone_clear.get(zid2, 0)) == 1
		Ui.ltext(self, Vector2(cr.position.x + 56.0, cr.position.y + 64.0), "숨은 보물상자 %d/3%s" % [opened_n, "  ·  올클리어 완료" if cleared else ""], 11, Color(0.66, 0.95, 0.72) if cleared else Ui.TEXT_DIM, Ui.sans(), 1)
		# 뱃지
		if is_rec:
			var br := Rect2(cr.end.x - 232.0, cr.position.y + 6.0, 66.0, 20.0)
			Ui.panel(self, br, Color(0.16, 0.4, 0.2, 0.95), Color(0.55, 1.0, 0.65), 7, 2, 0)
			Ui.ctext(self, br, "추천", 12, Color(0.82, 1.0, 0.86), Ui.serif(), 1)
		elif cur:
			var brc := Rect2(cr.end.x - 232.0, cr.position.y + 6.0, 66.0, 20.0)
			Ui.panel(self, brc, Color(0.34, 0.24, 0.08, 0.95), Ui.GOLD, 7, 2, 0)
			Ui.ctext(self, brc, "현재 위치", 11, Ui.GOLD, Ui.sans(), 1)
		# 이동 버튼
		var btn := Rect2(cr.end.x - 120.0, cr.end.y - 38.0, 108.0, 30.0)
		var disabled: bool = world.in_dungeon() or cur
		Ui.button(self, btn, "현재 위치" if cur else "축지술 이동", {"size": 12, "primary": not disabled, "disabled": disabled})
		wm_btn_rects.append({"rect": btn, "id": zid2})
		if cur:
			# 카드 전체 클릭으로 닫기 가능하도록 현재 구역도 버튼화
			wm_btn_rects.append({"rect": cr, "id": zid2})
	wm_close_rect = Rect2(x + w - 150.0, y + h - 52.0, 126.0, 40.0)
	Ui.button(self, wm_close_rect, "닫기", {"size": 16})
	# v0.6.0 — 이면 사냥터(고스펙 무한 도전 1~20단계) 진입 버튼
	wm_mirror_rect = Rect2(x + 24.0, y + h - 52.0, 330.0, 40.0)
	Ui.button(self, wm_mirror_rect, "이면 사냥터 1~20단계 (권장 %d단계) ▶" % GameData.recommended_mirror_stage(p.power()), {"size": 15, "primary": true})

func _wm_chest_total() -> int:
	var n := 0
	for z in GameData.ZONE_ORDER:
		for v in world.chests_state.get(z, [0, 0, 0]):
			if int(v) == 1:
				n += 1
	return n

# ---------------- 비경 선택 모달 ----------------

func _open_dungeon_modal() -> void:
	modal_open = true
	modal_kind = "dungeon"
	_reset_joy()

func _dungeon_modal_press(pos: Vector2) -> void:
	if dm_close_rect.has_point(pos) or not dm_panel_rect.has_point(pos):
		modal_open = false
		Sfx.play("click", -4.0)
		return
	for b in dm_btn_rects:
		if (b["rect"] as Rect2).has_point(pos):
			var did: String = str(b["id"])
			modal_open = false
			if world.enter_dungeon(did):
				Sfx.play("portal", -2.0)
			return

func _draw_dungeon_modal() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.72))
	var w := 900.0
	var h := 600.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	dm_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.07, 0.06, 0.055, 0.985), Ui.GOLD, 16, 2, 8)
	Ui.ltext(self, Vector2(x + 24, y + 12), "비경 — 인스턴스 던전", 28, Ui.GOLD, Ui.serif(), 3)
	Ui.ltext(self, Vector2(x + 24, y + 48), "입장 시 자동사냥으로 진행되며, 상단 [나가기] 또는 쓰러지면 필드로 귀환합니다", 13, Ui.TEXT_DIM)
	dm_btn_rects.clear()
	for i in GameData.DUNGEON_ORDER.size():
		var did: String = str(GameData.DUNGEON_ORDER[i])
		var dd: Dictionary = GameData.DUNGEONS[did]
		var ac: Color = dd["accent"]
		var cr := Rect2(x + 22.0, y + 78.0 + i * 136.0, w - 44.0, 126.0)
		Ui.panel(self, cr, Color(0.10, 0.09, 0.085, 0.96), Color(ac.r, ac.g, ac.b, 0.75), 12, 2, 0)
		var ic: Texture2D = Ui.texture("res://assets/img/" + str(dd["icon"]))
		if ic != null:
			draw_texture_rect(ic, Rect2(cr.position.x + 14.0, cr.position.y + 22.0, 82.0, 82.0), false)
		Ui.ltext(self, Vector2(cr.position.x + 112.0, cr.position.y + 8.0), str(dd["name"]), 24, ac.lightened(0.15), Ui.serif(), 2)
		Ui.ltext(self, Vector2(cr.position.x + 112.0, cr.position.y + 42.0), str(dd["sub"]), 14, Ui.TEXT)
		_clip(Vector2(cr.position.x + 112.0, cr.position.y + 66.0), str(dd["desc"]), cr.size.x - 112.0 - 220.0, 13, Ui.TEXT_DIM)
		var rec: int = world.dungeon_record(did)
		Ui.ltext(self, Vector2(cr.position.x + 112.0, cr.position.y + 90.0), "%s  %d %s" % [str(dd["record_label"]), rec, str(dd["record_unit"])], 14, Ui.GOLD, Ui.sans(), 1)
		var br := Rect2(cr.end.x - 196.0, cr.position.y + 36.0, 178.0, 54.0)
		var can: bool = not world.player.dead and not world.in_dungeon()
		Ui.button(self, br, "입장 ▶", {"size": 22, "primary": can, "disabled": not can})
		dm_btn_rects.append({"rect": br, "id": did})
	if world.dungeon_last_result != "":
		_clip(Vector2(x + 24.0, y + 492.0), "최근 결과: %s" % world.dungeon_last_result, w - 48.0, 13, Ui.TEXT_DIM)
	dm_close_rect = Rect2(x + w - 150.0, y + h - 58.0, 126.0, 44.0)
	Ui.button(self, dm_close_rect, "닫기", {"size": 17})

# ---------------- 문파 전장 선택 모달 (v0.4.0) ----------------

func _open_arena_modal(stage_select: bool = false) -> void:
	modal_open = true
	modal_kind = "arena"
	am_stage_mode = stage_select
	_reset_joy()

func _arena_modal_press(pos: Vector2) -> void:
	if am_stage_mode:
		if am_back_rect.has_point(pos):
			am_stage_mode = false
			Sfx.play("click", -4.0)
			return
		if am_close_rect.has_point(pos) or not am_panel_rect.has_point(pos):
			am_stage_mode = false
			modal_open = false
			Sfx.play("click", -4.0)
			return
		for b in am_btn_rects:
			if (b["rect"] as Rect2).has_point(pos):
				var st_i: int = int(b["stage"])
				am_stage_mode = false
				modal_open = false
				if world.enter_arena("arena_defense", st_i):
					Sfx.play("portal", -2.0)
				return
		return
	if am_close_rect.has_point(pos) or not am_panel_rect.has_point(pos):
		modal_open = false
		Sfx.play("click", -4.0)
		return
	for b in am_btn_rects:
		if (b["rect"] as Rect2).has_point(pos):
			var did: String = str(b["id"])
			if did == "arena_defense":
				am_stage_mode = true
				Sfx.play("click", -3.0, 1.1)
				return
			modal_open = false
			if world.enter_arena(did):
				Sfx.play("portal", -2.0)
			return

func _draw_arena_modal() -> void:
	if am_stage_mode:
		_draw_defense_stage_modal()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.72))
	var w := 900.0
	var h := 640.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	am_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.055, 0.06, 0.07, 0.985), Ui.GOLD, 16, 2, 8)
	Ui.ltext(self, Vector2(x + 24, y + 12), "문파 전장 — 실시간 3종 · 로그라이트 ♣ 미혹의 정원", 27, Ui.GOLD, Ui.serif(), 3)
	Ui.ltext(self, Vector2(x + 24, y + 48), "공헌도 · 금전 · 증표 · 도안 상자 · 곡옥 · 신화 승급석 지급 · 종료 또는 [나가기] 시 필드로 귀환", 13, Ui.TEXT_DIM)
	am_btn_rects.clear()
	for i in GameData.ARENA_ORDER.size():
		var did: String = str(GameData.ARENA_ORDER[i])
		var dd: Dictionary = GameData.DUNGEONS[did]
		var ac: Color = dd["accent"]
		var cr := Rect2(x + 22.0, y + 74.0 + i * 118.0, w - 44.0, 110.0)
		Ui.panel(self, cr, Color(0.10, 0.10, 0.11, 0.96) if did != "arena_garden" else Color(0.10, 0.08, 0.14, 0.96), Color(ac.r, ac.g, ac.b, 0.75), 12, 2, 0)
		var ic: Texture2D = Ui.texture("res://assets/img/" + str(dd["icon"]))
		if ic != null:
			draw_texture_rect(ic, Rect2(cr.position.x + 14.0, cr.position.y + 16.0, 78.0, 78.0), false)
		Ui.ltext(self, Vector2(cr.position.x + 108.0, cr.position.y + 4.0), str(dd["name"]), 22, ac.lightened(0.15), Ui.serif(), 2)
		Ui.ltext(self, Vector2(cr.position.x + 108.0, cr.position.y + 32.0), str(dd["sub"]), 13, Ui.TEXT)
		_clip(Vector2(cr.position.x + 108.0, cr.position.y + 52.0), str(dd["desc"]), cr.size.x - 108.0 - 206.0, 12, Ui.TEXT_DIM)
		Ui.ltext(self, Vector2(cr.position.x + 108.0, cr.position.y + 82.0), "%s  %s  ·  보상: %s" % [str(dd["record_label"]), world.arena_record_text(did), ("곡옥·신화 승급석·공헌도·증표·상급 영단" if did == "arena_garden" else ("공헌도·금전·증표·도안 상자" if did == "arena_trial" else "공헌도·금전·증표"))], 13, Ui.GOLD, Ui.sans(), 1)
		var br := Rect2(cr.end.x - 190.0, cr.position.y + 33.0, 172.0, 46.0)
		var can: bool = not world.player.dead and not world.in_dungeon()
		var btxt: String = "연전 입장 ▶" if did == "arena_garden" else ("1~10단계 선택 ▶" if did == "arena_defense" else "입장 ▶")
		Ui.button(self, br, btxt, {"size": 15 if did == "arena_defense" else 20, "primary": can, "disabled": not can})
		am_btn_rects.append({"rect": br, "id": did})
	am_close_rect = Rect2(x + w - 150.0, y + h - 56.0, 126.0, 40.0)
	Ui.button(self, am_close_rect, "닫기", {"size": 16})

## v0.6.0 — 결계지 수호전 1~10단계 선택 화면
func _draw_defense_stage_modal() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.72))
	var w := 1000.0
	var h := 620.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	am_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.055, 0.06, 0.07, 0.985), Ui.GOLD, 16, 2, 8)
	Ui.ltext(self, Vector2(x + 24, y + 12), "결계지 수호전 — 단계 선택 (1~10단계)", 28, Ui.GOLD, Ui.serif(), 3)
	var p: Player = world.player
	var rec_stage: int = GameData.recommended_defense_stage(p.power())
	Ui.ltext(self, Vector2(x + 24, y + 48), "현재 Lv.%d · 전투력 %s  ·  권장 %d단계  ·  단계가 높을수록 권장 전투력·보상·석등 체력·적 강도가 상승합니다" % [p.level, Ui.fmt(int(p.power())), rec_stage], 13, Ui.TEXT_DIM)
	am_btn_rects.clear()
	var cw := (w - 40.0 - 14.0) * 0.5
	var ch := 80.0
	for i in GameData.ARENA_DEFENSE_STAGES.size():
		var sd: Dictionary = GameData.ARENA_DEFENSE_STAGES[i]
		var st_i: int = int(sd["stage"])
		var col_i: int = i % 2
		var row: int = int(i / 2.0)
		var cr := Rect2(x + 20.0 + col_i * (cw + 14.0), y + 78.0 + row * (ch + 8.0), cw, ch)
		var is_rec: bool = st_i == rec_stage
		var can_go: bool = p.power() >= float(sd["rec_power"]) * 0.9
		var col: Color = Color(0.55, 0.85, 1.0) if is_rec else Color(0.5, 0.62, 0.78)
		Ui.panel(self, cr, Color(0.10, 0.105, 0.12, 0.96) if not is_rec else Color(0.09, 0.14, 0.13, 0.96), Color(0.5, 0.95, 0.62) if is_rec else Color(col.r, col.g, col.b, 0.55), 10, 2 if is_rec else 1, 0)
		Ui.ltext(self, Vector2(cr.position.x + 14.0, cr.position.y + 6.0), str(sd["name"]), 18, col.lightened(0.2), Ui.serif(), 2)
		Ui.ltext(self, Vector2(cr.position.x + 14.0, cr.position.y + 32.0), "권장 전투력 %s  ·  석등 %s  ·  적 강도 ×%.2f" % [Ui.fmt(int(sd["rec_power"])), Ui.fmt(int(sd["lantern"])), float(sd["enemy"])], 12, Ui.GOLD if can_go else Color(0.95, 0.68, 0.5), Ui.sans(), 1)
		Ui.ltext(self, Vector2(cr.position.x + 14.0, cr.position.y + 52.0), "보상: 공헌 %d · 금전 %d · 증표 %d · 강화석 %d · EXP %d" % [int(sd["contrib"]), int(sd["coin"]), int(sd["token"]), int(sd["stones"]), int(sd["exp"])], 11, Ui.TEXT_DIM, Ui.sans(), 1)
		var br := Rect2(cr.end.x - 118.0, cr.position.y + 34.0, 104.0, 34.0)
		var can: bool = not world.player.dead and not world.in_dungeon()
		Ui.button(self, br, "입장 ▶", {"size": 14, "primary": can, "disabled": not can})
		am_btn_rects.append({"rect": br, "stage": st_i})
		if is_rec:
			var br0 := Rect2(cr.end.x - 118.0, cr.position.y + 8.0, 104.0, 22.0)
			Ui.panel(self, br0, Color(0.16, 0.4, 0.2, 0.95), Color(0.55, 1.0, 0.65), 6, 2, 0)
			Ui.ctext(self, br0, "추천 · 권장", 11, Color(0.82, 1.0, 0.86), Ui.serif(), 1)
	am_back_rect = Rect2(x + 24.0, y + h - 56.0, 130.0, 42.0)
	Ui.button(self, am_back_rect, "◀ 돌아가기", {"size": 15})
	am_close_rect = Rect2(x + w - 150.0, y + h - 56.0, 126.0, 42.0)
	Ui.button(self, am_close_rect, "닫기", {"size": 15})

# ---------------- v0.6.0 이면 사냥터(1~20단계) 모달 ----------------

func _open_mirror_modal() -> void:
	modal_open = true
	modal_kind = "mirror"
	_reset_joy()

func _mirror_modal_press(pos: Vector2) -> void:
	if mirror_close_rect.has_point(pos) or not mirror_panel_rect.has_point(pos):
		modal_open = false
		Sfx.play("click", -4.0)
		return
	for b in mirror_btn_rects:
		if (b["rect"] as Rect2).has_point(pos):
			var st_i: int = int(b["stage"])
			modal_open = false
			if world.enter_mirror(st_i):
				Sfx.play("portal", -2.0)
			return

func _draw_mirror_modal() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.78))
	var p: Player = world.player
	var w := 1120.0
	var h := 640.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	mirror_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.06, 0.05, 0.085, 0.985), Color(0.78, 0.6, 1.0), 16, 2, 8)
	Ui.ltext(self, Vector2(x + 24, y + 12), "이면 사냥터 — 고스펙 무한 도전 (1~20단계)", 28, Color(0.85, 0.72, 1.0), Ui.serif(), 3)
	var rec_stage: int = GameData.recommended_mirror_stage(p.power())
	Ui.ltext(self, Vector2(x + 24, y + 48), "현재 Lv.%d · 전투력 %s · 권장 %d단계  ·  전투력 상한 없음 · 고배율 엽전 · 기운석 · 곡옥 수급 (보유 곡옥 %d, 최고 도달 %d단계)" % [p.level, Ui.fmt(int(p.power())), rec_stage, p.gokok, p.mirror_best], 13, Ui.TEXT_DIM)
	mirror_btn_rects.clear()
	var cols := 4
	var cw := (w - 40.0 - 12.0 * 3.0) / 4.0
	var ch := 88.0
	for i in GameData.MIRROR_MAX_STAGE:
		var st_i: int = i + 1
		var col_i: int = i % cols
		var row: int = int(i / 4.0)
		var cr := Rect2(x + 20.0 + col_i * (cw + 12.0), y + 80.0 + row * (ch + 8.0), cw, ch)
		var rec: float = GameData.mirror_rec_power(st_i)
		var is_rec: bool = st_i == rec_stage
		var warn: String = GameData.reward_pct_text(p.power(), rec)
		var is_high: bool = GameData.reward_state(p.power(), rec) == "high_risk"
		var bd: Color = Color(0.5, 0.95, 0.62) if is_rec else (Color(1.0, 0.45, 0.38) if is_high else Color(0.62, 0.5, 0.8, 0.55))
		Ui.panel(self, cr, Color(0.085, 0.08, 0.115, 0.96) if not is_rec else Color(0.09, 0.14, 0.12, 0.96), bd, 10, 2 if is_rec else 1, 0)
		Ui.ltext(self, Vector2(cr.position.x + 10.0, cr.position.y + 5.0), "이면 %d단계" % st_i, 17, Color(0.82, 1.0, 0.86) if is_rec else Color(0.86, 0.78, 1.0), Ui.serif(), 2)
		Ui.ltext(self, Vector2(cr.position.x + 10.0, cr.position.y + 27.0), "권장 전투력 %s" % Ui.fmt(int(rec)), 12, Ui.GOLD if not is_high else Color(1.0, 0.6, 0.5), Ui.sans(), 1)
		Ui.ltext(self, Vector2(cr.position.x + 10.0, cr.position.y + 44.0), "엽전 ×%.2f · 기운석 · 곡옥" % GameData.mirror_gold_mult(st_i), 10, Ui.TEXT_DIM, Ui.sans(), 1)
		var br := Rect2(cr.end.x - 74.0, cr.end.y - 34.0, 66.0, 28.0)
		var can: bool = not world.in_dungeon() and not p.dead
		Ui.button(self, br, "입장", {"size": 12, "primary": can, "disabled": not can})
		mirror_btn_rects.append({"rect": br, "stage": st_i})
		if is_rec:
			var br0 := Rect2(cr.position.x + 10.0, cr.end.y - 28.0, 52.0, 20.0)
			Ui.panel(self, br0, Color(0.16, 0.4, 0.2, 0.95), Color(0.55, 1.0, 0.65), 6, 2, 0)
			Ui.ctext(self, br0, "추천", 10, Color(0.82, 1.0, 0.86), Ui.serif(), 1)
		elif warn != "":
			_clip(Vector2(cr.position.x + 10.0, cr.end.y - 25.0), warn, cr.size.x - 90.0, 10, Color(1.0, 0.55, 0.45) if is_high else Color(1.0, 0.8, 0.4))
	mirror_close_rect = Rect2(x + w - 150.0, y + h - 52.0, 126.0, 40.0)
	Ui.button(self, mirror_close_rect, "닫기", {"size": 16})

# ---------------- 오프라인 자동사냥 정산 모달 ----------------

func open_offline_modal(rw: Dictionary) -> void:
	offline_reward = rw
	modal_open = true
	modal_kind = "offline"
	_reset_joy()

func _offline_modal_press(pos: Vector2) -> void:
	if offline_btn_rect.has_point(pos) or not offline_panel_rect.has_point(pos):
		if not world.pending_offline.is_empty():
			world.claim_offline_reward()
		offline_reward = {}
		modal_open = false
		Sfx.play("click", -4.0)

func _draw_offline_modal() -> void:
	var rw: Dictionary = offline_reward
	if rw.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.72))
	var w := 620.0
	var h := 480.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	offline_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.07, 0.06, 0.05, 0.985), Ui.GOLD, 16, 2, 8)
	Ui.ctext(self, Rect2(x, y + 14.0, w, 40.0), "오프라인 자동사냥 정산", 28, Ui.GOLD, Ui.serif(), 3)
	var sec: float = float(rw.get("seconds", 0.0))
	var hh: int = int(sec / 3600.0)
	var mm: int = int((sec - float(hh) * 3600.0) / 60.0)
	var zone_name: String = str(GameData.ZONES.get(str(rw.get("zone", "village")), GameData.ZONES["village"])["name"])
	Ui.ctext(self, Rect2(x, y + 56.0, w, 24.0), "자리를 비운 동안 분신이 ◆ %s ◆에서 사냥을 이어갔습니다" % zone_name, 15, Ui.TEXT)
	var time_txt: String = "%d시간 %d분" % [hh, mm] if hh > 0 else "%d분" % maxi(1, mm)
	Ui.ctext(self, Rect2(x, y + 82.0, w, 22.0), "경과 시간 %s  (최대 8시간 · 오프라인 정산 효율 60%%)" % time_txt, 13, Ui.TEXT_DIM)
	var yd_rw: Dictionary = rw.get("yeongdan", {})
	var items: Array = [
		["처치 수", "%s 마리" % Ui.fmt(int(rw.get("kills", 0))), Color(1, 0.9, 0.7)],
		["분당 처치 (오프라인)", "%.1f 마리/분" % float(rw.get("kills_pm", 0.0)), Color(0.9, 0.85, 0.75)],
		["경험치", "+%s" % Ui.fmt(int(rw.get("exp", 0))), Color(0.62, 0.86, 1.0)],
		["엽전", "+%s" % Ui.fmt(int(rw.get("gold", 0))), Ui.GOLD],
		["영단", "하급 %d · 중급 %d" % [int(yd_rw.get("low", 0)), int(yd_rw.get("mid", 0))], Color(0.78, 0.62, 1.0)],
		["강화석", "+%d" % int(rw.get("stones", 0)), Color(1.0, 0.82, 0.45)],
	]
	for i in items.size():
		var col: int = i % 2
		var row: int = int(i / 2.0)
		var cr := Rect2(x + 30.0 + col * ((w - 60.0) * 0.5 + 4.0), y + 122.0 + row * 78.0, (w - 60.0) * 0.5 - 8.0, 68.0)
		Ui.panel(self, cr, Color(0.11, 0.095, 0.08, 0.95), Color(0.5, 0.4, 0.24), 10, 1, 0)
		Ui.ltext(self, Vector2(cr.position.x + 14.0, cr.position.y + 8.0), str(items[i][0]), 14, Ui.TEXT_DIM)
		Ui.ltext(self, Vector2(cr.position.x + 14.0, cr.position.y + 30.0), str(items[i][1]), 23, items[i][2], Ui.serif(), 2)
	Ui.ctext(self, Rect2(x, y + h - 106.0, w, 20.0), "보상은 받기 버튼을 누르면 즉시 지급됩니다", 12, Ui.TEXT_DIM)
	offline_btn_rect = Rect2(x + w * 0.5 - 150.0, y + h - 74.0, 300.0, 54.0)
	Ui.button(self, offline_btn_rect, "보상 받기 ▶", {"size": 22, "primary": true})

func _test_modal_press(pos: Vector2) -> void:
	if test_close_rect.has_point(pos) or not test_panel_rect.has_point(pos):
		modal_open = false
		Sfx.play("click", -4.0)
		return
	for b in test_btn_rects:
		if (b["rect"] as Rect2).has_point(pos):
			world.run_test_action(str(b["action"]))
			return

# ---------------- 영단(요괴 구슬) 개봉 모달 ----------------

func _open_yeongdan_modal() -> void:
	modal_open = true
	modal_kind = "yeongdan"
	yd_results.clear()
	yd_reveal_n = 0
	yd_anim_t = 0.0
	_reset_joy()

func _yeongdan_press(pos: Vector2) -> void:
	if yd_close_rect.has_point(pos) or not yd_panel_rect.has_point(pos):
		modal_open = false
		Sfx.play("click", -4.0)
		return
	if yd_exchange_rect.has_point(pos):
		var ex: Dictionary = world.exchange_skill_shards()
		if not ex.is_empty():
			yd_results = [{"text": str(ex.get("text", "")), "color": ex.get("color", Ui.GOLD), "kind": "gold"}]
			yd_reveal_n = 1
			Sfx.play("levelup", -3.0, 1.25)
		return
	for b in yd_all_rects:
		if (b["rect"] as Rect2).has_point(pos):
			var tier_a: String = str(b["tier"])
			var have_a: int = int(world.player.yeongdan.get(tier_a, 0))
			var lines_a: Array = world.open_yeongdan_all(tier_a)
			if not lines_a.is_empty():
				yd_results = lines_a
				yd_reveal_n = lines_a.size()
				yd_anim_t = 0.0
				yd_last_tier = tier_a
				yd_last_count = have_a
				yd_open_flash = 0.35
				modal_kind = "yd_summary"
				Sfx.play("chest", -2.0, 1.0 + 0.1 * float(GameData.YEONGDAN_ORDER.find(tier_a)))
				Sfx.play("levelup", -5.0, 1.25 + 0.08 * float(GameData.YEONGDAN_ORDER.find(tier_a)))
			return
	for b in yd_btn_rects:
		if (b["rect"] as Rect2).has_point(pos):
			var tier: String = str(b["tier"])
			var cnt: int = int(b["count"])
			var have_before: int = int(world.player.yeongdan.get(tier, 0))
			var lines: Array = world.open_yeongdan_tier(tier, cnt)
			if not lines.is_empty():
				yd_results = lines
				yd_reveal_n = 0
				yd_anim_t = 0.0
				yd_last_tier = tier
				yd_last_count = mini(cnt, have_before)
				yd_open_flash = 0.35
				if cnt >= 10:
					# v0.9.0 — 10개 일괄 개봉은 한 번에 획득 결과 요약 팝업으로
					yd_reveal_n = lines.size()
					modal_kind = "yd_summary"
					Sfx.play("chest", -2.0, 1.1 + 0.1 * float(GameData.YEONGDAN_ORDER.find(tier)))
					Sfx.play("levelup", -6.0, 1.2)
				else:
					Sfx.play("chest", -2.0, 1.05 + 0.1 * float(GameData.YEONGDAN_ORDER.find(tier)))
			return

func _yd_summary_press(pos: Vector2) -> void:
	if yd_sum_confirm_rect.has_point(pos) or not yd_sum_panel_rect.has_point(pos):
		modal_open = false
		modal_kind = "test"
		Sfx.play("click", -4.0)

func _draw_yd_summary_modal() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.03, 0.78))
	var w := 820.0
	var h := 580.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	yd_sum_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	var tier_c: Color = GameData.YEONGDAN_COLORS.get(yd_last_tier, Color(0.78, 0.52, 1.0))
	var pulse: float = 0.5 + 0.5 * sin(time * 4.0)
	var border: Color = tier_c.lerp(Color(1.0, 0.92, 0.66), 0.35 + 0.25 * pulse)
	Ui.panel(self, r, Color(0.07, 0.06, 0.085, 0.985), border, 16, 3, 10)
	Ui.ltext(self, Vector2(x + 28.0, y + 14.0), "영단 일괄 개봉 결과!", 30, Color(1.0, 0.9, 0.62), Ui.serif(), 3)
	Ui.ltext(self, Vector2(x + 28.0, y + 54.0), "%s × %d  —  한 번에 쏟아진 전리품!" % [GameData.YEONGDAN_NAMES.get(yd_last_tier, ""), yd_last_count], 15, tier_c.lightened(0.25), Ui.sans(), 2)
	draw_line(Vector2(x + 24.0, y + 82.0), Vector2(x + w - 24.0, y + 82.0), Color(0.75, 0.6, 0.32, 0.45), 1.5)
	# 결과 카드 (2열)
	var res_r := Rect2(x + 24.0, y + 94.0, w - 48.0, 372.0)
	Ui.panel(self, res_r, Color(0.045, 0.04, 0.055, 0.92), Color(0.45, 0.38, 0.55), 12, 1, 0)
	var shown: int = mini(yd_results.size(), 14)
	var cw := (res_r.size.x - 30.0) * 0.5
	for i in shown:
		var res: Dictionary = yd_results[i]
		var col: int = i % 2
		var row: int = int(i / 2.0)
		var cr := Rect2(res_r.position.x + 12.0 + col * (cw + 8.0), res_r.position.y + 12.0 + row * 50.0, cw - 4.0, 44.0)
		var cc: Color = res.get("color", Ui.TEXT)
		Ui.panel(self, cr, Color(cc.r * 0.2, cc.g * 0.2, cc.b * 0.2, 0.92), Color(cc.r, cc.g, cc.b, 0.6), 8, 1, 0)
		_clip(Vector2(cr.position.x + 12.0, cr.position.y + 9.0), str(res.get("text", "")), cr.size.x - 24.0, 16, cc.lightened(0.22))
	if yd_results.size() > 14:
		Ui.ctext(self, Rect2(res_r.position.x, res_r.end.y - 26.0, res_r.size.x, 22.0), "…외 %d종 획득 (모두 가방·재화에 반영됨)" % (yd_results.size() - 14), 13, Ui.TEXT_DIM)
	Ui.ctext(self, Rect2(x, y + h - 96.0, w, 24.0), "획득 재화·장비는 즉시 반영 · 새 장비는 메뉴 [장비·부적]에서 확인하세요", 13, Ui.TEXT_DIM)
	yd_sum_confirm_rect = Rect2(x + w * 0.5 - 130.0, y + h - 64.0, 260.0, 48.0)
	Ui.button(self, yd_sum_confirm_rect, "확인", {"size": 22, "primary": true})

func _draw_yeongdan_modal() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.03, 0.72))
	var w := 760.0
	var h := 600.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	yd_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	var glow: float = clampf(yd_open_flash / 0.35, 0.0, 1.0)
	var border: Color = Color(0.72, 0.55, 1.0).lerp(Color(1, 0.9, 0.65), glow)
	Ui.panel(self, r, Color(0.07, 0.06, 0.085, 0.985), border, 16, 2 + int(glow * 2.0), 8)
	Ui.ltext(self, Vector2(x + 24, y + 12), "영단(요괴 구슬) 개봉", 28, Color(0.9, 0.82, 1.0), Ui.serif(), 3)
	Ui.ltext(self, Vector2(x + 24, y + 48), "사냥·상자·퀘스트·분신 토벌령으로 얻은 영단을 쪼개 재화 · 도술 조각 · 장비를 얻습니다", 13, Ui.TEXT_DIM)
	# 도술 조각 잔여
	Ui.rtext(self, Vector2(x + w - 24, y + 18), "도술 조각  %d  (3개 → 미보유 도술 1종 / 400 엽전)" % world.player.skill_shards, 13, Color(0.86, 0.78, 1.0), Ui.sans(), 2)
	# 상단 구분선
	draw_line(Vector2(x + 20, y + 70), Vector2(x + w - 20, y + 70), Color(0.7, 0.58, 0.36, 0.4), 1.5)
	yd_btn_rects.clear()
	yd_all_rects.clear()
	for i in GameData.YEONGDAN_ORDER.size():
		var tier: String = str(GameData.YEONGDAN_ORDER[i])
		var have: int = int(world.player.yeongdan.get(tier, 0))
		var tc: Color = GameData.YEONGDAN_COLORS[tier]
		var yy := y + 80.0 + i * 94.0
		var rr := Rect2(x + 22.0, yy, w - 44.0, 86.0)
		Ui.panel(self, rr, Color(0.11, 0.095, 0.12, 0.95), tc.darkened(0.35), 12, 2, 0)
		var ic: Texture2D = Ui.texture("res://assets/img/" + str(GameData.YEONGDAN_ICONS[tier]))
		if ic != null:
			draw_texture_rect(ic, Rect2(rr.position.x + 12.0, rr.position.y + 12.0, 62.0, 62.0), false)
		Ui.ltext(self, Vector2(rr.position.x + 86.0, rr.position.y + 8.0), str(GameData.YEONGDAN_NAMES[tier]), 22, tc.lightened(0.25), Ui.serif(), 2)
		Ui.ltext(self, Vector2(rr.position.x + 86.0, rr.position.y + 38.0), "보유 %d개" % have, 16, Ui.GOLD if have > 0 else Ui.TEXT_DIM, Ui.sans(), 2)
		var sub_desc: Array = ["엽전 35~80 · 강화석 · 가끔 도술 조각 / 일반 장비", "엽전 140~280 · 강화석 2~4 · 돌파석 확률 · 고급 장비", "엽전 400~750 · 강화석 5~9 · 돌파석 · 희귀~영웅 장비 · 부적"]
		_clip(Vector2(rr.position.x + 86.0, rr.position.y + 60.0), sub_desc[i], rr.size.x - 86.0 - 292.0, 12, Ui.TEXT_DIM)
		var b1 := Rect2(rr.end.x - 282.0, rr.position.y + 22.0, 72.0, 42.0)
		var b10 := Rect2(rr.end.x - 204.0, rr.position.y + 22.0, 84.0, 42.0)
		var ball := Rect2(rr.end.x - 114.0, rr.position.y + 22.0, 102.0, 42.0)
		Ui.button(self, b1, "1개 개봉", {"size": 12, "primary": have >= 1, "disabled": have < 1})
		Ui.button(self, b10, "10개 개봉", {"size": 12, "primary": have >= 10, "disabled": have < 10})
		Ui.button(self, ball, "전체 개봉", {"size": 13, "primary": have >= 1, "disabled": have < 1})
		yd_btn_rects.append({"rect": b1, "tier": tier, "count": 1})
		yd_btn_rects.append({"rect": b10, "tier": tier, "count": 10})
		yd_all_rects.append({"rect": ball, "tier": tier})
	# 결과 영역
	var res_r := Rect2(x + 22.0, y + 366.0, w - 44.0, 148.0)
	Ui.panel(self, res_r, Color(0.05, 0.042, 0.06, 0.9), Color(0.45, 0.38, 0.55), 12, 1, 0)
	if yd_results.is_empty():
		Ui.ctext(self, res_r, "버튼을 눌러 영단을 개봉하세요 — 반짝이며 재화·도술 조각·장비가 쏟아집니다!", 15, Ui.TEXT_DIM)
	else:
		var shown: int = mini(yd_reveal_n, yd_results.size())
		Ui.ltext(self, Vector2(res_r.position.x + 12.0, res_r.position.y + 4.0), "개봉 결과  %s × %d  (%d / %d)" % [GameData.YEONGDAN_NAMES.get(yd_last_tier, ""), yd_last_count, shown, yd_results.size()], 12, Color(0.85, 0.78, 0.95), Ui.sans(), 1)
		var cols := 2
		var cw := (res_r.size.x - 24.0) * 0.5
		for i in shown:
			var res: Dictionary = yd_results[i]
			var col: int = i % cols
			var row: int = int(i / 2.0)
			if row >= 5:
				continue
			var pulse: float = 1.0
			if i == shown - 1 and yd_open_flash > 0.0:
				pulse = 1.0 + yd_open_flash * 0.9
			var cr := Rect2(res_r.position.x + 12.0 + col * cw, res_r.position.y + 24.0 + row * 24.0, cw - 8.0, 21.0)
			var cc: Color = res.get("color", Ui.TEXT)
			Ui.panel(self, cr, Color(cc.r * 0.22, cc.g * 0.22, cc.b * 0.22, 0.9), Color(cc.r, cc.g, cc.b, 0.55), 6, 1, 0)
			_clip(Vector2(cr.position.x + 8.0, cr.position.y + 2.0), str(res.get("text", "")), cr.size.x - 16.0, 13 + int(pulse * 1.0) - 1, cc.lightened(0.2))
			if i == shown - 1 and yd_open_flash > 0.0:
				draw_arc(Vector2(cr.position.x + 12.0, cr.position.y + 10.0), 6.0 + 14.0 * (1.0 - clampf(yd_open_flash / 0.22, 0.0, 1.0)), 0.0, TAU, 16, Color(cc.r, cc.g, cc.b, yd_open_flash * 2.0), 2.0, true)
			if row == 4 and shown > 10:
				break
	# 하단 버튼
	yd_exchange_rect = Rect2(x + 22.0, y + h - 66.0, 270.0, 44.0)
	var can_ex: bool = world.player.skill_shards >= GameData.SHARD_EXCHANGE_COST
	Ui.button(self, yd_exchange_rect, "도술 조각 3개 교환", {"size": 16, "primary": can_ex, "disabled": not can_ex})
	Ui.ltext(self, Vector2(x + 304.0, y + h - 56.0), "사냥 중 획득한 영단은 [영단] 버튼에서 언제든 개봉", 12, Ui.TEXT_DIM)
	yd_close_rect = Rect2(x + w - 144.0, y + h - 66.0, 122.0, 44.0)
	Ui.button(self, yd_close_rect, "닫기", {"size": 17})

func _draw_test_modal() -> void:
	if not modal_open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.012, 0.66))
	var w := 720.0
	var h := 612.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	test_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.075, 0.06, 0.05, 0.985), Ui.GOLD, 16, 2, 8)
	Ui.ltext(self, Vector2(x + 26, y + 14), "개발자 테스트 패널", 28, Ui.GOLD, Ui.serif(), 3)
	Ui.rtext(self, Vector2(x + w - 26, y + 22), "TEST", 18, Ui.TEXT_DIM, Ui.sans(), 2)
	Ui.ltext(self, Vector2(x + 26, y + 50), "도술·외형·보스·금전·도안·오프라인·비경·전장·신화·정예·도술 돌파·기운 도구를 즉시 테스트할 수 있습니다", 13, Ui.TEXT_DIM)
	draw_line(Vector2(x + 20, y + 74), Vector2(x + w - 20, y + 74), Color(0.75, 0.6, 0.3, 0.35), 1.5)
	test_btn_rects.clear()
	var defs: Array = [
		["gold", "엽전 +10,000 지급"],
		["coin", "금전 +100 지급"],
		["level", "즉시 레벨업 (+5 Lv)"],
		["levelmax", "Lv.150 즉시 달성"],
		["skills", "전체 도술 20종 해금"],
		["cosmetics", "전체 외형·탈것 해금"],
		["talismans", "고등급 부적 5장 지급"],
		["gear", "영웅 장비 6부위 지급"],
		["blueprint", "제작 도안 4장 지급"],
		["stones", "강화석 +30 지급"],
		["breakstones", "돌파석 +10 지급"],
		["yeongdan", "영단 하/중/상급 지급"],
		["contrib", "문파 공헌도 +100 지급"],
		["boss", "적혈 도깨비왕 즉시 소환"],
		["offline", "오프라인 2시간 시뮬"],
		["chests", "모든 보물상자 초기화"],
		["codex", "도감(화첩) 전체 완성"],
		["heal", "HP/MP 완전 회복"],
		["quest_skip", "현재 퀘스트 목표 달성"],
		["market", "거래소 매물 새로고침"],
		["shards", "도술 조각 +30 지급"],
		["gistones", "기운석 +20 지급"],
		["tokens", "무용의 증표 +10 지급"],
		["skillmax", "전체 도술 6돌파 완성"],
		["guardians", "가호 5종 전체 수집"],
		["gokok", "곡옥 +5 지급"],
		["worldboss", "월드 보스 즉시 소환"],
		["combo", "연계 콤보 시연 (표식+화상)"],
		["mythgear", "신화 장비 6부위 지급"],
		["mythstone", "신화 승급석 +10 지급"],
		["elite", "필드 정예 요괴 소환"],
		["relicshards", "신기 조각 +30 지급"],
		["relicmax", "신기 6종 전체 ★5"],
		["", "닫기"],
	]
	var cols := 4
	var bw: float = (w - 26.0 * 2.0 - 12.0 * float(cols - 1)) / float(cols)
	var bh := 46.0
	var gap_y := 7.0
	var by := y + 84.0
	for i in defs.size():
		var col: int = i % cols
		var row: int = int(i / float(cols))
		var br := Rect2(x + 26.0 + col * (bw + 12.0), by + row * (bh + gap_y), bw, bh)
		var action: String = str(defs[i][0])
		if action == "":
			test_close_rect = br
		var tlen: int = str(defs[i][1]).length()
		Ui.button(self, br, str(defs[i][1]), {"size": 15 if tlen <= 7 else (14 if tlen <= 9 else 13), "primary": action == "boss"})
		test_btn_rects.append({"rect": br, "action": action})
	var rows_n: int = int(ceil(float(defs.size()) / float(cols)))
	Ui.ltext(self, Vector2(x + 28.0, by + float(rows_n) * (bh + gap_y) + 2.0), "비경 입장은 HUD [비경] · 문파 전장은 HUD [전장] · 절전은 HUD [절전] · 구역 이동은 HUD [월드맵]", 12, Ui.TEXT_DIM)

func _draw_toasts() -> void:
	# v0.5.0 — 드랍/알림 토스트는 퀘스트 패널 아래 좌측 컴팩트 미니 로그(최대 4줄·반투명·13px)로 이동.
	# 화면 중앙(캐릭터·전투) 반경 350px 안을 절대 가리지 않는다.
	toast_draw_rects.clear()
	if toasts.is_empty():
		return
	var base := _toast_log_rect()
	var shown: int = mini(toasts.size(), 4)
	var line_h := 22.0
	var box_h: float = float(shown) * line_h + 8.0
	var box := Rect2(base.position.x, base.position.y, base.size.x, box_h)
	draw_style_box(Ui.sb(Color(0.04, 0.03, 0.025, 0.56), Color(0.9, 0.75, 0.4, 0.28), 10, 1), box)
	draw_circle(Vector2(box.position.x + 10.0, box.position.y + 11.0), 3.5, Color(0.95, 0.78, 0.4, 0.8))
	var f: Font = Ui.sans()
	for i in shown:
		var t: Dictionary = toasts[toasts.size() - shown + i]
		var life: float = float(t["t"])
		var max_t: float = float(t["max"])
		var a: float = clampf(life / 0.5, 0.0, 1.0) * clampf((max_t - life) / 0.15, 0.0, 1.0)
		var col: Color = t["color"]
		var lr := Rect2(box.position.x + 18.0, box.position.y + 4.0 + i * line_h, box.size.x - 26.0, line_h - 2.0)
		toast_draw_rects.append(lr)
		_clip(Vector2(lr.position.x, lr.position.y + 2.0), str(t["text"]), lr.size.x, 13, Color(col.r, col.g, col.b, a))

func _draw_hints(p: Player) -> void:
	if world.auto_hunt and not p.dead:
		var text := "자동사냥 중 · 조이스틱을 움직이면 해제 · 보스 장판은 자동 회피"
		var w := 440.0
		var rect := Rect2(size.x * 0.5 - w * 0.5, size.y - 38.0, w, 30)
		var blink: float = 0.72 + 0.28 * absf(sin(time * 4.0))
		draw_style_box(Ui.sb(Color(0.08, 0.3, 0.16, 0.85), Color(0.45, 0.95, 0.55, blink), 16, 2), rect)
		Ui.ctext(self, rect, text, 15, Color(0.88, 1.0, 0.9), Ui.sans(), 2)
	elif hint_t > 0.0 and not p.dead:
		var a: float = clampf(hint_t / 1.5, 0.0, 1.0) * 0.95
		var hint := "조이스틱 이동 · 같은 계열 3개 = 각성비기 · [비경] 도전 · [절전] 자동사냥 · 메뉴"
		var w2 := 560.0
		var rect2 := Rect2(size.x * 0.5 - w2 * 0.5, size.y - 38.0, w2, 28)
		draw_style_box(Ui.sb(Color(0.04, 0.03, 0.025, 0.72 * a), Color(0.9, 0.75, 0.4, 0.4 * a), 16, 1), rect2)
		_clip(Vector2(rect2.position.x + 16.0, rect2.position.y + 4.0), hint, w2 - 32.0, 13, Color(0.95, 0.9, 0.8, a), true)

## v1.0.0 — 주요 보스 등장 대사 배너 (보스 체력바 아래 · 상단 중앙)
func _draw_boss_dialogue() -> void:
	if boss_line_t <= 0.0 or boss_line_text == "":
		return
	var col: Color = boss_line_col
	var a: float = clampf(boss_line_t / 0.45, 0.0, 1.0) * clampf((boss_line_max - boss_line_t) / 0.22, 0.0, 1.0)
	var w := 532.0
	var h := 54.0
	var in_t: float = clampf((boss_line_max - boss_line_t) / 0.26, 0.0, 1.0)
	var x: float = clampf(size.x * 0.5 - w * 0.5, 360.0, maxf(360.0, size.x - 388.0 - w)) - (1.0 - in_t) * 22.0
	var r := Rect2(x, 176.0, w, h)
	boss_line_rect = r
	draw_style_box(Ui.sb(Color(0.045, 0.03, 0.03, 0.9 * a), Color(col.r, col.g, col.b, 0.85 * a), 12, 2, 4), r)
	draw_rect(Rect2(r.position.x + 5.0, r.position.y + 7.0, 6.0, h - 14.0), Color(col.r, col.g, col.b, a))
	Ui.ltext(self, Vector2(r.position.x + 20.0, r.position.y + 2.0), "◆ %s" % boss_line_name, 16, Color(col.r, col.g, col.b, a), Ui.serif(), 3)
	_clip(Vector2(r.position.x + 20.0, r.position.y + 24.0), "\"%s\"" % boss_line_text, w - 36.0, 13, Color(0.98, 0.94, 0.86, a))

func _draw_banner() -> void:
	if banner_t <= 0.0 or banner_title == "":
		return
	var a: float = clampf(banner_t / 0.6, 0.0, 1.0) * clampf((2.6 - banner_t) / 0.25, 0.0, 1.0)
	var cy := size.y * 0.34
	draw_rect(Rect2(380, cy - 10.0, size.x - 400, 94.0), Color(0.02, 0.015, 0.01, 0.5 * a))
	Ui.ctext(self, Rect2(380, cy - 4.0, size.x - 400, 54.0), banner_title, 46, Color(banner_col.r, banner_col.g, banner_col.b, a), Ui.serif(), 8)
	if banner_sub != "":
		Ui.ctext(self, Rect2(380, cy + 50.0, size.x - 400, 26.0), banner_sub, 20, Color(0.95, 0.9, 0.8, a), Ui.sans(), 4)

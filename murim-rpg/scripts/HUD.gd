class_name HUD
extends Control
## 인게임 HUD — 상태바 / 조이스틱 / 공격·스킬 버튼 / AUTO / 가방 / 토스트

var world: World
var game = null

var tex_attack: Texture2D
var tex_icons: Array = []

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
var press_fx := {}
var time := 0.0
var quest_done_pulse := 0.0
## 개발자 테스트 모달 상태 / 생성된 버튼 영역
var test_modal_open := false
var test_btn_rects: Array = []
var test_close_rect := Rect2()
var test_panel_rect := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex_attack = Ui.texture("res://assets/img/icon_attack.png")
	if world != null and world.player != null:
		for s in world.player.cdef["skills"]:
			tex_icons.append(Ui.texture(s["icon"]))
	set_process(true)

func _process(delta: float) -> void:
	time += delta
	if world == null:
		return
	bag_pulse = maxf(0.0, bag_pulse - delta)
	flash_a = maxf(0.0, flash_a - delta)
	vignette = maxf(0.0, vignette - delta)
	hint_t = maxf(0.0, hint_t - delta)
	auto_pulse = maxf(0.0, auto_pulse - delta)
	quest_done_pulse = maxf(0.0, quest_done_pulse - delta)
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

	# 키보드 이동 (데스크톱 테스트용) — 모달/가방 열림 중에는 무시
	if test_modal_open or (game != null and game.is_paused_by_ui()):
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
		world.player.move_input = k.normalized()
	elif not joy_active:
		world.player.move_input = Vector2.ZERO
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if world == null or game == null:
		return
	if game.is_paused_by_ui() or not game.in_game():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				world.do_basic_attack(_aim_dir())
			KEY_1:
				world.cast_skill(0, _aim_dir())
			KEY_2:
				world.cast_skill(1, _aim_dir())
			KEY_3:
				world.cast_skill(2, _aim_dir())
			KEY_Q:
				world.player.use_hp_potion()
			KEY_E:
				world.player.use_mp_potion()
			KEY_T:
				_set_auto(not world.auto_hunt)
			KEY_B:
				game.open_inventory()
			KEY_ESCAPE:
				game.return_to_title()
			_:
				pass

func _set_auto(on: bool, silent: bool = false) -> void:
	world.auto_hunt = on
	auto_pulse = 1.0
	Sfx.play("click", -3.0, 1.2 if on else 0.85)
	if not silent:
		toast("자동사냥 ON — 주변 적을 자동으로 공격합니다" if on else "자동사냥 OFF", Ui.GREEN if on else Ui.TEXT_DIM)
	if not on:
		world.player.auto_move = Vector2.ZERO
		world.auto_target = null

func toast(text: String, color: Color = Ui.TEXT) -> void:
	toasts.append({"text": text, "color": color, "t": 3.4, "max": 3.4})
	if toasts.size() > 5:
		toasts.pop_front()

func flash_screen(color: Color, dur: float = 0.25) -> void:
	flash_col = color
	flash_a = dur
	flash_max = dur

func damage_vignette() -> void:
	vignette = 0.75

# ---------------- 레이아웃 ----------------

func _joy_center() -> Vector2:
	return Vector2(150.0, size.y - 152.0)

func _attack_center() -> Vector2:
	return Vector2(size.x - 112.0, size.y - 112.0)

func _skill_centers() -> Array:
	var a := _attack_center()
	return [a + Vector2(-144.0, -4.0), a + Vector2(-98.0, -138.0), a + Vector2(56.0, -150.0)]

func _hp_pot_center() -> Vector2:
	return _attack_center() + Vector2(-242.0, 54.0)

func _mp_pot_center() -> Vector2:
	return _attack_center() + Vector2(-242.0, -26.0)

func _auto_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 146.0, 14.0, 146.0, 56.0)

func _bag_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 146.0 - 10.0 - 104.0, 14.0, 104.0, 56.0)

func _title_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 146.0 - 10.0 - 104.0 - 8.0 - 76.0, 14.0, 76.0, 56.0)

func _test_rect() -> Rect2:
	return Rect2(size.x - 16.0 - 146.0 - 10.0 - 104.0 - 8.0 - 76.0 - 8.0 - 76.0, 14.0, 76.0, 56.0)

func _quest_rect() -> Rect2:
	return Rect2(14.0, 166.0, 322.0, 186.0)

func _aim_dir() -> Vector2:
	if joy_active and joy_vec.length() > 0.2:
		return joy_vec.normalized()
	var p: Player = world.player
	var best: Monster = null
	var bd := 360.0
	for m in world.monsters:
		if is_instance_valid(m) and m.alive:
			var d: float = m.global_position.distance_to(p.global_position)
			if d < bd:
				bd = d
				best = m
	if best != null:
		var dd: Vector2 = best.global_position - p.global_position
		if dd.length() > 1.0:
			return dd.normalized()
	return Vector2(p.facing, 0)

# ---------------- 입력 ----------------

func _gui_input(event: InputEvent) -> void:
	if world == null or game == null:
		return
	if test_modal_open:
		if event is InputEventScreenTouch:
			if event.pressed:
				_test_modal_press(event.position)
			accept_event()
		elif event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_test_modal_press(event.position)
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
	if _title_rect().has_point(pos):
		Sfx.play("click", -3.0)
		game.return_to_title()
		return
	if _bag_rect().has_point(pos):
		Sfx.play("click", -3.0)
		game.open_inventory()
		return
	if _auto_rect().has_point(pos):
		_set_auto(not world.auto_hunt)
		return
	if _test_rect().has_point(pos):
		Sfx.play("click", -3.0)
		test_modal_open = true
		return
	if _quest_rect().has_point(pos):
		world.quest_panel_tapped()
		return
	if p.dead:
		return
	# 스킬 버튼
	var scs := _skill_centers()
	for i in 3:
		if pos.distance_to(scs[i]) <= 56.0:
			press_fx["skill%d" % i] = 0.15
			world.cast_skill(i, _aim_dir())
			return
	if pos.distance_to(_attack_center()) <= 78.0:
		press_fx["attack"] = 0.12
		world.do_basic_attack(_aim_dir())
		return
	if pos.distance_to(_hp_pot_center()) <= 42.0:
		press_fx["hp"] = 0.15
		p.use_hp_potion()
		return
	if pos.distance_to(_mp_pot_center()) <= 42.0:
		press_fx["mp"] = 0.15
		p.use_mp_potion()
		return
	# 조이스틱 (화면 왼쪽 영역)
	if pos.x < size.x * 0.45 and pos.y > size.y * 0.28:
		joy_active = true
		joy_touch_id = id
		joy_origin = pos
		joy_pos = pos
		joy_vec = Vector2.ZERO
		return

func _drag(pos: Vector2, id: int) -> void:
	if not joy_active or id != joy_touch_id:
		return
	var d: Vector2 = pos - joy_origin
	if d.length() > 76.0:
		joy_origin = pos - d.normalized() * 76.0
		d = pos - joy_origin
	joy_pos = joy_origin + d
	joy_vec = d / 62.0
	joy_vec = joy_vec.limit_length(1.0)
	if joy_vec.length() > 0.18:
		if world.auto_hunt:
			_set_auto(false, true)
			toast("자동사냥 해제 (수동 조작)")
		world.player.move_input = joy_vec
	else:
		world.player.move_input = Vector2.ZERO

func _release(id: int) -> void:
	if joy_active and id == joy_touch_id:
		joy_active = false
		joy_touch_id = -999
		joy_vec = Vector2.ZERO
		if world != null and world.player != null:
			world.player.move_input = Vector2.ZERO

# ---------------- 그리기 ----------------

func _draw() -> void:
	if world == null or world.player == null:
		return
	var p: Player = world.player
	_draw_vignette()
	_draw_status(p)
	_draw_quest_panel()
	_draw_boss_bar()
	_draw_target_bar()
	_draw_top_buttons(p)
	_draw_joystick()
	_draw_action_buttons(p)
	_draw_toasts()
	_draw_hints(p)
	# 화면 플래시
	if flash_a > 0.0 and flash_max > 0.0:
		var a: float = clampf(flash_a / flash_max, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(flash_col.r, flash_col.g, flash_col.b, flash_col.a * a))
	# 사망 오버레이
	if p.dead:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.0, 0.0, 0.55))
		Ui.ctext(self, Rect2(0, size.y * 0.5 - 70, size.x, 60), "쓰 러 졌 다", 54, Color(1.0, 0.4, 0.35), Ui.serif(), 8)
		Ui.ctext(self, Rect2(0, size.y * 0.5 + 4, size.x, 30), "잠시 후 성채 중앙에서 다시 일어납니다  %.1f" % maxf(0.0, p.dead_t), 22, Ui.TEXT, Ui.sans(), 4)
	_draw_test_modal()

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
	var panel := Rect2(14, 12, 362, 112)
	Ui.panel(self, panel, Ui.INK, Ui.GOLD_DIM, 12, 2, 4)
	# 직업명 + 레벨
	Ui.ltext(self, Vector2(28, 18), p.cdef["name"], 28, Ui.GOLD, Ui.serif(), 3)
	Ui.ltext(self, Vector2(112, 24), "Lv.%d" % p.level, 22, Ui.TEXT, Ui.sans(), 3)
	Ui.rtext(self, Vector2(364, 26), "전투력 %s" % Ui.fmt(int(p.power())), 16, Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	# HP 바
	var hp_r := Rect2(26, 58, 338, 21)
	Ui.bar(self, hp_r, p.hp / p.max_hp, Color(0.82, 0.19, 0.17), Color(0.05, 0.02, 0.02, 0.88), 6)
	draw_rect(Rect2(hp_r.position.x + 4, hp_r.position.y + 3, (hp_r.size.x - 8) * clampf(p.hp / p.max_hp, 0, 1), 4), Color(1, 0.6, 0.5, 0.35))
	Ui.ctext(self, hp_r, "HP  %s / %s" % [Ui.fmt(int(ceil(p.hp))), Ui.fmt(int(p.max_hp))], 15, Color(1, 0.96, 0.9), Ui.sans(), 3)
	# MP 바
	var mp_r := Rect2(26, 82, 338, 17)
	Ui.bar(self, mp_r, p.mp / p.max_mp, Color(0.2, 0.45, 0.9), Color(0.03, 0.04, 0.08, 0.88), 5)
	Ui.ctext(self, mp_r, "MP  %s / %s" % [Ui.fmt(int(p.mp)), Ui.fmt(int(p.max_mp))], 13, Color(0.9, 0.95, 1.0), Ui.sans(), 3)
	# EXP 바
	var need: int = GameData.exp_needed(p.level)
	var exp_r := Rect2(26, 104, 250, 6)
	Ui.bar(self, exp_r, float(p.exp) / float(need), Color(0.95, 0.78, 0.3), Color(0.05, 0.04, 0.03, 0.88), 3)
	Ui.rtext(self, Vector2(364, 98), "EXP %d%%" % int(clampf(float(p.exp) / float(need), 0.0, 1.0) * 100.0), 13, Ui.TEXT_DIM)
	# 금화 / 처치 수
	draw_circle(Vector2(31, 143), 10.0, Color(0.35, 0.25, 0.05))
	draw_circle(Vector2(31, 143), 8.5, Color(1.0, 0.82, 0.3))
	draw_circle(Vector2(31, 143), 5.0, Color(1.0, 0.94, 0.65))
	Ui.ltext(self, Vector2(48, 131), "%s G" % Ui.fmt(p.gold), 20, Ui.GOLD, Ui.sans(), 3)
	Ui.rtext(self, Vector2(376, 133), "처치 %s" % Ui.fmt(p.kills), 16, Ui.TEXT_DIM, Ui.sans(), 3)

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
		Ui.panel(self, r, Color(0.05, 0.04, 0.033, 0.66), Color(0.76, 0.62, 0.33, 0.72), 12, 2, 3)
	# 헤더
	Ui.ltext(self, Vector2(x + 14, y + 8), "가이드 퀘스트", 15, Color(1.0, 0.9, 0.55) if done else Ui.GOLD, Ui.serif(), 2)
	var step_txt: String = "무한 반복" if repeat_q else "%d / %d" % [world.quest_idx + 1, GameData.QUEST_MAIN_COUNT]
	Ui.rtext(self, Vector2(x + w - 14, y + 11), step_txt, 13, Color(1.0, 0.88, 0.55) if done else Ui.TEXT_DIM, Ui.sans(), 2)
	# 제목
	Ui.ltext(self, Vector2(x + 14, y + 28), str(q["title"]), 22, Color(1.0, 0.9, 0.62) if done else Ui.GOLD, Ui.serif(), 3)
	# 목표 / 진행 수치
	var need: int = int(q["need"])
	var prog: int = mini(world.quest_prog, need)
	Ui.ltext(self, Vector2(x + 14, y + 60), str(q["desc"]), 15, Ui.TEXT, Ui.sans(), 2)
	var prog_txt: String = "달성!" if done else "%d / %d" % [prog, need]
	Ui.rtext(self, Vector2(x + w - 14, y + 60), prog_txt, 15, Ui.GREEN if done else Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	# 진행 바
	var bar_r := Rect2(x + 14, y + 85, w - 28, 7)
	Ui.bar(self, bar_r, float(prog) / float(maxi(1, need)), Color(1.0, 0.8, 0.3) if done else Color(0.86, 0.68, 0.3), Color(0.04, 0.03, 0.025, 0.9), 4)
	# 보상 1줄: 금화 / 물약 / EXP
	var parts: Array = []
	if int(q.get("gold", 0)) > 0:
		parts.append("%s G" % Ui.fmt(int(q["gold"])))
	if int(q.get("hp_pot", 0)) > 0:
		parts.append("체력 물약 %d개" % int(q["hp_pot"]))
	if int(q.get("mp_pot", 0)) > 0:
		parts.append("마나 물약 %d개" % int(q["mp_pot"]))
	if int(q.get("exp", 0)) > 0:
		parts.append("EXP %d" % int(q["exp"]))
	Ui.ltext(self, Vector2(x + 14, y + 98), "보상  " + " · ".join(parts), 13, Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	# 보상 2줄: 퀘스트 장비
	var item_names: Array = GameData.quest_reward_item_names(q)
	if item_names.size() > 0:
		var items_q: Array = q.get("items", [])
		var rc: Color = GameData.RARITY_COLORS[int(items_q[0]["rarity"])]
		Ui.ltext(self, Vector2(x + 14, y + 118), "장비  " + " · ".join(item_names), 13, rc, Ui.sans(), 2)
	# 하단 스트립: 보상 받기 / 원터치 안내
	var foot := Rect2(x + 10, y + h - 42, w - 20, 30)
	if done:
		Ui.panel(self, foot, Color(1.0, 0.80, 0.32, 0.92 + 0.08 * pulse), Color(1.0, 0.95, 0.7), 8, 2, 4)
		Ui.ctext(self, foot, "보상 받기  ▶", 17, Color(0.16, 0.09, 0.02), Ui.serif(), 0)
	else:
		Ui.panel(self, foot, Color(0.10, 0.08, 0.055, 0.82), Color(0.6, 0.5, 0.28, 0.6), 8, 1, 0)
		var guide_on: bool = world.auto_hunt and str(q["target"]) != "" and world.quest_guide_kind == str(q["target"])
		var hint_txt: String = "탭 → 자동 이동 · AUTO 사냥"
		if q["type"] == "equip":
			hint_txt = "탭 → 가방 열기 · 장비 장착"
		elif str(q["target"]) == "boss":
			hint_txt = "탭 → 보스 구역으로 이동 · AUTO"
		if guide_on:
			hint_txt = "● 길잡이 진행 중 — 자동 이동·사냥"
		Ui.ctext(self, foot, hint_txt, 13, Ui.GREEN if guide_on else Color(0.9, 0.8, 0.58), Ui.sans(), 2)

func _draw_boss_bar() -> void:
	if not world.boss_alive:
		return
	var b = world.boss
	if b == null or not is_instance_valid(b) or not b.alive:
		return
	var w := 520.0
	var x := size.x * 0.5 - w * 0.5
	var name_rect := Rect2(x, 56, w, 26)
	Ui.ctext(self, name_rect, "혈마거인   Lv.%d%s" % [b.level, "   [폭주]" if b.enraged else ""], 22, Color(1.0, 0.72, 0.55), Ui.serif(), 4)
	var bar_r := Rect2(x, 84, w, 24)
	Ui.panel(self, Rect2(x - 8, 82, w + 16, 28), Color(0.05, 0.02, 0.02, 0.9), Color(0.75, 0.2, 0.16), 8, 2, 3)
	Ui.bar(self, bar_r, b.hp_ratio(), Color(0.88, 0.16, 0.13), Color(0.06, 0.02, 0.02, 0.9), 5)
	# 남은 체력 게이지 광택
	draw_rect(Rect2(bar_r.position.x + 3, bar_r.position.y + 3, (bar_r.size.x - 6) * b.hp_ratio(), 4), Color(1, 0.65, 0.55, 0.35))
	Ui.ctext(self, bar_r, "%s / %s" % [Ui.fmt(int(ceil(b.hp))), Ui.fmt(int(b.max_hp))], 15, Color(1, 0.95, 0.9), Ui.sans(), 3)

func _target_bar_data() -> Dictionary:
	# 보스 혈마거인 등장 중에는 기존 보스 체력바를 우선한다.
	if world.boss_alive and world.boss != null and is_instance_valid(world.boss) and world.boss.alive:
		return {}
	var t: Monster = world.target_monster
	if t == null or not is_instance_valid(t) or not t.alive or t.is_boss:
		return {}
	return {"name": t.mname, "level": t.level, "hp": t.hp, "max_hp": t.max_hp, "ratio": t.hp_ratio()}

func _draw_target_bar() -> void:
	var d: Dictionary = _target_bar_data()
	if d.is_empty():
		return
	var left_bound := 392.0
	var right_bound := size.x - 372.0
	var w: float = clampf(right_bound - left_bound, 220.0, 340.0)
	var x: float = clampf(size.x * 0.5 - w * 0.5, left_bound, maxf(left_bound, right_bound - w))
	Ui.panel(self, Rect2(x - 8, 8, w + 16, 66), Color(0.05, 0.03, 0.025, 0.80), Color(0.72, 0.28, 0.22, 0.85), 10, 2, 3)
	Ui.ctext(self, Rect2(x, 12, w, 22), "%s   Lv.%d" % [d["name"], int(d["level"])], 19, Color(1.0, 0.80, 0.68), Ui.serif(), 3)
	var bar_r := Rect2(x, 42, w, 20)
	Ui.bar(self, bar_r, float(d["ratio"]), Color(0.86, 0.2, 0.16), Color(0.07, 0.02, 0.02, 0.9), 5)
	Ui.ctext(self, bar_r, "%s / %s" % [Ui.fmt(int(ceil(float(d["hp"])))), Ui.fmt(int(float(d["max_hp"])))], 13, Color(1, 0.95, 0.9), Ui.sans(), 3)

func _draw_top_buttons(p: Player) -> void:
	# AUTO
	var ar := _auto_rect()
	var on: bool = world.auto_hunt
	var bg := Color(0.12, 0.42, 0.22, 0.95) if on else Color(0.14, 0.11, 0.09, 0.95)
	var border := Color(0.45, 0.95, 0.55) if on else Ui.GOLD_DIM
	Ui.panel(self, ar, bg, border, 10, 2, 3)
	# 표시등
	var dot_c := Color(0.5, 1.0, 0.55) if on else Color(0.45, 0.42, 0.38)
	draw_circle(Vector2(ar.position.x + 22, ar.position.y + 28), 7.0, dot_c)
	Ui.ltext(self, Vector2(ar.position.x + 36, ar.position.y + 12), "AUTO", 21, Color(0.9, 1.0, 0.9) if on else Ui.TEXT, Ui.sans(), 2)
	Ui.rtext(self, Vector2(ar.end.x - 12, ar.position.y + 17), "ON" if on else "OFF", 16, dot_c, Ui.sans(), 2)
	# 가방
	var br := _bag_rect()
	var pulse: float = bag_pulse
	Ui.panel(self, br, Color(0.16, 0.12, 0.09, 0.95), Ui.GOLD if pulse > 0.0 else Ui.GOLD_DIM, 10, 2, 3)
	Ui.ctext(self, br, "가방", 22, Ui.TEXT, Ui.sans(), 2)
	if pulse > 0.0 or _has_upgrade(p):
		var pul := 1.0 + 0.25 * absf(sin(time * 8.0)) if pulse > 0.0 else 1.0
		draw_circle(Vector2(br.end.x - 10, br.position.y + 10), 7.0 * pul, Color(1.0, 0.3, 0.25))
	# 타이틀
	var tr := _title_rect()
	Ui.panel(self, tr, Color(0.12, 0.10, 0.09, 0.95), Ui.GOLD_DIM, 10, 2, 3)
	Ui.ctext(self, tr, "저장", 20, Ui.TEXT_DIM, Ui.sans(), 2)
	# 개발자 TEST 버튼
	var ts := _test_rect()
	Ui.panel(self, ts, Color(0.11, 0.09, 0.13, 0.95), Color(0.62, 0.58, 0.88, 0.9), 10, 2, 3)
	Ui.ctext(self, ts, "TEST", 18, Color(0.84, 0.80, 1.0), Ui.sans(), 2)

func _has_upgrade(p: Player) -> bool:
	for it in p.inventory:
		var slot: String = it["slot"]
		var cur = p.equipped.get(slot, null)
		var cp: float = GameData.item_power(cur) if cur != null else 0.0
		if GameData.item_power(it) > cp:
			return true
	return false

func _draw_joystick() -> void:
	var base := _joy_center()
	var active := joy_active
	var alpha: float = 1.0 if active else 0.62
	draw_circle(base, 88.0, Color(0.05, 0.04, 0.035, 0.42 * alpha))
	draw_arc(base, 88.0, 0.0, TAU, 48, Color(1.0, 0.86, 0.55, 0.45 * alpha), 3.0, true)
	draw_arc(base, 60.0, 0.0, TAU, 40, Color(1.0, 0.86, 0.55, 0.18 * alpha), 2.0, true)
	# 방향 화살표
	for i in 4:
		var a := i * PI * 0.5
		var d := Vector2(cos(a), sin(a))
		draw_line(base + d * 70.0, base + d * 78.0, Color(1.0, 0.86, 0.55, 0.5 * alpha), 3.0, true)
	var knob: Vector2 = joy_pos if active else base
	draw_circle(knob, 38.0, Color(0.16, 0.12, 0.09, 0.85))
	draw_circle(knob, 34.0, Color(0.85, 0.68, 0.32, 0.75 if active else 0.55))
	draw_circle(knob, 20.0, Color(1.0, 0.9, 0.65, 0.55))
	if active:
		draw_arc(knob, 38.0, 0.0, TAU, 32, Color(1.0, 0.9, 0.6, 0.9), 3.0, true)

func _draw_action_buttons(p: Player) -> void:
	var a := _attack_center()
	# 공격 버튼
	var press: float = clampf((press_fx.get("attack", 0.0)) / 0.12, 0.0, 1.0)
	var ar := 64.0 * (1.0 - 0.06 * press)
	draw_circle(a, ar + 5.0, Color(0.04, 0.03, 0.025, 0.55))
	draw_circle(a, ar, Color(0.16, 0.11, 0.08, 0.95))
	draw_arc(a, ar, 0.0, TAU, 48, Color(0.93, 0.76, 0.37, 0.95), 4.0, true)
	if tex_attack != null:
		var sz := ar * 1.42
		draw_texture_rect(tex_attack, Rect2(a.x - sz * 0.5, a.y - sz * 0.5 - 4, sz, sz), false)
	Ui.ctext(self, Rect2(a.x - 50, a.y + ar - 26, 100, 20), "공격", 15, Color(1, 0.94, 0.8), Ui.sans(), 3)

	# 스킬 3개
	var scs := _skill_centers()
	var skills: Array = p.cdef["skills"]
	for i in 3:
		var c: Vector2 = scs[i]
		var s: Dictionary = skills[i]
		var r := 46.0
		var cd: float = p.skill_cd[i]
		var cdmax: float = maxf(0.01, float(s["cd"]))
		var mp_ok: bool = p.mp >= float(s["mp"])
		var pf: float = clampf((press_fx.get("skill%d" % i, 0.0)) / 0.15, 0.0, 1.0)
		var rr := r * (1.0 - 0.07 * pf)
		draw_circle(c, rr + 4.0, Color(0.04, 0.03, 0.025, 0.55))
		draw_circle(c, rr, Color(0.13, 0.10, 0.08, 0.95))
		var ic: Texture2D = tex_icons[i] if i < tex_icons.size() else null
		if ic != null:
			var isz := rr * 1.68
			var tint := Color(1, 1, 1, 1.0)
			if cd > 0.0:
				tint = Color(0.5, 0.5, 0.5, 0.75)
			elif not mp_ok:
				tint = Color(0.45, 0.55, 0.8, 0.8)
			draw_texture_rect(ic, Rect2(c.x - isz * 0.5, c.y - isz * 0.5, isz, isz), false, tint)
			# 원형 마스크 가장자리
			draw_arc(c, rr - 2.0, 0.0, TAU, 40, Color(0.06, 0.05, 0.04, 0.95), 5.0, true)
		# 테두리
		var ring_col := Color(0.95, 0.78, 0.38, 0.95) if (cd <= 0.0 and mp_ok) else Color(0.5, 0.42, 0.3, 0.85)
		draw_arc(c, rr, 0.0, TAU, 44, ring_col, 4.0, true)
		if cd > 0.0:
			# 쿨타임 게이지 (원형 진행)
			var frac: float = clampf(cd / cdmax, 0.0, 1.0)
			draw_arc(c, rr + 4.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), 44, Color(1.0, 0.82, 0.4, 0.95), 5.0, true)
			draw_circle(c, rr - 3.0, Color(0, 0, 0, 0.42))
			var cd_txt: String = "%.1f" % cd if cd < 10.0 else "%d" % int(ceil(cd))
			Ui.ctext(self, Rect2(c.x - r, c.y - 20, r * 2, 40), cd_txt, 28, Color(1, 1, 1), Ui.sans(), 4)
		elif not mp_ok:
			draw_circle(c, rr - 3.0, Color(0.05, 0.1, 0.3, 0.4))
		# 스킬 이름 / 마나 소모
		Ui.ctext(self, Rect2(c.x - 56, c.y + rr - 4, 112, 18), s["name"], 15, Color(1, 0.96, 0.86), Ui.sans(), 3)
		Ui.ctext(self, Rect2(c.x - 56, c.y + rr + 13, 112, 16), "%d MP" % int(s["mp"]), 13, Color(0.55, 0.78, 1.0) if mp_ok else Color(1.0, 0.45, 0.4), Ui.sans(), 3)

	# 물약 버튼
	_draw_potion(_hp_pot_center(), "hp", p.hp_pot, Color(0.95, 0.25, 0.22), "HP", press_fx.get("hp", 0.0) > 0.0)
	_draw_potion(_mp_pot_center(), "mp", p.mp_pot, Color(0.3, 0.55, 1.0), "MP", press_fx.get("mp", 0.0) > 0.0)

func _draw_potion(c: Vector2, _kind: String, count: int, col: Color, label: String, pressed: bool) -> void:
	var r := 33.0
	draw_circle(c, r + 3.0, Color(0.04, 0.03, 0.025, 0.55))
	draw_circle(c, r, Color(0.14, 0.11, 0.09, 0.95))
	draw_arc(c, r, 0.0, TAU, 36, Color(1, 1, 1, 0.75) if pressed else Color(0.85, 0.7, 0.4, 0.9), 3.0, true)
	var a := 1.0 if count > 0 else 0.35
	# 플라스크 모양
	draw_circle(Vector2(c.x, c.y + 5.0), 12.0, Color(col.r, col.g, col.b, a))
	draw_circle(Vector2(c.x - 4.0, c.y + 1.0), 4.0, Color(1, 1, 1, 0.45 * a))
	draw_rect(Rect2(c.x - 5.0, c.y - 14.0, 10.0, 8.0), Color(0.82, 0.78, 0.7, a))
	draw_rect(Rect2(c.x - 6.0, c.y - 17.0, 12.0, 4.0), Color(0.45, 0.32, 0.2, a))
	Ui.ctext(self, Rect2(c.x - 30, c.y - 36, 60, 16), label, 14, col.lightened(0.25), Ui.sans(), 3)
	Ui.ctext(self, Rect2(c.x + 8, c.y + 6, 34, 26), "×%d" % count, 17, Color(1, 1, 1) if count > 0 else Color(0.6, 0.55, 0.5), Ui.sans(), 4)

func _test_modal_press(pos: Vector2) -> void:
	if test_close_rect.has_point(pos) or not test_panel_rect.has_point(pos):
		test_modal_open = false
		Sfx.play("click", -4.0)
		return
	for b in test_btn_rects:
		if (b["rect"] as Rect2).has_point(pos):
			world.run_test_action(str(b["action"]))
			return

func _draw_test_modal() -> void:
	if not test_modal_open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.012, 0.62))
	var w := 620.0
	var h := 392.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	test_panel_rect = r
	var x := r.position.x
	var y := r.position.y
	Ui.panel(self, r, Color(0.075, 0.06, 0.05, 0.98), Ui.GOLD, 16, 2, 8)
	Ui.ltext(self, Vector2(x + 26, y + 14), "개발자 테스트", 28, Ui.GOLD, Ui.serif(), 3)
	Ui.rtext(self, Vector2(x + w - 26, y + 22), "TEST", 18, Ui.TEXT_DIM, Ui.sans(), 2)
	Ui.ltext(self, Vector2(x + 26, y + 50), "테스트용 지급 기능 — 즉시 게임에 반영됩니다", 13, Ui.TEXT_DIM)
	draw_line(Vector2(x + 20, y + 74), Vector2(x + w - 20, y + 74), Color(0.75, 0.6, 0.3, 0.35), 1.5)
	test_btn_rects.clear()
	var defs: Array = [
		["gold", "+1,000 G 지급"],
		["level", "즉시 레벨업 (+1 Lv)"],
		["hero_items", "영웅 장비 3종 지급"],
		["boss", "보스 혈마거인 즉시 소환"],
		["heal", "HP/MP 완전 회복"],
		["potion", "물약 +10개"],
	]
	var bw: float = (w - 26.0 * 2.0 - 14.0) * 0.5
	var bh := 56.0
	var by := y + 88.0
	for i in defs.size():
		var col: int = i % 2
		var row: int = int(i / 2.0)
		var br := Rect2(x + 26.0 + col * (bw + 14.0), by + row * (bh + 12.0), bw, bh)
		Ui.button(self, br, str(defs[i][1]), {"size": 19, "primary": str(defs[i][0]) == "level"})
		test_btn_rects.append({"rect": br, "action": str(defs[i][0])})
	test_close_rect = Rect2(r.position.x + w * 0.5 - 90.0, r.end.y - 62.0, 180.0, 44.0)
	Ui.button(self, test_close_rect, "닫기", {"size": 20})

func _draw_toasts() -> void:
	var y := 122.0 if world.boss_alive else 92.0
	for i in toasts.size():
		var t: Dictionary = toasts[i]
		var life: float = t["t"]
		var max_t: float = t["max"]
		var a: float = clampf(life / 0.5, 0.0, 1.0) * clampf((max_t - life) / 0.15, 0.0, 1.0)
		var text: String = t["text"]
		var f: Font = Ui.sans()
		var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 44.0
		var rect := Rect2(size.x * 0.5 - w * 0.5, y, w, 32)
		draw_style_box(Ui.sb(Color(0.04, 0.03, 0.025, 0.78 * a), Color(0.9, 0.75, 0.4, 0.45 * a), 16, 1), rect)
		var col: Color = t["color"]
		Ui.ctext(self, rect, text, 19, Color(col.r, col.g, col.b, a), f, 2)
		y += 36.0

func _draw_hints(p: Player) -> void:
	# 자동사냥 상태 표시
	if world.auto_hunt:
		var text := "자동사냥 중  ·  조이스틱을 움직이면 해제"
		var w := 330.0
		var rect := Rect2(size.x * 0.5 - w * 0.5, size.y - 46.0, w, 32)
		var blink: float = 0.72 + 0.28 * absf(sin(time * 4.0))
		draw_style_box(Ui.sb(Color(0.08, 0.3, 0.16, 0.85), Color(0.45, 0.95, 0.55, blink), 16, 2), rect)
		Ui.ctext(self, rect, text, 17, Color(0.88, 1.0, 0.9), Ui.sans(), 2)
	if hint_t > 0.0:
		var a: float = clampf(hint_t / 1.5, 0.0, 1.0) * 0.9
		var hint := "이동 조이스틱 · 공격/스킬 버튼 · AUTO 자동사냥 · 가방 장비"
		var hw := 520.0
		var hx: float = clampf(size.x * 0.5 - hw * 0.5, 260.0, size.x - 560.0)
		Ui.ctext(self, Rect2(hx, size.y - 128.0, hw, 22), hint, 15, Color(0.95, 0.9, 0.8, a), Ui.sans(), 4)
	# 레벨업 등 안내: 몬스터 수
	if not p.dead:
		Ui.ctext(self, Rect2(size.x * 0.5 - 200, size.y - 30.0, 400, 22), "", 14, Ui.TEXT_DIM)

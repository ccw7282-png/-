extends Control
## 클래식 모바일 액션 RPG HUD — 좌상단 초상화+HP/SP+EXP, 좌하단 원형 패드, 우하단 큰 평타+부채꼴 4스킬+대시+물약, 우상단 메뉴/미니맵/AUTO

var world = null
var game = null
var font: Font
var tex := {}
var joy_vec := Vector2.ZERO
var joy_id := -1
var atk_id := -1
var knob_pos := Vector2.ZERO
var joy_c := Vector2.ZERO
var toasts: Array = []
var boss_banner := {"t": 99.0, "name": "", "epithet": ""}
var hint_text := ""
var L: Dictionary = {}
var muted_flag := false
var time := 0.0
var atk_repeat := 0.0
var item_icons := ["eq_weapon_red", "eq_weapon_luka", "eq_weapon_arin", "eq_weapon_teo", "eq_helmet", "eq_armor", "eq_gloves", "eq_boots", "eq_accessory",
	"icon_stone_red", "icon_stone_blue", "icon_potion_hp", "icon_potion_sp", "icon_scroll", "icon_revive", "icon_box", "icon_zen", "icon_rune", "icon_gold", "icon_dash", "icon_attack"]
var skill_icons: Array = []

func setup(p_world, p_game) -> void:
	world = p_world
	game = p_game
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in item_icons:
		if ResourceLoader.exists("res://assets/img/%s.png" % n): tex[n] = load("res://assets/img/%s.png" % n)
	for cls in ["red", "luka", "arin", "teo"]:
		for s in GameData.SKILLS[cls]: skill_icons.append(s["icon"])
	for s in GameData.SKILLS["passive"]: skill_icons.append(s["icon"])
	for n in skill_icons:
		if ResourceLoader.exists("res://assets/img/%s.png" % n): tex[n] = load("res://assets/img/%s.png" % n)
	for n in ["fairy_fire", "fairy_water", "fairy_thunder", "fairy_holy"]: tex[n] = load("res://assets/img/%s.png" % n)
	for p in ["portrait_red", "portrait_luka", "portrait_arin", "portrait_teo"]: tex[p] = load("res://assets/img/%s.png" % p)

func _ready() -> void:
	font = load("res://assets/fonts/NotoSansKR.ttf")
	_layout()
	set_process(true)

func _layout() -> void:
	var s: Vector2 = get_viewport_rect().size
	var w: float = s.x; var h: float = s.y
	var atk := Vector2(w - 122.0, h - 122.0)
	var skill_c: Array = []
	for ang in [196.0, 222.0, 248.0, 274.0]:
		skill_c.append(atk + Vector2(cos(deg_to_rad(ang)), sin(deg_to_rad(ang))) * 138.0)
	L = {
		"w": w, "h": h,
		"joy_c": Vector2(176.0, h - 172.0), "joy_r": 94.0, "knob_r": 40.0,
		"atk_c": atk, "atk_r": 72.0, "skill_c": skill_c, "skill_r": 40.0, "skill_dist": 138.0,
		"dash_c": Vector2(w - 280.0, h - 76.0), "dash_r": 40.0,
		"auto_c": Vector2(w - 560.0, h - 56.0), "auto_r": 34.0,
		"pot_hp_c": Vector2(w - 40.0, h - 200.0), "pot_hp_r": 32.0,
		"pot_sp_c": Vector2(w - 40.0, h - 270.0), "pot_sp_r": 26.0,
	}
	var mrects: Array = []
	var x0: float = w - 8.0 * 48.0 - 6.0
	for i in 8:
		mrects.append(Rect2(x0 + i * 48.0, 10.0, 44.0, 44.0))
	L["menu_rects"] = mrects
	L["save_rect"] = Rect2(w - 122.0, 58.0, 56.0, 22.0)
	L["mute_rect"] = Rect2(w - 64.0, 58.0, 56.0, 22.0)
	L["mini_rect"] = Rect2(w - 172.0, 86.0, 160.0, 92.0)

func _process(delta: float) -> void:
	time += delta
	_layout()
	boss_banner["t"] = float(boss_banner["t"]) + delta
	for t in toasts: t["t"] += delta
	toasts = toasts.filter(func(t): return t["t"] < 2.8)
	# 공격 버튼 홀드 연타
	if atk_id != -1 and world != null and not game.is_ui_blocked():
		atk_repeat -= delta
		if atk_repeat <= 0.0:
			atk_repeat = 0.07
			world.on_ui_attack()
	queue_redraw()

# ============================================================ 입력
func _input(event: InputEvent) -> void:
	if game == null or world == null: return
	if event is InputEventScreenTouch:
		if event.pressed: _pointer_down(event.index, event.position)
		else: _pointer_up(event.index)
	elif event is InputEventScreenDrag:
		_pointer_move(event.index, event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed: _pointer_down(9000, event.position)
			else: _pointer_up(9000)
	elif event is InputEventMouseMotion:
		_pointer_move(9000, event.position)

func _pointer_down(id: int, pos: Vector2) -> void:
	if game == null or game.state != "game" or world == null: return
	if game.is_ui_blocked():
		return
	if Time.get_ticks_msec() - int(game.get("menu_closed_at")) < 120:
		return   # 메뉴 닫기(X) 클릭이 HUD 버튼으로 전달되는 것 방지
	_layout()
	# 상단 메뉴 버튼
	var mrects: Array = L["menu_rects"]
	for i in mrects.size():
		if (mrects[i] as Rect2).has_point(pos):
			Sfx.play("click")
			var tabs := ["map", "equip", "skills", "smith", "shop", "quest", "arena", "test"]
			game.open_menu(tabs[i])
			return
	if (L["save_rect"] as Rect2).has_point(pos):
		Sfx.play("click"); world.save_game(); toast("세이브 완료!")
		return
	if (L["mute_rect"] as Rect2).has_point(pos):
		muted_flag = not muted_flag
		Sfx.set_muted(muted_flag)
		return
	if _hit(pos, L["atk_c"], float(L["atk_r"]) * 1.08):
		atk_id = id; atk_repeat = 0.0
		world.on_ui_attack()
		return
	for i in 4:
		if _hit(pos, L["skill_c"][i], float(L["skill_r"]) * 1.08):
			Sfx.play("click")
			world.cast_slot(i)
			return
	if _hit(pos, L["dash_c"], float(L["dash_r"]) * 1.1):
		world.on_ui_dash()
		return
	if _hit(pos, L["auto_c"], float(L["auto_r"]) * 1.15):
		Sfx.play("click")
		world.toggle_auto()
		return
	if _hit(pos, L["pot_hp_c"], float(L["pot_hp_r"]) * 1.12):
		world.use_potion("potion_hp_s") if int(world.player.consumables.get("potion_hp_s", 0)) > 0 else world.use_potion("potion_hp_m")
		return
	if _hit(pos, L["pot_sp_c"], float(L["pot_sp_r"]) * 1.15):
		world.use_potion("potion_sp_s")
		return
	# 조이스틱
	if pos.x < float(L["w"]) * 0.46 and pos.y > float(L["h"]) * 0.36:
		joy_id = id
		_update_joy(pos)
		return

func _pointer_move(id: int, pos: Vector2) -> void:
	if id == joy_id:
		_update_joy(pos)

func _pointer_up(id: int) -> void:
	if id == joy_id:
		joy_id = -1; joy_vec = Vector2.ZERO
	if id == atk_id:
		atk_id = -1

func _update_joy(pos: Vector2) -> void:
	var c: Vector2 = L["joy_c"]; var r: float = float(L["joy_r"])
	var v: Vector2 = pos - c
	var maxr: float = r * 0.82
	if v.length() > maxr: v = v.normalized() * maxr
	knob_pos = c + v
	joy_vec = v / maxr
	if joy_vec.length() < 0.12: joy_vec = Vector2.ZERO

func _hit(pos: Vector2, c: Vector2, r: float) -> bool:
	return pos.distance_to(c) <= r

# ============================================================ 알림
func toast(text: String) -> void:
	toasts.append({"text": text, "t": 0.0})
	if toasts.size() > 4: toasts.pop_front()

func show_boss_banner(bname: String, epithet: String) -> void:
	boss_banner = {"t": 0.0, "name": bname, "epithet": epithet}

func on_map_changed() -> void:
	refresh_quest_hint()

func set_auto_label(_on: bool) -> void:
	pass

func on_level_up() -> void:
	refresh_quest_hint()

func refresh_quest_hint() -> void:
	if world == null: return
	var mm: Dictionary = GameData.MAPS.get(world.map_id, {})
	if world.map_id == "tower":
		var f: int = world.player.tower_floor
		hint_text = "시공의 틈 %d층 — 웨이브 %d/2 %s" % [f, mini(2, maxi(1, world.tower_wave)), "· 클리어! 북쪽 포탈" if world.tower_cleared else ""]
		return
	if mm.has("boss") and world.boss != null and world.boss.is_alive():
		hint_text = "보스를 처치하세요: %s" % world.boss.display_name
		return
	# 다음 권장 지역: 인접 맵 중 권장레벨이 플레이어 레벨대에 맞는 곳
	var best := ""; var best_score := 9999.0
	var exits: Dictionary = mm.get("exits", {})
	for d in exits.keys():
		var e = exits[d]; var to := ""; var req := ""
		if typeof(e) == TYPE_DICTIONARY: to = str(e.get("to", "")); req = str(e.get("req", ""))
		else: to = str(e)
		if to == "" or not world._req_met(req): continue
		var tm: Dictionary = GameData.MAPS.get(to, {})
		var mid_lv: float = (float(tm.get("lv", [1, 5])[0]) + float(tm.get("lv", [1, 5])[1])) * 0.5
		var score: float = absf(mid_lv - float(world.player.level))
		if score < best_score: best_score = score; best = "%s (%s 방향)" % [str(tm.get("name", to)), _dir_kr(d)]
	hint_text = ("추천 이동: " + best) if best != "" else "아르카 마을에서 시공의 틈에 도전하세요"

func _dir_kr(d: String) -> String:
	return {"N": "북", "S": "남", "E": "동", "W": "서"}.get(d, d)

# ============================================================ 그리기 유틸
func txt(s: String, pos: Vector2, size: int = 16, col: Color = Color(1, 1, 1), align: int = HORIZONTAL_ALIGNMENT_LEFT, outline: int = 0, width: float = -1.0) -> void:
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		var w: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		x = pos.x - w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		var w2: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		x = pos.x - w2
	if outline > 0:
		draw_string_outline(font, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, width if width > 0 else -1, size, outline, Color(0.04, 0.03, 0.08, 0.92))
	draw_string(font, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, width if width > 0 else -1, size, col)

func bar(rect: Rect2, ratio: float, col: Color, bg: Color = Color(0.06, 0.05, 0.1, 0.9)) -> void:
	draw_rect(rect, bg)
	var r := rect
	r.size.x = maxf(0.0, rect.size.x * clampf(ratio, 0.0, 1.0))
	if r.size.x > 0.5: draw_rect(r, col)
	draw_rect(rect.grow(0.5), Color(0.02, 0.02, 0.05, 0.95), false, 1.5)
	# 하이라이트
	if r.size.x > 2.0:
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, maxf(2.0, r.size.y * 0.3)), Color(1, 1, 1, 0.16))

func circle_btn(c: Vector2, r: float, col: Color, border: Color = Color(0.95, 0.82, 0.45), alpha: float = 0.82) -> void:
	draw_circle(c + Vector2(0, 3), r + 2.0, Color(0, 0, 0, 0.35))
	draw_circle(c, r, Color(col.r, col.g, col.b, alpha))
	draw_arc(c, r, 0, TAU, 36, border, 3.5)
	draw_arc(c, r - 4.0, PI + 0.3, TAU - 0.5, 20, Color(1, 1, 1, 0.2), 2.0)

func poly_pt(pts: Array, fill: Color, line: Color = Color(0.05, 0.04, 0.1), w: float = 2.0) -> void:
	draw_colored_polygon(PackedVector2Array(pts), fill)
	if w > 0.0:
		draw_polyline(PackedVector2Array(pts + [pts[0]]), line, w)

# ============================================================ 메인 드로우
func _draw() -> void:
	if world == null or world.player == null: return
	var p: Player = world.player
	_draw_top_left(p)
	_draw_quest_tracker(p)
	_draw_top_center(p)
	_draw_top_right(p)
	_draw_controls(p)
	_draw_toasts()
	_draw_banner()

func _draw_top_left(p: Player) -> void:
	# 프레임
	var panel := Rect2(10, 8, 400, 130)
	draw_style_box(_sb(Color(0.07, 0.08, 0.16, 0.86), Color(0.95, 0.8, 0.42, 0.9), 2, 10), panel)
	# 초상화
	var pc := Vector2(64, 64)
	draw_circle(pc, 46.0, Color(0.94, 0.82, 0.45))
	draw_circle(pc, 42.0, Color(0.12, 0.14, 0.26))
	var ptex: Texture2D = tex.get("portrait_" + p.cls)
	if ptex != null:
		draw_texture_rect(ptex, Rect2(pc - Vector2(40, 40), Vector2(80, 80)), false, Color(1, 1, 1, 1))
	draw_arc(pc, 46.0, 0, TAU, 40, Color(0.08, 0.06, 0.14), 3.0)
	# 레벨 배지
	draw_circle(Vector2(96, 96), 17.0, Color(0.9, 0.32, 0.28))
	draw_arc(Vector2(96, 96), 17.0, 0, TAU, 20, Color(1, 0.88, 0.55), 2.5)
	txt(str(p.level), Vector2(96, 102), 16, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 4)
	# 이름/직업
	txt("%s  ·  %s" % [p.data["hero"], p.data["name"]], Vector2(118, 28), 17, Color(1.0, 0.93, 0.72), HORIZONTAL_ALIGNMENT_LEFT, 4)
	if p.title != "":
		txt("[%s]" % GameData.TITLES[p.title]["name"], Vector2(398, 28), 13, Color(0.72, 0.9, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, 4)
	# HP / SP / EXP
	bar(Rect2(118, 38, 278, 20), p.hp / maxf(1.0, p.max_hp), Color(0.9, 0.22, 0.24))
	txt("%d / %d" % [int(ceil(p.hp)), int(p.max_hp)], Vector2(257, 54), 14, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 4)
	bar(Rect2(118, 62, 228, 15), p.sp / maxf(1.0, p.max_sp), Color(0.22, 0.48, 0.95))
	txt("%d / %d" % [int(p.sp), int(p.max_sp)], Vector2(232, 75), 12, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 3)
	var exp_need: int = GameData.exp_to_next(p.level)
	bar(Rect2(118, 82, 278, 8), float(p.exp) / float(maxi(1, exp_need)), Color(1.0, 0.82, 0.3))
	txt("EXP %.1f%%" % (100.0 * float(p.exp) / float(maxi(1, exp_need))), Vector2(350, 100), 11, Color(0.95, 0.9, 0.75), HORIZONTAL_ALIGNMENT_LEFT, 3)
	# 골드/ZEN
	txt("G %s" % _comma(p.gold), Vector2(118, 102), 13, Color(1.0, 0.86, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 3)
	txt("ZEN %s" % _comma(p.zen), Vector2(112, 122), 13, Color(0.82, 0.62, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 3)
	if p.stat_points > 0: txt("스탯P +%d" % p.stat_points, Vector2(212, 122), 12, Color(0.5, 1.0, 0.7), HORIZONTAL_ALIGNMENT_LEFT, 3)
	if p.skill_points > 0: txt("스킬P +%d" % p.skill_points, Vector2(296, 122), 12, Color(0.5, 0.9, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 3)
	if p.hell: txt("HELL", Vector2(398, 122), 13, Color(1.0, 0.35, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, 4)
	# 상태/버프 칩
	var chips: Array = []
	for key in p.buffs.keys():
		if p.buffs[key]["t"] > 0.0:
			var nm: String = {"att_pct": "공격↑", "def_pct": "방어↑", "normal_att_pct": "평타↑", "aspd": "공속↑", "speed": "이속↑"}.get(key, str(key))
			chips.append([nm, Color(0.45, 0.85, 1.0)])
	if p.status["stun"] > 0.0: chips.append(["기절", Color(1.0, 0.75, 0.3)])
	if p.status["shrink"] > 0.0: chips.append(["축소·스킬봉인", Color(1.0, 0.4, 0.85)])
	if p.status["slow"] > 0.0: chips.append(["둔화", Color(0.5, 0.7, 1.0)])
	if p.status["bleed"] > 0.0 or p.status["burn"] > 0.0: chips.append(["출혈/화상", Color(1.0, 0.45, 0.35)])
	if p.exp_boost_t > 0.0: chips.append(["EXP x2 %d초" % int(p.exp_boost_t), Color(0.6, 1.0, 0.6)])
	if p.drop_boost_t > 0.0: chips.append(["드랍 x2 %d초" % int(p.drop_boost_t), Color(1.0, 0.85, 0.5)])
	if p.angel_t > 0.0: chips.append(["대천사", Color(1.0, 0.95, 0.6)])
	var cx := 16.0
	for i in mini(chips.size(), 7):
		var s: String = chips[i][0]
		var w: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12.0
		draw_style_box(_sb(Color(0.08, 0.09, 0.18, 0.85), chips[i][1], 1.5, 6), Rect2(cx, 142, w, 20))
		txt(s, Vector2(cx + 6, 157), 12, chips[i][1], HORIZONTAL_ALIGNMENT_LEFT, 0)
		cx += w + 4.0

func _draw_quest_tracker(p: Player) -> void:
	if p.quest_main < 0 or p.quest_main >= GameData.QUESTS_MAIN.size(): return
	var q: Dictionary = GameData.QUESTS_MAIN[p.quest_main]
	var rw: Dictionary = q.get("rw", {})
	var cur: int = p.quest_progress(str(q["id"]))
	var need: int = int(q.get("count", 1))
	var y := 166.0
	draw_style_box(_sb(Color(0.07, 0.08, 0.16, 0.84), Color(0.45, 0.85, 1.0, 0.7), 1.5, 8), Rect2(10, y, 380, 78))
	txt("◆ " + str(q["ch"]), Vector2(22, y + 20), 12, Color(0.55, 0.9, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 3)
	var ttl: String = str(q["title"])
	if need > 1: ttl += "  (%d/%d)" % [mini(cur, need), need]
	txt(ttl, Vector2(22, y + 40), 14, Color(1.0, 0.93, 0.72), HORIZONTAL_ALIGNMENT_LEFT, 3)
	txt(str(q["desc"]), Vector2(22, y + 56), 11, Color(0.8, 0.88, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 2)
	var rtxt := "보상: %s G · EXP %s · 식별주문서 %d장" % [_comma(int(rw.get("gold", 0))), _comma(int(rw.get("exp", 0))), int(rw.get("ident", 0))]
	if rw.has("book"): rtxt += " · 조합서"
	txt(rtxt, Vector2(22, y + 72), 11, Color(0.75, 1.0, 0.82), HORIZONTAL_ALIGNMENT_LEFT, 2)

func _draw_top_center(p: Player) -> void:
	var w: float = float(L["w"])
	var mm: Dictionary = GameData.MAPS.get(world.map_id, {})
	var mname: String = str(mm.get("name", world.map_id))
	if world.map_id == "tower": mname += " %d층" % p.tower_floor
	if p.hell and world.map_id != "tower" and not world.map_id.begins_with("graveyard"): mname = "[HELL] " + mname
	var title_s := "%s  ·  Lv.%d~%d" % [mname, world.lv_min, world.lv_max]
	var b = world.boss
	var boss_alive: bool = b != null and is_instance_valid(b) and not b.dead
	var sub_s := ""
	if boss_alive: sub_s = "%s — %s  (Lv.%d)" % [b.display_name, str(b.def.get("epithet", "")), b.level]
	elif hint_text != "": sub_s = hint_text
	var tw: float = maxf(font.get_string_size(title_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, font.get_string_size(sub_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	var bw: float = clampf(tw + 56.0, 340.0, 860.0)
	var bh: float = 56.0
	if boss_alive: bh = 82.0
	if boss_alive and b.invincible_t > 0.0 and b.air_t > 0.0: bh = 106.0
	draw_style_box(_sb(Color(0.05, 0.06, 0.13, 0.74), Color(0.95, 0.82, 0.45, 0.5), 1.5, 10), Rect2(w * 0.5 - bw * 0.5, 2, bw, bh))
	txt(title_s, Vector2(w * 0.5, 26), 18, Color(1.0, 0.94, 0.78), HORIZONTAL_ALIGNMENT_CENTER, 5)
	if boss_alive:
		txt(sub_s, Vector2(w * 0.5, 52), 16, Color(1.0, 0.68, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 5)
		var br := Rect2(w * 0.5 - 250.0, 58.0, 500.0, 22.0)
		bar(br, b.hp / maxf(1.0, b.max_hp), Color(0.88, 0.16, 0.2) if b.super_buff_t <= 0.0 else Color(0.75, 0.25, 0.95))
		txt("%d / %d  (%d%%)" % [int(maxf(0, b.hp)), int(b.max_hp), int(100.0 * b.hp / b.max_hp)], Vector2(w * 0.5, 74), 14, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 4)
		if b.invincible_t > 0.0 and b.air_t > 0.0:
			txt("공중 — 무적 (장판 예고 주의!)", Vector2(w * 0.5, 98), 14, Color(1.0, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 5)
	elif hint_text != "":
		txt(hint_text, Vector2(w * 0.5, 48), 15, Color(0.72, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 5)

func _draw_top_right(p: Player) -> void:
	var labels := ["지도", "가방", "스킬", "제련", "상점", "퀘스트", "아레나", "TEST"]
	var cols := [Color(0.22, 0.42, 0.62), Color(0.5, 0.36, 0.22), Color(0.3, 0.5, 0.36), Color(0.52, 0.3, 0.3), Color(0.42, 0.3, 0.56), Color(0.2, 0.42, 0.46), Color(0.5, 0.26, 0.36), Color(0.5, 0.42, 0.16)]
	var mrects: Array = L["menu_rects"]
	for i in mrects.size():
		var r: Rect2 = mrects[i]
		draw_style_box(_sb(Color(cols[i].r, cols[i].g, cols[i].b, 0.92), Color(0.95, 0.82, 0.45), 2, 8), r)
		txt(labels[i], Vector2(r.position.x + r.size.x * 0.5, r.position.y + 28), 13 if i < 7 else 12, Color(1, 0.97, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	var sr: Rect2 = L["save_rect"]; var mr: Rect2 = L["mute_rect"]
	draw_style_box(_sb(Color(0.12, 0.14, 0.24, 0.9), Color(0.6, 0.65, 0.8, 0.7), 1.5, 6), sr)
	txt("저장", Vector2(sr.position.x + sr.size.x * 0.5, sr.position.y + 16), 12, Color(0.85, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	draw_style_box(_sb(Color(0.12, 0.14, 0.24, 0.9), Color(0.6, 0.65, 0.8, 0.7), 1.5, 6), mr)
	txt("소리끔" if muted_flag else "소리켬", Vector2(mr.position.x + mr.size.x * 0.5, mr.position.y + 16), 12, Color(0.85, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	# 미니맵
	var mmr: Rect2 = L["mini_rect"]
	draw_style_box(_sb(Color(0.05, 0.06, 0.13, 0.86), Color(0.8, 0.72, 0.45, 0.9), 2, 8), mmr)
	var mw: float = mmr.size.x - 12.0; var mh: float = mmr.size.y - 12.0
	var ox: float = mmr.position.x + 6.0; var oy: float = mmr.position.y + 6.0
	draw_rect(Rect2(ox, oy, mw, mh), Color(0.09, 0.11, 0.2, 0.9))
	# 벽 테두리
	draw_rect(Rect2(ox, oy, mw, mh), Color(0.35, 0.4, 0.55, 0.9), false, 2.0)
	for g in world.active_portals:
		var gp := Vector2(ox + g["pos"].x / GameData.WORLD_W * mw, oy + g["pos"].y / GameData.WORLD_H * mh)
		var gc: Color = Color(0.4, 0.85, 1.0) if g["open"] else Color(0.85, 0.35, 0.35)
		draw_rect(Rect2(gp.x - 4, gp.y - 4, 8, 8), gc)
	for m in world.monsters:
		if is_instance_valid(m) and not m.dead:
			draw_circle(Vector2(ox + m.position.x / GameData.WORLD_W * mw, oy + m.position.y / GameData.WORLD_H * mh), 2.4, Color(1.0, 0.4, 0.35))
	if world.boss != null and is_instance_valid(world.boss) and not world.boss.dead:
		var bp := Vector2(ox + world.boss.position.x / GameData.WORLD_W * mw, oy + world.boss.position.y / GameData.WORLD_H * mh)
		draw_circle(bp, 5.0, Color(1.0, 0.6, 0.15))
	for n in world.npcs:
		draw_circle(Vector2(ox + n["pos"].x / GameData.WORLD_W * mw, oy + n["pos"].y / GameData.WORLD_H * mh), 2.4, Color(0.5, 1.0, 0.6))
	var pp := Vector2(ox + p.position.x / GameData.WORLD_W * mw, oy + p.position.y / GameData.WORLD_H * mh)
	draw_circle(pp, 4.0, Color(1, 1, 1))
	draw_arc(pp, 6.5 + sin(time * 6.0) * 1.2, 0, TAU, 12, Color(0.4, 0.95, 1.0), 1.6)

func _draw_controls(p: Player) -> void:
	var w: float = float(L["w"]); var h: float = float(L["h"])
	# 조이스틱
	var jc: Vector2 = L["joy_c"]; var jr: float = float(L["joy_r"])
	draw_circle(jc, jr + 8.0, Color(0.06, 0.07, 0.14, 0.45))
	draw_arc(jc, jr, 0, TAU, 44, Color(0.95, 0.85, 0.55, 0.75), 3.5)
	draw_arc(jc, jr * 0.55, 0, TAU, 30, Color(0.95, 0.85, 0.55, 0.3), 2.0)
	for a in 4:
		var ang := deg_to_rad(a * 90.0)
		var tip: Vector2 = jc + Vector2.from_angle(ang) * (jr - 12.0)
		draw_circle(tip, 4.0, Color(0.95, 0.85, 0.55, 0.65))
	var kc: Vector2 = jc + knob_pos
	if joy_id == -1: kc = jc
	draw_circle(kc + Vector2(0, 4), float(L["knob_r"]), Color(0, 0, 0, 0.3))
	draw_circle(kc, float(L["knob_r"]), Color(0.82, 0.72, 0.5, 0.82 if joy_id != -1 else 0.6))
	draw_arc(kc, float(L["knob_r"]), 0, TAU, 30, Color(0.12, 0.1, 0.16, 0.9), 3.5)
	draw_circle(kc, float(L["knob_r"]) * 0.45, Color(1, 0.96, 0.85, 0.55))
	# 평타 버튼
	var ac: Vector2 = L["atk_c"]; var ar: float = float(L["atk_r"])
	circle_btn(ac, ar, Color(0.86, 0.28, 0.22), Color(1.0, 0.85, 0.4), 0.88 if atk_id == -1 else 0.98)
	# v0.3.0: 판타지 엠블럼 아이콘(교차 검) — 없으면 기존 벡터 글리프 폴백
	var iatk: Texture2D = tex.get("icon_attack")
	if iatk != null:
		var ais: float = ar * 1.56
		draw_texture_rect(iatk, Rect2(ac - Vector2(ais * 0.5, ais * 0.5 + 2.0), Vector2(ais, ais)), false, Color(1, 1, 1, 0.98 if atk_id != -1 else 0.92))
		draw_arc(ac, ar, 0, TAU, 36, Color(1.0, 0.9, 0.55, 0.95), 3.5)
	else:
		draw_line(ac + Vector2(-24, 22), ac + Vector2(26, -28), Color(0.96, 0.98, 1.0), 9.0)
		draw_line(ac + Vector2(-24, 22), ac + Vector2(26, -28), Color(0.1, 0.08, 0.14), 2.5)
		draw_line(ac + Vector2(-30, 10), ac + Vector2(-12, 28), Color(1.0, 0.82, 0.35), 7.0)
		draw_line(ac + Vector2(-36, 34), ac + Vector2(-22, 20), Color(0.45, 0.28, 0.15), 6.0)
	txt("평타", Vector2(ac.x, ac.y + 55), 14, Color(1, 0.96, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 4)
	# 스킬 슬롯 4 (라벨은 버튼 바깥 부채꼴 방향 — 인접 라벨 겹침 없음)
	var angs := [196.0, 222.0, 248.0, 274.0]
	for i in 4:
		var sc: Vector2 = L["skill_c"][i]; var sr: float = float(L["skill_r"])
		var sid: String = p.skill_slots[i]
		var sdef: Dictionary = GameData.find_skill(sid) if sid != "" else {}
		circle_btn(sc, sr, Color(0.14, 0.16, 0.3), Color(0.95, 0.82, 0.45), 0.9)
		if sdef.is_empty():
			txt("빈칸", Vector2(sc.x, sc.y + 5), 13, Color(0.6, 0.62, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 0)
		else:
			var lv: int = int(p.skill_lv.get(sid, 0))
			var locked: bool = lv <= 0
			var itex: Texture2D = tex.get(sdef.get("icon", ""))
			if itex != null:
				var ir: float = sr - 4.0
				draw_texture_rect(itex, Rect2(sc - Vector2(ir, ir), Vector2(ir * 2.0, ir * 2.0)), false, Color(1, 1, 1, 0.32 if locked else 1.0))
				draw_arc(sc, sr, 0, TAU, 32, Color(0.98, 0.86, 0.5, 0.9), 2.0)
			if locked:
				txt("Lv.%d" % int(sdef["unlock"]), Vector2(sc.x, sc.y + 5), 15, Color(1.0, 0.7, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 4)
			else:
				var cd_left: float = float(p.cooldowns.get(sid, 0.0))
				if cd_left > 0.0:
					var cd_max: float = GameData.skill_cd(sdef, lv, p.cdr)
					draw_circle(sc, sr - 4.0, Color(0.02, 0.02, 0.06, 0.66))
					txt("%.1f" % cd_left, Vector2(sc.x, sc.y + 7), 20, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 4)
					draw_arc(sc, sr - 4.0, -PI / 2, -PI / 2 + TAU * (1.0 - cd_left / maxf(cd_max, 0.1)), 28, Color(0.5, 0.95, 1.0, 0.9), 4.0)
				var spc: int = p.alg_sp(sdef, lv)
				if p.sp < float(spc):
					draw_circle(sc, sr - 4.0, Color(0.2, 0.05, 0.05, 0.45))
		txt(str(i + 1), Vector2(sc.x - sr + 8, sc.y - sr + 15), 12, Color(1.0, 0.9, 0.5), HORIZONTAL_ALIGNMENT_LEFT, 4)
		# 바깥쪽 라벨 (부채꼴 중심에서 바깥 방향)
		var dirv := Vector2.from_angle(deg_to_rad(angs[i]))
		var lpos: Vector2 = L["atk_c"] + dirv * (float(L["skill_dist"]) + sr + 26.0)
		var ltxt: String = "빈칸" if sdef.is_empty() else str(sdef["name"])
		var lw: float = font.get_string_size(ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 14.0
		draw_style_box(_sb(Color(0.05, 0.06, 0.13, 0.78), Color(0.95, 0.82, 0.45, 0.55), 1.0, 6), Rect2(lpos.x - lw * 0.5, lpos.y - 10.0, lw, 18.0))
		txt(ltxt, Vector2(lpos.x, lpos.y + 4.0), 11, Color(0.7, 0.72, 0.85) if sdef.is_empty() else Color(1.0, 0.94, 0.78), HORIZONTAL_ALIGNMENT_CENTER, 0)
	# 대시
	var dc: Vector2 = L["dash_c"]; var dr: float = float(L["dash_r"])
	var dash_ready: bool = p.dash_cd <= 0.0
	circle_btn(dc, dr, Color(0.16, 0.42, 0.55) if dash_ready else Color(0.16, 0.18, 0.24), Color(0.55, 0.95, 1.0), 0.88)
	if not dash_ready:
		draw_circle(dc, dr - 3.0, Color(0.02, 0.02, 0.06, 0.55))
		txt("%.1f" % p.dash_cd, Vector2(dc.x, dc.y + 5), 15, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 3)
	else:
		# v0.3.0: 날개 달린 장화 엠블럼 아이콘
		var idash: Texture2D = tex.get("icon_dash")
		if idash != null:
			var dis: float = dr * 1.52
			draw_texture_rect(idash, Rect2(dc - Vector2(dis * 0.5, dis * 0.5), Vector2(dis, dis)), false)
		else:
			for k in 2:
				var ox := -12.0 + k * 14.0
				poly_pt([dc + Vector2(ox - 2, -14), dc + Vector2(ox + 12, 0), dc + Vector2(ox - 2, 14)], Color(0.85, 0.98, 1.0), Color(0.1, 0.2, 0.3), 2.0)
	txt("대시(무적)", Vector2(dc.x, dc.y + dr + 14), 11, Color(0.8, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 4)
	# AUTO
	var auc: Vector2 = L["auto_c"]; var aur: float = float(L["auto_r"])
	circle_btn(auc, aur, Color(0.16, 0.52, 0.32) if world.auto_hunt else Color(0.2, 0.22, 0.34), Color(0.95, 0.82, 0.45), 0.9)
	txt("AUTO", Vector2(auc.x, auc.y + 5), 15, Color(1, 1, 1) if world.auto_hunt else Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 4)
	txt("사냥 ON" if world.auto_hunt else "사냥 OFF", Vector2(auc.x, auc.y + aur + 13), 11, Color(0.85, 1.0, 0.85) if world.auto_hunt else Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 4)
	# 물약 HP / SP
	var hpc: Vector2 = L["pot_hp_c"]; var hpr: float = float(L["pot_hp_r"])
	circle_btn(hpc, hpr, Color(0.45, 0.14, 0.18), Color(1.0, 0.6, 0.55), 0.92)
	var iht: Texture2D = tex.get("icon_potion_hp")
	if iht != null: draw_texture_rect(iht, Rect2(hpc - Vector2(hpr - 6, hpr - 6), Vector2((hpr - 6) * 2.0, (hpr - 6) * 2.0)), false)
	var hpn: int = int(p.consumables.get("potion_hp_s", 0))
	txt("x%d" % hpn, Vector2(hpc.x + hpr - 6, hpc.y + hpr - 2), 13, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 4)
	var spc2: Vector2 = L["pot_sp_c"]; var spr: float = float(L["pot_sp_r"])
	circle_btn(spc2, spr, Color(0.14, 0.24, 0.5), Color(0.6, 0.8, 1.0), 0.9)
	var ist: Texture2D = tex.get("icon_potion_sp")
	if ist != null: draw_texture_rect(ist, Rect2(spc2 - Vector2(spr - 5, spr - 5), Vector2((spr - 5) * 2.0, (spr - 5) * 2.0)), false)
	txt("x%d" % int(p.consumables.get("potion_sp_s", 0)), Vector2(spc2.x + spr - 6, spc2.y + spr - 2), 11, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 4)

func _draw_toasts() -> void:
	var w: float = float(L["w"])
	var y := 108.0
	for t in toasts:
		var k: float = clampf(float(t["t"]) / 2.8, 0.0, 1.0)
		var a: float = 1.0 if k < 0.75 else (1.0 - (k - 0.75) / 0.25)
		var s: String = str(t["text"])
		var tw: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_style_box(_sb(Color(0.05, 0.06, 0.12, 0.78 * a), Color(0.95, 0.82, 0.45, 0.7 * a), 1.5, 8), Rect2(w * 0.5 - tw * 0.5 - 14, y - 18, tw + 28, 26))
		txt(s, Vector2(w * 0.5, y), 16, Color(1, 0.97, 0.88, a), HORIZONTAL_ALIGNMENT_CENTER, 0)
		y += 30.0

func _draw_banner() -> void:
	var t: float = float(boss_banner["t"])
	if t > 2.8: return
	var w: float = float(L["w"])
	var a: float = 1.0 if t < 2.0 else (1.0 - (t - 2.0) / 0.8)
	var y := 190.0 + (1.0 - minf(1.0, t / 0.25)) * -20.0
	draw_rect(Rect2(0, y - 46, w, 96), Color(0.05, 0.02, 0.06, 0.62 * a))
	draw_rect(Rect2(0, y - 46, w, 3), Color(1.0, 0.35, 0.3, a))
	draw_rect(Rect2(0, y + 47, w, 3), Color(1.0, 0.35, 0.3, a))
	txt("BOSS  " + str(boss_banner["name"]), Vector2(w * 0.5, y + 2), 40, Color(1.0, 0.82, 0.5, a), HORIZONTAL_ALIGNMENT_CENTER, 8)
	txt(str(boss_banner["epithet"]), Vector2(w * 0.5, y + 32), 18, Color(1.0, 0.6, 0.55, a), HORIZONTAL_ALIGNMENT_CENTER, 5)

func _sb(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb

func _comma(n: int) -> String:
	var s := str(maxi(0, n))
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0: out = "," + out
	return out

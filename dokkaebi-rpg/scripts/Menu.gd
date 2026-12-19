class_name Menu
extends Control
## 통합 메뉴 모달 — 스킬 덱 / 장비·부적 / 도감(화첩) / 외형·탈것 / 상점
## 목록은 드래그=스크롤, 짧은 탭=선택 (드래그 중 오클릭 방지)

var world: World
var game = null
var tab := 0

const TAB_NAMES := ["스킬 덱", "장비·부적", "도감", "외형", "상점"]
const PANEL := Rect2(30, 24, 1220, 672)
const DRAG_THRESHOLD := 14.0
const TAP_MAX_MS := 520
const VISIBLE_ROWS := 4
const ROW_PITCH := 84.0

var tab_rects: Array = []
var close_rect := Rect2()
var deck_slot_rects: Array = []
var deck_sel := 0
var skill_card_rects: Array = []
var equip_slot_rects: Array = []
var item_row_rects: Array = []
var btn_optimize := Rect2()
var btn_sell := Rect2()
var shop_rects: Array = []
var outfit_rects: Array = []
var mount_rects: Array = []
var list_rect := Rect2()
var scroll := 0
var scroll_max := 0

var drag_active := false
var is_scrolling := false
var press_touch_index := -1
var press_pos := Vector2.ZERO
var press_time_ms := 0
var drag_dist := 0.0
var drag_last_pos := Vector2.ZERO
var drag_start_y := 0.0
var drag_start_scroll := 0.0
var press_target: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visible = false

func open(p_tab: int = 0) -> void:
	tab = clampi(p_tab, 0, TAB_NAMES.size() - 1)
	scroll = 0
	visible = true
	_reset_pointer()
	Sfx.play("click", -4.0)

func close() -> void:
	visible = false
	_reset_pointer()
	if world != null:
		world.save_game()

func _reset_pointer() -> void:
	drag_active = false
	is_scrolling = false
	press_target = {}
	press_touch_index = -1
	drag_dist = 0.0

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if world == null or world.player == null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pointer_down(event.position, -1)
			else:
				_pointer_up(event.position)
			accept_event()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll = mini(scroll_max, scroll + 1)
			accept_event()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll = maxi(0, scroll - 1)
			accept_event()
	elif event is InputEventMouseMotion:
		if drag_active and press_touch_index == -1:
			_pointer_move(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if not drag_active:
				_pointer_down(event.position, event.index)
		elif drag_active and press_touch_index == event.index:
			_pointer_up(event.position)
		accept_event()
	elif event is InputEventScreenDrag:
		if drag_active and press_touch_index == event.index:
			_pointer_move(event.position)
		accept_event()

# ---------------- 포인터: 드래그/탭 분리 ----------------

func _pointer_down(pos: Vector2, touch_index: int) -> void:
	drag_active = true
	is_scrolling = false
	press_touch_index = touch_index
	press_pos = pos
	press_time_ms = Time.get_ticks_msec()
	drag_dist = 0.0
	drag_last_pos = pos
	drag_start_y = pos.y
	drag_start_scroll = float(scroll)
	press_target = _hit_target(pos)

func _pointer_move(pos: Vector2) -> void:
	if not drag_active:
		return
	drag_dist += pos.distance_to(drag_last_pos)
	drag_last_pos = pos
	if not is_scrolling and drag_dist > DRAG_THRESHOLD:
		is_scrolling = true
		press_target = {}
	if is_scrolling and list_rect.has_point(press_pos):
		if scroll_max > 0:
			var dy: float = pos.y - drag_start_y
			var ns: int = int(round(drag_start_scroll - dy / ROW_PITCH))
			scroll = clampi(ns, 0, scroll_max)

func _pointer_up(pos: Vector2) -> void:
	if not drag_active:
		return
	drag_active = false
	press_touch_index = -1
	drag_dist += pos.distance_to(drag_last_pos)
	var held_ms: int = Time.get_ticks_msec() - press_time_ms
	var was_scrolling: bool = is_scrolling
	var target: Dictionary = press_target
	is_scrolling = false
	press_target = {}
	if was_scrolling or drag_dist > DRAG_THRESHOLD or held_ms > TAP_MAX_MS:
		return
	if target.is_empty():
		return
	if not _same_target(target, _hit_target(pos)):
		return
	_execute(target)

func _same_target(a: Dictionary, b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty():
		return false
	if str(a.get("kind", "")) != str(b.get("kind", "")):
		return false
	match str(a.get("kind", "")):
		"tab": return int(a.get("idx", -1)) == int(b.get("idx", -1))
		"deck_slot": return int(a.get("idx", -1)) == int(b.get("idx", -1))
		"skill": return str(a.get("id", "")) == str(b.get("id", ""))
		"gear_slot": return str(a.get("slot", "")) == str(b.get("slot", ""))
		"tal_slot": return int(a.get("idx", -1)) == int(b.get("idx", -1))
		"item": return int(a.get("idx", -1)) == int(b.get("idx", -1)) and str(a.get("sub", "")) == str(b.get("sub", ""))
		"outfit": return str(a.get("id", "")) == str(b.get("id", ""))
		"mount": return str(a.get("id", "")) == str(b.get("id", ""))
		"shop": return str(a.get("id", "")) == str(b.get("id", ""))
	return true

func _hit_target(pos: Vector2) -> Dictionary:
	if close_rect.has_point(pos):
		return {"kind": "close"}
	if not PANEL.has_point(pos):
		return {"kind": "outside"}
	for t in tab_rects:
		if (t["rect"] as Rect2).has_point(pos):
			return {"kind": "tab", "idx": int(t["idx"])}
	match tab:
		0:
			for r in deck_slot_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "deck_slot", "idx": int(r["idx"])}
			for r in skill_card_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "skill", "id": str(r["id"])}
		1:
			for r in equip_slot_rects:
				if (r["rect"] as Rect2).has_point(pos):
					if str(r["type"]) == "tal":
						return {"kind": "tal_slot", "idx": int(r["idx"])}
					return {"kind": "gear_slot", "slot": str(r["slot"])}
			if btn_optimize.has_point(pos):
				return {"kind": "optimize"}
			if btn_sell.has_point(pos):
				return {"kind": "sell"}
			for r in item_row_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "item", "idx": int(r["idx"]), "sub": str(r["sub"])}
		2:
			pass
		3:
			for r in outfit_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "outfit", "id": str(r["id"])}
			for r in mount_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "mount", "id": str(r["id"])}
		4:
			for r in shop_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "shop", "id": str(r["id"])}
	return {}

func _execute(t: Dictionary) -> void:
	match str(t["kind"]):
		"close", "outside":
			close()
		"tab":
			tab = int(t["idx"])
			scroll = 0
			Sfx.play("click", -4.0, 1.1)
		"deck_slot":
			deck_sel = int(t["idx"])
			Sfx.play("click", -5.0, 1.2)
		"skill":
			_deck_toggle(str(t["id"]))
		"gear_slot":
			world.unequip_gear(str(t["slot"]))
		"tal_slot":
			world.unequip_talisman(int(t["idx"]))
		"item":
			if str(t["sub"]) == "gear":
				world.equip_gear_from_inv(int(t["idx"]))
			else:
				world.equip_talisman_from_inv(int(t["idx"]))
		"optimize":
			world.optimize_equip()
		"sell":
			world.sell_all_extra()
		"outfit":
			var oid := str(t["id"])
			if world.player.outfits_owned.has(oid):
				world.player.outfit = oid
				world.player.recalc()
				Sfx.play("click", -3.0, 1.15)
				if world.hud != null:
					world.hud.toast("외형 변경: %s (능력치 변화 없음)" % GameData.OUTFITS[oid]["name"], Ui.GOLD)
				world.save_game()
			else:
				if world.hud != null:
					world.hud.toast("아직 보유하지 않은 외형입니다 — 숨은 보물상자에서 해금!", Ui.TEXT_DIM)
				Sfx.play("click", -8.0)
		"mount":
			var mid := str(t["id"])
			if world.player.mounts_owned.has(mid):
				world.player.mount = mid
				world.player.recalc()
				Sfx.play("click", -3.0, 1.0)
				if world.hud != null:
					world.hud.toast("탈것 변경: %s (능력치 변화 없음)" % GameData.MOUNTS[mid]["name"], Ui.GOLD)
				world.save_game()
			else:
				if world.hud != null:
					world.hud.toast("아직 보유하지 않은 탈것입니다 — 숨은 보물상자에서 해금!", Ui.TEXT_DIM)
				Sfx.play("click", -8.0)
		"shop":
			_buy(str(t["id"]))

func _deck_toggle(id: String) -> void:
	var p: Player = world.player
	if not p.unlocked.has(id):
		return
	if p.deck.has(id):
		var i: int = p.deck.find(id)
		p.deck[i] = ""
		Sfx.play("click", -3.0, 0.9)
		if world.hud != null:
			world.hud.toast("[%s] 장착 해제" % GameData.skill_name(id))
	else:
		var slot := -1
		for i in GameData.DECK_SIZE:
			if str(p.deck[i]) == "":
				slot = i
				break
		if slot < 0:
			slot = clampi(deck_sel, 0, GameData.DECK_SIZE - 1)
		p.deck[slot] = id
		deck_sel = (slot + 1) % GameData.DECK_SIZE
		Sfx.play("click", -2.0, 1.2)
		if world.hud != null:
			world.hud.toast("[%s] %d번 슬롯 장착!" % [GameData.skill_name(id), slot + 1], GameData.family_color(str(GameData.SKILLS[id]["fam"])))
	var fam: String = GameData.synergy_family(p.deck)
	if fam != "":
		if world.hud != null:
			world.hud.toast("계열 시너지 성립! 각성비기 [%s] 자동 활성화" % GameData.ULTIMATES[fam]["name"], Ui.GOLD)
		Sfx.play("levelup", -7.0, 1.3)
	p.recalc()
	world.save_game()

func _buy(id: String) -> void:
	var p: Player = world.player
	match id:
		"hp":
			if p.gold >= 40:
				p.gold -= 40
				p.hp_pot += 1
				Sfx.play("potion", -3.0)
				world.hud.toast("체력 물약 +1 구매 (-40 G)")
			else:
				world.hud.toast("금화가 부족합니다")
		"mp":
			if p.gold >= 40:
				p.gold -= 40
				p.mp_pot += 1
				Sfx.play("potion", -3.0, 1.1)
				world.hud.toast("마나 물약 +1 구매 (-40 G)")
			else:
				world.hud.toast("금화가 부족합니다")
		"skill":
			var locked: Array = []
			for sid in GameData.SKILLS.keys():
				if not p.unlocked.has(sid):
					locked.append(sid)
			if locked.is_empty():
				world.hud.toast("이미 모든 도술을 보유 중입니다")
				return
			if p.gold >= 300:
				p.gold -= 300
				var got: String = locked[randi() % locked.size()]
				world.unlock_skill(got)
				world.save_game()
			else:
				world.hud.toast("금화가 부족합니다 (300 G 필요)")
		"talisman":
			if p.gold >= 180:
				p.gold -= 180
				world.give_talisman(GameData.roll_talisman(maxi(p.level, 3), 0.25))
				world.save_game()
			else:
				world.hud.toast("금화가 부족합니다 (180 G 필요)")
		"dye":
			var locked_o: Array = []
			for o in GameData.OUTFIT_ORDER:
				if not p.outfits_owned.has(o):
					locked_o.append(o)
			if locked_o.is_empty():
				world.hud.toast("이미 모든 외형을 보유 중입니다")
				return
			if p.gold >= 500:
				p.gold -= 500
				var got_o: String = locked_o[randi() % locked_o.size()]
				p.outfits_owned.append(got_o)
				Sfx.play("talisman", -2.0, 1.1)
				world.hud.toast("새 외형 해금: [%s] (능력치 없음 · 순수 꾸미기)" % GameData.OUTFITS[got_o]["name"], Ui.GOLD)
				world.save_game()
			else:
				world.hud.toast("금화가 부족합니다 (500 G 필요)")

# ---------------- 그리기 ----------------

func _draw() -> void:
	if world == null or world.player == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.012, 0.66))
	Ui.panel(self, PANEL, Color(0.07, 0.058, 0.048, 0.985), Ui.GOLD, 16, 2, 8)
	var p: Player = world.player
	# 헤더
	Ui.ltext(self, Vector2(PANEL.position.x + 24, PANEL.position.y + 16), "메뉴", 28, Ui.GOLD, Ui.serif(), 3)
	# 탭
	tab_rects.clear()
	for i in TAB_NAMES.size():
		var tr := Rect2(PANEL.position.x + 120.0 + i * 150.0, PANEL.position.y + 14.0, 142.0, 44.0)
		var on: bool = i == tab
		Ui.panel(self, tr, Color(0.3, 0.2, 0.08, 0.95) if on else Color(0.13, 0.1, 0.08, 0.9), Ui.GOLD if on else Color(0.42, 0.34, 0.22), 10, 2 if on else 1, 0)
		Ui.ctext(self, tr, TAB_NAMES[i], 20, Ui.GOLD if on else Ui.TEXT_DIM, Ui.serif() if on else Ui.sans(), 2)
		tab_rects.append({"rect": tr, "idx": i})
	# 금화 표시
	Ui.rtext(self, Vector2(PANEL.end.x - 96.0, PANEL.position.y + 24.0), "%s G" % Ui.fmt(p.gold), 20, Ui.GOLD, Ui.sans(), 2)
	close_rect = Rect2(PANEL.end.x - 86.0, PANEL.position.y + 14.0, 68.0, 44.0)
	Ui.button(self, close_rect, "닫기", {"size": 17})
	draw_line(Vector2(PANEL.position.x + 16, PANEL.position.y + 70), Vector2(PANEL.end.x - 16, PANEL.position.y + 70), Color(0.75, 0.6, 0.3, 0.35), 1.5)
	# 내용
	deck_slot_rects.clear()
	skill_card_rects.clear()
	equip_slot_rects.clear()
	item_row_rects.clear()
	outfit_rects.clear()
	mount_rects.clear()
	shop_rects.clear()
	list_rect = Rect2()
	scroll_max = 0
	btn_optimize = Rect2()
	btn_sell = Rect2()
	match tab:
		0: _draw_deck(p)
		1: _draw_gear(p)
		2: _draw_codex(p)
		3: _draw_outfit(p)
		4: _draw_shop(p)

func _clip_text(pos: Vector2, text: String, max_w: float, sz: int, color: Color) -> void:
	var f: Font = Ui.sans()
	var y := pos.y + f.get_ascent(sz)
	draw_string(f, Vector2(pos.x, y), text, HORIZONTAL_ALIGNMENT_LEFT, max_w, sz, color)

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

func _tex(path: String) -> Texture2D:
	return Ui.texture(path)

func _draw_deck(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 86.0
	Ui.ltext(self, Vector2(px, py), "장착 슬롯 (5칸 · 같은 계열 3개 → 각성비기 자동 활성화)", 16, Ui.TEXT_DIM)
	var counts: Dictionary = GameData.deck_family_counts(p.deck)
	# 5슬롯
	for i in GameData.DECK_SIZE:
		var r := Rect2(px + i * 94.0, py + 26.0, 86.0, 86.0)
		var sid := str(p.deck[i])
		var sel: bool = i == deck_sel
		Ui.panel(self, r, Color(0.12, 0.1, 0.08, 0.95), Ui.GOLD if sel else Color(0.42, 0.34, 0.22), 12, 3 if sel else 2, 0)
		if sid != "" and GameData.SKILLS.has(sid):
			var sd: Dictionary = GameData.SKILLS[sid]
			var ic: Texture2D = _tex("res://assets/img/" + str(sd["icon"]))
			if ic != null:
				draw_texture_rect(ic, Rect2(r.position.x + 13.0, r.position.y + 8.0, 60.0, 60.0), false)
			draw_arc(r.position + Vector2(43, 43), 34.0, 0.0, TAU, 32, GameData.family_color(str(sd["fam"])), 3.0, true)
			Ui.ctext(self, Rect2(r.position.x - 4.0, r.position.y + 64.0, 94.0, 18.0), str(sd["name"]), 13, Ui.TEXT, Ui.sans(), 3)
		else:
			Ui.ctext(self, r, "+ 비움", 18, Color(0.55, 0.5, 0.42))
		Ui.ctext(self, Rect2(r.position.x, r.position.y + 92.0, 86.0, 16.0), "%d번" % (i + 1), 13, Ui.GOLD if sel else Ui.TEXT_DIM)
		deck_slot_rects.append({"rect": r, "idx": i})
	# 계열 현황
	var fam_y := py + 146.0
	Ui.ltext(self, Vector2(px, fam_y), "계열 시너지", 16, Ui.GOLD, Ui.serif(), 2)
	for fi in GameData.FAMILY_ORDER.size():
		var fam: String = GameData.FAMILY_ORDER[fi]
		var fd: Dictionary = GameData.FAMILIES[fam]
		var n: int = int(counts.get(fam, 0))
		var yy := fam_y + 28.0 + fi * 30.0
		var col: Color = fd["color"]
		Ui.ltext(self, Vector2(px, yy), str(fd["name"]), 17, col, Ui.serif(), 2)
		for k in 3:
			var rr := Rect2(px + 76.0 + k * 30.0, yy + 3.0, 24.0, 18.0)
			Ui.panel(self, rr, col if k < n else Color(0.16, 0.14, 0.12, 0.9), col.darkened(0.35) if k < n else Color(0.3, 0.26, 0.2), 5, 1, 0)
		Ui.ltext(self, Vector2(px + 174.0, yy + 1.0), "%d/3  %s" % [n, "각성비기 개방!" if n >= 3 else str(fd["desc"])], 14, Ui.GOLD if n >= 3 else Ui.TEXT_DIM, Ui.sans(), 2)
	# 각성비기 배너
	var ult_r := Rect2(px, fam_y + 156.0, 468.0, 104.0)
	var fam_a: String = GameData.synergy_family(p.deck)
	if fam_a != "":
		var u: Dictionary = GameData.ULTIMATES[fam_a]
		var uc: Color = u["color"]
		Ui.panel(self, ult_r, Color(uc.r * 0.18, uc.g * 0.16, uc.b * 0.14, 0.95), uc, 12, 2, 4)
		var ic2: Texture2D = _tex("res://assets/img/" + str(u["icon"]))
		if ic2 != null:
			draw_texture_rect(ic2, Rect2(ult_r.position.x + 12.0, ult_r.position.y + 16.0, 72.0, 72.0), false)
		Ui.ltext(self, Vector2(ult_r.position.x + 96.0, ult_r.position.y + 10.0), "각성비기 · %s" % str(u["name"]), 22, uc.lightened(0.25), Ui.serif(), 3)
		_clip_text(Vector2(ult_r.position.x + 96.0, ult_r.position.y + 44.0), str(u["desc"]), 358.0, 13, Ui.TEXT)
		Ui.ltext(self, Vector2(ult_r.position.x + 96.0, ult_r.position.y + 70.0), "궁극 게이지 %d%%  ·  %s 계열 3개 시너지" % [int(p.ult_gauge), str(GameData.FAMILIES[fam_a]["name"])], 13, Ui.GOLD, Ui.sans(), 2)
	else:
		Ui.panel(self, ult_r, Color(0.08, 0.07, 0.06, 0.9), Color(0.42, 0.34, 0.22), 12, 2, 0)
		Ui.ltext(self, Vector2(ult_r.position.x + 18.0, ult_r.position.y + 20.0), "각성비기 미개방", 22, Ui.TEXT_DIM, Ui.serif(), 2)
		_ltexts(ult_r.position + Vector2(18.0, 52.0), "같은 계열 스킬 3개를 장착하면 궁극기 슬롯에 자동 활성화됩니다.", 14, Ui.TEXT_DIM)
	# 현재 전투 능력치
	var st_r := Rect2(px, ult_r.end.y + 16.0, 468.0, 152.0)
	Ui.panel(self, st_r, Color(0.07, 0.06, 0.05, 0.9), Color(0.42, 0.34, 0.22), 12, 1, 0)
	Ui.ltext(self, Vector2(st_r.position.x + 16.0, st_r.position.y + 8.0), "현재 능력치 (Lv.%d · 전투력 %s)" % [p.level, Ui.fmt(int(p.power()))], 16, Ui.GOLD, Ui.serif(), 2)
	var stats_lines: Array = [
		"공격 %d      방어 %d      체력 %d" % [int(p.atk), int(p.defense), int(p.max_hp)],
		"치명타 %d%% (피해 x%.2f)   스킬 피해 +%d%%   궁극 피해 +%d%%" % [int(round(p.crit * 100.0)), p.crit_mult, int(round((p.skill_mult - 1.0) * 100.0)), int(round((p.ult_mult - 1.0) * 100.0))],
		"회피 보너스 궁극 +%d   회복량 +%d%%   이동 +%d%%   안개보 쿨 -%d%%" % [int(p.evade_bonus), int(round((p.heal_mult - 1.0) * 100.0)), int(round((p.move_mult - 1.0) * 100.0)), int(round((1.0 - p.dodge_cd_mult) * 100.0))],
		"도감(화첩) 보너스: 공격 +%d%%  체력 +%d%%  치명 +%d%%" % [GameData.codex_total_shards(p.codex) * 2, GameData.codex_total_shards(p.codex) * 2, GameData.codex_total_shards(p.codex)],
	]
	for i in stats_lines.size():
		_ltexts(Vector2(st_r.position.x + 16.0, st_r.position.y + 36.0 + i * 26.0), str(stats_lines[i]), 13, Ui.TEXT)
	# 보유 도술 목록
	var lx := px + 492.0
	var ly := py
	Ui.ltext(self, Vector2(lx, ly), "보유 도술 (%d종) — 탭하여 장착/해제 · 드래그하여 스크롤" % p.unlocked.size(), 16, Ui.TEXT_DIM)
	var list_r := Rect2(lx, ly + 26.0, PANEL.end.x - lx - 20.0, 540.0)
	list_rect = list_r
	# 정렬: 계열 순서 → 정의 순서
	var order: Array = []
	for fam in GameData.FAMILY_ORDER:
		for sid in GameData.SKILLS.keys():
			if str(GameData.SKILLS[sid]["fam"]) == fam and p.unlocked.has(sid):
				order.append(sid)
	var cols := 2
	var card_w := (list_r.size.x - 10.0) * 0.5
	var card_h := 74.0
	var pitch := 82.0
	var rows: int = int(ceil(float(order.size()) / float(cols)))
	scroll_max = maxi(0, rows - 6)
	scroll = clampi(scroll, 0, scroll_max)
	draw_rect(list_r, Color(0.045, 0.038, 0.032, 0.55))
	for ci in order.size():
		var sid2: String = order[ci]
		var row: int = int(ci / 2.0)
		var col_i: int = ci % 2
		var vi: int = row - scroll
		if vi < 0 or vi >= 6:
			continue
		var cr := Rect2(list_r.position.x + col_i * (card_w + 10.0) + 2.0, list_r.position.y + 4.0 + vi * pitch, card_w - 4.0, card_h)
		var sd2: Dictionary = GameData.SKILLS[sid2]
		var equipped: bool = p.deck.has(sid2)
		var fc: Color = GameData.family_color(str(sd2["fam"]))
		Ui.panel(self, cr, Color(0.14, 0.11, 0.08, 0.95) if not equipped else Color(fc.r * 0.2, fc.g * 0.2, fc.b * 0.2, 0.95), Ui.GOLD if equipped else Color(0.36, 0.3, 0.22), 10, 2 if equipped else 1, 0)
		var ic3: Texture2D = _tex("res://assets/img/" + str(sd2["icon"]))
		if ic3 != null:
			draw_texture_rect(ic3, Rect2(cr.position.x + 8.0, cr.position.y + 8.0, 56.0, 56.0), false)
		Ui.ltext(self, Vector2(cr.position.x + 72.0, cr.position.y + 5.0), str(sd2["name"]), 19, fc.lightened(0.25), Ui.serif(), 2)
		Ui.rtext(self, Vector2(cr.end.x - 8.0, cr.position.y + 8.0), "장착 중" if equipped else "%s" % str(GameData.FAMILIES[sd2["fam"]]["name"]), 13, Ui.GOLD if equipped else fc, Ui.sans(), 2)
		Ui.ltext(self, Vector2(cr.position.x + 72.0, cr.position.y + 29.0), "MP %d · CD %.1f초" % [int(sd2["mp"]), float(sd2["cd"])], 12, Color(0.62, 0.8, 1.0), Ui.sans(), 2)
		_clip_text(Vector2(cr.position.x + 72.0, cr.position.y + 46.0), str(sd2["desc"]), card_w - 82.0, 12, Ui.TEXT_DIM)
		skill_card_rects.append({"rect": cr, "id": sid2})
	# 스크롤바
	if scroll_max > 0:
		var sb := Rect2(list_r.end.x + 4.0, list_r.position.y + 4.0, 6.0, list_r.size.y - 8.0)
		draw_rect(sb, Color(0.12, 0.1, 0.08, 0.8))
		var frac: float = 6.0 / float(maxi(rows, 1))
		var th: float = maxf(30.0, sb.size.y * frac)
		var ty: float = sb.position.y + (sb.size.y - th) * (float(scroll) / float(maxi(scroll_max, 1)))
		draw_rect(Rect2(sb.position.x, ty, 6.0, th), Ui.GOLD_DIM)

func _ltexts(pos: Vector2, text: String, sz: int, color: Color) -> void:
	Ui.ltext(self, pos, text, sz, color, Ui.sans(), 2)

func _draw_gear(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 86.0
	Ui.ltext(self, Vector2(px, py), "장착 중 — 탭하여 해제", 16, Ui.TEXT_DIM)
	# 장비 2 + 부적 5 슬롯
	for i in GameData.GEAR_SLOTS.size():
		var slot: String = GameData.GEAR_SLOTS[i]
		var r := Rect2(px + i * 100.0, py + 26.0, 92.0, 92.0)
		var it = p.equipped.get(slot, null)
		Ui.panel(self, r, Color(0.12, 0.1, 0.08, 0.95), Ui.GOLD_DIM, 12, 2, 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(GameData.GEAR_ICONS[slot]))
		if ic != null:
			draw_texture_rect(ic, Rect2(r.position.x + 14.0, r.position.y + 6.0, 64.0, 64.0), false, Color(1, 1, 1, 1) if it != null else Color(0.4, 0.4, 0.4, 0.5))
		Ui.ctext(self, Rect2(r.position.x, r.position.y + 68.0, 92.0, 20.0), str(GameData.GEAR_SLOT_NAMES[slot]), 13, Ui.TEXT_DIM)
		if it != null:
			Ui.ctext(self, Rect2(r.position.x - 8.0, r.position.y - 20.0, 108.0, 18.0), str(it["name"]), 12, GameData.RARITY_COLORS[int(it["rarity"])], Ui.sans(), 2)
		equip_slot_rects.append({"rect": r, "type": "gear", "slot": slot})
	for i in GameData.TAL_SLOTS:
		var r2 := Rect2(px + 4 * 100.0 + 14.0 + i * 94.0, py + 26.0, 86.0, 92.0)
		var t = p.tal_eq[i]
		Ui.panel(self, r2, Color(0.1, 0.09, 0.12, 0.95), Color(0.55, 0.45, 0.75), 12, 2, 0)
		if t != null:
			var tset: Dictionary = GameData.TAL_SETS[str(t["set"])]
			var tic: Texture2D = _tex("res://assets/img/" + str(tset["icon"]))
			if tic != null:
				draw_texture_rect(tic, Rect2(r2.position.x + 10.0, r2.position.y + 6.0, 66.0, 66.0), false)
			Ui.ctext(self, Rect2(r2.position.x, r2.position.y + 68.0, 86.0, 20.0), str(tset["name"]), 12, tset["color"])
		else:
			Ui.ctext(self, r2, "부적 %d" % (i + 1), 15, Color(0.55, 0.5, 0.6))
		equip_slot_rects.append({"rect": r2, "type": "tal", "idx": i})
	# 세트 효과 요약
	var set_counts := {}
	for i in GameData.TAL_SLOTS:
		if p.tal_eq[i] != null:
			var sid: String = str(p.tal_eq[i]["set"])
			set_counts[sid] = int(set_counts.get(sid, 0)) + 1
	var sx := px + 1000.0
	var sy := py + 24.0
	Ui.ltext(self, Vector2(sx - 150.0, py), "부적 세트 효과", 16, Ui.GOLD, Ui.serif(), 2)
	var active_sets: Array = []
	for sid in GameData.TAL_SET_ORDER:
		var n: int = int(set_counts.get(sid, 0))
		if n > 0:
			active_sets.append("%s x%d" % [str(GameData.TAL_SETS[sid]["name"]), n])
	if active_sets.is_empty():
		_ltexts(Vector2(sx - 150.0, sy), "장착된 부적 없음", 13, Ui.TEXT_DIM)
	else:
		_ltexts(Vector2(sx - 150.0, sy), "  ".join(active_sets), 13, Ui.TEXT)
		var yy2 := sy + 24.0
		for sid2 in GameData.TAL_SET_ORDER:
			var n2: int = int(set_counts.get(sid2, 0))
			if n2 >= 2:
				_ltexts(Vector2(sx - 150.0, yy2), "%s 2셋: %s" % [str(GameData.TAL_SETS[sid2]["name"]), str(GameData.TAL_SETS[sid2]["set2"])], 12, GameData.TAL_SETS[sid2]["color"])
				yy2 += 20.0
			if n2 >= 3:
				_ltexts(Vector2(sx - 150.0, yy2), "     3셋: %s" % str(GameData.TAL_SETS[sid2]["set3"]), 12, Ui.GOLD)
				yy2 += 20.0
	# 버튼
	btn_optimize = Rect2(px, py + 150.0, 160.0, 44.0)
	Ui.button(self, btn_optimize, "최적 장착", {"size": 19, "primary": true})
	btn_sell = Rect2(px + 172.0, py + 150.0, 160.0, 44.0)
	Ui.button(self, btn_sell, "일괄 판매", {"size": 19})
	Ui.ltext(self, Vector2(px + 350.0, py + 162.0), "드래그 = 스크롤 · 짧게 탭 = 장착  (드래그 중에는 장착되지 않음)", 14, Ui.TEXT_DIM, Ui.sans(), 2)
	# 목록 (장비+부적)
	var items: Array = []
	for i in p.gear_inv.size():
		items.append({"sub": "gear", "idx": i, "item": p.gear_inv[i]})
	for i in p.talismans.size():
		items.append({"sub": "tal", "idx": i, "item": p.talismans[i]})
	var list_r := Rect2(px, py + 206.0, PANEL.end.x - px - 28.0, 430.0)
	list_rect = list_r
	draw_rect(list_r, Color(0.045, 0.038, 0.032, 0.55))
	var cols := 2
	var card_w := (list_r.size.x - 12.0) * 0.5
	var rows: int = int(ceil(float(items.size()) / float(cols)))
	scroll_max = maxi(0, rows - VISIBLE_ROWS)
	scroll = clampi(scroll, 0, scroll_max)
	if items.is_empty():
		Ui.ctext(self, Rect2(list_r.position.x, list_r.position.y + 150.0, list_r.size.x, 40.0), "보유한 장비·부적이 없습니다 — 요괴를 처치하거나 상점에서 획득하세요", 18, Ui.TEXT_DIM)
	for ci in items.size():
		var row: int = int(ci / 2.0)
		var vi: int = row - scroll
		if vi < 0 or vi >= VISIBLE_ROWS:
			continue
		var col_i: int = ci % 2
		var e: Dictionary = items[ci]
		var it2: Dictionary = e["item"]
		var cr := Rect2(list_r.position.x + 2.0 + col_i * (card_w + 8.0), list_r.position.y + 6.0 + vi * 92.0, card_w - 4.0, 84.0)
		var rc: Color = GameData.RARITY_COLORS[int(it2["rarity"])]
		Ui.panel(self, cr, Color(0.13, 0.11, 0.09, 0.95), rc.darkened(0.25), 10, 2, 0)
		var icon_path := "res://assets/img/" + str(GameData.GEAR_ICONS[it2["slot"]]) if e["sub"] == "gear" else "res://assets/img/" + str(GameData.TAL_SETS[it2["set"]]["icon"])
		var ic4: Texture2D = _tex(icon_path)
		if ic4 != null:
			draw_texture_rect(ic4, Rect2(cr.position.x + 8.0, cr.position.y + 10.0, 62.0, 62.0), false)
		Ui.ltext(self, Vector2(cr.position.x + 78.0, cr.position.y + 8.0), str(it2["name"]), 18, rc, Ui.serif(), 2)
		Ui.rtext(self, Vector2(cr.end.x - 10.0, cr.position.y + 12.0), str(GameData.GEAR_SLOT_NAMES[it2["slot"]]) if e["sub"] == "gear" else str(GameData.TAL_SETS[it2["set"]]["name"]), 13, Ui.TEXT_DIM)
		_ltexts(Vector2(cr.position.x + 78.0, cr.position.y + 36.0), GameData.gear_summary(it2), 14, Ui.TEXT)
		var delta_txt := ""
		if e["sub"] == "gear":
			var cur = p.equipped.get(it2["slot"], null)
			var d: float = GameData.gear_power(it2) - GameData.gear_power(cur)
			delta_txt = ("▲ 전투력 +%d" % int(round(d))) if d > 0.5 else ("▼ 전투력 %d" % int(round(d)))
		else:
			delta_txt = "탭하여 부적 장착"
		Ui.ltext(self, Vector2(cr.position.x + 78.0, cr.position.y + 58.0), delta_txt, 13, Ui.GREEN if delta_txt.begins_with("▲") else Ui.TEXT_DIM, Ui.sans(), 2)
		item_row_rects.append({"rect": cr, "idx": int(e["idx"]), "sub": str(e["sub"])})

func _draw_codex(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 86.0
	Ui.ltext(self, Vector2(px, py), "요괴 도감 [화첩] — 조각을 모을수록 영구 능력치 상승 (조각당 공격 +2% · 체력 +2% · 치명 +1%)", 16, Ui.TEXT_DIM)
	var cw := 388.0
	var ch := 236.0
	for i in GameData.CODEX_ORDER.size():
		var k: String = GameData.CODEX_ORDER[i]
		var md: Dictionary = GameData.MONSTERS[k]
		var shards: int = int(p.codex.get(k, 0))
		var col_i: int = i % 3
		var row: int = int(i / 3.0)
		var r := Rect2(px + col_i * (cw + 12.0), py + 30.0 + row * (ch + 12.0), cw, ch)
		var registered: bool = shards > 0
		Ui.panel(self, r, Color(0.11, 0.09, 0.075, 0.95) if registered else Color(0.065, 0.058, 0.05, 0.9), Ui.GOLD_DIM if registered else Color(0.3, 0.26, 0.2), 12, 2, 0)
		var tex: Texture2D = _tex("res://assets/img/" + str(md["sprite"]))
		if tex != null:
			draw_texture_rect(tex, Rect2(r.position.x + 10.0, r.position.y + 14.0, 100.0, 140.0), false, Color(1, 1, 1, 1) if registered else Color(0.55, 0.55, 0.62, 0.7))
		Ui.ltext(self, Vector2(r.position.x + 120.0, r.position.y + 10.0), str(md["name"]), 21, Ui.GOLD if registered else Ui.TEXT_DIM, Ui.serif(), 2)
		Ui.ltext(self, Vector2(r.position.x + 120.0, r.position.y + 40.0), "처치 %d회" % int(p.codex_kills.get(k, 0)), 13, Ui.TEXT_DIM)
		# 조각 표시
		for s in GameData.CODEX_MAX:
			var dot := Rect2(r.position.x + 120.0 + s * 30.0, r.position.y + 62.0, 24.0, 18.0)
			Ui.panel(self, dot, Ui.GOLD if s < shards else Color(0.16, 0.14, 0.12, 0.95), Ui.GOLD_DIM if s < shards else Color(0.3, 0.26, 0.2), 5, 1, 0)
		Ui.ltext(self, Vector2(r.position.x + 212.0, r.position.y + 61.0), "%d / %d" % [shards, GameData.CODEX_MAX], 15, Ui.GOLD if registered else Ui.TEXT_DIM)
		var desc_y := _wrap_text(Vector2(r.position.x + 120.0, r.position.y + 90.0), str(GameData.CODEX_DESC[k]), cw - 130.0, 12, Ui.TEXT if registered else Color(0.48, 0.44, 0.4), 17)
		Ui.ltext(self, Vector2(r.position.x + 10.0, r.position.y + 166.0), "보너스: 공격 +%d%% · 체력 +%d%% · 치명 +%d%%" % [shards * 2, shards * 2, shards], 13, Ui.GOLD if registered else Ui.TEXT_DIM)
		Ui.ltext(self, Vector2(r.position.x + 10.0, r.position.y + 190.0), ("등록 완료 — 영구 능력치 적용 중" if registered else "미등록 — 처치 또는 상자에서 조각 획득"), 13, Ui.GREEN if registered else Ui.TEXT_DIM)
		Ui.ltext(self, Vector2(r.position.x + 10.0, r.position.y + 212.0), "첫 처치 · 3회 · 6회 처치 시 조각 +1", 12, Color(0.6, 0.55, 0.46))
	var tot: int = GameData.codex_total_shards(p.codex)
	var sy := py + 30.0 + 2.0 * (ch + 12.0) + 8.0
	Ui.ltext(self, Vector2(px, sy), "화첩 총 조각 %d / %d  →  현재 영구 보너스: 공격 +%d%% · 체력 +%d%% · 치명타 +%d%%" % [tot, GameData.CODEX_ORDER.size() * GameData.CODEX_MAX, tot * 2, tot * 2, tot], 16, Ui.GOLD, Ui.serif(), 2)

func _draw_outfit(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 86.0
	Ui.ltext(self, Vector2(px, py), "도포 염색 — 보유한 외형을 탭해 바로 입어보세요 (능력치 영향 없음 · 순수 꾸미기)", 16, Ui.TEXT_DIM)
	for i in GameData.OUTFIT_ORDER.size():
		var oid: String = GameData.OUTFIT_ORDER[i]
		var od: Dictionary = GameData.OUTFITS[oid]
		var r := Rect2(px + i * 232.0, py + 28.0, 220.0, 236.0)
		var owned: bool = p.outfits_owned.has(oid)
		var on: bool = p.outfit == oid
		Ui.panel(self, r, Color(0.12, 0.1, 0.08, 0.95) if owned else Color(0.07, 0.06, 0.055, 0.9), Ui.GOLD if on else (Color(0.45, 0.38, 0.26) if owned else Color(0.26, 0.23, 0.19)), 12, 3 if on else 1, 0)
		# 도포 색 견본 + 미니 캐릭터
		var dye: Color = od["dye"]
		draw_rect(Rect2(r.position.x + 12.0, r.position.y + 12.0, 196.0, 140.0), Color(0.05, 0.045, 0.04, 0.9))
		var tex: Texture2D = _tex("res://assets/img/char_hero.png")
		if tex != null:
			draw_texture_rect(tex, Rect2(r.position.x + 72.0, r.position.y + 14.0, 76.0, 136.0), false, Color(dye.r, dye.g, dye.b, 1.0) if owned else Color(dye.r * 0.3, dye.g * 0.3, dye.b * 0.3, 0.5))
		Ui.ctext(self, Rect2(r.position.x, r.position.y + 158.0, 220.0, 24.0), str(od["name"]), 20, Ui.GOLD if on else (Ui.TEXT if owned else Ui.TEXT_DIM), Ui.serif(), 2)
		Ui.ctext(self, Rect2(r.position.x, r.position.y + 186.0, 220.0, 18.0), str(od["desc"]), 13, Ui.TEXT_DIM)
		Ui.ctext(self, Rect2(r.position.x, r.position.y + 208.0, 220.0, 18.0), "착용 중" if on else ("탭하여 착용" if owned else "보물상자·염색약으로 해금"), 13, Ui.GREEN if on else (Ui.GOLD if owned else Color(0.55, 0.5, 0.44)))
		outfit_rects.append({"rect": r, "id": oid})
	# 탈것
	var my := py + 290.0
	Ui.ltext(self, Vector2(px, my), "탈것 — 타고 다니는 외형 (능력치 영향 없음)", 16, Ui.TEXT_DIM)
	for i in GameData.MOUNT_ORDER.size():
		var mid: String = GameData.MOUNT_ORDER[i]
		var md2: Dictionary = GameData.MOUNTS[mid]
		var r2 := Rect2(px + i * 320.0, my + 28.0, 306.0, 214.0)
		var owned2: bool = p.mounts_owned.has(mid)
		var on2: bool = p.mount == mid
		Ui.panel(self, r2, Color(0.12, 0.1, 0.08, 0.95) if owned2 else Color(0.07, 0.06, 0.055, 0.9), Ui.GOLD if on2 else (Color(0.45, 0.38, 0.26) if owned2 else Color(0.26, 0.23, 0.19)), 12, 3 if on2 else 1, 0)
		if str(md2["sprite"]) != "":
			var mtex: Texture2D = _tex("res://assets/img/" + str(md2["sprite"]))
			if mtex != null:
				draw_texture_rect(mtex, Rect2(r2.position.x + 83.0, r2.position.y + 12.0, 140.0, 120.0), false, Color(1, 1, 1, 1) if owned2 else Color(0.25, 0.25, 0.28, 0.8))
		else:
			Ui.ctext(self, Rect2(r2.position.x, r2.position.y + 50.0, 306.0, 40.0), "— 없음 —", 24, Color(0.5, 0.46, 0.4))
		Ui.ctext(self, Rect2(r2.position.x, r2.position.y + 136.0, 306.0, 24.0), str(md2["name"]), 20, Ui.GOLD if on2 else (Ui.TEXT if owned2 else Ui.TEXT_DIM), Ui.serif(), 2)
		Ui.ctext(self, Rect2(r2.position.x, r2.position.y + 162.0, 306.0, 18.0), str(md2["desc"]), 13, Ui.TEXT_DIM)
		Ui.ctext(self, Rect2(r2.position.x, r2.position.y + 186.0, 306.0, 18.0), "탑승 중" if on2 else ("탭하여 탑승" if owned2 else "보물상자에서 해금"), 13, Ui.GREEN if on2 else (Ui.GOLD if owned2 else Color(0.55, 0.5, 0.44)))
		mount_rects.append({"rect": r2, "id": mid})

func _draw_shop(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 86.0
	Ui.ltext(self, Vector2(px, py), "행상 도령의 상점 — 금화로 도술·부적·물약·염색약을 구매합니다", 16, Ui.TEXT_DIM)
	var defs: Array = [
		{"id": "hp", "name": "체력 물약", "desc": "체력 45%를 즉시 회복", "price": 40, "icon": "loot_hp.png"},
		{"id": "mp", "name": "마나 물약", "desc": "마나 50%를 즉시 회복", "price": 40, "icon": "loot_mp.png"},
		{"id": "skill", "name": "도술서 (미보유 도술 1종 해금)", "desc": "아직 배우지 않은 도술 1종을 무작위로 습득", "price": 300, "icon": "sk_skylight.png"},
		{"id": "talisman", "name": "부적 봉투 (고급 이상)", "desc": "월토끼·연꽃·도깨비·나비·봉황 중 1종", "price": 180, "icon": "tal_dokkaebi.png"},
		{"id": "dye", "name": "외형 염색약 (미보유 외형 1종)", "desc": "능력치 없는 순수 외형을 해금", "price": 500, "icon": "icon_armor.png"},
	]
	for i in defs.size():
		var d: Dictionary = defs[i]
		var r := Rect2(px + 20.0, py + 34.0 + i * 94.0, 1130.0, 84.0)
		Ui.panel(self, r, Color(0.11, 0.09, 0.075, 0.95), Color(0.42, 0.34, 0.22), 12, 1, 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(d["icon"]))
		if ic != null:
			draw_texture_rect(ic, Rect2(r.position.x + 12.0, r.position.y + 12.0, 60.0, 60.0), false)
		Ui.ltext(self, Vector2(r.position.x + 88.0, r.position.y + 12.0), str(d["name"]), 22, Ui.GOLD, Ui.serif(), 2)
		Ui.ltext(self, Vector2(r.position.x + 88.0, r.position.y + 46.0), str(d["desc"]), 14, Ui.TEXT_DIM)
		var br := Rect2(r.end.x - 190.0, r.position.y + 16.0, 172.0, 52.0)
		Ui.button(self, br, "%s G 구매" % Ui.fmt(int(d["price"])), {"size": 19, "primary": p.gold >= int(d["price"])})
		shop_rects.append({"rect": r, "id": str(d["id"])})

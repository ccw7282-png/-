class_name Inventory
extends Control
## 가방(인벤토리) 모달 — 장착 장비 / 보유 장비 비교 / 장착 / 판매

var world: World
var game = null
var scroll := 0
var panel_rect := Rect2()
var row_rects: Array = []
var equip_slot_rects: Array = []
var btn_close := Rect2()
var btn_sell_all := Rect2()
var btn_up := Rect2()
var btn_down := Rect2()
var drag_active := false
var drag_start_y := 0.0
var drag_start_scroll := 0.0
var hint_t := 0.0
var tex_slot := {}
const VISIBLE_ROWS := 5
const ROW_H := 78.0
const ROW_GAP := 6.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for s in ["weapon", "armor", "ring"]:
		tex_slot[s] = Ui.texture(GameData.SLOT_ICONS[s])

func open() -> void:
	visible = true
	scroll = 0
	hint_t = 4.0
	Sfx.play("click", -4.0)

func close() -> void:
	visible = false
	drag_active = false

func _process(delta: float) -> void:
	if visible:
		hint_t = maxf(0.0, hint_t - delta)
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if world == null or world.player == null:
		return
	var p: Player = world.player
	var inv: Array = p.inventory
	if event is InputEventMouseButton and event.pressed:
		var pos: Vector2 = event.position
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll = maxi(0, scroll - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll = mini(maxi(0, inv.size() - VISIBLE_ROWS), scroll + 1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if btn_close.has_point(pos):
				game.close_inventory()
				Sfx.play("click", -4.0)
				accept_event()
				return
			if btn_sell_all.has_point(pos):
				world.sell_all()
				scroll = 0
				accept_event()
				return
			if btn_up.has_point(pos):
				scroll = maxi(0, scroll - 1)
				accept_event()
				return
			if btn_down.has_point(pos):
				scroll = mini(maxi(0, inv.size() - VISIBLE_ROWS), scroll + 1)
				accept_event()
				return
			for es in equip_slot_rects:
				if (es["rect"] as Rect2).has_point(pos):
					world.unequip_slot(es["slot"])
					accept_event()
					return
			for r in row_rects:
				var rr: Rect2 = r["rect"]
				if rr.has_point(pos):
					world.equip_from_inventory(int(r["idx"]))
					scroll = mini(scroll, maxi(0, world.player.inventory.size() - VISIBLE_ROWS))
					accept_event()
					return
			if not panel_rect.has_point(pos):
				game.close_inventory()
				Sfx.play("click", -6.0)
				accept_event()
				return
			# 드래그 스크롤 시작
			drag_active = true
			drag_start_y = pos.y
			drag_start_scroll = float(scroll)
	elif event is InputEventMouseButton and not event.pressed:
		drag_active = false
	elif event is InputEventMouseMotion and drag_active:
		var dy: float = event.position.y - drag_start_y
		var ns: int = int(round(drag_start_scroll - dy / (ROW_H + ROW_GAP)))
		scroll = clampi(ns, 0, maxi(0, inv.size() - VISIBLE_ROWS))
	elif event is InputEventScreenTouch:
		if event.pressed:
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = true
			mb.position = event.position
			_gui_input(mb)
		else:
			drag_active = false
		accept_event()
	elif event is InputEventScreenDrag:
		if drag_active:
			var dy2: float = event.position.y - drag_start_y
			scroll = clampi(int(round(drag_start_scroll - dy2 / (ROW_H + ROW_GAP))), 0, maxi(0, inv.size() - VISIBLE_ROWS))

func _draw() -> void:
	if world == null or world.player == null:
		return
	var p: Player = world.player
	var inv: Array = p.inventory
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.012, 0.68))
	var w: float = minf(size.x - 70.0, 1020.0)
	var h: float = minf(size.y - 54.0, 630.0)
	panel_rect = Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	var px := panel_rect.position.x
	var py := panel_rect.position.y
	Ui.panel(self, panel_rect, Color(0.065, 0.05, 0.043, 0.98), Ui.GOLD, 16, 2, 8)
	# 헤더
	Ui.ltext(self, Vector2(px + 26, py + 14), "가 방", 32, Ui.GOLD, Ui.serif(), 4)
	Ui.ltext(self, Vector2(px + 118, py + 24), "장비를 눌러 장착하고, 불필요한 장비는 판매하세요", 15, Ui.TEXT_DIM)
	Ui.rtext(self, Vector2(px + w - 26, py + 20), "보유 금화  %s G" % Ui.fmt(p.gold), 22, Ui.GOLD, Ui.sans(), 3)
	var sep_y := py + 62.0
	draw_line(Vector2(px + 20, sep_y), Vector2(px + w - 20, sep_y), Color(0.75, 0.6, 0.3, 0.35), 1.5)

	# ---- 좌측: 장착 장비 ----
	var lx := px + 24.0
	var ly := sep_y + 16.0
	Ui.ltext(self, Vector2(lx, ly), "장착 장비", 21, Ui.TEXT, Ui.sans(), 2)
	equip_slot_rects.clear()
	var slot_list := ["weapon", "armor", "ring"]
	var cy := ly + 34.0
	for slot in slot_list:
		var card := Rect2(lx, cy, 300.0, 128.0)
		Ui.panel(self, card, Color(0.10, 0.08, 0.065, 0.95), Color(0.6, 0.48, 0.25, 0.7), 10, 2)
		var it = p.equipped.get(slot, null)
		# 아이콘 박스
		var ibox := Rect2(card.position.x + 10, card.position.y + 18, 82, 82)
		Ui.panel(self, ibox, Color(0.04, 0.035, 0.03, 0.95), GameData.RARITY_COLORS[int(it["rarity"])] if it != null else Color(0.3, 0.28, 0.25), 8, 2)
		var tex: Texture2D = tex_slot.get(slot, null)
		if tex != null:
			draw_texture_rect(tex, Rect2(ibox.position.x + 6, ibox.position.y + 6, 70, 70), false, Color(1, 1, 1, 1.0 if it != null else 0.28))
		Ui.ctext(self, Rect2(card.position.x + 10, card.position.y + 100, 82, 20), GameData.SLOT_NAMES[slot], 14, Ui.TEXT_DIM)
		if it != null:
			var rc: Color = GameData.RARITY_COLORS[int(it["rarity"])]
			Ui.ltext(self, Vector2(card.position.x + 102, card.position.y + 18), "[%s] %s" % [GameData.RARITY_NAMES[int(it["rarity"])], it["name"]], 17, rc)
			Ui.ltext(self, Vector2(card.position.x + 102, card.position.y + 44), GameData.item_summary(it), 14, Ui.TEXT, Ui.sans(), 0, Color(0, 0, 0, 0))
			Ui.ltext(self, Vector2(card.position.x + 102, card.position.y + 70), "전투력 %s" % Ui.fmt(int(GameData.item_power(it))), 15, Ui.GOLD)
			Ui.ltext(self, Vector2(card.position.x + 102, card.position.y + 96), "누르면 해제", 12, Ui.TEXT_DIM)
		else:
			Ui.ltext(self, Vector2(card.position.x + 102, card.position.y + 42), "장착 없음", 18, Color(0.6, 0.56, 0.5))
			Ui.ltext(self, Vector2(card.position.x + 102, card.position.y + 72), "가방에서 장비를 선택하세요", 13, Ui.TEXT_DIM)
		equip_slot_rects.append({"rect": card, "slot": slot})
		cy += 136.0
	# 전투력
	var cp_y := py + h - 96.0
	Ui.panel(self, Rect2(lx, cp_y, 300.0, 70.0), Color(0.14, 0.09, 0.07, 0.95), Ui.GOLD_DIM, 10, 2)
	Ui.ltext(self, Vector2(lx + 14, cp_y + 6), "전투력", 17, Ui.TEXT_DIM)
	Ui.rtext(self, Vector2(lx + 286, cp_y + 2), Ui.fmt(int(p.power())), 36, Ui.GOLD, Ui.serif(), 3)
	Ui.ltext(self, Vector2(lx + 14, cp_y + 50), "장착 슬롯 누르면 해제  ·  휠/드래그 스크롤", 12, Ui.TEXT_DIM)

	# ---- 우측: 보유 장비 ----
	var rx := px + 356.0
	var rw := w - 356.0 - 24.0 - 42.0
	Ui.ltext(self, Vector2(rx, ly), "보유 장비  %d / 40" % inv.size(), 21, Ui.TEXT, Ui.sans(), 2)
	# 정렬 안내
	Ui.rtext(self, Vector2(rx + rw, ly + 5), "전투력 차이 기준  ▲ 상승 / ▼ 하락", 13, Ui.TEXT_DIM)
	row_rects.clear()
	var list_y := ly + 36.0
	var row_w := rw
	if inv.is_empty():
		var er := Rect2(rx, list_y, row_w, 96)
		Ui.panel(self, er, Color(0.09, 0.075, 0.06, 0.9), Color(0.4, 0.34, 0.24, 0.6), 10, 1)
		Ui.ctext(self, er, "가방이 비어 있습니다.  몬스터를 처치해 장비를 획득하세요!", 18, Ui.TEXT_DIM)
	else:
		scroll = clampi(scroll, 0, maxi(0, inv.size() - VISIBLE_ROWS))
		for vi in VISIBLE_ROWS:
			var idx: int = scroll + vi
			if idx >= inv.size():
				break
			var it2: Dictionary = inv[idx]
			var rr := Rect2(rx, list_y + vi * (ROW_H + ROW_GAP), row_w, ROW_H)
			_draw_item_row(rr, idx, it2, p)
		# 스크롤 표시 / 버튼
		var total_rows_h: float = VISIBLE_ROWS * (ROW_H + ROW_GAP)
		var sx := rx + row_w + 4.0
		btn_up = Rect2(sx, list_y, 30.0, 30.0)
		btn_down = Rect2(sx, list_y + total_rows_h - 34.0, 30.0, 30.0)
		if inv.size() > VISIBLE_ROWS:
			Ui.panel(self, btn_up, Color(0.14, 0.11, 0.09, 0.95), Ui.GOLD_DIM if scroll > 0 else Color(0.3, 0.27, 0.22), 6, 1)
			Ui.ctext(self, btn_up, "▲", 16, Ui.GOLD if scroll > 0 else Color(0.4, 0.38, 0.33))
			Ui.panel(self, btn_down, Color(0.14, 0.11, 0.09, 0.95), Ui.GOLD_DIM if scroll < inv.size() - VISIBLE_ROWS else Color(0.3, 0.27, 0.22), 6, 1)
			Ui.ctext(self, btn_down, "▼", 16, Ui.GOLD if scroll < inv.size() - VISIBLE_ROWS else Color(0.4, 0.38, 0.33))
			# 스크롤 트랙
			var track := Rect2(sx + 12.0, list_y + 36.0, 6.0, total_rows_h - 76.0)
			draw_rect(track, Color(0.2, 0.17, 0.13, 0.8))
			var ms: float = maxf(1.0, float(inv.size()))
			var frac: float = float(VISIBLE_ROWS) / ms
			var thumb_h: float = maxf(24.0, track.size.y * frac)
			var thumb_y: float = track.position.y + (track.size.y - thumb_h) * (float(scroll) / maxf(1.0, float(inv.size() - VISIBLE_ROWS)))
			draw_rect(Rect2(track.position.x, thumb_y, 6.0, thumb_h), Ui.GOLD_DIM)
		else:
			btn_up = Rect2()
			btn_down = Rect2()

	# ---- 하단 버튼 ----
	btn_sell_all = Rect2(px + w - 24.0 - 286.0, py + h - 62.0, 286.0, 46.0)
	var sell_total := 0
	for it3 in inv:
		sell_total += int(it3.get("price", 0))
	Ui.button(self, btn_sell_all, "일괄 판매  (+%s G)" % Ui.fmt(sell_total), {"disabled": inv.is_empty(), "size": 19, "primary": inv.size() > 0})
	btn_close = Rect2(px + w - 24.0 - 286.0 - 12.0 - 110.0, py + h - 62.0, 110.0, 46.0)
	Ui.button(self, btn_close, "닫기", {"size": 20})

func _draw_item_row(rr: Rect2, idx: int, it: Dictionary, p: Player) -> void:
	var rarity: int = int(it["rarity"])
	var rc: Color = GameData.RARITY_COLORS[rarity]
	var slot: String = it["slot"]
	var cur = p.equipped.get(slot, null)
	var cur_p: float = GameData.item_power(cur) if cur != null else 0.0
	var diff: float = GameData.item_power(it) - cur_p
	Ui.panel(self, rr, Color(0.105, 0.085, 0.07, 0.95), Color(rc.r, rc.g, rc.b, 0.55), 10, 2)
	# 아이콘
	var ibox := Rect2(rr.position.x + 8, rr.position.y + 9, 60, 60)
	Ui.panel(self, ibox, Color(0.04, 0.035, 0.03, 0.95), Color(rc.r, rc.g, rc.b, 0.8), 7, 1)
	var tex: Texture2D = tex_slot.get(slot, null)
	if tex != null:
		draw_texture_rect(tex, Rect2(ibox.position.x + 5, ibox.position.y + 5, 50, 50), false)
	# 이름
	var tx := rr.position.x + 78.0
	Ui.ltext(self, Vector2(tx, rr.position.y + 5), "[%s] %s" % [GameData.RARITY_NAMES[rarity], it["name"]], 18, rc, Ui.sans(), 2)
	Ui.ltext(self, Vector2(tx, rr.position.y + 30), "%s · %s" % [GameData.SLOT_NAMES[slot], GameData.item_summary(it)], 14, Ui.TEXT)
	# 전투력 비교
	var diff_txt := ""
	var diff_col := Ui.TEXT_DIM
	if diff > 0.5:
		diff_txt = "▲ 전투력 +%d 상승" % int(round(diff))
		diff_col = Ui.GREEN
	elif diff < -0.5:
		diff_txt = "▼ 전투력 %d 하락" % int(round(-diff))
		diff_col = Ui.RED
	else:
		diff_txt = "= 현재 장착과 동일"
		diff_col = Ui.TEXT_DIM
	Ui.ltext(self, Vector2(tx, rr.position.y + 51), diff_txt, 14, diff_col, Ui.sans(), 2)
	# 판매가
	Ui.rtext(self, Vector2(rr.end.x - 96, rr.position.y + 10), "%s G" % Ui.fmt(int(it.get("price", 0))), 13, Ui.GOLD)
	# 버튼
	var b_eq := Rect2(rr.end.x - 86.0, rr.position.y + 32.0, 76.0, 34.0)
	Ui.button(self, b_eq, "장착", {"primary": diff > 0.5, "size": 17})
	row_rects.append({"rect": rr, "idx": idx, "equip": b_eq})

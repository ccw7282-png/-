class_name Menu
extends Control
## 통합 메뉴 모달 — 스킬 덱 / 장비·부적 / 도감(화첩) / 외형·탈것 / 상점
## 목록은 드래그=스크롤, 짧은 탭=선택 (드래그 중 오클릭 방지)

var world: World
var game = null
var tab := 0

const TAB_NAMES := ["스킬 덱", "장비·부적", "도감", "외형", "상점", "문파", "대장간", "거래소", "비경", "도술", "기운", "성장", "가호", "숙제", "신기"]
const PANEL := Rect2(30, 24, 1220, 672)
const DRAG_THRESHOLD := 14.0
const TAP_MAX_MS := 520
const VISIBLE_ROWS := 3
const ROW_PITCH := 92.0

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
var hat_rects: Array = []
var weapon_rects: Array = []
var dye_rects: Array = []
var aura_rects: Array = []
var guild_deposit_rects: Array = []
var guild_withdraw_rects: Array = []
var guild_buff_rects: Array = []
var deck_preset_rects: Array = []
var potion_pct_rects: Array = []
var gear_act_rects: Dictionary = {}
var lantern_rects: Array = []
var guild_claim_rect := Rect2()
var guild_shop_rects: Array = []
var forge_rarity := 2
var forge_msg := ""
var forge_chip_rects: Array = []
var forge_btn_rects: Array = []
var market_buy_rects: Array = []
var market_sell_gear_rects: Array = []
var market_quick_rects: Array = []
var market_gear_page := 0
var market_page_prev := Rect2()
var market_page_next := Rect2()
var market_refresh_rect := Rect2()
var dn_btn_rects: Array = []
var dn_chip_rects: Array = []
var dn_mode := 0
var guild_arena_rects: Array = []
var guild_shop_chip_rects: Array = []
var guild_skill_rects: Array = []
var guild_page := 0
var skill_bt_rects: Array = []
var skill_aw_rect := Rect2()
var gi_unlock_rects: Array = []
var inner_lock_rects: Array = []
var inner_roll_rects: Array = []
var inner_all_rect := Rect2()
# ---- v0.5.0: 금전 상점 모드 · 성장 로드맵 ----
var shop_mode := 0
var shop_chip_rects: Array = []
# ---- v0.6.0: 환전소 · 제작 세트 · 가호 · 숙제 · 이면 사냥터 ----
var exchange_rects: Array = []
var forge_set := "hunt"
var forge_set_rects: Array = []
# ---- v0.8.0 전설 → 신화 승급 ----
var forge_myth_mode := false
var forge_myth_rect := Rect2()
var forge_myth_btn_rects: Array = []
var forge_myth_page := 0
var forge_myth_prev := Rect2()
var forge_myth_next := Rect2()
var guardian_rects: Array = []
var relic_rects: Array = []
var story_btn_rect := Rect2()
var daily_rects: Array = []
var weekly_rects: Array = []
var mirror_enter_rects: Array = []
var roadmap_go_rects: Array = []
var roadmap_rec_rect := Rect2()
# v0.9.0 — 도감 서브탭(화첩/장비 도감/칭호) · 프리셋 이름 편집 · 자동 타겟 우선순위
var codex_sub := 0
var codex_page := 0
var codex_chip_rects: Array = []
var codex_prev_rect := Rect2()
var codex_next_rect := Rect2()
var title_btn_rects: Array = []
var preset_name_rects: Array = []
var auto_target_rects: Array = []
var preset_name_edit: LineEdit = null
var preset_rename_target := "A"
var roadmap_rows: Array = []
var list_rect := Rect2()
var scroll := 0
var scroll_max := 0
var sel_kind := "eq_gear"
var sel_slot := "weapon"
var sel_idx := -1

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
	# v0.9.0 — 프리셋 이름 편집 입력창
	preset_name_edit = LineEdit.new()
	preset_name_edit.visible = false
	preset_name_edit.max_length = 12
	preset_name_edit.placeholder_text = "프리셋 이름 (최대 12자)"
	preset_name_edit.position = Vector2(PANEL.position.x + 420.0, PANEL.position.y + 320.0)
	preset_name_edit.size = Vector2(380.0, 48.0)
	preset_name_edit.add_theme_font_size_override("font_size", 18)
	preset_name_edit.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84))
	preset_name_edit.add_theme_color_override("font_placeholder_color", Color(0.6, 0.54, 0.44))
	preset_name_edit.add_theme_stylebox_override("normal", Ui.sb(Color(0.12, 0.1, 0.08, 0.98), Ui.GOLD, 8, 2, 0))
	preset_name_edit.add_theme_stylebox_override("focus", Ui.sb(Color(0.14, 0.11, 0.08, 0.98), Ui.GOLD, 8, 3, 0))
	preset_name_edit.text_submitted.connect(_on_preset_name_submitted)
	add_child(preset_name_edit)

func set_shop_mode(m: int) -> void:
	shop_mode = clampi(m, 0, 2)
	if visible:
		queue_redraw()

func open(p_tab: int = 0) -> void:
	tab = clampi(p_tab, 0, TAB_NAMES.size() - 1)
	scroll = 0
	dn_mode = 0
	guild_page = 0
	visible = true
	_reset_pointer()
	Sfx.play("click", -4.0)

func _on_preset_name_submitted(txt: String) -> void:
	if world != null:
		world.rename_preset(preset_rename_target, txt)
	if preset_name_edit != null:
		preset_name_edit.visible = false
		preset_name_edit.release_focus()
	queue_redraw()

func _on_preset_name_focus_exit() -> void:
	if preset_name_edit != null and preset_name_edit.visible:
		preset_name_edit.visible = false

func close() -> void:
	visible = false
	if preset_name_edit != null:
		preset_name_edit.visible = false
		preset_name_edit.release_focus()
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
		"gear_sel": return str(a.get("sub", "")) == str(b.get("sub", "")) and int(a.get("idx", -1)) == int(b.get("idx", -1)) and str(a.get("slot", "")) == str(b.get("slot", ""))
		"tal_slot": return int(a.get("idx", -1)) == int(b.get("idx", -1))
		"item": return int(a.get("idx", -1)) == int(b.get("idx", -1)) and str(a.get("sub", "")) == str(b.get("sub", ""))
		"gear_act": return str(a.get("id", "")) == str(b.get("id", ""))
		"deck_preset": return str(a.get("id", "")) == str(b.get("id", ""))
		"potion_pct": return int(a.get("pct", -1)) == int(b.get("pct", -1))
		"lantern": return int(a.get("idx", -1)) == int(b.get("idx", -1))
		"guild_buy": return str(a.get("id", "")) == str(b.get("id", ""))
		"outfit": return str(a.get("id", "")) == str(b.get("id", ""))
		"mount": return str(a.get("id", "")) == str(b.get("id", ""))
		"shop": return str(a.get("id", "")) == str(b.get("id", ""))
		"forge_chip": return int(a.get("rarity", -1)) == int(b.get("rarity", -1))
		"forge_craft": return str(a.get("id", "")) == str(b.get("id", ""))
		"forge_myth": return str(a.get("src", "")) == str(b.get("src", "")) and str(a.get("key", "")) == str(b.get("key", ""))
		"forge_myth_page": return int(a.get("dir", 0)) == int(b.get("dir", 0))
		"forge_myth_toggle": return true
		"market_buy": return str(a.get("id", "")) == str(b.get("id", ""))
		"market_sell_gear": return int(a.get("idx", -1)) == int(b.get("idx", -1))
		"market_quick": return str(a.get("id", "")) == str(b.get("id", ""))
		"market_page": return int(a.get("dir", 0)) == int(b.get("dir", 0))
		"dungeon_enter": return str(a.get("id", "")) == str(b.get("id", ""))
		"dn_chip": return int(a.get("mode", -1)) == int(b.get("mode", -1))
		"arena_enter": return str(a.get("id", "")) == str(b.get("id", ""))
		"guild_page": return int(a.get("page", -1)) == int(b.get("page", -1))
		"skill_bt": return str(a.get("id", "")) == str(b.get("id", ""))
		"gi_unlock": return int(a.get("branch", -1)) == int(b.get("branch", -1))
		"inner_lock": return int(a.get("slot", -1)) == int(b.get("slot", -1))
		"inner_roll": return int(a.get("slot", -1)) == int(b.get("slot", -1))
		"shop_chip": return int(a.get("mode", -1)) == int(b.get("mode", -1))
		"roadmap_go": return str(a.get("id", "")) == str(b.get("id", ""))
		"codex_chip": return int(a.get("idx", -1)) == int(b.get("idx", -1))
		"codex_page": return int(a.get("dir", 0)) == int(b.get("dir", 0))
		"title_eq": return str(a.get("id", "")) == str(b.get("id", ""))
		"preset_rename_open": return str(a.get("id", "")) == str(b.get("id", ""))
		"auto_target": return str(a.get("mode", "")) == str(b.get("mode", ""))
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
			for r in deck_preset_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "deck_preset", "id": str(r["id"])}
			for r in potion_pct_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "potion_pct", "pct": int(r["pct"])}
			for r in preset_name_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "preset_rename_open", "id": str(r["id"])}
			for r in auto_target_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "auto_target", "mode": str(r["mode"])}
		1:
			for r in equip_slot_rects:
				if (r["rect"] as Rect2).has_point(pos):
					if str(r["type"]) == "tal":
						return {"kind": "tal_slot", "idx": int(r["idx"])}
					return {"kind": "gear_sel", "sub": "eq", "slot": str(r["slot"]), "idx": -1}
			for r in item_row_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "gear_sel", "sub": str(r["sub"]), "idx": int(r["idx"]), "slot": ""}
			if btn_optimize.has_point(pos):
				return {"kind": "optimize"}
			if btn_sell.has_point(pos):
				return {"kind": "sell"}
			for k in gear_act_rects.keys():
				if (gear_act_rects[k] as Rect2).has_point(pos):
					return {"kind": "gear_act", "id": str(k)}
		2:
			for r in codex_chip_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "codex_chip", "idx": int(r["idx"])}
			if codex_sub == 0:
				if codex_prev_rect.has_point(pos):
					return {"kind": "codex_page", "dir": -1}
				if codex_next_rect.has_point(pos):
					return {"kind": "codex_page", "dir": 1}
			if codex_sub == 2:
				for r in title_btn_rects:
					if (r["rect"] as Rect2).has_point(pos):
						return {"kind": "title_eq", "id": str(r["id"])}
		3:
			for r in outfit_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "outfit", "id": str(r["id"])}
			for r in hat_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "hat", "id": str(r["id"])}
			for r in weapon_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "weapon", "id": str(r["id"])}
			for r in dye_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "dye", "id": str(r["id"])}
			for r in aura_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "aura", "id": str(r["id"])}
			for r in mount_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "mount", "id": str(r["id"])}
		4:
			for r in shop_chip_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "shop_chip", "mode": int(r["mode"])}
			for r in exchange_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "exchange", "coins": int(r["coins"])}
			for r in shop_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "shop", "id": str(r["id"])}
		5:
			for r in lantern_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "lantern", "idx": int(r["idx"])}
			if guild_claim_rect.has_point(pos):
				return {"kind": "weekly_claim"}
			for r in guild_shop_chip_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "guild_page", "page": int(r["page"])}
			for r in guild_shop_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "guild_buy", "id": str(r["id"])}
			for r in guild_skill_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "guild_buy", "id": str(r["id"])}
			for r in guild_arena_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "arena_enter", "id": str(r["id"])}
			for r in guild_deposit_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "guild_deposit", "id": str(r["id"])}
			for r in guild_withdraw_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "guild_withdraw", "id": str(r["id"])}
			for r in guild_buff_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "guild_buff", "idx": int(r["idx"])}
		6:
			for r in forge_chip_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "forge_chip", "rarity": int(r["rarity"])}
			for r in forge_set_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "forge_set", "id": str(r["id"])}
			for r in forge_btn_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "forge_craft", "id": str(r["id"])}
			if forge_myth_rect.has_point(pos):
				return {"kind": "forge_myth_toggle"}
			for r in forge_myth_btn_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "forge_myth", "src": str(r["src"]), "key": str(r["key"])}
			if forge_myth_prev.has_point(pos):
				return {"kind": "forge_myth_page", "dir": -1}
			if forge_myth_next.has_point(pos):
				return {"kind": "forge_myth_page", "dir": 1}
		7:
			for r in market_buy_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "market_buy", "id": str(r["id"])}
			for r in market_sell_gear_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "market_sell_gear", "idx": int(r["idx"])}
			for r in market_quick_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "market_quick", "id": str(r["id"])}
			if market_page_prev.has_point(pos):
				return {"kind": "market_page", "dir": -1}
			if market_page_next.has_point(pos):
				return {"kind": "market_page", "dir": 1}
			if market_refresh_rect.has_point(pos):
				return {"kind": "market_refresh"}
		8:
			for r in dn_chip_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "dn_chip", "mode": int(r["mode"])}
			for r in mirror_enter_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "mirror_enter", "stage": int(r["stage"])}
			for r in dn_btn_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "dungeon_enter", "id": str(r["id"])}
		9:
			if list_rect.has_point(pos):
				for r in skill_bt_rects:
					if (r["rect"] as Rect2).has_point(pos):
						return {"kind": "skill_bt", "id": str(r["id"])}
				return {}
			if skill_aw_rect.has_point(pos):
				return {"kind": "skill_aw"}
		10:
			for r in gi_unlock_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "gi_unlock", "branch": int(r["branch"])}
			for r in inner_lock_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "inner_lock", "slot": int(r["slot"])}
			for r in inner_roll_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "inner_roll", "slot": int(r["slot"])}
			if inner_all_rect.has_point(pos):
				return {"kind": "inner_all"}
		11:
			if story_btn_rect.size.x > 1.0 and story_btn_rect.has_point(pos):
				return {"kind": "story_replay"}
			if roadmap_rec_rect.has_point(pos):
				return {"kind": "roadmap_go", "id": GameData.recommended_zone(world.player.level, world.player.power())}
			for r in roadmap_go_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "roadmap_go", "id": str(r["id"])}
		12:
			for r in guardian_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "guardian_act", "act": str(r["act"]), "id": str(r["id"])}
		13:
			for r in daily_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "daily_claim", "id": str(r["id"])}
			for r in weekly_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "weekly_claim_q", "id": str(r["id"])}
		14:
			for r in relic_rects:
				if (r["rect"] as Rect2).has_point(pos):
					return {"kind": "relic_act", "id": str(r["id"])}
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
		"deck_preset":
			var pid := str(t["id"])
			if world.switch_preset(pid):
				if world.hud != null:
					world.hud._refresh_textures()
				Sfx.play("click", -3.0, 1.15 if pid == "A" else 0.88)
				if world.hud != null:
					world.hud.toast("편집 중인 도술 프리셋: %s (%s)" % [pid, "사냥 광역" if pid == "A" else "보스 단일"], Ui.GOLD)
		"potion_pct":
			world.set_potion_auto(int(t["pct"]))
		"preset_rename_open":
			var pk9: String = str(t["id"])
			preset_rename_target = pk9
			if preset_name_edit != null:
				preset_name_edit.text = str(world.player.preset_names.get(pk9, ""))
				preset_name_edit.visible = true
				preset_name_edit.grab_focus()
				preset_name_edit.select_all()
			Sfx.play("click", -4.0, 1.1)
		"auto_target":
			world.set_auto_target_mode(str(t["mode"]))
		"codex_chip":
			codex_sub = clampi(int(t["idx"]), 0, 2)
			codex_page = 0
			Sfx.play("click", -4.0, 1.1)
		"codex_page":
			codex_page = maxi(0, codex_page + int(t["dir"]))
			Sfx.play("click", -4.0, 1.1)
		"title_eq":
			world.equip_title(str(t["id"]))
		"gear_sel":
			sel_kind = "eq_gear" if str(t["sub"]) == "eq" else ("eq_tal" if str(t["sub"]) == "tal" else ("inv_gear" if str(t["sub"]) == "gear" else "inv_tal"))
			sel_slot = str(t.get("slot", ""))
			sel_idx = int(t.get("idx", -1))
			Sfx.play("click", -5.0, 1.15)
		"gear_act":
			_gear_action(str(t["id"]))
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
		"lantern":
			world.guild_train(int(t["idx"]))
		"weekly_claim":
			world.guild_claim_weekly()
		"guild_buy":
			world.guild_buy(str(t["id"]))
		"guild_deposit":
			world.guild_deposit(str(t["id"]))
		"guild_withdraw":
			world.guild_withdraw(str(t["id"]))
		"guild_buff":
			world.guild_buy_buff(int(t["idx"]))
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
		"hat":
			var hid := str(t["id"])
			if world.player.hats_owned.has(hid):
				world.player.hat = hid
				world.player._apply_look()
				Sfx.play("click", -3.0, 1.15)
				if world.hud != null:
					world.hud.toast("갓 변경: %s (능력치 변화 없음)" % GameData.HATS[hid]["name"], Ui.GOLD)
				world.save_game()
			else:
				if world.hud != null:
					world.hud.toast("아직 보유하지 않은 갓입니다 — 외형 염색약·TEST로 해금!", Ui.TEXT_DIM)
				Sfx.play("click", -8.0)
		"weapon":
			var wid := str(t["id"])
			if world.player.weapon_skins_owned.has(wid):
				world.player.weapon_skin = wid
				world.player._apply_look()
				Sfx.play("click", -3.0, 1.15)
				if world.hud != null:
					world.hud.toast("무기 외형 변경: %s (능력치 변화 없음)" % GameData.WEAPON_SKINS[wid]["name"], Ui.GOLD)
				world.save_game()
			else:
				if world.hud != null:
					world.hud.toast("아직 보유하지 않은 무기 외형입니다 — 외형 염색약·TEST로 해금!", Ui.TEXT_DIM)
				Sfx.play("click", -8.0)
		"dye":
			var dyid := str(t["id"])
			if GameData.DYES.has(dyid):
				world.player.dye = dyid
				world.player._apply_look()
				Sfx.play("click", -3.0, 1.1)
				if world.hud != null:
					world.hud.toast("염색 적용: %s (능력치 변화 없음)" % GameData.DYES[dyid]["name"], Ui.GOLD)
				world.save_game()
		"aura":
			var aid := str(t["id"])
			if world.player.auras_owned.has(aid):
				world.player.aura = aid
				world.player._apply_look()
				Sfx.play("click", -3.0, 1.15)
				if world.hud != null:
					world.hud.toast("오라 변경: %s (능력치 변화 없음)" % GameData.AURAS[aid]["name"], Ui.GOLD)
				world.save_game()
			else:
				if world.hud != null:
					world.hud.toast("아직 보유하지 않은 오라입니다 — 외형 염색약·TEST로 해금!", Ui.TEXT_DIM)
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
					world.hud.toast("아직 보유하지 않은 탈것입니다 — 보물상자·TEST로 해금!", Ui.TEXT_DIM)
				Sfx.play("click", -8.0)
		"shop_chip":
			shop_mode = clampi(int(t["mode"]), 0, 2)
			Sfx.play("click", -4.0, 1.1)
		"exchange":
			world.exchange_coin_to_gold(int(t["coins"]))
			Sfx.play("click", -5.0, 1.05)
		"forge_set":
			forge_set = str(t["id"])
			forge_myth_mode = false
			forge_msg = ""
			Sfx.play("click", -4.0, 1.1)
		"mirror_enter":
			var st_m: int = int(t["stage"])
			if world.enter_mirror(st_m):
				close()
				Sfx.play("portal", -2.0)
		"guardian_act":
			var ga: String = str(t["act"])
			var gid: String = str(t["id"])
			if ga == "unlock":
				world.guardian_unlock(gid)
			elif ga == "equip":
				if world.player.guardian_eq == gid:
					world.guardian_equip("")
				else:
					world.guardian_equip(gid)
			elif ga == "enhance":
				world.guardian_enhance(gid)
			elif ga == "awaken":
				world.guardian_awaken(gid)
		"relic_act":
			world.relic_activate(str(t["id"]))
		"story_replay":
			close()
			if game != null:
				game.show_story("replay")
		"daily_claim":
			world.claim_daily(str(t["id"]))
		"weekly_claim_q":
			world.claim_weekly(str(t["id"]))
		"roadmap_go":
			var zid_go := str(t["id"])
			if world.in_dungeon():
				if world.hud != null:
					world.hud.toast("비경에서는 구역 이동을 할 수 없습니다")
			elif GameData.ZONES.has(zid_go) and zid_go != world.zone_id:
				close()
				world.travel_to_zone(zid_go)
				Sfx.play("portal", -3.0)
		"shop":
			if shop_mode == 0:
				_buy(str(t["id"]))
			else:
				world.buy_gold_shop(str(t["id"]))
		"forge_chip":
			forge_rarity = clampi(int(t["rarity"]), 2, 4)
			forge_myth_mode = false
			forge_msg = ""
			Sfx.play("click", -4.0, 1.1)
		"forge_myth_toggle":
			forge_myth_mode = not forge_myth_mode
			forge_myth_page = 0
			forge_msg = ""
			Sfx.play("click", -4.0, 1.15)
		"forge_myth_page":
			forge_myth_page = maxi(0, forge_myth_page + int(t["dir"]))
			Sfx.play("click", -5.0, 1.1)
		"forge_myth":
			var m_src: String = str(t["src"])
			var m_key = int(str(t["key"])) if m_src == "inv" else str(t["key"])
			if world.promote_mythic(m_src, m_key):
				forge_msg = "신화 승급 완료!  [신화] %s" % str((t as Dictionary).get("name", ""))
			else:
				forge_msg = ""
		"forge_craft":
			var fbid := str(t["id"])
			var fdef: Dictionary = GameData.blueprint_def(fbid)
			if world.craft_gear(fbid, forge_set):
				forge_msg = "제작 완료!  %s — 메뉴 [장비·부적]에서 장착하세요" % str(fdef.get("name", ""))
			else:
				forge_msg = ""
		"market_buy":
			world.market_buy(str(t["id"]))
		"market_sell_gear":
			world.market_register_gear(int(t["idx"]))
		"market_quick":
			var qid := str(t["id"])
			match qid:
				"blueprint":
					var bpid: String = world.market_best_blueprint()
					if bpid != "":
						world.market_register_blueprint(bpid)
					elif world.hud != null:
						world.hud.toast("등록할 제작 도안이 없습니다", Ui.TEXT_DIM)
				"breakstone":
					world.market_register_breakstone()
				"yeongdan":
					var yt: String = world.market_best_yeongdan_tier()
					if yt != "":
						world.market_register_yeongdan(yt)
					elif world.hud != null:
						world.hud.toast("등록할 영단이 없습니다", Ui.TEXT_DIM)
		"market_page":
			market_gear_page = maxi(0, market_gear_page + int(t["dir"]))
		"market_refresh":
			world.market_refresh()
		"dn_chip":
			dn_mode = clampi(int(t["mode"]), 0, 2)
			scroll = 0
			Sfx.play("click", -4.0, 1.1)
		"arena_enter":
			var aid_ar := str(t["id"])
			close()
			if aid_ar == "arena_defense":
				if game != null and game.hud != null:
					game.hud._open_arena_modal(true)
			elif world.enter_arena(aid_ar):
				Sfx.play("portal", -2.0)
		"guild_page":
			guild_page = clampi(int(t["page"]), 0, 1)
			Sfx.play("click", -4.0, 1.1)
		"skill_bt":
			world.skill_breakthrough(str(t["id"]))
		"skill_aw":
			world.skill_awaken()
		"gi_unlock":
			world.gi_unlock(int(t["branch"]))
		"inner_lock":
			world.inner_toggle_lock(int(t["slot"]))
		"inner_roll":
			var islot: int = int(t["slot"])
			if (world.player.inner_path[islot] as Dictionary).is_empty():
				world.inner_appraise(islot)
			else:
				world.inner_reroll(islot)
		"inner_all":
			world.inner_reroll_unlocked()
		"dungeon_enter":
			if world.enter_dungeon(str(t["id"])):
				close()

func _deck_toggle(id: String) -> void:
	var p: Player = world.player
	if not p.unlocked.has(id):
		return
	var slots: int = p.deck_slots()
	if p.deck.has(id):
		var i: int = p.deck.find(id)
		p.deck[i] = ""
		Sfx.play("click", -3.0, 0.9)
		if world.hud != null:
			world.hud.toast("[%s] 장착 해제" % GameData.skill_name(id))
	else:
		var slot := -1
		for i in slots:
			if str(p.deck[i]) == "":
				slot = i
				break
		if slot < 0:
			slot = clampi(deck_sel, 0, slots - 1)
		p.deck[slot] = id
		deck_sel = (slot + 1) % slots
		Sfx.play("click", -2.0, 1.2)
		if world.hud != null:
			world.hud.toast("[%s] %d번 슬롯 장착! (프리셋 %s)" % [GameData.skill_name(id), slot + 1, p.active_preset], GameData.family_color(str(GameData.SKILLS[id]["fam"])))
	var fam: String = GameData.synergy_family(p.deck)
	if fam != "":
		if world.hud != null:
			world.hud.toast("계열 시너지 성립! 각성비기 [%s] 자동 활성화" % GameData.ULTIMATES[fam]["name"], Ui.GOLD)
		Sfx.play("levelup", -7.0, 1.3)
	p.recalc()
	p.sync_preset()
	if world.hud != null:
		world.hud._refresh_textures()
	world.save_game()

func _buy(id: String) -> void:
	var p: Player = world.player
	match id:
		"hp":
			if p.gold >= 40:
				p.gold -= 40
				p.hp_pot += 1
				Sfx.play("potion", -3.0)
				world.hud.toast("체력 물약 +1 구매 (-40 엽전)")
			else:
				world.hud.toast("엽전가 부족합니다")
		"mp":
			if p.gold >= 40:
				p.gold -= 40
				p.mp_pot += 1
				Sfx.play("potion", -3.0, 1.1)
				world.hud.toast("마나 물약 +1 구매 (-40 엽전)")
			else:
				world.hud.toast("엽전가 부족합니다")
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
				world.hud.toast("엽전가 부족합니다 (300 엽전 필요)")
		"talisman":
			if p.gold >= 180:
				p.gold -= 180
				world.give_talisman(GameData.roll_talisman(maxi(p.level, 3), 0.25))
				world.save_game()
			else:
				world.hud.toast("엽전가 부족합니다 (180 엽전 필요)")
		"relic":
			if p.gold >= 600:
				p.gold -= 600
				p.relic_shards += 2
				Sfx.play("talisman", -2.0, 1.1)
				world.hud.toast("신기 조각 +2 구매 (-600 엽전) — 보유 %d" % p.relic_shards, Ui.GOLD)
				world.save_game()
			else:
				world.hud.toast("엽전가 부족합니다 (600 엽전 필요)")
		"dye":
			var locked_o: Array = []
			for o in GameData.OUTFIT_ORDER:
				if not p.outfits_owned.has(o):
					locked_o.append(["outfit", o])
			for hh in GameData.HAT_ORDER:
				if hh != "none" and not p.hats_owned.has(hh):
					locked_o.append(["hat", hh])
			for ww in GameData.WEAPON_SKIN_ORDER:
				if ww != "none" and not p.weapon_skins_owned.has(ww):
					locked_o.append(["weapon", ww])
			for aa in GameData.AURA_ORDER:
				if aa != "none" and not p.auras_owned.has(aa):
					locked_o.append(["aura", aa])
			if locked_o.is_empty():
				world.hud.toast("이미 모든 외형을 보유 중입니다")
				return
			if p.gold >= 500:
				p.gold -= 500
				var pick: Array = locked_o[randi() % locked_o.size()]
				var pkind: String = str(pick[0])
				var pid2: String = str(pick[1])
				var got_name := ""
				match pkind:
					"outfit":
						p.outfits_owned.append(pid2); got_name = str(GameData.OUTFITS[pid2]["name"])
					"hat":
						p.hats_owned.append(pid2); got_name = str(GameData.HATS[pid2]["name"])
					"weapon":
						p.weapon_skins_owned.append(pid2); got_name = str(GameData.WEAPON_SKINS[pid2]["name"])
					"aura":
						p.auras_owned.append(pid2); got_name = str(GameData.AURAS[pid2]["name"])
				Sfx.play("talisman", -2.0, 1.1)
				world.hud.toast("새 외형 해금: [%s] (능력치 없음 · 순수 꾸미기)" % got_name, Ui.GOLD)
				world.save_game()
			else:
				world.hud.toast("엽전가 부족합니다 (500 엽전 필요)")

# ---------------- 그리기 ----------------

func _draw() -> void:
	if world == null or world.player == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.012, 0.66))
	Ui.panel(self, PANEL, Color(0.07, 0.058, 0.048, 0.985), Ui.GOLD, 16, 2, 8)
	var p: Player = world.player
	# 헤더
	Ui.ltext(self, Vector2(PANEL.position.x + 16, PANEL.position.y + 18), "메뉴", 24, Ui.GOLD, Ui.serif(), 3)
	# 탭 (v1.0.0 — 15탭: 신기 추가. 탭·재화·닫기 버튼 영역 분리로 겹침 없음)
	tab_rects.clear()
	var tab_pitch := 49.0
	var tab_w := 46.5
	for i in TAB_NAMES.size():
		var tr := Rect2(PANEL.position.x + 74.0 + i * tab_pitch, PANEL.position.y + 16.0, tab_w, 42.0)
		var on: bool = i == tab
		Ui.panel(self, tr, Color(0.3, 0.2, 0.08, 0.95) if on else Color(0.13, 0.1, 0.08, 0.9), Ui.GOLD if on else Color(0.42, 0.34, 0.22), 9, 2 if on else 1, 0)
		Ui.ctext(self, tr, TAB_NAMES[i], 10 if TAB_NAMES[i].length() <= 4 else 8, Ui.GOLD if on else Ui.TEXT_DIM, Ui.serif() if on else Ui.sans(), 1)
		tab_rects.append({"rect": tr, "idx": i})
	# 재화 표시: 탭 영역(끝 ~836px)과 닫기 버튼(1144px~) 사이 안전 영역에 우측 정렬
	Ui.rtext(self, Vector2(PANEL.end.x - 100.0, PANEL.position.y + 6.0), "엽전 %s · 금전 %d · 증표 %d" % [Ui.fmt(p.gold), p.gold_coin, p.sect_tokens], 11, Ui.GOLD, Ui.sans(), 2)
	Ui.rtext(self, Vector2(PANEL.end.x - 100.0, PANEL.position.y + 28.0), "강화 %d · 돌파 %d · 조각 %d · 기운석 %d · 신기 %d" % [p.stones, p.break_stones, p.skill_shards, p.gi_stones, p.relic_shards], 11, Color(0.9, 0.82, 0.68), Ui.sans(), 2)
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
	hat_rects.clear()
	weapon_rects.clear()
	dye_rects.clear()
	aura_rects.clear()
	guild_deposit_rects.clear()
	guild_withdraw_rects.clear()
	guild_buff_rects.clear()
	shop_rects.clear()
	deck_preset_rects.clear()
	potion_pct_rects.clear()
	gear_act_rects.clear()
	lantern_rects.clear()
	guild_shop_rects.clear()
	guild_claim_rect = Rect2()
	forge_chip_rects.clear()
	forge_btn_rects.clear()
	forge_myth_btn_rects.clear()
	forge_myth_rect = Rect2()
	forge_myth_prev = Rect2()
	forge_myth_next = Rect2()
	market_buy_rects.clear()
	market_sell_gear_rects.clear()
	market_quick_rects.clear()
	market_page_prev = Rect2()
	market_page_next = Rect2()
	market_refresh_rect = Rect2()
	dn_btn_rects.clear()
	dn_chip_rects.clear()
	guild_arena_rects.clear()
	guild_shop_chip_rects.clear()
	guild_skill_rects.clear()
	skill_bt_rects.clear()
	skill_aw_rect = Rect2()
	gi_unlock_rects.clear()
	inner_lock_rects.clear()
	inner_roll_rects.clear()
	inner_all_rect = Rect2()
	shop_chip_rects.clear()
	roadmap_go_rects.clear()
	roadmap_rec_rect = Rect2()
	roadmap_rows.clear()
	codex_chip_rects.clear()
	codex_prev_rect = Rect2()
	codex_next_rect = Rect2()
	title_btn_rects.clear()
	preset_name_rects.clear()
	auto_target_rects.clear()
	exchange_rects.clear()
	forge_set_rects.clear()
	guardian_rects.clear()
	relic_rects.clear()
	story_btn_rect = Rect2()
	daily_rects.clear()
	weekly_rects.clear()
	mirror_enter_rects.clear()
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
		5: _draw_guild(p)
		6: _draw_forge(p)
		7: _draw_market(p)
		8: _draw_dungeon_tab(p)
		9: _draw_skill_tab(p)
		10: _draw_gi_tab(p)
		11: _draw_roadmap(p)
		12: _draw_guardian(p)
		13: _draw_quest_tab(p)
		14: _draw_relic(p)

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

## v1.0.0 — 공백 단위 토큰 줄바꿈 (숫자·퍼센트가 중간에서 끊기지 않도록)
func _wrap_tokens(pos: Vector2, text: String, max_w: float, sz: int, color: Color, line_h: int = 14) -> float:
	var f: Font = Ui.sans()
	var y := pos.y
	var cur := ""
	for tok in text.split(" "):
		var trial: String = tok if cur == "" else cur + " " + tok
		if f.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w and cur != "":
			draw_string(f, Vector2(pos.x, y + f.get_ascent(sz)), cur, HORIZONTAL_ALIGNMENT_LEFT, max_w, sz, color)
			y += line_h
			cur = tok
		else:
			cur = trial
	if cur != "":
		draw_string(f, Vector2(pos.x, y + f.get_ascent(sz)), cur, HORIZONTAL_ALIGNMENT_LEFT, max_w, sz, color)
		y += line_h
	return y

func _tex(path: String) -> Texture2D:
	return Ui.texture(path)

func _draw_deck(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 86.0
	var slots: int = p.deck_slots()
	Ui.ltext(self, Vector2(px, py), "장착 슬롯 (%d칸 · 같은 계열 3개 → 각성비기 자동 활성화)" % slots, 16, Ui.TEXT_DIM)
	var counts: Dictionary = GameData.deck_family_counts(p.deck)
	# 슬롯 (기본 5칸 + 문파 통찰 석등 Lv.5 해금 1칸)
	for i in slots:
		var r := Rect2(px + i * 78.0, py + 24.0, 70.0, 70.0)
		var sid := str(p.deck[i]) if i < p.deck.size() else ""
		var sel: bool = i == deck_sel
		Ui.panel(self, r, Color(0.12, 0.1, 0.08, 0.95), Ui.GOLD if sel else Color(0.42, 0.34, 0.22), 12, 3 if sel else 2, 0)
		if sid != "" and GameData.SKILLS.has(sid):
			var sd: Dictionary = GameData.SKILLS[sid]
			var ic: Texture2D = _tex("res://assets/img/" + str(sd["icon"]))
			if ic != null:
				draw_texture_rect(ic, Rect2(r.position.x + 12.0, r.position.y + 7.0, 46.0, 46.0), false)
			draw_arc(r.position + Vector2(35, 30), 27.0, 0.0, TAU, 32, GameData.family_color(str(sd["fam"])), 3.0, true)
			Ui.ctext(self, Rect2(r.position.x - 5.0, r.position.y + 50.0, 80.0, 16.0), str(sd["name"]), 11, Ui.TEXT, Ui.sans(), 2)
		else:
			Ui.ctext(self, r, "+ 비움", 15, Color(0.55, 0.5, 0.42))
		Ui.ctext(self, Rect2(r.position.x, r.position.y + 72.0, 70.0, 14.0), "%d번" % (i + 1), 12, Ui.GOLD if sel else Ui.TEXT_DIM, Ui.sans(), 1)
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
	# v0.9.0 — 프리셋 A/B (이름 표시 · 활성 프리셋 스킬 편집) + 이름 편집 + 물약 자동
	Ui.ltext(self, Vector2(lx, ly + 8.0), "프리셋", 14, Ui.TEXT_DIM)
	var prx := lx + 48.0
	for pk in ["A", "B"]:
		var pr := Rect2(prx, ly, 118.0, 36.0)
		var on: bool = p.active_preset == pk
		Ui.panel(self, pr, Color(0.34, 0.22, 0.08, 0.95) if on else Color(0.11, 0.09, 0.075, 0.9), Ui.GOLD if on else Color(0.42, 0.34, 0.22), 9, 2 if on else 1, 0)
		var pnm9: String = str(p.preset_names.get(pk, "사냥 광역" if pk == "A" else "보스 단일"))
		Ui.ctext(self, pr, "%s · %s" % [pk, pnm9.substr(0, 8)], 12, Ui.GOLD if on else Ui.TEXT_DIM, Ui.sans(), 2)
		deck_preset_rects.append({"rect": pr, "id": pk})
		prx += 122.0
	Ui.button(self, Rect2(prx, ly + 2.0, 84.0, 32.0), "이름 편집", {"size": 12})
	preset_name_rects.append({"rect": Rect2(prx, ly + 2.0, 84.0, 32.0), "id": p.active_preset})
	prx += 92.0
	Ui.ltext(self, Vector2(prx, ly + 8.0), "물약 자동", 13, Ui.TEXT_DIM)
	prx += 62.0
	for pct in [0, 30, 50, 70]:
		var pr2 := Rect2(prx, ly, 44.0, 36.0)
		var on2: bool = p.potion_auto_pct == pct
		Ui.panel(self, pr2, Color(0.30, 0.10, 0.09, 0.95) if on2 else Color(0.11, 0.09, 0.075, 0.9), Color(0.95, 0.5, 0.45) if on2 else Color(0.42, 0.34, 0.22), 8, 2 if on2 else 1, 0)
		Ui.ctext(self, pr2, "끄기" if pct == 0 else "%d%%" % pct, 12, Ui.TEXT if on2 else Ui.TEXT_DIM, Ui.sans(), 1)
		potion_pct_rects.append({"rect": pr2, "pct": pct})
		prx += 46.0
	ly += 42.0
	# v0.9.0 — 자동 사냥 타겟 우선순위 (보스 우선 / 정예 우선 / 가까운 적)
	Ui.ltext(self, Vector2(lx, ly + 6.0), "자동 타겟", 13, Ui.TEXT_DIM)
	var tx9 := lx + 70.0
	for mt9 in [["nearest", "가까운 적"], ["elite", "정예 우선"], ["boss", "보스 우선"]]:
		var on9: bool = p.auto_target_mode == str(mt9[0])
		var tr9 := Rect2(tx9, ly, 92.0, 32.0)
		Ui.panel(self, tr9, Color(0.12, 0.26, 0.16, 0.95) if on9 else Color(0.11, 0.09, 0.075, 0.9), Color(0.55, 0.95, 0.62) if on9 else Color(0.42, 0.34, 0.22), 8, 2 if on9 else 1, 0)
		Ui.ctext(self, tr9, str(mt9[1]), 13, Color(0.85, 1.0, 0.88) if on9 else Ui.TEXT_DIM, Ui.sans(), 1)
		auto_target_rects.append({"rect": tr9, "mode": str(mt9[0])})
		tx9 += 96.0
	Ui.ltext(self, Vector2(tx9 + 4.0, ly + 8.0), "자동사냥이 우선 추적", 11, Ui.TEXT_DIM)
	ly += 40.0
	Ui.ltext(self, Vector2(lx, ly), "보유 도술 (%d종) — 탭하여 현재 프리셋 스킬 편집 · 드래그 스크롤" % p.unlocked.size(), 14, Ui.TEXT_DIM)
	var list_r := Rect2(lx, ly + 24.0, PANEL.end.x - lx - 20.0, maxf(300.0, PANEL.end.y - 16.0 - (ly + 24.0)))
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
	scroll_max = maxi(0, rows - 5)
	scroll = clampi(scroll, 0, scroll_max)
	draw_rect(list_r, Color(0.045, 0.038, 0.032, 0.55))
	for ci in order.size():
		var sid2: String = order[ci]
		var row: int = int(ci / 2.0)
		var col_i: int = ci % 2
		var vi: int = row - scroll
		if vi < 0 or vi >= 5:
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
		Ui.ltext(self, Vector2(cr.position.x + 72.0, cr.position.y + 29.0), "MP %d · CD %.1f초%s" % [int(sd2["mp"]), float(sd2["cd"]), (" · 돌파 %d" % p.skill_bt_level(sid2)) if p.skill_bt_level(sid2) > 0 else ""], 12, Color(0.62, 0.8, 1.0), Ui.sans(), 2)
		_clip_text(Vector2(cr.position.x + 72.0, cr.position.y + 46.0), str(sd2["desc"]), card_w - 82.0, 12, Ui.TEXT_DIM)
		skill_card_rects.append({"rect": cr, "id": sid2})
	# 스크롤바
	if scroll_max > 0:
		var sb := Rect2(list_r.end.x + 4.0, list_r.position.y + 4.0, 6.0, list_r.size.y - 8.0)
		draw_rect(sb, Color(0.12, 0.1, 0.08, 0.8))
		var frac: float = 5.0 / float(maxi(rows, 1))
		var th: float = maxf(30.0, sb.size.y * frac)
		var ty: float = sb.position.y + (sb.size.y - th) * (float(scroll) / float(maxi(scroll_max, 1)))
		draw_rect(Rect2(sb.position.x, ty, 6.0, th), Ui.GOLD_DIM)
	# v0.9.0 — 프리셋 이름 편집 오버레이 (목록 위에 표시)
	if preset_name_edit != null and preset_name_edit.visible:
		var er9 := Rect2(PANEL.position.x + 380.0, PANEL.position.y + 270.0, 460.0, 150.0)
		Ui.panel(self, er9, Color(0.08, 0.065, 0.05, 0.99), Ui.GOLD, 12, 2, 8)
		Ui.ctext(self, Rect2(er9.position.x, er9.position.y + 8.0, er9.size.x, 26.0), "프리셋 %s 이름 편집" % preset_rename_target, 19, Ui.GOLD, Ui.serif(), 2)
		Ui.ctext(self, Rect2(er9.position.x, er9.position.y + 112.0, er9.size.x, 22.0), "입력 후 Enter 저장 · 최대 12자 · 빈 이름은 기본값", 12, Ui.TEXT_DIM)
		Ui.ctext(self, Rect2(er9.position.x, er9.position.y + 130.0, er9.size.x, 16.0), "예: 사냥 광역 · 보스 단일 · 심연 폭딜 · 정예 사냥", 10, Color(0.55, 0.5, 0.43))

func _ltexts(pos: Vector2, text: String, sz: int, color: Color) -> void:
	Ui.ltext(self, pos, text, sz, color, Ui.sans(), 2)

func _selected_item(p: Player):
	match sel_kind:
		"eq_gear":
			return p.equipped.get(sel_slot, null)
		"eq_tal":
			if sel_idx >= 0 and sel_idx < GameData.TAL_SLOTS:
				return p.tal_eq[sel_idx]
		"inv_gear":
			if sel_idx >= 0 and sel_idx < p.gear_inv.size():
				return p.gear_inv[sel_idx]
		"inv_tal":
			if sel_idx >= 0 and sel_idx < p.talismans.size():
				return p.talismans[sel_idx]
	return null

func _select_default(p: Player) -> void:
	for sl in GameData.GEAR_SLOTS:
		if p.equipped.get(sl, null) != null:
			sel_kind = "eq_gear"
			sel_slot = str(sl)
			sel_idx = -1
			return
	if p.gear_inv.size() > 0:
		sel_kind = "inv_gear"
		sel_idx = 0
		sel_slot = ""
		return
	if p.talismans.size() > 0:
		sel_kind = "inv_tal"
		sel_idx = 0
		sel_slot = ""
		return
	sel_kind = "eq_gear"
	sel_slot = "weapon"
	sel_idx = -1

func _ensure_selection(p: Player) -> void:
	var it = _selected_item(p)
	if it == null or not (it is Dictionary) or (it as Dictionary).is_empty():
		_select_default(p)

func _tal_summary(t: Dictionary) -> String:
	var parts: Array = []
	if int(t.get("atk", 0)) > 0: parts.append("공격 +%d" % int(t["atk"]))
	if int(t.get("def", 0)) > 0: parts.append("방어 +%d" % int(t["def"]))
	if int(t.get("hp", 0)) > 0: parts.append("체력 +%d" % int(t["hp"]))
	if float(t.get("crit", 0.0)) > 0.0: parts.append("치명 +%d%%" % int(round(float(t["crit"]) * 100.0)))
	return "  ".join(parts)

func _gear_action(id: String) -> void:
	var p: Player = world.player
	var it = _selected_item(p)
	if it == null or not (it is Dictionary) or (it as Dictionary).is_empty():
		return
	match id:
		"equip":
			if sel_kind == "inv_gear":
				var slot: String = str(it["slot"])
				world.equip_gear_from_inv(sel_idx)
				sel_kind = "eq_gear"
				sel_slot = slot
				sel_idx = -1
			elif sel_kind == "eq_gear":
				var had: bool = p.equipped.get(sel_slot, null) != null
				world.unequip_gear(sel_slot)
				if had and p.gear_inv.size() > 0:
					sel_kind = "inv_gear"
					sel_idx = p.gear_inv.size() - 1
					sel_slot = ""
				else:
					_select_default(p)
			elif sel_kind == "inv_tal":
				world.equip_talisman_from_inv(sel_idx)
				_select_default(p)
			elif sel_kind == "eq_tal":
				world.unequip_talisman(sel_idx)
				_select_default(p)
			world.save_game()
		"enhance":
			world.enhance_gear(it)
		"enhance10":
			world.enhance_gear_batch(it, 10)
		"enhance_auto":
			world.auto_enhance_gear(it)
		"open":
			world.open_gear(it)
		"breakthrough":
			world.breakthrough_gear(it)
		"awaken":
			if world.awaken_gear(it) and sel_kind == "inv_gear":
				for i in p.gear_inv.size():
					if is_same(p.gear_inv[i], it):
						sel_idx = i
						break
				_ensure_selection(p)
		"dismantle":
			if world.dismantle_gear(it):
				_select_default(p)

func _draw_gear_btn(rect: Rect2, title: String, sub: String, on: bool, primary: bool = false) -> void:
	var bg: Color = Color(0.58, 0.13, 0.10, 0.96) if (on and primary) else (Color(0.14, 0.11, 0.09, 0.95) if on else Color(0.1, 0.09, 0.08, 0.8))
	var bd: Color = Ui.GOLD if on else Color(0.32, 0.29, 0.25)
	Ui.panel(self, rect, bg, bd, 10, 2, 2)
	Ui.ctext(self, Rect2(rect.position.x, rect.position.y + 4.0, rect.size.x, 22.0), title, 15, Ui.GOLD if (on and primary) else (Ui.TEXT if on else Color(0.5, 0.47, 0.43)), Ui.serif(), 1)
	Ui.ctext(self, Rect2(rect.position.x, rect.position.y + 25.0, rect.size.x, 18.0), sub, 11, Color(0.9, 0.82, 0.66) if on else Color(0.45, 0.42, 0.38), Ui.sans(), 1)

func _draw_gear(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	_ensure_selection(p)
	Ui.ltext(self, Vector2(px, py), "장착 중 — 부위/목록을 탭해 선택 → 강화·개방·돌파·각성·분해 (수치는 최종 적용값)", 14, Ui.TEXT_DIM)
	btn_optimize = Rect2(PANEL.end.x - 28.0 - 150.0 - 8.0 - 150.0, py - 2.0, 150.0, 32.0)
	Ui.button(self, btn_optimize, "최적 장착", {"size": 16, "primary": true})
	btn_sell = Rect2(PANEL.end.x - 28.0 - 150.0, py - 2.0, 150.0, 32.0)
	Ui.button(self, btn_sell, "일괄 판매", {"size": 16})
	# ---- 장착 슬롯: 장비 6부위 + 부적 5칸 ----
	var eq_y := py + 38.0
	for i in GameData.GEAR_SLOTS.size():
		var slot: String = GameData.GEAR_SLOTS[i]
		var r := Rect2(px + i * 86.0, eq_y, 80.0, 80.0)
		var it_e = p.equipped.get(slot, null)
		var on: bool = sel_kind == "eq_gear" and sel_slot == slot
		Ui.panel(self, r, Color(0.14, 0.115, 0.09, 0.96) if on else Color(0.12, 0.1, 0.08, 0.95), Ui.GOLD if on else Color(0.45, 0.37, 0.24), 12, 3 if on else 2, 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(GameData.GEAR_ICONS[slot]))
		if ic != null:
			draw_texture_rect(ic, Rect2(r.position.x + 15.0, r.position.y + 10.0, 50.0, 50.0), false, Color(1, 1, 1, 1) if it_e != null else Color(0.4, 0.4, 0.4, 0.42))
		Ui.ctext(self, Rect2(r.position.x, r.position.y + 60.0, 80.0, 18.0), str(GameData.GEAR_SLOT_NAMES[slot]), 12, Ui.TEXT_DIM)
		if it_e != null:
			var enh: int = int(it_e.get("enh", 0))
			Ui.ltext(self, Vector2(r.position.x + 4.0, r.position.y + 1.0), "+%d" % enh if enh > 0 else "", 11, Ui.GOLD, Ui.sans(), 1)
			if int(it_e.get("opened", 0)) == 1:
				draw_circle(Vector2(r.end.x - 9.0, r.position.y + 9.0), 4.0, Color(0.55, 0.95, 0.62))
			if int(it_e.get("awaken", 0)) > 0:
				Ui.rtext(self, Vector2(r.end.x - 4.0, r.position.y + 48.0), "각%d" % int(it_e.get("awaken", 0)), 10, Color(1.0, 0.8, 0.4), Ui.sans(), 1)
			if int(it_e.get("rarity", 0)) >= GameData.MYTH_RARITY:
				draw_rect(r.grow(-2.0), GameData.MYTH_FRAME_PURPLE, false, 2.5)
				draw_rect(r.grow(-4.5), GameData.MYTH_FRAME_GOLD, false, 1.5)
			draw_arc(r.position + Vector2(40, 36), 26.0, 0.0, TAU, 28, GameData.RARITY_COLORS[int(it_e.get("rarity", 0))], 2.0, true)
		equip_slot_rects.append({"rect": r, "type": "gear", "slot": slot})
	var tal_x := px + 536.0
	for i in GameData.TAL_SLOTS:
		var r2 := Rect2(tal_x + i * 78.0, eq_y, 72.0, 80.0)
		var t = p.tal_eq[i]
		var on2: bool = sel_kind == "eq_tal" and sel_idx == i
		Ui.panel(self, r2, Color(0.12, 0.11, 0.15, 0.96) if on2 else Color(0.1, 0.09, 0.12, 0.95), Ui.GOLD if on2 else Color(0.55, 0.45, 0.75), 12, 3 if on2 else 2, 0)
		if t != null:
			var tset: Dictionary = GameData.TAL_SETS[str(t["set"])]
			var tic: Texture2D = _tex("res://assets/img/" + str(tset["icon"]))
			if tic != null:
				draw_texture_rect(tic, Rect2(r2.position.x + 10.0, r2.position.y + 8.0, 52.0, 52.0), false)
			Ui.ctext(self, Rect2(r2.position.x - 2.0, r2.position.y + 58.0, 76.0, 18.0), str(tset["name"]).replace(" 가호", ""), 11, tset["color"])
		else:
			Ui.ctext(self, r2, "부적\n%d" % (i + 1), 13, Color(0.55, 0.5, 0.6))
		equip_slot_rects.append({"rect": r2, "type": "tal", "idx": i})
	# ---- 선택 아이템 상세 패널 ----
	var detail := Rect2(px, eq_y + 96.0, PANEL.end.x - px - 26.0, 150.0)
	Ui.panel(self, detail, Color(0.085, 0.07, 0.058, 0.95), Color(0.62, 0.5, 0.28), 12, 2, 2)
	var dx := detail.position.x + 16.0
	var dy := detail.position.y + 8.0
	var it = _selected_item(p)
	var act_y := detail.end.y - 56.0
	var act_h := 48.0
	if it == null or not (it is Dictionary) or (it as Dictionary).is_empty():
		Ui.ctext(self, detail, "선택된 아이템이 없습니다 — 장착 부위나 아래 목록을 탭하세요", 17, Ui.TEXT_DIM)
	else:
		var is_gear: bool = (it as Dictionary).has("slot")
		var rc: Color = GameData.RARITY_COLORS[int(it.get("rarity", 0))]
		if is_gear:
			if int(it.get("rarity", 0)) >= GameData.MYTH_RARITY:
				draw_rect(detail.grow(-3.0), GameData.MYTH_FRAME_PURPLE, false, 2.5)
				draw_rect(detail.grow(-6.0), GameData.MYTH_FRAME_GOLD, false, 1.5)
			Ui.ltext(self, Vector2(dx, dy), "[%s] %s" % [GameData.RARITY_NAMES[int(it.get("rarity", 0))], GameData.gear_display_name(it)], 21, rc, Ui.serif(), 2)
			Ui.rtext(self, Vector2(detail.end.x - 16.0, dy + 4.0), "전투력 %.0f" % GameData.gear_power(it), 16, Color(0.95, 0.85, 0.62), Ui.sans(), 2)
			var myth_line: String = ("  ·  고유: " + GameData.mythic_unique_text(str(it.get("slot", "")))) if int(it.get("rarity", 0)) >= GameData.MYTH_RARITY else ""
			Ui.ltext(self, Vector2(dx, dy + 29.0), "%s  ·  아이템 레벨 %d  ·  %s%s%s" % [GameData.gear_specialty_text(it), int(it.get("ilvl", 1)), ("장착 중" if sel_kind == "eq_gear" else "가방"), ("  ·  세트: " + str(GameData.GEAR_SETS[it["set"]]["name"])) if (str(it.get("set", "")) != "" and GameData.GEAR_SETS.has(str(it.get("set", "")))) else "", myth_line], 13, Color(1.0, 0.82, 0.96) if myth_line != "" else Ui.TEXT_DIM)
			Ui.ltext(self, Vector2(dx, dy + 48.0), GameData.gear_summary(it), 16, Color(1.0, 0.95, 0.84), Ui.sans(), 2)
			var refund: Dictionary = GameData.gear_refund(it)
			var inv_line: String = "강화 +%d/%d · 개방 %s · 돌파 %d/%d · 각성 %d/%d   |   투자 환급: %s 엽전 · 강화석 %d · 돌파석 %d (분해 시 100%%)" % [
				int(it.get("enh", 0)), GameData.ENH_MAX, ("완료" if int(it.get("opened", 0)) == 1 else "미개방"),
				int(it.get("break_lv", 0)), GameData.BREAK_MAX, int(it.get("awaken", 0)), GameData.AWAKEN_MAX,
				Ui.fmt(int(refund["gold"])), int(refund["stone"]), int(refund["break"])]
			Ui.ltext(self, Vector2(dx, dy + 72.0), inv_line, 12, Color(0.86, 0.79, 0.62))
			# v0.9.0 — 강화(+1) · +10 연속 · 자동 목표 강화 포함 8버튼
			var bw := 136.0
			var pitch := 141.0
			var enh_lv: int = int(it.get("enh", 0))
			var opened: bool = int(it.get("opened", 0)) == 1
			var blv: int = int(it.get("break_lv", 0))
			var awv: int = int(it.get("awaken", 0))
			# 1) 장착/해제
			var eq_r := Rect2(dx, act_y, bw, act_h)
			_draw_gear_btn(eq_r, "장착 해제" if sel_kind == "eq_gear" else "장착", "가방으로 이동" if sel_kind == "eq_gear" else "현재 부위에 장착", true, false)
			gear_act_rects["equip"] = eq_r
			# 2) 강화 (+100까지 · +51~+100은 개방·돌파·각성 연계)
			var en_r := Rect2(dx + pitch, act_y, bw, act_h)
			var gate_ok := false
			var gate9: Dictionary = GameData.enh_gate(it, mini(enh_lv + 1, GameData.ENH_MAX))
			if enh_lv >= GameData.ENH_MAX:
				_draw_gear_btn(en_r, "강화 완료 (+%d)" % GameData.ENH_MAX, "+%d 만강 — 실패 없음" % GameData.ENH_MAX, false)
			elif not bool(gate9["ok"]):
				_draw_gear_btn(en_r, "강화 +%d → +%d" % [enh_lv, enh_lv + 1], "%s 후 가능" % str(gate9["need"]), false)
			else:
				gate_ok = true
				var ec: Dictionary = GameData.enh_cost(enh_lv)
				var can_e: bool = p.gold >= int(ec["gold"]) and p.stones >= int(ec["stone"])
				var tag_txt: String = " · 초월" if enh_lv >= GameData.ENH_OPEN_REQ else ""
				_draw_gear_btn(en_r, "강화 +%d → +%d" % [enh_lv, enh_lv + 1], "%s 엽전 · 강화석 %d%s%s" % [Ui.fmt(int(ec["gold"])), int(ec["stone"]), tag_txt, "" if can_e else " (부족)"], true, true)
			gear_act_rects["enhance"] = en_r
			# 2-1) +10회 연속 강화
			var en10_r := Rect2(dx + pitch * 2.0, act_y, bw, act_h)
			if enh_lv >= GameData.ENH_MAX:
				_draw_gear_btn(en10_r, "연속 강화 +10", "만강 완료", false)
			elif not gate_ok:
				_draw_gear_btn(en10_r, "연속 강화 +10", "%s 후 가능" % str(gate9["need"]), false)
			else:
				_draw_gear_btn(en10_r, "연속 강화 +10", "최대 10회 · 실패 없음", true, false)
			gear_act_rects["enhance10"] = en10_r
			# 2-2) 자동 목표 강화
			var enau_r := Rect2(dx + pitch * 3.0, act_y, bw, act_h)
			if enh_lv >= GameData.ENH_MAX:
				_draw_gear_btn(enau_r, "자동 목표 강화", "만강 완료", false)
			elif not gate_ok:
				_draw_gear_btn(enau_r, "자동 목표 강화", "%s 후 가능" % str(gate9["need"]), false)
			else:
				_draw_gear_btn(enau_r, "자동 목표 강화", "가능한 한계까지 자동", true, false)
			gear_act_rects["enhance_auto"] = enau_r
			# 3) 개방
			var op_r := Rect2(dx + pitch * 4.0, act_y, bw, act_h)
			if opened:
				_draw_gear_btn(op_r, "개방 완료", "초월 +51~+100 개방", false)
			elif enh_lv < GameData.ENH_OPEN_REQ:
				_draw_gear_btn(op_r, "개방", "+%d 강화 후 가능" % GameData.ENH_OPEN_REQ, false)
			else:
				var oc: Dictionary = GameData.open_cost()
				_draw_gear_btn(op_r, "개방 (+10%)", "돌파석 %d · %s 엽전" % [int(oc["break"]), Ui.fmt(int(oc["gold"]))], true, false)
			gear_act_rects["open"] = op_r
			# 4) 돌파
			var br_r := Rect2(dx + pitch * 5.0, act_y, bw, act_h)
			if not opened:
				_draw_gear_btn(br_r, "돌파", "개방 후 가능", false)
			elif blv >= GameData.BREAK_MAX:
				_draw_gear_btn(br_r, "돌파 완료", "%d/%d 최대" % [GameData.BREAK_MAX, GameData.BREAK_MAX], false)
			else:
				var bc: Dictionary = GameData.break_cost(blv)
				_draw_gear_btn(br_r, "돌파 %d → %d" % [blv, blv + 1], "돌파석 %d · %s 엽전" % [int(bc["break"]), Ui.fmt(int(bc["gold"]))], true, false)
			gear_act_rects["breakthrough"] = br_r
			# 5) 각성
			var aw_r := Rect2(dx + pitch * 6.0, act_y, bw, act_h)
			if awv >= GameData.AWAKEN_MAX:
				_draw_gear_btn(aw_r, "각성 완료", "%d/%d 최대" % [GameData.AWAKEN_MAX, GameData.AWAKEN_MAX], false)
			elif blv < GameData.BREAK_MAX:
				_draw_gear_btn(aw_r, "각성", "돌파 %d/%d 후 가능" % [GameData.BREAK_MAX, GameData.BREAK_MAX], false)
			else:
				var dup_n := 0
				for g in p.gear_inv:
					if not is_same(g, it) and GameData.is_duplicate_gear(it, g):
						dup_n += 1
				var ac: Dictionary = GameData.awaken_cost(awv)
				_draw_gear_btn(aw_r, "각성 %d → %d" % [awv, awv + 1], "동일 장비(보유 %d)·%s 엽전" % [dup_n, Ui.fmt(int(ac["gold"]))], true, false)
			gear_act_rects["awaken"] = aw_r
			# 6) 분해
			var ds_r := Rect2(dx + pitch * 7.0, act_y, bw, act_h)
			_draw_gear_btn(ds_r, "분해 (100% 환급)", "+%s 엽전 · 강화석 %d" % [Ui.fmt(int(refund["gold"])), int(refund["stone"])], true, false)
			gear_act_rects["dismantle"] = ds_r
		else:
			var tset2: Dictionary = GameData.TAL_SETS[str(it.get("set", "rabbit"))]
			Ui.ltext(self, Vector2(dx, dy), str(it.get("name", "부적")), 21, rc, Ui.serif(), 2)
			Ui.rtext(self, Vector2(detail.end.x - 16.0, dy + 4.0), str(tset2.get("name", "")), 16, tset2["color"], Ui.sans(), 2)
			Ui.ltext(self, Vector2(dx, dy + 32.0), _tal_summary(it), 16, Color(1.0, 0.95, 0.84), Ui.sans(), 2)
			Ui.ltext(self, Vector2(dx, dy + 60.0), "부적은 장착·해제만 가능합니다 — 세트 2셋/3셋 효과는 오른쪽 요약 참고 (강화·분해 대상 아님)", 13, Ui.TEXT_DIM)
			var t_r := Rect2(dx, act_y, 240.0, act_h)
			_draw_gear_btn(t_r, "부적 해제" if sel_kind == "eq_tal" else "부적 장착", "가방으로 이동" if sel_kind == "eq_tal" else "빈 슬롯에 장착", true, true)
			gear_act_rects["equip"] = t_r
	# 부적 세트 효과 요약 (우측 상단)
	var set_counts := {}
	for i in GameData.TAL_SLOTS:
		if p.tal_eq[i] != null:
			var sid: String = str(p.tal_eq[i]["set"])
			set_counts[sid] = int(set_counts.get(sid, 0)) + 1
	var sx := px + 936.0
	var sy := py + 32.0
	var active_sets: Array = []
	for sid2 in GameData.TAL_SET_ORDER:
		var n2: int = int(set_counts.get(sid2, 0))
		if n2 > 0:
			active_sets.append("%s x%d" % [str(GameData.TAL_SETS[sid2]["name"]).replace(" 가호", ""), n2])
	if active_sets.is_empty():
		_ltexts(Vector2(sx, sy), "부적 세트: 없음", 11, Ui.TEXT_DIM)
	else:
		_ltexts(Vector2(sx, sy), "부적 세트: " + "  ".join(active_sets), 11, Ui.TEXT)
		var yy2 := sy + 16.0
		for sid3 in GameData.TAL_SET_ORDER:
			var n3: int = int(set_counts.get(sid3, 0))
			if n3 >= 2:
				_ltexts(Vector2(sx, yy2), "2셋 %s" % str(GameData.TAL_SETS[sid3]["set2"]), 10, GameData.TAL_SETS[sid3]["color"])
				yy2 += 14.0
			if n3 >= 3:
				_ltexts(Vector2(sx, yy2), "3셋 %s" % str(GameData.TAL_SETS[sid3]["set3"]), 10, Ui.GOLD)
				yy2 += 14.0
	# ---- 목록 (가방: 장비 + 부적) ----
	var items: Array = []
	for i in p.gear_inv.size():
		items.append({"sub": "gear", "idx": i, "item": p.gear_inv[i]})
	for i in p.talismans.size():
		items.append({"sub": "tal", "idx": i, "item": p.talismans[i]})
	var list_r := Rect2(px, detail.end.y + 8.0, PANEL.end.x - px - 26.0, 690.0 - (detail.end.y + 8.0))
	list_rect = list_r
	draw_rect(list_r, Color(0.045, 0.038, 0.032, 0.55))
	var cols := 2
	var card_w := (list_r.size.x - 12.0) * 0.5
	var card_h := 84.0
	var pitch_y := 90.0
	var rows: int = int(ceil(float(items.size()) / float(cols)))
	scroll_max = maxi(0, rows - VISIBLE_ROWS)
	scroll = clampi(scroll, 0, scroll_max)
	if items.is_empty():
		Ui.ctext(self, Rect2(list_r.position.x, list_r.position.y + 120.0, list_r.size.x, 40.0), "보유한 장비·부적이 없습니다 — 요괴를 처치하거나 상점·영단에서 획득하세요", 18, Ui.TEXT_DIM)
	for ci in items.size():
		var row: int = int(ci / 2.0)
		var vi: int = row - scroll
		if vi < 0 or vi >= VISIBLE_ROWS:
			continue
		var col_i: int = ci % 2
		var e: Dictionary = items[ci]
		var it2: Dictionary = e["item"]
		var cr := Rect2(list_r.position.x + 2.0 + col_i * (card_w + 8.0), list_r.position.y + 5.0 + vi * pitch_y, card_w - 4.0, card_h)
		var is_sel: bool = (e["sub"] == "gear" and sel_kind == "inv_gear" and sel_idx == int(e["idx"])) or (e["sub"] == "tal" and sel_kind == "inv_tal" and sel_idx == int(e["idx"]))
		var rc2: Color = GameData.RARITY_COLORS[int(it2["rarity"])]
		if e["sub"] == "gear":
			_gear_card_frame(cr, int(it2["rarity"]), is_sel, 10)
		else:
			Ui.panel(self, cr, Color(0.16, 0.13, 0.1, 0.96) if is_sel else Color(0.13, 0.11, 0.09, 0.95), Ui.GOLD if is_sel else rc2.darkened(0.25), 10, 3 if is_sel else 2, 0)
		var icon_path := "res://assets/img/" + str(GameData.GEAR_ICONS[it2["slot"]]) if e["sub"] == "gear" else "res://assets/img/" + str(GameData.TAL_SETS[it2["set"]]["icon"])
		var ic4: Texture2D = _tex(icon_path)
		if ic4 != null:
			draw_texture_rect(ic4, Rect2(cr.position.x + 8.0, cr.position.y + 10.0, 60.0, 60.0), false)
		var nm: String = GameData.gear_display_name(it2) if e["sub"] == "gear" else str(it2["name"])
		Ui.ltext(self, Vector2(cr.position.x + 76.0, cr.position.y + 7.0), nm, 17, rc2, Ui.serif(), 2)
		var right_lbl: String = GameData.gear_type_label(it2) if e["sub"] == "gear" else str(GameData.TAL_SETS[it2["set"]]["name"]).replace(" 가호", "")
		Ui.rtext(self, Vector2(cr.end.x - 10.0, cr.position.y + 10.0), right_lbl, 12, Ui.TEXT_DIM)
		var sum_txt: String = GameData.gear_summary(it2) if e["sub"] == "gear" else _tal_summary(it2)
		_clip_text(Vector2(cr.position.x + 76.0, cr.position.y + 31.0), sum_txt, card_w - 90.0, 13, Ui.TEXT)
		var delta_txt := ""
		if e["sub"] == "gear":
			var cur = p.equipped.get(it2["slot"], null)
			var d: float = GameData.gear_power(it2) - GameData.gear_power(cur)
			delta_txt = ("▲ 전투력 +%d" % int(round(d))) if d > 0.5 else ("▼ 전투력 %d" % int(round(d)))
		else:
			delta_txt = "탭 → 선택 후 부적 장착"
		Ui.ltext(self, Vector2(cr.position.x + 76.0, cr.position.y + 57.0), delta_txt, 13, Ui.GREEN if delta_txt.begins_with("▲") else Ui.TEXT_DIM, Ui.sans(), 2)
		item_row_rects.append({"rect": cr, "idx": int(e["idx"]), "sub": str(e["sub"])})
	# 스크롤바
	if scroll_max > 0:
		var sb := Rect2(list_r.end.x + 2.0, list_r.position.y + 4.0, 5.0, list_r.size.y - 8.0)
		draw_rect(sb, Color(0.12, 0.1, 0.08, 0.8))
		var frac: float = float(VISIBLE_ROWS) / float(maxi(rows, 1))
		var th: float = maxf(26.0, sb.size.y * frac)
		var ty: float = sb.position.y + (sb.size.y - th) * (float(scroll) / float(maxi(scroll_max, 1)))
		draw_rect(Rect2(sb.position.x, ty, 5.0, th), Ui.GOLD_DIM)

func _codex_zone_for(kind: String) -> String:
	for z in GameData.CODEX_ZONE_SETS.keys():
		if (GameData.CODEX_ZONE_SETS[z] as Array).has(kind):
			return str(z)
	return ""

func _draw_codex(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 86.0
	var full_w := PANEL.end.x - px - 26.0
	var tot: int = GameData.codex_total_shards(p.codex)
	var sets_done := 0
	for z in GameData.ZONE_ORDER:
		if GameData.codex_zone_set_complete(z, p.codex):
			sets_done += 1
	var gdone: int = GameData.gear_codex_total(p.gear_codex)
	var gsets_done := 0
	for row0 in GameData.GEAR_CODEX_TIERS:
		if GameData.gear_codex_rarity_complete(int(row0["rarity"]), p.gear_codex):
			gsets_done += 1
	var tdone: int = world.owned_title_count()
	# v0.9.0 — 도감 서브탭: 화첩(요괴 도감) / 장비 도감 / 칭호
	codex_chip_rects.clear()
	var chips: Array = ["화첩 (요괴 도감)", "장비 도감", "칭호"]
	for i in chips.size():
		var cr := Rect2(px + i * 152.0, py, 144.0, 34.0)
		var on: bool = codex_sub == i
		Ui.panel(self, cr, Color(0.3, 0.2, 0.08, 0.95) if on else Color(0.12, 0.1, 0.08, 0.9), Ui.GOLD if on else Color(0.42, 0.34, 0.22), 9, 2 if on else 1, 0)
		Ui.ctext(self, cr, str(chips[i]), 12, Ui.GOLD if on else Ui.TEXT_DIM, Ui.serif() if on else Ui.sans(), 1)
		codex_chip_rects.append({"rect": cr, "idx": i})
	if codex_sub == 0:
		Ui.rtext(self, Vector2(PANEL.end.x - 26.0 - 180.0, py + 8.0), "화첩 %d/%d · 세트 %d/%d" % [tot, GameData.codex_max_total(), sets_done, GameData.ZONE_ORDER.size()], 12, Ui.GOLD, Ui.sans(), 1)
	elif codex_sub == 1:
		Ui.rtext(self, Vector2(PANEL.end.x - 26.0, py + 8.0), "장비 도감 %d/%d 칸 · 등급 세트 %d/%d" % [gdone, GameData.GEAR_SLOTS.size() * GameData.GEAR_CODEX_TIERS.size(), gsets_done, GameData.GEAR_CODEX_TIERS.size()], 12, Ui.GOLD, Ui.sans(), 1)
	else:
		var eq_nm: String = "없음"
		if p.title_eq != "" and GameData.TITLES.has(p.title_eq):
			eq_nm = "[%s]" % str(GameData.TITLES[p.title_eq]["name"])
		Ui.rtext(self, Vector2(PANEL.end.x - 26.0, py + 8.0), "칭호 %d/%d 보유 · 장착: %s" % [tdone, GameData.TITLE_ORDER.size(), eq_nm], 12, Ui.GOLD, Ui.sans(), 1)
	if codex_sub == 0:
		_draw_codex_sheet(p, px, py + 42.0, full_w)
	elif codex_sub == 1:
		_draw_codex_gear(p, px, py + 42.0, full_w)
	else:
		_draw_codex_titles(p, px, py + 42.0, full_w)

func _draw_codex_sheet(p: Player, px: float, y0: float, full_w: float) -> void:
	var per_page := 8
	var cells := 4
	var pages: int = maxi(1, int(ceil(float(GameData.CODEX_ORDER.size()) / float(per_page))))
	codex_page = clampi(codex_page, 0, pages - 1)
	Ui.ltext(self, Vector2(px, y0), "요괴 도감 [화첩] — 조각당 공격 +2%% · 체력 +2%% · 치명 +1%% · 구역 세트 3/3 완성 시 추가 영구 보너스", 13, Ui.TEXT_DIM)
	codex_prev_rect = Rect2(PANEL.end.x - 26.0 - 164.0, y0 - 4.0, 70.0, 30.0)
	codex_next_rect = Rect2(PANEL.end.x - 26.0 - 70.0, y0 - 4.0, 70.0, 30.0)
	Ui.button(self, codex_prev_rect, "이전", {"size": 12, "disabled": codex_page <= 0})
	Ui.ctext(self, Rect2(PANEL.end.x - 26.0 - 90.0, y0 - 2.0, 84.0, 24.0), "%d / %d" % [codex_page + 1, pages], 13, Ui.GOLD, Ui.sans(), 1)
	Ui.button(self, codex_next_rect, "다음", {"size": 12, "disabled": codex_page >= pages - 1})
	var gy := y0 + 34.0
	var gap := 8.0
	var cw: float = (full_w - gap * float(cells - 1)) / float(cells)
	var ch := 190.0
	var pitch_y := 196.0
	var rows := 2
	var start_i := codex_page * per_page
	for ci in per_page:
		var idx: int = start_i + ci
		if idx >= GameData.CODEX_ORDER.size():
			break
		var k: String = str(GameData.CODEX_ORDER[idx])
		var md: Dictionary = GameData.MONSTERS[k]
		var shards: int = int(p.codex.get(k, 0))
		var col_i: int = ci % cells
		var row: int = int(ci / float(cells))
		var r := Rect2(px + col_i * (cw + gap), gy + row * pitch_y, cw, ch)
		var registered: bool = shards > 0
		var maxed: bool = shards >= GameData.CODEX_MAX
		Ui.panel(self, r, Color(0.12, 0.1, 0.075, 0.95) if registered else Color(0.065, 0.058, 0.05, 0.9), Ui.GOLD if maxed else (Ui.GOLD_DIM if registered else Color(0.3, 0.26, 0.2)), 10, 2 if maxed else 1, 0)
		var tex: Texture2D = _tex("res://assets/img/" + str(md["sprite"]))
		if tex != null:
			draw_texture_rect(tex, Rect2(r.position.x + 8.0, r.position.y + 8.0, 72.0, 112.0), false, Color(1, 1, 1, 1) if registered else Color(0.55, 0.55, 0.62, 0.7))
		Ui.ltext(self, Vector2(r.position.x + 88.0, r.position.y + 4.0), str(md["name"]), 16, Ui.GOLD if registered else Ui.TEXT_DIM, Ui.serif(), 1)
		Ui.ltext(self, Vector2(r.position.x + 88.0, r.position.y + 27.0), "처치 %d회" % int(p.codex_kills.get(k, 0)), 10, Ui.TEXT_DIM)
		for sd in GameData.CODEX_MAX:
			var dot := Rect2(r.position.x + 88.0 + sd * 22.0, r.position.y + 44.0, 18.0, 14.0)
			Ui.panel(self, dot, Ui.GOLD if sd < shards else Color(0.16, 0.14, 0.12, 0.95), Ui.GOLD_DIM if sd < shards else Color(0.3, 0.26, 0.2), 4, 1, 0)
		Ui.ltext(self, Vector2(r.position.x + 160.0, r.position.y + 42.0), "%d / %d" % [shards, GameData.CODEX_MAX], 11, Ui.GOLD if registered else Ui.TEXT_DIM)
		_wrap_text(Vector2(r.position.x + 88.0, r.position.y + 64.0), str(GameData.CODEX_DESC.get(k, "")), cw - 98.0, 10, Ui.TEXT if registered else Color(0.48, 0.44, 0.4), 13)
		Ui.ltext(self, Vector2(r.position.x + 8.0, r.position.y + 124.0), "보너스: 공격 +%d%% · 체력 +%d%% · 치명 +%d%%" % [shards * 2, shards * 2, shards], 10, Ui.GOLD if registered else Ui.TEXT_DIM)
		Ui.ltext(self, Vector2(r.position.x + 8.0, r.position.y + 142.0), ("등록 완료 — 영구 능력치 적용 중" if maxed else ("등록됨 — 처치 1·3·6회에 조각 +1" if registered else "미등록 — 처치 또는 상자로 조각 획득")), 10, Ui.GREEN if registered else Ui.TEXT_DIM)
		var zid: String = _codex_zone_for(k)
		if zid != "" and GameData.CODEX_SET_BONUS.has(zid):
			var zb: Dictionary = GameData.CODEX_SET_BONUS[zid]
			var zp9: Dictionary = GameData.codex_zone_set_progress(zid, p.codex)
			Ui.ltext(self, Vector2(r.position.x + 8.0, r.position.y + 160.0), "세트: %s %d/%d%s" % [str(zb["name"]), int(zp9["done"]), int(zp9["total"]), " 완료" if bool(zp9["complete"]) else ""], 10, Color(0.62, 0.95, 0.7) if bool(zp9["complete"]) else Ui.TEXT_DIM)
	# 하단: 구역 세트 완성 보너스 요약 (10구역)
	var fy := gy + pitch_y * float(rows) + 6.0
	var fh: float = PANEL.end.y - 14.0 - fy
	var fr := Rect2(px, fy, full_w, fh)
	Ui.panel(self, fr, Color(0.085, 0.07, 0.058, 0.95), Color(0.62, 0.5, 0.28), 10, 2, 2)
	Ui.ltext(self, Vector2(fr.position.x + 12.0, fr.position.y + 3.0), "화첩 구역 세트 완성 보너스 — 구역별 요괴 도감 3/3 완성 시 추가 영구 능력치", 12, Ui.GOLD, Ui.serif(), 1)
	var zids: Array = GameData.ZONE_ORDER
	var zcols := 5
	var zgap := 6.0
	var zw: float = (full_w - 20.0 - zgap * float(zcols - 1)) / float(zcols)
	var zh := 32.0
	for zi in zids.size():
		var z: String = str(zids[zi])
		var zb2: Dictionary = GameData.CODEX_SET_BONUS.get(z, {})
		if zb2.is_empty():
			continue
		var zp: Dictionary = GameData.codex_zone_set_progress(z, p.codex)
		var done9: bool = bool(zp["complete"])
		var cell := Rect2(fr.position.x + 10.0 + (zi % zcols) * (zw + zgap), fr.position.y + 22.0 + int(zi / float(zcols)) * (zh + 3.0), zw, zh)
		Ui.panel(self, cell, Color(0.1, 0.14, 0.08, 0.92) if done9 else Color(0.07, 0.062, 0.052, 0.9), Color(0.5, 0.95, 0.62) if done9 else Color(0.32, 0.28, 0.22), 6, 1, 0)
		_clip_text(Vector2(cell.position.x + 6.0, cell.position.y + 1.0), "%s %d/%d%s" % [str(zb2["name"]).replace(" 화첩 세트", ""), int(zp["done"]), int(zp["total"]), " 완료" if done9 else ""], zw - 12.0, 10, Color(0.75, 1.0, 0.82) if done9 else Ui.TEXT_DIM)
		_clip_text(Vector2(cell.position.x + 6.0, cell.position.y + 15.0), GameData.bonus_lines(zb2["bonus"]), zw - 12.0, 9, Ui.GOLD if done9 else Color(0.55, 0.5, 0.42))

func _draw_codex_gear(p: Player, px: float, y0: float, full_w: float) -> void:
	Ui.ltext(self, Vector2(px, y0), "장비 도감 — 보유·획득한 장비가 등급×6부위로 자동 등록 · 등급 6부위 완성 시 추가 영구 보너스", 13, Ui.TEXT_DIM)
	var ry0 := y0 + 26.0
	var rh := 78.0
	var pitch := 84.0
	for i in GameData.GEAR_CODEX_TIERS.size():
		var row: Dictionary = GameData.GEAR_CODEX_TIERS[i]
		var rar: int = int(row["rarity"])
		var cnt: int = GameData.gear_codex_rarity_count(rar, p.gear_codex)
		var done9: bool = cnt >= GameData.GEAR_SLOTS.size()
		var rc: Color = GameData.RARITY_COLORS[clampi(rar, 0, GameData.RARITY_COLORS.size() - 1)]
		var rr := Rect2(px, ry0 + i * pitch, full_w, rh)
		Ui.panel(self, rr, Color(0.11, 0.095, 0.075, 0.95) if done9 else Color(0.075, 0.068, 0.058, 0.92), rc if done9 else Color(rc.r, rc.g, rc.b, 0.35), 10, 2 if done9 else 1, 0)
		var badge := Rect2(rr.position.x + 10.0, rr.position.y + 12.0, 104.0, 54.0)
		Ui.panel(self, badge, Color(rc.r * 0.2, rc.g * 0.2, rc.b * 0.2, 0.95), Color(rc.r, rc.g, rc.b, 0.8), 8, 2 if done9 else 1, 0)
		Ui.ctext(self, Rect2(badge.position.x, badge.position.y + 4.0, badge.size.x, 24.0), "[%s]" % str(row["name"]), 18, rc.lightened(0.2), Ui.serif(), 1)
		Ui.ctext(self, Rect2(badge.position.x, badge.position.y + 28.0, badge.size.x, 18.0), "%d / %d 부위" % [cnt, GameData.GEAR_SLOTS.size()], 11, Ui.GOLD if done9 else Ui.TEXT_DIM)
		for si in GameData.GEAR_SLOTS.size():
			var sl: String = str(GameData.GEAR_SLOTS[si])
			var have9: bool = int(p.gear_codex.get(GameData.gear_codex_key(rar, sl), 0)) == 1
			var sr := Rect2(rr.position.x + 128.0 + si * 68.0, rr.position.y + 9.0, 60.0, 60.0)
			Ui.panel(self, sr, Color(0.14, 0.115, 0.09, 0.95) if have9 else Color(0.06, 0.055, 0.05, 0.9), (Color(rc.r, rc.g, rc.b, 0.85) if have9 else Color(0.28, 0.25, 0.21)), 8, 2 if have9 else 1, 0)
			var ic: Texture2D = _tex("res://assets/img/" + str(GameData.GEAR_ICONS[sl]))
			if ic != null:
				draw_texture_rect(ic, Rect2(sr.position.x + 9.0, sr.position.y + 7.0, 42.0, 42.0), false, Color(1, 1, 1, 1) if have9 else Color(0.4, 0.4, 0.42, 0.35))
			Ui.ctext(self, Rect2(sr.position.x, sr.position.y + 44.0, 60.0, 14.0), str(GameData.GEAR_SLOT_NAMES[sl]), 9, Ui.TEXT_DIM if have9 else Color(0.4, 0.37, 0.33))
			if have9:
				draw_circle(Vector2(sr.end.x - 9.0, sr.position.y + 9.0), 5.0, Color(0.55, 0.95, 0.62))
		var bx := rr.position.x + 548.0
		Ui.ltext(self, Vector2(bx, rr.position.y + 10.0), "세트 보너스: " + GameData.bonus_lines(row["bonus"]), 14, Ui.GOLD, Ui.sans(), 2)
		Ui.ltext(self, Vector2(bx, rr.position.y + 36.0), ("6부위 완성 — 영구 보너스 적용 중" if done9 else "%d부위 더 모으면 등급 세트 완성!" % (GameData.GEAR_SLOTS.size() - cnt)), 13, Color(0.66, 0.95, 0.72) if done9 else Ui.TEXT_DIM, Ui.sans(), 1)
		Ui.ltext(self, Vector2(bx, rr.position.y + 56.0), "보유 장비·영단·상자·대장간에서 획득 시 자동 등록", 10, Color(0.55, 0.5, 0.43))

func _draw_codex_titles(p: Player, px: float, y0: float, full_w: float) -> void:
	Ui.ltext(self, Vector2(px, y0), "칭호(업적) 12종 — 보유만으로 영구 스탯 적용 · 장착한 칭호는 캐릭터 이름 위에 [칭호]로 빛납니다", 13, Ui.TEXT_DIM)
	var y_start := y0 + 26.0
	var cw: float = (full_w - 10.0) * 0.5
	var ch := 78.0
	var pitch := 84.0
	for i in GameData.TITLE_ORDER.size():
		var tid: String = str(GameData.TITLE_ORDER[i])
		var d: Dictionary = GameData.TITLES[tid]
		var tp: Dictionary = world.title_progress(tid)
		var owned: bool = bool(tp["owned"])
		var col_i: int = i % 2
		var row: int = int(i / 2.0)
		var r := Rect2(px + col_i * (cw + 10.0), y_start + row * pitch, cw, ch)
		var tc: Color = d.get("color", Ui.GOLD)
		Ui.panel(self, r, Color(tc.r * 0.15, tc.g * 0.15, tc.b * 0.15, 0.95) if owned else Color(0.07, 0.062, 0.052, 0.92), tc if owned else Color(0.32, 0.28, 0.22), 10, 2 if owned else 1, 0)
		Ui.ltext(self, Vector2(r.position.x + 12.0, r.position.y + 4.0), "[칭호] %s" % str(d["name"]), 16, tc.lightened(0.2) if owned else Ui.TEXT_DIM, Ui.serif(), 2 if owned else 1)
		Ui.ltext(self, Vector2(r.position.x + 12.0, r.position.y + 26.0), "조건: %s" % str(d["desc"]), 11, Ui.TEXT if owned else Ui.TEXT_DIM)
		Ui.ltext(self, Vector2(r.position.x + 12.0, r.position.y + 42.0), "영구 보너스: " + GameData.bonus_lines(d["bonus"]), 11, Ui.GOLD if owned else Color(0.62, 0.55, 0.44))
		var prog_txt: String = "달성" if owned else "진행 %d / %d" % [mini(int(tp["cur"]), int(tp["need"])), int(tp["need"])]
		Ui.ltext(self, Vector2(r.position.x + 12.0, r.position.y + 58.0), prog_txt, 10, Color(0.66, 0.95, 0.72) if owned else Color(0.6, 0.54, 0.46))
		var br := Rect2(r.end.x - 118.0, r.position.y + 22.0, 106.0, 34.0)
		if owned:
			var eq_on: bool = p.title_eq == tid
			Ui.button(self, br, "장착 중" if eq_on else "장착", {"size": 13, "primary": eq_on})
			title_btn_rects.append({"rect": br, "id": tid})
		else:
			Ui.panel(self, br, Color(0.1, 0.09, 0.08, 0.85), Color(0.3, 0.27, 0.23), 9, 1, 0)
			Ui.ctext(self, br, "미획득", 12, Color(0.5, 0.46, 0.4), Ui.sans(), 1)

func _draw_outfit(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	# ---- 1) 도포 ----
	Ui.ltext(self, Vector2(px, py), "도포 — 보유한 도포를 탭해 바로 입어보세요 (능력치 영향 없음 · 순수 꾸미기)", 14, Ui.TEXT_DIM)
	var cw := 225.0
	var gap := 7.0
	for i in GameData.OUTFIT_ORDER.size():
		var oid: String = GameData.OUTFIT_ORDER[i]
		var od: Dictionary = GameData.OUTFITS[oid]
		var r := Rect2(px + i * (cw + gap), py + 22.0, cw, 108.0)
		var owned: bool = p.outfits_owned.has(oid)
		var on: bool = p.outfit == oid
		Ui.panel(self, r, Color(0.12, 0.1, 0.08, 0.95) if owned else Color(0.07, 0.06, 0.055, 0.9), Ui.GOLD if on else (Color(0.45, 0.38, 0.26) if owned else Color(0.26, 0.23, 0.19)), 10, 3 if on else 1, 0)
		var dye: Color = od["dye"]
		draw_rect(Rect2(r.position.x + 8, r.position.y + 8, 58, 92), Color(0.05, 0.045, 0.04, 0.9))
		var tex: Texture2D = _tex("res://assets/img/char_hero.png")
		if tex != null:
			draw_texture_rect(tex, Rect2(r.position.x + 16, r.position.y + 10, 42, 88), false, Color(dye.r, dye.g, dye.b, 1.0) if owned else Color(dye.r * 0.3, dye.g * 0.3, dye.b * 0.3, 0.5))
		_clip_text(Vector2(r.position.x + 74, r.position.y + 8), str(od["name"]), cw - 82.0, 16, Ui.GOLD if on else (Ui.TEXT if owned else Ui.TEXT_DIM))
		_clip_text(Vector2(r.position.x + 74, r.position.y + 32), str(od["desc"]), cw - 82.0, 11, Ui.TEXT_DIM)
		_clip_text(Vector2(r.position.x + 74, r.position.y + 54), "착용 중" if on else ("탭하여 착용" if owned else "미보유"), cw - 82.0, 12, Ui.GREEN if on else (Ui.GOLD if owned else Color(0.55, 0.5, 0.44)))
		var ed: Color = GameData.effective_dye(oid, p.dye)
		draw_rect(Rect2(r.position.x + 74, r.position.y + 80, cw - 86, 12), Color(0.05, 0.045, 0.04, 0.9))
		draw_rect(Rect2(r.position.x + 76, r.position.y + 82, cw - 90, 8), Color(ed.r, ed.g, ed.b, 1.0))
		outfit_rects.append({"rect": r, "id": oid})
	# ---- 2) 갓 / 무기 (각 5종 · 좁은 세로형 카드 2단) ----
	var y2 := py + 134.0
	var gx := px
	var gx2 := px + 596.0
	var sw := 110.0
	var sh := 92.0
	Ui.ltext(self, Vector2(gx, y2), "갓 — 머리 위 장식 외형", 14, Ui.TEXT_DIM)
	Ui.ltext(self, Vector2(gx2, y2), "무기 외형 — 손에 드는 무기 장식", 14, Ui.TEXT_DIM)
	for i in GameData.HAT_ORDER.size():
		var hid: String = GameData.HAT_ORDER[i]
		var hd: Dictionary = GameData.HATS[hid]
		var r2 := Rect2(gx + float(i) * (sw + 4.0), y2 + 20.0, sw, sh)
		_draw_cosmetic_card(r2, hd, p.hats_owned.has(hid), p.hat == hid, "hat")
		hat_rects.append({"rect": r2, "id": hid})
	for i in GameData.WEAPON_SKIN_ORDER.size():
		var wid: String = GameData.WEAPON_SKIN_ORDER[i]
		var wd: Dictionary = GameData.WEAPON_SKINS[wid]
		var r3 := Rect2(gx2 + float(i) * (sw + 4.0), y2 + 20.0, sw, sh)
		_draw_cosmetic_card(r3, wd, p.weapon_skins_owned.has(wid), p.weapon_skin == wid, "weapon")
		weapon_rects.append({"rect": r3, "id": wid})
	# ---- 3) 염색 / 오라 (각 5종) ----
	var y3 := y2 + 116.0
	var dh := 72.0
	Ui.ltext(self, Vector2(gx, y3), "염색 — 도포에 색조를 입힙니다", 14, Ui.TEXT_DIM)
	Ui.ltext(self, Vector2(gx2, y3), "오라 — 캐릭터 주위에 감도는 빛", 14, Ui.TEXT_DIM)
	for i in GameData.DYE_ORDER.size():
		var dyid: String = GameData.DYE_ORDER[i]
		var dd: Dictionary = GameData.DYES[dyid]
		var r4 := Rect2(gx + float(i) * (sw + 4.0), y3 + 20.0, sw, dh)
		var on4: bool = p.dye == dyid
		Ui.panel(self, r4, Color(0.12, 0.1, 0.08, 0.95), Ui.GOLD if on4 else Color(0.42, 0.34, 0.22), 9, 3 if on4 else 1, 0)
		var dc: Color = GameData.effective_dye(p.outfit, dyid)
		draw_rect(Rect2(r4.position.x + 6, r4.position.y + 6, 24, dh - 12), Color(0.05, 0.045, 0.04, 0.9))
		draw_rect(Rect2(r4.position.x + 9, r4.position.y + 9, 18, dh - 18), Color(dc.r, dc.g, dc.b, 1.0))
		_clip_text(Vector2(r4.position.x + 34, r4.position.y + 8), str(dd["name"]), sw - 38.0, 12, Ui.GOLD if on4 else Ui.TEXT)
		_clip_text(Vector2(r4.position.x + 34, r4.position.y + 28), str(dd["desc"]), sw - 38.0, 9, Ui.TEXT_DIM)
		_clip_text(Vector2(r4.position.x + 34, r4.position.y + 46), "적용 중" if on4 else "탭하여 적용", sw - 38.0, 10, Ui.GREEN if on4 else Color(0.85, 0.76, 0.55))
		dye_rects.append({"rect": r4, "id": dyid})
	for i in GameData.AURA_ORDER.size():
		var aid: String = GameData.AURA_ORDER[i]
		var ad: Dictionary = GameData.AURAS[aid]
		var r5 := Rect2(gx2 + float(i) * (sw + 4.0), y3 + 20.0, sw, dh)
		var owned5: bool = p.auras_owned.has(aid)
		var on5: bool = p.aura == aid
		Ui.panel(self, r5, Color(0.12, 0.1, 0.08, 0.95) if owned5 else Color(0.07, 0.06, 0.055, 0.9), Ui.GOLD if on5 else (Color(0.45, 0.38, 0.26) if owned5 else Color(0.26, 0.23, 0.19)), 9, 3 if on5 else 1, 0)
		var ac: Color = ad["color"]
		if aid != "none":
			draw_circle(Vector2(r5.position.x + 20, r5.position.y + 34), 12.0, Color(ac.r, ac.g, ac.b, 0.35 if owned5 else 0.12))
			draw_arc(Vector2(r5.position.x + 20, r5.position.y + 34), 12.0, 0.0, TAU, 20, Color(ac.r, ac.g, ac.b, 0.95 if owned5 else 0.4), 2.2, true)
		else:
			draw_line(Vector2(r5.position.x + 10, r5.position.y + 34), Vector2(r5.position.x + 30, r5.position.y + 34), Color(0.4, 0.36, 0.3), 2.0)
		_clip_text(Vector2(r5.position.x + 36, r5.position.y + 8), str(ad["name"]), sw - 40.0, 12, Ui.GOLD if on5 else (Ui.TEXT if owned5 else Ui.TEXT_DIM))
		_clip_text(Vector2(r5.position.x + 36, r5.position.y + 28), str(ad["desc"]), sw - 40.0, 9, Ui.TEXT_DIM)
		_clip_text(Vector2(r5.position.x + 36, r5.position.y + 46), "적용 중" if on5 else ("탭하여 적용" if owned5 else "미보유"), sw - 40.0, 10, Ui.GREEN if on5 else (Ui.GOLD if owned5 else Color(0.55, 0.5, 0.44)))
		aura_rects.append({"rect": r5, "id": aid})
	# ---- 4) 탈것 ----
	var y4 := y3 + 100.0
	Ui.ltext(self, Vector2(px, y4), "탈것 — 타고 다니는 외형 (탑승 중 달리는 모션과 흔적이 필드에 그대로 반영)", 14, Ui.TEXT_DIM)
	var mw := 186.0
	var mh := 140.0
	for i in GameData.MOUNT_ORDER.size():
		var mid: String = GameData.MOUNT_ORDER[i]
		var md2: Dictionary = GameData.MOUNTS[mid]
		var r6 := Rect2(px + float(i) * (mw + 7.0), y4 + 20.0, mw, mh)
		var owned6: bool = p.mounts_owned.has(mid)
		var on6: bool = p.mount == mid
		Ui.panel(self, r6, Color(0.12, 0.1, 0.08, 0.95) if owned6 else Color(0.07, 0.06, 0.055, 0.9), Ui.GOLD if on6 else (Color(0.45, 0.38, 0.26) if owned6 else Color(0.26, 0.23, 0.19)), 10, 3 if on6 else 1, 0)
		if str(md2["sprite"]) != "":
			var mtex: Texture2D = _tex("res://assets/img/" + str(md2["sprite"]))
			if mtex != null:
				draw_texture_rect(mtex, Rect2(r6.position.x + 43.0, r6.position.y + 4.0, 100.0, 72.0), false, Color(1, 1, 1, 1) if owned6 else Color(0.25, 0.25, 0.28, 0.8))
		else:
			Ui.ctext(self, Rect2(r6.position.x, r6.position.y + 22.0, mw, 40.0), "— 없음 —", 20, Color(0.5, 0.46, 0.4))
		Ui.ctext(self, Rect2(r6.position.x, r6.position.y + 76.0, mw, 20.0), str(md2["name"]), 16, Ui.GOLD if on6 else (Ui.TEXT if owned6 else Ui.TEXT_DIM), Ui.serif(), 1)
		_clip_text(Vector2(r6.position.x + 8, r6.position.y + 98.0), str(md2["desc"]), mw - 16.0, 10, Ui.TEXT_DIM)
		Ui.ctext(self, Rect2(r6.position.x, r6.position.y + 116.0, mw, 18.0), "탑승 중" if on6 else ("탭하여 탑승" if owned6 else "미보유"), 11, Ui.GREEN if on6 else (Ui.GOLD if owned6 else Color(0.55, 0.5, 0.44)))
		mount_rects.append({"rect": r6, "id": mid})

func _draw_cosmetic_card(r: Rect2, d: Dictionary, owned: bool, on: bool, kind: String) -> void:
	Ui.panel(self, r, Color(0.12, 0.1, 0.08, 0.95) if owned else Color(0.07, 0.06, 0.055, 0.9), Ui.GOLD if on else (Color(0.45, 0.38, 0.26) if owned else Color(0.26, 0.23, 0.19)), 9, 3 if on else 1, 0)
	var col: Color = d.get("color", Color(0.5, 0.5, 0.5))
	var al: float = 1.0 if owned else 0.45
	var style: String = str(d.get("style", "none"))
	var cx := r.position.x + r.size.x * 0.5
	var cy := r.position.y + 22.0
	if style == "none":
		draw_line(Vector2(cx - 9, cy), Vector2(cx + 9, cy), Color(0.4, 0.36, 0.3), 2.0)
	elif kind == "hat":
		if style == "satgat":
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 15, cy + 3), Vector2(cx + 15, cy + 3), Vector2(cx, cy - 12)]), Color(col.r, col.g, col.b, al))
		else:
			draw_rect(Rect2(cx - 11, cy + 2, 22, 3), Color(col.r, col.g, col.b, al))
			draw_rect(Rect2(cx - 7, cy - 9, 14, 11), Color(col.r, col.g, col.b, al))
			if style == "crown":
				for k in 3:
					draw_rect(Rect2(cx - 6 + k * 5, cy - 15, 2.5, 6), Color(col.r, col.g, col.b, al))
	else:
		if style == "sword":
			draw_line(Vector2(cx - 8, cy + 11), Vector2(cx + 8, cy - 12), Color(col.r, col.g, col.b, al), 3.5)
			draw_line(Vector2(cx - 11, cy + 9), Vector2(cx - 2, cy + 5), Color(0.6, 0.5, 0.3, 0.9), 2.2)
		elif style == "staff":
			draw_line(Vector2(cx - 5, cy + 12), Vector2(cx + 3, cy - 8), Color(0.55, 0.4, 0.28, 1.0), 2.6)
			draw_circle(Vector2(cx + 4, cy - 10), 4.0, Color(col.r, col.g, col.b, al))
		elif style == "fan":
			draw_colored_polygon(PackedVector2Array([Vector2(cx, cy + 8), Vector2(cx - 11, cy - 10), Vector2(cx + 11, cy - 10)]), Color(col.r, col.g, col.b, al))
		else:
			draw_arc(Vector2(cx, cy), 10.0, -1.2, 1.2, 12, Color(col.r, col.g, col.b, al), 2.6)
		draw_line(Vector2(cx, cy - 12), Vector2(cx, cy - 5), Color(0.8, 0.8, 0.8, 0.6), 1.4)
	Ui.ctext(self, Rect2(r.position.x, r.position.y + 44.0, r.size.x, 18.0), str(d["name"]), 12, Ui.GOLD if on else (Ui.TEXT if owned else Ui.TEXT_DIM), Ui.sans(), 1)
	Ui.ctext(self, Rect2(r.position.x, r.position.y + 66.0, r.size.x, 16.0), "착용 중" if on else ("탭하여 착용" if owned else "미보유"), 10, Ui.GREEN if on else (Ui.GOLD if owned else Color(0.55, 0.5, 0.44)), Ui.sans(), 1)

func _warehouse_owned_text(p: Player, wk: String) -> String:
	match wk:
		"stones": return "강화석 %d" % p.stones
		"gistone": return "기운석 %d" % p.gi_stones
		"yeongdan_high": return "상급 영단 %d" % int(p.yeongdan.get("high", 0))
	return "0"

func _warehouse_can_deposit(p: Player, wk: String) -> bool:
	var wd: Dictionary = GameData.GUILD_WAREHOUSE.get(wk, {})
	var unit: int = int(wd.get("unit", 1))
	match wk:
		"stones": return p.stones >= unit
		"gistone": return p.gi_stones >= unit
		"yeongdan_high": return int(p.yeongdan.get("high", 0)) >= unit
	return false

func _draw_guild(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	Ui.ltext(self, Vector2(px, py), "여명 문파 — 협력 수련 · 문파 창고/공헌 버프 · 문파 전장 · 분신 토벌령 · 문파 상점", 18, Ui.GOLD, Ui.serif(), 2)
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "공헌도 %d · 무용의 증표 %d · 창고 %d점" % [p.guild_contrib, p.sect_tokens, GameData.guild_warehouse_points(p.guild_warehouse)], 14, Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	world._guild_refresh_week()
	var tnow: float = float(Time.get_ticks_msec()) / 1000.0
	var y0 := py + 30.0
	# ===== 1열: 협력 수련(석등 3종) + 문파 전장 =====
	var c1x := px
	var c1w := 348.0
	Ui.ltext(self, Vector2(c1x, y0), "협력 수련 — 석등 3종 (최고 Lv.10)", 14, Ui.TEXT_DIM)
	for i in GameData.GUILD_LANTERNS.size():
		var gd: Dictionary = GameData.GUILD_LANTERNS[i]
		var lv: int = int(p.guild_lanterns[i])
		var max_lv: int = int(gd["max"])
		var r := Rect2(c1x, y0 + 20.0 + i * 100.0, c1w, 94.0)
		Ui.panel(self, r, Color(0.11, 0.09, 0.075, 0.95), Color(0.5, 0.4, 0.24), 10, 2, 0)
		var lc: Color = gd["color"]
		draw_circle(Vector2(r.position.x + 30.0, r.position.y + 38.0), 21.0, Color(lc.r * 0.25, lc.g * 0.25, lc.b * 0.22, 0.95))
		draw_arc(Vector2(r.position.x + 30.0, r.position.y + 38.0), 21.0, 0.0, TAU, 28, lc, 2.5, true)
		var glow_a: float = 0.55 + 0.35 * sin(tnow * 3.0 + float(i))
		draw_circle(Vector2(r.position.x + 30.0, r.position.y + 34.0), 10.0, Color(lc.r, lc.g, lc.b, glow_a))
		draw_rect(Rect2(r.position.x + 21.0, r.position.y + 46.0, 18.0, 9.0), Color(0.32, 0.28, 0.24))
		Ui.ltext(self, Vector2(r.position.x + 60.0, r.position.y + 4.0), "%s  Lv.%d / %d" % [str(gd["name"]), lv, max_lv], 16, lc.lightened(0.15), Ui.serif(), 2)
		_clip_text(Vector2(r.position.x + 60.0, r.position.y + 26.0), str(gd["desc"]), c1w - 186.0, 11, Ui.TEXT)
		for k in max_lv:
			draw_rect(Rect2(r.position.x + 60.0 + k * 16.0, r.position.y + 46.0, 12.0, 7.0), lc if k < lv else Color(0.2, 0.17, 0.14))
		if i == 2:
			var slot_ok: bool = lv >= int(gd["slot_at"])
			_clip_text(Vector2(r.position.x + 60.0, r.position.y + 58.0), "Lv.%d 달성 시 도술 슬롯 +1칸 → 현재 %d칸 %s" % [int(gd["slot_at"]), p.deck_slots(), "해금!" if slot_ok else "수련 필요"], c1w - 186.0, 10, Ui.GREEN if slot_ok else Color(0.9, 0.78, 0.5))
		else:
			_clip_text(Vector2(r.position.x + 60.0, r.position.y + 58.0), ("필요 공헌도 %d" % (int(gd["cost_base"]) + lv * int(gd["cost_grow"]))) if lv < max_lv else "최고 단계 달성", c1w - 186.0, 11, Ui.GOLD if lv < max_lv else Ui.GREEN)
		var cost: int = int(gd["cost_base"]) + lv * int(gd["cost_grow"])
		var br := Rect2(r.end.x - 112.0, r.position.y + 26.0, 102.0, 40.0)
		var can: bool = lv < max_lv and p.guild_contrib >= cost
		Ui.button(self, br, "수련" if lv < max_lv else "완료", {"size": 14, "primary": can, "disabled": lv >= max_lv})
		lantern_rects.append({"rect": br, "idx": i})
	var ay := y0 + 20.0 + 3 * 100.0 + 4.0
	var ar := Rect2(c1x, ay, c1w, 182.0)
	Ui.panel(self, ar, Color(0.09, 0.10, 0.13, 0.95), Color(0.42, 0.56, 0.72), 10, 2, 0)
	Ui.ltext(self, Vector2(ar.position.x + 12.0, ar.position.y + 4.0), "문파 전장 4종", 15, Color(0.75, 0.9, 1.0), Ui.serif(), 2)
	Ui.rtext(self, Vector2(ar.end.x - 12.0, ar.position.y + 7.0), "보상: 공헌도·증표·곡옥·승급석", 9, Ui.TEXT_DIM, Ui.sans(), 1)
	var cw_ar: float = (c1w - 16.0 - 6.0) / 2.0
	for i in GameData.ARENA_ORDER.size():
		var did: String = str(GameData.ARENA_ORDER[i])
		var dd: Dictionary = GameData.DUNGEONS[did]
		var ac2: Color = dd["accent"]
		var cr := Rect2(ar.position.x + 8.0 + (i % 2) * (cw_ar + 6.0), ar.position.y + 26.0 + int(i / 2.0) * 74.0, cw_ar, 70.0)
		Ui.panel(self, cr, Color(ac2.r * 0.14, ac2.g * 0.14, ac2.b * 0.16, 0.95), Color(ac2.r, ac2.g, ac2.b, 0.6), 8, 1, 0)
		_clip_text(Vector2(cr.position.x + 8.0, cr.position.y + 4.0), str(dd["name"]), cr.size.x - 14.0, 12, ac2.lightened(0.15))
		var g2_txt: String = ("%d/%d 스테이지" % [world.arena_record(did), GameData.GARDEN_STAGE_COUNT]) if did == "arena_garden" else ("%s · %s" % [world.arena_record_text(did), ("180초 수호" if did == "arena_defense" else ("180초 쟁탈" if did == "arena_relic" else "180초 토벌"))])
		_clip_text(Vector2(cr.position.x + 8.0, cr.position.y + 26.0), g2_txt, cr.size.x - 90.0, 10, Ui.GOLD)
		var br2 := Rect2(cr.end.x - 78.0, cr.position.y + 20.0, 70.0, 30.0)
		var can2: bool = not p.dead and not world.in_dungeon()
		Ui.button(self, br2, ("단계" if did == "arena_defense" else ("연전" if did == "arena_garden" else "입장")), {"size": 11, "primary": can2, "disabled": not can2})
		guild_arena_rects.append({"rect": br2, "id": did})
	# ===== 2열: 문파 창고 + 문파 공헌 버프 =====
	var c2x := c1x + c1w + 12.0
	var c2w := 398.0
	var wh := Rect2(c2x, y0, c2w, 190.0)
	Ui.panel(self, wh, Color(0.10, 0.09, 0.075, 0.95), Color(0.55, 0.42, 0.25), 10, 2, 0)
	Ui.ltext(self, Vector2(wh.position.x + 12.0, wh.position.y + 4.0), "문파 창고 — 재물 보관 (창고 포인트 %d점)" % GameData.guild_warehouse_points(p.guild_warehouse), 15, Ui.GOLD, Ui.serif(), 2)
	for i in GameData.GUILD_WAREHOUSE_ORDER.size():
		var wk: String = str(GameData.GUILD_WAREHOUSE_ORDER[i])
		var wd: Dictionary = GameData.GUILD_WAREHOUSE[wk]
		var row := Rect2(wh.position.x + 10.0, wh.position.y + 30.0 + i * 50.0, c2w - 20.0, 44.0)
		Ui.panel(self, row, Color(0.13, 0.11, 0.09, 0.95), Color(0.42, 0.34, 0.22), 8, 1, 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(wd["icon"]))
		if ic != null:
			draw_texture_rect(ic, Rect2(row.position.x + 6.0, row.position.y + 5.0, 34.0, 34.0), false)
		_clip_text(Vector2(row.position.x + 46.0, row.position.y + 4.0), "%s  (보관 %d · %d개당 %d점)" % [str(wd["name"]), int(p.guild_warehouse.get(wk, 0)), int(wd["unit"]), int(wd["points"])], c2w - 206.0, 12, Ui.TEXT)
		_clip_text(Vector2(row.position.x + 46.0, row.position.y + 23.0), "보유 %s" % _warehouse_owned_text(p, wk), c2w - 206.0, 10, Ui.TEXT_DIM)
		var wb_btn := Rect2(row.end.x - 154.0, row.position.y + 6.0, 72.0, 32.0)
		Ui.button(self, wb_btn, "꺼내기", {"size": 11, "primary": int(p.guild_warehouse.get(wk, 0)) > 0})
		guild_withdraw_rects.append({"rect": wb_btn, "id": wk})
		var dp_btn := Rect2(row.end.x - 78.0, row.position.y + 6.0, 72.0, 32.0)
		Ui.button(self, dp_btn, "넣기", {"size": 11, "primary": _warehouse_can_deposit(p, wk)})
		guild_deposit_rects.append({"rect": dp_btn, "id": wk})
	var bfy := y0 + 198.0
	var bfr := Rect2(c2x, bfy, c2w, 316.0)
	Ui.panel(self, bfr, Color(0.10, 0.09, 0.075, 0.95), Color(0.55, 0.42, 0.25), 10, 2, 0)
	Ui.ltext(self, Vector2(bfr.position.x + 12.0, bfr.position.y + 4.0), "문파 공헌 버프 — 공헌도로 영구 활성화 (최고 Lv.5)", 15, Ui.GOLD, Ui.serif(), 2)
	for i in GameData.GUILD_BUFFS.size():
		var bd: Dictionary = GameData.GUILD_BUFFS[i]
		var blv: int = world.guild_buff_level(i)
		var maxl: int = int(bd["max"])
		var bc: Color = bd["color"]
		var r := Rect2(bfr.position.x + 10.0, bfr.position.y + 30.0 + i * 94.0, c2w - 20.0, 88.0)
		Ui.panel(self, r, Color(0.13, 0.11, 0.09, 0.95), Color(bc.r, bc.g, bc.b, 0.5), 9, 1, 0)
		draw_circle(Vector2(r.position.x + 26.0, r.position.y + 32.0), 16.0, Color(bc.r, bc.g, bc.b, 0.25))
		draw_arc(Vector2(r.position.x + 26.0, r.position.y + 32.0), 16.0, 0.0, TAU, 24, bc, 2.5, true)
		Ui.ltext(self, Vector2(r.position.x + 52.0, r.position.y + 4.0), "%s  Lv.%d / %d" % [str(bd["name"]), blv, maxl], 15, bc.lightened(0.15), Ui.serif(), 2)
		_clip_text(Vector2(r.position.x + 52.0, r.position.y + 26.0), str(bd["desc"]), c2w - 166.0, 11, Ui.TEXT)
		for k in maxl:
			draw_rect(Rect2(r.position.x + 52.0 + k * 22.0, r.position.y + 46.0, 17.0, 7.0), bc if k < blv else Color(0.2, 0.17, 0.14))
		var cost2: int = GameData.guild_buff_cost(i, blv)
		_clip_text(Vector2(r.position.x + 52.0, r.position.y + 62.0), ("비용 공헌도 %d" % cost2) if blv < maxl else "최고 단계 달성", c2w - 166.0, 11, Ui.GOLD if blv < maxl else Ui.GREEN)
		var bbr := Rect2(r.end.x - 104.0, r.position.y + 26.0, 94.0, 38.0)
		var canb: bool = blv < maxl and p.guild_contrib >= cost2
		Ui.button(self, bbr, "활성화" if blv < maxl else "완료", {"size": 12, "primary": canb, "disabled": blv >= maxl})
		guild_buff_rects.append({"rect": bbr, "idx": i})
	# ===== 3열: 분신 토벌령 + 문파 상점 =====
	var c3x := c2x + c2w + 12.0
	var c3w := PANEL.end.x - 24.0 - c3x
	var wr := Rect2(c3x, y0, c3w, 184.0)
	Ui.panel(self, wr, Color(0.10, 0.09, 0.075, 0.95), Color(0.55, 0.42, 0.25), 10, 2, 0)
	Ui.ltext(self, Vector2(wr.position.x + 12.0, wr.position.y + 4.0), "분신 토벌령 — 주간 보스 누적 딜", 15, Ui.GOLD, Ui.serif(), 2)
	Ui.rtext(self, Vector2(wr.end.x - 12.0, wr.position.y + 7.0), "분신 자동 참여 중", 10, Ui.GREEN, Ui.sans(), 1)
	var wdmg: float = p.guild_weekly_dmg
	Ui.ltext(self, Vector2(wr.position.x + 12.0, wr.position.y + 26.0), "이번 주 누적 딜  %s" % Ui.fmt(int(wdmg)), 19, Color(1.0, 0.86, 0.52), Ui.serif(), 2)
	var top_dmg: float = float(GameData.GUILD_WEEKLY_TIERS[GameData.GUILD_WEEKLY_TIERS.size() - 1]["dmg"])
	var wbar := Rect2(wr.position.x + 12.0, wr.position.y + 56.0, wr.size.x - 24.0, 9.0)
	Ui.bar(self, wbar, wdmg / top_dmg, Color(0.86, 0.62, 0.28), Color(0.04, 0.035, 0.03, 0.9), 4)
	for ti in GameData.GUILD_WEEKLY_TIERS.size():
		var td: Dictionary = GameData.GUILD_WEEKLY_TIERS[ti]
		var ty := wr.position.y + 70.0 + ti * 22.0
		var reached: bool = wdmg >= float(td["dmg"])
		draw_circle(Vector2(wr.position.x + 20.0, ty + 9.0), 4.0, Color(0.55, 0.95, 0.62) if reached else Color(0.4, 0.36, 0.3))
		_clip_text(Vector2(wr.position.x + 30.0, ty), "%s  누적 딜 %s+" % [str(td["name"]), Ui.fmt(int(td["dmg"]))], wr.size.x - 172.0, 10, Ui.TEXT if reached else Ui.TEXT_DIM)
		var rw_txt: String = "공헌 %d·강화석 %d·돌파석 %d" % [int(td["contrib"]), int(td["stones"]), int(td["break"])]
		_clip_text(Vector2(wr.end.x - 126.0, ty), rw_txt, 116.0, 9, Ui.GOLD if reached else Ui.TEXT_DIM)
	var cur_tier: int = world.guild_weekly_tier()
	var claim_r := Rect2(wr.position.x + 12.0, wr.end.y - 42.0, wr.size.x - 24.0, 32.0)
	guild_claim_rect = claim_r
	if p.guild_weekly_claimed:
		Ui.button(self, claim_r, "주간 보상 수령 완료 — 다음 주에 다시 기록", {"size": 11, "disabled": true})
	elif cur_tier < 0:
		Ui.button(self, claim_r, "누적 딜 3,000 달성 시 수령 가능", {"size": 11, "disabled": true})
	else:
		var tt: Dictionary = GameData.GUILD_WEEKLY_TIERS[cur_tier]
		Ui.button(self, claim_r, "주간 보상 수령 [%s] ▶" % str(tt["name"]), {"size": 12, "primary": true})
	var sry := y0 + 192.0
	var sr := Rect2(c3x, sry, c3w, 322.0)
	Ui.panel(self, sr, Color(0.10, 0.09, 0.075, 0.95), Color(0.55, 0.42, 0.25), 10, 2, 0)
	Ui.ltext(self, Vector2(sr.position.x + 12.0, sr.position.y + 4.0), "문파 상점 — 공헌도·증표 교환", 14, Ui.GOLD, Ui.serif(), 2)
	guild_page = clampi(guild_page, 0, 1)
	guild_shop_chip_rects.clear()
	for k in 2:
		var chip := Rect2(sr.end.x - 12.0 - (2 - k) * 96.0 + 2.0, sr.position.y + 4.0, 92.0, 26.0)
		var onp: bool = guild_page == k
		Ui.panel(self, chip, Color(0.34, 0.22, 0.08, 0.95) if onp else Color(0.13, 0.11, 0.09, 0.9), Ui.GOLD if onp else Color(0.42, 0.34, 0.22), 7, 2 if onp else 1, 0)
		Ui.ctext(self, chip, "재료 교환" if k == 0 else "특수 도술", 11, Ui.GOLD if onp else Ui.TEXT_DIM, Ui.sans(), 1)
		guild_shop_chip_rects.append({"rect": chip, "page": k})
	var colw: float = (sr.size.x - 24.0 - 6.0) / 2.0
	if guild_page == 0:
		for si in GameData.GUILD_SHOP.size():
			var sd: Dictionary = GameData.GUILD_SHOP[si]
			var col: int = si % 2
			var row2: int = int(si / 2.0)
			var cr2 := Rect2(sr.position.x + 10.0 + col * (colw + 6.0), sr.position.y + 34.0 + row2 * 72.0, colw, 66.0)
			Ui.panel(self, cr2, Color(0.13, 0.11, 0.09, 0.95), Color(0.42, 0.34, 0.22), 8, 1, 0)
			var ic2: Texture2D = _tex("res://assets/img/" + str(sd["icon"]))
			if ic2 != null:
				draw_texture_rect(ic2, Rect2(cr2.position.x + 4.0, cr2.position.y + 14.0, 38.0, 38.0), false)
			_clip_text(Vector2(cr2.position.x + 46.0, cr2.position.y + 4.0), str(sd["name"]), colw - 114.0, 12, Ui.GOLD)
			_clip_text(Vector2(cr2.position.x + 46.0, cr2.position.y + 24.0), str(sd["desc"]), colw - 114.0, 9, Ui.TEXT_DIM)
			_clip_text(Vector2(cr2.position.x + 46.0, cr2.position.y + 42.0), "공헌 %d" % int(sd["cost"]), colw - 114.0, 10, Ui.GOLD if p.guild_contrib >= int(sd["cost"]) else Ui.RED)
			var b_r := Rect2(cr2.end.x - 62.0, cr2.position.y + 16.0, 56.0, 32.0)
			Ui.button(self, b_r, "교환", {"size": 11, "primary": p.guild_contrib >= int(sd["cost"])})
			guild_shop_rects.append({"rect": b_r, "id": str(sd["id"])})
	else:
		for si2 in GameData.GUILD_SKILL_SHOP.size():
			var ss: Dictionary = GameData.GUILD_SKILL_SHOP[si2]
			var col2: int = si2 % 2
			var row3: int = int(si2 / 2.0)
			var cr3 := Rect2(sr.position.x + 10.0 + col2 * (colw + 6.0), sr.position.y + 34.0 + row3 * 132.0, colw, 124.0)
			var owned_skill: bool = p.unlocked.has(str(ss["skill"]))
			var scol: Color = ss["color"]
			Ui.panel(self, cr3, Color(0.11, 0.10, 0.12, 0.96) if not owned_skill else Color(0.09, 0.14, 0.10, 0.95), Color(scol.r, scol.g, scol.b, 0.7 if not owned_skill else 0.5), 8, 2 if not owned_skill else 1, 0)
			var ic3: Texture2D = _tex("res://assets/img/" + str(ss["icon"]))
			if ic3 != null:
				draw_texture_rect(ic3, Rect2(cr3.position.x + 6.0, cr3.position.y + 8.0, 44.0, 44.0), false, Color(1, 1, 1, 1) if not owned_skill else Color(0.6, 0.6, 0.6, 0.8))
			_clip_text(Vector2(cr3.position.x + 54.0, cr3.position.y + 4.0), str(ss["name"]), colw - 58.0, 12, scol.lightened(0.2))
			_clip_text(Vector2(cr3.position.x + 54.0, cr3.position.y + 24.0), str(ss["desc"]), colw - 60.0, 9, Ui.TEXT)
			_clip_text(Vector2(cr3.position.x + 12.0, cr3.position.y + 58.0), "공헌 %d · 증표 %d" % [int(ss["cost"]), int(ss["tokens"])], colw - 20.0, 10, Ui.GOLD if p.guild_contrib >= int(ss["cost"]) and p.sect_tokens >= int(ss["tokens"]) else Color(0.9, 0.6, 0.5))
			var can_s: bool = not owned_skill and p.guild_contrib >= int(ss["cost"]) and p.sect_tokens >= int(ss["tokens"])
			var b_r2 := Rect2(cr3.position.x + 10.0, cr3.end.y - 38.0, cr3.size.x - 20.0, 30.0)
			Ui.button(self, b_r2, "보유 중" if owned_skill else "특수 도술 해금", {"size": 11, "primary": can_s, "disabled": owned_skill})
			guild_skill_rects.append({"rect": b_r2, "id": str(ss["id"])})
		_clip_text(Vector2(sr.position.x + 12.0, sr.end.y - 18.0), "특수 도술은 문파 상점 또는 도술 조각 교환(3개)으로도 해금됩니다", sr.size.x - 24.0, 9, Ui.TEXT_DIM)

func _draw_shop(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 86.0
	# v0.5.0 — 엽전 상점(잡화상 복이) ↔ 금전 상점(금전상 금옥) 전환 칩
	shop_chip_rects.clear()
	shop_mode = clampi(shop_mode, 0, 2)
	var shop_labels: Array = ["잡화상 복이 · 엽전 상점", "금전상 금옥 · 금전 상점", "환전소 · 금전 → 엽전"]
	for k in 3:
		var chip := Rect2(px + k * 248.0, py - 4.0, 240.0, 36.0)
		var on: bool = shop_mode == k
		Ui.panel(self, chip, Color(0.34, 0.22, 0.08, 0.95) if on else Color(0.12, 0.10, 0.085, 0.9), Ui.GOLD if on else Color(0.42, 0.34, 0.22), 9, 2 if on else 1, 0)
		Ui.ctext(self, chip, str(shop_labels[k]), 13, Ui.GOLD if on else Ui.TEXT_DIM, Ui.serif() if on else Ui.sans(), 1)
		shop_chip_rects.append({"rect": chip, "mode": k})
	if shop_mode == 0:
		Ui.ltext(self, Vector2(px + 764.0, py + 2.0), "잡화상 복이 — 엽전 상점", 14, Ui.TEXT_DIM)
		var defs: Array = [
			{"id": "hp", "name": "체력 물약", "desc": "체력 45%를 즉시 회복", "price": 40, "icon": "loot_hp.png"},
			{"id": "mp", "name": "마나 물약", "desc": "마나 50%를 즉시 회복", "price": 40, "icon": "loot_mp.png"},
			{"id": "skill", "name": "도술서 (미보유 도술 1종 해금)", "desc": "아직 배우지 않은 도술 1종을 무작위로 습득", "price": 300, "icon": "sk_skylight.png"},
			{"id": "talisman", "name": "부적 봉투 (고급 이상)", "desc": "월토끼·연꽃·도깨비·나비·봉황 중 1종", "price": 180, "icon": "tal_dokkaebi.png"},
			{"id": "dye", "name": "외형 염색약 (미보유 외형 1종)", "desc": "능력치 없는 순수 외형을 해금", "price": 500, "icon": "icon_armor.png"},
			{"id": "relic", "name": "신기 조각 2개 (태고의 유물 파편)", "desc": "신기 해금(★1)·승급(★1~★5)에 쓰이는 조각 2개", "price": 600, "icon": "relic_shard.png"},
		]
		for i in defs.size():
			var d: Dictionary = defs[i]
			var r := Rect2(px + 20.0, py + 42.0 + i * 88.0, 1130.0, 78.0)
			Ui.panel(self, r, Color(0.11, 0.09, 0.075, 0.95), Color(0.42, 0.34, 0.22), 12, 1, 0)
			var ic: Texture2D = _tex("res://assets/img/" + str(d["icon"]))
			if ic != null:
				draw_texture_rect(ic, Rect2(r.position.x + 12.0, r.position.y + 9.0, 60.0, 60.0), false)
			Ui.ltext(self, Vector2(r.position.x + 88.0, r.position.y + 8.0), str(d["name"]), 21, Ui.GOLD, Ui.serif(), 2)
			Ui.ltext(self, Vector2(r.position.x + 88.0, r.position.y + 40.0), str(d["desc"]), 14, Ui.TEXT_DIM)
			var br := Rect2(r.end.x - 190.0, r.position.y + 13.0, 172.0, 52.0)
			Ui.button(self, br, "%s 엽전 구매" % Ui.fmt(int(d["price"])), {"size": 19, "primary": p.gold >= int(d["price"])})
			shop_rects.append({"rect": r, "id": str(d["id"])})
	elif shop_mode == 1:
		Ui.ltext(self, Vector2(px + 764.0, py + 2.0), "금전상 금옥 — 보유 금전 %d" % p.gold_coin, 14, Ui.TEXT_DIM)
		for i in GameData.GOLD_SHOP.size():
			var gd: Dictionary = GameData.GOLD_SHOP[i]
			var col: int = i % 2
			var row: int = int(i / 2.0)
			var r2 := Rect2(px + 20.0 + col * 570.0, py + 42.0 + row * 138.0, 556.0, 126.0)
			var afford: bool = p.gold_coin >= int(gd["price"])
			Ui.panel(self, r2, Color(0.11, 0.095, 0.065, 0.96), Color(0.62, 0.5, 0.24, 0.9 if afford else 0.4), 12, 2 if afford else 1, 0)
			var ic2: Texture2D = _tex("res://assets/img/" + str(gd["icon"]))
			if ic2 != null:
				draw_texture_rect(ic2, Rect2(r2.position.x + 12.0, r2.position.y + 28.0, 68.0, 68.0), false)
			Ui.ltext(self, Vector2(r2.position.x + 92.0, r2.position.y + 10.0), str(gd["name"]), 22, Ui.GOLD, Ui.serif(), 2)
			Ui.ltext(self, Vector2(r2.position.x + 92.0, r2.position.y + 44.0), str(gd["desc"]), 14, Ui.TEXT_DIM)
			Ui.ltext(self, Vector2(r2.position.x + 92.0, r2.position.y + 68.0), "보유 금전 %d  ·  %s" % [p.gold_coin, "구매 가능" if afford else "금전 부족"], 13, Ui.GREEN if afford else Color(0.9, 0.55, 0.45), Ui.sans(), 1)
			var br2 := Rect2(r2.end.x - 164.0, r2.position.y + 38.0, 150.0, 50.0)
			Ui.button(self, br2, "금전 %d 구매" % int(gd["price"]), {"size": 17, "primary": afford, "disabled": not afford})
			shop_rects.append({"rect": br2, "id": str(gd["id"])})
	else:
		# v0.6.0 — 환전소: 금전 1 = 엽전 300 (단방향)
		Ui.ltext(self, Vector2(px + 764.0, py + 2.0), "환전소 — 금전 1 = 엽전 %d 단방향  ·  보유 금전 %d · 엽전 %s" % [world.EXCHANGE_GOLD_PER_COIN, p.gold_coin, Ui.fmt(p.gold)], 14, Ui.TEXT_DIM)
		var er := Rect2(px + 20.0, py + 42.0, 1130.0, 120.0)
		Ui.panel(self, er, Color(0.10, 0.095, 0.08, 0.96), Color(0.72, 0.58, 0.26), 12, 2, 0)
		var gic: Texture2D = _tex("res://assets/img/icon_geumjeon.png")
		if gic != null:
			draw_texture_rect(gic, Rect2(er.position.x + 18.0, er.position.y + 24.0, 70.0, 70.0), false)
		Ui.ltext(self, Vector2(er.position.x + 104.0, er.position.y + 14.0), "금전 → 엽전 환전 (1 금전 = %d 엽전)" % world.EXCHANGE_GOLD_PER_COIN, 22, Ui.GOLD, Ui.serif(), 2)
		Ui.ltext(self, Vector2(er.position.x + 104.0, er.position.y + 50.0), "문파·보스·비경·거래소에서 모은 금전을 엽전으로 바꿔 강화·상점에 사용하세요. 단방향(엽전 → 금전 불가) 교환입니다.", 14, Ui.TEXT_DIM)
		Ui.ltext(self, Vector2(er.position.x + 104.0, er.position.y + 78.0), "보유 금전 %d개 → 최대 환전 시 엽전 +%s" % [p.gold_coin, Ui.fmt(p.gold_coin * world.EXCHANGE_GOLD_PER_COIN)], 15, Color(1.0, 0.88, 0.55), Ui.sans(), 1)
		exchange_rects.clear()
		var ex_amts: Array = [1, 5, 10]
		for xi in ex_amts.size():
			var cn: int = int(ex_amts[xi])
			var xb := Rect2(px + 20.0 + xi * 380.0, py + 180.0, 366.0, 64.0)
			var xcan: bool = p.gold_coin >= cn
			Ui.button(self, xb, "%d 금전 환전 → 엽전 +%s" % [cn, Ui.fmt(cn * world.EXCHANGE_GOLD_PER_COIN)], {"size": 18, "primary": xcan, "disabled": not xcan})
			exchange_rects.append({"rect": xb, "coins": cn})
		Ui.ctext(self, Rect2(px + 20.0, py + 262.0, 1130.0, 24.0), "환전된 엽전은 즉시 보유 엽전에 합산됩니다 · 보유 엽전 %s" % Ui.fmt(p.gold), 14, Color(0.9, 0.85, 0.7))

# =====================================================================
#  v0.3.0 — 대장간 · 거래소 · 비경 탭
# =====================================================================

func _fmt_mmss(sec: float) -> String:
	var s: int = maxi(0, int(ceil(sec)))
	return "%02d:%02d" % [int(s / 60.0), s % 60]

func _yd_owned_text(p: Player) -> String:
	return "하급 %d · 중급 %d · 상급 %d" % [int(p.yeongdan.get("low", 0)), int(p.yeongdan.get("mid", 0)), int(p.yeongdan.get("high", 0))]

func _draw_forge(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	Ui.ltext(self, Vector2(px, py), "대장간 — 제작 도안으로 희귀·영웅·전설 제작 · 전설 → 신화 승급", 20, Ui.GOLD, Ui.serif(), 2)
	var total_bp := 0
	for bpid in p.blueprints.keys():
		total_bp += int(p.blueprints[bpid])
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "도안 %d장 · 신화 승급석 %d · 곡옥 %d%s" % [total_bp, p.myth_stones, p.gokok, ("  ·  " + forge_msg) if forge_msg != "" else ""], 15, Color(1.0, 0.86, 0.52) if forge_msg == "" else Ui.GREEN, Ui.sans(), 2)
	forge_rarity = clampi(forge_rarity, 2, 4)
	forge_chip_rects.clear()
	for i in GameData.BP_RARITIES.size():
		var r: int = int(GameData.BP_RARITIES[i])
		var cr := Rect2(px + i * 176.0, py + 34.0, 168.0, 40.0)
		var on: bool = r == forge_rarity and not forge_myth_mode
		var rc: Color = GameData.RARITY_COLORS[r]
		Ui.panel(self, cr, Color(rc.r * 0.28, rc.g * 0.28, rc.b * 0.28, 0.95) if on else Color(0.11, 0.095, 0.08, 0.9), rc if on else Color(0.42, 0.36, 0.28), 9, 2 if on else 1, 0)
		Ui.ctext(self, cr, "%s 등급 (금전 %d~)" % [GameData.RARITY_NAMES[r], int(GameData.BP_COST[r]["coin"])], 15, rc.lightened(0.2) if on else Ui.TEXT_DIM, Ui.serif() if on else Ui.sans(), 1)
		forge_chip_rects.append({"rect": cr, "rarity": r})
	# v0.8.0 — 전설 → 신화 승급 토글 칩
	forge_myth_rect = Rect2(px + 1010.0, py + 34.0, 166.0, 40.0)
	var mon_m: bool = forge_myth_mode
	Ui.panel(self, forge_myth_rect, Color(0.28, 0.14, 0.3, 0.96) if mon_m else Color(0.11, 0.095, 0.08, 0.9), GameData.MYTH_FRAME_PURPLE if mon_m else Color(0.42, 0.36, 0.28), 9, 2 if mon_m else 1, 0)
	Ui.ctext(self, forge_myth_rect, "★ 신화 승급", 15, Color(1.0, 0.82, 0.96) if mon_m else Ui.TEXT_DIM, Ui.serif() if mon_m else Ui.sans(), 1)
	if forge_myth_mode:
		_draw_forge_myth(p, px, py)
		return
	# v0.6.0 — 영웅/전설 제작 세트 특화 선택 (요귀 사냥꾼 / 전장 투사)
	if not GameData.GEAR_SETS.has(forge_set):
		forge_set = "hunt"
	forge_set_rects.clear()
	for si in GameData.GEAR_SET_ORDER.size():
		var sk: String = str(GameData.GEAR_SET_ORDER[si])
		var sd: Dictionary = GameData.GEAR_SETS[sk]
		var scr := Rect2(px + 540.0 + si * 210.0, py + 34.0, 202.0, 40.0)
		var son: bool = forge_set == sk
		var scc: Color = sd["color"]
		Ui.panel(self, scr, Color(scc.r * 0.24, scc.g * 0.24, scc.b * 0.24, 0.95) if son else Color(0.11, 0.095, 0.08, 0.9), scc if son else Color(0.42, 0.36, 0.28), 9, 2 if son else 1, 0)
		Ui.ctext(self, scr, "세트: %s" % str(sd["name"]), 14, scc.lightened(0.2) if son else Ui.TEXT_DIM, Ui.serif() if son else Ui.sans(), 1)
		forge_set_rects.append({"rect": scr, "id": sk})
	forge_btn_rects.clear()
	var pool: Array = GameData.blueprint_pool(forge_rarity)
	var ilvl: int = GameData.blueprint_ilvl(forge_rarity, p.level)
	for i in pool.size():
		var bpid: String = str(pool[i])
		var bd: Dictionary = GameData.blueprint_def(bpid)
		var col: int = i % 3
		var row: int = int(i / 3.0)
		var cw := 378.0
		var ch := 158.0
		var cr := Rect2(px + col * (cw + 12.0), py + 86.0 + row * (ch + 10.0), cw, ch)
		var rc2: Color = bd["color"]
		var owned: int = world.blueprint_owned(bpid)
		var can: bool = world.can_craft(bpid)
		Ui.panel(self, cr, Color(0.105, 0.09, 0.075, 0.95), Color(rc2.r, rc2.g, rc2.b, 0.85 if owned > 0 else 0.35), 12, 2 if owned > 0 else 1, 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(bd["icon"]))
		if ic != null:
			draw_texture_rect(ic, Rect2(cr.position.x + 10.0, cr.position.y + 10.0, 50.0, 50.0), false)
		Ui.ltext(self, Vector2(cr.position.x + 68.0, cr.position.y + 6.0), str(bd["name"]), 17, rc2.lightened(0.15), Ui.serif(), 2)
		Ui.ltext(self, Vector2(cr.position.x + 68.0, cr.position.y + 30.0), "도안 보유 %d  ·  제작 Lv.%d" % [owned, ilvl], 12, Ui.GOLD if owned > 0 else Ui.TEXT_DIM, Ui.sans(), 1)
		var prv: Dictionary = GameData.gear_preview(str(bd["slot"]), forge_rarity, ilvl, str(bd.get("weapon_type", "")))
		_clip_text(Vector2(cr.position.x + 12.0, cr.position.y + 64.0), GameData.gear_summary(prv), cr.size.x - 24.0, 11, Ui.TEXT)
		var cst: Dictionary = bd["cost"]
		var need_txt: String = "엽전 %s · 강화석 %d · 돌파석 %d · 금전 %d" % [Ui.fmt(int(cst["gold"])), int(cst["stones"]), int(cst["break"]), int(cst["coin"])]
		_clip_text(Vector2(cr.position.x + 12.0, cr.position.y + 84.0), need_txt, cr.size.x - 104.0, 12, Ui.TEXT_DIM)
		if owned < 1:
			_clip_text(Vector2(cr.position.x + 12.0, cr.position.y + 112.0), "도안 필요 — 보스·비경·문파·거래소에서 획득", cr.size.x - 24.0, 11, Color(0.85, 0.6, 0.5))
		elif not can:
			_clip_text(Vector2(cr.position.x + 12.0, cr.position.y + 112.0), "재료 부족", cr.size.x - 24.0, 11, Color(0.9, 0.55, 0.45))
		else:
			var set_tag: String = ""
			if forge_rarity >= 3:
				set_tag = " · [%s] 세트" % str(GameData.GEAR_SETS[forge_set]["name"])
			_clip_text(Vector2(cr.position.x + 12.0, cr.position.y + 112.0), "제작 가능 — 귀속 장비%s" % set_tag, cr.size.x - 24.0, 11, Ui.GREEN)
		var br := Rect2(cr.end.x - 88.0, cr.end.y - 46.0, 78.0, 36.0)
		Ui.button(self, br, "제작", {"size": 15, "primary": can, "disabled": owned < 1})
		forge_btn_rects.append({"rect": br, "id": bpid})

## v0.8.0 — 신화 등급 전용 적금/보라빛 2중 프레임
func _gear_card_frame(rect: Rect2, rarity: int, selected: bool, radius: int = 10) -> void:
	if rarity >= GameData.MYTH_RARITY:
		Ui.panel(self, rect, Color(0.16, 0.09, 0.2, 0.98) if selected else Color(0.115, 0.075, 0.15, 0.97), GameData.MYTH_FRAME_PURPLE, radius, 3, 4)
		Ui.panel(self, rect.grow(-3.5), Color(0, 0, 0, 0), GameData.MYTH_FRAME_GOLD, maxi(4, radius - 3), 2, 0)
	else:
		var rc2: Color = GameData.RARITY_COLORS[clampi(rarity, 0, GameData.RARITY_COLORS.size() - 1)]
		Ui.panel(self, rect, Color(0.16, 0.13, 0.1, 0.96) if selected else Color(0.13, 0.11, 0.09, 0.95), Ui.GOLD if selected else rc2.darkened(0.25), radius, 3 if selected else 2, 0)

## v0.8.0 — 대장간 [전설 → 신화 승급] 화면
func _draw_forge_myth(p: Player, px: float, py: float) -> void:
	_clip_text(Vector2(px + 592.0, py + 42.0), "전설 1개 + 신화 승급석 %d + 곡옥 %d → 신화 (투자 유지)" % [int(GameData.MYTH_COST["myth_stones"]), int(GameData.MYTH_COST["gokok"])], 452.0, 14, Color(0.9, 0.78, 1.0))
	var cands: Array = world.myth_candidates()
	forge_myth_btn_rects.clear()
	forge_myth_prev = Rect2()
	forge_myth_next = Rect2()
	if cands.is_empty():
		Ui.panel(self, Rect2(px, py + 86.0, PANEL.size.x - 48.0, 150.0), Color(0.09, 0.075, 0.11, 0.95), Color(0.62, 0.42, 0.86), 12, 1, 0)
		Ui.ctext(self, Rect2(px, py + 86.0, PANEL.size.x - 48.0, 110.0), "승급할 전설 등급 장비가 없습니다\n보스·전설 도안 제작·거래소에서 전설 장비를 마련하세요 (TEST [신화 장비 6부위 지급]으로 확인 가능)", 16, Ui.TEXT_DIM)
	else:
		var per_page := 6
		var pages: int = maxi(1, int(ceil(float(cands.size()) / float(per_page))))
		forge_myth_page = clampi(forge_myth_page, 0, pages - 1)
		var cw := 378.0
		var ch := 190.0
		var can_promo: bool = world.can_promote_myth()
		for ci in per_page:
			var idx: int = forge_myth_page * per_page + ci
			if idx >= cands.size():
				break
			var cd: Dictionary = cands[idx]
			var it: Dictionary = cd["item"]
			var col: int = ci % 3
			var row: int = int(ci / 3.0)
			var cr := Rect2(px + col * (cw + 12.0), py + 86.0 + row * (ch + 10.0), cw, ch)
			var rc: Color = GameData.RARITY_COLORS[4]
			Ui.panel(self, cr, Color(0.12, 0.09, 0.075, 0.96), Color(rc.r, rc.g, rc.b, 0.8), 12, 2, 0)
			var ic: Texture2D = _tex("res://assets/img/" + str(GameData.GEAR_ICONS.get(str(it["slot"]), "icon_weapon.png")))
			if ic != null:
				draw_texture_rect(ic, Rect2(cr.position.x + 10.0, cr.position.y + 10.0, 48.0, 48.0), false)
			Ui.ltext(self, Vector2(cr.position.x + 64.0, cr.position.y + 4.0), "[전설] %s" % GameData.gear_display_name(it), 16, rc.lightened(0.15), Ui.serif(), 2)
			Ui.ltext(self, Vector2(cr.position.x + 64.0, cr.position.y + 26.0), "%s · %s  ·  ilvl %d" % [GameData.gear_type_label(it), ("장착 중" if str(cd["src"]) == "eq" else "가방"), int(it.get("ilvl", 1))], 11, Ui.TEXT_DIM, Ui.sans(), 1)
			_clip_text(Vector2(cr.position.x + 12.0, cr.position.y + 58.0), GameData.gear_summary(it), cr.size.x - 24.0, 11, Ui.TEXT)
			# 승급 후 신화 미리보기 (고유 옵션 + 스탯 상승)
			var prev: Dictionary = (it as Dictionary).duplicate(true)
			GameData.promote_gear_to_mythic(prev)
			_clip_text(Vector2(cr.position.x + 12.0, cr.position.y + 78.0), "→ [신화] %s" % GameData.gear_summary(prev), cr.size.x - 24.0, 11, Color(1.0, 0.82, 0.96))
			Ui.panel(self, Rect2(cr.position.x + 10.0, cr.position.y + 100.0, cr.size.x - 20.0, 40.0), Color(0.2, 0.12, 0.24, 0.9), Color(0.72, 0.44, 0.9, 0.7), 7, 1, 0)
			_clip_text(Vector2(cr.position.x + 18.0, cr.position.y + 104.0), "고유: %s" % GameData.mythic_unique_text(str(it.get("slot", ""))), cr.size.x - 28.0, 11, Color(0.96, 0.8, 1.0))
			Ui.ltext(self, Vector2(cr.position.x + 18.0, cr.position.y + 122.0), "필요: 신화 승급석 %d · 곡옥 %d" % [int(GameData.MYTH_COST["myth_stones"]), int(GameData.MYTH_COST["gokok"])], 10, Ui.GOLD if can_promo else Color(0.95, 0.58, 0.48))
			var br := Rect2(cr.end.x - 118.0, cr.end.y - 52.0, 108.0, 42.0)
			Ui.button(self, br, "신화 승급", {"size": 14, "primary": can_promo})
			forge_myth_btn_rects.append({"rect": br, "src": str(cd["src"]), "key": str(cd["key"])})
		if pages > 1:
			forge_myth_prev = Rect2(px, py + 84.0 + 2.0 * (ch + 10.0) + 4.0, 120.0, 32.0)
			forge_myth_next = Rect2(px + 132.0, py + 84.0 + 2.0 * (ch + 10.0) + 4.0, 120.0, 32.0)
			Ui.button(self, forge_myth_prev, "◀ 이전", {"size": 13, "disabled": forge_myth_page <= 0})
			Ui.button(self, forge_myth_next, "다음 ▶", {"size": 13, "disabled": forge_myth_page >= pages - 1})
			Ui.ltext(self, Vector2(px + 264.0, py + 88.0 + 2.0 * (ch + 10.0)), "%d / %d 페이지 · 후보 %d개" % [forge_myth_page + 1, pages, cands.size()], 12, Ui.TEXT_DIM)
	# 신화 세트 효과 안내
	var info_r := Rect2(px, py + 486.0, PANEL.size.x - 48.0, 104.0)
	Ui.panel(self, info_r, Color(0.09, 0.07, 0.12, 0.95), Color(0.72, 0.44, 0.9, 0.75), 12, 2, 0)
	Ui.ltext(self, Vector2(info_r.position.x + 16.0, info_r.position.y + 6.0), "신화 전용 세트 [신화 여명] — 부위 고유 옵션 + 2 / 4 / 6세트", 16, Color(0.96, 0.78, 1.0), Ui.serif(), 2)
	var tiers: Array = GameData.GEAR_SETS["myth"]["tiers"]
	for ti in tiers.size():
		var td: Dictionary = tiers[ti]
		Ui.ltext(self, Vector2(info_r.position.x + 16.0 + ti * 400.0, info_r.position.y + 34.0), "%d세트: %s" % [int(td["count"]), str(td["desc"])], 13, Ui.GOLD if ti < 2 else Color(1.0, 0.72, 0.5))
	Ui.ltext(self, Vector2(info_r.position.x + 16.0, info_r.position.y + 62.0), "고유 옵션 — 무기: %s  /  법의: %s  /  투구: %s" % [str(GameData.MYTH_UNIQUES["weapon"]["desc"]), str(GameData.MYTH_UNIQUES["armor"]["desc"]), str(GameData.MYTH_UNIQUES["helm"]["desc"])], 12, Color(0.86, 0.8, 0.95))
	Ui.ltext(self, Vector2(info_r.position.x + 16.0, info_r.position.y + 80.0), "장갑: %s  /  팔찌: %s  /  허리띠: %s" % [str(GameData.MYTH_UNIQUES["gloves"]["desc"]), str(GameData.MYTH_UNIQUES["bracelet"]["desc"]), str(GameData.MYTH_UNIQUES["belt"]["desc"])], 12, Color(0.86, 0.8, 0.95))

func _draw_market(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	Ui.ltext(self, Vector2(px, py), "금전 거래소 — 비귀속 장비·도안·돌파석·영단 등록·구매 (시뮬레이션)", 20, Ui.GOLD, Ui.serif(), 2)
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "보유 금전  %d  ·  판매 수수료 5%%" % p.gold_coin, 16, Color(1.0, 0.84, 0.4), Ui.sans(), 2)
	# ---- 좌측: 구매 매물 ----
	var lw := 640.0
	var lx := px
	var ly := py + 40.0
	Ui.ltext(self, Vector2(lx, ly), "구매 — 거래소 매물 (%d건 · %s 후 새 매물)" % [world.market_listings.size(), _fmt_mmss(world.market_refresh_t)], 14, Ui.TEXT_DIM)
	market_buy_rects.clear()
	for i in world.market_listings.size():
		if i >= 6:
			break
		var l: Dictionary = world.market_listings[i]
		var rr := Rect2(lx, ly + 26.0 + i * 78.0, lw, 70.0)
		var lc: Color = l.get("color", Ui.TEXT)
		Ui.panel(self, rr, Color(0.11, 0.095, 0.08, 0.95), Color(lc.r, lc.g, lc.b, 0.55), 10, 1, 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(l.get("icon", "loot_coin.png")))
		if ic != null:
			draw_texture_rect(ic, Rect2(rr.position.x + 8.0, rr.position.y + 10.0, 50.0, 50.0), false)
		_clip_text(Vector2(rr.position.x + 68.0, rr.position.y + 4.0), str(l.get("name", "")), rr.size.x - 68.0 - 138.0, 16, lc.lightened(0.2))
		_clip_text(Vector2(rr.position.x + 68.0, rr.position.y + 25.0), str(l.get("desc", "")), rr.size.x - 68.0 - 138.0, 11, Ui.TEXT_DIM)
		var price: int = int(l.get("price", 0))
		Ui.ltext(self, Vector2(rr.position.x + 68.0, rr.position.y + 42.0), "%d 금전" % price, 15, Color(1.0, 0.8, 0.3) if p.gold_coin >= price else Ui.RED, Ui.sans(), 2)
		var br := Rect2(rr.end.x - 120.0, rr.position.y + 14.0, 108.0, 42.0)
		Ui.button(self, br, "구매", {"size": 16, "primary": p.gold_coin >= price})
		market_buy_rects.append({"rect": br, "id": str(l.get("id", ""))})
	if world.market_listings.is_empty():
		Ui.panel(self, Rect2(lx, ly + 26.0, lw, 110.0), Color(0.09, 0.08, 0.07, 0.9), Color(0.4, 0.34, 0.24), 10, 1, 0)
		Ui.ctext(self, Rect2(lx, ly + 26.0, lw, 110.0), "모든 매물이 거래되었습니다 — [매물 새로고침] 또는 잠시 후 새 매물이 등록됩니다", 14, Ui.TEXT_DIM)
	market_refresh_rect = Rect2(lx, ly + 26.0 + 6.0 * 78.0 + 4.0, 220.0, 38.0)
	Ui.button(self, market_refresh_rect, "매물 새로고침", {"size": 15})
	Ui.ltext(self, Vector2(lx + 236.0, ly + 26.0 + 6.0 * 78.0 + 12.0), "금전 획득: 보스 · 문파 주간보상 · 비경 · 거래소 판매", 12, Ui.TEXT_DIM)
	# ---- 우측: 판매 등록 ----
	var rx := lx + lw + 16.0
	var rw := PANEL.end.x - 26.0 - rx
	var ry := ly + 26.0
	var gr := Rect2(rx, ry, rw, 290.0)
	Ui.panel(self, gr, Color(0.10, 0.09, 0.075, 0.95), Color(0.55, 0.42, 0.25), 12, 2, 0)
	Ui.ltext(self, Vector2(gr.position.x + 14.0, gr.position.y + 8.0), "비귀속 장비 등록", 16, Ui.GOLD, Ui.serif(), 2)
	Ui.ltext(self, Vector2(gr.position.x + 150.0, gr.position.y + 12.0), "필드 드랍 · 미강화만", 11, Ui.TEXT_DIM, Ui.sans(), 2)
	market_sell_gear_rects.clear()
	var idxs: Array = world.market_sellable_gear_indices()
	var per_page := 3
	var pages: int = maxi(1, int(ceil(float(idxs.size()) / float(per_page))))
	market_gear_page = clampi(market_gear_page, 0, pages - 1)
	market_page_prev = Rect2(gr.end.x - 190.0, gr.position.y + 8.0, 30.0, 26.0)
	market_page_next = Rect2(gr.end.x - 58.0, gr.position.y + 8.0, 30.0, 26.0)
	if idxs.size() > per_page:
		Ui.panel(self, market_page_prev, Color(0.14, 0.11, 0.09, 0.95), Color(0.5, 0.4, 0.26), 6, 1, 0)
		Ui.ctext(self, market_page_prev, "◀", 13, Ui.TEXT)
		Ui.panel(self, market_page_next, Color(0.14, 0.11, 0.09, 0.95), Color(0.5, 0.4, 0.26), 6, 1, 0)
		Ui.ctext(self, market_page_next, "▶", 13, Ui.TEXT)
		Ui.ltext(self, Vector2(gr.end.x - 122.0, gr.position.y + 12.0), "%d/%d" % [market_gear_page + 1, pages], 12, Ui.TEXT)
	if idxs.is_empty():
		Ui.ctext(self, Rect2(gr.position.x + 10.0, gr.position.y + 80.0, gr.size.x - 20.0, 60.0), "등록 가능한 비귀속 장비가 없습니다\n(필드 드랍 · 미강화 장비만 거래 가능)", 13, Ui.TEXT_DIM)
	else:
		for pi in per_page:
			var li: int = market_gear_page * per_page + pi
			if li >= idxs.size():
				break
			var gidx: int = int(idxs[li])
			var it: Dictionary = p.gear_inv[gidx]
			var rc: Color = GameData.RARITY_COLORS[int(it["rarity"])]
			var row_r := Rect2(gr.position.x + 10.0, gr.position.y + 38.0 + pi * 84.0, gr.size.x - 20.0, 76.0)
			Ui.panel(self, row_r, Color(0.13, 0.11, 0.09, 0.95), Color(rc.r, rc.g, rc.b, 0.45), 9, 1, 0)
			var ic2: Texture2D = _tex("res://assets/img/" + str(GameData.GEAR_ICONS.get(str(it["slot"]), "icon_weapon.png")))
			if ic2 != null:
				draw_texture_rect(ic2, Rect2(row_r.position.x + 6.0, row_r.position.y + 14.0, 46.0, 46.0), false)
			_clip_text(Vector2(row_r.position.x + 58.0, row_r.position.y + 6.0), "%s [+0]" % str(it["name"]), row_r.size.x - 58.0 - 92.0, 14, rc.lightened(0.15))
			_clip_text(Vector2(row_r.position.x + 58.0, row_r.position.y + 28.0), GameData.gear_summary(it), row_r.size.x - 58.0 - 92.0, 10, Ui.TEXT_DIM)
			Ui.ltext(self, Vector2(row_r.position.x + 58.0, row_r.position.y + 46.0), "예상 %d 금전" % GameData.market_gear_price(it), 14, Color(1.0, 0.8, 0.3), Ui.sans(), 1)
			var sbr := Rect2(row_r.end.x - 80.0, row_r.position.y + 18.0, 74.0, 38.0)
			Ui.button(self, sbr, "등록", {"size": 14, "primary": true})
			market_sell_gear_rects.append({"rect": sbr, "idx": gidx})
	# 빠른 등록 (도안·돌파석·영단)
	var qr := Rect2(rx, ry + 298.0, rw, 146.0)
	Ui.panel(self, qr, Color(0.10, 0.09, 0.075, 0.95), Color(0.55, 0.42, 0.25), 12, 2, 0)
	Ui.ltext(self, Vector2(qr.position.x + 14.0, qr.position.y + 8.0), "도안 · 재료 빠른 등록", 16, Ui.GOLD, Ui.serif(), 2)
	market_quick_rects.clear()
	var best_bp: String = world.market_best_blueprint()
	var best_bp_cnt := 0
	var best_bp_name := "보유 도안 없음"
	if best_bp != "":
		best_bp_cnt = world.blueprint_owned(best_bp)
		best_bp_name = str(GameData.blueprint_def(best_bp)["bp_name"])
	var best_yd: String = world.market_best_yeongdan_tier()
	var quick_defs: Array = [
		{"id": "blueprint", "name": "제작 도안", "sub": "%s ×%d" % [best_bp_name, best_bp_cnt], "can": best_bp != "", "price": GameData.market_bp_price(best_bp) if best_bp != "" else 0},
		{"id": "breakstone", "name": "돌파석", "sub": "보유 %d개" % p.break_stones, "can": p.break_stones >= 1, "price": GameData.MARKET_COIN_BREAK},
		{"id": "yeongdan", "name": "영단", "sub": _yd_owned_text(p), "can": best_yd != "", "price": int(GameData.MARKET_COIN_YEONGDAN.get(best_yd, 0))},
	]
	for qi in quick_defs.size():
		var qd: Dictionary = quick_defs[qi]
		var cw2: float = (qr.size.x - 28.0) / 3.0 - 6.0
		var cr := Rect2(qr.position.x + 14.0 + qi * (cw2 + 9.0), qr.position.y + 34.0, cw2, 104.0)
		Ui.panel(self, cr, Color(0.13, 0.11, 0.09, 0.95), Color(0.42, 0.34, 0.22), 9, 1, 0)
		Ui.ltext(self, Vector2(cr.position.x + 10.0, cr.position.y + 4.0), str(qd["name"]), 15, Ui.GOLD, Ui.serif(), 1)
		_clip_text(Vector2(cr.position.x + 10.0, cr.position.y + 25.0), str(qd["sub"]), cr.size.x - 20.0, 11, Ui.TEXT_DIM)
		if bool(qd["can"]):
			Ui.ltext(self, Vector2(cr.position.x + 10.0, cr.position.y + 42.0), "%d 금전 예상" % int(qd["price"]), 13, Color(1.0, 0.8, 0.3), Ui.sans(), 1)
		var qbr := Rect2(cr.position.x + 10.0, cr.end.y - 36.0, cr.size.x - 20.0, 30.0)
		Ui.button(self, qbr, "등록", {"size": 13, "primary": bool(qd["can"]), "disabled": not bool(qd["can"])})
		market_quick_rects.append({"rect": qbr, "id": str(qd["id"])})
	# 판매 대기
	var pr := Rect2(rx, ry + 452.0, rw, 72.0)
	Ui.panel(self, pr, Color(0.10, 0.09, 0.075, 0.95), Color(0.55, 0.42, 0.25), 12, 2, 0)
	Ui.ltext(self, Vector2(pr.position.x + 14.0, pr.position.y + 5.0), "판매 대기 — 곧 구매자가 나타납니다", 14, Ui.GOLD, Ui.serif(), 2)
	if world.market_pending.is_empty():
		_clip_text(Vector2(pr.position.x + 14.0, pr.position.y + 34.0), "등록한 매물이 없습니다. 비귀속 장비·도안·돌파석·영단을 금전으로 바꿔 보세요.", pr.size.x - 28.0, 12, Ui.TEXT_DIM)
	else:
		for pi in world.market_pending.size():
			if pi >= 2:
				break
			var pd2: Dictionary = world.market_pending[pi]
			_clip_text(Vector2(pr.position.x + 14.0, pr.position.y + 30.0 + pi * 20.0), "%s  →  %d 금전  (%.0f초 후 판매)" % [str(pd2.get("name", "")), int(pd2.get("price", 0)), maxf(0.0, float(pd2.get("t", 0.0)))], pr.size.x - 28.0, 12, Ui.TEXT)
		if world.market_pending.size() > 2:
			Ui.rtext(self, Vector2(pr.end.x - 14.0, pr.position.y + 7.0), "외 %d건" % (world.market_pending.size() - 2), 11, Ui.TEXT_DIM)

func _draw_dungeon_tab(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	Ui.ltext(self, Vector2(px, py), "비경 · 문파 전장 · 이면 사냥터 — 인스턴스 3종 · 전장 4종(미혹의 정원) · 무한 도전 1~20단계", 19, Ui.GOLD, Ui.serif(), 2)
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "최고 기록  ·  화염 %d웨이브 · 소굴 %d처치 · 탑 %d층" % [int(p.dungeon_best.get("flame", 0)), int(p.dungeon_best.get("den", 0)), p.tower_best], 14, Color(1.0, 0.85, 0.55), Ui.sans(), 2)
	dn_chip_rects.clear()
	dn_mode = clampi(dn_mode, 0, 2)
	var chip_names: Array = ["비경 3종", "문파 전장 4종", "이면 사냥터"]
	for k in 3:
		var cr := Rect2(px + k * 186.0, py + 32.0, 178.0, 38.0)
		var on: bool = dn_mode == k
		Ui.panel(self, cr, Color(0.30, 0.2, 0.1, 0.95) if on else Color(0.11, 0.095, 0.08, 0.9), Ui.GOLD if on else Color(0.42, 0.36, 0.28), 9, 2 if on else 1, 0)
		Ui.ctext(self, cr, str(chip_names[k]), 15, Ui.GOLD if on else Ui.TEXT_DIM, Ui.serif() if on else Ui.sans(), 1)
		dn_chip_rects.append({"rect": cr, "mode": k})
	dn_btn_rects.clear()
	mirror_enter_rects.clear()
	if dn_mode == 0:
		for i in GameData.DUNGEON_ORDER.size():
			var did: String = str(GameData.DUNGEON_ORDER[i])
			var dd: Dictionary = GameData.DUNGEONS[did]
			var ac: Color = dd["accent"]
			var cr2 := Rect2(px, py + 82.0 + i * 170.0, PANEL.size.x - 48.0, 158.0)
			Ui.panel(self, cr2, Color(0.10, 0.09, 0.085, 0.96), Color(ac.r, ac.g, ac.b, 0.7), 14, 2, 0)
			var ic: Texture2D = _tex("res://assets/img/" + str(dd["icon"]))
			if ic != null:
				draw_texture_rect(ic, Rect2(cr2.position.x + 18.0, cr2.position.y + 34.0, 90.0, 90.0), false)
			Ui.ltext(self, Vector2(cr2.position.x + 126.0, cr2.position.y + 12.0), str(dd["name"]), 27, ac.lightened(0.15), Ui.serif(), 2)
			Ui.ltext(self, Vector2(cr2.position.x + 126.0, cr2.position.y + 52.0), str(dd["sub"]), 15, Ui.TEXT)
			_clip_text(Vector2(cr2.position.x + 126.0, cr2.position.y + 80.0), str(dd["desc"]), cr2.size.x - 126.0 - 260.0, 14, Ui.TEXT_DIM)
			var rec: int = world.dungeon_record(did)
			Ui.ltext(self, Vector2(cr2.position.x + 126.0, cr2.position.y + 110.0), "%s  %d %s" % [str(dd["record_label"]), rec, str(dd["record_unit"])], 17, Ui.GOLD, Ui.sans(), 1)
			var br := Rect2(cr2.end.x - 226.0, cr2.position.y + 46.0, 204.0, 60.0)
			var can: bool = not p.dead and not world.in_dungeon()
			Ui.button(self, br, "입장 ▶", {"size": 24, "primary": can, "disabled": not can})
			dn_btn_rects.append({"rect": br, "id": did})
		if world.dungeon_last_result != "":
			_clip_text(Vector2(px, py + 82.0 + 3.0 * 170.0 + 4.0), "최근 결과: %s" % world.dungeon_last_result, PANEL.size.x - 48.0, 14, Ui.TEXT_DIM)
	elif dn_mode == 1:
		for i in GameData.ARENA_ORDER.size():
			var did2: String = str(GameData.ARENA_ORDER[i])
			var dd2: Dictionary = GameData.DUNGEONS[did2]
			var ac2: Color = dd2["accent"]
			var cr3 := Rect2(px, py + 82.0 + i * 124.0, PANEL.size.x - 48.0, 116.0)
			Ui.panel(self, cr3, Color(0.09, 0.10, 0.11, 0.96) if did2 != "arena_garden" else Color(0.10, 0.08, 0.14, 0.96), Color(ac2.r, ac2.g, ac2.b, 0.75), 14, 2, 0)
			var ic2: Texture2D = _tex("res://assets/img/" + str(dd2["icon"]))
			if ic2 != null:
				draw_texture_rect(ic2, Rect2(cr3.position.x + 18.0, cr3.position.y + 18.0, 80.0, 80.0), false)
			Ui.ltext(self, Vector2(cr3.position.x + 112.0, cr3.position.y + 4.0), str(dd2["name"]), 22, ac2.lightened(0.15), Ui.serif(), 2)
			Ui.ltext(self, Vector2(cr3.position.x + 112.0, cr3.position.y + 32.0), str(dd2["sub"]), 13, Ui.TEXT)
			_clip_text(Vector2(cr3.position.x + 112.0, cr3.position.y + 52.0), str(dd2["desc"]), cr3.size.x - 112.0 - 222.0, 12, Ui.TEXT_DIM)
			Ui.ltext(self, Vector2(cr3.position.x + 112.0, cr3.position.y + 86.0), "%s  %s  ·  보상: %s" % [str(dd2["record_label"]), world.arena_record_text(did2), ("곡옥 · 신화 승급석 · 공헌도 · 증표 · 상급 영단" if did2 == "arena_garden" else ("공헌도 · 금전 · 무용의 증표 · 도안 상자" if did2 == "arena_trial" else "공헌도 · 금전 · 무용의 증표"))], 12, Ui.GOLD, Ui.sans(), 1)
			var br2 := Rect2(cr3.end.x - 222.0, cr3.position.y + 33.0, 200.0, 50.0)
			var can2: bool = not p.dead and not world.in_dungeon()
			Ui.button(self, br2, ("연전 입장 ▶" if did2 == "arena_garden" else ("1~10단계 선택 ▶" if did2 == "arena_defense" else "입장 ▶")), {"size": 15 if did2 == "arena_defense" else 20, "primary": can2, "disabled": not can2})
			dn_btn_rects.append({"rect": br2, "id": did2})
	else:
		# v0.6.0 이면 사냥터 1~20단계 (4열×5행)
		var rec_st: int = GameData.recommended_mirror_stage(p.power())
		Ui.ltext(self, Vector2(px, py + 78.0), "현재 전투력 %s · 권장 %d단계 · 전투력 상한 없음 · 고배율 엽전·기운석·곡옥 (보유 곡옥 %d · 최고 도달 %d단계)" % [Ui.fmt(int(p.power())), rec_st, p.gokok, p.mirror_best], 14, Color(0.85, 0.74, 1.0), Ui.sans(), 1)
		var gx := px
		var gy := py + 104.0
		var cols2 := 4
		var cw2 := (PANEL.size.x - 48.0 - 12.0 * 3.0) / 4.0
		var ch2 := 82.0
		for i in GameData.MIRROR_MAX_STAGE:
			var st_m: int = i + 1
			var col_i: int = i % cols2
			var row_i: int = int(i / 4.0)
			var cr4 := Rect2(gx + col_i * (cw2 + 12.0), gy + row_i * (ch2 + 8.0), cw2, ch2)
			var rec_p: float = GameData.mirror_rec_power(st_m)
			var is_rec_m: bool = st_m == rec_st
			var warn_m: String = GameData.reward_pct_text(p.power(), rec_p)
			var hi: bool = GameData.reward_state(p.power(), rec_p) == "high_risk"
			Ui.panel(self, cr4, Color(0.085, 0.08, 0.12, 0.96) if not is_rec_m else Color(0.09, 0.14, 0.12, 0.96), Color(0.5, 0.95, 0.62) if is_rec_m else (Color(1.0, 0.45, 0.38) if hi else Color(0.62, 0.5, 0.8, 0.55)), 10, 2 if is_rec_m else 1, 0)
			Ui.ltext(self, Vector2(cr4.position.x + 10.0, cr4.position.y + 4.0), "이면 %d단계" % st_m, 17, Color(0.82, 1.0, 0.86) if is_rec_m else Color(0.86, 0.78, 1.0), Ui.serif(), 2)
			Ui.ltext(self, Vector2(cr4.position.x + 10.0, cr4.position.y + 26.0), "권장 전투력 %s" % Ui.fmt(int(rec_p)), 12, Ui.GOLD if not hi else Color(1.0, 0.6, 0.5), Ui.sans(), 1)
			Ui.ltext(self, Vector2(cr4.position.x + 10.0, cr4.position.y + 43.0), "엽전 ×%.2f · 기운석 · 곡옥" % GameData.mirror_gold_mult(st_m), 10, Ui.TEXT_DIM, Ui.sans(), 1)
			var mb := Rect2(cr4.end.x - 74.0, cr4.end.y - 32.0, 66.0, 26.0)
			var mcan: bool = not p.dead and not world.in_dungeon()
			Ui.button(self, mb, "입장", {"size": 12, "primary": mcan, "disabled": not mcan})
			mirror_enter_rects.append({"rect": mb, "stage": st_m})
			if is_rec_m:
				var rb := Rect2(cr4.position.x + 10.0, cr4.end.y - 27.0, 46.0, 18.0)
				Ui.panel(self, rb, Color(0.16, 0.4, 0.2, 0.95), Color(0.55, 1.0, 0.65), 6, 1, 0)
				Ui.ctext(self, rb, "추천", 10, Color(0.82, 1.0, 0.86), Ui.serif(), 0)
			elif warn_m != "":
				_clip_text(Vector2(cr4.position.x + 10.0, cr4.end.y - 24.0), warn_m, cr4.size.x - 90.0, 10, Color(1.0, 0.55, 0.45) if hi else Color(1.0, 0.8, 0.4))
		if world.dungeon_last_result != "":
			_clip_text(Vector2(px, py + 562.0), "최근 결과: %s" % world.dungeon_last_result, PANEL.size.x - 48.0, 13, Ui.TEXT_DIM)

func _draw_skill_tab(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	Ui.ltext(self, Vector2(px, py), "도술 돌파 · 각성 — 도술 조각으로 내 도술을 키웁니다 (최대 6돌파)", 20, Ui.GOLD, Ui.serif(), 2)
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "보유 도술 조각  %d" % p.skill_shards, 18, Color(0.86, 0.78, 1.0), Ui.sans(), 2)
	# ---- 좌측: 보유 도술 카드 목록 (2열) ----
	var list_w := 770.0
	var list_r := Rect2(px, py + 40.0, list_w, 528.0)
	list_rect = list_r
	draw_rect(list_r, Color(0.045, 0.038, 0.032, 0.55))
	var order: Array = []
	for fam in GameData.FAMILY_ORDER:
		for sid in GameData.SKILLS.keys():
			if str(GameData.SKILLS[sid]["fam"]) == fam and p.unlocked.has(sid):
				order.append(sid)
	var cols := 2
	var card_w := (list_r.size.x - 12.0) * 0.5
	var card_h := 90.0
	var pitch := 98.0
	var visible := 5
	var rows: int = int(ceil(float(order.size()) / float(cols)))
	scroll_max = maxi(0, rows - visible)
	scroll = clampi(scroll, 0, scroll_max)
	for ci in order.size():
		var sid2: String = str(order[ci])
		var row: int = int(ci / 2.0)
		var col_i: int = ci % 2
		var vi: int = row - scroll
		if vi < 0 or vi >= visible:
			continue
		var cr := Rect2(list_r.position.x + col_i * (card_w + 10.0) + 2.0, list_r.position.y + 4.0 + vi * pitch, card_w - 4.0, card_h)
		var sd2: Dictionary = GameData.SKILLS[sid2]
		var bt_lv: int = p.skill_bt_level(sid2)
		var maxed: bool = bt_lv >= GameData.SKILL_BREAK_MAX
		var fc: Color = GameData.family_color(str(sd2["fam"]))
		Ui.panel(self, cr, Color(0.13, 0.11, 0.09, 0.95) if not maxed else Color(fc.r * 0.2, fc.g * 0.18, fc.b * 0.14, 0.95), Ui.GOLD if maxed else Color(0.42, 0.34, 0.24), 10, 2 if maxed else 1, 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(sd2["icon"]))
		if ic != null:
			draw_texture_rect(ic, Rect2(cr.position.x + 8.0, cr.position.y + 12.0, 62.0, 62.0), false)
		Ui.ltext(self, Vector2(cr.position.x + 78.0, cr.position.y + 4.0), str(sd2["name"]), 18, fc.lightened(0.25), Ui.serif(), 2)
		Ui.rtext(self, Vector2(cr.end.x - 8.0, cr.position.y + 7.0), "%s%s" % [str(GameData.FAMILIES[sd2["fam"]]["name"]), " · 특수" if bool(sd2.get("special", false)) else ""], 11, fc, Ui.sans(), 1)
		for k in GameData.SKILL_BREAK_MAX:
			var pr := Rect2(cr.position.x + 78.0 + k * 21.0, cr.position.y + 31.0, 17.0, 9.0)
			draw_rect(pr, Color(1.0, 0.82, 0.35) if k < bt_lv else Color(0.2, 0.17, 0.14))
		Ui.ltext(self, Vector2(cr.position.x + 212.0, cr.position.y + 27.0), "돌파 %d/6" % bt_lv, 12, Ui.GOLD if bt_lv > 0 else Ui.TEXT_DIM, Ui.sans(), 1)
		var eff: Dictionary = GameData.skill_effective(sid2, bt_lv)
		var lbl2: String = ("6돌파 완성: " + GameData.skill_bonus_text(sid2)) if maxed else ("피해 +%d%% · 쿨 -%d%% · CD %.1f초" % [int(round(bt_lv * GameData.SKILL_BREAK_DMG * 100.0)), int(round(bt_lv * GameData.SKILL_BREAK_CD_PER * 100.0)), float(eff["cd"])])
		_clip_text(Vector2(cr.position.x + 78.0, cr.position.y + 46.0), lbl2, cr.size.x - 78.0 - 112.0, 11, Color(1.0, 0.86, 0.5) if maxed else Ui.TEXT_DIM)
		var cost2: int = GameData.skill_break_cost(bt_lv)
		var can2: bool = not maxed and p.skill_shards >= cost2
		var br := Rect2(cr.end.x - 104.0, cr.end.y - 36.0, 96.0, 30.0)
		if maxed:
			Ui.button(self, br, "완성", {"size": 13, "disabled": true})
		else:
			Ui.button(self, br, "돌파 · 조각 %d" % cost2, {"size": 13, "primary": can2})
			skill_bt_rects.append({"rect": br, "id": sid2})
		_clip_text(Vector2(cr.position.x + 78.0, cr.position.y + 64.0), "MP %d · %s" % [int(sd2["mp"]), str(sd2["desc"])], cr.size.x - 78.0 - 112.0, 11, Ui.TEXT_DIM)
	if scroll_max > 0:
		var sb := Rect2(list_r.end.x + 4.0, list_r.position.y + 4.0, 6.0, list_r.size.y - 8.0)
		draw_rect(sb, Color(0.12, 0.1, 0.08, 0.8))
		var frac: float = float(visible) / float(maxi(rows, 1))
		var th: float = maxf(30.0, sb.size.y * frac)
		var ty: float = sb.position.y + (sb.size.y - th) * (float(scroll) / float(maxi(scroll_max, 1)))
		draw_rect(Rect2(sb.position.x, ty, 6.0, th), Ui.GOLD_DIM)
	# ---- 우측: 도술 각성 ----
	var rx := px + list_w + 20.0
	var rw := PANEL.end.x - 24.0 - rx
	var ar := Rect2(rx, py + 40.0, rw, 250.0)
	Ui.panel(self, ar, Color(0.10, 0.09, 0.115, 0.96), Color(0.66, 0.56, 0.95), 12, 2, 0)
	Ui.ltext(self, Vector2(ar.position.x + 16.0, ar.position.y + 10.0), "도술 각성", 24, Color(0.85, 0.78, 1.0), Ui.serif(), 3)
	Ui.rtext(self, Vector2(ar.end.x - 16.0, ar.position.y + 16.0), "Lv.%d / %d" % [p.skill_awaken_lv, GameData.SKILL_AWAKEN_MAX], 18, Ui.GOLD, Ui.sans(), 2)
	for k in GameData.SKILL_AWAKEN_MAX:
		var pr2 := Rect2(ar.position.x + 16.0 + k * 28.0, ar.position.y + 52.0, 23.0, 12.0)
		draw_rect(pr2, Color(0.74, 0.62, 1.0) if k < p.skill_awaken_lv else Color(0.2, 0.18, 0.24))
	Ui.ltext(self, Vector2(ar.position.x + 16.0, ar.position.y + 76.0), "남는 여유 조각으로 영구 스탯을 각성합니다", 13, Ui.TEXT_DIM)
	Ui.ltext(self, Vector2(ar.position.x + 16.0, ar.position.y + 100.0), "단계당: 공격력 +%d%% · 스킬 피해 +%d%%" % [int(round(GameData.SKILL_AWAKEN_ATK * 100.0)), int(round(GameData.SKILL_AWAKEN_SKILL * 100.0))], 15, Ui.TEXT)
	Ui.ltext(self, Vector2(ar.position.x + 16.0, ar.position.y + 124.0), "현재 적용: 공격력 +%d%% · 스킬 피해 +%d%%" % [int(round(float(p.skill_awaken_lv) * GameData.SKILL_AWAKEN_ATK * 100.0)), int(round(float(p.skill_awaken_lv) * GameData.SKILL_AWAKEN_SKILL * 100.0))], 15, Color(0.86, 0.8, 1.0))
	var aw_cost: int = GameData.skill_awaken_cost(p.skill_awaken_lv)
	var aw_max: bool = p.skill_awaken_lv >= GameData.SKILL_AWAKEN_MAX
	skill_aw_rect = Rect2(ar.position.x + 16.0, ar.end.y - 62.0, ar.size.x - 32.0, 48.0)
	if aw_max:
		Ui.button(self, skill_aw_rect, "도술 각성 최고 단계 달성", {"size": 17, "disabled": true})
	else:
		Ui.button(self, skill_aw_rect, "도술 각성 Lv.%d → %d  (조각 %d)" % [p.skill_awaken_lv, p.skill_awaken_lv + 1, aw_cost], {"size": 17, "primary": p.skill_shards >= aw_cost})
	# 안내 카드
	var ir := Rect2(rx, ar.end.y + 12.0, rw, 306.0)
	Ui.panel(self, ir, Color(0.075, 0.068, 0.06, 0.94), Color(0.42, 0.34, 0.24), 12, 1, 0)
	Ui.ltext(self, Vector2(ir.position.x + 16.0, ir.position.y + 10.0), "돌파 규칙", 17, Ui.GOLD, Ui.serif(), 2)
	var lines: Array = [
		"· 돌파 1단계마다: 그 도술 피해 +6%, 쿨타임 -3% (최대 6돌파)",
		"· 도술 조각 소모: 1 → 2 → 2 → 3 → 3 → 4 (한 도술 누적 15개)",
		"· 6돌파 완성 시 추가 효과:",
		"   화염구 범위 +20% · 불꽃폭발 범위 +15% · 화염참 타격 +1",
		"   연풍연타 타격 +1 · 질풍돌진 거리 +2m · 광풍휘두르기 범위 +15%",
		"   천풍난무 타격 +2 · 뇌전부/낙뢰/번개 연쇄 대상 +2 · 속박/저주 범위 +25%",
		"   유성낙하 폭발 +1 · 호신부 보호막 +15% · 회생술 회복 +20%",
		"   여명의 함성 기절 +0.4초 · 생명의 샘 지속 +3초 · 월식 진격 강화",
	]
	for li in lines.size():
		_clip_text(Vector2(ir.position.x + 16.0, ir.position.y + 40.0 + li * 22.0), str(lines[li]), ir.size.x - 32.0, 12, Ui.TEXT)
	Ui.ltext(self, Vector2(ir.position.x + 16.0, ir.position.y + 226.0), "도술 조각 획득: 사냥 · 영단 개봉 · 영단의 소굴 · 문파 상점 · 문파 전장 보상", 12, Color(0.85, 0.8, 0.66), Ui.sans(), 1)

func _draw_gi_tab(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	Ui.ltext(self, Vector2(px, py), "기운 발현 · 내면의 길 — 기운석으로 별자리 노드를 열고 잠재 옵션을 감정합니다", 20, Ui.GOLD, Ui.serif(), 2)
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "기운석 %d  ·  별자리 노드 %d / %d" % [p.gi_stones, p.gi_total_nodes(), GameData.gi_full_nodes()], 17, Color(0.55, 0.94, 0.88), Ui.sans(), 2)
	# ---- 좌측: 기운 발현 (5계열 × 6노드) ----
	var lx := px
	var lw := 512.0
	var ly := py + 40.0
	Ui.ltext(self, Vector2(lx, ly), "기운 발현 — 별자리 5계열: 공격 · 방어 · 생명 · 치명 · 명중", 15, Ui.TEXT_DIM)
	for bi in GameData.GI_BRANCH_ORDER.size():
		var bid: String = str(GameData.GI_BRANCH_ORDER[bi])
		var bd: Dictionary = GameData.GI_BRANCHES[bid]
		var lv: int = int(p.gi_nodes[bi])
		var bcol: Color = bd["color"]
		var r := Rect2(lx, ly + 26.0 + bi * 100.0, lw, 92.0)
		var full: bool = lv >= GameData.GI_NODE_MAX
		Ui.panel(self, r, Color(0.10, 0.09, 0.085, 0.95) if not full else Color(bcol.r * 0.16, bcol.g * 0.16, bcol.b * 0.16, 0.95), bcol if full else Color(0.46, 0.4, 0.3), 12, 2 if full else 1, 0)
		Ui.ltext(self, Vector2(r.position.x + 14.0, r.position.y + 6.0), str(bd["name"]), 21, bcol.lightened(0.18), Ui.serif(), 2)
		Ui.ltext(self, Vector2(r.position.x + 96.0, r.position.y + 12.0), str(bd["desc"]), 12, Ui.TEXT)
		Ui.rtext(self, Vector2(r.end.x - 122.0, r.position.y + 10.0), "%d / %d" % [lv, GameData.GI_NODE_MAX], 15, Ui.GOLD if lv > 0 else Ui.TEXT_DIM, Ui.sans(), 1)
		for k in GameData.GI_NODE_MAX:
			var nc := Vector2(r.position.x + 36.0 + k * 46.0, r.position.y + 50.0)
			if k < GameData.GI_NODE_MAX - 1:
				draw_line(nc, nc + Vector2(46.0, 0.0), Color(bcol.r, bcol.g, bcol.b, 0.75) if k < lv else Color(0.24, 0.22, 0.2, 0.9), 3.0, true)
			if k < lv:
				draw_circle(nc, 12.0, Color(bcol.r, bcol.g, bcol.b, 0.95))
				draw_arc(nc, 12.0, 0.0, TAU, 24, bcol.lightened(0.35), 2.5, true)
				draw_circle(nc, 4.5, Color(1, 0.97, 0.9, 0.95))
			else:
				draw_circle(nc, 11.0, Color(0.11, 0.1, 0.09, 0.95))
				draw_arc(nc, 11.0, 0.0, TAU, 20, Color(0.4, 0.36, 0.3), 2.0, true)
		if full:
			Ui.ltext(self, Vector2(r.position.x + 14.0, r.position.y + 68.0), "별자리 완성 — %s" % str(bd["full"]), 12, bcol.lightened(0.25), Ui.sans(), 1)
		else:
			Ui.ltext(self, Vector2(r.position.x + 14.0, r.position.y + 68.0), "다음 노드: 기운석 %d  →  %s" % [GameData.gi_node_cost(lv), ("완성 시 " + str(bd["full"])) if lv == GameData.GI_NODE_MAX - 1 else str(bd["desc"])], 12, Ui.GOLD if p.gi_stones >= GameData.gi_node_cost(lv) else Ui.TEXT_DIM, Ui.sans(), 1)
		var br := Rect2(r.end.x - 104.0, r.end.y - 44.0, 92.0, 34.0)
		if full:
			Ui.button(self, br, "완성", {"size": 13, "disabled": true})
		else:
			Ui.button(self, br, "해금", {"size": 14, "primary": p.gi_stones >= GameData.gi_node_cost(lv)})
			gi_unlock_rects.append({"rect": br, "branch": bi})
	# ---- 우측: 내면의 길 (잠재 옵션 4슬롯) ----
	var rx := lx + lw + 18.0
	var rw := PANEL.end.x - 24.0 - rx
	var ry := py + 40.0
	Ui.ltext(self, Vector2(rx, ry), "내면의 길 — 잠재 옵션 감정 · 잠금 리롤 (일반→고급→희귀→영웅→전설)", 15, Ui.TEXT_DIM)
	for i in GameData.INNER_SLOTS:
		var opt: Dictionary = p.inner_path[i]
		var cr := Rect2(rx, ry + 26.0 + i * 112.0, rw, 102.0)
		var has: bool = not opt.is_empty() and opt.has("option")
		var locked: bool = has and int(opt.get("locked", 0)) == 1
		var rc: Color = GameData.RARITY_COLORS[int(opt.get("rarity", 0))] if has else Color(0.42, 0.36, 0.28)
		Ui.panel(self, cr, Color(0.095, 0.085, 0.10, 0.95) if has else Color(0.07, 0.065, 0.06, 0.9), rc if has else Color(0.34, 0.3, 0.24), 12, 2 if has else 1, 0)
		draw_circle(Vector2(cr.position.x + 30.0, cr.position.y + 30.0), 19.0, Color(rc.r * 0.3, rc.g * 0.3, rc.b * 0.3, 0.95))
		draw_arc(Vector2(cr.position.x + 30.0, cr.position.y + 30.0), 19.0, 0.0, TAU, 28, rc, 2.5, true)
		Ui.ctext(self, Rect2(cr.position.x + 11.0, cr.position.y + 16.0, 38.0, 28.0), str(i + 1), 18, rc.lightened(0.2), Ui.serif(), 2)
		if has:
			_clip_text(Vector2(cr.position.x + 60.0, cr.position.y + 8.0), "[%s] %s" % [GameData.RARITY_NAMES[int(opt["rarity"])], GameData.inner_stat_text(opt)], 330.0, 19, rc.lightened(0.12))
			Ui.ltext(self, Vector2(cr.position.x + 60.0, cr.position.y + 40.0), "전투력 기여 +%.0f%s" % [GameData.inner_power(opt), "  ·  잠금 중 (리롤 시 유지)" if locked else ""], 12, Ui.GOLD if locked else Ui.TEXT_DIM, Ui.sans(), 1)
			Ui.ltext(self, Vector2(cr.position.x + 60.0, cr.position.y + 64.0), "리롤: 엽전 %s · 기운석 %d" % [Ui.fmt(GameData.INNER_REROLL_GOLD), GameData.INNER_GI_COST], 12, Ui.TEXT_DIM, Ui.sans(), 1)
		else:
			Ui.ltext(self, Vector2(cr.position.x + 60.0, cr.position.y + 10.0), "미감정 슬롯", 20, Ui.TEXT_DIM, Ui.serif(), 2)
			Ui.ltext(self, Vector2(cr.position.x + 60.0, cr.position.y + 40.0), "감정하면 일반~전설 등급의 잠재 옵션이 깨어납니다", 12, Ui.TEXT_DIM, Ui.sans(), 1)
			Ui.ltext(self, Vector2(cr.position.x + 60.0, cr.position.y + 64.0), "감정: 엽전 %s · 기운석 %d" % [Ui.fmt(GameData.INNER_APPRAISE_GOLD), GameData.INNER_GI_COST], 12, Ui.TEXT_DIM, Ui.sans(), 1)
		var lock_r := Rect2(cr.end.x - 244.0, cr.position.y + 30.0, 96.0, 40.0)
		var roll_r := Rect2(cr.end.x - 140.0, cr.position.y + 30.0, 128.0, 40.0)
		if has:
			Ui.button(self, lock_r, "잠금 해제" if locked else "잠금", {"size": 13, "primary": locked})
			inner_lock_rects.append({"rect": lock_r, "slot": i})
			Ui.button(self, roll_r, "리롤", {"size": 14, "primary": p.gold >= GameData.INNER_REROLL_GOLD and p.gi_stones >= GameData.INNER_GI_COST and not locked})
			inner_roll_rects.append({"rect": roll_r, "slot": i})
		else:
			Ui.button(self, roll_r, "감정", {"size": 14, "primary": p.gold >= GameData.INNER_APPRAISE_GOLD and p.gi_stones >= GameData.INNER_GI_COST})
			inner_roll_rects.append({"rect": roll_r, "slot": i})
	var n_unlocked := 0
	for i2 in GameData.INNER_SLOTS:
		if int((p.inner_path[i2] as Dictionary).get("locked", 0)) != 1:
			n_unlocked += 1
	var all_r := Rect2(rx, ry + 26.0 + 4 * 112.0 + 4.0, rw * 0.62, 44.0)
	inner_all_rect = all_r
	var all_gold: int = GameData.INNER_REROLL_GOLD * n_unlocked
	for i3 in GameData.INNER_SLOTS:
		var d3: Dictionary = p.inner_path[i3]
		if int(d3.get("locked", 0)) != 1 and d3.is_empty():
			all_gold += GameData.INNER_APPRAISE_GOLD - GameData.INNER_REROLL_GOLD
	var can_all: bool = n_unlocked > 0 and p.gold >= all_gold and p.gi_stones >= GameData.INNER_GI_COST * n_unlocked
	Ui.button(self, all_r, "잠금 제외 전체 리롤 (엽전 %s · 기운석 %d)" % [Ui.fmt(all_gold), GameData.INNER_GI_COST * n_unlocked], {"size": 14, "primary": can_all, "disabled": n_unlocked <= 0})
	Ui.ltext(self, Vector2(rx + rw * 0.62 + 12.0, all_r.position.y + 13.0), "잠근 슬롯은 그대로 유지됩니다", 12, Ui.TEXT_DIM, Ui.sans(), 1)

# =====================================================================
#  v0.5.0 — 성장 로드맵 (Lv.1~99) 탭
# =====================================================================

func _draw_roadmap(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 84.0
	var lw := 560.0
	var rx := px + lw + 18.0
	var rw := PANEL.end.x - 26.0 - rx
	var pw: float = p.power()
	var rec_zone: String = GameData.recommended_zone(p.level, pw)
	# ---- 좌측 상단: 현재 성장 카드 ----
	var top_r := Rect2(px, py, lw, 96.0)
	Ui.panel(self, top_r, Color(0.12, 0.10, 0.06, 0.96), Ui.GOLD, 12, 2, 0)
	Ui.ltext(self, Vector2(px + 14.0, py + 6.0), "성장 로드맵  Lv.1 ~ Lv.150", 19, Ui.GOLD, Ui.serif(), 2)
	Ui.ltext(self, Vector2(px + 14.0, py + 30.0), "현재  Lv.%d  ·  전투력 %s" % [p.level, Ui.fmt(int(pw))], 18, Color(1.0, 0.92, 0.72), Ui.sans(), 2)
	var rzd: Dictionary = GameData.ZONES[rec_zone]
	var rec_txt: String = "[%s] Lv.%d~%d · 권장 전투력 %s" % [str(rzd["name"]), int(rzd["lv_min"]), int(rzd["lv_max"]), Ui.fmt(int(rzd["rec_power"]))]
	Ui.ltext(self, Vector2(px + 14.0, py + 56.0), "추천 사냥터  " + rec_txt, 14, Color(0.62, 0.95, 0.72), Ui.sans(), 1)
	roadmap_rec_rect = Rect2(top_r.end.x - 132.0, py + 54.0, 120.0, 32.0)
	Ui.button(self, roadmap_rec_rect, "추천지로 이동", {"size": 12, "primary": not world.in_dungeon(), "disabled": world.in_dungeon()})
	# 다음 목표까지 진행 바 (레벨 기준)
	var next_ms: Dictionary = {}
	for ms in GameData.ROADMAP:
		if int(ms["lv"]) > p.level:
			next_ms = ms
			break
	if next_ms.is_empty():
		Ui.ltext(self, Vector2(px + 150.0, py + 58.0), "최종 목표 달성 — 여명의 정점!", 13, Ui.GOLD, Ui.sans(), 1)
	else:
		Ui.ltext(self, Vector2(px + 14.0, py + 74.0), "다음 해금: Lv.%d  %s" % [int(next_ms["lv"]), str(next_ms["title"])], 12, Color(0.95, 0.8, 0.5), Ui.sans(), 1)
	# ---- 좌측 하단: 10개 구역 권장 레벨·전투력 + 1클릭 이동 (v0.9.0 컴팩트 46px) ----
	var list_y := py + 102.0
	Ui.ltext(self, Vector2(px, list_y), "구역별 권장 레벨 · 전투력 (%d개 구역 · 보물상자 %d개)" % [GameData.ZONE_ORDER.size(), GameData.ZONE_ORDER.size() * 3], 14, Ui.TEXT_DIM)
	roadmap_go_rects.clear()
	roadmap_rows.clear()
	for i in GameData.ZONE_ORDER.size():
		var zid: String = str(GameData.ZONE_ORDER[i])
		var zd: Dictionary = GameData.ZONES[zid]
		var row_r := Rect2(px, list_y + 22.0 + i * 45.0, lw, 41.0)
		var cur: bool = zid == world.zone_id
		var is_rec: bool = zid == rec_zone
		var safe: bool = bool(zd.get("safe", false))
		var acc: Color = zd.get("accent", Ui.GOLD)
		var rec_p: float = float(zd.get("rec_power", 0.0))
		var can_go: bool = safe or (p.level >= int(zd.get("lv_min", 1)) - 2 and pw >= rec_p)
		var bg := Color(0.13, 0.11, 0.075, 0.96) if cur else (Color(0.085, 0.105, 0.085, 0.95) if is_rec else Color(0.095, 0.085, 0.075, 0.94))
		var bd: Color = Ui.GOLD if cur else (Color(0.5, 0.95, 0.62) if is_rec else Color(acc.r, acc.g, acc.b, 0.45))
		Ui.panel(self, row_r, bg, bd, 9, 2 if (cur or is_rec) else 1, 0)
		draw_circle(Vector2(row_r.position.x + 20.0, row_r.position.y + 20.5), 11.0, Color(acc.r * 0.3, acc.g * 0.3, acc.b * 0.3, 0.95))
		Ui.ctext(self, Rect2(row_r.position.x + 8.0, row_r.position.y + 10.0, 24.0, 22.0), str(i + 1), 13, acc.lightened(0.25), Ui.serif(), 0)
		Ui.ltext(self, Vector2(row_r.position.x + 40.0, row_r.position.y + 2.0), str(zd["name"]), 15, acc.lightened(0.2), Ui.serif(), 1)
		var sub_txt: String = "안전지대 · NPC 8명 · 상점·대장간·문파" if safe else "Lv.%d~%d · 권장 전투력 %s+ · %d마리/%d스팟" % [int(zd["lv_min"]), int(zd["lv_max"]), Ui.fmt(int(rec_p)), GameData.zone_monster_total(zid), GameData.zone_spot_count(zid)]
		_clip_text(Vector2(row_r.position.x + 40.0, row_r.position.y + 21.0), sub_txt, 300.0, 11, Ui.TEXT_DIM)
		var badge_txt: String = "추천" if is_rec else ("현재" if cur else ("도전 가능" if can_go else "전투력 부족"))
		var badge_col: Color = Color(0.55, 1.0, 0.65) if is_rec else (Ui.GOLD if cur else (Color(0.75, 0.9, 1.0) if can_go else Color(0.9, 0.55, 0.45)))
		Ui.rtext(self, Vector2(row_r.end.x - 202.0, row_r.position.y + 11.0), badge_txt, 12, badge_col, Ui.sans(), 1)
		var go_r := Rect2(row_r.end.x - 94.0, row_r.position.y + 5.0, 84.0, 30.0)
		var disabled_go: bool = world.in_dungeon() or cur
		Ui.button(self, go_r, "이동" if not cur else "위치", {"size": 13, "primary": not disabled_go, "disabled": disabled_go})
		roadmap_go_rects.append({"rect": go_r, "id": zid})
		roadmap_rows.append({"zone": zid, "recommended": is_rec})
	# ---- 우측: Lv.1~150 마일스톤 (v0.9.0 컴팩트) ----
	Ui.ltext(self, Vector2(rx, py), "해금 로드맵 — Lv.1 → 50 → 99 → 150", 14, Ui.TEXT_DIM)
	var ms_y := py + 22.0
	var ms_h := 38.0
	for i in GameData.ROADMAP.size():
		var ms2: Dictionary = GameData.ROADMAP[i]
		var reached: bool = p.level >= int(ms2["lv"])
		var mr := Rect2(rx, ms_y + i * (ms_h + 3.0), rw, ms_h)
		Ui.panel(self, mr, Color(0.105, 0.10, 0.07, 0.95) if reached else Color(0.075, 0.068, 0.06, 0.9), Ui.GOLD_DIM if reached else Color(0.3, 0.26, 0.2), 8, 1, 0)
		var badge := Rect2(mr.position.x + 6.0, mr.position.y + 5.0, 52.0, 28.0)
		Ui.panel(self, badge, Color(0.34, 0.24, 0.08, 0.95) if reached else Color(0.14, 0.12, 0.1, 0.95), Ui.GOLD if reached else Color(0.4, 0.34, 0.26), 6, 2 if reached else 1, 0)
		Ui.ctext(self, badge, "Lv.%d" % int(ms2["lv"]), 11, Ui.GOLD if reached else Ui.TEXT_DIM, Ui.serif(), 1)
		Ui.ltext(self, Vector2(mr.position.x + 64.0, mr.position.y + 2.0), str(ms2["title"]), 14, Ui.GOLD if reached else Ui.TEXT, Ui.serif(), 1)
		_clip_text(Vector2(mr.position.x + 64.0, mr.position.y + 20.0), str(ms2["desc"]), mr.size.x - 136.0, 10, Ui.TEXT_DIM if reached else Color(0.72, 0.68, 0.6))
		Ui.rtext(self, Vector2(mr.end.x - 10.0, mr.position.y + 12.0), "달성" if reached else "미달성", 11, Ui.GREEN if reached else Color(0.6, 0.55, 0.48), Ui.sans(), 1)
	# v1.0.0 — 오프닝 스토리 1~3막 다시 보기 (타이틀에서도 가능)
	story_btn_rect = Rect2(rx, py + 522.0, rw, 44.0)
	Ui.button(self, story_btn_rect, "오프닝 스토리 1~3막 다시 보기  ▶", {"size": 15, "primary": true})


# =====================================================================
#  v0.6.0 — 가호(수호령) 탭 · 일일/주간 숙제 탭
# =====================================================================

func _guardian_stat_k(k: String, v: float) -> String:
	match k:
		"atk_pct": return "공격력 +%.1f%%" % (v * 100.0)
		"hp_pct": return "체력 +%.1f%%" % (v * 100.0)
		"def_pct": return "방어력 +%.1f%%" % (v * 100.0)
		"move_pct": return "이동속도 +%.1f%%" % (v * 100.0)
		"dodge_cd_pct": return "회피 쿨 %.1f%%" % (v * 100.0)
		"crit": return "치명타 +%.1f%%" % (v * 100.0)
		"crit_mult": return "치명타 피해 +%.1f%%" % (v * 100.0)
		"ult_mult": return "궁극 위력 +%.1f%%" % (v * 100.0)
		"ult_gain": return "궁극 게이지 +%.1f%%" % (v * 100.0)
		"acc": return "명중 +%.0f" % v
	return ""

func _guardian_stat_text(gid: String, lv: int, aw: int) -> String:
	var gdef: Dictionary = GameData.GUARDIANS[gid]
	var parts: Array = []
	var plv: Dictionary = gdef["per_lv"]
	var paw: Dictionary = gdef["awaken"]
	for k in plv.keys():
		var v: float = float(plv[k]) * float(lv) + float(paw.get(k, 0.0)) * float(aw)
		parts.append(_guardian_stat_k(str(k), v))
	for k2 in paw.keys():
		if not plv.has(k2):
			parts.append(_guardian_stat_k(str(k2), float(paw[k2]) * float(aw)))
	var ps: float = 1.0 + 0.25 * float(aw)
	match str(gdef.get("passive", "")):
		"pve":
			parts.append("요귀 피해 +%.1f%%" % (float(gdef["passive_per"]) * float(lv) * ps * 100.0))
		"regen":
			parts.append("초당 재생 +%.2f%%" % (float(gdef["passive_per"]) * float(lv) * ps * 100.0))
		"arena_gauge":
			parts.append("문파전 시작 궁극 +%.0f" % (float(gdef["passive_per"]) * float(aw)))
	return " · ".join(parts)

func _draw_guardian(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	Ui.ltext(self, Vector2(px, py), "가호(수호령) — 수집 · 장착 · 강화(Lv.1~20) · 각성(★0~2)  ·  영구 스탯 + 전투 패시브", 20, Ui.GOLD, Ui.serif(), 2)
	var eq_name: String = str(GameData.GUARDIANS[p.guardian_eq]["name"]) if p.guardian_eq != "" and GameData.GUARDIANS.has(p.guardian_eq) else "없음"
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "장착: %s  ·  기운석 %d  ·  곡옥 %d  ·  엽전 %s" % [eq_name, p.gi_stones, p.gokok, Ui.fmt(p.gold)], 15, Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	guardian_rects.clear()
	var cw := 224.0
	var gap := 10.0
	var cy := py + 36.0
	var ch := 520.0
	for i in GameData.GUARDIAN_ORDER.size():
		var gid: String = str(GameData.GUARDIAN_ORDER[i])
		var gdef: Dictionary = GameData.GUARDIANS[gid]
		var gc: Color = gdef["color"]
		var st: Dictionary = world.guardian_state(gid)
		var owned: bool = int(st.get("owned", 0)) == 1
		var lv: int = int(st.get("lv", 0))
		var aw: int = int(st.get("awaken", 0))
		var equipped: bool = p.guardian_eq == gid
		var cr := Rect2(px + i * (cw + gap), cy, cw, ch)
		Ui.panel(self, cr, Color(0.115, 0.10, 0.085, 0.96) if owned else Color(0.075, 0.07, 0.08, 0.95), Ui.GOLD if equipped else Color(gc.r, gc.g, gc.b, 0.7 if owned else 0.35), 12, 3 if equipped else (2 if owned else 1), 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(gdef["icon"]))
		if ic != null:
			draw_texture_rect(ic, Rect2(cr.position.x + 12.0, cr.position.y + 10.0, 66.0, 66.0), false, Color(1, 1, 1, 1) if owned else Color(0.5, 0.5, 0.55, 0.55))
		Ui.ltext(self, Vector2(cr.position.x + 84.0, cr.position.y + 12.0), str(gdef["name"]), 19, gc.lightened(0.18), Ui.serif(), 2)
		_clip_text(Vector2(cr.position.x + 84.0, cr.position.y + 37.0), str(gdef["title"]), cw - 90.0, 10, Ui.TEXT_DIM)
		if equipped:
			var eb := Rect2(cr.position.x + 84.0, cr.position.y + 56.0, 64.0, 20.0)
			Ui.panel(self, eb, Color(0.34, 0.24, 0.08, 0.95), Ui.GOLD, 6, 2, 0)
			Ui.ctext(self, eb, "장착 중", 10, Ui.GOLD, Ui.serif(), 0)
		elif owned:
			var eb2 := Rect2(cr.position.x + 84.0, cr.position.y + 56.0, 50.0, 20.0)
			Ui.panel(self, eb2, Color(0.12, 0.16, 0.12, 0.9), Color(0.5, 0.7, 0.55), 6, 1, 0)
			Ui.ctext(self, eb2, "보유", 10, Color(0.75, 0.95, 0.8), Ui.sans(), 0)
		_wrap_text(Vector2(cr.position.x + 12.0, cr.position.y + 84.0), str(gdef["desc"]), cw - 24.0, 12, Ui.TEXT if owned else Ui.TEXT_DIM, 17)
		_wrap_text(Vector2(cr.position.x + 12.0, cr.position.y + 124.0), str(gdef["passive_desc"]), cw - 24.0, 11, Color(0.82, 0.9, 1.0) if owned else Ui.TEXT_DIM, 16)
		if owned:
			Ui.ltext(self, Vector2(cr.position.x + 12.0, cr.position.y + 168.0), "Lv.%d / %d   ·   ★%d / %d" % [lv, GameData.GUARDIAN_MAX_LV, aw, GameData.GUARDIAN_AWAKEN_MAX], 15, Ui.GOLD, Ui.serif(), 2)
			var lbar := Rect2(cr.position.x + 12.0, cr.position.y + 192.0, cw - 24.0, 8.0)
			Ui.bar(self, lbar, float(lv) / float(GameData.GUARDIAN_MAX_LV), gc, Color(0.05, 0.04, 0.04, 0.9), 3)
			var abar := Rect2(cr.position.x + 12.0, cr.position.y + 204.0, cw - 24.0, 6.0)
			Ui.bar(self, abar, float(aw) / float(GameData.GUARDIAN_AWAKEN_MAX), Color(1.0, 0.82, 0.35), Color(0.05, 0.04, 0.04, 0.9), 3)
			var sbox := Rect2(cr.position.x + 10.0, cr.position.y + 218.0, cw - 20.0, 104.0)
			Ui.panel(self, sbox, Color(0.07, 0.06, 0.055, 0.9), Color(gc.r, gc.g, gc.b, 0.3), 8, 1, 0)
			_wrap_text(Vector2(sbox.position.x + 8.0, sbox.position.y + 6.0), _guardian_stat_text(gid, lv, aw), sbox.size.x - 16.0, 11, Color(1.0, 0.94, 0.82), 16)
			var b_eq := Rect2(cr.position.x + 12.0, cr.position.y + 332.0, cw - 24.0, 40.0)
			Ui.button(self, b_eq, "장착 해제" if equipped else "장착", {"size": 15, "primary": not equipped})
			guardian_rects.append({"rect": b_eq, "act": "equip", "id": gid})
			var cg: int = GameData.guardian_lv_cost_gold(lv)
			var cgi: int = GameData.guardian_lv_cost_gi(lv)
			var b_en := Rect2(cr.position.x + 12.0, cr.position.y + 380.0, cw - 24.0, 40.0)
			var en_ok: bool = lv < GameData.GUARDIAN_MAX_LV and p.gold >= cg and p.gi_stones >= cgi
			Ui.button(self, b_en, ("강화 최고 Lv" if lv >= GameData.GUARDIAN_MAX_LV else "강화 Lv.%d · 엽전 %s · 기운석 %d" % [lv + 1, Ui.fmt(cg), cgi]), {"size": 11, "primary": en_ok, "disabled": lv >= GameData.GUARDIAN_MAX_LV})
			guardian_rects.append({"rect": b_en, "act": "enhance", "id": gid})
			var need_lv: int = int(GameData.GUARDIAN_AWAKEN_LV[clampi(aw, 0, GameData.GUARDIAN_AWAKEN_LV.size() - 1)])
			var cost_aw: int = int(GameData.GUARDIAN_AWAKEN_COST_GOKOK[clampi(aw, 0, GameData.GUARDIAN_AWAKEN_COST_GOKOK.size() - 1)])
			var b_aw := Rect2(cr.position.x + 12.0, cr.position.y + 428.0, cw - 24.0, 40.0)
			var aw_ok: bool = aw < GameData.GUARDIAN_AWAKEN_MAX and lv >= need_lv and p.gokok >= cost_aw
			var aw_txt: String = "각성 최대 ★%d" % GameData.GUARDIAN_AWAKEN_MAX if aw >= GameData.GUARDIAN_AWAKEN_MAX else ("각성 ★%d · 곡옥 %d (Lv.%d)" % [aw + 1, cost_aw, need_lv])
			Ui.button(self, b_aw, aw_txt, {"size": 12, "primary": aw_ok, "disabled": aw >= GameData.GUARDIAN_AWAKEN_MAX})
			guardian_rects.append({"rect": b_aw, "act": "awaken", "id": gid})
			Ui.ltext(self, Vector2(cr.position.x + 12.0, cr.position.y + 476.0), "강화: 엽전·기운석 / 각성: 곡옥·Lv 조건", 10, Ui.TEXT_DIM)
		else:
			var unlock_cost: int = int(GameData.GUARDIAN_UNLOCK_GI.get(gid, 99))
			Ui.ctext(self, Rect2(cr.position.x, cr.position.y + 200.0, cw, 24.0), "미수집 가호", 17, Color(0.75, 0.72, 0.7), Ui.serif(), 2)
			Ui.ctext(self, Rect2(cr.position.x + 6.0, cr.position.y + 230.0, cw - 12.0, 40.0), "수집 후 장착하면\n영구 스탯과 패시브가 적용됩니다", 11, Ui.TEXT_DIM, Ui.sans(), 1)
			var b_un := Rect2(cr.position.x + 12.0, cr.position.y + 332.0, cw - 24.0, 48.0)
			var un_ok: bool = p.gi_stones >= unlock_cost
			Ui.button(self, b_un, "수집 · 기운석 %d" % unlock_cost, {"size": 15, "primary": un_ok, "disabled": not un_ok})
			guardian_rects.append({"rect": b_un, "act": "unlock", "id": gid})
			Ui.ctext(self, Rect2(cr.position.x + 6.0, cr.position.y + 392.0, cw - 12.0, 34.0), "기운석: 사냥·상자·비경·숙제·이면 사냥터", 10, Ui.TEXT_DIM, Ui.sans(), 1)
	Ui.ltext(self, Vector2(px, py + 566.0), "도깨비 가호(요귀 피해) · 연꽃 가호(체력·재생) · 월토끼 가호(이동·회피) · 나비 가호(치명) · 봉황 가호(궁극)  —  한 번에 1종 장착", 12, Ui.TEXT_DIM)

# =====================================================================
#  v1.0.0 — 신기(神器) 탭: 태고의 유물 6종 수집 · 승급(★1~★5) · 고유 패시브 · 전투 공명
# =====================================================================

func _relic_trigger_label(rid: String) -> String:
	match str(GameData.RELICS.get(rid, {}).get("trigger", "")):
		"skill": return "도술 시전"
		"crit": return "치명타 적중"
		"combo": return "연계 콤보 발동"
		"hurt": return "피격"
		"ult": return "각성비기 발동"
		"hit": return "공격 적중"
	return ""

func _draw_relic(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	Ui.ltext(self, Vector2(px, py), "신기(神器) — 태고의 유물 6종 · 해금(★1) → 승급(★5) · 고유 패시브 + 전투 공명", 20, Ui.GOLD, Ui.serif(), 2)
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "신기 조각 %d  ·  보유 %d / 6  ·  총 ★%d / %d" % [p.relic_shards, GameData.relic_owned_count(p.relics), GameData.relic_total_stars(p.relics), GameData.RELIC_MAX_STAR * GameData.RELIC_ORDER.size()], 15, Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	relic_rects.clear()
	var gap := 8.0
	var cw := 188.0
	var total_w: float = float(GameData.RELIC_ORDER.size()) * cw + float(GameData.RELIC_ORDER.size() - 1) * gap
	var sx: float = px + maxf(0.0, (PANEL.size.x - 48.0 - total_w) * 0.5)
	var cy := py + 36.0
	var ch := 498.0
	for i in GameData.RELIC_ORDER.size():
		var rid: String = str(GameData.RELIC_ORDER[i])
		var rd: Dictionary = GameData.RELICS[rid]
		var col: Color = rd.get("color", Ui.GOLD)
		var star: int = GameData.relic_star(p.relics, rid)
		var owned: bool = star >= 1
		var cr := Rect2(sx + float(i) * (cw + gap), cy, cw, ch)
		Ui.panel(self, cr, Color(0.115, 0.10, 0.085, 0.96) if owned else Color(0.07, 0.065, 0.075, 0.95), Color(col.r, col.g, col.b, 0.85 if owned else 0.32), 12, 2 if owned else 1, 0)
		var ic: Texture2D = _tex("res://assets/img/" + str(rd["icon"]))
		if ic != null:
			draw_texture_rect(ic, Rect2(cr.position.x + 10.0, cr.position.y + 8.0, 56.0, 56.0), false, Color(1, 1, 1, 1) if owned else Color(0.55, 0.55, 0.6, 0.62))
		Ui.ltext(self, Vector2(cr.position.x + 72.0, cr.position.y + 8.0), str(rd["name"]), 15, col.lightened(0.2) if owned else Color(0.82, 0.78, 0.72), Ui.serif(), 2)
		_clip_text(Vector2(cr.position.x + 72.0, cr.position.y + 29.0), str(rd["epithet"]), cw - 80.0, 9, Ui.TEXT_DIM if owned else Color(0.55, 0.52, 0.48))
		var star_txt := ""
		for si in GameData.RELIC_MAX_STAR:
			star_txt += "★" if si < star else "☆"
		Ui.ltext(self, Vector2(cr.position.x + 72.0, cr.position.y + 44.0), star_txt, 14, Color(1.0, 0.84, 0.4) if owned else Color(0.45, 0.42, 0.38), Ui.sans(), 1)
		_wrap_text(Vector2(cr.position.x + 10.0, cr.position.y + 70.0), str(rd["desc"]), cw - 20.0, 10, Ui.TEXT if owned else Color(0.68, 0.64, 0.58), 14)
		var pb := Rect2(cr.position.x + 8.0, cr.position.y + 150.0, cw - 16.0, 58.0)
		Ui.panel(self, pb, Color(0.085, 0.075, 0.065, 0.92), Color(col.r, col.g, col.b, 0.32), 8, 1, 0)
		Ui.ltext(self, Vector2(pb.position.x + 8.0, pb.position.y + 4.0), "고유 패시브", 10, col.lightened(0.15) if owned else Ui.TEXT_DIM, Ui.serif(), 1)
		_wrap_text(Vector2(pb.position.x + 8.0, pb.position.y + 19.0), GameData.relic_passive_per_star(rid), pb.size.x - 16.0, 9, Ui.TEXT if owned else Ui.TEXT_DIM, 12)
		if owned:
			_clip_text(Vector2(pb.position.x + 8.0, pb.position.y + 42.0), "현재: " + GameData.relic_passive_total(rid, star), pb.size.x - 16.0, 9, Color(0.62, 0.95, 0.72))
		var rb := Rect2(cr.position.x + 8.0, cr.position.y + 212.0, cw - 16.0, 204.0)
		Ui.panel(self, rb, Color(0.07, 0.06, 0.085, 0.94) if owned else Color(0.06, 0.055, 0.065, 0.9), Color(col.r, col.g, col.b, 0.55 if owned else 0.22), 8, 1, 0)
		Ui.ltext(self, Vector2(rb.position.x + 8.0, rb.position.y + 4.0), "신기 공명 · %s" % str(rd["res_name"]), 10, (col.lightened(0.3) if owned else Color(0.7, 0.66, 0.6)), Ui.serif(), 1)
		_clip_text(Vector2(rb.position.x + 8.0, rb.position.y + 19.0), "발동: %s  ·  쿨 %.0f초" % [_relic_trigger_label(rid), float(rd["cd"])], rb.size.x - 16.0, 9, Color(0.9, 0.8, 0.58) if owned else Ui.TEXT_DIM)
		_wrap_text(Vector2(rb.position.x + 8.0, rb.position.y + 34.0), str(rd["res_desc"]), rb.size.x - 16.0, 9, Ui.TEXT if owned else Color(0.62, 0.58, 0.52), 12)
		if owned:
			var rlines: PackedStringArray = GameData.relic_resonance_text(rid, star).split("\n")
			if rlines.size() > 1:
				_wrap_tokens(Vector2(rb.position.x + 8.0, rb.position.y + 162.0), str(rlines[1]), rb.size.x - 16.0, 9, col.lightened(0.25), 12)
		else:
			Ui.ctext(self, Rect2(rb.position.x, rb.position.y + 176.0, rb.size.x, 16.0), "해금 시 공명 개방", 9, Color(0.6, 0.56, 0.5), Ui.sans(), 0)
		var br := Rect2(cr.position.x + 8.0, cr.position.y + 422.0, cw - 16.0, 38.0)
		var next_cost: int = GameData.RELIC_UNLOCK_SHARDS if not owned else GameData.relic_star_cost(star)
		var can_afford: bool = star < GameData.RELIC_MAX_STAR and p.relic_shards >= next_cost
		var btxt := ""
		var b_dis := false
		if not owned:
			btxt = "해금 · 신기 조각 %d" % GameData.RELIC_UNLOCK_SHARDS
		elif star >= GameData.RELIC_MAX_STAR:
			btxt = "★%d 최대 강화" % GameData.RELIC_MAX_STAR
			b_dis = true
		else:
			btxt = "승급 ★%d · 신기 조각 %d" % [star + 1, next_cost]
		Ui.button(self, br, btxt, {"size": 12, "primary": can_afford, "disabled": b_dis})
		relic_rects.append({"rect": br, "id": rid, "owned": owned, "star": star})
		var st_txt: String = ""
		if not owned:
			st_txt = "미수집 — 해금 시 패시브·공명 개방"
		elif star >= GameData.RELIC_MAX_STAR:
			st_txt = "★%d 최대 강화 완료" % GameData.RELIC_MAX_STAR
		else:
			st_txt = "보유 중 · 다음 ★%d (조각 %d)" % [star + 1, next_cost]
		Ui.ctext(self, Rect2(cr.position.x, cr.position.y + 464.0, cr.size.x, 16.0), st_txt, 9, Color(0.95, 0.85, 0.6) if owned else Ui.TEXT_DIM, Ui.sans(), 0)
	Ui.ltext(self, Vector2(px, cy + ch + 12.0), "신기 조각 획득: 필드·월드 보스 처치 · 비경 3종 · 문파 전장(결계지·유물·요신) · 미혹의 정원 · 잡화상 복이(엽전 상점)  —  공명은 전투 중 조건을 맞추면 자동 발동", 11, Ui.TEXT_DIM)

func _draw_quest_tab(p: Player) -> void:
	var px := PANEL.position.x + 24.0
	var py := PANEL.position.y + 80.0
	world._quests_refresh()
	Ui.ltext(self, Vector2(px, py), "숙제 — 일일 임무 5개(매일 05:00 초기화) · 주간 임무 5개(매주 수요일 05:00 초기화)", 20, Ui.GOLD, Ui.serif(), 2)
	Ui.rtext(self, Vector2(PANEL.end.x - 28.0, py + 3.0), "엽전 %s · 금전 %d · 기운석 %d · 곡옥 %d" % [Ui.fmt(p.gold), p.gold_coin, p.gi_stones, p.gokok], 15, Color(0.95, 0.85, 0.62), Ui.sans(), 2)
	daily_rects.clear()
	weekly_rects.clear()
	var col_w := 566.0
	var top := py + 40.0
	for col_i in 2:
		var is_week: bool = col_i == 1
		var list: Array = GameData.WEEKLY_QUESTS if is_week else GameData.DAILY_QUESTS
		var prog: Dictionary = p.weekly_prog if is_week else p.daily_prog
		var claimed: Dictionary = p.weekly_claimed if is_week else p.daily_claimed
		var bx := px + col_i * (col_w + 20.0)
		var hc: Color = Color(0.82, 0.64, 1.0) if is_week else Color(0.62, 0.9, 1.0)
		Ui.panel(self, Rect2(bx, top, col_w, 32.0), Color(0.13, 0.11, 0.16, 0.95) if is_week else Color(0.10, 0.12, 0.15, 0.95), Color(hc.r, hc.g, hc.b, 0.7), 9, 1, 0)
		Ui.ctext(self, Rect2(bx, top, col_w, 32.0), "주간 숙제 5종 · 수요일 05:00 초기화" if is_week else "일일 숙제 5종 · 05:00 초기화", 16, hc, Ui.serif(), 2)
		for i in list.size():
			var q: Dictionary = list[i]
			var qid: String = str(q["id"])
			var cur: int = mini(int(q["need"]), int(prog.get(qid, 0)))
			var need: int = int(q["need"])
			var done: bool = cur >= need
			var got: bool = int(claimed.get(qid, 0)) == 1
			var r := Rect2(bx, top + 40.0 + i * 104.0, col_w, 96.0)
			Ui.panel(self, r, Color(0.13, 0.12, 0.10, 0.96) if not got else Color(0.08, 0.10, 0.085, 0.92), (hc if done and not got else Color(0.45, 0.38, 0.28) if not got else Color(0.3, 0.4, 0.32)), 11, 2 if (done and not got) else 1, 0)
			Ui.ltext(self, Vector2(r.position.x + 14.0, r.position.y + 8.0), str(q["name"]), 18, Ui.TEXT if not got else Ui.TEXT_DIM, Ui.serif(), 2)
			var bar_r := Rect2(r.position.x + 14.0, r.position.y + 38.0, 300.0, 12.0)
			Ui.bar(self, bar_r, float(cur) / float(maxi(need, 1)), hc if not got else Color(0.45, 0.45, 0.45), Color(0.04, 0.035, 0.03, 0.9), 5)
			Ui.ctext(self, bar_r, "%s / %s" % [Ui.fmt(cur), Ui.fmt(need)], 11, Color(1, 0.96, 0.9), Ui.sans(), 2)
			var rw_parts: Array = []
			if int(q.get("gold", 0)) > 0:
				rw_parts.append("엽전 %s" % Ui.fmt(int(q["gold"])))
			if int(q.get("gi", 0)) > 0:
				rw_parts.append("기운석 %d" % int(q["gi"]))
			if int(q.get("coin", 0)) > 0:
				rw_parts.append("금전 %d" % int(q["coin"]))
			if int(q.get("token", 0)) > 0:
				rw_parts.append("증표 %d" % int(q["token"]))
			if int(q.get("stones", 0)) > 0:
				rw_parts.append("강화석 %d" % int(q["stones"]))
			if int(q.get("gokok", 0)) > 0:
				rw_parts.append("곡옥 %d" % int(q["gokok"]))
			_clip_text(Vector2(r.position.x + 14.0, r.position.y + 58.0), "보상: " + " · ".join(rw_parts), col_w - 160.0, 13, Ui.GOLD if not got else Ui.TEXT_DIM)
			var br := Rect2(r.end.x - 132.0, r.position.y + 26.0, 118.0, 44.0)
			if got:
				Ui.button(self, br, "수령 완료", {"size": 13, "disabled": true})
			elif done:
				Ui.button(self, br, "보상 수령 ▶", {"size": 14, "primary": true})
			else:
				Ui.button(self, br, "진행 중", {"size": 13, "disabled": true})
			if is_week:
				weekly_rects.append({"rect": br, "id": qid})
			else:
				daily_rects.append({"rect": br, "id": qid})
	Ui.ltext(self, Vector2(px, top + 40.0 + 5.0 * 104.0 + 10.0), "자동 카운트: 요괴 처치 · 비경 완료 · 문파전 참가 · 장비 강화 · 영단 개봉 · 보스 처치 — 보상은 직접 수령합니다", 12, Ui.TEXT_DIM)

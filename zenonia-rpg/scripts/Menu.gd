extends Control
## 전면 메뉴 패널 — 가방/장비 · 스킬 · 대장간(제련/진화/합성) · 페어리 · 칭호 · 상점(골드/ZEN) · 월드맵 · TEST

var game = null
var font: Font
var tex := {}
var tab := "equip"
var hotspots: Array = []
var sel_inv := -1
var inv_page := 0
var sel_smith := ""
var synth_sel: Array = []
var smith_protect := false
var smith_page := 0
var shop_page := 0
var msg := ""
var msg_t := 0.0
var msg_col := Color(1, 1, 1)
var skill_ui_slot := 0
var time := 0.0
var verify_open := false
var smith_mode := "refine"
var shop_mode := "normal"
var arena_mode := "duel"
var arena_last: Dictionary = {}
var bag_rarities: Array = ["normal", "magic"]   # v0.3.0: 가방 등급 칩 선택 상태

const TABS := [["equip", "가방·장비"], ["skills", "스킬"], ["smith", "대장간"], ["fairy", "페어리"], ["titles", "칭호"], ["shop", "상점"], ["map", "월드맵"], ["quest", "퀘스트"], ["arena", "아레나"], ["test", "TEST"]]

func setup(p_game) -> void:
	game = p_game
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	font = load("res://assets/fonts/NotoSansKR.ttf")
	var base := ["eq_weapon_red", "eq_weapon_luka", "eq_weapon_arin", "eq_weapon_teo", "eq_helmet", "eq_armor", "eq_gloves", "eq_boots", "eq_accessory",
		"icon_stone_red", "icon_stone_blue", "icon_potion_hp", "icon_potion_sp", "icon_scroll", "icon_revive", "icon_box", "icon_zen", "icon_rune", "icon_gold"]
	for n in base:
		if ResourceLoader.exists("res://assets/img/%s.png" % n): tex[n] = load("res://assets/img/%s.png" % n)
	for cls in ["red", "luka", "arin", "teo"]:
		for s in GameData.SKILLS[cls]:
			if ResourceLoader.exists("res://assets/img/%s.png" % s["icon"]): tex[s["icon"]] = load("res://assets/img/%s.png" % s["icon"])
	for s in GameData.SKILLS["passive"]:
		tex[s["icon"]] = load("res://assets/img/%s.png" % s["icon"])
	for e in ["fire", "water", "thunder", "holy"]:
		tex["fairy_" + e] = load("res://assets/img/fairy_%s.png" % e)

func open(p_tab: String = "equip") -> void:
	tab = p_tab
	visible = true
	sel_inv = -1; sel_smith = ""; synth_sel.clear(); msg = ""
	skill_ui_slot = -1
	shop_mode = "normal"
	queue_redraw()

func close() -> void:
	visible = false

func _process(delta: float) -> void:
	time += delta
	if msg_t > 0.0: msg_t -= delta
	if visible: queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or game == null: return
	if event is InputEventScreenTouch and event.pressed:
		_on_press(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_press(event.position)

func _on_press(pos: Vector2) -> void:
	if game.locked_input: return
	for h in hotspots:
		if h["kind"] == "rect":
			if (h["rect"] as Rect2).has_point(pos):
				Sfx.play("click")
				_handle(h["act"], h["arg"])
				return
		elif pos.distance_to(h["c"]) <= float(h["r"]):
			Sfx.play("click")
			_handle(h["act"], h["arg"])
			return

func _set_msg(text: String, col: Color = Color(1, 0.96, 0.8)) -> void:
	msg = text; msg_t = 3.2; msg_col = col

# ============================================================ 핸들러
func _handle(act: String, arg) -> void:
	var p: Player = game.world.player
	match act:
		"close": game.close_menu()
		"tab": tab = str(arg); sel_inv = -1; msg = ""
		"inv_page": inv_page = clampi(inv_page + int(arg), 0, _max_inv_page(p))
		"sel_item": sel_inv = int(arg)
		"equip": 
			if p.equip_item(sel_inv): _set_msg("장착 완료", Color(0.6, 1, 0.7)); sel_inv = -1
			else: _set_msg("장착할 수 없습니다 (다른 직업 무기 / 미확인 / 가방 가득)", Color(1, 0.6, 0.5))
		"identify":
			if p.identify_item(sel_inv):
				Sfx.play("identify")
				_set_msg("감정 완료! 미확인 장비가 밝혀졌습니다", Color(0.6, 1, 0.8))
			else:
				var it: Dictionary = p.inventory[sel_inv]
				_set_msg("식별주문서가 부족합니다 (필요 %d장, 보유 %d장)" % [GameData.identify_cost(int(it["level"])), int(p.consumables.get("scroll_identify", 0))], Color(1, 0.6, 0.5))
		"sell":
			if sel_inv >= 0 and sel_inv < p.inventory.size():
				var got: int = p.sell_item(sel_inv)
				Sfx.play("coin")
				_set_msg("판매 완료: +%d 골드" % got, Color(1, 0.9, 0.5)); sel_inv = -1
		"bag_rarity":
			var rr: String = str(arg)
			if rr in bag_rarities: bag_rarities.erase(rr)
			else: bag_rarities.append(rr)
		"batch_sell":
			if bag_rarities.is_empty():
				_set_msg("판매할 등급 칩을 먼저 선택하세요", Color(1, 0.6, 0.5))
			else:
				var res: Dictionary = p.batch_sell_by_rarity(bag_rarities.duplicate())
				if int(res["sold"]) > 0:
					Sfx.play("coin")
					sel_inv = -1
					_set_msg("일괄 판매: %d개(장비 %d·강화석 %d) → +%s 골드" % [int(res["sold"]), int(res["equip"]), int(res["stone"]), _comma(int(res["gold"]))], Color(1, 0.9, 0.5))
				else:
					_set_msg("선택 등급에 해당하는 가방 아이템이 없습니다", Color(0.9, 0.82, 0.6))
		"batch_synth":
			if bag_rarities.is_empty():
				_set_msg("합성할 등급 칩을 먼저 선택하세요", Color(1, 0.6, 0.5))
			else:
				var res2: Dictionary = p.batch_synth_by_rarity(bag_rarities.duplicate())
				if int(res2["count"]) > 0:
					Sfx.play("stone")
					sel_inv = -1
					_set_msg("일괄 합성: 같은 등급 장비 2개 → 강화석 %d개 (가방에 추가)" % int(res2["count"]), Color(0.6, 0.95, 1.0))
				else:
					_set_msg("합성할 매직 이상 같은 등급 장비(미확인 제외) 2개가 없습니다", Color(0.9, 0.82, 0.6))
		"auto_equip":
			var res3: Dictionary = p.auto_equip_best()
			sel_inv = -1
			if int(res3["equipped"]) > 0:
				Sfx.play("buff")
				var extra: String = "" if int(res3["skipped_unidentified"]) == 0 else " · 미확인 %d개 제외" % int(res3["skipped_unidentified"])
				_set_msg("최고 장비 자동착용: %d부위 교체%s" % [int(res3["equipped"]), extra], Color(0.6, 1.0, 0.75))
			else:
				var extra2: String = "" if int(res3["skipped_unidentified"]) == 0 else " (미확인 %d개는 식별 후 가능)" % int(res3["skipped_unidentified"])
				_set_msg("이미 최고 등급·전투력 장비를 착용 중입니다%s" % extra2, Color(0.85, 0.9, 1.0))
		"socket_use":
			if sel_inv >= 0 and sel_inv < p.inventory.size():
				game.socket_stone = p.inventory[sel_inv].duplicate(true)
				game.socket_from_idx = sel_inv
				_set_msg("소켓 장착할 장비를 가방에서 선택하세요", Color(0.6, 0.95, 1.0))
				tab = "equip"; sel_inv = -1
		"socket_target":
			if game.socket_stone.is_empty(): return
			var err: String = p.socket_stone(int(arg), game.socket_stone)
			if err == "":
				if game.socket_from_idx >= 0 and game.socket_from_idx < p.inventory.size():
					p.inventory.remove_at(game.socket_from_idx)
				Sfx.play("stone")
				_set_msg("강화석 장착 완료!", Color(0.6, 1, 0.8))
				game.socket_stone = {}; game.socket_from_idx = -1
			else:
				_set_msg(err, Color(1, 0.6, 0.5))
		"unequip":
			if p.unequip_slot(str(arg)): _set_msg("장착 해제", Color(0.8, 0.9, 1))
			else: _set_msg("가방이 가득 찼습니다", Color(1, 0.6, 0.5))
		"stat":
			p.allocate_stat(str(arg))
		"skill_up":
			if p.learn_skill(str(arg)): _set_msg("스킬 강화 완료!", Color(0.6, 1, 0.8))
			else: _set_msg("스킬 포인트 부족 또는 미해금/최대 레벨", Color(1, 0.6, 0.5))
		"skill_slot":
			var sid: String = arg[0]; var si: int = int(arg[1])
			if int(p.skill_lv.get(sid, 0)) <= 0:
				_set_msg("미습득 스킬은 장착할 수 없습니다", Color(1, 0.6, 0.5))
			else:
				for k in 4:
					if p.skill_slots[k] == sid: p.skill_slots[k] = ""
				p.skill_slots[si] = sid
				_set_msg("%s → 슬롯 %d" % [GameData.find_skill(sid)["name"], si + 1], Color(0.6, 0.95, 1))
		"smith_page": smith_page = maxi(0, smith_page + int(arg))
		"smith_mode": smith_mode = str(arg)
		"craft":
			var rc: Dictionary = GameData.recipe_by_id(str(arg))
			var res_c: Dictionary = p.craft(rc)
			if bool(res_c["ok"]):
				Sfx.play("evolve")
				_set_msg(str(res_c["msg"]), Color(0.6, 1, 0.8))
				game.world.quest_event("craft", str(arg))
			else:
				Sfx.play("error")
				_set_msg(str(res_c["msg"]), Color(1, 0.6, 0.5))
			game.world.stats_changed_emit()
		"shop_mode": shop_mode = str(arg)
		"black_reroll":
			if p.zen >= 200:
				p.zen -= 200; p.refresh_black_stock(true); Sfx.play("buy"); _set_msg("암상인 상품을 새로 불러왔습니다", Color(0.8, 0.85, 1.0))
			else: _set_msg("ZEN이 부족합니다 (200 필요)", Color(1, 0.6, 0.5))
		"black_buy":
			var bi2: int = int(arg[0]); var pay_z: bool = bool(arg[1])
			var rb: String = p.buy_black_stock(bi2, pay_z)
			if rb.begins_with("구매"): Sfx.play("buy"); _set_msg(rb, Color(0.7, 1, 0.8))
			else: _set_msg(rb, Color(1, 0.6, 0.5))
			game.world.stats_changed_emit()
		"arena_mode": arena_mode = str(arg)
		"arena_challenge":
			var res_a: Dictionary = Arena.duel(p, int(arg), arena_mode)
			arena_last = res_a
			if bool(res_a["win"]): Sfx.play("clear"); _set_msg("%s 승리! 레이팅 %+d · %d G · ZEN +%d" % ["성전" if arena_mode == "war" else "투쟁", int(res_a["rating_delta"]), int(res_a["gold"]), int(res_a["zen"])], Color(0.6, 1, 0.8))
			else: Sfx.play("error"); _set_msg("%s 패배… 레이팅 %+d" % ["성전" if arena_mode == "war" else "투쟁", int(res_a["rating_delta"])], Color(1, 0.6, 0.5))
			game.world.stats_changed_emit()
		"smith_sel":
			var ref: String = str(arg)
			sel_smith = ref
			if ref.begins_with("b:"):
				var bi: int = int(ref.substr(2))
				if bi in synth_sel: synth_sel.erase(bi)
				elif synth_sel.size() < 2: synth_sel.append(bi)
		"smith_clear_synth": synth_sel.clear()
		"smith_refine":
			var it: Dictionary = _smith_ref_item(p, sel_smith)
			if it.is_empty(): return
			var res: Dictionary = p.refine_item(it, smith_protect)
			match str(res["result"]):
				"success": Sfx.play("refine"); _set_msg(res["msg"], Color(0.6, 1, 0.7))
				"fail_keep": Sfx.play("refine_fail"); _set_msg(res["msg"], Color(1, 0.8, 0.5))
				"fail_recovered": Sfx.play("refine_fail"); _set_msg(res["msg"], Color(1, 0.8, 0.5))
				"fail_destroy":
					Sfx.play("refine_fail")
					_set_msg(res["msg"], Color(1, 0.45, 0.4))
					if sel_smith.begins_with("e:"): p.equipment[sel_smith.substr(2)] = null
					elif sel_smith.begins_with("b:"): p.inventory.remove_at(int(sel_smith.substr(2)))
					sel_smith = ""; synth_sel.clear()
				_: _set_msg(res["msg"], Color(1, 0.6, 0.5))
			p.recalc(); game.world.stats_changed_emit()
		"smith_protect_toggle": smith_protect = not smith_protect
		"smith_evolve":
			var it2: Dictionary = _smith_ref_item(p, sel_smith)
			if it2.is_empty(): return
			var res2: Dictionary = p.evolve_item(it2)
			if str(res2["result"]) == "success": Sfx.play("evolve"); _set_msg(res2["msg"], Color(0.8, 0.9, 1.0))
			else: _set_msg(res2["msg"], Color(1, 0.6, 0.5))
			p.recalc(); game.world.stats_changed_emit()
		"smith_synth":
			if synth_sel.size() != 2: _set_msg("합성할 장비 2개를 선택하세요", Color(1, 0.8, 0.5)); return
			var err2: String = p.can_synth_stone(int(synth_sel[0]), int(synth_sel[1]))
			if err2 != "": _set_msg(err2, Color(1, 0.6, 0.5)); return
			var st: Dictionary = p.synth_stone(int(synth_sel[0]), int(synth_sel[1]))
			if not st.is_empty():
				if p.add_item(st):
					Sfx.play("stone")
					_set_msg("강화석 합성 성공: %s — %s" % [st["name"], st["desc"]], Color(0.6, 1, 0.85))
				else: _set_msg("가방이 가득 찼습니다", Color(1, 0.6, 0.5))
				sel_smith = ""; synth_sel.clear(); game.world.stats_changed_emit()
		"fairy_elem":
			if str(arg) in p.fairy.get("runes_owned", []) or GameData.FAIRY_ELEMENTS.has(str(arg)):
				p.fairy["elem"] = str(arg)
		"fairy_rune":
			if str(arg) in p.fairy.get("runes_owned", []):
				p.fairy["rune"] = "" if p.fairy["rune"] == str(arg) else str(arg)
				p.recalc()
			else: _set_msg("미보유 룬입니다 (ZEN 상점에서 구매)", Color(1, 0.7, 0.5))
		"skill_stone_toggle":
			var key: String = str(arg)
			if not p.fairy.has("stones_owned"): p.fairy["stones_owned"] = []
			if not (key in p.fairy["stones_owned"]): _set_msg("미보유 스킬석입니다 (ZEN 상점)", Color(1, 0.7, 0.5)); return
			var stones: Array = p.fairy.get("stones", ["", "", ""])
			if key in stones:
				for i in stones.size():
					if stones[i] == key: stones[i] = ""
			else:
				var put := false
				for i in stones.size():
					if stones[i] == "": stones[i] = key; put = true; break
				if not put: _set_msg("룬 소켓이 가득 찼습니다", Color(1, 0.6, 0.5)); return
			p.fairy["stones"] = stones
			p.recalc()
		"title_equip": p.equip_title(str(arg))
		"gold_buy":
			var r: String = p.buy_gold_shop(str(arg))
			if r.begins_with("구매"): Sfx.play("buy"); _set_msg(r, Color(0.7, 1, 0.8))
			else: _set_msg(r, Color(1, 0.6, 0.5))
		"zen_buy":
			var r2: String = p.buy_zen_shop(str(arg))
			if r2.begins_with("구매"): Sfx.play("buy"); _set_msg(r2, Color(0.8, 0.85, 1.0))
			else: _set_msg(r2, Color(1, 0.6, 0.5))
		"shop_page": shop_page = maxi(0, shop_page + int(arg))
		"map_warp": game.warp_to_map(str(arg))
		"test":
			if typeof(arg) == TYPE_ARRAY:
				game.test_action(str(arg[0]), str(arg[1]) if arg.size() > 1 else "")
			else:
				game.test_action(str(arg), "")

var last_arg2 := ""
func arg2_of(a) -> String:
	return str(a[1]) if typeof(a) == TYPE_ARRAY and a.size() > 1 else ""

# ============================================================ 그리기 헬퍼
func _sb(bg: Color, border: Color, bw: int = 2, r: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border; sb.set_border_width_all(bw); sb.set_corner_radius_all(r)
	return sb

func txt(s: String, pos: Vector2, size: int = 15, col: Color = Color(1, 1, 1), align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, width, size, col)

func txt_o(s: String, pos: Vector2, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER: x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string_outline(font, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.04, 0.03, 0.08))
	draw_string(font, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func btn(rect: Rect2, label: String, act, enabled: bool = true, bg: Color = Color(0.22, 0.3, 0.5), size: int = 14, arg = null, border: Color = Color(0.95, 0.82, 0.45)) -> void:
	var b := bg if enabled else Color(0.16, 0.17, 0.22)
	var bd := border if enabled else Color(0.4, 0.42, 0.5)
	draw_style_box(_sb(b, bd, 2, 7), rect)
	txt(label, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.5 + size * 0.36), size, Color(1, 0.97, 0.9) if enabled else Color(0.55, 0.57, 0.65), HORIZONTAL_ALIGNMENT_CENTER)
	if enabled:
		hotspots.append({"kind": "rect", "rect": rect, "act": act, "arg": arg if arg != null else label})

func icon(tex_name: String, rect: Rect2, mod: Color = Color(1, 1, 1)) -> void:
	var t: Texture2D = tex.get(tex_name)
	if t != null: draw_texture_rect(t, rect, false, mod)
	else: draw_rect(rect, Color(0.3, 0.3, 0.4))

func stat_name(k: String) -> String:
	return {"att": "공격력", "def": "방어력", "hp": "최대 HP", "sp": "최대 SP", "crit": "크리율", "critdmg": "치명타 피해", "hit": "정확도", "eva": "회피율", "speed": "이동속도",
		"str": "근력", "dex": "민첩", "con": "체력", "int": "지력", "all_stat": "올스탯", "att_pct": "공격력", "def_pct": "방어력", "hp_pct": "최대 HP", "sp_pct": "최대 SP",
		"hit_pct": "정확도", "eva_pct": "회피율", "all_pct": "올스탯", "str_pct": "근력", "int_pct": "지력", "hp_absorb": "HP 흡수", "sp_absorb": "SP 흡수",
		"sp_reduce": "SP 소모 감소", "cdr": "스킬 쿨타임", "reflect": "피해 반사", "gold_gain": "골드 획득", "gold_drop": "골드 드랍률", "item_drop": "아이템 드랍률"}.get(k, k)

func is_pct(k: String) -> bool:
	return k in ["crit", "critdmg", "hit", "eva", "speed", "att_pct", "def_pct", "hp_pct", "sp_pct", "hit_pct", "eva_pct", "all_pct", "str_pct", "int_pct", "hp_absorb", "sp_absorb", "sp_reduce", "cdr", "reflect", "gold_gain", "gold_drop", "item_drop"]

func item_lines(it: Dictionary, max_lines: int = 5) -> Array:
	if bool(it.get("unidentified", false)): return ["미확인 장비 — 식별주문서로 감정이 필요합니다"]
	var fs: Dictionary = game.world.player.item_final_stats(it)
	var out: Array = []
	for k in fs.keys():
		if out.size() >= max_lines: break
		var v: float = float(fs[k])
		if k.ends_with("_pct") or k == "all_pct":
			out.append("%s +%.1f%%" % [stat_name(k), v])
		elif is_pct(k):
			out.append("%s +%.1f%%" % [stat_name(k), v])
		else:
			out.append("%s +%d" % [stat_name(k), int(round(v))])
	return out

# ============================================================ 메인 드로우
func _draw() -> void:
	hotspots.clear()
	if game == null or game.world == null or game.world.player == null: return
	var p: Player = game.world.player
	# 딤 배경
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.06, 0.78))
	var panel := Rect2(52, 34, 1176, 652)
	draw_style_box(_sb(Color(0.075, 0.085, 0.16, 0.98), Color(0.95, 0.8, 0.42), 2, 14), panel)
	draw_style_box(_sb(Color(0.1, 0.12, 0.22, 1.0), Color(0.4, 0.45, 0.65, 0.8), 1, 10), Rect2(62, 42, 1156, 46))
	txt("크로노 블레이드  —  %s" % _tab_label(), Vector2(78, 72), 22, Color(1.0, 0.92, 0.7))
	# 탭 (10탭 — 닫기 X 버튼과 겹침 없음)
	for i in TABS.size():
		var tr := Rect2(520 + i * 64.6, 50, 61, 32)
		var active: bool = TABS[i][0] == tab
		btn(tr, TABS[i][1], "tab", true, Color(0.5, 0.4, 0.16) if active else Color(0.18, 0.22, 0.36), 11 if str(TABS[i][1]).length() >= 5 else 13, TABS[i][0], Color(1.0, 0.88, 0.45) if active else Color(0.45, 0.5, 0.65))
	# 닫기
	var cr := Rect2(1172, 50, 38, 32)
	btn(cr, "X", "close", true, Color(0.55, 0.2, 0.22), 16, null, Color(1.0, 0.7, 0.65))
	# 골드/ZEN 표시
	txt("G %s" % _comma(p.gold), Vector2(508, 72), 13, Color(1.0, 0.86, 0.4), HORIZONTAL_ALIGNMENT_RIGHT)
	txt("ZEN %s" % _comma(p.zen), Vector2(1210, 106), 14, Color(0.82, 0.62, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	if game.socket_stone.size() > 0:
		draw_style_box(_sb(Color(0.1, 0.3, 0.36, 0.95), Color(0.5, 0.95, 1.0), 2, 6), Rect2(300, 100, 680, 26))
		txt("소켓 장착 대기: %s — 가방에서 장비를 탭하세요" % str(game.socket_stone.get("desc", "")), Vector2(640, 118), 14, Color(0.85, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	match tab:
		"equip": _draw_equip(p)
		"skills": _draw_skills(p)
		"smith": _draw_smith(p)
		"fairy": _draw_fairy(p)
		"titles": _draw_titles(p)
		"shop": _draw_shop(p)
		"map": _draw_map(p)
		"quest": _draw_quest(p)
		"arena": _draw_arena(p)
		"test": _draw_test(p)
	# 메시지
	if msg_t > 0.0 and msg != "":
		var w: float = font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 36.0
		draw_style_box(_sb(Color(0.05, 0.06, 0.12, 0.95), msg_col, 2, 8), Rect2(640 - w * 0.5, 684, w, 30))
		txt(msg, Vector2(640, 705), 15, msg_col, HORIZONTAL_ALIGNMENT_CENTER)

func _tab_label() -> String:
	for t in TABS:
		if t[0] == tab: return t[1]
	return ""

func _max_inv_page(p: Player) -> int:
	return int(ceil(float(p.inv_size) / 40.0)) - 1

# ---------------------------------------------------------------- 장비/가방
func _draw_equip(p: Player) -> void:
	txt("장착 장비", Vector2(84, 144), 17, Color(1.0, 0.9, 0.6))
	for i in GameData.SLOTS.size():
		var slot: String = GameData.SLOTS[i]
		var r := Rect2(82 + (i % 2) * 104, 156 + int(i / 2) * 88, 96, 80)
		var it = p.equipment[slot]
		draw_style_box(_sb(Color(0.1, 0.12, 0.22, 0.95), Color(0.95, 0.82, 0.45) if it != null else Color(0.35, 0.4, 0.52), 2, 8), r)
		txt(GameData.SLOT_NAME[slot], Vector2(r.position.x + 47, r.position.y + 15), 12, Color(0.7, 0.75, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
		if it != null:
			var rc: Color = GameData.RARITY_COLOR.get(it["rarity"], Color(1, 1, 1))
			icon(p.item_icon(it), Rect2(r.position.x + 22, r.position.y + 20, 52, 52))
			txt(str(it["name"]).substr(0, 10), Vector2(r.position.x + 47, r.position.y + 78) - Vector2(0, 4), 10, rc, HORIZONTAL_ALIGNMENT_CENTER)
			hotspots.append({"kind": "rect", "rect": r, "act": "unequip", "arg": slot})
		else:
			txt("비어 있음", Vector2(r.position.x + 47, r.position.y + 50), 12, Color(0.45, 0.48, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	# 스탯 패널
	var sx := 296.0
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(sx, 142, 260, 288))
	txt("능력치", Vector2(sx + 12, 162), 15, Color(1.0, 0.9, 0.6))
	var lines := [["공격력", str(int(p.att))], ["방어력", str(int(p.def))], ["최대 HP", "%d / %d" % [int(p.hp), int(p.max_hp)]], ["최대 SP", "%d / %d" % [int(p.sp), int(p.max_sp)]],
		["정확도", "%.1f" % p.hit], ["회피율", "%.1f%%" % p.eva], ["크리율", "%.1f%%" % p.crit], ["치명타 피해", "+%.1f%%" % p.critdmg],
		["이동속도", "+%.0f%%" % p.speed_pct], ["HP 흡수", "%.1f%%" % p.hp_absorb], ["SP 흡수", "%.1f%%" % p.sp_absorb], ["쿨타임 감소", "%.1f%%" % p.cdr], ["골드 획득", "+%.0f%%" % p.gold_gain], ["아이템 드랍", "+%.1f%%" % p.item_drop]]
	for i in lines.size():
		var col := Color(0.85, 0.9, 1.0) if i % 2 == 0 else Color(0.74, 0.8, 0.95)
		txt(lines[i][0], Vector2(sx + 12, 184 + i * 17), 12, col)
		txt(lines[i][1], Vector2(sx + 248, 184 + i * 17), 12, Color(1, 0.95, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	# 세트 요약
	var eqs: Dictionary = p.equipment_stat_sum()
	var sc: Dictionary = eqs["set_count"]
	var set_txt := "세트: "
	if sc.is_empty(): set_txt += "없음"
	else:
		for sid in sc.keys(): set_txt += "%s %d/6 " % [GameData.SETS[sid]["name"], int(sc[sid])]
	txt(set_txt, Vector2(sx, 446), 12, Color(0.75, 0.9, 1.0))
	# 스탯 분배
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(sx, 456, 260, 190))
	txt("스탯 분배  (남은 포인트: %d)" % p.stat_points, Vector2(sx + 12, 478), 14, Color(0.5, 1.0, 0.7) if p.stat_points > 0 else Color(0.8, 0.85, 1.0))
	var ks := ["str", "dex", "con", "int"]
	var kn := {"str": "근력 STR", "dex": "민첩 DEX", "con": "체력 CON", "int": "지력 INT"}
	for i in 4:
		var y := 494 + i * 34
		txt(kn[ks[i]], Vector2(sx + 12, y + 18), 14, Color(1, 0.94, 0.8))
		txt(str(p.stat_total(ks[i])), Vector2(sx + 168, y + 18), 16, Color(1, 0.98, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)
		btn(Rect2(sx + 196, y + 1, 46, 26), "+", "stat", p.stat_points > 0, Color(0.2, 0.5, 0.3), 16, ks[i])
	# 가방 그리드 (v0.3.0: 상단 정리 툴바 + 5×8 그리드)
	var full: bool = p.inventory.size() >= p.inv_size
	txt("가방  %d / %d%s" % [p.inventory.size(), p.inv_size, "  — 가득 참!" if full else ""], Vector2(584, 144), 17, Color(1.0, 0.45, 0.4) if full else Color(1.0, 0.9, 0.6))
	# 페이지 컨트롤(타이틀 줄)
	btn(Rect2(792, 125, 30, 23), "<", "inv_page", inv_page > 0, Color(0.2, 0.25, 0.4), 13, -1)
	btn(Rect2(892, 125, 30, 23), ">", "inv_page", inv_page < _max_inv_page(p), Color(0.2, 0.25, 0.4), 13, 1)
	txt("%d / %d" % [inv_page + 1, _max_inv_page(p) + 1], Vector2(857, 142), 13, Color(0.8, 0.85, 1), HORIZONTAL_ALIGNMENT_CENTER)
	txt("가방 확장: ZEN 상점 (최대 %d칸)" % GameData.MAX_INV_SIZE, Vector2(1192, 142), 12, Color(0.6, 0.65, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	var per_page := 40
	var start: int = inv_page * per_page
	for i in per_page:
		var idx: int = start + i
		var r2 := Rect2(584 + (i % 8) * 76, 154 + int(i / 8) * 70, 68, 66)
		var empty: bool = idx >= p.inventory.size() or idx >= p.inv_size
		var selected: bool = idx == sel_inv
		var bcol := Color(0.12, 0.14, 0.26, 0.9) if empty else Color(0.16, 0.19, 0.32, 0.98)
		var border := Color(0.35, 0.4, 0.55, 0.7)
		if not empty:
			border = GameData.RARITY_COLOR.get(p.inventory[idx]["rarity"], Color(1, 1, 1))
			if bool(p.inventory[idx].get("unidentified", false)): border = Color(0.7, 0.7, 0.78)
		if selected: border = Color(1.0, 0.95, 0.5)
		draw_style_box(_sb(bcol, border, 3 if selected else 2, 7), r2)
		if not empty:
			var it2: Dictionary = p.inventory[idx]
			icon(p.item_icon(it2), Rect2(r2.position.x + 4, r2.position.y + 3, 60, 60))
			if bool(it2.get("unidentified", false)):
				txt("?", Vector2(r2.position.x + 52, r2.position.y + 26), 22, Color(1, 0.95, 0.6))
			elif int(it2.get("refine", 0)) > 0:
				txt("+%d" % int(it2["refine"]), Vector2(r2.position.x + 64, r2.position.y + 62), 12, Color(1, 0.92, 0.5), HORIZONTAL_ALIGNMENT_RIGHT)
			hotspots.append({"kind": "rect", "rect": r2, "act": "socket_target" if (game.socket_stone.size() > 0 and it2["slot"] != "stone") else "sel_item", "arg": idx})
	# ---- v0.3.0 가방 정리 툴바: 등급 선택 칩 + 최고 장비 자동착용 + 선택 등급 일괄 판매/합성 ----
	var rkeys := ["normal", "magic", "rare", "unique", "legend"]
	for i in rkeys.size():
		var rk: String = rkeys[i]
		var on: bool = rk in bag_rarities
		var rc: Color = GameData.RARITY_COLOR.get(rk, Color(1, 1, 1))
		var chip_bg: Color = Color(rc.r * 0.55, rc.g * 0.55, rc.b * 0.55, 0.95) if on else Color(0.13, 0.15, 0.26, 0.9)
		var chip_bd: Color = rc if on else Color(0.42, 0.46, 0.6, 0.8)
		btn(Rect2(584 + i * 52, 506, 48, 30), str(GameData.RARITY_NAME.get(rk, rk)), "bag_rarity", true, chip_bg, 12, rk, chip_bd)
	btn(Rect2(848, 506, 150, 30), "최고 장비 자동착용", "auto_equip", true, Color(0.2, 0.46, 0.32), 12)
	var sell_pv: Dictionary = p.batch_sell_preview(bag_rarities)
	var sell_n: int = int(sell_pv["count"])
	btn(Rect2(1002, 506, 190, 30), "선택 등급 일괄 판매 (%d)" % sell_n, "batch_sell", sell_n > 0, Color(0.52, 0.36, 0.18) if sell_n > 0 else Color(0.22, 0.24, 0.3), 12, null, Color(1.0, 0.72, 0.3) if full else Color(0.95, 0.82, 0.45))
	var sel_names: Array = []
	for rk2 in rkeys:
		if rk2 in bag_rarities: sel_names.append(str(GameData.RARITY_NAME.get(rk2, rk2)))
	var sel_txt: String = "전체" if sel_names.size() == rkeys.size() else ("·".join(sel_names) if sel_names.size() > 0 else "없음")
	var line1: String = "선택 %s · 판매 %d개 (+%s G)" % [sel_txt, sell_n, _comma(int(sell_pv["gold"]))]
	var fs1: int = 11
	while font.get_string_size(line1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs1).x > 252.0 and fs1 > 8: fs1 -= 1
	txt(line1, Vector2(586, 556), fs1, Color(0.85, 0.9, 1.0))
	var syn_pv: Dictionary = p.batch_synth_preview(bag_rarities)
	var syn_n: int = int(syn_pv["pairs"])
	txt("합성 가능 %d쌍 → 강화석 %d개" % [syn_n, syn_n], Vector2(586, 572), 11, Color(1.0, 0.88, 0.6) if syn_n > 0 else Color(0.62, 0.66, 0.78))
	btn(Rect2(848, 544, 190, 30), "선택 등급 일괄 합성 (%d쌍)" % syn_n, "batch_synth", syn_n > 0, Color(0.2, 0.36, 0.52) if syn_n > 0 else Color(0.22, 0.24, 0.3), 12)
	if full:
		txt("가득 참 — 등급 칩 선택 후 일괄 판매/합성", Vector2(1044, 563), 11, Color(1.0, 0.62, 0.5))
	# 선택 아이템 상세
	draw_style_box(_sb(Color(0.08, 0.09, 0.18, 0.96), Color(0.4, 0.45, 0.65), 1.5, 8), Rect2(584, 580, 620, 92))
	if sel_inv >= 0 and sel_inv < p.inventory.size():
		var it3: Dictionary = p.inventory[sel_inv]
		var rc3: Color = GameData.RARITY_COLOR.get(it3["rarity"], Color(1, 1, 1))
		icon(p.item_icon(it3), Rect2(592, 588, 64, 64))
		txt(("?" if bool(it3.get("unidentified", false)) else "") + str(it3.get("name", "")), Vector2(664, 604), 16, rc3)
		var sub: String = "%s · Lv.%d · %s" % [GameData.SLOT_NAME.get(it3["slot"], "강화석"), int(it3["level"]), GameData.RARITY_NAME.get(it3["rarity"], "")]
		if it3["slot"] != "stone":
			sub += " · 제련 +%d/%d · 진화 %d/15 (+%.1f%%)" % [int(it3.get("refine", 0)), int(GameData.RARITY_MAX_REFINE.get(it3["rarity"], 0)), int(it3.get("evo_stage", 0)), float(it3.get("evo", 0.0)) * 100.0]
		txt(sub, Vector2(664, 624), 12, Color(0.8, 0.85, 1.0))
		var lns: Array = item_lines(it3, 2) if it3["slot"] != "stone" else [str(it3.get("desc", ""))]
		txt(" , ".join(lns), Vector2(664, 644), 12, Color(1.0, 0.95, 0.75))
		var sx2 := 1044.0
		if it3["slot"] == "stone":
			btn(Rect2(sx2, 588, 152, 34), "장비에 소켓", "socket_use", true, Color(0.2, 0.45, 0.52), 13)
			var sp: int = p.sell_price_stone(it3)
			txt("판매 %d G" % sp, Vector2(sx2 + 76, 662), 12, Color(0.8, 0.85, 1), HORIZONTAL_ALIGNMENT_CENTER)
		else:
			if bool(it3.get("unidentified", false)):
				btn(Rect2(sx2, 586, 152, 34), "식별 (%d장)" % GameData.identify_cost(int(it3["level"])), "identify", int(p.consumables.get("scroll_identify", 0)) >= GameData.identify_cost(int(it3["level"])), Color(0.2, 0.42, 0.52), 13)
			else:
				btn(Rect2(sx2, 586, 152, 34), "장착", "equip", true, Color(0.22, 0.5, 0.3), 14)
				txt("판매 %d G" % p.sell_price(it3), Vector2(sx2 + 76, 662), 12, Color(0.8, 0.85, 1), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		txt("아이템을 선택하면 상세 정보와 식별/장착/판매 버튼이 나타납니다", Vector2(604, 632), 14, Color(0.65, 0.7, 0.85))

# ---------------------------------------------------------------- 스킬
func _draw_skills(p: Player) -> void:
	txt("스킬 포인트: %d" % p.skill_points, Vector2(84, 144), 17, Color(0.5, 1.0, 0.7) if p.skill_points > 0 else Color(0.8, 0.85, 1))
	# 장착 슬롯
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(80, 154, 340, 206))
	txt("장착 슬롯 (HUD 부채꼴 4칸)", Vector2(92, 176), 14, Color(1.0, 0.9, 0.6))
	for i in 4:
		var r := Rect2(92, 186 + i * 42, 316, 38)
		var sid: String = p.skill_slots[i]
		var sdef: Dictionary = GameData.find_skill(sid) if sid != "" else {}
		draw_style_box(_sb(Color(0.14, 0.17, 0.3, 0.95), Color(0.5, 0.55, 0.75), 1.5, 6), r)
		txt("슬롯 %d" % (i + 1), Vector2(r.position.x + 10, r.position.y + 24), 13, Color(1.0, 0.86, 0.45))
		if not sdef.is_empty():
			icon(sdef["icon"], Rect2(r.position.x + 62, r.position.y + 3, 32, 32))
			txt("%s  Lv.%d" % [sdef["name"], int(p.skill_lv.get(sid, 0))], Vector2(r.position.x + 102, r.position.y + 24), 14, Color(1, 0.97, 0.85))
		else:
			txt("비어 있음", Vector2(r.position.x + 62, r.position.y + 24), 13, Color(0.5, 0.53, 0.65))
	# 패시브
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(80, 370, 340, 280))
	txt("패시브 (영구 적용)", Vector2(92, 392), 14, Color(1.0, 0.9, 0.6))
	for i in GameData.SKILLS["passive"].size():
		var s: Dictionary = GameData.SKILLS["passive"][i]
		var lv: int = int(p.passive_lv.get(s["id"], 0))
		var y := 400 + i * 41
		var unlocked: bool = p.level >= int(s["unlock"])
		icon(s["icon"], Rect2(92, y + 2, 34, 34), Color(1, 1, 1, 1.0 if unlocked else 0.4))
		txt("%s  %d/%d" % [s["name"], lv, int(s.get("max_lv", 10))], Vector2(134, y + 15), 13, Color(1, 0.95, 0.85) if unlocked else Color(0.55, 0.58, 0.7))
		txt(("Lv.%d 해금" % int(s["unlock"])) if not unlocked else str(s["desc"]).substr(0, 26), Vector2(134, y + 32), 11, Color(0.72, 0.8, 0.95) if unlocked else Color(0.6, 0.5, 0.5))
		btn(Rect2(372, y + 5, 40, 28), "+", "skill_up", unlocked and p.skill_points > 0 and lv < int(s.get("max_lv", 10)), Color(0.22, 0.45, 0.35), 15, s["id"])
	# 액티브 목록
	txt("액티브 / 버프  (해금 Lv 1·5·15·25·35·45)", Vector2(436, 144), 15, Color(1.0, 0.9, 0.6))
	for i in GameData.skill_list(p.cls).size():
		var s2: Dictionary = GameData.skill_list(p.cls)[i]
		var lv2: int = int(p.skill_lv.get(s2["id"], 0))
		var unlocked2: bool = p.level >= int(s2["unlock"])
		var y2 := 154 + i * 100
		var r2 := Rect2(432, y2, 776, 94)
		draw_style_box(_sb(Color(0.11, 0.13, 0.25, 0.96), Color(1.0, 0.85, 0.45) if lv2 > 0 else Color(0.35, 0.4, 0.55), 2, 8), r2)
		icon(s2["icon"], Rect2(444, y2 + 12, 68, 68), Color(1, 1, 1, 1.0 if unlocked2 else 0.35))
		txt("%s   Lv.%d/10%s" % [s2["name"], lv2, "  [무적]" if bool(s2.get("invinc", false)) else ""], Vector2(526, y2 + 26), 17, Color(1, 0.92, 0.65) if unlocked2 else Color(0.6, 0.62, 0.74))
		txt(str(s2["desc"]), Vector2(526, y2 + 48), 12, Color(0.82, 0.88, 1.0))
		var cd0: float = GameData.skill_cd(s2, maxi(1, lv2), p.cdr)
		txt("해금 Lv.%d · SP %d~%d · 쿨타임 %.1f초 · 계수 %.0f%%→%.0f%%" % [int(s2["unlock"]), GameData.skill_sp(s2, 1), GameData.skill_sp(s2, 10), cd0, float(s2["mult"]), float(s2["mult_max"])], Vector2(526, y2 + 72), 12, Color(0.75, 0.8, 0.95))
		btn(Rect2(1040, y2 + 14, 150, 32), "강화 (+1)" if unlocked2 else "Lv.%d 해금" % int(s2["unlock"]), "skill_up", unlocked2 and p.skill_points > 0 and lv2 < 10, Color(0.24, 0.46, 0.34), 14, s2["id"])
		for si in 4:
			var sr := Rect2(1042 + si * 40, y2 + 54, 36, 30)
			var on: bool = p.skill_slots[si] == s2["id"]
			btn(sr, str(si + 1), "skill_slot", lv2 > 0, Color(0.55, 0.42, 0.16) if on else Color(0.2, 0.25, 0.4), 14, [s2["id"], si])

# ---------------------------------------------------------------- 대장간
func _smith_ref_item(p: Player, ref: String) -> Dictionary:
	if ref.begins_with("e:"):
		var e = p.equipment.get(ref.substr(2), null)
		return e if e != null else {}
	if ref.begins_with("b:"):
		var i: int = int(ref.substr(2))
		if i >= 0 and i < p.inventory.size(): return p.inventory[i]
	return {}

func _draw_smith(p: Player) -> void:
	txt("대장간 — 제련(강화) · 진화 · 강화석 합성 · 조합서 제작", Vector2(84, 144), 16, Color(1.0, 0.9, 0.6))
	btn(Rect2(824, 120, 184, 30), "제련·진화·합성", "smith_mode", true, Color(0.5, 0.4, 0.16) if smith_mode == "refine" else Color(0.18, 0.22, 0.36), 13, "refine", Color(1.0, 0.88, 0.45) if smith_mode == "refine" else Color(0.45, 0.5, 0.65))
	btn(Rect2(1016, 120, 184, 30), "조합서 제작", "smith_mode", true, Color(0.5, 0.4, 0.16) if smith_mode == "craft" else Color(0.18, 0.22, 0.36), 13, "craft", Color(1.0, 0.88, 0.45) if smith_mode == "craft" else Color(0.45, 0.5, 0.65))
	if smith_mode == "craft":
		_draw_smith_craft(p)
		return
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(76, 154, 452, 450))
	var refs: Array = []
	for slot in GameData.SLOTS:
		if p.equipment[slot] != null: refs.append("e:" + slot)
	for i in p.inventory.size():
		if str(p.inventory[i].get("slot", "")) != "stone": refs.append("b:" + str(i))
	if sel_smith != "" and not (sel_smith in refs): sel_smith = ""
	var per := 8
	var maxp: int = maxi(0, int(ceil(float(refs.size()) / float(per))) - 1)
	smith_page = clampi(smith_page, 0, maxp)
	for r_i in per:
		var ei: int = smith_page * per + r_i
		if ei >= refs.size(): break
		var ref: String = refs[ei]
		var it: Dictionary = _smith_ref_item(p, ref)
		if it.is_empty(): continue
		var y := 162 + r_i * 52
		var rr := Rect2(84, y, 436, 48)
		var sel: bool = ref == sel_smith
		var in_syn: bool = ref.begins_with("b:") and int(ref.substr(2)) in synth_sel
		var rc: Color = GameData.RARITY_COLOR.get(it["rarity"], Color(1, 1, 1))
		draw_style_box(_sb(Color(0.15, 0.18, 0.32, 0.98) if not sel else Color(0.28, 0.26, 0.16, 0.98), Color(1.0, 0.95, 0.5) if sel else (Color(0.4, 0.9, 1.0) if in_syn else rc), 2.5 if (sel or in_syn) else 1.5, 6), rr)
		icon(p.item_icon(it), Rect2(90, y + 3, 42, 42))
		txt(("[장착] " if ref.begins_with("e:") else "") + ("?" if bool(it.get("unidentified", false)) else "") + str(it["name"]).substr(0, 13), Vector2(138, y + 20), 13, rc)
		txt("%s Lv.%d · +%d/%d · ✦%d · 판매 %d G" % [GameData.RARITY_NAME[it["rarity"]], int(it["level"]), int(it.get("refine", 0)), int(GameData.RARITY_MAX_REFINE.get(it["rarity"], 0)), int(it.get("evo_stage", 0)), p.sell_price(it)], Vector2(138, y + 38), 11, Color(0.75, 0.8, 0.95))
		hotspots.append({"kind": "rect", "rect": rr, "act": "smith_sel", "arg": ref})
	btn(Rect2(84, 608, 34, 26), "<", "smith_page", smith_page > 0, Color(0.2, 0.25, 0.4), 14, -1)
	btn(Rect2(230, 608, 34, 26), ">", "smith_page", smith_page < maxp, Color(0.2, 0.25, 0.4), 14, 1)
	txt("%d/%d" % [smith_page + 1, maxp + 1], Vector2(160, 626), 13, Color(0.8, 0.85, 1), HORIZONTAL_ALIGNMENT_CENTER)
	txt("복구 스크롤 %d · 보호 마석 %d" % [int(p.consumables.get("scroll_recovery", 0)), int(p.consumables.get("protect_ore", 0))], Vector2(280, 626), 13, Color(0.8, 0.95, 1.0))
	var dx := 540.0
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(dx, 154, 672, 490))
	var it2: Dictionary = _smith_ref_item(p, sel_smith)
	if it2.is_empty():
		txt("왼쪽에서 제련/진화/합성할 장비를 선택하세요. (장착 중인 장비도 바로 제련 가능)", Vector2(dx + 18, 186), 15, Color(0.7, 0.75, 0.9))
		txt("· 제련: 0→+1~+3은 안전/고확률, +4~+7은 점진 하락(실패 시 파괴), +8 이상은 고위험.", Vector2(dx + 18, 220), 13, Color(0.75, 0.8, 0.95))
		txt("· 실패 시: 보호 마석 사용 중이면 마석 1개만 소모 / 아니면 복구 스크롤 1개로 장비 복구.", Vector2(dx + 18, 244), 13, Color(0.75, 0.8, 0.95))
		txt("· 진화: 최대 제련(+MAX) 상태에서만 가능, 최대 15단계, 단계마다 1~4%% 복리 상승.", Vector2(dx + 18, 268), 13, Color(0.75, 0.8, 0.95))
		txt("· 강화석 합성: [매직 이상 · 같은 등급] 가방 장비 2개를 선택해 합성 (두 장비는 소멸).", Vector2(dx + 18, 292), 13, Color(0.75, 0.8, 0.95))
		txt("· 강화석 장착: 가방에서 강화석을 선택 → [장비에 소켓] → 장비 선택 (장비 Lv ≥ 강화석 Lv).", Vector2(dx + 18, 316), 13, Color(0.75, 0.8, 0.95))
		txt("· 드랍 등급: Lv.90+ 구간은 레어·유니크·세트 드랍률이 급감 — 보스/시공의 틈/상점 파밍 권장.", Vector2(dx + 18, 340), 13, Color(0.95, 0.85, 0.6))
		return
	var rc2: Color = GameData.RARITY_COLOR.get(it2["rarity"], Color(1, 1, 1))
	txt(str(it2["name"]), Vector2(dx + 18, 184), 20, rc2)
	txt("%s%s · Lv.%d · %s · %s" % ["[장착 중] " if sel_smith.begins_with("e:") else "", GameData.SLOT_NAME.get(it2["slot"], ""), int(it2["level"]), GameData.RARITY_NAME[it2["rarity"]], "미확인(감정 필요)" if bool(it2.get("unidentified", false)) else ""], Vector2(dx + 18, 206), 13, Color(0.8, 0.85, 1.0))
	var lns: Array = item_lines(it2, 5) if not bool(it2.get("unidentified", false)) else ["미확인 장비는 식별 후 제련/진화할 수 있습니다"]
	for i in lns.size():
		txt("• " + str(lns[i]), Vector2(dx + 18, 232 + i * 20), 13, Color(1.0, 0.95, 0.78))
	var socks: Array = it2.get("sockets", [])
	var stxt := "소켓: "
	if socks.is_empty(): stxt += "없음 (" + GameData.RARITY_NAME[it2["rarity"]] + " 등급)"
	else:
		for si in socks.size():
			var s = socks[si]
			if typeof(s) == TYPE_DICTIONARY and not s.is_empty(): stxt += "[%d] %s +%s%s  " % [si + 1, s["name"].replace(" 강화석", ""), str(s["value"]), str(s.get("unit", ""))]
			else: stxt += "[%d] 비어 있음  " % (si + 1)
	txt(stxt, Vector2(dx + 18, 344), 12, Color(0.7, 0.95, 1.0))
	var pv: Dictionary = p.refine_preview(it2)
	draw_style_box(_sb(Color(0.11, 0.13, 0.25, 0.95), Color(0.4, 0.45, 0.65), 1.2, 6), Rect2(dx + 14, 358, 644, 88))
	txt("제련(강화)  +%d / +%d" % [int(pv["stage"]), int(pv["max"])], Vector2(dx + 26, 382), 15, Color(1.0, 0.9, 0.6))
	if p.rarity_is_normal(it2):
		txt("노멀 등급은 제련 불가 (매직 이상부터)", Vector2(dx + 26, 406), 13, Color(1, 0.65, 0.55))
	elif bool(pv["maxed"]):
		txt("최대 제련 달성! 진화가 가능합니다.", Vector2(dx + 26, 406), 13, Color(0.6, 1.0, 0.7))
	else:
		txt("성공률 %.1f%%  ·  비용 %s G  ·  실패 시 파괴%s" % [float(pv["chance"]), _comma(int(pv["cost"])), " (보호 마석 사용: ON)" if smith_protect else ""], Vector2(dx + 26, 406), 13, Color(0.85, 0.9, 1.0))
		btn(Rect2(dx + 26, 412, 150, 28), "제련 시도", "smith_refine", p.gold >= int(pv["cost"]) and not bool(it2.get("unidentified", false)), Color(0.5, 0.3, 0.22), 14)
	btn(Rect2(dx + 190, 412, 170, 28), "보호 마석: %s (%d)" % ["ON" if smith_protect else "OFF", int(p.consumables.get("protect_ore", 0))], "smith_protect_toggle", true, Color(0.2, 0.35, 0.5) if not smith_protect else Color(0.22, 0.5, 0.4), 13)
	var ev: Dictionary = p.evolve_preview(it2)
	draw_style_box(_sb(Color(0.11, 0.13, 0.25, 0.95), Color(0.4, 0.45, 0.65), 1.2, 6), Rect2(dx + 14, 452, 644, 80))
	txt("진화  %d / 15  (누적 능력치 +%.1f%%)" % [int(it2.get("evo_stage", 0)), float(it2.get("evo", 0.0)) * 100.0], Vector2(dx + 26, 476), 15, Color(0.85, 0.85, 1.0))
	if not bool(ev["ok"]):
		txt("최대 제련(+%d) 상태에서만 진화 가능합니다." % int(ev["need_refine"]), Vector2(dx + 26, 500), 13, Color(1, 0.65, 0.55))
	else:
		txt("비용 %s G · 단계당 능력치 +1~4%% 복리 (최대 15단계)" % _comma(int(ev["cost"])), Vector2(dx + 26, 500), 13, Color(0.85, 0.9, 1.0))
		btn(Rect2(dx + 300, 490, 150, 28), "진화", "smith_evolve", p.gold >= int(ev["cost"]) and not bool(it2.get("unidentified", false)), Color(0.25, 0.35, 0.55), 14)
	draw_style_box(_sb(Color(0.11, 0.13, 0.25, 0.95), Color(0.4, 0.45, 0.65), 1.2, 6), Rect2(dx + 14, 538, 644, 88))
	txt("강화석 합성 — 같은 등급 · 매직 이상 가방 장비 2개 → 강화석 1개 (두 장비 소멸)", Vector2(dx + 26, 560), 14, Color(1.0, 0.9, 0.6))
	var an := "A: (선택 안 됨)"; var bn := "B: (선택 안 됨)"
	if synth_sel.size() >= 1 and int(synth_sel[0]) < p.inventory.size(): an = "A: " + str(p.inventory[int(synth_sel[0])]["name"])
	if synth_sel.size() >= 2 and int(synth_sel[1]) < p.inventory.size(): bn = "B: " + str(p.inventory[int(synth_sel[1])]["name"])
	txt(an + "   |   " + bn, Vector2(dx + 26, 584), 13, Color(0.85, 0.95, 1.0))
	var err_s: String = p.can_synth_stone(int(synth_sel[0]), int(synth_sel[1])) if synth_sel.size() == 2 else "가방 장비 2개를 선택하세요"
	btn(Rect2(dx + 26, 590, 130, 28), "합성", "smith_synth", synth_sel.size() == 2 and err_s == "", Color(0.32, 0.3, 0.5), 14)
	btn(Rect2(dx + 166, 590, 130, 28), "선택 초기화", "smith_clear_synth", synth_sel.size() > 0, Color(0.25, 0.25, 0.35), 13)
	txt(err_s if err_s != "" else "준비 완료 — 합성을 누르세요", Vector2(dx + 310, 610), 12, Color(1, 0.75, 0.55) if err_s != "" else Color(0.6, 1, 0.7))

# ---------------------------------------------------------------- 페어리
func _draw_fairy(p: Player) -> void:
	txt("페어리 — 4속성 동행 (자동 공격 + 원소 효과)", Vector2(84, 144), 16, Color(1.0, 0.9, 0.6))
	var elems := ["fire", "water", "thunder", "holy"]
	for i in 4:
		var e: String = elems[i]
		var info: Dictionary = GameData.FAIRY_ELEMENTS[e]
		var r := Rect2(84 + (i % 2) * 256, 158 + int(i / 2) * 150, 244, 138)
		var is_cur: bool = p.fairy["elem"] == e
		draw_style_box(_sb(Color(0.16, 0.18, 0.34, 0.98) if is_cur else Color(0.1, 0.12, 0.22, 0.95), info["color"] if is_cur else Color(0.35, 0.4, 0.55), 3 if is_cur else 1.5, 10), r)
		var ftex: Texture2D = tex.get("fairy_" + e)
		if ftex != null:
			draw_texture_rect(ftex, Rect2(r.position.x + 6, r.position.y + 26, 82, 82), false)
		txt(info["name"] + ("  (동행 중)" if is_cur else ""), Vector2(r.position.x + 88, r.position.y + 28), 17, info["color"] if is_cur else Color(0.9, 0.92, 1.0))
		txt("Lv.%d / %d" % [int(p.fairy["lv"]), GameData.FAIRY_MAX_LEVEL], Vector2(r.position.x + 88, r.position.y + 52), 14, Color(1, 0.95, 0.8))
		txt(str(info["desc"]).substr(0, 16), Vector2(r.position.x + 88, r.position.y + 74), 12, Color(0.8, 0.86, 1.0))
		txt(str(info["desc"]).substr(16), Vector2(r.position.x + 88, r.position.y + 92), 12, Color(0.8, 0.86, 1.0))
		txt("공격력 계수 %.0f%%" % (GameData.FAIRY_BASE_ATT_PCT * 100.0), Vector2(r.position.x + 88, r.position.y + 112), 11, Color(0.75, 0.8, 0.95))
		if not is_cur: hotspots.append({"kind": "rect", "rect": r, "act": "fairy_elem", "arg": e})
		else: hotspots.append({"kind": "rect", "rect": r, "act": "fairy_elem", "arg": e})
	# 룬
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(612, 158, 600, 200))
	txt("페어리 룬 (소켓 3개)", Vector2(626, 182), 15, Color(1.0, 0.9, 0.6))
	for i in 4:
		var rk: String = ["rune_fire", "rune_water", "rune_thunder", "rune_holy"][i]
		var own: bool = rk in p.fairy.get("runes_owned", [])
		var cur: bool = p.fairy.get("rune", "") == rk
		btn(Rect2(626 + i * 146, 192, 140, 34), GameData.RUNES[rk]["name"] + ("" if own else " (미보유)"), "fairy_rune", true, Color(0.5, 0.4, 0.16) if cur else (Color(0.18, 0.3, 0.42) if own else Color(0.18, 0.18, 0.24)), 13, rk)
	var cur_rk: String = str(p.fairy.get("rune", ""))
	if cur_rk != "" and GameData.RUNES.has(cur_rk):
		txt("효과: " + str(GameData.RUNES[cur_rk]["desc"]), Vector2(626, 250), 13, Color(0.8, 0.95, 1.0))
	var socks: Array = p.fairy.get("stones", ["", "", ""])
	for i in 3:
		var r3 := Rect2(626 + i * 190, 262, 180, 40)
		draw_style_box(_sb(Color(0.13, 0.16, 0.3, 0.95), Color(0.5, 0.8, 0.95), 1.5, 6), r3)
		var sid: String = str(socks[i]) if i < socks.size() else ""
		if sid != "" and GameData.SKILL_STONES.has(sid):
			icon("icon_rune", Rect2(r3.position.x + 6, r3.position.y + 5, 30, 30))
			txt(GameData.SKILL_STONES[sid]["name"].replace("스킬석 · ", "") + "  " + str(GameData.SKILL_STONES[sid]["desc"]), Vector2(r3.position.x + 40, r3.position.y + 26), 12, Color(0.8, 1.0, 0.9))
		else:
			txt("소켓 %d — 비어 있음" % (i + 1), Vector2(r3.position.x + 90, r3.position.y + 26), 12, Color(0.55, 0.6, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	# 스킬석
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(612, 366, 600, 286))
	txt("보조 스킬석 (페어리 Lv.50 최고 등급 · ZEN 상점 구매)", Vector2(626, 390), 15, Color(1.0, 0.9, 0.6))
	var keys := ["stone_int", "stone_all", "stone_crit", "stone_cdr"]
	for i in keys.size():
		var k2: String = keys[i]
		var inf: Dictionary = GameData.SKILL_STONES[k2]
		var owned2: bool = k2 in p.fairy.get("stones_owned", [])
		var equipped: bool = k2 in socks
		var y := 404 + i * 58
		draw_style_box(_sb(Color(0.12, 0.14, 0.26, 0.95), Color(0.4, 0.46, 0.66), 1.2, 6), Rect2(626, y, 572, 50))
		icon("icon_rune", Rect2(634, y + 8, 34, 34), Color(1, 1, 1, 1.0 if owned2 else 0.4))
		txt("%s  (요구 페어리 Lv.%d)" % [inf["name"], int(inf["lvl"])], Vector2(678, y + 21), 14, Color(1, 0.95, 0.85))
		txt(str(inf["desc"]) + ("  — 장착 중" if equipped else ""), Vector2(678, y + 40), 12, Color(0.8, 0.86, 1.0))
		if owned2:
			btn(Rect2(1100, y + 10, 88, 30), "해제" if equipped else "장착", "skill_stone_toggle", true, Color(0.22, 0.45, 0.34) if equipped else Color(0.2, 0.3, 0.5), 13, k2)
		else:
			txt("ZEN 상점에서 구매 (%d ZEN)" % int(GameData.ZEN_SHOP[k2]["zen"]), Vector2(1144, y + 31), 12, Color(0.85, 0.75, 1.0), HORIZONTAL_ALIGNMENT_CENTER)

# ---------------------------------------------------------------- 칭호
func _draw_titles(p: Player) -> void:
	txt("칭호 — 조건 달성 시 영구 보유, 1개 장착 (스탯 % 적용)", Vector2(84, 144), 16, Color(1.0, 0.9, 0.6))
	var i := 0
	for id in GameData.TITLES.keys():
		var t: Dictionary = GameData.TITLES[id]
		var unlocked: bool = id in p.titles_unlocked
		var equipped: bool = p.title == id
		var y := 158 + i * 78
		var r := Rect2(84, y, 1120, 68)
		draw_style_box(_sb(Color(0.15, 0.17, 0.32, 0.98) if equipped else Color(0.1, 0.12, 0.22, 0.95), Color(1.0, 0.88, 0.45) if equipped else (Color(0.45, 0.75, 0.9) if unlocked else Color(0.35, 0.38, 0.5)), 2.5 if equipped else 1.5, 8), r)
		txt(("★ " if equipped else "") + str(t["name"]), Vector2(102, y + 28), 18, Color(1.0, 0.92, 0.6) if unlocked else Color(0.6, 0.62, 0.72))
		txt(str(t["desc"]), Vector2(102, y + 52), 14, Color(0.75, 0.95, 1.0) if unlocked else Color(0.55, 0.58, 0.68))
		txt("조건: " + str(t["cond"]), Vector2(520, y + 30), 14, Color(0.9, 0.9, 1.0))
		if unlocked:
			btn(Rect2(1080, y + 16, 108, 36), "해제" if equipped else "장착", "title_equip", true, Color(0.5, 0.4, 0.16) if equipped else Color(0.22, 0.4, 0.5), 14, id)
		else:
			txt("미해금", Vector2(1134, y + 40), 14, Color(0.65, 0.55, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
		i += 1

# ---------------------------------------------------------------- 상점
func _draw_shop(p: Player) -> void:
	txt("상점 — 골드/ZEN · 암상인(Lv.90+ 랜덤 장비)", Vector2(84, 144), 16, Color(1.0, 0.86, 0.45))
	btn(Rect2(824, 120, 184, 30), "골드/ZEN 상점", "shop_mode", true, Color(0.5, 0.4, 0.16) if shop_mode == "normal" else Color(0.18, 0.22, 0.36), 13, "normal", Color(1.0, 0.88, 0.45) if shop_mode == "normal" else Color(0.45, 0.5, 0.65))
	btn(Rect2(1016, 120, 184, 30), "암상인", "shop_mode", true, Color(0.5, 0.3, 0.42) if shop_mode == "black" else Color(0.18, 0.22, 0.36), 13, "black", Color(1.0, 0.88, 0.45) if shop_mode == "black" else Color(0.45, 0.5, 0.65))
	if shop_mode == "black":
		_draw_shop_black(p)
		return
	txt("골드 상점", Vector2(84, 166), 16, Color(1.0, 0.86, 0.45))
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(78, 154, 540, 440))
	var gi := 0
	for k in GameData.GOLD_SHOP.keys():
		var g: Dictionary = GameData.GOLD_SHOP[k]
		var y := 164 + gi * 70
		draw_style_box(_sb(Color(0.12, 0.14, 0.26, 0.95), Color(0.4, 0.46, 0.66), 1.2, 6), Rect2(86, y, 524, 62))
		icon(g["icon"], Rect2(94, y + 8, 46, 46))
		txt(str(g["name"]), Vector2(150, y + 24), 15, Color(1, 0.95, 0.85))
		txt(str(g["desc"]) + ("  (보유 %d)" % int(p.consumables.get(k, 0)) if k != "scroll_identify" else "  (보유 %d)" % int(p.consumables.get("scroll_identify", 0))), Vector2(150, y + 46), 12, Color(0.78, 0.84, 1.0))
		btn(Rect2(508, y + 14, 92, 34), "%s G" % _comma(int(g["gold"])), "gold_buy", p.gold >= int(g["gold"]), Color(0.35, 0.3, 0.18), 13, k)
		gi += 1
	txt("ZEN 상점  (ZEN %s)" % _comma(p.zen), Vector2(636, 166), 16, Color(0.82, 0.62, 1.0))
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.5, 0.4, 0.7), 1.5, 8), Rect2(630, 154, 582, 440))
	var zkeys: Array = GameData.ZEN_SHOP.keys()
	var per := 8
	var maxp: int = maxi(0, int(ceil(float(zkeys.size()) / float(per))) - 1)
	shop_page = clampi(shop_page, 0, maxp)
	for r_i in per:
		var zi: int = shop_page * per + r_i
		if zi >= zkeys.size(): break
		var k2: String = str(zkeys[zi])
		var z: Dictionary = GameData.ZEN_SHOP[k2]
		var y2 := 162 + r_i * 52
		draw_style_box(_sb(Color(0.12, 0.13, 0.26, 0.95), Color(0.42, 0.38, 0.62), 1.2, 6), Rect2(638, y2, 566, 46))
		icon(z.get("icon", "icon_zen"), Rect2(644, y2 + 5, 36, 36))
		txt(str(z["name"]).substr(0, 22), Vector2(686, y2 + 19), 13, Color(1, 0.95, 0.88))
		txt(str(z["desc"]).substr(0, 40), Vector2(686, y2 + 37), 11, Color(0.78, 0.82, 0.98))
		btn(Rect2(1116, y2 + 7, 82, 32), "%d ZEN" % int(z["zen"]), "zen_buy", p.zen >= int(z["zen"]), Color(0.36, 0.26, 0.5), 12, k2)
	btn(Rect2(638, 580, 34, 24), "<", "shop_page", shop_page > 0, Color(0.2, 0.25, 0.4), 14, -1)
	btn(Rect2(790, 580, 34, 24), ">", "shop_page", shop_page < maxp, Color(0.2, 0.25, 0.4), 14, 1)
	txt("%d/%d" % [shop_page + 1, maxp + 1], Vector2(710, 597), 13, Color(0.8, 0.85, 1), HORIZONTAL_ALIGNMENT_CENTER)
	txt("· 모든 ZEN 품목은 인게임 재화 ZEN으로만 구매합니다 (현금 결제 없음). TEST 패널에서 ZEN 지급 가능.", Vector2(84, 620), 13, Color(0.8, 0.85, 1.0))
	txt("· 아바타 구매 시 자동 착용, 페어리 탭이 아니라 아바타는 구매 즉시 외형/스탯 반영(재구매 불가 = 재설정 없이 유지).", Vector2(84, 644), 13, Color(0.8, 0.85, 1.0))

# ---------------------------------------------------------------- 월드맵
func _draw_map(p: Player) -> void:
	txt("월드맵 — 방문한 지역으로 워프 (보스 ★ / 현재 위치 ●)", Vector2(84, 144), 15, Color(1.0, 0.92, 0.65))
	txt("현재: %s  ·  방문 지역 %d/%d" % [str(GameData.MAPS.get(p.map_id, {}).get("name", p.map_id)), p.unlocked_maps.size(), GameData.MAPS.size()], Vector2(1196, 144), 13, Color(0.75, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	var regions := GameData.REGION_ORDER
	# 노드 위치 계산
	var node_pos := {}
	var region_maps := {}
	for reg in regions: region_maps[reg] = []
	for mid in GameData.MAPS.keys():
		var rg: String = str(GameData.MAPS[mid]["region"])
		if region_maps.has(rg): region_maps[rg].append(mid)
	for ri in regions.size():
		var reg2: String = regions[ri]
		var col := ri % 2; var row := int(ri / 2)
		var bx := 76.0 + col * 572.0; var by := 154.0 + row * 86.0
		var bw := 560.0; var bh := 80.0
		draw_style_box(_sb(Color(0.1, 0.13, 0.26, 0.95), Color(0.4, 0.5, 0.75), 1.5, 8), Rect2(bx, by, bw, bh))
		txt(GameData.REGION_NAME[reg2], Vector2(bx + 10, by + 20), 13, Color(1.0, 0.88, 0.55))
		var maps_in: Array = region_maps[reg2]
		for mi in maps_in.size():
			var mid2: String = maps_in[mi]
			var ncol := mi % 4; var nrow := int(mi / 4)
			var nr := Rect2(bx + 10 + ncol * 136, by + 28 + nrow * 25, 130, 22)
			node_pos[mid2] = nr
	# 연결선
	for mid3 in GameData.MAPS.keys():
		if not node_pos.has(mid3): continue
		var ex: Dictionary = GameData.MAPS[mid3].get("exits", {})
		for d in ex.keys():
			var e = ex[d]; var to := str(e.get("to", "")) if typeof(e) == TYPE_DICTIONARY else str(e)
			if node_pos.has(to) and str(to) > str(mid3):
				var a: Rect2 = node_pos[mid3]; var b: Rect2 = node_pos[to]
				draw_line(a.get_center(), b.get_center(), Color(0.4, 0.85, 1.0, 0.35), 2.0)
	# 노드
	for mid4 in node_pos.keys():
		var r: Rect2 = node_pos[mid4]
		var md: Dictionary = GameData.MAPS[mid4]
		var visited: bool = mid4 in p.unlocked_maps
		var here: bool = mid4 == p.map_id
		var has_boss: bool = md.has("boss")
		var nm: String = str(md["name"]) + ("★" if has_boss else "")
		var bg := Color(0.2, 0.42, 0.6, 0.95) if visited else Color(0.16, 0.17, 0.24, 0.9)
		var bd := Color(1.0, 0.9, 0.4) if here else (Color(0.45, 0.75, 0.95) if visited else Color(0.32, 0.34, 0.42))
		draw_style_box(_sb(bg, bd, 2.5 if here else 1.2, 5), r)
		fit_txt(nm, Vector2(r.position.x + r.size.x * 0.5, r.position.y + 16), r.size.x - 6.0, 11, Color(1, 0.97, 0.9) if visited else Color(0.6, 0.62, 0.7))
		if visited and not here:
			hotspots.append({"kind": "rect", "rect": r, "act": "map_warp", "arg": mid4})
	# 시공의 틈 안내
	txt("시공의 틈: 아르카 마을 중앙 포탈/수호자, 또는 TEST의 [시공 1층]/[시공 25층]/[시공 31층]으로 곧장 입장", Vector2(84, 668), 13, Color(0.8, 0.9, 1.0))

# ---------------------------------------------------------------- TEST
func _draw_test(p: Player) -> void:
	txt("TEST 패널 — 개발/검수용 (시우주님 전용 검수 버튼)", Vector2(84, 140), 15, Color(1.0, 0.8, 0.4))
	txt("Lv.%d  G %s  ZEN %s  스탯P %d  스킬P %d" % [p.level, _comma(p.gold), _comma(p.zen), p.stat_points, p.skill_points], Vector2(1196, 140), 13, Color(0.8, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	var items := _test_items()
	for i in items.size():
		var col := i % 5; var row := int(i / 5)
		var r := Rect2(80 + col * 230, 142 + row * 38, 222, 30)
		var enabled: bool = not (items[i][2] == false)
		var bg := Color(0.24, 0.34, 0.55)
		if items[i][3] == "gold": bg = Color(0.55, 0.42, 0.14)
		elif items[i][3] == "red": bg = Color(0.5, 0.22, 0.24)
		elif items[i][3] == "zen": bg = Color(0.4, 0.26, 0.55)
		elif items[i][3] == "green": bg = Color(0.2, 0.45, 0.32)
		btn(r, items[i][0], "test", enabled, bg, 13, [items[i][1], items[i][4] if items[i].size() > 4 else ""])

func _test_items() -> Array:
	return [
		["Lv +1", "lv1", true, "gold"], ["Lv +10", "lv10", true, "gold"], ["Lv 70 달성", "lv70", true, "gold"], ["Lv 99 달성", "lv99", true, "gold"], ["골드 +1,000,000", "gold_big", true, "gold"],
		["ZEN +10,000 지급", "zen10000", true, "zen"], ["ZEN +1,000", "zen1000", true, "zen"], ["스탯 포인트 +50", "statp", true, "green"], ["스킬 포인트 +50", "skillp", true, "green"], ["스탯 초기화", "stat_reset", true, "green"],
		["스킬 초기화", "skill_reset", true, "green"], ["식별주문서 +20", "ident20", true, "green"], ["복구 스크롤 +10", "recovery10", true, "green"], ["보호 마석 +10", "protect10", true, "green"], ["물약 HP+50/SP+50", "potions", true, "green"],
		["부활 주문서 +5", "revive5", true, "green"], ["레어 6부위 지급", "give_rare", true, "gold"], ["유니크 6부위 지급", "give_unique", true, "gold"], ["레전드 6부위 지급", "give_legend", true, "gold"], ["전설 무기 지급", "give_legend_weapon", true, "gold"],
		["용기 세트 6부위", "set_bravery", true, "gold"], ["축복 세트 6부위", "set_blessing", true, "gold"], ["명장 세트 6부위", "set_master", true, "gold"], ["투사 세트 6부위", "set_fighter", true, "gold"], ["영광 세트 6부위", "set_glory", true, "gold"],
		["광휘 세트 6부위", "set_radiance", true, "gold"], ["여명 세트 (시공)", "set_dawn", true, "gold"], ["절망 세트 (시공)", "set_despair", true, "gold"], ["희망 세트 (시공)", "set_hope", true, "gold"], ["사신 세트 (헬)", "set_reaper", true, "gold"],
		["강화석: 피흡/엠흡", "stone_absorb", true, "zen"], ["강화석: 이속/올스탯", "stone_speed", true, "zen"], ["스킬석 4종 지급", "skill_stones", true, "zen"], ["페어리 Lv.50", "fairy50", true, "green"], ["페어리: 화/수/뇌/성", "fairy_elem_cycle", true, "green"],
		["칭호 전체 해금", "titles_all", true, "green"], ["전체 회복", "heal_all", true, "green"], ["남은 스킬 모두 습득(MAX)", "skills_max", true, "green"], ["전체 맵 해금(방문 처리)", "unlock_maps", true, "green"], ["헬 모드 해금", "hell_unlock", true, "red"],
		["헬 모드 ON/OFF 전환", "hell_toggle", true, "red"], ["보스: 메가록스", "boss_megaroks", true, "red"], ["보스: 람피르", "boss_lampire", true, "red"], ["보스: 로드아곤", "boss_roadagon", true, "red"], ["보스: 라드갈", "boss_radgal", true, "red"],
		["보스: 켄 & 카이", "boss_kenkai", true, "red"], ["보스: 바르단", "boss_bardan", true, "red"], ["보스: 타르탈로스", "boss_tartalos", true, "red"], ["보스: 바스모스", "boss_basmoth", true, "red"], ["보스: 바하제르", "boss_bahager", true, "red"],
		["보스: 쿰가르", "boss_kumgar", true, "red"], ["보스: 제르바토스", "boss_jerbatos", true, "red"], ["보스: 학살자 모르그", "boss_morge", true, "red"], ["시공 1층", "tower1", true, "zen"], ["시공 25층", "tower25", true, "zen"],
		["시공 31층 (최상위)", "tower31", true, "zen"], ["직업: 블레이드 버서커", "cls_red", true, "zen"], ["직업: 건슬링어 메카닉", "cls_luka", true, "zen"], ["직업: 기공술사", "cls_arin", true, "zen"], ["직업: 성기사 팔라딘", "cls_teo", true, "zen"],
		["AUTO ON/OFF", "auto_toggle", true, "green"], ["세이브", "save", true, "green"], ["세이브 삭제", "wipe", true, "red"],
		["재료 20개씩 지급", "materials20", true, "green"], ["조합서 전체 +3", "books_all", true, "gold"], ["Lv 120 달성", "lv120", true, "gold"], ["암상인 새로고침", "black_refresh", true, "zen"], ["아레나 레이팅 +100", "arena_up", true, "red"], ["스탯 전부 분배", "alloc_all", true, "green"],
	]

func fit_txt(s: String, pos: Vector2, max_w: float, size: int, col: Color) -> void:
	var sz: int = size
	var tw: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	while tw > max_w and sz > 8:
		sz -= 1
		tw = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	draw_string(font, Vector2(pos.x - tw * 0.5, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

# ---------------------------------------------------------------- 조합서 제작 (v0.2.0)
func _draw_smith_craft(p: Player) -> void:
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(76, 154, 360, 500))
	txt("보유 조합 재료", Vector2(86, 176), 15, Color(1.0, 0.9, 0.6))
	var mi := 0
	for mid in GameData.MATERIALS.keys():
		var md: Dictionary = GameData.MATERIALS[mid]
		var y := 190 + mi * 36
		draw_style_box(_sb(Color(0.12, 0.14, 0.26, 0.95), Color(0.4, 0.46, 0.66), 1.0, 6), Rect2(84, y, 344, 32))
		txt(str(md["name"]), Vector2(92, y + 21), 13, Color(1, 0.95, 0.85))
		txt("×%d" % int(p.materials.get(mid, 0)), Vector2(420, y + 21), 14, Color(0.6, 1.0, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
		txt(str(md["desc"]), Vector2(206, y + 21), 10, Color(0.7, 0.78, 0.95))
		mi += 1
	txt("보유 조합서", Vector2(86, 420), 14, Color(1.0, 0.9, 0.6))
	var bi := 0
	for r in GameData.RECIPES:
		var cnt: int = int(p.books.get(r["book"], 0))
		if cnt <= 0: continue
		txt("%s  ×%d" % [str(r["book_name"]), cnt], Vector2(94, 442 + bi * 20), 12, Color(0.85, 0.95, 1.0))
		bi += 1
	if bi == 0:
		txt("보유한 조합서가 없습니다 — ZEN 상점 / 보스 / 퀘스트 보상", Vector2(94, 442), 11, Color(0.7, 0.7, 0.8))
	txt("· 조합서는 제작 1회당 1장 소모", Vector2(86, 638), 11, Color(0.75, 0.8, 0.95))
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(448, 154, 768, 512))
	for i in GameData.RECIPES.size():
		var rc: Dictionary = GameData.RECIPES[i]
		var y2 := 162 + i * 61
		var col: Color = GameData.RARITY_COLOR.get(str(rc["rarity"]), Color(1, 1, 1))
		draw_style_box(_sb(Color(0.12, 0.14, 0.27, 0.97), col, 1.5, 7), Rect2(456, y2, 752, 56))
		txt("[%s] %s" % [GameData.RARITY_NAME[str(rc["rarity"])], str(rc["name"])], Vector2(466, y2 + 19), 14, col)
		txt("%s · Lv.%d · 조합서 보유 %d장" % [str(rc["desc"]), int(rc["lv"]), int(p.books.get(rc["book"], 0))], Vector2(466, y2 + 36), 11, Color(0.82, 0.88, 1.0))
		var nx := 466.0
		for mid2 in rc["need"].keys():
			var have: int = int(p.materials.get(mid2, 0)); var need: int = int(rc["need"][mid2])
			var mt: String = "%s %d/%d" % [str(GameData.MATERIALS[mid2]["name"]), have, need]
			var mc: Color = Color(0.6, 1.0, 0.75) if have >= need else Color(1.0, 0.6, 0.5)
			txt(mt, Vector2(nx, y2 + 51), 10, mc)
			nx += font.get_string_size(mt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 8.0
		var err_c: String = p.can_craft(rc)
		txt("%s G" % _comma(int(rc["gold"])), Vector2(1200, y2 + 20), 12, Color(1.0, 0.86, 0.4) if p.gold >= int(rc["gold"]) else Color(1, 0.5, 0.45), HORIZONTAL_ALIGNMENT_RIGHT)
		btn(Rect2(1100, y2 + 26, 100, 26), "제작", "craft", err_c == "", Color(0.24, 0.46, 0.34), 13, str(rc["id"]))
	txt("· 조합서는 ZEN 상점·보스 드랍·퀘스트 보상으로 획득, 재료는 몬스터/보스 드랍", Vector2(84, 680), 11, Color(0.78, 0.84, 0.96))

# ---------------------------------------------------------------- 암상인 (v0.2.0)
func _draw_shop_black(p: Player) -> void:
	p.refresh_black_stock()
	txt("암상인 — Lv.90+ 고레벨 장비·세트 랜덤 판매 (10분마다 자동 갱신)", Vector2(84, 166), 14, Color(0.9, 0.75, 1.0))
	txt("보유 G %s · ZEN %s" % [_comma(p.gold), _comma(p.zen)], Vector2(1204, 166), 13, Color(1.0, 0.9, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.5, 0.4, 0.7), 1.5, 8), Rect2(76, 174, 1152, 462))
	for i in p.black_stock.size():
		var e: Dictionary = p.black_stock[i]
		var it: Dictionary = e["item"]
		var y := 184 + i * 73
		var sold: bool = bool(e.get("sold", false))
		var rc: Color = GameData.RARITY_COLOR.get(it["rarity"], Color(1, 1, 1))
		draw_style_box(_sb(Color(0.12, 0.13, 0.26, 0.96) if not sold else Color(0.09, 0.09, 0.14, 0.9), Color(0.4, 0.42, 0.6) if sold else rc, 1.5, 7), Rect2(86, y, 1132, 66))
		icon(p.item_icon(it), Rect2(94, y + 5, 56, 56), Color(1, 1, 1, 0.4 if sold else 1.0))
		txt(str(it["name"]), Vector2(158, y + 23), 15, rc if not sold else Color(0.55, 0.55, 0.62))
		var sub := "%s · Lv.%d · %s%s · 제련 +%d" % [GameData.SLOT_NAME.get(it["slot"], ""), int(it["level"]), GameData.RARITY_NAME[it["rarity"]], (" · %s 세트" % str(GameData.SETS[it["set"]]["name"])) if str(it.get("set", "")) != "" else "", int(it.get("refine", 0))]
		txt(sub, Vector2(158, y + 42), 12, Color(0.82, 0.88, 1.0))
		var lns: Array = item_lines(it, 3)
		txt(" , ".join(lns), Vector2(158, y + 59), 11, Color(1.0, 0.95, 0.78))
		if sold:
			txt("판매 완료", Vector2(1100, y + 38), 15, Color(0.6, 0.6, 0.68), HORIZONTAL_ALIGNMENT_CENTER)
		else:
			btn(Rect2(1010, y + 5, 196, 27), "골드  %s G" % _comma(int(e["gold"])), "black_buy", p.gold >= int(e["gold"]), Color(0.35, 0.3, 0.18), 12, [i, false])
			btn(Rect2(1010, y + 35, 196, 27), "ZEN  %s" % _comma(int(e["zen"])), "black_buy", p.zen >= int(e["zen"]), Color(0.36, 0.26, 0.5), 12, [i, true])
	btn(Rect2(1036, 642, 180, 30), "새로고침 (ZEN 200)", "black_reroll", p.zen >= 200, Color(0.36, 0.26, 0.5), 12)
	txt("· Lv.90~99 유니크/레전드 장비와 광휘·사신 세트를 무작위 판매", Vector2(84, 662), 12, Color(0.8, 0.85, 1.0))

# ---------------------------------------------------------------- 퀘스트 (v0.2.0)
func _draw_quest(p: Player) -> void:
	var total_m: int = GameData.QUESTS_MAIN.size()
	txt("퀘스트 — 메인 %d/%d 완료 · 서브 %d/%d 완료 (달성 시 자동 보상)" % [mini(p.quest_main, total_m), total_m, p.quest_sub_done.size(), GameData.QUESTS_SUB.size()], Vector2(84, 144), 15, Color(1.0, 0.9, 0.6))
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(76, 154, 566, 510))
	txt("메인 챕터", Vector2(90, 178), 14, Color(0.55, 0.9, 1.0))
	var start_i: int = clampi(p.quest_main - 2, 0, maxi(0, total_m - 5))
	for k in 5:
		var qi: int = start_i + k
		if qi >= total_m: break
		var q: Dictionary = GameData.QUESTS_MAIN[qi]
		var y := 188 + k * 94
		var done: bool = qi < p.quest_main
		var cur: bool = qi == p.quest_main
		var rw: Dictionary = q["rw"]
		var bd := Color(1.0, 0.85, 0.4) if cur else (Color(0.4, 0.7, 0.55) if done else Color(0.35, 0.4, 0.55))
		draw_style_box(_sb(Color(0.15, 0.17, 0.32, 0.98) if cur else Color(0.1, 0.12, 0.22, 0.92), bd, 2.5 if cur else 1.2, 7), Rect2(86, y, 546, 88))
		txt(("✔ " if done else ("▶ " if cur else "· ")) + str(q["ch"]), Vector2(98, y + 19), 11, Color(0.5, 1.0, 0.7) if done else Color(0.55, 0.9, 1.0))
		txt(str(q["title"]) + ("   [완료]" if done else ""), Vector2(98, y + 39), 15, Color(0.65, 0.75, 0.7) if done else (Color(1.0, 0.93, 0.65) if cur else Color(0.8, 0.82, 0.9)))
		txt(str(q["desc"]), Vector2(98, y + 57), 12, Color(0.8, 0.86, 0.98))
		var need: int = int(q.get("count", 1))
		var curp: int = p.quest_progress(str(q["id"]))
		if cur and need > 1:
			var br := Rect2(98, y + 64, 250, 8)
			draw_style_box(_sb(Color(0.06, 0.07, 0.14, 0.9), Color(0.4, 0.5, 0.7), 1, 3), br)
			var fr := br; fr.size.x = maxf(0.0, br.size.x * clampf(float(curp) / float(need), 0.0, 1.0))
			if fr.size.x > 1.0: draw_rect(fr, Color(0.35, 0.9, 1.0))
			txt("%d / %d" % [curp, need], Vector2(356, y + 73), 11, Color(0.6, 0.95, 1.0))
		var rtxt := "보상: %s G · EXP %s · 식별주문서 %d장" % [_comma(int(rw.get("gold", 0))), _comma(int(rw.get("exp", 0))), int(rw.get("ident", 0))]
		if rw.has("book"): rtxt += " · 조합서"
		txt(rtxt, Vector2(98, y + 83), 11, Color(0.75, 1.0, 0.82) if cur else Color(0.6, 0.68, 0.78))
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(652, 154, 566, 510))
	txt("서브 퀘스트 (자유 달성)", Vector2(666, 178), 14, Color(1.0, 0.9, 0.6))
	for i in GameData.QUESTS_SUB.size():
		var q2: Dictionary = GameData.QUESTS_SUB[i]
		var y2 := 190 + i * 59
		var done2: bool = q2["id"] in p.quest_sub_done
		var rw2: Dictionary = q2["rw"]
		draw_style_box(_sb(Color(0.1, 0.12, 0.22, 0.92), Color(0.4, 0.7, 0.55) if done2 else Color(0.35, 0.4, 0.55), 1.2, 7), Rect2(662, y2, 546, 53))
		txt(("✔ " if done2 else "◇ ") + str(q2["title"]), Vector2(674, y2 + 19), 13, Color(0.6, 1.0, 0.75) if done2 else Color(1.0, 0.93, 0.72))
		txt(str(q2["desc"]), Vector2(674, y2 + 36), 11, Color(0.82, 0.88, 1.0))
		var rtxt2 := "%s G · EXP %s · 식별서 %d" % [_comma(int(rw2.get("gold", 0))), _comma(int(rw2.get("exp", 0))), int(rw2.get("ident", 0))]
		txt(rtxt2, Vector2(1196, y2 + 19), 11, Color(0.8, 1.0, 0.85), HORIZONTAL_ALIGNMENT_RIGHT)
		txt("완료" if done2 else "진행 중", Vector2(1196, y2 + 38), 11, Color(0.6, 1.0, 0.75) if done2 else Color(0.6, 0.9, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)

# ---------------------------------------------------------------- 아레나 (v0.2.0)
func _draw_arena(p: Player) -> void:
	var board: Array = Arena.leaderboard(p)
	txt("투기장 — 비동기 PvP 아레나 (전 직업 AI 랭커 · 시즌 랭킹)", Vector2(84, 144), 15, Color(1.0, 0.9, 0.6))
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.7, 0.5, 0.85), 1.5, 8), Rect2(76, 154, 352, 510))
	txt("%s · %s" % [str(p.data["hero"]), str(p.data["name"])], Vector2(90, 180), 15, Color(0.9, 0.85, 1.0))
	txt("Lv.%d" % p.level, Vector2(416, 180), 14, Color(1, 0.95, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	txt("아레나 레이팅", Vector2(90, 208), 12, Color(0.7, 0.75, 0.95))
	txt(_comma(p.arena_rating), Vector2(90, 244), 32, Color(1.0, 0.86, 0.4))
	txt("내 순위  %d위 / %d명" % [Arena.player_rank(p), board.size()], Vector2(90, 272), 14, Color(0.55, 0.9, 1.0))
	txt("전적  %d승 %d패" % [p.arena_wins, p.arena_losses], Vector2(90, 296), 13, Color(0.9, 0.95, 1.0))
	txt("투쟁 증표 %d · 성전 명예 %d" % [p.arena_tokens, p.arena_honor], Vector2(90, 318), 13, Color(0.85, 0.75, 1.0))
	btn(Rect2(90, 334, 158, 32), "투쟁 (1v1)", "arena_mode", true, Color(0.55, 0.42, 0.16) if arena_mode == "duel" else Color(0.18, 0.22, 0.36), 13, "duel")
	btn(Rect2(256, 334, 158, 32), "성전 (3연전)", "arena_mode", true, Color(0.55, 0.42, 0.16) if arena_mode == "war" else Color(0.18, 0.22, 0.36), 13, "war")
	txt("· 투쟁: 1v1 승리 시 레이팅 +골드/ZEN/증표", Vector2(90, 392), 11, Color(0.78, 0.84, 0.97))
	txt("· 성전: 강해지는 3명 연속 격파 시 2배 보상+명예", Vector2(90, 410), 11, Color(0.78, 0.84, 0.97))
	txt("· 승리 시 레이팅 상승, 패배 시 하락 (최저 800)", Vector2(90, 428), 11, Color(0.78, 0.84, 0.97))
	txt("최근 결과", Vector2(90, 456), 13, Color(1.0, 0.9, 0.6))
	if arena_last.is_empty():
		draw_string(font, Vector2(90, 478), "아직 대전 기록이 없습니다. 오른쪽 랭커에게 [도전]하세요.", HORIZONTAL_ALIGNMENT_LEFT, 320, 12, Color(0.7, 0.72, 0.85))
	else:
		var log_arr: Array = arena_last.get("log", [])
		var yy := 478.0
		for ln in log_arr:
			draw_string(font, Vector2(90, yy), str(ln), HORIZONTAL_ALIGNMENT_LEFT, 324, 11, Color(0.85, 0.95, 1.0))
			yy += 18.0
		txt(("승리! " if bool(arena_last["win"]) else "패배 ") + "레이팅 %+d · %d G · ZEN +%d" % [int(arena_last["rating_delta"]), int(arena_last["gold"]), int(arena_last["zen"])], Vector2(90, minf(640, yy + 8)), 13, Color(0.6, 1.0, 0.75) if bool(arena_last["win"]) else Color(1.0, 0.6, 0.55))
	draw_style_box(_sb(Color(0.09, 0.1, 0.2, 0.95), Color(0.35, 0.42, 0.62), 1.5, 8), Rect2(440, 154, 800, 510))
	txt("시즌 랭킹 (AI 랭커 12명 + 나)", Vector2(454, 178), 14, Color(1.0, 0.9, 0.6))
	var total := board.size()
	var my_pos := 0
	for bi in board.size():
		if bool(board[bi].get("is_player", false)): my_pos = bi
	var st_i: int = clampi(my_pos - 4, 0, maxi(0, total - 9))
	for k in 9:
		var ei: int = st_i + k
		if ei >= total: break
		var e: Dictionary = board[ei]
		var y := 188 + k * 50
		var is_me: bool = bool(e.get("is_player", false))
		var col_c: Color = p.data["color"] if is_me else GameData.CLASSES[str(e["cls"])]["color"]
		draw_style_box(_sb(Color(0.2, 0.22, 0.4, 0.98) if is_me else Color(0.11, 0.13, 0.25, 0.95), Color(1.0, 0.88, 0.45) if is_me else Color(0.4, 0.46, 0.66), 2.0 if is_me else 1.0, 7), Rect2(450, y, 780, 44))
		txt("#%d" % int(e["rank"]), Vector2(462, y + 28), 16, Color(1.0, 0.86, 0.4))
		txt(str(e["name"]), Vector2(520, y + 19), 14, Color(1, 0.97, 0.88))
		txt("%s · Lv.%d" % [str(GameData.CLASSES[str(e["cls"])]["name"]), int(e["lv"])], Vector2(520, y + 36), 11, col_c)
		txt("레이팅 %s" % _comma(int(e["rating"])), Vector2(1092, y + 27), 14, Color(0.85, 0.9, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
		if is_me:
			txt("나", Vector2(1196, y + 27), 13, Color(1.0, 0.86, 0.4), HORIZONTAL_ALIGNMENT_CENTER)
		else:
			btn(Rect2(1104, y + 6, 98, 32), "도전", "arena_challenge", true, Color(0.5, 0.24, 0.28), 14, int(e["id"]))
	txt("· 랭커는 내 레벨·레이팅에 맞춰 비동기로 생성됩니다 · 승리로 순위를 올리세요", Vector2(454, 656), 11, Color(0.75, 0.82, 0.95))

func _comma(n: int) -> String:
	var s := str(maxi(0, n))
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0: out = "," + out
	return out

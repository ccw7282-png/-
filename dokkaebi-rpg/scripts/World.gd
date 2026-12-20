class_name World
extends Node3D
## 2.5D 전장 월드 — 3D 지형/오브젝트 + 2D 빌보드 스프라이트, 전투/자동사냥/보스/구역/상자/도감/퀘스트

var game = null
var player: Player
var hud = null
var fx: Fx
var cam_rig: Node3D
var cam: Camera3D
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var stage: Node3D

var monsters: Array = []
var projectiles: Array = []
var enemy_projectiles: Array = []
var loots: Array = []
var delayed: Array = []
var telegraphs: Array = []
var boss: Monster = null
var boss_alive := false
var boss_spawn_t := 0.0
var boss_cd := 0.0
# v0.7.0 — 필드 월드 보스 (구미호 요왕 · 철갑 도깨비 장군) · 연계 콤보 · 구역 분위기
var world_boss: Monster = null
var world_boss_alive := false
var world_boss_id := ""
var world_boss_dmg := 0.0
var world_boss_max_hp := 0.0
var world_boss_timer := 0.0
var world_boss_cd := 0.0
var combo_last := ""
var combo_last_t := 0.0
var zone_decor_count := 0
var atmosphere_nodes: Array = []
# v0.8.0 — 미혹의 정원 로그라이트 연전 · 필드 정예 요괴 · 타격감 2차
var garden_stage := 0
var garden_phase := "rest"
var garden_rest := 0.0
var garden_choices: Array = []
var garden_pick_t := 0.0
var garden_picks := 0
var garden_counts: Dictionary = {}
var garden_healed := 0.0
var garden_chain_total := 0
var elite_spawn_t := GameData.ELITE_SPAWN_PERIOD
var named_elite_total := 0
var hit_combo_n := 0
var hit_combo_t := 0.0
var last_popup_size := 0
var last_popup_color := Color(1, 1, 1)
# v0.9.0 — 칭호 체크 타이머
var title_check_t := 0.5
# v1.0.0 — 신기(神器) 공명 쿨타임 · 발동 통계
var relic_cd: Dictionary = {}
var relic_resonance_total := 0
var relic_last_resonance := ""

var auto_hunt := false
var auto_target: Monster = null
var auto_think := 0.0
var auto_roam_target := Vector2.ZERO
var auto_roam_t := 0.0
var auto_stuck_t := 0.0
var auto_last_pos := Vector2.ZERO

var shake := 0.0
var combo_count := 0
var combo_t := 0.0
var dash_t := -1.0
var dash_dir := Vector2.ZERO
var dash_hit: Array = []
var dash_speed := 23.0
var field_list: Array = []
var save_t := 0.0
var cam_yaw := 0.0
var cam_target_yaw := 0.0
var cam_look := Vector2.ZERO
var npc_time := 0.0
var portal_spin := 0.0

var zone_id := "village"
var chests_state := {}
var chests: Array = []
var npcs: Array = []
var portal_node: Node3D = null
var portal_pos := Vector2.ZERO
var portal_to := ""
var zone_spawn_timers := {}
var chest_sparkle_t := 0.0

var quest_idx := 0
var quest_prog := 0
var quest_guide_kind := ""
var quest_auto_tap := false
var guide_chest := Vector2.INF

var target_monster: Monster = null
var target_t := 0.0

# ---- v0.3.0: 비경 · 절전/오프라인 · 거래소 · 지표 ----
var dungeon_id := ""
var dungeon_floor := 0
var dungeon_wave := 0
var dungeon_cleared := 0
var dungeon_kills := 0
var dungeon_yd := 0
var dungeon_time := 0.0
var dungeon_phase := "rest"
var dungeon_rest := 0.0
var dungeon_spawn_t := 0.0
var dungeon_last_result := ""
var field_pos := Vector2.ZERO
var field_auto := false

var sleep_mode := false
var sleep_time := 0.0
var sleep_exp := 0.0
var sleep_gold := 0
var sleep_kills := 0
var sleep_yd := 0

var metric_t := 0.0
var ev_kills: Array = []
var ev_exp: Array = []
var ev_gold: Array = []
var ev_yd: Array = []
var ev_coin: Array = []
var pending_offline: Dictionary = {}

var market_listings: Array = []
var market_pending: Array = []
var market_refresh_t := 0.0
var market_next_id := 1

# ---- v0.4.0: 문파 전장(결계지 수호전 · 유물 쟁탈전) ----
var arena_units: Array = []
var arena_lantern_hp := 0.0
var arena_lantern_max := 0.0
var arena_lantern_pos := Vector2.ZERO
var arena_lantern_node: Node3D = null
var arena_lantern_core: MeshInstance3D = null
var arena_wave_n := 0
var arena_spawn_t := 0.0
var arena_scores := [0, 0, 0, 0]
var arena_defense_kills := 0
# v0.6.0 — 문파전 대보강(1~10단계 결계지 · 대형 유물 쟁탈전 · 요신 토벌령)
var arena_defense_stage := 1
var arena_elapsed := 0.0
var arena_elite_spawned := false
var arena_boss_spawned := false
var arena_sanctum_t := [0.0, 0.0]
var arena_sanctum_count := [0, 0]
var arena_repair_t := 0.0
var arena_repair_pos := Vector2.ZERO
var arena_repair_active := false
var arena_repair_node: Node3D = null
var arena_lantern_shield := 0.0
var arena_lantern_shield_max := 0.0
var arena_lantern_last_hit_t := 0.0
var arena_repair_channel := 0.0
var arena_buff_atk_t := 0.0
var arena_buff_heal_t := 0.0
var relic_type := "normal"
var relic_golden_spawned := false
var relic_golden_pending := false
var relic_shrine_cd := [0.0, 0.0]
var relic_shrine_speed_t := 0.0
var relic_shrine_shield_t := 0.0
var trial_boss: Monster = null
var trial_boss_max_hp := 0.0
var trial_damage := 0.0
var trial_ally_damage := 0.0
var mirror_stage := 1
var bgm_check_t := 0.0
var quests_check_t := 0.0
var relic_state := "none"
var relic_pos := Vector2.ZERO
var relic_carrier = null
var relic_node: Node3D = null
var relic_core: MeshInstance3D = null
var relic_respawn_t := 0.0
var relic_pickup_lock := 0.0
var relic_drop_age := 0.0
var relic_anim_t := 0.0
var player_carry := false
var dash_mult := 2.5
var dash_field: Dictionary = {}

const AIM_RANGE_MELEE := 4.6
const AIM_RANGE_RANGED := 12.0
const BASE_ATTACK_RANGE := 3.3
const BASE_ATTACK_CD := 0.46

func setup(p_game, save: Dictionary) -> void:
	game = p_game
	var st: Dictionary = save if not save.is_empty() else GameData.new_save()
	fx = Fx.new()
	add_child(fx)

	# ---- 3D 환경 ----
	world_env = WorldEnvironment.new()
	world_env.environment = Environment.new()
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 95.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)

	# ---- 카메라 리그 ----
	cam_rig = Node3D.new()
	add_child(cam_rig)
	cam = Camera3D.new()
	cam.fov = 35.0
	cam.near = 0.5
	cam.far = 230.0
	var h := 14.2
	var d := 12.8
	cam.position = Vector3(0.0, h, d)
	cam.rotation_degrees = Vector3(-rad_to_deg(atan2(h, d)), 0.0, 0.0)
	cam_rig.add_child(cam)
	cam.make_current()

	player = Player.new()
	add_child(player)
	player.setup(self)
	player.apply_save(st)

	chests_state = {}
	var cs: Dictionary = st.get("chests", {})
	for z in GameData.ZONE_ORDER:
		var arr: Array = cs.get(z, [0, 0, 0])
		var out: Array = []
		for i in 3:
			out.append(int(arr[i]) if i < arr.size() else 0)
		chests_state[z] = out
	quest_idx = clampi(int(st.get("quest_idx", 0)), 0, GameData.QUESTS.size() - 1)
	quest_prog = maxi(0, int(st.get("quest_prog", 0)))
	quest_prog = clampi(quest_prog, 0, int(quest_def()["need"]))
	auto_hunt = bool(st.get("auto", false))
	zone_id = str(st.get("zone", "village"))
	if not GameData.ZONES.has(zone_id):
		zone_id = "village"
	player.pos = Vector2(-4.0, 4.0)
	if st.has("pos") and st["pos"] is Array and st["pos"].size() >= 2:
		player.pos = Vector2(float(st["pos"][0]), float(st["pos"][1]))
	_guild_refresh_week()
	_quests_refresh(true)
	mirror_stage = clampi(int(st.get("mirror_stage", 1)), 1, GameData.MIRROR_MAX_STAGE)
	_load_market_from_save(st)
	load_zone(zone_id, true)

func _make_env() -> void:
	var env: Environment = world_env.environment
	var zd: Dictionary = GameData.ZONES[zone_id]
	if dungeon_id != "" and GameData.DUNGEONS.has(dungeon_id):
		zd = GameData.DUNGEONS[dungeon_id]
	env.background_mode = Environment.BG_COLOR
	env.background_color = zd["sky"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = zd["ambient"]
	env.ambient_light_energy = float(zd["ambient_e"])
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	if float(zd["fog"]) > 0.0:
		env.fog_enabled = true
		env.fog_light_color = zd["fog_col"]
		env.fog_density = float(zd["fog"])
		env.fog_sky_affect = 0.6
	else:
		env.fog_enabled = false
	sun.light_color = zd["sun_col"]
	sun.light_energy = float(zd["sun_e"])
	sun.rotation_degrees = Vector3(-52.0, -35.0 + cam_yaw * 20.0, 0.0)

# =====================================================================
#  구역 로딩 + 3D 스테이지 구성
# =====================================================================

func _clear_stage_nodes() -> void:
	for m in monsters:
		if is_instance_valid(m):
			m.queue_free()
	monsters.clear()
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()
	_clear_enemy_projectiles()
	for l in loots:
		if is_instance_valid(l):
			l.queue_free()
	loots.clear()
	telegraphs.clear()
	field_list.clear()
	delayed.clear()
	boss = null
	boss_alive = false
	world_boss = null
	world_boss_alive = false
	world_boss_id = ""
	world_boss_dmg = 0.0
	world_boss_max_hp = 0.0
	world_boss_timer = 0.0
	world_boss_cd = 0.0
	atmosphere_nodes.clear()
	target_monster = null
	target_t = 0.0
	dash_t = -1.0
	chests.clear()
	npcs.clear()
	portal_node = null
	portal_pos = Vector2.ZERO
	portal_to = ""
	zone_spawn_timers.clear()
	_reset_arena_state()
	if stage != null:
		stage.queue_free()
		stage = null

func _reset_arena_state() -> void:
	arena_units.clear()
	arena_lantern_hp = 0.0
	arena_lantern_max = 0.0
	arena_lantern_pos = Vector2.ZERO
	arena_lantern_node = null
	arena_lantern_core = null
	arena_wave_n = 0
	arena_spawn_t = 0.0
	arena_scores = [0, 0, 0, 0]
	arena_defense_kills = 0
	arena_elapsed = 0.0
	arena_elite_spawned = false
	arena_boss_spawned = false
	arena_sanctum_t = [0.0, 0.0]
	arena_sanctum_count = [0, 0]
	arena_repair_t = 0.0
	arena_repair_pos = Vector2.ZERO
	arena_repair_active = false
	if arena_repair_node != null and is_instance_valid(arena_repair_node):
		arena_repair_node.queue_free()
	arena_repair_node = null
	arena_lantern_shield = 0.0
	arena_lantern_shield_max = 0.0
	arena_lantern_last_hit_t = 0.0
	arena_repair_channel = 0.0
	arena_buff_atk_t = 0.0
	arena_buff_heal_t = 0.0
	relic_type = "normal"
	relic_golden_spawned = false
	relic_golden_pending = false
	relic_shrine_cd = [0.0, 0.0]
	relic_shrine_speed_t = 0.0
	relic_shrine_shield_t = 0.0
	trial_boss = null
	trial_boss_max_hp = 0.0
	trial_damage = 0.0
	trial_ally_damage = 0.0
	relic_state = "none"
	relic_pos = Vector2.ZERO
	relic_carrier = null
	relic_node = null
	relic_core = null
	relic_respawn_t = 0.0
	relic_pickup_lock = 0.0
	relic_drop_age = 0.0
	player_carry = false
	if player != null:
		player.carry_slow = 1.0
	dash_field = {}
	dash_mult = 2.5
	# v0.8.0 — 미혹의 정원 상태 초기화 + 기운(축복) 보정 해제
	garden_stage = 0
	garden_phase = "rest"
	garden_rest = 0.0
	garden_choices = []
	garden_pick_t = 0.0
	garden_picks = 0
	garden_counts = {}
	garden_healed = 0.0
	garden_chain_total = 0
	hit_combo_n = 0
	hit_combo_t = 0.0
	if player != null and player.has_garden_mods():
		player.reset_garden_mods()
		player.recalc()

func is_arena() -> bool:
	return dungeon_id != "" and GameData.DUNGEONS.has(dungeon_id) and bool(GameData.DUNGEONS[dungeon_id].get("arena", false))

## "defense" | "relic" | "trial" | ""
func arena_mode() -> String:
	if not is_arena():
		return ""
	var k: String = str(GameData.DUNGEONS[dungeon_id]["kind"])
	if k == "arena_defense":
		return "defense"
	if k == "arena_relic":
		return "relic"
	if k == "arena_garden":
		return "garden"
	return "trial"

func in_defense() -> bool:
	return arena_mode() == "defense"

func in_relic() -> bool:
	return arena_mode() == "relic"

func in_trial() -> bool:
	return arena_mode() == "trial"

func in_garden() -> bool:
	return arena_mode() == "garden"

## 현재 구역의 플레이 영역 (비경·전장은 PLAY_RECT/확장 전장 ARENA_PLAY_RECT, 필드는 확장된 zone_rect)
func play_rect() -> Rect2:
	if in_dungeon():
		return GameData.ARENA_PLAY_RECT if in_relic() else GameData.PLAY_RECT
	return GameData.zone_rect(zone_id)

func load_zone(zid: String, initial: bool = false) -> void:
	dungeon_id = ""
	zone_id = zid
	_clear_stage_nodes()
	_make_env()
	stage = Node3D.new()
	add_child(stage)
	var zd: Dictionary = GameData.ZONES[zone_id]
	_build_ground(zd)
	_build_backdrop(zd)
	match zone_id:
		"village": _build_village()
		"bamboo": _build_bamboo()
		"fog": _build_fog()
		"altar": _build_altar()
		"waste": _build_waste()
		"cave": _build_cave()
		"ruins": _build_ruins()
		"pass": _build_pass()
		"bloodmoon": _build_bloodmoon()
		"abyss": _build_abyss()
		"mirror": _build_pass()
	_build_spots(zd)
	_build_portal(zd)
	_build_chests(zd)
	_build_zone_details(zone_id)
	_build_atmosphere(zone_id, zd)
	if zone_id == "village":
		for nid in GameData.NPC_ORDER:
			var nd: Dictionary = GameData.NPCS[nid]
			_add_npc(str(nid), str(nd["name"]), str(nd["sprite"]), float(nd["h"]), nd["pos"], nd["color"])
	# 몬스터 초기 배치 — 사냥터는 스팟 무리 단위로 밀집 스폰 (구역당 21~26마리)
	if zd.has("spots"):
		for si in zd["spots"].size():
			_spawn_spot(zone_id, si)
	else:
		for z in zd["spawns"]:
			for i in int(z["max"]):
				_spawn_monster(z)
	# 보스
	boss_spawn_t = 0.0
	boss_cd = 0.0
	if zd.has("boss_kind"):
		boss_spawn_t = 2.2
	# v0.7.0 — 월드 보스 등장 타이머
	world_boss_timer = 0.0
	world_boss_cd = 0.0
	if zd.has("world_boss"):
		world_boss_id = str(zd["world_boss"])
		if GameData.WORLD_BOSSES.has(world_boss_id):
			world_boss_timer = float(GameData.WORLD_BOSSES[world_boss_id].get("spawn_cd", 60.0))
	# v0.8.0 — 정예 요괴 출현 타이머
	elite_spawn_t = GameData.ELITE_SPAWN_PERIOD_MIRROR if zid == "mirror" else GameData.ELITE_SPAWN_PERIOD
	# 카메라 스냅
	var pp := Vector3(player.pos.x, 0.0, player.pos.y)
	cam_rig.position = pp
	if hud != null and not initial:
		hud.toast("◆ %s ◆  %s" % [zd["name"], zd["sub"]], Ui.GOLD)
	if hud != null:
		hud.banner(str(zd["name"]), str(zd["sub"]))
	update_bgm()

func travel_to_zone(zid: String) -> bool:
	if not GameData.ZONES.has(zid):
		return false
	if zid == zone_id:
		return false
	# 현재 구역 나가기 저장은 load 후 수행
	zone_id = zid
	player.pos = Vector2(0.0, 4.6)
	if GameData.ZONES[zid].has("spawn_point"):
		player.pos = GameData.ZONES[zid]["spawn_point"]
	player.move_input = Vector2.ZERO
	auto_target = null
	auto_roam_t = 0.0
	guide_chest = Vector2.INF
	load_zone(zid)
	Sfx.play("portal", -2.0)
	fx.ring(player.pos, 1.2, Color(0.6, 0.9, 1.0), 0.5, 0.2, 2.4)
	save_game()
	return true

func _build_ground(zd: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var pr: Rect2 = play_rect()
	pm.size = Vector2(maxf(70.0, pr.size.x + 6.0), maxf(70.0, pr.size.x + 6.0))
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = Ui.texture("res://assets/img/" + str(zd["gnd"]))
	m.uv1_scale = Vector3(pm.size.x / 8.75, pm.size.y / 8.75, 1.0)
	m.roughness = 0.95
	m.albedo_color = Color(0.92, 0.92, 0.92)
	mi.material_override = m
	mi.position = Vector3(pr.get_center().x if not in_dungeon() else 0.0, 0, 0)
	stage.add_child(mi)

func _build_backdrop(zd: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	var pr: Rect2 = play_rect()
	var qw: float = maxf(64.0, pr.size.x + 26.0)
	var qh: float = qw * 9.0 / 16.0
	qm.size = Vector2(qw, qh)
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = Ui.texture("res://assets/img/" + str(zd["backdrop"]))
	m.disable_fog = true
	mi.material_override = m
	mi.position = Vector3(pr.get_center().x if not in_dungeon() else 0.0, qh * 0.34, pr.position.y - 13.0 if not in_dungeon() else -27.5)
	stage.add_child(mi)

func _mat(col: Color, emis: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.88
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emis
	return m

func _add_box(parent: Node3D, size: Vector3, p: Vector3, col: Color, rot_y: float = 0.0, emis: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, emis)
	mi.position = p
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, p: Vector3, col: Color, seg: int = 12, emis: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = _mat(col, emis)
	mi.position = p
	parent.add_child(mi)
	return mi

func _add_prism(parent: Node3D, size: Vector3, p: Vector3, col: Color, rot_y: float = 0.0, emis: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = _mat(col, emis)
	mi.position = p
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, r: float, p: Vector3, col: Color, emis: float = 0.0, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 7
	mi.mesh = sm
	mi.material_override = _mat(col, emis)
	mi.position = p
	mi.scale = squash
	parent.add_child(mi)
	return mi

func _house(pos: Vector2, rot_y: float = 0.0, roof_col: Color = Color(0.16, 0.2, 0.27), wall_col: Color = Color(0.83, 0.74, 0.58)) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0, pos.y)
	root.rotation.y = rot_y
	stage.add_child(root)
	# 돌 기단
	_add_box(root, Vector3(4.6, 0.35, 3.4), Vector3(0, 0.17, 0), Color(0.46, 0.44, 0.42))
	# 벽체
	_add_box(root, Vector3(3.9, 1.9, 2.7), Vector3(0, 1.3, 0), wall_col)
	# 기둥
	for sx in [-1.75, 1.75]:
		for sz in [-1.2, 1.2]:
			_add_box(root, Vector3(0.24, 2.0, 0.24), Vector3(sx, 1.35, sz), Color(0.42, 0.26, 0.16))
	# 문
	_add_box(root, Vector3(1.0, 1.45, 0.08), Vector3(0, 1.05, 1.37), Color(0.3, 0.19, 0.12))
	_add_box(root, Vector3(0.95, 0.5, 0.06), Vector3(0, 1.6, 1.4), Color(0.95, 0.82, 0.5), 0.0, 0.35)
	# 기와 지붕 (팔작지붕 느낌: 큰 프리즘 + 처마 박스)
	_add_box(root, Vector3(5.2, 0.2, 3.9), Vector3(0, 2.32, 0), Color(0.1, 0.12, 0.16))
	_add_prism(root, Vector3(5.0, 1.5, 3.6), Vector3(0, 3.15, 0), roof_col)
	_add_box(root, Vector3(5.3, 0.16, 0.3), Vector3(0, 3.98, 0), Color(0.08, 0.09, 0.12))
	# 처마 장식
	_add_box(root, Vector3(1.1, 0.14, 3.9), Vector3(-2.5, 2.3, 0), Color(0.12, 0.14, 0.18))
	_add_box(root, Vector3(1.1, 0.14, 3.9), Vector3(2.5, 2.3, 0), Color(0.12, 0.14, 0.18))

func _lantern(pos: Vector2, col: Color = Color(1.0, 0.72, 0.35), h: float = 2.1) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0, pos.y)
	stage.add_child(root)
	_add_cyl(root, 0.36, 0.46, 0.42, Vector3(0, 0.21, 0), Color(0.52, 0.5, 0.48), 8)
	_add_cyl(root, 0.16, 0.2, h, Vector3(0, 0.42 + h * 0.5, 0), Color(0.58, 0.56, 0.54), 8)
	_add_box(root, Vector3(0.66, 0.62, 0.66), Vector3(0, 0.42 + h + 0.3, 0), col, 0.0, 0.85)
	_add_prism(root, Vector3(1.0, 0.42, 1.0), Vector3(0, 0.42 + h + 0.82, 0), Color(0.24, 0.24, 0.28))
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.0
	l.omni_range = 5.0
	l.position = Vector3(0, 0.42 + h + 0.3, 0)
	root.add_child(l)

func _jangseung(pos: Vector2, h: float = 3.0, face_col: Color = Color(0.42, 0.27, 0.17), eye_col: Color = Color(1.0, 0.85, 0.4)) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0, pos.y)
	stage.add_child(root)
	_add_cyl(root, 0.3, 0.42, h, Vector3(0, h * 0.5, 0), face_col, 8)
	_add_sphere(root, 0.46, Vector3(0, h + 0.25, 0), face_col)
	_add_box(root, Vector3(0.84, 0.16, 0.4), Vector3(0, h + 1.05, 0), Color(0.14, 0.12, 0.12))
	_add_cyl(root, 0.5, 0.62, 0.24, Vector3(0, h + 0.92, 0), Color(0.14, 0.12, 0.12), 8)
	_add_sphere(root, 0.09, Vector3(-0.17, h + 0.32, 0.4), eye_col, 1.5)
	_add_sphere(root, 0.09, Vector3(0.17, h + 0.32, 0.4), eye_col, 1.5)
	_add_box(root, Vector3(0.3, 0.1, 0.08), Vector3(0, h + 0.08, 0.42), Color(0.15, 0.08, 0.06))

func _tree(pos: Vector2, trunk_h: float, leaf_col: Color, leaf_r: float, blobs: int = 3) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0, pos.y)
	stage.add_child(root)
	_add_cyl(root, 0.16, 0.26, trunk_h, Vector3(0, trunk_h * 0.5, 0), Color(0.34, 0.24, 0.16), 8)
	for i in blobs:
		var a := TAU * float(i) / float(blobs)
		_add_sphere(root, leaf_r * (1.0 if i == 0 else 0.78), Vector3(cos(a) * leaf_r * 0.55 if i > 0 else 0.0, trunk_h + leaf_r * 0.6 + (0.35 if i > 0 else 0.0), sin(a) * leaf_r * 0.55 if i > 0 else 0.0), leaf_col, 0.0, Vector3(1.0, 0.82, 1.0))

func _rock(pos: Vector2, r: float, col: Color = Color(0.44, 0.45, 0.46)) -> void:
	var mi := _add_sphere(stage, r, Vector3(pos.x, r * 0.45, pos.y), col, 0.0, Vector3(1.15, 0.72, 0.95))
	mi.rotation.y = randf() * TAU

func _bamboo(pos: Vector2, h: float, col: Color = Color(0.2, 0.42, 0.2)) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0, pos.y)
	stage.add_child(root)
	for k in 3:
		var off := Vector3(randf_range(-0.45, 0.45), 0, randf_range(-0.45, 0.45))
		var hh := h * randf_range(0.8, 1.0)
		var stalk := _add_cyl(root, 0.09, 0.13, hh, off + Vector3(0, hh * 0.5, 0), col.lerp(Color(0.34, 0.55, 0.26), randf() * 0.5), 6)
		stalk.rotation.z = randf_range(-0.07, 0.07)
		for j in 2:
			_add_sphere(root, 0.42, off + Vector3(randf_range(-0.35, 0.35), hh - 0.3 + j * 0.6, randf_range(-0.25, 0.25)), col.lerp(Color(0.3, 0.58, 0.28), 0.35), 0.0, Vector3(1.2, 0.5, 1.2))

func _pine(pos: Vector2, h: float = 4.6) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0, pos.y)
	stage.add_child(root)
	_add_cyl(root, 0.18, 0.3, h * 0.45, Vector3(0, h * 0.22, 0), Color(0.3, 0.22, 0.16), 8)
	for i in 3:
		_add_prism(root, Vector3(2.6 - i * 0.55, 1.7, 2.6 - i * 0.55), Vector3(0, h * 0.45 + i * 0.95, 0), Color(0.14, 0.34, 0.24))
		root.get_child(root.get_child_count() - 1).rotation.y = PI * 0.25 * i

func _pond(pos: Vector2, rx: float, rz: float, water_col: Color = Color(0.16, 0.36, 0.44)) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.12
	cm.radial_segments = 28
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = water_col
	m.roughness = 0.18
	m.metallic = 0.25
	m.emission_enabled = true
	m.emission = water_col
	m.emission_energy_multiplier = 0.25
	mi.material_override = m
	mi.position = Vector3(pos.x, 0.06, pos.y)
	mi.scale = Vector3(rx, 1.0, rz)
	stage.add_child(mi)
	# 돌 둘레
	for i in 12:
		var a := TAU * float(i) / 12.0
		var rp := pos + Vector2(cos(a) * rx * 1.02, sin(a) * rz * 1.02)
		_add_sphere(stage, 0.36 + randf() * 0.18, Vector3(rp.x, 0.18, rp.y), Color(0.5, 0.5, 0.48), 0.0, Vector3(1.2, 0.7, 1.0))
	# 연잎
	for i in 4:
		var lp := pos + Vector2(randf_range(-rx, rx) * 0.55, randf_range(-rz, rz) * 0.5)
		_add_sphere(stage, 0.34, Vector3(lp.x, 0.13, lp.y), Color(0.24, 0.52, 0.3), 0.0, Vector3(1.0, 0.12, 1.0))

func _bridge(pos: Vector2, rot_y: float, length: float, width: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	root.rotation.y = rot_y
	stage.add_child(root)
	_add_box(root, Vector3(width, 0.16, length), Vector3(0, 0.42, 0), Color(0.52, 0.36, 0.22))
	# 판자 홈
	for i in int(length / 0.7):
		_add_box(root, Vector3(width + 0.04, 0.04, 0.1), Vector3(0, 0.52, -length * 0.5 + 0.4 + i * 0.7), Color(0.36, 0.24, 0.14))
	# 난간 기둥 + 난간대
	for sx in [-width * 0.5, width * 0.5]:
		for sz in [-length * 0.42, -length * 0.14, length * 0.14, length * 0.42]:
			_add_cyl(root, 0.09, 0.11, 1.0, Vector3(sx, 0.85, sz), Color(0.42, 0.28, 0.16), 6)
		_add_box(root, Vector3(0.1, 0.1, length * 0.92), Vector3(sx, 1.3, 0), Color(0.48, 0.32, 0.18))
	# 아치 받침
	for sz in [-length * 0.32, length * 0.32]:
		_add_box(root, Vector3(width + 0.5, 0.12, 0.3), Vector3(0, 0.58, sz), Color(0.44, 0.3, 0.18))

func _market_stall(pos: Vector2, rot_y: float, cloth_col: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	root.rotation.y = rot_y
	stage.add_child(root)
	_add_box(root, Vector3(2.6, 0.9, 1.4), Vector3(0, 0.45, 0), Color(0.5, 0.36, 0.22))
	_add_box(root, Vector3(2.8, 0.1, 1.6), Vector3(0, 0.95, 0), Color(0.6, 0.44, 0.28))
	for sx in [-1.25, 1.25]:
		for sz in [-0.65, 0.65]:
			_add_cyl(root, 0.07, 0.08, 2.1, Vector3(sx, 1.05 + 0.95, sz), Color(0.4, 0.27, 0.16), 6)
	_add_prism(root, Vector3(3.1, 0.7, 2.0), Vector3(0, 2.75, 0), cloth_col)
	_add_box(root, Vector3(2.9, 0.14, 0.14), Vector3(0, 2.42, 0.85), cloth_col.darkened(0.25))
	for i in 3:
		_add_box(root, Vector3(0.34, 0.26, 0.34), Vector3(-0.8 + i * 0.8, 1.14, 0.2), [Color(0.8, 0.5, 0.3), Color(0.45, 0.6, 0.35), Color(0.82, 0.72, 0.4)][i])

func _gate_arch(pos: Vector2, rot_y: float, col: Color, h: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	root.rotation.y = rot_y
	stage.add_child(root)
	for sx in [-2.4, 2.4]:
		_add_box(root, Vector3(1.1, h, 1.1), Vector3(sx, h * 0.5, 0), col)
		_add_box(root, Vector3(1.5, 0.4, 1.5), Vector3(sx, 0.2, 0), col.darkened(0.2))
		_add_sphere(root, 0.72, Vector3(sx, h + 0.35, 0), col.lightened(0.08))
	_add_box(root, Vector3(6.8, 0.5, 1.4), Vector3(0, h + 0.1, 0), col.darkened(0.12))
	_add_box(root, Vector3(7.8, 0.26, 1.9), Vector3(0, h + 0.62, 0), col.darkened(0.3))
	_add_prism(root, Vector3(7.2, 0.8, 2.2), Vector3(0, h + 1.1, 0), col.darkened(0.22))

func _ruin_wall(pos: Vector2, rot_y: float, length: float, h: float, col: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	root.rotation.y = rot_y
	stage.add_child(root)
	var n := int(length / 1.4)
	for i in n:
		var hh: float = h * (0.55 + 0.45 * sin(float(i) * 1.7 + pos.x) * 0.5 + 0.45 * randf())
		_add_box(root, Vector3(1.25, hh, 0.7), Vector3(-length * 0.5 + 0.7 + i * 1.4, hh * 0.5, 0), col.darkened(randf() * 0.16))
		if i % 2 == 0:
			_add_box(root, Vector3(0.9, 0.3, 0.76), Vector3(-length * 0.5 + 0.7 + i * 1.4, hh + 0.15, 0), col.darkened(0.1))

func _pagoda(pos: Vector2, h: float, col: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	stage.add_child(root)
	_add_box(root, Vector3(3.0, 0.5, 3.0), Vector3(0, 0.25, 0), col.darkened(0.15))
	var tiers := 4
	for i in tiers:
		var y := 0.5 + i * (h / float(tiers))
		var w := 2.6 - i * 0.42
		_add_box(root, Vector3(w * 0.72, h / float(tiers) * 0.62, w * 0.72), Vector3(0, y + h / float(tiers) * 0.3, 0), col)
		_add_prism(root, Vector3(w * 1.05, 0.5, w * 1.05), Vector3(0, y + h / float(tiers) * 0.7, 0), col.darkened(0.25))
	_add_cyl(root, 0.06, 0.12, 1.1, Vector3(0, h + 0.75, 0), Color(0.6, 0.52, 0.32))
	_add_sphere(root, 0.22, Vector3(0, h + 1.3, 0), Color(0.85, 0.72, 0.38), 0.5)

func _dead_tree(pos: Vector2, h: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	stage.add_child(root)
	_add_cyl(root, 0.16, 0.3, h * 0.6, Vector3(0, h * 0.3, 0), Color(0.3, 0.24, 0.18), 7)
	for i in 4:
		var a := float(i) * 1.57 + 0.4
		var bl := h * 0.45
		var br := _add_cyl(root, 0.05, 0.12, bl, Vector3(cos(a) * bl * 0.32, h * 0.6 + bl * 0.28, sin(a) * bl * 0.32), Color(0.32, 0.26, 0.2), 5)
		br.rotation.z = cos(a) * 0.75
		br.rotation.x = sin(a) * 0.75

func _stalagmite(pos: Vector2, h: float, col: Color) -> void:
	var mi := _add_cyl(stage, 0.06, 0.62, h, Vector3(pos.x, h * 0.5, pos.y), col, 7)
	mi.rotation.y = randf() * TAU

func _crystal(pos: Vector2, h: float, col: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	stage.add_child(root)
	for i in 3:
		var a := TAU * float(i) / 3.0
		var ch := h * (0.7 + 0.3 * randf())
		var c := _add_cyl(root, 0.02, 0.3, ch, Vector3(cos(a) * 0.45, ch * 0.42, sin(a) * 0.45), col, 6, 1.1)
		c.rotation.z = cos(a) * 0.28
		c.rotation.x = sin(a) * 0.28
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 0.8
	l.omni_range = 5.0
	l.position = Vector3(0, 1.2, 0)
	root.add_child(l)

# =====================================================================
#  구역별 3D 스테이지 — v0.5.0 대확장 (마을 68×38 · 사냥터 60×33)
# =====================================================================

func _build_village() -> void:
	# 한옥 마을 대광장 — 기존 26×14.4 → 68×38 (반경 2.6배)
	# 북쪽 기와집 거리
	for hx in [-24.0, -8.0, 8.0, 24.0]:
		_house(Vector2(hx, -17.2), 0.0)
	_house(Vector2(-31.0, -8.0), PI * 0.5, Color(0.17, 0.22, 0.26))
	_house(Vector2(31.2, -7.0), -PI * 0.5, Color(0.24, 0.18, 0.16), Color(0.8, 0.7, 0.56))
	_house(Vector2(-31.0, 4.0), PI * 0.5, Color(0.2, 0.17, 0.25))
	_house(Vector2(31.0, 5.0), -PI * 0.5, Color(0.18, 0.2, 0.26))
	# 남쪽 광장 입구 대문 기둥
	for gx in [-5.2, 5.4]:
		_add_box(stage, Vector3(0.5, 2.8, 0.5), Vector3(gx, 1.4, 18.4), Color(0.5, 0.26, 0.17))
		_add_box(stage, Vector3(0.9, 0.16, 0.9), Vector3(gx, 2.9, 18.4), Color(0.15, 0.17, 0.22))
	_add_box(stage, Vector3(12.4, 0.24, 0.5), Vector3(0.0, 2.55, 18.4), Color(0.16, 0.12, 0.1))
	# 연못 + 다리 (동쪽)
	_pond(Vector2(15.0, 7.6), 5.2, 3.4)
	_bridge(Vector2(15.0, 7.6), 0.0, 4.4, 1.8)
	# 장터 (남서쪽)
	for i in 4:
		_market_stall(Vector2(-22.0 + i * 5.4, 11.2), 0.0, [Color(0.72, 0.24, 0.2), Color(0.2, 0.45, 0.6), Color(0.75, 0.6, 0.2), Color(0.35, 0.6, 0.35)][i])
	# 석등 가로
	for lx in [-12.0, -4.0, 4.0, 12.0]:
		_lantern(Vector2(lx, 2.0), Color(1.0, 0.74, 0.36))
	for p in [Vector2(-18.0, -3.0), Vector2(18.0, -3.0), Vector2(-18.0, 12.0), Vector2(20.0, 13.0)]:
		_lantern(p, Color(1.0, 0.7, 0.35), 2.2)
	# 장승
	_jangseung(Vector2(-13.0, 14.8), 3.0)
	_jangseung(Vector2(13.0, 14.8), 2.9, Color(0.38, 0.24, 0.16), Color(0.6, 0.85, 1.0))
	_jangseung(Vector2(-27.0, -14.0), 2.8)
	# 벚나무
	for t in [Vector2(-29.0, 13.0), Vector2(29.4, -13.4), Vector2(27.5, 15.5), Vector2(-26.5, 0.5), Vector2(26.0, 0.5)]:
		_tree(t, 2.4, Color(0.86, 0.56, 0.68), 0.95)
	# 수련용 허수아비 (광장 중앙)
	for hx2 in [-2.2, 2.4]:
		_add_cyl(stage, 0.12, 0.16, 1.9, Vector3(hx2, 0.95, 3.6), Color(0.45, 0.32, 0.2), 6)
		_add_box(stage, Vector3(1.1, 0.16, 0.16), Vector3(hx2, 1.55, 3.6), Color(0.45, 0.32, 0.2))
		_add_sphere(stage, 0.32, Vector3(hx2, 2.05, 3.6), Color(0.86, 0.72, 0.42))
	# 담장
	for wx in [-25.0, 25.0]:
		_add_box(stage, Vector3(10.0, 0.7, 0.45), Vector3(wx, 0.35, 17.6), Color(0.58, 0.56, 0.52))

func _build_bamboo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 46:
		var side := i % 4
		var p := Vector2.ZERO
		if side == 0: p = Vector2(rng.randf_range(-29.0, 29.0), rng.randf_range(-16.2, -12.8))
		elif side == 1: p = Vector2(rng.randf_range(-29.4, -25.2), rng.randf_range(-11.0, 10.0))
		elif side == 2: p = Vector2(rng.randf_range(25.2, 29.4), rng.randf_range(-11.0, 10.0))
		else: p = Vector2(rng.randf_range(-29.0, -9.0) if rng.randf() < 0.5 else rng.randf_range(9.0, 29.0), rng.randf_range(13.4, 16.2))
		_bamboo(p, rng.randf_range(6.0, 9.5))
	for p in [Vector2(-22.0, -3.5), Vector2(22.0, -3.0), Vector2(-21.5, 2.0), Vector2(21.0, 3.2), Vector2(-4.0, 2.0), Vector2(4.2, -1.0), Vector2(-9.0, 13.0), Vector2(9.0, 13.0), Vector2(-6.0, -13.0), Vector2(6.2, -12.8)]:
		_bamboo(p, 5.0)
	for p in [Vector2(-12.0, -9.8), Vector2(12.0, -9.6), Vector2(11.0, 5.4), Vector2(-5.0, -10.0), Vector2(22.0, 12.0), Vector2(-22.0, 12.0)]:
		_rock(p, 1.0, Color(0.36, 0.42, 0.34))
	for p in [Vector2(-8.0, 0.0), Vector2(8.0, 0.0), Vector2(-22.0, 6.0), Vector2(22.0, 6.0)]:
		_lantern(p, Color(0.45, 0.85, 1.0), 1.9)
	# 숲 속 작은 사당
	_add_box(stage, Vector3(2.6, 1.6, 1.6), Vector3(0, 0.8, -14.2), Color(0.5, 0.3, 0.2))
	_add_prism(stage, Vector3(3.2, 0.9, 2.1), Vector3(0, 2.0, -14.2), Color(0.15, 0.22, 0.2))
	_add_box(stage, Vector3(0.9, 0.5, 0.08), Vector3(0, 1.05, -13.38), Color(1.0, 0.85, 0.4), 0.0, 0.8)

func _build_fog() -> void:
	for p in [Vector2(-27.0, -14.5), Vector2(-18.0, -14.8), Vector2(-8.0, -14.6), Vector2(8.0, -14.8), Vector2(18.0, -14.6), Vector2(27.0, -14.4),
			Vector2(-27.4, -6.0), Vector2(-27.2, 2.0), Vector2(-27.4, 10.0), Vector2(27.4, -6.0), Vector2(27.2, 2.0), Vector2(27.4, 10.0),
			Vector2(-22.0, 14.6), Vector2(-10.0, 14.8), Vector2(10.0, 14.8), Vector2(22.0, 14.6)]:
		_pine(p, 5.6)
	for p in [Vector2(-24.0, -2.0), Vector2(24.0, 0.0), Vector2(-10.0, -2.5), Vector2(10.0, -2.0), Vector2(-5.0, 11.6), Vector2(5.0, 11.6), Vector2(-8.0, -13.0), Vector2(9.0, -12.8)]:
		_rock(p, 1.15, Color(0.46, 0.5, 0.52))
	for p in [Vector2(-7.0, 0.6), Vector2(7.0, 0.6), Vector2(-22.0, 7.0), Vector2(22.0, 7.0)]:
		_lantern(p, Color(0.45, 0.95, 0.9), 2.0)
	_jangseung(Vector2(-10.0, -2.0), 2.9, Color(0.36, 0.38, 0.4), Color(0.5, 0.95, 1.0))
	_jangseung(Vector2(10.0, -2.0), 2.9, Color(0.36, 0.38, 0.4), Color(0.5, 0.95, 1.0))
	_jangseung(Vector2(-23.0, -10.0), 2.8, Color(0.36, 0.38, 0.4), Color(0.5, 0.95, 1.0))
	# 오래된 돌계단 (남쪽 포탈로 이어지는 길)
	for i in 5:
		_add_box(stage, Vector3(5.2 - i * 0.4, 0.3, 1.0), Vector3(0.0, 0.15 + i * 0.26, 13.0 + i * 0.7), Color(0.48, 0.5, 0.52))

func _build_altar() -> void:
	# 중앙 제단 (계단식) — 북쪽 언덕
	var zc := -14.6
	_add_cyl(stage, 5.4, 5.8, 0.35, Vector3(0, 0.17, zc), Color(0.3, 0.26, 0.28), 24)
	_add_cyl(stage, 4.2, 4.5, 0.4, Vector3(0, 0.55, zc), Color(0.34, 0.28, 0.3), 24)
	_add_cyl(stage, 2.8, 3.1, 0.5, Vector3(0, 1.0, zc), Color(0.38, 0.3, 0.32), 24)
	_add_cyl(stage, 1.5, 1.8, 1.0, Vector3(0, 1.7, zc), Color(0.24, 0.2, 0.22), 16)
	_add_box(stage, Vector3(2.0, 0.2, 0.12), Vector3(0, 1.4, zc + 1.5), Color(1.0, 0.2, 0.16), 0.0, 1.2)
	_add_sphere(stage, 0.42, Vector3(0, 2.5, zc), Color(1.0, 0.25, 0.18), 1.2)
	# 토템 기둥
	for sx in [-5.4, 5.4]:
		_add_cyl(stage, 0.42, 0.55, 5.2, Vector3(sx, 2.6, zc + 1.0), Color(0.22, 0.16, 0.18), 8)
		_add_sphere(stage, 0.5, Vector3(sx, 5.5, zc + 1.0), Color(0.28, 0.18, 0.2))
		_add_sphere(stage, 0.11, Vector3(sx - 0.2, 5.6, zc + 1.5), Color(1.0, 0.25, 0.2), 1.4)
		_add_sphere(stage, 0.11, Vector3(sx + 0.2, 5.6, zc + 1.5), Color(1.0, 0.25, 0.2), 1.4)
		_add_box(stage, Vector3(0.9, 0.16, 0.5), Vector3(sx, 6.4, zc + 1.0), Color(0.12, 0.1, 0.1))
	# 화로
	for sx in [-10.6, 10.6]:
		_add_cyl(stage, 0.55, 0.75, 1.3, Vector3(sx, 0.65, zc + 2.0), Color(0.2, 0.18, 0.19), 10)
		_add_sphere(stage, 0.46, Vector3(sx, 1.55, zc + 2.0), Color(1.0, 0.32, 0.1), 1.4, Vector3(1.0, 1.3, 1.0))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.35, 0.2)
		l.light_energy = 1.2
		l.omni_range = 9.0
		l.position = Vector3(sx, 2.0, zc + 2.0)
		stage.add_child(l)
	# 부러진 석주 (확장 영역 둘레)
	for p in [Vector2(-24.0, -6.0), Vector2(24.0, -5.0), Vector2(-25.0, 8.0), Vector2(25.0, 9.0), Vector2(-12.0, 12.0), Vector2(12.0, 12.0)]:
		_add_cyl(stage, 0.45, 0.55, 3.0 + randf() * 0.8, Vector3(p.x, 1.6, p.y), Color(0.26, 0.24, 0.26), 8)
	# 보스 제단 바닥 룬 (중앙)
	for i in 8:
		var a := TAU * float(i) / 8.0
		_add_box(stage, Vector3(1.5, 0.04, 0.16), Vector3(cos(a) * 4.6, 0.05, -12.6 + sin(a) * 3.4), Color(1.0, 0.18, 0.14), -a, 1.1)
	_rock(Vector2(-22.0, 0.5), 0.9, Color(0.32, 0.28, 0.3))
	_rock(Vector2(22.0, 1.2), 0.8, Color(0.32, 0.28, 0.3))
	# 붉은 달
	_add_sphere(stage, 4.2, Vector3(-16.0, 17.0, -38.0), Color(0.95, 0.26, 0.22), 0.9)

func _build_waste() -> void:
	# 황무지 옛터 — 무너진 성벽과 석탑 터
	for p in [Vector2(-27.4, -12.0), Vector2(-27.6, 0.0), Vector2(-27.2, 11.0), Vector2(27.4, -12.0), Vector2(27.6, 0.0), Vector2(27.2, 11.0)]:
		_ruin_wall(p, PI * 0.5, 7.0, 2.6, Color(0.62, 0.52, 0.4))
	for p in [Vector2(-12.0, -15.6), Vector2(12.0, -15.6), Vector2(-20.0, 15.6), Vector2(20.0, 15.6)]:
		_ruin_wall(p, 0.0, 8.0, 2.4, Color(0.6, 0.5, 0.38))
	_pagoda(Vector2(0.0, -15.6), 5.0, Color(0.6, 0.54, 0.42))
	for p in [Vector2(-22.0, -4.0), Vector2(22.0, -3.0), Vector2(-23.0, 5.0), Vector2(22.5, 6.0), Vector2(-8.0, -13.0), Vector2(9.0, -13.2)]:
		_dead_tree(p, 4.6)
	for p in [Vector2(-10.0, 0.0), Vector2(10.0, -1.6), Vector2(-20.0, 11.0), Vector2(20.0, 10.0), Vector2(-4.0, 12.0), Vector2(5.0, 12.4)]:
		_rock(p, 1.1, Color(0.56, 0.46, 0.34))
	for p in [Vector2(-8.0, 3.0), Vector2(8.0, 3.0)]:
		_lantern(p, Color(1.0, 0.62, 0.3), 2.1)
	# 모래 폭군 제단 표식
	_add_cyl(stage, 2.2, 2.6, 0.3, Vector3(0, 0.15, -12.6), Color(0.4, 0.3, 0.22), 16)
	for i in 8:
		var a := TAU * float(i) / 8.0
		_add_box(stage, Vector3(1.4, 0.04, 0.16), Vector3(cos(a) * 3.4, 0.05, -12.6 + sin(a) * 2.6), Color(1.0, 0.62, 0.25), -a, 1.0)

func _build_cave() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 95
	for i in 30:
		var edge := i % 4
		var p := Vector2.ZERO
		if edge == 0: p = Vector2(rng.randf_range(-29.0, 29.0), rng.randf_range(-16.2, -13.6))
		elif edge == 1: p = Vector2(rng.randf_range(-29.4, -26.2), rng.randf_range(-13.0, 12.0))
		elif edge == 2: p = Vector2(rng.randf_range(26.2, 29.4), rng.randf_range(-13.0, 12.0))
		else: p = Vector2(rng.randf_range(-29.0, -9.0) if rng.randf() < 0.5 else rng.randf_range(9.0, 29.0), rng.randf_range(13.8, 16.2))
		_stalagmite(p, rng.randf_range(2.4, 6.2), Color(0.24, 0.36, 0.32))
	for p in [Vector2(-22.0, -4.0), Vector2(22.0, -4.0), Vector2(-22.0, 5.0), Vector2(22.0, 5.0), Vector2(-9.0, -13.6), Vector2(9.0, -13.6), Vector2(-8.0, 14.0), Vector2(8.0, 14.0)]:
		_crystal(p, 3.4, Color(0.35, 0.95, 0.5))
	for p in [Vector2(-8.0, 1.5), Vector2(8.0, 1.5), Vector2(-24.0, 12.0), Vector2(24.0, 12.0)]:
		_lantern(p, Color(0.45, 1.0, 0.55), 1.9)
	_rock(Vector2(-13.0, 0.0), 1.3, Color(0.28, 0.34, 0.32))
	_rock(Vector2(13.0, -1.0), 1.3, Color(0.28, 0.34, 0.32))
	_pond(Vector2(-18.0, 12.4), 3.6, 2.4, Color(0.12, 0.3, 0.26))
	_add_cyl(stage, 2.4, 2.8, 0.3, Vector3(0, 0.15, -12.6), Color(0.16, 0.24, 0.22), 16)

func _build_ruins() -> void:
	for p in [Vector2(-26.4, -12.0), Vector2(-26.4, -4.0), Vector2(-26.4, 4.0), Vector2(-26.4, 12.0), Vector2(26.4, -12.0), Vector2(26.4, -4.0), Vector2(26.4, 4.0), Vector2(26.4, 12.0)]:
		var h := 4.0 + randf() * 2.2
		_add_cyl(stage, 0.5, 0.62, h, Vector3(p.x, h * 0.5, p.y), Color(0.36, 0.34, 0.44), 8)
		_add_box(stage, Vector3(1.5, 0.3, 1.5), Vector3(p.x, h + 0.15, p.y), Color(0.3, 0.28, 0.38))
	_gate_arch(Vector2(0.0, -15.2), 0.0, Color(0.42, 0.36, 0.5), 5.0)
	for p in [Vector2(-13.0, -15.6), Vector2(13.0, -15.6), Vector2(-21.0, 15.5), Vector2(21.0, 15.5)]:
		_ruin_wall(p, 0.0, 7.0, 2.6, Color(0.38, 0.36, 0.46))
	for p in [Vector2(-22.0, -5.0), Vector2(22.0, -5.0), Vector2(-24.0, 8.0), Vector2(24.0, 8.0), Vector2(-9.0, 14.0), Vector2(9.0, 14.0)]:
		_pine(p, 5.0)
	for p in [Vector2(-7.5, 1.0), Vector2(7.5, 1.0), Vector2(-24.0, 0.0), Vector2(24.0, 2.0)]:
		_lantern(p, Color(0.72, 0.6, 1.0), 2.2)
	_pond(Vector2(18.0, 12.4), 3.2, 2.0, Color(0.2, 0.22, 0.4))
	_add_cyl(stage, 2.2, 2.6, 0.3, Vector3(0, 0.15, -12.6), Color(0.28, 0.24, 0.36), 16)

func _build_pass() -> void:
	# 귀문관 고갯마루 — 거대한 귀문과 사슬 석주
	_gate_arch(Vector2(0.0, -14.6), 0.0, Color(0.22, 0.16, 0.26), 7.6)
	for sx in [-6.4, 6.4]:
		_add_box(stage, Vector3(1.0, 5.2, 1.0), Vector3(sx, 2.6, -14.6), Color(0.24, 0.18, 0.28))
		_add_sphere(stage, 0.7, Vector3(sx, 5.4, -14.6), Color(0.85, 0.35, 0.3), 0.9)
	for i in 8:
		var a := TAU * float(i) / 8.0
		_add_box(stage, Vector3(1.7, 0.05, 0.18), Vector3(cos(a) * 5.2, 0.05, -12.6 + sin(a) * 3.6), Color(0.45, 0.65, 1.0), -a, 1.2)
	for p in [Vector2(-27.4, -12.0), Vector2(-27.6, 0.0), Vector2(-27.2, 11.0), Vector2(27.4, -12.0), Vector2(27.6, 0.0), Vector2(27.2, 11.0), Vector2(-13.0, 15.6), Vector2(13.0, 15.6)]:
		_rock(p, 2.2, Color(0.24, 0.2, 0.28))
	for p in [Vector2(-22.0, -4.0), Vector2(22.0, -4.0), Vector2(-23.0, 6.0), Vector2(23.0, 6.0)]:
		_add_cyl(stage, 0.45, 0.6, 5.0, Vector3(p.x, 2.5, p.y), Color(0.2, 0.16, 0.24), 8)
		_add_sphere(stage, 0.52, Vector3(p.x, 5.3, p.y), Color(0.25, 0.2, 0.3))
		_add_sphere(stage, 0.12, Vector3(p.x - 0.2, 5.4, p.y + 0.45), Color(0.5, 0.8, 1.0), 1.4)
		_add_sphere(stage, 0.12, Vector3(p.x + 0.2, 5.4, p.y + 0.45), Color(0.5, 0.8, 1.0), 1.4)
	for p in [Vector2(-9.0, 2.0), Vector2(9.0, 2.0), Vector2(-25.0, 12.0), Vector2(25.0, 12.0)]:
		_lantern(p, Color(0.55, 0.72, 1.0), 2.2)
	for sx2 in [-2.9, 2.9]:
		_add_cyl(stage, 1.0, 1.2, 0.4, Vector3(sx2, 0.2, -11.6), Color(0.2, 0.16, 0.24), 10)
		_add_sphere(stage, 0.7, Vector3(sx2, 1.0, -11.6), Color(0.4, 0.55, 1.0), 1.3, Vector3(1.0, 1.3, 1.0))

# =====================================================================
#  v0.9.0 — 초월 사냥터 9구역 혈월 마궁 · 10구역 태고의 심연
# =====================================================================
func _build_bloodmoon() -> void:
	# 혈월 마궁 — 붉은 보름달과 흑요석 궁문, 사슬 석주
	_add_sphere(stage, 5.6, Vector3(0.0, 13.5, -22.0), Color(1.0, 0.26, 0.30), 1.25)
	_add_sphere(stage, 4.2, Vector3(0.0, 13.5, -21.4), Color(1.0, 0.52, 0.46), 0.7)
	_gate_arch(Vector2(0.0, -14.6), 0.0, Color(0.26, 0.12, 0.16), 7.8)
	for sx in [-6.6, 6.6]:
		_add_box(stage, Vector3(1.1, 5.6, 1.1), Vector3(sx, 2.8, -14.6), Color(0.24, 0.1, 0.14))
		_add_sphere(stage, 0.72, Vector3(sx, 5.8, -14.6), Color(1.0, 0.34, 0.36), 1.0)
	for i in 10:
		var a := TAU * float(i) / 10.0
		_add_box(stage, Vector3(1.8, 0.05, 0.18), Vector3(cos(a) * 9.6, 0.06, -3.0 + sin(a) * 6.2), Color(1.0, 0.3, 0.34), -a, 1.25)
	for p in [Vector2(-27.4, -12.0), Vector2(-27.6, 0.0), Vector2(-27.2, 11.0), Vector2(27.4, -12.0), Vector2(27.6, 0.0), Vector2(27.2, 11.0), Vector2(-13.0, 15.6), Vector2(13.0, 15.6)]:
		_rock(p, 2.1, Color(0.26, 0.12, 0.16))
	for p in [Vector2(-12.0, -6.4), Vector2(12.0, -6.4), Vector2(-12.0, 6.8), Vector2(12.0, 6.8), Vector2(0.0, 8.6)]:
		_add_cyl(stage, 0.3, 0.42, 5.2, Vector3(p.x, 2.6, p.y), Color(0.22, 0.1, 0.14), 8)
		_add_sphere(stage, 0.36, Vector3(p.x, 5.4, p.y), Color(1.0, 0.38, 0.4), 1.5)
		_add_box(stage, Vector3(0.12, 0.12, 2.6), Vector3(p.x, 4.2, p.y), Color(0.4, 0.18, 0.22), 0.4 * float(int(p.x)))
	for p in [Vector2(-9.0, 2.0), Vector2(9.0, 2.0), Vector2(-25.0, 12.0), Vector2(25.0, 12.0)]:
		_lantern(p, Color(1.0, 0.36, 0.4), 2.4)

func _build_abyss() -> void:
	# 태고의 심연 — 원시 거신문과 푸른 심연 수정, 부유하는 룬
	for sx in [-7.2, 7.2]:
		_add_box(stage, Vector3(1.6, 7.4, 1.6), Vector3(sx, 3.7, -14.4), Color(0.1, 0.14, 0.24))
		_add_sphere(stage, 0.8, Vector3(sx, 7.8, -14.4), Color(0.42, 0.72, 1.0), 1.4)
		_add_box(stage, Vector3(4.2, 0.9, 1.3), Vector3(sx * 0.82, 7.2, -14.4), Color(0.12, 0.17, 0.28))
	for i in 12:
		var a := TAU * float(i) / 12.0
		_add_box(stage, Vector3(1.9, 0.05, 0.2), Vector3(cos(a) * 10.2, 0.06, -3.0 + sin(a) * 6.6), Color(0.4, 0.72, 1.0), -a, 1.35)
	for p in [Vector2(-27.4, -12.0), Vector2(-27.6, 0.0), Vector2(-27.2, 11.0), Vector2(27.4, -12.0), Vector2(27.6, 0.0), Vector2(27.2, 11.0), Vector2(-13.0, 15.6), Vector2(13.0, 15.6)]:
		_rock(p, 2.3, Color(0.12, 0.16, 0.26))
	for p in [Vector2(-20.0, 0.0), Vector2(20.0, 1.0), Vector2(-14.0, 11.0), Vector2(14.0, -10.8), Vector2(-6.0, -9.0), Vector2(6.0, -9.0)]:
		_crystal(p, 2.8, Color(0.45, 0.78, 1.0))
	for p in [Vector2(-13.6, -4.2), Vector2(13.6, -4.2), Vector2(-13.6, 4.6), Vector2(13.6, 4.6)]:
		_add_cyl(stage, 0.32, 0.44, 5.8, Vector3(p.x, 2.9, p.y), Color(0.1, 0.14, 0.24), 8)
		_add_sphere(stage, 0.4, Vector3(p.x, 6.1, p.y), Color(0.46, 0.76, 1.0), 1.5)
		_add_sphere(stage, 0.14, Vector3(p.x + 0.8, 5.2, p.y - 0.4), Color(0.6, 0.85, 1.0), 1.4)
	for p in [Vector2(-9.0, 2.0), Vector2(9.0, 2.0), Vector2(-25.0, 12.0), Vector2(25.0, 12.0)]:
		_lantern(p, Color(0.5, 0.78, 1.0), 2.4)

# =====================================================================
#  v0.7.0 — 8개 구역 바닥·배경 3D 디테일 + 분위기 파티클 (반딧불·안개·불씨 등)
# =====================================================================

func _decor_count() -> void:
	zone_decor_count += 1

func _build_zone_details(zid: String) -> void:
	zone_decor_count = 0
	var acc: Color = GameData.ZONES.get(zid, {}).get("accent", Color(1.0, 0.8, 0.4))
	match zid:
		"village":
			# 우물 + 두레박 지붕
			_add_cyl(stage, 0.95, 1.05, 0.9, Vector3(-16.0, 0.45, 7.0), Color(0.46, 0.45, 0.42), 14); _decor_count()
			_add_cyl(stage, 0.75, 0.75, 0.12, Vector3(-16.0, 0.92, 7.0), Color(0.12, 0.24, 0.32), 14); _decor_count()
			_add_cyl(stage, 0.1, 0.12, 2.3, Vector3(-16.75, 1.15, 7.0), Color(0.4, 0.28, 0.18), 6); _decor_count()
			_add_cyl(stage, 0.1, 0.12, 2.3, Vector3(-15.25, 1.15, 7.0), Color(0.4, 0.28, 0.18), 6); _decor_count()
			_add_prism(stage, Vector3(2.2, 0.8, 1.8), Vector3(-16.0, 2.7, 7.0), Color(0.16, 0.2, 0.26)); _decor_count()
			# 장터 앞 화분 + 등룻줄
			for i in 6:
				var fx_p := Vector2(-27.0 + i * 2.2, 14.6)
				_add_sphere(stage, 0.3, Vector3(fx_p.x, 0.35, fx_p.y), Color(0.86, 0.5, 0.6), 0.0, Vector3(1.0, 0.8, 1.0)); _decor_count()
				_add_cyl(stage, 0.05, 0.06, 1.2, Vector3(fx_p.x, 0.6, fx_p.y), Color(0.3, 0.25, 0.18), 5); _decor_count()
			for i in 5:
				_add_cyl(stage, 0.55, 0.62, 0.1, Vector3(-10.0 + i * 5.0, 0.06, 9.0), Color(0.58, 0.54, 0.48), 10); _decor_count()
			# 중앙 등롯대 4개
			for p in [Vector2(-7.0, 6.2), Vector2(7.0, 6.2), Vector2(-7.0, -1.2), Vector2(7.0, -1.2)]:
				_add_cyl(stage, 0.08, 0.1, 2.2, Vector3(p.x, 1.1, p.y), Color(0.32, 0.22, 0.14), 6); _decor_count()
				_add_sphere(stage, 0.24, Vector3(p.x, 2.32, p.y), Color(1.0, 0.8, 0.42), 1.2); _decor_count()
		"bamboo":
			# 대궁 디딤돌 길 + 들꽃 + 대나무 울타리
			for i in 9:
				_add_cyl(stage, 0.5, 0.56, 0.08, Vector3(-9.0 + i * 2.25, 0.05, -1.5 + sin(i * 0.7) * 1.8), Color(0.46, 0.48, 0.4), 9); _decor_count()
			for i in 14:
				var fp := Vector2(-24.0 + float(i % 7) * 8.0, -11.0 + float(int(i / 7.0)) * 22.0)
				_add_sphere(stage, 0.22, Vector3(fp.x, 0.22, fp.y), Color(0.9, 0.72, 0.8) if i % 2 == 0 else Color(0.75, 0.92, 0.6), 0.25, Vector3(1.0, 0.6, 1.0)); _decor_count()
			for i in 5:
				_add_box(stage, Vector3(0.12, 1.3, 0.12), Vector3(-10.0 + i * 0.5, 0.65, 12.2), Color(0.34, 0.42, 0.24)); _decor_count()
				_add_box(stage, Vector3(0.1, 0.12, 2.4), Vector3(-10.0 + i * 0.5, 1.05, 11.0), Color(0.34, 0.42, 0.24)); _decor_count()
			for p in [Vector2(-19.0, -10.5), Vector2(19.0, 10.8)]:
				_add_cyl(stage, 0.42, 0.52, 0.7, Vector3(p.x, 0.35, p.y), Color(0.44, 0.42, 0.36), 10); _decor_count()
				_add_sphere(stage, 0.3, Vector3(p.x, 0.95, p.y), Color(0.56, 0.9, 0.72), 0.8); _decor_count()
		"fog":
			# 안개 연못 + 이끼 낀 비석 + 갈대
			for p in [Vector2(-19.0, 6.0), Vector2(18.0, -6.0), Vector2(0.0, 2.4)]:
				var mist := _add_sphere(stage, 2.0, Vector3(p.x, 0.12, p.y), Color(0.68, 0.8, 0.9, 0.2), 0.25, Vector3(1.8, 0.06, 1.4)); _decor_count()
				var mm := StandardMaterial3D.new()
				mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mm.albedo_color = Color(0.68, 0.8, 0.9, 0.16)
				mm.emission_enabled = true
				mm.emission = Color(0.55, 0.7, 0.85)
				mm.emission_energy_multiplier = 0.35
				mist.material_override = mm
			for i in 10:
				var rp := Vector2(-24.0 + float(i % 5) * 12.0, -13.2 + float(int(i / 5.0)) * 26.4)
				_add_box(stage, Vector3(0.06, 1.2, 0.06), Vector3(rp.x, 0.6, rp.y), Color(0.42, 0.52, 0.46), 0.0); _decor_count()
				_add_sphere(stage, 0.09, Vector3(rp.x, 1.25, rp.y), Color(0.7, 0.85, 0.8), 0.1, Vector3(1.0, 2.2, 1.0)); _decor_count()
			for p in [Vector2(-14.0, 4.0), Vector2(14.0, -4.0), Vector2(4.0, 10.0), Vector2(-4.0, -10.0)]:
				_add_box(stage, Vector3(0.9, 1.5, 0.22), Vector3(p.x, 0.75, p.y), Color(0.42, 0.46, 0.48), randf_range(-0.2, 0.2)); _decor_count()
				_add_sphere(stage, 0.16, Vector3(p.x, 1.55, p.y), Color(0.55, 0.95, 1.0), 1.0); _decor_count()
		"altar":
			# 제단 대형 룬 링 + 뗄 수 있는 흑요석 석주 + 화로 보강
			for i in 12:
				var a := TAU * float(i) / 12.0
				_add_box(stage, Vector3(1.6, 0.05, 0.2), Vector3(cos(a) * 8.2, 0.06, -12.6 + sin(a) * 6.0), Color(1.0, 0.26, 0.2), -a, 1.3); _decor_count()
			for i in 8:
				var a2 := TAU * float(i) / 8.0
				var op := Vector3(cos(a2) * 13.0, 2.4, sin(a2) * 8.0 + 0.0)
				_add_box(stage, Vector3(1.1, 4.8, 1.1), op, Color(0.16, 0.12, 0.16), a2 * 0.3); _decor_count()
				_add_sphere(stage, 0.24, Vector3(op.x, 5.0, op.z), Color(1.0, 0.34, 0.26), 1.6); _decor_count()
			for p in [Vector2(-7.0, 10.6), Vector2(7.0, 10.6), Vector2(-20.0, -2.0), Vector2(20.0, -2.0)]:
				_add_cyl(stage, 0.36, 0.5, 0.9, Vector3(p.x, 0.45, p.y), Color(0.22, 0.18, 0.2), 10); _decor_count()
				_add_sphere(stage, 0.32, Vector3(p.x, 1.05, p.y), Color(1.0, 0.4, 0.14), 1.5, Vector3(1.0, 1.3, 1.0)); _decor_count()
		"waste":
			# 무너진 수레·마른 우물·모래 더미·부러진 기둥
			_add_box(stage, Vector3(2.6, 0.5, 1.4), Vector3(-12.0, 0.55, 6.5), Color(0.44, 0.34, 0.22), 0.4); _decor_count()
			_add_cyl(stage, 0.7, 0.7, 0.16, Vector3(-10.8, 0.35, 6.0), Color(0.3, 0.24, 0.16), 12).rotation.z = PI * 0.5; _decor_count()
			_add_cyl(stage, 0.7, 0.7, 0.16, Vector3(-11.4, 0.35, 7.2), Color(0.3, 0.24, 0.16), 12).rotation.z = PI * 0.5; _decor_count()
			for i in 10:
				var sp := Vector2(-24.0 + float(i % 5) * 12.0, -13.8 + float(int(i / 5.0)) * 27.6)
				_add_sphere(stage, 1.1, Vector3(sp.x, 0.24, sp.y), Color(0.72, 0.58, 0.38), 0.0, Vector3(1.5, 0.34, 1.0)); _decor_count()
			for p in [Vector2(-6.0, -8.0), Vector2(7.0, -8.5), Vector2(-16.0, 2.6), Vector2(16.0, 2.2)]:
				_add_cyl(stage, 0.38, 0.52, 2.2 + randf() * 1.2, Vector3(p.x, 1.2, p.y), Color(0.54, 0.46, 0.36), 8); _decor_count()
				_add_cyl(stage, 0.3, 0.42, 0.5, Vector3(p.x, 2.6, p.y), Color(0.5, 0.42, 0.32), 8).rotation.z = 0.35; _decor_count()
		"cave":
			# 발광 버섯 군락 + 수정 + 지하수 안개
			for i in 12:
				var mp := Vector2(-25.0 + float(i % 6) * 10.0, -12.5 + float(int(i / 6.0)) * 25.0 + randf_range(-1.0, 1.0))
				var h := randf_range(0.5, 1.0)
				_add_cyl(stage, 0.08, 0.11, h, Vector3(mp.x, h * 0.5, mp.y), Color(0.72, 0.82, 0.68), 6); _decor_count()
				_add_sphere(stage, 0.26, Vector3(mp.x, h + 0.08, mp.y), Color(0.45, 1.0, 0.65), 1.4, Vector3(1.0, 0.55, 1.0)); _decor_count()
			for p in [Vector2(-20.0, 0.0), Vector2(20.0, 1.0), Vector2(-14.0, 11.0), Vector2(14.0, -10.8)]:
				_crystal(p, 2.2, Color(0.55, 0.9, 1.0)); _decor_count()
			for p in [Vector2(0.0, 5.0), Vector2(-12.0, -4.0), Vector2(12.0, -4.0)]:
				_add_sphere(stage, 1.8, Vector3(p.x, 0.1, p.y), Color(0.2, 0.5, 0.4, 0.25), 0.3, Vector3(1.6, 0.05, 1.1)); _decor_count()
		"ruins":
			# 부러진 석상·기둥 잔해·보랏빛 화로
			for p in [Vector2(-12.0, -6.0), Vector2(12.0, -6.0), Vector2(-12.0, 6.0), Vector2(12.0, 6.0)]:
				_add_box(stage, Vector3(1.2, 0.8, 1.2), Vector3(p.x, 0.4, p.y), Color(0.34, 0.32, 0.42)); _decor_count()
				_add_cyl(stage, 0.42, 0.52, 2.0, Vector3(p.x, 1.8, p.y), Color(0.38, 0.36, 0.46), 8); _decor_count()
				_add_sphere(stage, 0.36, Vector3(p.x, 2.95, p.y), Color(0.4, 0.38, 0.5), 0.0, Vector3(1.0, 1.15, 1.0)); _decor_count()
				_add_sphere(stage, 0.09, Vector3(p.x - 0.15, 3.0, p.y + 0.32), Color(0.75, 0.6, 1.0), 1.5); _decor_count()
				_add_sphere(stage, 0.09, Vector3(p.x + 0.15, 3.0, p.y + 0.32), Color(0.75, 0.6, 1.0), 1.5); _decor_count()
			for i in 8:
				var a := TAU * float(i) / 8.0
				_add_cyl(stage, 0.5, 0.6, 0.5 + randf() * 1.4, Vector3(cos(a) * 17.0, 0.5, sin(a) * 10.0), Color(0.36, 0.34, 0.44), 8); _decor_count()
			for p in [Vector2(-8.0, 10.5), Vector2(8.0, 10.5)]:
				_add_cyl(stage, 0.32, 0.44, 0.9, Vector3(p.x, 0.45, p.y), Color(0.26, 0.24, 0.36), 10); _decor_count()
				_add_sphere(stage, 0.3, Vector3(p.x, 1.05, p.y), Color(0.72, 0.55, 1.0), 1.5, Vector3(1.0, 1.25, 1.0)); _decor_count()
		"pass", "mirror":
			# 사슬 석주 · 귀화 등롯대 · 룬 바닥
			for i in 10:
				var a := TAU * float(i) / 10.0
				_add_box(stage, Vector3(1.8, 0.05, 0.18), Vector3(cos(a) * 9.4, 0.06, -3.0 + sin(a) * 6.4), Color(0.5, 0.7, 1.0) if zid == "pass" else Color(0.78, 0.55, 1.0), -a, 1.2); _decor_count()
			for p in [Vector2(-12.0, -6.4), Vector2(12.0, -6.4), Vector2(-12.0, 6.8), Vector2(12.0, 6.8), Vector2(0.0, 8.6)]:
				_add_cyl(stage, 0.14, 0.18, 3.4, Vector3(p.x, 1.7, p.y), Color(0.18, 0.14, 0.22), 6); _decor_count()
				_add_sphere(stage, 0.26, Vector3(p.x, 3.56, p.y), Color(0.55, 0.75, 1.0) if zid == "pass" else Color(0.78, 0.55, 1.0), 1.4); _decor_count()
			for i in 6:
				_add_box(stage, Vector3(0.08, 1.5, 0.08), Vector3(-10.0 + i * 4.0, 0.75, 12.6), Color(0.22, 0.18, 0.26)); _decor_count()
				_add_box(stage, Vector3(0.06, 0.06, 3.6), Vector3(-10.0 + i * 4.0, 1.2, 10.8), Color(0.3, 0.26, 0.34)); _decor_count()
		"bloodmoon":
			# 붉은 월광 화로 · 사슬 장식 · 핏빛 카펫 돌 · 옥좌
			for p in [Vector2(-8.0, 10.6), Vector2(8.0, 10.6), Vector2(-21.0, -2.0), Vector2(21.0, -2.0)]:
				_add_cyl(stage, 0.38, 0.52, 0.95, Vector3(p.x, 0.48, p.y), Color(0.24, 0.1, 0.14), 10); _decor_count()
				_add_sphere(stage, 0.34, Vector3(p.x, 1.12, p.y), Color(1.0, 0.34, 0.32), 1.55, Vector3(1.0, 1.3, 1.0)); _decor_count()
			for i in 6:
				_add_cyl(stage, 0.7, 0.78, 0.1, Vector3(-10.0 + i * 4.0, 0.06, 9.6), Color(0.42, 0.14, 0.18), 10); _decor_count()
				_add_box(stage, Vector3(0.1, 0.1, 2.2), Vector3(-10.0 + i * 4.0, 1.3, 12.4), Color(0.4, 0.18, 0.22)); _decor_count()
			_add_box(stage, Vector3(3.2, 1.4, 2.2), Vector3(0.0, 0.7, -12.8), Color(0.2, 0.08, 0.12)); _decor_count()
			_add_box(stage, Vector3(1.8, 2.6, 0.7), Vector3(0.0, 2.6, -13.2), Color(0.26, 0.1, 0.14)); _decor_count()
			_add_sphere(stage, 0.42, Vector3(0.0, 4.1, -13.2), Color(1.0, 0.38, 0.4), 1.5); _decor_count()
			for p in [Vector2(-16.0, 4.0), Vector2(16.0, 4.0), Vector2(-16.0, -9.0), Vector2(16.0, -9.0)]:
				_add_cyl(stage, 0.24, 0.3, 3.6, Vector3(p.x, 1.8, p.y), Color(0.2, 0.1, 0.13), 6); _decor_count()
		"abyss":
			# 원시 룬석 · 심연 수정 군락 · 부유석
			for i in 10:
				var a := TAU * float(i) / 10.0
				_add_sphere(stage, 0.26, Vector3(cos(a) * 11.0, 2.4 + 0.5 * sin(float(i) * 1.7), sin(a) * 7.2), Color(0.45, 0.75, 1.0), 1.3); _decor_count()
			for p in [Vector2(-19.0, 6.2), Vector2(19.0, -6.2), Vector2(0.0, 2.4), Vector2(-10.0, -10.6), Vector2(10.0, 10.6)]:
				_add_box(stage, Vector3(1.0, 1.8, 0.24), Vector3(p.x, 0.9, p.y), Color(0.14, 0.2, 0.32), 0.3 * float(int(p.x))); _decor_count()
				_add_sphere(stage, 0.18, Vector3(p.x, 1.95, p.y), Color(0.55, 0.85, 1.0), 1.4); _decor_count()
			for p in [Vector2(-8.0, 10.8), Vector2(8.0, 10.8), Vector2(-22.0, 0.0), Vector2(22.0, 0.0)]:
				_crystal(p, 1.8, Color(0.42, 0.7, 1.0)); _decor_count()
			for p in [Vector2(-5.0, -11.0), Vector2(5.0, -11.0)]:
				_add_box(stage, Vector3(2.2, 1.5, 1.6), Vector3(p.x, 0.75, p.y), Color(0.12, 0.16, 0.26)); _decor_count()
			_add_cyl(stage, 1.2, 1.5, 0.45, Vector3(0.0, 0.22, -12.8), Color(0.12, 0.16, 0.26), 12); _decor_count()
			_add_sphere(stage, 0.7, Vector3(0.0, 1.15, -12.8), Color(0.42, 0.72, 1.0), 1.5, Vector3(1.0, 1.3, 1.0)); _decor_count()
		_:
			for i in 6:
				_add_cyl(stage, 0.5, 0.6, 0.1, Vector3(-15.0 + i * 6.0, 0.06, 4.0), acc, 10); _decor_count()

func _build_atmosphere(zid: String, zd: Dictionary) -> void:
	var pr: Rect2 = play_rect()
	var center: Vector2 = pr.get_center()
	var cfg := {
		"village": {"col": Color(1.0, 0.72, 0.82), "amt": 22, "life": 7.0, "grav": Vector3(0, -0.35, 0), "vel": 0.4, "size": 0.22, "h": 4.2},
		"bamboo": {"col": Color(0.75, 1.0, 0.55), "amt": 30, "life": 5.5, "grav": Vector3(0, 0.15, 0), "vel": 0.35, "size": 0.2, "h": 2.8},
		"fog": {"col": Color(0.72, 0.86, 1.0), "amt": 34, "life": 8.0, "grav": Vector3(0, 0.04, 0), "vel": 0.25, "size": 0.26, "h": 3.2},
		"altar": {"col": Color(1.0, 0.45, 0.24), "amt": 28, "life": 5.0, "grav": Vector3(0, 0.5, 0), "vel": 0.5, "size": 0.2, "h": 2.6},
		"waste": {"col": Color(1.0, 0.78, 0.5), "amt": 26, "life": 7.5, "grav": Vector3(0, 0.06, 0), "vel": 0.6, "size": 0.24, "h": 3.4},
		"cave": {"col": Color(0.5, 1.0, 0.68), "amt": 26, "life": 6.5, "grav": Vector3(0, 0.16, 0), "vel": 0.3, "size": 0.2, "h": 2.6},
		"ruins": {"col": Color(0.76, 0.6, 1.0), "amt": 28, "life": 6.0, "grav": Vector3(0, 0.2, 0), "vel": 0.4, "size": 0.22, "h": 3.4},
		"pass": {"col": Color(0.55, 0.78, 1.0), "amt": 30, "life": 6.0, "grav": Vector3(0, 0.24, 0), "vel": 0.45, "size": 0.22, "h": 3.6},
		"bloodmoon": {"col": Color(1.0, 0.42, 0.44), "amt": 32, "life": 6.2, "grav": Vector3(0, 0.26, 0), "vel": 0.5, "size": 0.22, "h": 3.8},
		"abyss": {"col": Color(0.5, 0.78, 1.0), "amt": 34, "life": 6.8, "grav": Vector3(0, 0.18, 0), "vel": 0.42, "size": 0.24, "h": 4.0},
		"mirror": {"col": Color(0.82, 0.55, 1.0), "amt": 30, "life": 6.0, "grav": Vector3(0, 0.24, 0), "vel": 0.45, "size": 0.22, "h": 3.6},
	}
	var c: Dictionary = cfg.get(zid, cfg["pass"])
	var cp := CPUParticles3D.new()
	cp.name = "AtmosphereParticles"
	cp.amount = int(c["amt"])
	cp.lifetime = float(c["life"])
	cp.preprocess = float(c["life"]) * 0.6
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(pr.size.x * 0.44, 1.2, pr.size.y * 0.44)
	cp.direction = Vector3(0, 1, 0)
	cp.spread = 80.0
	cp.gravity = c["grav"]
	cp.initial_velocity_min = float(c["vel"]) * 0.5
	cp.initial_velocity_max = float(c["vel"])
	cp.scale_amount_min = float(c["size"]) * 0.6
	cp.scale_amount_max = float(c["size"])
	cp.position = Vector3(center.x, float(c["h"]), center.y)
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	cp.mesh = qm
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.albedo_texture = Ui.texture("res://assets/img/glow.png")
	pm.albedo_color = c["col"]
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	cp.material_override = pm
	cp.local_coords = false
	stage.add_child(cp)
	atmosphere_nodes.append(cp)

## v0.5.0 — 사냥 스팟 바닥 표식 링 + 깃발 + 이름표 (제1무리~제5무리)
func _build_spots(zd: Dictionary) -> void:
	if not zd.has("spots"):
		return
	var accent: Color = zd.get("accent", Color(1.0, 0.8, 0.4))
	for si in zd["spots"].size():
		var spot: Dictionary = zd["spots"][si]
		var c: Vector2 = spot["center"]
		var rad: float = float(spot.get("radius", 2.4)) + 0.9
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rad - 0.14
		tm.outer_radius = rad
		tm.rings = 40
		tm.ring_segments = 6
		ring.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.albedo_color = Color(accent.r, accent.g, accent.b, 0.62)
		ring.material_override = rm
		ring.position = Vector3(c.x, 0.065, c.y)
		stage.add_child(ring)
		# 사냥 스팟 표지 깃대 + 이름표
		var lp: Vector2 = c + Vector2(0.0, -rad - 0.25)
		_add_cyl(stage, 0.09, 0.12, 2.6, Vector3(lp.x, 1.3, lp.y), Color(0.42, 0.32, 0.2), 6)
		_add_box(stage, Vector3(1.05, 0.64, 0.05), Vector3(lp.x + 0.5, 2.34, lp.y), accent.darkened(0.15), 0.0, 0.35)
		var lbl := Label3D.new()
		lbl.text = str(spot["name"])
		lbl.font = Ui.sans()
		lbl.font_size = 20
		lbl.outline_size = 8
		lbl.modulate = accent.lightened(0.25)
		lbl.outline_modulate = Color(0.03, 0.02, 0.02)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.fixed_size = true
		lbl.pixel_size = 0.0010
		lbl.position = Vector3(lp.x, 3.25, lp.y)
		stage.add_child(lbl)

func _build_portal(zd: Dictionary) -> void:
	portal_pos = zd["portal"]
	portal_to = str(zd["portal_to"])
	portal_node = Node3D.new()
	portal_node.position = Vector3(portal_pos.x, 0, portal_pos.y)
	stage.add_child(portal_node)
	_add_cyl(portal_node, 1.3, 1.5, 0.14, Vector3(0, 0.07, 0), Color(0.32, 0.36, 0.42), 16)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72
	tm.outer_radius = 1.0
	tm.rings = 36
	tm.ring_segments = 8
	var ring := MeshInstance3D.new()
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.45, 0.85, 1.0)
	rm.emission_enabled = true
	rm.emission = Color(0.45, 0.85, 1.0)
	rm.emission_energy_multiplier = 2.2
	ring.material_override = rm
	ring.position = Vector3(0, 1.5, 0)
	ring.rotation.x = PI * 0.5
	ring.scale = Vector3(1.0, 1.0, 1.0)
	ring.name = "Ring"
	portal_node.add_child(ring)
	var core := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(3.0, 3.0)
	core.mesh = qm
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cm.albedo_texture = Ui.texture("res://assets/img/glow.png")
	cm.albedo_color = Color(0.4, 0.75, 1.0, 0.55)
	cm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cm.billboard_keep_scale = true
	core.material_override = cm
	core.position = Vector3(0, 1.5, 0)
	portal_node.add_child(core)
	var l := OmniLight3D.new()
	l.light_color = Color(0.45, 0.8, 1.0)
	l.light_energy = 1.6
	l.omni_range = 7.0
	l.position = Vector3(0, 1.6, 0)
	portal_node.add_child(l)
	var lbl := Label3D.new()
	lbl.text = "포탈 → %s" % str(GameData.ZONES[portal_to]["name"])
	lbl.font = Ui.sans()
	lbl.font_size = 20
	lbl.outline_size = 8
	lbl.modulate = Color(0.72, 0.92, 1.0)
	lbl.outline_modulate = Color(0.03, 0.05, 0.09)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.fixed_size = true
	lbl.pixel_size = 0.0009
	lbl.position = Vector3(0, 3.15, 0)
	portal_node.add_child(lbl)

func _build_chests(zd: Dictionary) -> void:
	if not chests_state.has(zone_id) or not GameData.CHEST_REWARDS.has(zone_id) or (zd.get("chests", []) as Array).is_empty():
		return
	var states: Array = chests_state[zone_id]
	var rewards: Array = GameData.CHEST_REWARDS[zone_id]
	for i in zd["chests"].size():
		var cp: Vector2 = zd["chests"][i]
		var opened: bool = int(states[i]) == 1
		var root := Node3D.new()
		root.position = Vector3(cp.x, 0, cp.y)
		stage.add_child(root)
		var spr := Sprite3D.new()
		spr.texture = Ui.texture("res://assets/img/chest.png")
		spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		spr.shaded = false
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var th: float = maxf(1.0, float(spr.texture.get_height()))
		spr.pixel_size = 1.5 / th
		spr.offset = Vector2(0, th * 0.5)
		spr.modulate = Color(0.45, 0.45, 0.5, 0.55) if opened else Color(1, 1, 1, 1)
		root.add_child(spr)
		var sh := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.0, 1.0)
		sh.mesh = qm
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_texture = Ui.texture("res://assets/img/shadow.png")
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sh.material_override = sm
		sh.rotation.x = -PI * 0.5
		sh.position = Vector3(0, 0.03, 0)
		sh.scale = Vector3(1.8, 1.0, 1.2)
		root.add_child(sh)
		chests.append({"pos": cp, "idx": i, "opened": opened, "node": root, "sprite": spr, "reward": rewards[i]})

func _add_npc(id: String, name: String, sp: String, h: float, pos: Vector2, label_col: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0, pos.y)
	stage.add_child(root)
	var sheet: String = sp.replace(".png", "_sheet.png")
	var used_sheet: bool = ResourceLoader.exists("res://assets/img/" + sheet)
	var tex: Texture2D = Ui.texture("res://assets/img/" + sheet) if used_sheet else Ui.texture("res://assets/img/" + sp)
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.shaded = false
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# v0.5.0 — 시트(8프레임) 파일은 종횡비와 무관하게 8프레임 빌보드로 표시 (npc_guild 시트 1216×306 = aspect 3.97 보정)
	if tex != null and (used_sheet or tex.get_width() >= tex.get_height() * 4):
		spr.hframes = 8
		spr.frame = 6
	var th: float = maxf(1.0, float(tex.get_height()))
	spr.pixel_size = h / th
	spr.offset = Vector2(0, th * 0.5)
	root.add_child(spr)
	var lbl := Label3D.new()
	lbl.text = name
	lbl.font = Ui.sans()
	lbl.font_size = 22
	lbl.outline_size = 8
	lbl.modulate = label_col
	lbl.outline_modulate = Color(0.03, 0.02, 0.02)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.fixed_size = true
	lbl.pixel_size = 0.0011
	lbl.position = Vector3(0, h + 0.55, 0)
	root.add_child(lbl)
	npcs.append({"id": id, "name": name, "pos": pos, "node": root})

# =====================================================================
#  몬스터 스폰
# =====================================================================

func _spawn_monster(zone: Dictionary) -> Monster:
	var c: Vector2 = zone["center"]
	var r: float = float(zone["radius"])
	var a := randf() * TAU
	var rr := sqrt(randf()) * r * 0.85
	var p := c + Vector2(cos(a), sin(a) * 0.7) * rr
	var pr: Rect2 = play_rect()
	p.x = clampf(p.x, pr.position.x + 0.6, pr.end.x - 0.6)
	p.y = clampf(p.y, pr.position.y + 0.6, pr.end.y - 0.6)
	var m := Monster.new()
	m.setup(self, str(zone["kind"]), _zone_monster_level(GameData.ZONES[zone_id]), p, 1.0)
	add_child(m)
	monsters.append(m)
	return m

## v0.5.0 — 구역 권장 레벨 구간으로 몬스터 레벨 보정 (플레이어 레벨을 구간 안으로 클램프)
func _zone_monster_level(zd: Dictionary) -> int:
	if bool(zd.get("mirror", false)):
		return 99
	var lv_min: int = int(zd.get("lv_min", 1))
	var lv_max: int = int(zd.get("lv_max", GameData.MAX_LEVEL))
	return clampi(maxi(1, player.level), lv_min, lv_max)

func _count_kind(kind: String) -> int:
	var n := 0
	for m in monsters:
		if is_instance_valid(m) and m.alive and m.kind == kind:
			n += 1
	return n

## 스팟 무리(si)의 살아있는 몬스터 수
func _count_spot(si: int) -> int:
	var n := 0
	for m in monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally and m.spot_index == si:
			n += 1
	return n

## 사냥 스팟(si)에 부족한 만큼 몰이사냥 무리를 채운다 (구역당 21~26마리)
func _spawn_spot(zid: String, si: int) -> int:
	if not GameData.ZONES.has(zid):
		return 0
	var zd: Dictionary = GameData.ZONES[zid]
	var spots: Array = zd.get("spots", [])
	if si < 0 or si >= spots.size():
		return 0
	var spot: Dictionary = spots[si]
	var alive: int = _count_spot(si)
	var total: int = int(spot["count"])
	var need: int = total - alive
	if need <= 0:
		return 0
	var c: Vector2 = spot["center"]
	var rad: float = float(spot.get("radius", 2.4))
	var lvl: int = _zone_monster_level(zd)
	var hp_mul := 1.0
	var atk_mul := 1.0
	if bool(zd.get("mirror", false)):
		hp_mul = 1.0 + 0.55 * float(mirror_stage - 1)
		atk_mul = 1.0 + 0.16 * float(mirror_stage - 1)
	var pr: Rect2 = GameData.zone_rect(zid)
	var made := 0
	for k in need:
		var a: float = TAU * float(alive + k) / float(maxi(1, total)) + randf() * 0.4
		var rr: float = rad * (0.35 + 0.55 * randf())
		var p: Vector2 = c + Vector2(cos(a), sin(a) * 0.78) * rr
		p.x = clampf(p.x, pr.position.x + 1.2, pr.end.x - 1.2)
		p.y = clampf(p.y, pr.position.y + 1.2, pr.end.y - 1.2)
		var m := Monster.new()
		m.setup(self, str(spot["kind"]), lvl, p, hp_mul, atk_mul)
		m.spot_index = si
		add_child(m)
		monsters.append(m)
		made += 1
	return made

func _spawn_boss() -> void:
	if boss_alive and boss != null and is_instance_valid(boss) and boss.alive:
		return
	var zd: Dictionary = GameData.ZONES[zone_id]
	var bkind: String = str(zd.get("boss_kind", ""))
	if bkind == "" or not GameData.MONSTERS.has(bkind):
		return
	boss_alive = true
	boss_spawn_t = 0.0
	var bp: Vector2 = Vector2(0.0, -4.2)
	if zd.has("boss_pos"):
		bp = zd["boss_pos"]
	var blv: int = _zone_monster_level(zd)
	if bkind == "boss":
		blv = maxi(blv, 5)
	var m := Monster.new()
	m.setup(self, bkind, blv, bp, 1.0)
	add_child(m)
	monsters.append(m)
	boss = m
	var bname: String = m.mname
	fx.ring(bp, 2.4, Color(0.95, 0.2, 0.15), 0.8, 0.4, 3.0)
	fx.glow(bp, 5.0, Color(0.9, 0.15, 0.1), 0.8)
	fx.pillar(bp, 1.6, Color(1.0, 0.25, 0.15), 0.7, 7.0)
	fx.popup(bp + Vector2(0, -6.4), "%s 강림!" % bname, Color(1.0, 0.45, 0.35), 38, true)
	add_shake(1.2)
	Sfx.play("boss_roar", 0.0)
	_show_boss_dialogue(bkind)
	if hud != null:
		hud.toast("필드 보스 [%s]가 강림했습니다! 빨간 장판은 안개보로 회피하세요!" % bname, Color(1.0, 0.62, 0.5))

# =====================================================================
#  v0.7.0 — 상태이상 연계 콤보 · 필드 월드 보스
# =====================================================================

func trigger_status_combo(m: Monster, combo: Dictionary) -> void:
	if m == null or not is_instance_valid(m) or not m.alive:
		return
	var cid: String = str(combo.get("id", ""))
	var cname: String = str(combo.get("name", "연계"))
	var color: Color = combo.get("color", Color(1.0, 0.8, 0.4))
	var rad: float = float(combo.get("radius", 2.4))
	var mult: float = float(combo.get("mult", 2.0))
	# v0.8.0 — 미혹의 정원 기운 [타오르는 연계]: 연계 위력 증가
	if player.garden_combo_mult > 0.0:
		mult *= 1.0 + player.garden_combo_mult
	var center: Vector2 = m.pos
	combo_last = cname
	combo_last_t = 2.2
	player.combo_total += 1
	_relic_on("combo", {"m": m})
	if hud != null:
		hud.flash_screen(Color(color.r, color.g, color.b, 0.28), 0.24)
		hud.toast("연계 콤보 [%s]! %s" % [cname, str(combo.get("desc", ""))], color)
	# 전용 콤보 팝업 · 파티클 · 타격음
	fx.popup(center + Vector2(0, 0), "연계 · %s!" % cname, color, 40, true, 1.05)
	fx.ring(center, 0.8, color, 0.5, 0.32, rad * 1.9)
	fx.ring(center, rad * 0.5, color.lightened(0.3), 0.42, 0.24, 2.8)
	fx.glow(center, rad * 1.3, color, 0.55)
	fx.pillar(center, 1.35, color, 0.55, 7.5)
	fx.sparks(center + Vector2(0, -m.height * 0.4), color, 28, 8.5, 0.28, true)
	fx.sparks(center + Vector2(0, -m.height * 0.3), Color(1, 0.96, 0.86), 8, 4.5, 0.2, true)
	add_shake(0.95)
	Sfx.play("combo", -1.5)
	match cid:
		"upfire":
			Sfx.play("fire", -3.0, 1.2)
			for k in 6:
				var a := TAU * float(k) / 6.0
				fx.pillar(center + Vector2(cos(a), sin(a) * 0.7) * rad * 0.62, 0.9, Color(1.0, 0.55, 0.15), 0.45, 4.6)
		"bloodthunder":
			Sfx.play("lightning", -2.5, 0.92)
		"thunderflame":
			Sfx.play("lightning", -1.5, 1.25)
			fx.lightning(center + Vector2(0, 6.5), center, Color(0.82, 0.62, 1.0), 0.4)
		"bloodmark":
			Sfx.play("swing_heavy", -3.0, 1.12)
			for k in 3:
				fx.slash(center, PI * 0.33 * k + 0.4, rad * 0.85, 150.0, Color(0.95, 0.24, 0.22), 0.26, 22.0, 90.0)
	# 주 피해
	player_damage(m, mult, player.crit, center, {"fam": "curse", "source": "combo"})
	if combo.has("stun") and m != null and is_instance_valid(m) and m.alive:
		m.apply_stun(float(combo["stun"]))
	# 연계별 추가 효과 — 폭발 광역 · 혈뢰 연쇄
	if cid == "bloodthunder":
		var targets: Array = _nearest_monsters(center, int(combo.get("chain", 4)) + 1, 9.5)
		var n := 0
		for other in targets:
			if other == m or not is_instance_valid(other) or not other.alive:
				continue
			if n >= int(combo.get("chain", 4)):
				break
			n += 1
			fx.lightning(other.pos + Vector2(0, 3.2), other.pos, Color(0.9, 0.35, 0.62), 0.35)
			fx.sparks(other.pos, color, 8, 5.2, 0.22, true)
			player_damage(other, mult * 0.7, player.crit, center, {"fam": "curse", "source": "combo"})
	else:
		for other in _monsters_in_radius(center, rad):
			if other == m or not is_instance_valid(other) or not other.alive:
				continue
			player_damage(other, mult * 0.55, player.crit, center, {"fam": "curse", "source": "combo"})

func _spawn_world_boss(id: String = "") -> bool:
	var bid: String = id if id != "" else world_boss_id
	if bid == "":
		bid = GameData.world_boss_for_zone(zone_id)
	if bid == "" or not GameData.WORLD_BOSSES.has(bid):
		return false
	var wb: Dictionary = GameData.WORLD_BOSSES[bid]
	if world_boss_alive and world_boss != null and is_instance_valid(world_boss) and world_boss.alive:
		return false
	var wkind: String = str(wb["kind"])
	if not GameData.MONSTERS.has(wkind):
		return false
	var bp: Vector2 = wb["pos"]
	world_boss_id = bid
	var m := Monster.new()
	var wlv: int = int(wb.get("level", 20))
	m.setup(self, wkind, wlv, bp, 1.0)
	# v0.7.0 — 월드 보스 전용 밸런스: 구역 레벨대 플레이어가 1~2방에 쓰러지지 않는 완만한 곡선
	var wdef: Dictionary = GameData.MONSTERS[wkind]
	m.max_hp = float(wdef["hp"]) * (1.0 + 0.08 * float(wlv - 1))
	m.hp = m.max_hp
	m.atk = float(wdef["atk"]) * (1.0 + 0.03 * float(wlv - 1))
	m.defense = float(wdef["def"]) * (1.0 + 0.04 * float(wlv - 1))
	add_child(m)
	monsters.append(m)
	world_boss = m
	world_boss_alive = true
	world_boss_dmg = 0.0
	world_boss_max_hp = m.max_hp
	world_boss_timer = 0.0
	var acc: Color = wb.get("accent", Color(1.0, 0.6, 0.4))
	fx.ring(bp, 3.0, acc, 0.9, 0.5, 3.6)
	fx.glow(bp, 6.5, acc, 0.9)
	fx.pillar(bp, 2.6, acc, 0.9, 9.0)
	fx.popup(bp + Vector2(0, 0), "월드 보스 · %s 강림!" % str(wb["name"]), acc.lightened(0.2), 40, true, 1.4)
	add_shake(1.4)
	Sfx.play("boss_roar", 0.0, 0.9)
	_show_boss_dialogue(wkind)
	if hud != null:
		hud.banner("월드 보스 강림", "%s — 기여도 보상: 곡옥 · 전설 도안 · 상급 영단 · 기운석" % str(wb["name"]), acc)
		hud.toast("◆ 월드 보스 [%s] 강림! ◆ 처치 기여도(딜량)에 따라 보상 등급 S/A/B/C" % str(wb["name"]), acc)
	update_bgm()
	return true

func world_boss_contrib_pct() -> float:
	if world_boss_max_hp <= 0.0:
		return 0.0
	return clampf(world_boss_dmg / world_boss_max_hp, 0.0, 1.0)

func world_boss_grade_now() -> String:
	return GameData.world_boss_grade(world_boss_contrib_pct())

func _on_world_boss_killed(m: Monster) -> void:
	var bid: String = world_boss_id
	var wb: Dictionary = GameData.WORLD_BOSSES.get(bid, {})
	var ratio: float = world_boss_contrib_pct()
	var grade: String = GameData.world_boss_grade(ratio)
	var rewards: Dictionary = (wb.get("rewards", {}) as Dictionary).get(grade, {})
	world_boss_alive = false
	world_boss = null
	world_boss_dmg = 0.0
	world_boss_cd = float(wb.get("respawn_cd", 80.0))
	player.world_boss_kills += 1
	var prev: String = str(player.world_boss_best.get(bid, ""))
	if int(GameData.WORLD_BOSS_GRADE_RANK.get(grade, 0)) >= int(GameData.WORLD_BOSS_GRADE_RANK.get(prev, 0)):
		player.world_boss_best[bid] = grade
	var parts: Array = []
	if int(rewards.get("gokok", 0)) > 0:
		player.gokok += int(rewards["gokok"])
		parts.append("곡옥 +%d" % int(rewards["gokok"]))
	if int(rewards.get("myth", 0)) > 0:
		player.myth_stones += int(rewards["myth"])
		parts.append("신화 승급석 +%d" % int(rewards["myth"]))
	for bi in int(rewards.get("legend_bp", 0)):
		give_blueprint(GameData.random_blueprint_id(0.0, 4), 1, true)
		parts.append("전설 도안 +1")
	if int(rewards.get("yd_high", 0)) > 0:
		player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) + int(rewards["yd_high"])
		parts.append("상급 영단 +%d" % int(rewards["yd_high"]))
	if int(rewards.get("gi", 0)) > 0:
		player.gi_stones += int(rewards["gi"])
		parts.append("기운석 +%d" % int(rewards["gi"]))
	if int(rewards.get("coin", 0)) > 0:
		player.gold_coin += int(rewards["coin"])
		parts.append("금전 +%d" % int(rewards["coin"]))
	# v1.0.0 — 월드 보스 토벌 등급별 신기 조각
	var relic_wb: int = {"S": 5, "A": 4, "B": 3, "C": 2}.get(grade, 2)
	player.relic_shards += relic_wb
	parts.append("신기 조각 +%d" % relic_wb)
	var acc: Color = wb.get("accent", Color(1.0, 0.6, 0.4))
	var pos: Vector2 = m.pos
	fx.popup(pos + Vector2(0, 0), "월드 보스 토벌 · %s등급!" % grade, acc.lightened(0.2), 42, true, 1.3)
	fx.ring(pos, 3.0, acc, 0.9, 0.5, 4.0)
	fx.pillar(pos, 2.4, acc, 0.9, 10.0)
	add_shake(1.5)
	if hud != null:
		hud.banner("월드 보스 토벌 성공!", "%s · 기여도 %d%% · %s등급 — %s" % [str(wb.get("name", m.mname)), int(round(ratio * 100.0)), grade, " · ".join(parts)], acc)
		hud.toast("◆ 월드 보스 [%s] 토벌! 기여도 %d%% · %s등급 — %s" % [str(wb.get("name", m.mname)), int(round(ratio * 100.0)), grade, " · ".join(parts)], Ui.GOLD)
		hud.flash_screen(Color(acc.r, acc.g, acc.b, 0.35), 0.35)
	Sfx.play("levelup", -2.0, 1.2)
	Sfx.play("coin", -4.0, 1.0)
	update_bgm()

# =====================================================================
#  메인 루프
# =====================================================================

func _process(delta: float) -> void:
	if game == null or player == null:
		return
	if game.is_paused_by_ui():
		delta = 0.0
	# 지연 액션
	var i := delayed.size() - 1
	while i >= 0:
		var d: Dictionary = delayed[i]
		d["t"] -= delta
		if d["t"] <= 0.0:
			delayed.remove_at(i)
			var o = d["obj"]
			if o != null and is_instance_valid(o):
				o.callv(d["method"], d["args"])
		i -= 1
	if delta > 0.0:
		_tick(delta)
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	cam_yaw = lerp_angle(cam_yaw, cam_target_yaw, clampf(9.0 * delta, 0.0, 1.0))
	if absf(cam_yaw - cam_target_yaw) < 0.002:
		cam_yaw = cam_target_yaw
	cam_rig.rotation.y = cam_yaw
	# 진행 방향 시선 선행(look-ahead) + 부드러운 댐핑
	var desired_look := Vector2.ZERO
	if player != null and player.vel.length() > 0.5:
		desired_look = player.vel.normalized() * minf(player.vel.length() * 0.42, 1.9)
	if delta > 0.0:
		cam_look = cam_look.lerp(desired_look, clampf(2.6 * delta, 0.0, 1.0))
	else:
		cam_look = Vector2.ZERO
	var want := Vector3(player.pos.x + cam_look.x, 0.0, player.pos.y + cam_look.y)
	if delta > 0.0:
		cam_rig.position = cam_rig.position.lerp(want, clampf(5.0 * delta, 0.0, 1.0))
	else:
		cam_rig.position = want
	if shake > 0.0:
		cam.h_offset = randf_range(-1.0, 1.0) * shake * 0.45
		cam.v_offset = randf_range(-1.0, 1.0) * shake * 0.45
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	shake = maxf(0.0, shake - 3.2 * delta)
	portal_spin += delta
	if portal_node != null:
		var ring := portal_node.get_node_or_null("Ring")
		if ring != null:
			ring.rotation.y += delta * 1.8
	# NPC 미세 호흡 바운드
	npc_time += delta
	for i in npcs.size():
		var nn = npcs[i].get("node", null)
		if nn != null and is_instance_valid(nn):
			nn.position.y = sin(npc_time * 2.1 + float(i) * 1.7) * 0.035

func rotate_camera(dir: int) -> void:
	cam_target_yaw += deg_to_rad(45.0) * float(dir)
	Sfx.play("click", -4.0, 1.05 if dir > 0 else 0.9)
	if hud != null:
		hud.toast("시점 회전 %d°" % int(round(rad_to_deg(cam_target_yaw))))

func _screen_to_world(v: Vector2) -> Vector2:
	# v: 화면 기준 (x 오른쪽, y 아래) → 월드 (x, z)
	var cy := cos(cam_yaw)
	var sy := sin(cam_yaw)
	return Vector2(cy * v.x + sy * v.y, -sy * v.x + cy * v.y).limit_length(1.0)

func set_move_screen(v: Vector2) -> void:
	if v.length() < 0.08:
		player.move_input = Vector2.ZERO
	else:
		player.move_input = _screen_to_world(v)

func aim_world(v_screen: Vector2) -> Vector2:
	if v_screen.length() > 0.1:
		return _screen_to_world(v_screen).normalized()
	return _aim_dir()

func _tick(delta: float) -> void:
	metric_t += delta
	_prune_metrics()
	market_tick(delta)
	player.update(delta)
	hit_combo_t = maxf(0.0, hit_combo_t - delta)
	_tick_relics(delta)

	# v0.6.0 전투 BGM 자동 전환(비경·문파전·보스전 ↔ 필드) 및 숙제 일일/주간 초기화 체크
	bgm_check_t -= delta
	if bgm_check_t <= 0.0:
		bgm_check_t = 0.3
		update_bgm()
	quests_check_t -= delta
	if quests_check_t <= 0.0:
		quests_check_t = 5.0
		_quests_refresh()
	title_check_t -= delta
	if title_check_t <= 0.0:
		title_check_t = 0.5
		check_titles()

	# 타겟 해제
	if target_monster != null:
		if not is_instance_valid(target_monster) or not target_monster.alive:
			_set_target(null)
		elif auto_hunt and auto_target == target_monster:
			target_t = 2.5
		else:
			target_t -= delta
			if target_t <= 0.0:
				_set_target(null)

	# 돌진 스킬 처리
	if dash_t > 0.0:
		dash_t -= delta
		player.pos += dash_dir * dash_speed * delta
		_clamp_player_pos()
		fx.sparks(player.pos, Color(0.5, 1.0, 0.7), 2, 2.0, 0.24, true)
		for m in monsters:
			if is_instance_valid(m) and m.alive and not m.is_ally and not dash_hit.has(m):
				if m.pos.distance_to(player.pos) < 1.5 + m.radius:
					dash_hit.append(m)
					player_damage(m, dash_mult, player.crit, player.pos, {"fam": "wind", "source": "skill"})
					m.apply_stun(0.9)
					m.knock += dash_dir * 8.0
		# v1.0.0 — 질주 돌진 잔상 트레일
		player.trail_afterimage(delta, Color(0.56, 1.0, 0.72, 0.5), 0.045)
		if dash_t <= 0.0:
			player.input_locked = 0.0
			fx.slash(player.pos, dash_dir.angle(), 3.0, 110.0, Color(0.5, 1.0, 0.68), 0.3, 22.0, 90.0)
			add_shake(0.35)
			if not dash_field.is_empty():
				var df: Dictionary = dash_field
				dash_field = {}
				_spawn_field(player.pos, float(df.get("radius", 2.4)), float(df.get("mult", 0.7)), int(df.get("pulses", 3)), df.get("opts", {}), df.get("color", Color(0.55, 0.82, 1.0)), float(df.get("heal_pct", 0.0)), float(df.get("interval", 0.5)))
				dash_mult = 2.5

	if player.dead:
		if player.dead_t <= 0.0:
			if in_dungeon():
				if in_relic():
					_revive_arena_player()
					return
				_finish_dungeon(false)
				return
			_respawn_player()
	else:
		if auto_hunt:
			_auto_hunt(delta)
		else:
			player.auto_move = Vector2.ZERO
			if quest_guide_kind != "" or quest_auto_tap:
				quest_guide_kind = ""
				quest_auto_tap = false
				guide_chest = Vector2.INF

	combo_t = maxf(0.0, combo_t - delta)

	# 장판 경고 → 폭발
	var ti := telegraphs.size() - 1
	while ti >= 0:
		var tp: Dictionary = telegraphs[ti]
		tp["t"] -= delta
		if tp["t"] <= 0.0:
			telegraphs.remove_at(ti)
			_resolve_telegraph(tp)
		ti -= 1

	# 몬스터
	var mi := monsters.size() - 1
	while mi >= 0:
		var m = monsters[mi]
		if not is_instance_valid(m) or m.is_queued_for_deletion():
			monsters.remove_at(mi)
		else:
			m.update(delta)
		mi -= 1

	# 플레이어 투사체
	var pi := projectiles.size() - 1
	while pi >= 0:
		var p = projectiles[pi]
		if not is_instance_valid(p) or p.dead or p.is_queued_for_deletion():
			projectiles.remove_at(pi)
		else:
			p.update(delta)
		pi -= 1

	_update_enemy_projectiles(delta)

	# 전리품
	var li := loots.size() - 1
	while li >= 0:
		var l = loots[li]
		if not is_instance_valid(l):
			loots.remove_at(li)
		else:
			l.update(delta)
		li -= 1

	# 지속 장판 (유성낙하 · 생명의 샘 · 월식 장판)
	var fi := field_list.size() - 1
	while fi >= 0:
		var f: Dictionary = field_list[fi]
		f["t"] += delta
		f["next"] -= delta
		if f["next"] <= 0.0 and int(f["pulses"]) > 0:
			f["next"] = float(f.get("interval", 0.55))
			f["pulses"] = int(f["pulses"]) - 1
			_field_pulse(f)
		if int(f["pulses"]) <= 0 and f["next"] <= -0.3:
			field_list.remove_at(fi)
		fi -= 1

	# 비경 모드: 필드 리스폰·보스·상자 로직 대신 비경 전용 틱
	if in_dungeon():
		if is_arena():
			_tick_arena_extras(delta)
		_tick_dungeon(delta)
		if not in_dungeon():
			return
		if sleep_mode:
			sleep_time += delta
		save_t += delta
		if save_t >= 8.0:
			save_t = 0.0
			_guild_refresh_week()
			save_game()
		return

	# 구역별 리스폰 — 사냥터는 4~5개 스팟 무리 단위로 3.5~4.5초 빠른 리젠
	var zd: Dictionary = GameData.ZONES[zone_id]
	if zd.has("spots"):
		for si in zd["spots"].size():
			var sp_total: int = int(zd["spots"][si]["count"])
			if _count_spot(si) < sp_total:
				zone_spawn_timers[si] = float(zone_spawn_timers.get(si, 3.9)) - delta
				if float(zone_spawn_timers[si]) <= 0.0:
					_spawn_spot(zone_id, si)
					zone_spawn_timers[si] = GameData.SPOT_RESPAWN_MAX
			else:
				zone_spawn_timers[si] = randf_range(GameData.SPOT_RESPAWN_MIN, GameData.SPOT_RESPAWN_MAX)
	else:
		for zi in zd["spawns"].size():
			var z: Dictionary = zd["spawns"][zi]
			if _count_kind(str(z["kind"])) < int(z["max"]):
				zone_spawn_timers[zi] = float(zone_spawn_timers.get(zi, 0.0)) - delta
				if zone_spawn_timers[zi] <= 0.0:
					zone_spawn_timers[zi] = randf_range(1.8, 3.4)
					_spawn_monster(z)
			else:
				zone_spawn_timers[zi] = 1.4

	# 보스 등장/재등장 (보스가 있는 구역: 제단·황무지·동굴·폐허·귀문관)
	if zd.has("boss_kind"):
		if boss_alive and (boss == null or not is_instance_valid(boss) or not boss.alive):
			boss_alive = false
			boss_cd = 26.0
		if not boss_alive and not player.dead:
			if boss_spawn_t > 0.0:
				boss_spawn_t -= delta
				if boss_spawn_t <= 0.0:
					_spawn_boss()
			elif boss_cd > 0.0:
				boss_cd -= delta
				if boss_cd <= 0.0:
					_spawn_boss()

	# v0.7.0 — 필드 월드 보스: 일정 주기 출현 · 처치 후 재출현 쿨타임
	if zd.has("world_boss"):
		if world_boss_alive and (world_boss == null or not is_instance_valid(world_boss) or not world_boss.alive):
			world_boss_alive = false
			world_boss_cd = maxf(world_boss_cd, 10.0)
		if not world_boss_alive and not player.dead:
			if world_boss_cd > 0.0:
				world_boss_cd -= delta
				if world_boss_cd <= 0.0:
					_spawn_world_boss()
			elif world_boss_timer > 0.0:
				world_boss_timer -= delta
				if world_boss_timer <= 0.0:
					_spawn_world_boss()
	# v0.8.0 — 필드·이면 사냥터 정예 요괴(네임드) 주기 출현 (금빛 링 · HP ×4 · 전용 스킬 예고)
	if zd.has("spots") and not bool(zd.get("safe", false)) and not player.dead:
		if _named_elite_count() == 0:
			elite_spawn_t -= delta
			if elite_spawn_t <= 0.0:
				spawn_named_elite()
	combo_last_t = maxf(0.0, combo_last_t - delta)

	# 상자 자동 개봉 (가까이 가면)
	for c in chests:
		if not c["opened"] and player.pos.distance_to(c["pos"]) < 1.55 and not player.dead:
			open_chest(int(c["idx"]))
			break
	# 상자 반짝임
	chest_sparkle_t -= delta
	if chest_sparkle_t <= 0.0:
		chest_sparkle_t = 0.9
		var closed: Array = []
		for c in chests:
			if not c["opened"]:
				closed.append(c)
		if closed.size() > 0:
			var cc: Dictionary = closed[randi() % closed.size()]
			fx.sparks(cc["pos"], Color(1.0, 0.86, 0.45), 2, 1.0, 0.2)

	# 자동 저장
	if sleep_mode:
		sleep_time += delta
	save_t += delta
	if save_t >= 8.0:
		save_t = 0.0
		_guild_refresh_week()
		save_game()

func _clamp_player_pos() -> void:
	var r: Rect2 = play_rect()
	player.pos.x = clampf(player.pos.x, r.position.x, r.end.x)
	player.pos.y = clampf(player.pos.y, r.position.y, r.end.y)

func _respawn_player() -> void:
	player.dead = false
	player.hp = player.max_hp * 0.6
	player.mp = player.max_mp * 0.5
	player.invuln = 2.0
	var sp := Vector2(0.0, 4.6)
	if in_dungeon():
		sp = Vector2(0.0, 4.6)
	elif zone_id == "village":
		sp = Vector2(-4.0, 4.0)
	else:
		sp = GameData.ZONES[zone_id].get("spawn_point", Vector2(0.0, 4.6))
	player.pos = sp
	player.sprite.rotation.z = 0.0
	fx.ring(player.pos, 1.8, Ui.GOLD, 0.5, 0.2, 2.5)

# =====================================================================
#  전투
# =====================================================================

func add_shake(v: float) -> void:
	shake = maxf(shake, v)

func _later(t: float, obj, method: String, args: Array) -> void:
	delayed.append({"t": t, "obj": obj, "method": method, "args": args})

func _set_target(m: Monster) -> void:
	if target_monster != null and is_instance_valid(target_monster) and target_monster != m:
		target_monster.show_ring = false
	if m != null and is_instance_valid(m) and m.alive:
		if target_monster != m:
			target_monster = m
			m.show_ring = true
		target_t = 2.5
	else:
		target_monster = null
		target_t = 0.0

func _cone_hits(origin: Vector2, dir: Vector2, radius: float, arc_deg: float) -> Array:
	var out: Array = []
	var base_ang := dir.angle()
	for m in monsters:
		if not is_instance_valid(m) or not m.alive or m.is_ally:
			continue
		var rel: Vector2 = m.pos - origin
		var d: float = rel.length()
		if d > radius + m.radius:
			continue
		if d < 1.0 or absf(angle_difference(base_ang, rel.angle())) <= deg_to_rad(arc_deg * 0.5 + 10.0):
			out.append(m)
	return out

func _nearest_monsters(from: Vector2, count: int, max_dist: float) -> Array:
	var arr: Array = []
	for m in monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally:
			var d: float = m.pos.distance_to(from)
			if d <= max_dist:
				arr.append({"m": m, "d": d})
	arr.sort_custom(func(a, b): return a["d"] < b["d"])
	var out: Array = []
	for i in mini(count, arr.size()):
		out.append(arr[i]["m"])
	return out

func _nearest_monster(from: Vector2, max_dist: float) -> Monster:
	var near: Array = _nearest_monsters(from, 1, max_dist)
	if near.is_empty():
		return null
	return near[0]

func _auto_aim_dir(aim_range: float) -> Vector2:
	if aim_range <= 0.0 or player == null:
		return Vector2.ZERO
	var near: Array = _nearest_monsters(player.pos, 1, aim_range)
	if near.is_empty():
		return Vector2.ZERO
	var d: Vector2 = near[0].pos - player.pos
	if d.length() < 0.05:
		return Vector2.ZERO
	return d.normalized()

func _aim_dir() -> Vector2:
	if player.move_input.length() > 0.2:
		return player.move_input.normalized()
	var nd := _auto_aim_dir(AIM_RANGE_RANGED)
	if nd != Vector2.ZERO:
		return nd
	return Vector2(player.facing, 0)

func _skill_aim_range(s: Dictionary) -> float:
	if s["kind"] == "heal" or s["kind"] == "shield" or s["kind"] == "purify":
		return 0.0
	if s["kind"] == "melee_multi" or s["kind"] == "aoe_self" or s["kind"] == "storm":
		return AIM_RANGE_MELEE + player.range_bonus * 0.5
	if s["kind"] == "dash":
		return maxf(AIM_RANGE_MELEE, float(s.get("range", 0.0)) + 2.0)
	return AIM_RANGE_RANGED + player.range_bonus

func do_basic_attack(dir: Vector2) -> void:
	if player.dead or player.atk_cd > 0.0 or dash_t > 0.0:
		return
	if not auto_hunt:
		var near_m: Monster = _nearest_monster(player.pos, AIM_RANGE_MELEE)
		if near_m != null:
			var ad: Vector2 = (near_m.pos - player.pos)
			if ad.length() > 0.05:
				dir = ad.normalized()
			_set_target(near_m)
	if dir.length() < 0.01:
		dir = Vector2(player.facing, 0)
	dir = dir.normalized()
	player.face_toward(dir)
	player.atk_cd = BASE_ATTACK_CD
	player.attack_anim = 0.2
	var origin: Vector2 = player.pos
	if combo_t > 0.0:
		combo_count = (combo_count + 1) % 3
	else:
		combo_count = 0
	combo_t = 0.85
	# v1.0.0 — 평타: 적 방향으로 파고드는 스텝 돌진 (3타는 더 깊게)
	player.start_lunge(dir, 0.55 if combo_count == 2 else 0.36, 0.11)
	var mult: float = [1.0, 1.0, 1.45][combo_count]
	var col := Color(1.0, 0.86, 0.55) if combo_count == 2 else Color(0.92, 0.96, 1.0)
	var arange: float = player.attack_range()
	fx.slash(origin, dir.angle(), arange * 0.72, 130.0, col, 0.22, 18.0 if combo_count == 2 else 13.0, 90.0)
	# v1.0.0 — 잔상 호 궤적 (스윙 뒤를 따라가는 밝은 아크)
	fx.slash(origin + dir * 0.25, dir.angle() - 0.38, arange * 0.64, 112.0, Color(col.r, col.g, col.b, 0.55), 0.27, 8.0, 70.0)
	if combo_count == 2:
		fx.slash(origin + dir * 0.35, dir.angle() + 0.34, arange * 0.78, 128.0, Color(1.0, 0.78, 0.35, 0.6), 0.29, 9.0, 80.0)
	Sfx.play("swing", -5.0, 1.0 + combo_count * 0.12)
	var hits: Array = _cone_hits(origin, dir, arange, 118.0)
	for m in hits:
		player_damage(m, mult, player.crit, player.pos, {"source": "basic"})
	if combo_count == 2 and hits.size() > 0:
		add_shake(0.3)
		player.pos += dir * 0.25
		_clamp_player_pos()

func cast_skill(idx: int, dir: Vector2) -> bool:
	if player.dead or idx < 0 or idx >= GameData.MAX_DECK or dash_t > 0.0:
		return false
	var sid := str(player.deck[idx]) if idx < player.deck.size() else ""
	if sid == "" or not GameData.SKILLS.has(sid):
		if hud != null and not auto_hunt:
			hud.toast("빈 스킬 슬롯입니다 — [메뉴]에서 스킬 덱을 설정하세요")
		return false
	if player.skill_cd[idx] > 0.0:
		return false
	var bt_lv: int = player.skill_bt_level(sid)
	var s: Dictionary = GameData.skill_effective(sid, bt_lv) if bt_lv > 0 else GameData.SKILLS[sid]
	if player.mp < float(s["mp"]):
		if hud != null and not auto_hunt:
			hud.toast("마나가 부족합니다")
			Sfx.play("click", -8.0)
		return false
	player.mp -= float(s["mp"])
	var cd_mul: float = maxf(0.15, 1.0 - clampf(player.cooldown_reduce + player.garden_cdr, 0.0, 0.8))
	player.skill_cd[idx] = float(s["cd"]) * cd_mul
	var fam: String = str(s["fam"])
	var kind: String = str(s["kind"])
	# 수동 조준 보정
	if not auto_hunt:
		var ar: float = _skill_aim_range(s)
		if ar > 0.0:
			var near_m: Monster = _nearest_monster(player.pos, ar)
			if near_m != null:
				var ad2: Vector2 = near_m.pos - player.pos
				if ad2.length() > 0.05:
					dir = ad2.normalized()
				_set_target(near_m)
	if dir.length() < 0.01:
		dir = Vector2(player.facing, 0)
	dir = dir.normalized()
	player.face_toward(dir)
	# v1.0.0 — 근접 도술 시 스텝 돌진 (웅크림→돌진→타격 신장)
	if kind == "melee_multi" or kind == "aoe_self" or kind == "purify" or kind == "cry":
		player.start_lunge(dir, 0.6 if kind == "melee_multi" else 0.34, 0.12)
	var origin: Vector2 = player.pos
	var opts := {"fam": fam, "source": "skill", "status": str(s.get("status", "")), "status_t": float(s.get("status_t", 0.0)), "status_b": str(s.get("status_b", "")), "status_b_t": float(s.get("status_b_t", 0.0)), "bonus_status": float(s.get("bonus_status", 0.0))}
	player.add_ult_gauge(7.0)
	match kind:
		"heal":
			var amt: float = player.max_hp * float(s["pct"]) * player.heal_mult
			player.heal_amount(amt)
			player.potion_anim = 0.4
			fx.ring(origin, 1.4, Color(0.4, 1.0, 0.6), 0.6, 0.16, 2.2)
			fx.glow(origin, 2.4, Color(0.35, 1.0, 0.55), 0.6)
			fx.sparks(origin, Color(0.5, 1.0, 0.65), 14, 5.0, 0.24)
			Sfx.play("heal", -1.0)
		"shield":
			var sh: float = player.max_hp * float(s["shield_pct"])
			player.shield_hp = sh
			player.shield_t = 8.0
			player.buff_def = 6.0
			fx.ring(origin, 1.5, Color(1.0, 0.88, 0.45), 0.6, 0.16, 2.0)
			fx.glow(origin, 2.6, Color(1.0, 0.85, 0.4), 0.6)
			fx.popup(origin, "보호막 +%d" % int(sh), Color(1.0, 0.9, 0.55), 24)
			Sfx.play("talisman", -1.0, 0.85)
		"purify":
			player.heal_amount(player.max_hp * float(s["heal_pct"]) * player.heal_mult)
			player.buff_atk = float(s["buff"])
			player.buff_t = float(s["buff_t"])
			_slash_ring(origin, float(s["radius"]), Color(1.0, 0.9, 0.55), 0.35)
			fx.ring(origin, 1.0, Color(1.0, 0.9, 0.6), 0.5, 0.22, float(s["radius"]))
			fx.glow(origin, float(s["radius"]), Color(1.0, 0.88, 0.5), 0.5)
			fx.popup(origin, "공격력 +%d%%" % int(float(s["buff"]) * 100.0), Color(1.0, 0.9, 0.55), 24)
			Sfx.play("heal", -2.0, 1.2)
			for m in monsters:
				if is_instance_valid(m) and m.alive and not m.is_ally and m.pos.distance_to(origin) <= float(s["radius"]) + m.radius:
					player_damage(m, float(s["mult"]), player.crit, origin, opts)
		"melee_multi":
			player.attack_anim = 0.38
			var hits2: int = int(s["hits"])
			for h in hits2:
				_later(0.02 + h * 0.2, self, "_multi_hit", [dir, s, h, opts])
			Sfx.play("swing", -3.0, 0.9)
		"aoe_self":
			player.attack_anim = 0.3
			var rad: float = float(s["radius"])
			_slash_ring(origin, rad, GameData.family_color(fam).lightened(0.25), 0.34)
			fx.ring(origin, rad * 0.35, GameData.family_color(fam), 0.4, 0.28, 2.6)
			add_shake(0.5)
			Sfx.play("swing", -2.0, 0.7)
			Sfx.play("hit", -3.0, 0.8)
			for m in monsters:
				if is_instance_valid(m) and m.alive and not m.is_ally:
					var mc: Vector2 = m.pos
					if mc.distance_to(origin) <= rad + m.radius:
						player_damage(m, float(s["mult"]), player.crit, origin, opts)
						if s.has("stun"):
							m.apply_stun(float(s["stun"]))
						if s.has("knock") and not m.is_boss:
							m.knock += (mc - origin).normalized() * float(s["knock"])
		"dash":
			var dist: float = float(s["range"])
			var pr: Rect2 = play_rect()
			var endp: Vector2 = origin + dir * dist
			endp.x = clampf(endp.x, pr.position.x, pr.end.x)
			endp.y = clampf(endp.y, pr.position.y, pr.end.y)
			var real_dist: float = origin.distance_to(endp)
			dash_dir = dir
			dash_t = maxf(0.08, real_dist / dash_speed)
			dash_hit.clear()
			dash_mult = float(s["mult"])
			dash_field = {}
			player.input_locked = dash_t + 0.05
			player.auto_move = Vector2.ZERO
			fx.slash(origin, dir.angle(), 2.4, 110.0, Color(0.5, 1.0, 0.68), 0.3, 22.0, 90.0)
			Sfx.play("dash", -1.0)
		"eclipse":
			var edist: float = float(s["range"])
			var epr: Rect2 = play_rect()
			var eend: Vector2 = origin + dir * edist
			eend.x = clampf(eend.x, epr.position.x, epr.end.x)
			eend.y = clampf(eend.y, epr.position.y, epr.end.y)
			var ereal: float = origin.distance_to(eend)
			dash_dir = dir
			dash_t = maxf(0.08, ereal / dash_speed)
			dash_hit.clear()
			dash_mult = float(s["mult"])
			dash_field = {"radius": float(s["radius"]), "mult": float(s["field_mult"]), "pulses": int(s["field_pulses"]), "opts": opts, "color": Color(0.55, 0.82, 1.0), "heal_pct": 0.0, "interval": 0.5}
			player.input_locked = dash_t + 0.05
			player.auto_move = Vector2.ZERO
			fx.slash(origin, dir.angle(), 2.8, 120.0, Color(0.62, 0.86, 1.0), 0.32, 24.0, 90.0)
			fx.ring(origin, 0.9, Color(0.62, 0.86, 1.0), 0.4, 0.2, 2.4)
			fx.popup(origin + Vector2(0, -3.2), "월식 진격!", Color(0.7, 0.9, 1.0), 28, true)
			Sfx.play("dash", -1.0, 0.82)
		"field":
			var fcenter: Vector2 = origin + dir * minf(6.0, float(s.get("range", 8.0)))
			var near_f: Monster = _nearest_monster(origin, 9.0)
			if near_f != null:
				fcenter = near_f.pos
			_spawn_field(fcenter, float(s["radius"]), float(s["mult"]), int(s["pulses"]), opts, Color(1.0, 0.55, 0.2), 0.0, 0.55)
			fx.ring(fcenter, float(s["radius"]) * 0.35, Color(1.0, 0.6, 0.22), 0.5, 0.3, 2.6)
			fx.pillar(fcenter, 1.2, Color(1.0, 0.55, 0.2), 0.5, 7.0)
			fx.popup(fcenter + Vector2(0, -2.5), "유성낙하!", Color(1.0, 0.62, 0.3), 30, true)
			Sfx.play("fire", -2.0, 0.85)
			add_shake(0.5)
		"cry":
			player.attack_anim = 0.35
			var rad_c: float = float(s["radius"])
			_slash_ring(origin, rad_c, Color(1.0, 0.86, 0.45), 0.4)
			fx.ring(origin, rad_c * 0.35, Color(1.0, 0.85, 0.42), 0.55, 0.3, 2.4)
			fx.glow(origin, rad_c * 1.05, Color(1.0, 0.82, 0.4), 0.6)
			for k in 8:
				var a_c: float = TAU * float(k) / 8.0
				fx.pillar(origin + Vector2(cos(a_c), sin(a_c)) * rad_c * 0.6, 0.8, Color(1.0, 0.86, 0.5), 0.4, 3.6)
			player.heal_amount(player.max_hp * float(s["heal_pct"]) * player.heal_mult)
			player.buff_atk = maxf(player.buff_atk, float(s["buff"]))
			player.buff_t = maxf(player.buff_t, float(s["buff_t"]))
			fx.popup(origin + Vector2(0, -3.6), "여명의 함성!", Color(1.0, 0.88, 0.5), 34, true)
			Sfx.play("ult", -7.0, 1.3)
			add_shake(0.7)
			if hud != null:
				hud.flash_screen(Color(1.0, 0.86, 0.45, 0.32), 0.25)
			for m in monsters:
				if is_instance_valid(m) and m.alive and not m.is_ally and m.pos.distance_to(origin) <= rad_c + m.radius:
					player_damage(m, float(s["mult"]), player.crit, origin, opts)
					m.apply_stun(float(s["stun"]))
					if not m.is_boss and not (m is BattleUnit):
						m.knock += (m.pos - origin).normalized() * 4.5
			for u in arena_units:
				if is_instance_valid(u) and u.alive and u.team == 0:
					u.hp = minf(u.max_hp, u.hp + u.max_hp * float(s["heal_pct"]))
					fx.popup(u.pos + Vector2(0, -3.2), "+%d" % int(u.max_hp * float(s["heal_pct"])), Ui.GREEN, 22)
		"spring":
			var sp_rad: float = float(s["radius"])
			var sp_pulses: int = maxi(1, int(round(float(s["duration"]) / 0.5)))
			_spawn_field(origin, sp_rad, float(s["mult"]), sp_pulses, opts, Color(0.4, 0.95, 0.62), float(s["heal_pct"]), 0.5)
			fx.ring(origin, sp_rad * 0.4, Color(0.45, 1.0, 0.65), 0.6, 0.3, 2.6)
			fx.glow(origin, sp_rad, Color(0.35, 0.95, 0.58), 0.6)
			fx.pillar(origin, 1.0, Color(0.5, 1.0, 0.7), 0.6, 5.0)
			fx.popup(origin + Vector2(0, -3.4), "생명의 샘!", Color(0.55, 1.0, 0.75), 30, true)
			Sfx.play("heal", -2.0, 1.15)
			add_shake(0.3)
		"storm":
			player.attack_anim = 0.4
			var cnt: int = int(s["hits"])
			for h2 in cnt:
				_later(0.05 + h2 * 0.13, self, "_storm_hit", [origin, s, h2, opts])
			Sfx.play("whirl", -2.0)
		"proj_aoe":
			var p := Projectile.new()
			p.world = self
			p.style = "fireball"
			p.dir = dir
			p.speed = float(s["speed"])
			p.life = float(s["range"]) / p.speed
			p.mult = float(s["mult"])
			p.radius = 0.6
			p.aoe_radius = float(s["radius"])
			p.crit_chance = player.crit
			p.color = Color(1.0, 0.55, 0.18)
			p.source = "skill"
			p.fam = fam
			p.status = str(s.get("status", ""))
			p.status_t = float(s.get("status_t", 0.0))
			p.status_b = str(s.get("status_b", ""))
			p.status_b_t = float(s.get("status_b_t", 0.0))
			p.bonus_status = float(s.get("bonus_status", 0.0))
			p.pos = origin + dir * 0.8
			add_child(p)
			p.setup(self)
			p.dir = dir
			projectiles.append(p)
			Sfx.play("fire", -4.0)
		"chain_strike":
			var targets: Array = _nearest_monsters(origin, int(s["count"]), float(s["range"]))
			if targets.is_empty():
				player.mp += float(s["mp"])
				player.skill_cd[idx] = 0.4
				if hud != null and not auto_hunt:
					hud.toast("번개를 내릴 적이 없습니다")
				return false
			_set_target(targets[0])
			Sfx.play("lightning", -1.0)
			if hud != null:
				hud.flash_screen(Color(0.75, 0.65, 1.0, 0.4), 0.2)
			for ti2 in targets.size():
				_later(0.04 + ti2 * 0.08, self, "_chain_hit", [targets[ti2], s, opts])
		"bind", "curse_aoe":
			var tg: Monster = target_monster if (target_monster != null and is_instance_valid(target_monster) and target_monster.alive) else _nearest_monster(origin, float(s["range"]))
			if tg == null:
				player.mp += float(s["mp"])
				player.skill_cd[idx] = 0.4
				if hud != null and not auto_hunt:
					hud.toast("저주를 걸 대상이 없습니다")
				return false
			_set_target(tg)
			var cpos: Vector2 = tg.pos
			var rad2: float = float(s["radius"])
			fx.ring(cpos, rad2, GameData.family_color(fam), 0.45, 0.3, 1.25)
			fx.glow(cpos, rad2, GameData.family_color(fam), 0.45)
			Sfx.play("curse", -2.0)
			for m in monsters:
				if is_instance_valid(m) and m.alive and not m.is_ally and m.pos.distance_to(cpos) <= rad2 + m.radius:
					player_damage(m, float(s["mult"]), player.crit, cpos, opts)
					if kind == "bind":
						m.apply_status("bind", float(s["status_t"]))
	_relic_on("skill", {"sid": sid})
	return true

func _slash_ring(origin: Vector2, rad: float, color: Color, dur: float) -> void:
	for k in 4:
		fx.slash(origin, PI * 0.25 * k + randf() * 0.4, rad * 0.72, 140.0, color, dur, 22.0, 70.0)

func _multi_hit(dir: Vector2, s: Dictionary, h: int, opts: Dictionary) -> void:
	if player.dead or not is_instance_valid(player):
		return
	var near: Array = _nearest_monsters(player.pos, 1, 4.4)
	if near.size() > 0:
		var nd: Vector2 = near[0].pos - player.pos
		if nd.length() > 0.05:
			dir = nd.normalized()
			player.face_toward(dir)
	player.aim = dir
	var origin: Vector2 = player.pos
	var side := 1.0 if h % 2 == 0 else -1.0
	var fam: String = str(s["fam"])
	var col: Color = GameData.family_color(fam).lightened(0.3)
	fx.slash(origin, dir.angle() + 0.26 * side, 2.5 + h * 0.3, 128.0, col, 0.22, 18.0, 70.0)
	player.pos += dir * 0.22
	_clamp_player_pos()
	Sfx.play("swing", -6.0, 1.0 + h * 0.14)
	for m in _cone_hits(origin, dir, float(s["range"]) + h * 0.2, float(s["arc"])):
		player_damage(m, float(s["mult"]), player.crit, player.pos, opts)
	if h == int(s["hits"]) - 1:
		add_shake(0.4)

func _storm_hit(origin: Vector2, s: Dictionary, h: int, opts: Dictionary) -> void:
	if player.dead or not is_instance_valid(player):
		return
	var c: Vector2 = player.pos
	var rad: float = float(s["radius"])
	for k in 2:
		var a := randf() * TAU
		fx.slash(c + Vector2(cos(a), sin(a)) * rad * 0.4, a + PI * 0.5, rad * 0.7, 150.0, Color(0.5, 1.0, 0.7), 0.2, 16.0, 70.0)
	fx.ring(c, rad * 0.4, Color(0.45, 0.95, 0.65), 0.22, 0.2, 2.7)
	add_shake(0.25)
	for m in monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally and m.pos.distance_to(c) <= rad + m.radius:
			player_damage(m, float(s["mult"]), player.crit, c, opts)

func _chain_hit(m, s: Dictionary, opts: Dictionary) -> void:
	if m == null or not is_instance_valid(m) or not m.alive:
		return
	var top: Vector2 = m.pos + Vector2(randf_range(-0.8, 0.8), 0.0)
	var hitp: Vector2 = m.pos
	fx.lightning(top, hitp, Color(0.82, 0.72, 1.0), 0.32)
	sparks_at(hitp, Color(0.9, 0.85, 1.0), 10, 6.5, 0.22)
	add_shake(0.35)
	player_damage(m, float(s["mult"]), player.crit, hitp, opts)

func sparks_at(p: Vector2, c: Color, n: int, sp: float, sz: float, tr: bool = false) -> void:
	fx.sparks(p, c, n, sp, sz, tr)

func _spawn_field(center: Vector2, radius: float, mult: float, pulses: int, opts: Dictionary, color: Color = Color(1.0, 0.55, 0.18), heal_pct: float = 0.0, interval: float = 0.55) -> void:
	field_list.append({"center": center, "radius": radius, "mult": mult, "pulses": pulses, "opts": opts, "t": 0.0, "next": 0.05, "color": color, "heal_pct": heal_pct, "interval": interval})

func _field_pulse(f: Dictionary) -> void:
	var c: Vector2 = f["center"]
	var rad: float = float(f["radius"])
	var opts: Dictionary = f["opts"]
	var col: Color = f.get("color", Color(1.0, 0.55, 0.18))
	var heal_pct: float = float(f.get("heal_pct", 0.0))
	fx.glow(c, rad * 1.1, col, 0.5)
	fx.ring(c, rad * 0.35, col, 0.45, 0.28, 2.8)
	for k in 4:
		var a := randf() * TAU
		var r := randf() * rad * 0.75
		fx.pillar(c + Vector2(cos(a) * r, sin(a) * r * 0.7), 0.85, col, 0.42, 4.0)
	if heal_pct > 0.0:
		if not player.dead:
			var in_r: bool = player.pos.distance_to(c) <= rad + 0.3
			player.heal_amount(player.max_hp * heal_pct * (1.0 if in_r else 0.35) * player.heal_mult, in_r)
			if in_r:
				fx.sparks(c, Color(0.5, 1.0, 0.68), 3, 1.6, 0.2, true)
		for u in arena_units:
			if is_instance_valid(u) and u.alive and u.pos.distance_to(c) <= rad + 0.3:
				u.hp = minf(u.max_hp, u.hp + u.max_hp * heal_pct * 0.5)
	for m in monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally:
			if m.pos.distance_to(c) <= rad + m.radius:
				player_damage(m, float(f["mult"]), player.crit, c, opts)
	if heal_pct > 0.0:
		add_shake(0.3)
		Sfx.play("heal", -7.0, 1.25)
	else:
		add_shake(0.5)
		Sfx.play("fire", -4.0, 0.8)

## 핵심 데미지 처리 (플레이어 → 몬스터)
func player_damage(m: Monster, mult: float, crit_chance: float, from_pos: Vector2, opts: Dictionary = {}) -> int:
	if m == null or not is_instance_valid(m) or not m.alive or m.is_ally:
		return 0
	var is_crit: bool = randf() < crit_chance
	var base: float = player.atk * mult * (1.0 + player.in_buff_atk())
	if str(opts.get("source", "")) == "skill":
		base *= player.skill_mult
		if float(opts.get("bonus_status", 0.0)) > 0.0 and m.has_status():
			base *= 1.0 + float(opts["bonus_status"])
	if bool(opts.get("ult", false)):
		base *= player.ult_mult
	base *= m.status_dmg_mult()
	# v0.6.0 — 장비 세트 효과 · 가호 패시브 (사냥/보스/문파전 피해 보너스)
	if m is BattleUnit:
		base *= 1.0 + player.pvp_dmg_bonus
	else:
		base *= 1.0 + player.pve_dmg_bonus + player.guardian_pve_bonus
		if m.is_boss:
			base *= 1.0 + player.boss_dmg_bonus
	if is_crit:
		base *= player.crit_mult
	var eff_def: float = maxf(0.0, m.defense * 0.75 - player.accuracy)
	var dmg: float = maxf(1.0, base - eff_def)
	dmg *= randf_range(0.93, 1.07)
	if m is BattleUnit:
		# 전장 AI 요원은 난전이 이어지도록 피해를 완화해 받는다
		dmg *= 0.55
	var final := int(round(dmg))
	if m.is_boss:
		player.add_guild_weekly_damage(float(final))
		if in_trial():
			trial_damage += float(final)
	m.take_damage(float(final), is_crit, from_pos, 9.0 if m.is_boss else 14.0, 0.0)
	if m.is_world_boss and world_boss_alive:
		world_boss_dmg += float(final)
	var hit_pos := m.pos + Vector2(0.0, -m.height * 0.5)
	# v0.8.0 — 타격감 2차: 연타 콤보에 따라 대미지 텍스트 크기·색상 차등 + 경쾌한 타격 폴리싱
	if hit_combo_t <= 0.0:
		hit_combo_n = 0
	hit_combo_n += 1
	hit_combo_t = 1.2
	if hit_combo_n > player.best_combo:
		player.best_combo = hit_combo_n
		if hit_combo_n == 50:
			check_titles()
	var cstep: float = clampf(float(hit_combo_n - 1) / 12.0, 0.0, 1.0)
	if is_crit:
		var crit_size: int = 42 + int(round(cstep * 18.0))
		var crit_col: Color = Color(1.0, 0.82, 0.28).lerp(Color(1.0, 0.38, 0.22), cstep)
		last_popup_size = crit_size
		last_popup_color = crit_col
		fx.ring(m.pos, 0.9, Color(1.0, 0.82, 0.35), 0.28, 0.2, 2.4)
		if hit_combo_n >= 5:
			fx.ring(m.pos, 1.3, crit_col, 0.32, 0.24, 2.8)
		fx.popup(m.pos + Vector2(0, -m.height - 0.25), str(final) + ("!!" if hit_combo_n >= 10 else "!"), crit_col, crit_size, true)
		fx.sparks(hit_pos, Color(1.0, 0.85, 0.4), 14 + int(cstep * 10.0), 7.5, 0.26, true)
		fx.sparks(hit_pos, Color(1.0, 0.96, 0.78), 6, 4.0, 0.18, true)
		add_shake(0.42 + 0.25 * cstep)
		Sfx.play("crit", -2.0, randf_range(0.94, 1.08) + cstep * 0.12)
	else:
		var norm_size: int = 26 + int(round(cstep * 12.0))
		var norm_col: Color = Color(1.0, 0.98, 0.92).lerp(Color(1.0, 0.66, 0.28), cstep)
		last_popup_size = norm_size
		last_popup_color = norm_col
		fx.popup(m.pos + Vector2(0, -m.height - 0.2), str(final), norm_col, norm_size, hit_combo_n >= 8)
		fx.sparks(hit_pos, Color(1.0, 0.95, 0.85), 5 + int(cstep * 5.0), 4.5 + cstep * 2.0, 0.16, false)
		Sfx.play("hit", -7.0, randf_range(0.9, 1.15) + cstep * 0.16)
		# v0.6.0 타격 사운드 보강 — 묵직한 타격 (보스·높은 피해·확률)
		if m.is_boss or final >= 150 or randf() < 0.22:
			Sfx.play("hit_heavy", -7.0, randf_range(0.92, 1.08))
	if hit_combo_n >= 8 and hit_combo_n % 4 == 0:
		fx.slash(m.pos, randf_range(0.0, TAU), 1.5, 120.0, Color(1.0, 0.86, 0.5), 0.2, 12.0, 70.0)
	if str(opts.get("status", "")) != "":
		m.apply_status(str(opts["status"]), float(opts.get("status_t", 3.0)), player.atk * 0.45)
	if str(opts.get("status_b", "")) != "" and m.alive:
		m.apply_status(str(opts["status_b"]), float(opts.get("status_b_t", 3.0)), player.atk * 0.45)
	if str(opts.get("ult_status", "")) != "" and m.alive:
		m.apply_status(str(opts["ult_status"]), float(opts.get("ult_status_t", 3.0)), player.atk * 0.45)
	if in_relic() and m is BattleUnit and m.alive and (m as BattleUnit).carrying:
		arena_relic_drop(m)
	player.add_ult_gauge(2.5)
	# v0.8.0 — 신화 벨트·정원 기운 흡혈
	var ls: float = player.lifesteal + player.garden_lifesteal
	if ls > 0.0 and not player.dead and final > 0:
		var healed: float = minf(float(final) * ls, player.max_hp - player.hp)
		if healed > 0.5:
			player.hp += healed
			if in_garden():
				garden_healed += healed
			fx.sparks(hit_pos, Color(0.42, 1.0, 0.56), 2, 2.2, 0.14, false)
	# v0.8.0 — 정원 기운 [뇌전 연쇄]: 적중 시 확률로 주변 적에게 연쇄 번개
	if player.garden_chain_chance > 0.0 and str(opts.get("source", "")) != "garden_chain" and m.alive and randf() < player.garden_chain_chance:
		_garden_chain_bolt(m, mult, true)
	# v1.0.0 — 신기 공명 트리거 (적중 · 치명타) — 각 공명은 쿨타임을 먼저 소모해 재귀를 막는다
	_relic_on("hit", {"m": m})
	if is_crit:
		_relic_on("crit", {"m": m})
	return final

func player_dot(m: Monster, dps: float, color: Color, _label: String) -> void:
	if m == null or not is_instance_valid(m) or not m.alive:
		return
	var dmg: float = maxf(1.0, dps * randf_range(0.9, 1.1))
	m.take_damage(dmg, false, m.pos, 0.0, 0.0)
	fx.popup(m.pos + Vector2(randf_range(-0.4, 0.4), -m.height - 0.1), str(int(round(dmg))), color, 20, false)

func damage_player(dmg: float, _from_pos: Vector2) -> void:
	if player.dead:
		return
	if in_garden() and player.garden_dmg_reduce > 0.0:
		dmg *= maxf(0.3, 1.0 - player.garden_dmg_reduce)
	var got: float = player.take_damage(dmg)
	player.last_hurt_time = player.time_alive
	if got > 0.0:
		_relic_on("hurt", {})
	if got > 0.0 and in_relic() and player_carry:
		arena_relic_drop("player")

func apply_player_slow(t: float) -> void:
	player.buff_def = player.buff_def
	if player.invuln <= 0.0:
		pass

# ---------------- 보스 장판 (후판정) ----------------

func spawn_telegraph(p: Vector2, radius: float, delay: float, dmg: float, _owner = null, col: Color = Color(1.0, 0.18, 0.14)) -> void:
	telegraphs.append({"pos": p, "radius": radius, "t": delay, "delay": delay, "dmg": dmg, "col": col})
	fx.telegraph(p, radius, col, delay)
	fx.popup(p + Vector2(0, -3.0), "!", col.lightened(0.2), 44, true)

func is_in_telegraph(p: Vector2, margin: float = 0.0) -> bool:
	for tp in telegraphs:
		if p.distance_to(tp["pos"]) <= float(tp["radius"]) + margin:
			return true
	return false

func _resolve_telegraph(tp: Dictionary) -> void:
	var c: Vector2 = tp["pos"]
	var rad: float = float(tp["radius"])
	var dmg: float = float(tp["dmg"])
	var tcol: Color = tp.get("col", Color(1.0, 0.18, 0.14))
	fx.ring(c, rad, tcol.lightened(0.15), 0.45, 0.4, 1.35)
	fx.glow(c, rad * 1.15, tcol.lightened(0.1), 0.45)
	for k in 5:
		var a := randf() * TAU
		var r := randf() * rad * 0.8
		fx.pillar(c + Vector2(cos(a) * r, sin(a) * r * 0.7), 0.9, tcol.lightened(0.12), 0.45, 4.2)
	fx.xmark(c, rad * 0.45, Color(tcol.r, tcol.g, tcol.b, 0.85), 0.45)
	add_shake(1.0)
	Sfx.play("slam", 0.0)
	if player.dead:
		return
	var d: float = player.pos.distance_to(c)
	if d <= rad + 0.15:
		if player.is_invulnerable():
			player.on_perfect_dodge()
		else:
			damage_player(dmg, c)
	elif player.dodge_age < 1.0 and player.dodge_in_danger:
		player.on_perfect_dodge()

# ---------------- 몬스터 원거리 투사체 ----------------

func spawn_enemy_projectile(from: Vector2, dir: Vector2, speed: float, dmg: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = Ui.texture("res://assets/img/glow.png")
	mat.albedo_color = color
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mi.material_override = mat
	mi.scale = Vector3(1.4, 1.4, 1.0)
	add_child(mi)
	enemy_projectiles.append({"pos": from + dir * 0.8, "dir": dir.normalized(), "speed": speed, "dmg": dmg, "life": 2.6, "node": mi, "mat": mat, "color": color})
	Sfx.play("fire", -8.0, 1.4)

func _update_enemy_projectiles(delta: float) -> void:
	var i := enemy_projectiles.size() - 1
	while i >= 0:
		var ep: Dictionary = enemy_projectiles[i]
		ep["life"] -= delta
		ep["pos"] += ep["dir"] * float(ep["speed"]) * delta
		var node: MeshInstance3D = ep["node"]
		node.position = Vector3(ep["pos"].x, 1.3, ep["pos"].y)
		var hit := false
		if not player.dead and ep["pos"].distance_to(player.pos) < 0.75:
			hit = true
			if player.is_invulnerable():
				player.on_perfect_dodge()
			else:
				damage_player(float(ep["dmg"]), ep["pos"])
		var pr: Rect2 = play_rect()
		var out_of: bool = ep["life"] <= 0.0 or ep["pos"].x < pr.position.x - 2.0 or ep["pos"].x > pr.end.x + 2.0 or ep["pos"].y < pr.position.y - 2.0 or ep["pos"].y > pr.end.y + 2.0
		if hit or out_of:
			node.queue_free()
			enemy_projectiles.remove_at(i)
		i -= 1

func _clear_enemy_projectiles() -> void:
	for ep in enemy_projectiles:
		if is_instance_valid(ep["node"]):
			ep["node"].queue_free()
	enemy_projectiles.clear()

# =====================================================================
#  자동사냥
# =====================================================================

func _auto_hunt(delta: float) -> void:
	player.auto_move = Vector2.ZERO
	if player.dead:
		return
	if in_relic():
		_auto_relic(delta)
		return
	if in_defense():
		_auto_defense(delta)
		return
	# 자동 물약: 유저가 설정한 체력 임계치(%)
	var auto_pct: int = player.potion_auto_pct
	if auto_pct > 0 and player.hp < player.max_hp * float(auto_pct) / 100.0 and player.hp_pot > 0:
		player.use_hp_potion()
	if player.mp < player.max_mp * 0.22 and player.mp_pot > 0:
		player.use_mp_potion()
	# 자동 회피: 위험 장판이 임박하면 안개보로 회피한다
	if player.dodge_cd <= 0.0 and player.dodge_t <= 0.0:
		for tp in telegraphs:
			if float(tp["t"]) <= 0.24 and float(tp["t"]) > 0.0:
				if player.pos.distance_to(tp["pos"]) <= float(tp["radius"]) + 0.35:
					var away: Vector2 = (player.pos - tp["pos"])
					if away.length() < 0.05:
						away = Vector2(randf_range(-1, 1), randf_range(-1, 1))
					player.try_dodge(away.normalized())
					break
	if dash_t > 0.0:
		return

	# 상자 길잡이: 상자로 자동 이동
	if guide_chest != Vector2.INF:
		var dc: Vector2 = guide_chest - player.pos
		if dc.length() < 1.1:
			player.auto_move = Vector2.ZERO
		else:
			player.auto_move = dc.normalized()
			if absf(dc.x) > 0.1:
				player.facing = 1 if dc.x > 0.0 else -1
		return

	auto_think -= delta
	if auto_think <= 0.0:
		auto_think = 0.12
		auto_target = _pick_auto_target()
		_set_target(auto_target)

	var t: Monster = auto_target
	if t != null and (not is_instance_valid(t) or not t.alive):
		t = null
		auto_target = null
		_set_target(null)

	if t == null:
		auto_roam_t -= delta
		if auto_roam_t <= 0.0 or auto_roam_target == Vector2.ZERO:
			auto_roam_t = 2.0
			auto_roam_target = _pick_roam_point()
		var dr: Vector2 = auto_roam_target - player.pos
		if dr.length() > 0.5:
			player.auto_move = dr.normalized() * 0.9
		# 길잡이 중 목표가 다른 구역이면 AUTP 유지한 채 대기
		_try_auto_ult(null, 0.0, Vector2.RIGHT)
		return

	var tp2: Vector2 = t.pos
	var d2: Vector2 = tp2 - player.pos
	var dist: float = d2.length()
	var dirn: Vector2 = d2 / maxf(dist, 0.001)
	player.aim = dirn
	if absf(dirn.x) > 0.1:
		player.facing = 1 if dirn.x > 0.0 else -1

	_auto_use_skills(t, dist, dirn)
	_try_auto_ult(t, dist, dirn)

	var reach: float = player.attack_range() - 0.55
	if dist > reach:
		player.auto_move = dirn
		auto_stuck_t += delta
		if auto_stuck_t > 1.2:
			if player.pos.distance_to(auto_last_pos) < 0.3:
				player.auto_move = Vector2(-dirn.y, dirn.x) * 0.9
				auto_roam_t = 0.0
				auto_last_pos = player.pos
			auto_stuck_t = 0.0
	else:
		player.auto_move = Vector2.ZERO
		if player.atk_cd <= 0.0:
			do_basic_attack(dirn)

func _pick_auto_target() -> Monster:
	var ppos: Vector2 = player.pos
	var want: String = quest_guide_kind
	var filter_kind: bool = want != "" and want != "*" and want != "boss"
	if want == "boss" and boss != null and is_instance_valid(boss) and boss.alive:
		return boss
	# v0.9.0 — 자동 사냥 타겟 우선순위 (보스 우선 / 정예 우선 / 가까운 적)
	var mode9: String = player.auto_target_mode
	if not filter_kind and want != "boss":
		if mode9 == "boss":
			if boss != null and is_instance_valid(boss) and boss.alive:
				return boss
			if world_boss != null and is_instance_valid(world_boss) and world_boss.alive:
				return world_boss
		elif mode9 == "elite":
			var elite_m9: Monster = null
			var elite_sc9 := 1e9
			for me in monsters:
				if not is_instance_valid(me) or not me.alive or me.is_ally:
					continue
				if me.is_named_elite or me.is_elite or me.is_boss:
					var dm9: float = me.pos.distance_to(ppos)
					var mult9: float = 0.35 if (me.is_named_elite or me.is_boss) else 0.55
					if dm9 * mult9 < elite_sc9:
						elite_sc9 = dm9 * mult9
						elite_m9 = me
			if elite_m9 != null and elite_sc9 < 16.0:
				return elite_m9
	# v0.5.0 스팟 몰이사냥 — 가장 가까운 '살아있는 스팟 무리'를 골라 그 안에서 목표를 선택
	var zd: Dictionary = GameData.ZONES[zone_id]
	if not in_dungeon() and zd.has("spots") and not filter_kind and want != "boss":
		var best_near: Monster = null
		var best_score := 1e9
		for si in zd["spots"].size():
			var spot: Dictionary = zd["spots"][si]
			var members: Array = []
			for m in monsters:
				if is_instance_valid(m) and m.alive and not m.is_ally and m.spot_index == si:
					members.append(m)
			if members.is_empty():
				continue
			var dspot: float = (spot["center"] as Vector2).distance_to(ppos)
			var score: float = dspot - float(members.size()) * 0.7
			if score < best_score:
				best_score = score
				var bn := 1e9
				for mm in members:
					var dm: float = (mm as Monster).pos.distance_to(ppos)
					if dm < bn:
						bn = dm
						best_near = mm
		if best_near != null:
			return best_near
	var best: Monster = null
	var best_score2 := 1e9
	for m in monsters:
		if not is_instance_valid(m) or not m.alive or m.is_ally:
			continue
		if filter_kind and m.kind != want:
			continue
		if want == "boss" and not m.is_boss:
			continue
		var d: float = m.pos.distance_to(ppos)
		var score2: float = d
		if m.is_boss:
			score2 *= 0.6
		if score2 < best_score2:
			best_score2 = score2
			best = m
	return best

func _pick_roam_point() -> Vector2:
	if in_dungeon():
		return Vector2(randf_range(-7.0, 7.0), randf_range(-4.5, 4.5))
	if quest_guide_kind != "":
		var gc: Vector2 = _guide_roam_center()
		if gc != Vector2.INF:
			return gc + Vector2(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8))
	var zd: Dictionary = GameData.ZONES[zone_id]
	# v0.5.0 — 가장 가까운 살아있는 스팟 무리로 이동해 광역 몰이사냥
	if zd.has("spots"):
		var best := Vector2.INF
		var bd := 1e9
		for si in zd["spots"].size():
			var spot: Dictionary = zd["spots"][si]
			var c: Vector2 = spot["center"]
			var alive: bool = _count_spot(si) > 0
			var d: float = c.distance_to(player.pos) + (0.0 if alive else 500.0)
			if d < bd:
				bd = d
				best = c
		if best != Vector2.INF:
			return best + Vector2(randf_range(-0.7, 0.7), randf_range(-0.5, 0.5))
	var zones: Array = zd.get("spawns", [])
	if zones.size() > 0 and randf() < 0.85:
		var z: Dictionary = zones[randi() % zones.size()]
		var c2: Vector2 = z["center"]
		return c2 + Vector2(randf_range(-1.0, 1.0), randf_range(-0.7, 0.7))
	var r: Rect2 = play_rect()
	return Vector2(randf_range(r.position.x + 3.0, r.end.x - 3.0), randf_range(r.position.y + 3.0, r.end.y - 3.0))

func _guide_roam_center() -> Vector2:
	var want: String = quest_guide_kind
	if want == "boss":
		if GameData.ZONES[zone_id].has("boss_pos"):
			return GameData.ZONES[zone_id]["boss_pos"]
		return Vector2(0.0, -4.0)
	var zd: Dictionary = GameData.ZONES[zone_id]
	var best := Vector2.INF
	var bd := 1e9
	if zd.has("spots"):
		for spot in zd["spots"]:
			if want == "*" or str(spot["kind"]) == want:
				var c: Vector2 = spot["center"]
				var d: float = c.distance_to(player.pos)
				if d < bd:
					bd = d
					best = c
		return best
	for z in zd.get("spawns", []):
		if want == "*" or str(z["kind"]) == want:
			var c2: Vector2 = z["center"]
			var d2: float = c2.distance_to(player.pos)
			if d2 < bd:
				bd = d2
				best = c2
	return best

func _auto_use_skills(t: Monster, dist: float, dirn: Vector2) -> void:
	# v1.0.0 — AUTO 도술 우선순위: 상태이상 연계(표식+화상 등)를 먼저 완성하는 도술을 최우선으로 1개씩 시전
	var best_i := -1
	var best_score := -1e9
	for i in GameData.DECK_SIZE:
		if player.skill_cd[i] > 0.0:
			continue
		var sid := str(player.deck[i])
		if sid == "" or not GameData.SKILLS.has(sid):
			continue
		var s: Dictionary = GameData.SKILLS[sid]
		if player.mp < float(s["mp"]):
			continue
		var ok := false
		match str(s["kind"]):
			"heal":
				ok = player.hp < player.max_hp * 0.6
			"shield":
				ok = player.hp < player.max_hp * 0.85 and player.shield_hp <= 0.0
			"purify":
				ok = dist < float(s["radius"]) + 0.4 or player.hp < player.max_hp * 0.8
			"melee_multi":
				ok = dist < float(s["range"]) + 0.7
			"aoe_self":
				ok = dist < float(s["radius"]) * 0.9
			"dash":
				ok = dist > 1.8 and dist < float(s["range"]) + 0.8
			"storm":
				ok = dist < float(s["radius"])
			"proj_aoe", "chain_strike", "bind", "curse_aoe":
				ok = dist < float(s["range"]) * 0.92 and dist > 0.9
			"field":
				ok = dist < float(s["radius"]) + 0.8
		if not ok:
			continue
		var sc: float = _auto_skill_priority(s, t, i)
		if sc > best_score:
			best_score = sc
			best_i = i
	if best_i >= 0:
		cast_skill(best_i, dirn)

## v1.0.0 — 도술이 부여하는 상태이상 목록 (연계 판단용: mark·burn·shock·bleed)
func _skill_status_list(s: Dictionary) -> Array:
	var out: Array = []
	for k in ["status", "status_b"]:
		var st: String = str(s.get(k, ""))
		if st != "" and st != "bind" and st != "curse" and not out.has(st):
			out.append(st)
	return out

func _monster_active_statuses(m: Monster) -> Array:
	var out: Array = []
	if m == null or not is_instance_valid(m) or not m.alive:
		return out
	if m.mark_t > 0.0: out.append("mark")
	if m.burn_t > 0.0: out.append("burn")
	if m.shock_t > 0.0: out.append("shock")
	if m.bleed_t > 0.0: out.append("bleed")
	return out

## 높을수록 먼저 시전: ① 짝 상태이상 완성(연계 폭발) ② 선행 상태 부여 ③ 새 상태이상 부여
func _auto_skill_priority(s: Dictionary, t: Monster, order_i: int) -> float:
	var applied: Array = _skill_status_list(s)
	var active: Array = _monster_active_statuses(t)
	var score := 0.0
	for st in applied:
		for a in active:
			var c: Dictionary = GameData.status_combo_for(str(st), str(a))
			if not c.is_empty():
				score = maxf(score, 100.0 + float(c.get("mult", 2.0)) * 10.0)
	if not applied.is_empty():
		if active.is_empty():
			score = maxf(score, 42.0 + float(applied.size() - 1) * 8.0 + (6.0 if applied.has("mark") else 0.0))
		else:
			var fresh := 0
			for st in applied:
				if not active.has(st):
					fresh += 1
			if fresh > 0:
				score = maxf(score, 20.0 + float(fresh) * 6.0 + (4.0 if applied.has("mark") and not active.has("mark") else 0.0))
	return score - float(order_i) * 0.01

func _try_auto_ult(t: Monster, dist: float, dirn: Vector2) -> void:
	var fam: String = player.active_ult_family()
	if fam == "" or player.ult_gauge < 100.0 or player.dead:
		return
	var u: Dictionary = GameData.ULTIMATES[fam]
	var ok := false
	match fam:
		"fire":
			ok = t == null or dist < float(u["radius"]) - 0.8 or _monsters_in_radius(player.pos, float(u["radius"])).size() >= 2
		"wind":
			ok = t != null and dist < float(u["radius"]) - 0.5
		"curse":
			ok = t != null and dist < float(u["range"]) - 1.0
		"guard":
			ok = t != null and dist < float(u["radius"]) - 0.5 or player.hp < player.max_hp * 0.5
	if ok:
		cast_ult(dirn)

# =====================================================================
#  v1.0.0 — 태고의 유물 신기(神器) 6종 · 전투 공명 · 보스 등장 대사 배너
# =====================================================================

func _show_boss_dialogue(kind: String) -> void:
	if hud == null:
		return
	var d: Dictionary = GameData.BOSS_DIALOGUES.get(kind, {})
	if d.is_empty():
		return
	hud.boss_dialogue(str(d.get("title", d.get("name", ""))), str(d.get("line", "")), d.get("color", Ui.GOLD))

func _tick_relics(delta: float) -> void:
	if relic_cd.is_empty():
		return
	for rid in relic_cd.keys():
		relic_cd[rid] = maxf(0.0, float(relic_cd[rid]) - delta)

func relic_star(rid: String) -> int:
	return GameData.relic_star(player.relics, rid)

func relic_trigger_ready(rid: String) -> bool:
	return relic_star(rid) >= 1 and float(relic_cd.get(rid, 0.0)) <= 0.0

## 전투 이벤트(skill·crit·combo·hurt·ult·hit) → 조건을 만족한 신기 공명 발동
func _relic_on(trigger: String, ctx: Dictionary = {}) -> void:
	if player == null or player.dead:
		return
	for rid in GameData.RELIC_ORDER:
		if relic_star(rid) < 1:
			continue
		var rd: Dictionary = GameData.RELICS[rid]
		if str(rd.get("trigger", "")) != trigger:
			continue
		if float(relic_cd.get(rid, 0.0)) > 0.0:
			continue
		_trigger_relic_resonance(rid, ctx)

## 신기 공명 발동 (쿨타임을 먼저 소모한 뒤 효과 적용 — 테스트에서 직접 호출 가능)
func _trigger_relic_resonance(rid: String, ctx: Dictionary = {}) -> bool:
	var star: int = relic_star(rid)
	if star < 1 or not GameData.RELICS.has(rid):
		return false
	var rd: Dictionary = GameData.RELICS[rid]
	var col: Color = rd.get("color", Ui.GOLD)
	var mult: float = float(rd["mult"]) + float(rd["mult_star"]) * float(star)
	var m_ctx: Monster = null
	if ctx.has("m") and ctx["m"] != null and is_instance_valid(ctx["m"]) and ctx["m"] is Monster:
		m_ctx = ctx["m"]
	match rid:
		"dawn_seal":
			var hits: Array = _monsters_in_radius(player.pos, float(rd["radius"]))
			if hits.is_empty():
				return false
			relic_cd[rid] = float(rd["cd"])
			var center: Vector2 = player.pos
			fx.ring(center, 1.0, col, 0.55, 0.35, float(rd["radius"]))
			fx.ring(center, float(rd["radius"]) * 0.5, col.lightened(0.35), 0.45, 0.22, 3.0)
			fx.glow(center, float(rd["radius"]), col, 0.6)
			fx.pillar(center, 1.6, col, 0.55, 7.5)
			fx.popup(center + Vector2(0, -3.4), "여명 폭발!", col, 32, true)
			for m0 in hits:
				player_damage(m0, mult, player.crit, center, {"source": "relic"})
			player.heal_amount(player.max_hp * 0.04)
			add_shake(0.6)
			Sfx.play("ult", -5.0, 1.35)
		"dragon_orb":
			var tgt: Monster = m_ctx if (m_ctx != null and m_ctx.alive) else _nearest_monster(player.pos, 10.0)
			if tgt == null:
				return false
			relic_cd[rid] = float(rd["cd"])
			var targets: Array = _nearest_monsters(tgt.pos, int(rd["count"]) + star, float(rd["radius"]))
			if not targets.has(tgt):
				targets.push_front(tgt)
			var dn := 0
			var tgt_pos: Vector2 = tgt.pos
			for m1 in targets:
				if dn >= int(rd["count"]) + star:
					break
				if not is_instance_valid(m1) or not m1.alive:
					continue
				dn += 1
				fx.lightning(m1.pos + Vector2(0, 3.6), m1.pos, col, 0.34)
				fx.sparks(m1.pos, col, 10, 5.5, 0.22, true)
				player_damage(m1, mult, player.crit, tgt_pos, {"source": "relic", "status": "shock", "status_t": 3.0})
			fx.ring(tgt_pos, 0.9, col, 0.4, 0.24, 2.6)
			fx.popup(player.pos + Vector2(0, -3.4), "청룡의 번개!", col, 30, true)
			add_shake(0.45)
			Sfx.play("lightning", -3.0, 1.05)
		"crow_feather":
			var cc: Vector2 = m_ctx.pos if m_ctx != null else player.pos
			var hits3: Array = _monsters_in_radius(cc, float(rd["radius"]))
			if hits3.is_empty():
				return false
			relic_cd[rid] = float(rd["cd"])
			fx.ring(cc, 0.8, col, 0.5, 0.32, float(rd["radius"]) * 1.9)
			fx.glow(cc, float(rd["radius"]) * 1.25, col, 0.55)
			for k in 5:
				var a3 := TAU * float(k) / 5.0 + 0.3
				fx.pillar(cc + Vector2(cos(a3), sin(a3) * 0.7) * float(rd["radius"]) * 0.55, 0.9, col, 0.45, 5.0)
			fx.sparks(cc + Vector2(0, -3.2), Color(1.0, 0.86, 0.5), 16, 7.0, 0.24, true)
			fx.popup(cc + Vector2(0, -4.2), "삼족오의 업화!", col, 32, true)
			for m3 in hits3:
				player_damage(m3, mult, player.crit, cc, {"source": "relic"})
				if is_instance_valid(m3) and m3.alive:
					m3.apply_status("burn", 4.0, player.atk * 0.45)
			add_shake(0.6)
			Sfx.play("fire", -2.5, 1.15)
		"dokkaebi_hat":
			relic_cd[rid] = float(rd["cd"])
			var sh3: float = player.max_hp * mult
			player.shield_hp = maxf(player.shield_hp, sh3)
			player.shield_t = maxf(player.shield_t, 8.0)
			player.dodge_cd = 0.0
			fx.ring(player.pos, 0.8, col, 0.5, 0.3, float(rd["radius"]))
			fx.glow(player.pos, float(rd["radius"]), col, 0.5)
			fx.popup(player.pos + Vector2(0, -3.4), "감투의 기습!", col, 30, true)
			for m4 in _monsters_in_radius(player.pos, float(rd["radius"])):
				if is_instance_valid(m4) and m4.alive:
					m4.apply_stun(0.8)
			add_shake(0.4)
			Sfx.play("dash", -4.0, 0.8)
		"wave_flute":
			relic_cd[rid] = float(rd["cd"])
			var buff10: float = 0.08 + 0.02 * float(star)
			player.buff_atk = maxf(player.buff_atk, buff10)
			player.buff_t = maxf(player.buff_t, 5.0)
			player.heal_amount(player.max_hp * (0.10 + 0.02 * float(star)))
			var wc: Vector2 = player.pos
			for k2 in 3:
				fx.ring(wc, 1.2 + float(k2) * 1.3, col, 0.5 + float(k2) * 0.08, 0.3, float(rd["radius"]) * 1.4)
			fx.glow(wc, float(rd["radius"]), col, 0.65)
			fx.popup(wc + Vector2(0, -3.4), "만파의 메아리!", col, 32, true)
			for m5 in _monsters_in_radius(wc, float(rd["radius"])):
				player_damage(m5, mult, player.crit, wc, {"source": "relic"})
			add_shake(0.65)
			Sfx.play("ult", -4.0, 1.2)
		"heaven_mirror":
			var tgt6: Monster = m_ctx
			if tgt6 == null or not is_instance_valid(tgt6) or not tgt6.alive:
				tgt6 = _nearest_monster(player.pos, 6.0)
			if tgt6 == null or not is_instance_valid(tgt6) or not tgt6.alive:
				return false
			relic_cd[rid] = float(rd["cd"])
			var mc: Vector2 = tgt6.pos
			fx.ring(mc, 0.7, col, 0.45, 0.26, float(rd["radius"]) * 1.6)
			fx.glow(mc, float(rd["radius"]), col, 0.45)
			fx.pillar(mc, 0.8, col.lightened(0.2), 0.4, 5.5)
			fx.popup(mc + Vector2(0, -3.6), "천경의 광채!", col, 30, true)
			for m6 in _monsters_in_radius(mc, float(rd["radius"])):
				player_damage(m6, mult, player.crit, mc, {"source": "relic"})
				if is_instance_valid(m6) and m6.alive:
					m6.apply_status("mark", 4.0, player.atk * 0.45)
			add_shake(0.4)
			Sfx.play("talisman", -3.0, 1.25)
		_:
			return false
	relic_resonance_total += 1
	relic_last_resonance = str(rd.get("res_name", ""))
	if hud != null:
		hud.toast("◆ 신기 공명 [%s] — %s" % [str(rd["name"]), str(rd.get("res_name", ""))], col)
	return true

## v1.0.0 — 신기 해금(★1) · 승급(★1→★5) — 신기 조각 소비
func relic_unlock(rid: String) -> bool:
	if not GameData.RELICS.has(rid):
		return false
	if relic_star(rid) >= 1:
		if hud != null:
			hud.toast("이미 해금된 신기입니다", Ui.TEXT_DIM)
		return false
	var cost: int = GameData.RELIC_UNLOCK_SHARDS
	if player.relic_shards < cost:
		if hud != null:
			hud.toast("신기 조각이 부족합니다 — %d개 필요 (보유 %d) · 보스·비경·미혹의 정원·상점" % [cost, player.relic_shards], Ui.TEXT_DIM)
		Sfx.play("click", -8.0)
		return false
	player.relic_shards -= cost
	player.relics[rid] = 1
	player.recalc()
	var rd: Dictionary = GameData.RELICS[rid]
	var rc: Color = rd.get("color", Ui.GOLD)
	Sfx.play("levelup", -3.0, 1.15)
	if hud != null:
		hud.toast("◆ 신기 [%s] 해금! ★1 — %s" % [str(rd["name"]), str(rd["res_name"])], rc)
		hud.flash_screen(Color(rc.r, rc.g, rc.b, 0.22), 0.3)
	save_game()
	return true

func relic_upgrade(rid: String) -> bool:
	if not GameData.RELICS.has(rid):
		return false
	var star: int = relic_star(rid)
	if star < 1:
		return relic_unlock(rid)
	if star >= GameData.RELIC_MAX_STAR:
		if hud != null:
			hud.toast("이미 ★%d 최대 강화입니다" % GameData.RELIC_MAX_STAR, Ui.TEXT_DIM)
		return false
	var cost: int = GameData.relic_star_cost(star)
	if player.relic_shards < cost:
		if hud != null:
			hud.toast("신기 조각이 부족합니다 — %d개 필요 (보유 %d)" % [cost, player.relic_shards], Ui.TEXT_DIM)
		Sfx.play("click", -8.0)
		return false
	player.relic_shards -= cost
	player.relics[rid] = star + 1
	player.recalc()
	var rd2: Dictionary = GameData.RELICS[rid]
	var rc2: Color = rd2.get("color", Ui.GOLD)
	Sfx.play("levelup", -3.0, 1.05 + 0.05 * float(star))
	if hud != null:
		hud.toast("◆ 신기 [%s] ★%d 승급! — 고유 패시브·공명 강화" % [str(rd2["name"]), star + 1], rc2)
		hud.flash_screen(Color(rc2.r, rc2.g, rc2.b, 0.22), 0.3)
	save_game()
	return true

func relic_activate(rid: String) -> bool:
	if relic_star(rid) < 1:
		return relic_unlock(rid)
	return relic_upgrade(rid)

func relic_owned_count() -> int:
	return GameData.relic_owned_count(player.relics)

func relic_total_stars() -> int:
	return GameData.relic_total_stars(player.relics)

func give_relic_shards(n: int, show: bool = true) -> int:
	if n <= 0:
		return 0
	player.relic_shards += n
	if show and hud != null:
		hud.toast("신기 조각 +%d (보유 %d)" % [n, player.relic_shards], Color(1.0, 0.86, 0.5))
	return n

func test_give_relic_shards(n: int = 30) -> int:
	give_relic_shards(n, false)
	if hud != null:
		hud.toast("TEST: 신기 조각 +%d 지급 (보유 %d)" % [n, player.relic_shards], Ui.GOLD)
	Sfx.play("coin", -4.0, 1.1)
	return n

func test_unlock_all_relics() -> int:
	var n := 0
	for rid in GameData.RELIC_ORDER:
		if relic_star(rid) < GameData.RELIC_MAX_STAR:
			player.relics[rid] = GameData.RELIC_MAX_STAR
			n += 1
	player.recalc()
	if hud != null:
		hud.toast("TEST: 신기 6종 전체 ★%d 달성" % GameData.RELIC_MAX_STAR, Ui.GOLD)
	Sfx.play("levelup", -3.0, 1.1)
	return n

# =====================================================================
#  각성비기 (궁극기)
# =====================================================================

func cast_ult(dir: Vector2 = Vector2.ZERO) -> bool:
	if player.dead:
		return false
	var fam: String = player.active_ult_family()
	if fam == "":
		if hud != null:
			hud.toast("각성비기가 열리지 않았습니다 — 같은 계열 스킬 3개를 장착하세요", Ui.GOLD)
			Sfx.play("click", -6.0)
			hud.ult_pulse = 1.0
		return false
	if player.ult_gauge < 100.0:
		if hud != null:
			hud.toast("각성비기 게이지가 부족합니다 (%d%%)" % int(player.ult_gauge))
			Sfx.play("click", -8.0)
		return false
	player.ult_gauge = 0.0
	var u: Dictionary = GameData.ULTIMATES[fam]
	var col: Color = u["color"]
	var origin: Vector2 = player.pos
	player.attack_anim = 0.4
	# v1.0.0 — 각성비기: 짧은 도약(Jump Arc) → 내리찍기 → 착지 충격파 + 잔상
	player.start_ult_jump()
	if hud != null:
		hud.flash_screen(Color(col.r, col.g, col.b, 0.45), 0.35)
		hud.banner(str(u["name"]), "각성비기 · %s 계열" % str(GameData.FAMILIES[fam]["name"]), col)
		Sfx.play("ult", 0.0)
	add_shake(1.1)
	fx.ring(origin, 1.2, col, 0.6, 0.45, 7.0)
	fx.glow(origin, 5.0, col, 0.6)
	var opts := {"fam": fam, "source": "skill", "ult": true, "status": str(u.get("status", "")), "status_t": float(u.get("status_t", 0.0)), "status_b": str(u.get("status_b", "")), "status_b_t": float(u.get("status_b_t", 0.0)), "bonus_status": float(u.get("bonus_status", 0.0))}
	match fam:
		"fire":
			_slash_ring(origin, float(u["radius"]), col.lightened(0.2), 0.5)
			for k in 6:
				var a := TAU * float(k) / 6.0
				fx.pillar(origin + Vector2(cos(a), sin(a) * 0.75) * 3.2, 1.5, Color(1.0, 0.5, 0.16), 0.6, 5.5)
			fx.pillar(origin, 2.2, Color(1.0, 0.62, 0.2), 0.8, 7.5)
			for m in _monsters_in_radius(origin, float(u["radius"])):
				player_damage(m, float(u["mult"]), player.crit, origin, opts)
		"wind":
			for h in int(u["hits"]):
				_later(0.03 + h * 0.1, self, "_ult_wind_pulse", [h, u, opts])
		"curse":
			var targets: Array = _nearest_monsters(origin, int(u["count"]), float(u["range"]))
			for ti in targets.size():
				_later(0.08 + ti * 0.12, self, "_ult_curse_hit", [targets[ti], u, opts])
			if targets.size() == 0:
				fx.pillar(origin, 1.4, col, 0.6, 6.0)
		"guard":
			player.heal_amount(player.max_hp * float(u["heal_pct"]) * player.heal_mult)
			player.shield_hp = maxf(player.shield_hp, player.max_hp * float(u["shield_pct"]))
			player.shield_t = 10.0
			player.buff_atk = float(u["buff"])
			player.buff_t = float(u["buff_t"])
			player.buff_def = 10.0
			fx.ring(origin, float(u["radius"]), col, 0.7, 0.4, 2.0)
			fx.glow(origin, float(u["radius"]) * 1.2, col, 0.7)
			fx.popup(origin, "금강결계!", col, 36, true)
			for m in _monsters_in_radius(origin, float(u["radius"])):
				player_damage(m, float(u["mult"]), player.crit, origin, opts)
	_quest_on_ult()
	player.add_ult_gauge(0.0)
	_relic_on("ult", {})
	return true

func _monsters_in_radius(c: Vector2, rad: float) -> Array:
	var out: Array = []
	for m in monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally and m.pos.distance_to(c) <= rad + m.radius:
			out.append(m)
	return out

func _ult_wind_pulse(h: int, u: Dictionary, opts: Dictionary) -> void:
	if not is_instance_valid(self):
		return
	var c: Vector2 = player.pos
	var rad: float = float(u["radius"])
	for k in 3:
		var a := randf() * TAU
		fx.slash(c + Vector2(cos(a), sin(a)) * randf_range(1.0, rad * 0.7), a + PI * 0.5, rad * 0.62, 150.0, Color(0.5, 1.0, 0.72), 0.24, 20.0, 70.0)
	fx.ring(c, rad * 0.35, Color(0.45, 0.95, 0.65), 0.26, 0.3, 2.7)
	add_shake(0.3)
	Sfx.play("whirl", -3.0, 1.0 + h * 0.05)
	for m in _monsters_in_radius(c, rad):
		player_damage(m, float(u["mult"]), player.crit, c, opts)

func _ult_curse_hit(m, u: Dictionary, opts: Dictionary) -> void:
	if m == null or not is_instance_valid(m) or not m.alive:
		return
	fx.lightning(m.pos + Vector2(randf_range(-1.0, 1.0), 0), m.pos, Color(0.78, 0.55, 1.0), 0.35)
	fx.pillar(m.pos, 1.0, Color(0.72, 0.5, 1.0), 0.4, 6.5)
	add_shake(0.45)
	player_damage(m, float(u["mult"]), player.crit, m.pos, opts)

# =====================================================================
#  처치 / 드랍 / 도감
# =====================================================================

func on_monster_killed(m: Monster) -> void:
	var pos: Vector2 = m.pos
	if target_monster == m:
		_set_target(null)
	_quest_on_kill(m)
	_codex_on_kill(m)
	_quests_bump_kill(m)
	# v0.6.0 — 전투력 기반 보상 감소(고위험 20% · 하위 사냥터 70%→20%) + 이면 사냥터 고배율 엽전
	# v0.7.0 — 문파 수확의 가호: 엽전·드랍률 추가 보너스
	var rf: float = 1.0
	var gold_mult: float = 1.0
	var gdrop: float = player.guild_drop_bonus()
	var in_mirror: bool = (not in_dungeon()) and zone_id == "mirror"
	if not in_dungeon():
		var rf_raw: float = current_reward_factor()
		rf = minf(1.0, rf_raw * (1.0 + gdrop))
		gold_mult = rf_raw * (1.0 + gdrop)
		if in_mirror:
			gold_mult *= GameData.mirror_gold_mult(mirror_stage)
	else:
		gold_mult = 1.0 + gdrop
	if in_dungeon():
		dungeon_kills += 1
		if in_defense():
			arena_defense_kills += 1
			player.guild_contrib += 0
		if dungeon_id == "den":
			if randf() < 0.42:
				_spawn_loot("yeongdan", pos, 1, {"tier": "mid"})
			if randf() < 0.10:
				_spawn_loot("yeongdan", pos, 1, {"tier": "high"})
			if randf() < 0.12:
				player.skill_shards += 1
				fx.popup(pos + Vector2(0, -m.height - 0.9), "도술 조각 +1", Color(0.85, 0.75, 1.0), 20)
		if not is_arena() and randf() < 0.12:
			give_blueprint(GameData.random_blueprint_id(0.2), 1)
	else:
		if m.is_boss:
			give_blueprint(GameData.random_blueprint_id(0.6), 1)
		elif randf() < (0.14 if m.is_elite else 0.025) * rf:
			give_blueprint(GameData.random_blueprint_id(0.0), 1)
	# v0.8.0 — 필드 정예 요괴 처치 보상
	if m.is_named_elite:
		_on_named_elite_killed(m, rf)
	_push_ev("kills", 1.0)
	_push_ev("exp", m.exp_val)
	if sleep_mode:
		sleep_kills += 1
		sleep_exp += m.exp_val
	var cx: Vector2 = pos + Vector2(0, 0.0)
	Sfx.play("death", -3.0, 1.0 if not m.is_boss else 0.6)
	fx.sparks(cx, Color(1.0, 0.75, 0.4), 12 if not m.is_boss else 30, 6.0 if not m.is_boss else 11.0, 0.24, true)
	fx.glow(cx, m.height * 0.55, Color(1.0, 0.6, 0.3), 0.35)
	if m.is_world_boss:
		_on_world_boss_killed(m)
	if m.is_boss and not m.is_world_boss:
		player.boss_kills += 1
		boss_alive = false
		boss = null
		boss_cd = 26.0
		add_shake(1.5)
		fx.ring(cx, 2.2, Color(1.0, 0.5, 0.3), 0.8, 0.4, 3.0)
		fx.pillar(cx, 1.8, Color(1.0, 0.65, 0.25), 0.8, 8.0)
		fx.popup(pos + Vector2(0, -m.height - 0.5), "%s 처치!" % m.mname, Color(1.0, 0.8, 0.3), 38, true)
		# v1.0.0 — 필드 보스 처치 시 신기 조각 드랍
		var relic_boss_n: int = maxi(1, int(round(2.0 * rf)))
		give_relic_shards(relic_boss_n, false)
		fx.popup(pos + Vector2(0, -m.height - 1.6), "신기 조각 +%d" % relic_boss_n, Color(1.0, 0.86, 0.5), 24)
		if hud != null:
			hud.toast("%s 처치! 보스 전리품이 쏟아집니다!" % m.mname, Ui.GOLD)
			hud.flash_screen(Color(1.0, 0.85, 0.5, 0.5), 0.35)
	elif not m.is_boss:
		player.kills += 1

	player.gain_exp(m.exp_val)
	fx.popup(pos + Vector2(0, -m.height - 0.55), "EXP +%d" % int(m.exp_val), Color(0.62, 0.86, 1.0), 19)

	var total_gold: int = randi_range(m.gold_min, m.gold_max)
	if gold_mult != 1.0:
		total_gold = maxi(1, int(round(float(total_gold) * gold_mult)))
	if m.is_boss:
		for k in 5:
			_spawn_loot("gold", pos, maxi(1, int(total_gold / 5)), {})
		# 보스는 금전(거래소·도안 재료)을 추가로 떨군다
		var gc_amt: int = randi_range(3, 5) + int(player.level / 4.0)
		if rf < 1.0:
			gc_amt = maxi(0, int(round(float(gc_amt) * rf)))
		if gc_amt > 0:
			_spawn_loot("goldcoin", pos, gc_amt, {})
	else:
		var piles: int = 1 if total_gold < 14 else 2
		for k in piles:
			_spawn_loot("gold", pos, maxi(1, int(total_gold / piles)), {})

	if m.is_boss:
		_spawn_loot("hp", pos, 2, {})
		_spawn_loot("mp", pos, 2, {})
		for k in 3:
			if rf >= 1.0 or randf() < rf:
				_spawn_loot("gear", pos, 0, GameData.roll_gear(player.level + 1, 0.35))
		if rf >= 1.0 or randf() < rf:
			_spawn_loot("talisman", pos, 0, GameData.make_talisman(GameData.TAL_SET_ORDER[randi() % GameData.TAL_SET_ORDER.size()], 2 + (1 if randf() < 0.4 else 0), player.level + 2))
		if rf >= 1.0 or randf() < rf:
			var ensured: Dictionary = GameData.make_gear(GameData.GEAR_SLOTS[randi() % GameData.GEAR_SLOTS.size()], 2 + (1 if randf() < 0.35 else 0), player.level + 2)
			_spawn_loot("gear", pos, 0, ensured)
		# 보스 확정 드랍: 영단(중급·상급) · 돌파석 · 강화석 (보상 감소 시 수량 감소)
		var n_mid: int = maxi(0, int(round(2.0 * rf)))
		var n_high: int = maxi(0, int(round(1.0 * rf)))
		if n_mid > 0:
			_spawn_loot("yeongdan", pos, n_mid, {"tier": "mid"})
		if n_high > 0:
			_spawn_loot("yeongdan", pos, n_high, {"tier": "high"})
		var n_brk: int = maxi(0, int(round(1.0 * rf)))
		if n_brk > 0:
			_spawn_loot("breakstone", pos, n_brk, {})
		_spawn_loot("stone", pos, maxi(1, int(round(6.0 * rf))), {})
		var n_gi: int = maxi(0, int(round(2.5 * rf)))
		if n_gi > 0:
			_spawn_loot("gistone", pos, n_gi, {})
	else:
		if randf() < 0.20 * rf:
			_spawn_loot("hp", pos, 1, {})
		if randf() < 0.14 * rf:
			_spawn_loot("mp", pos, 1, {})
		if randf() < 0.30 * rf:
			_spawn_loot("gear", pos, 0, GameData.roll_gear(player.level, 0.0))
		if randf() < (0.22 if m.is_elite else 0.08) * rf:
			_spawn_loot("talisman", pos, 0, GameData.roll_talisman(player.level, 0.1))
		# 영단(요괴 구슬) · 강화석 드랍
		if randf() < (0.58 if m.is_elite else 0.32) * rf:
			_spawn_loot("yeongdan", pos, 1, {"tier": "low" if randf() < (0.55 if m.is_elite else 0.9) else "mid"})
		if randf() < (0.55 if m.is_elite else 0.30) * rf:
			_spawn_loot("stone", pos, randi_range(1, 2 if m.is_elite else 1), {})
		# v0.4.0 기운석 드랍 (사냥)
		if randf() < (0.24 if m.is_elite else 0.08) * rf:
			_spawn_loot("gistone", pos, randi_range(1, 2 if m.is_elite else 1), {})
		# v0.6.0 이면 사냥터 — 고배율 기운석 · 곡옥 · 상급 영단 수급
		if in_mirror:
			if randf() < (0.20 + 0.02 * float(mirror_stage)) * rf:
				_spawn_loot("gistone", pos, randi_range(1, 2 + int(mirror_stage / 5.0)), {})
			if randf() < (0.03 + 0.006 * float(mirror_stage)) * rf:
				_spawn_loot("gokok", pos, 1, {})
			if randf() < 0.25 * rf:
				_spawn_loot("yeongdan", pos, 1, {"tier": "high" if mirror_stage >= 8 else "mid"})
			# v0.8.0 — 이면 사냥터 신화 승급석 드랍
			if randf() < (0.02 + 0.005 * float(mirror_stage)) * rf:
				_spawn_loot("mythstone", pos, 1, {})
	check_titles()

## v0.8.0 — 정원 기운 [뇌전 연쇄]
func _garden_chain_bolt(from_m: Monster, mult: float, show_fx: bool) -> void:
	if from_m == null or not is_instance_valid(from_m):
		return
	var targets: Array = _nearest_monsters(from_m.pos, player.garden_chain_targets + 1, 8.5)
	var n := 0
	var col := Color(0.78, 0.62, 1.0)
	for other in targets:
		if other == from_m or not is_instance_valid(other) or not other.alive or other.is_ally:
			continue
		if n >= player.garden_chain_targets:
			break
		n += 1
		garden_chain_total += 1
		if show_fx:
			fx.lightning(other.pos + Vector2(0, 3.4), other.pos, col, 0.32)
			fx.sparks(other.pos, col, 8, 5.0, 0.22, true)
		player_damage(other, mult * 0.65, player.crit, from_m.pos, {"fam": "curse", "source": "garden_chain"})

## v0.8.0 — 필드 정예 요괴(네임드) 처치 보상: 기운석·영단·강화석 풍성 드랍
func _on_named_elite_killed(m: Monster, rf: float) -> void:
	var pos: Vector2 = m.pos
	var gcol := Color(1.0, 0.82, 0.32)
	var f: float = maxf(0.5, rf)
	_spawn_loot("gistone", pos, maxi(1, int(round(randi_range(2, 3) * f))), {})
	_spawn_loot("stone", pos, maxi(1, int(round(randi_range(2, 3) * f))), {})
	if randf() < 0.8 * f:
		_spawn_loot("yeongdan", pos, 1, {"tier": "high" if randf() < 0.35 else "mid"})
	if randf() < 0.5 * rf:
		_spawn_loot("yeongdan", pos, 1, {"tier": "mid"})
	if randf() < 0.45 * rf:
		_spawn_loot("breakstone", pos, 1, {})
	if randf() < 0.18 * rf:
		_spawn_loot("gokok", pos, 1, {})
	if randf() < 0.10 * rf:
		_spawn_loot("mythstone", pos, 1, {})
	fx.ring(pos, 2.0, gcol, 0.7, 0.36, 3.0)
	fx.glow(pos, 4.5, gcol, 0.6)
	fx.popup(pos + Vector2(0, -m.height - 0.7), "정예 토벌!", gcol, 36, true)
	Sfx.play("levelup", -5.0, 1.2)
	if hud != null:
		hud.toast("정예 요괴 [%s] 토벌! 기운석·영단·강화석 등 전리품이 쏟아집니다" % m.mname, gcol)
		hud.flash_screen(Color(1.0, 0.82, 0.32, 0.22), 0.25)

func _spawn_loot(kind: String, pos: Vector2, amount: int, item: Dictionary) -> void:
	var l := Loot.new()
	add_child(l)
	l.setup(self, kind, pos + Vector2(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3)), amount, item)
	loots.append(l)

func pickup_loot(l: Loot) -> void:
	loots.erase(l)
	match l.kind:
		"gold":
			player.gold += l.amount
			_push_ev("gold", l.amount)
			if sleep_mode:
				sleep_gold += l.amount
			Sfx.play("coin", -6.0, randf_range(0.95, 1.1))
		"goldcoin":
			player.gold_coin += l.amount
			_push_ev("coin", l.amount)
			Sfx.play("coin", -5.0, 0.85)
			if hud != null:
				hud.toast("금전 +%d — 거래소·도안 재료에 사용하세요" % l.amount, Color(1.0, 0.78, 0.28))
		"hp":
			player.hp_pot += l.amount
			Sfx.play("potion", -5.0)
			if hud != null:
				hud.toast("체력 물약 +%d" % l.amount)
		"mp":
			player.mp_pot += l.amount
			Sfx.play("potion", -5.0, 1.1)
			if hud != null:
				hud.toast("마나 물약 +%d" % l.amount)
		"stone":
			player.stones += l.amount
			Sfx.play("coin", -7.0, 1.25)
			if hud != null:
				hud.toast("강화석 +%d" % l.amount, Color(1.0, 0.82, 0.45))
		"breakstone":
			player.break_stones += l.amount
			Sfx.play("talisman", -6.0, 0.9)
			if hud != null:
				hud.toast("돌파석 +%d" % l.amount, Color(1.0, 0.55, 0.5))
		"gistone":
			player.gi_stones += l.amount
			Sfx.play("talisman", -6.0, 1.35)
			if hud != null:
				hud.toast("기운석 +%d — 메뉴 [기운]에서 별자리 노드·내면의 길에 사용" % l.amount, Color(0.55, 0.94, 0.88))
		"gokok":
			player.gokok += l.amount
			Sfx.play("guardian_call", -7.0, 1.35)
			if hud != null:
				hud.toast("곡옥 +%d — 가호 각성·초월 성장에 사용" % l.amount, Color(1.0, 0.86, 0.45))
		"mythstone":
			player.myth_stones += l.amount
			Sfx.play("talisman", -7.0, 1.3)
			if hud != null:
				hud.toast("신화 승급석 +%d — 대장간 [전설 → 신화 승급]에 사용" % l.amount, GameData.MYTH_STONE_COLOR)
		"yeongdan":
			var tier: String = str(l.item.get("tier", "low"))
			player.yeongdan[tier] = int(player.yeongdan.get(tier, 0)) + l.amount
			_push_ev("yd", l.amount)
			if sleep_mode:
				sleep_yd += l.amount
			if in_dungeon():
				dungeon_yd += l.amount
			Sfx.play("potion", -6.0, 1.35)
			if hud != null:
				hud.toast("%s +%d — 상단 [영단]에서 개봉!" % [GameData.YEONGDAN_NAMES[tier], l.amount], GameData.YEONGDAN_COLORS[tier])
		"gear":
			give_gear(l.item)
		"talisman":
			give_talisman(l.item)

func give_gear(item: Dictionary, silent: bool = false) -> void:
	if item.is_empty():
		return
	GameData.normalize_gear(item)
	var codex_new9: bool = player.register_gear_codex(item)
	if player.gear_inv.size() >= 40:
		player.gold += int(item.get("price", 10))
		if hud != null and not silent:
			hud.toast("가방이 가득 차 [%s] %s 자동 판매 (+%s 엽전)" % [GameData.RARITY_NAMES[int(item["rarity"])], item["name"], Ui.fmt(int(item.get("price", 10)))])
		Sfx.play("coin", -4.0)
		return
	player.gear_inv.append(GameData.normalize_gear(item))
	var better: bool = _gear_is_upgrade(item)
	if hud != null and not silent:
		var txt: String = "획득: [%s] %s" % [GameData.RARITY_NAMES[int(item["rarity"])], item["name"]]
		if better:
			txt += "  ▲전투력 상승!"
			hud.bag_pulse = 1.0
		hud.toast(txt, GameData.RARITY_COLORS[int(item["rarity"])])
	Sfx.play("click", -5.0, 1.3)
	if codex_new9:
		var r9: int = clampi(int(item.get("rarity", 0)), 0, GameData.MYTH_RARITY)
		if GameData.gear_codex_rarity_complete(r9, player.gear_codex):
			var row9: Dictionary = GameData.GEAR_CODEX_TIERS[r9]
			if hud != null and not silent:
				hud.toast("장비 도감 [%s] 6부위 세트 완성! 영구 보너스: %s" % [str(row9["name"]), GameData.bonus_lines(row9["bonus"])], Ui.GOLD)
			Sfx.play("levelup", -6.0, 1.2)
		player.recalc()
		check_titles()

func give_talisman(item: Dictionary, silent: bool = false) -> void:
	if player.talismans.size() >= 40:
		player.gold += int(item.get("price", 10))
		if hud != null and not silent:
			hud.toast("부적 주머니가 가득 차 %s 자동 판매 (+%s 엽전)" % [item["name"], Ui.fmt(int(item.get("price", 10)))])
		Sfx.play("coin", -4.0)
		return
	player.talismans.append(item)
	if hud != null and not silent:
		hud.toast("부적 획득: %s" % item["name"], GameData.RARITY_COLORS[int(item["rarity"])])
		hud.bag_pulse = 1.0
	Sfx.play("talisman", -3.0, 1.2)

func _gear_is_upgrade(item: Dictionary) -> bool:
	var slot: String = item["slot"]
	var cur = player.equipped.get(slot, null)
	var cur_p: float = GameData.gear_power(cur) if cur != null else 0.0
	return GameData.gear_power(item) > cur_p

func unlock_skill(id: String, silent: bool = false) -> bool:
	if not GameData.SKILLS.has(id) or player.unlocked.has(id):
		return false
	player.unlocked.append(id)
	if hud != null and not silent:
		hud.toast("새 도술 습득! [%s] — 메뉴에서 스킬 덱에 장착하세요" % GameData.SKILLS[id]["name"], Ui.GOLD)
		hud.bag_pulse = 1.0
	Sfx.play("levelup", -8.0, 1.3)
	check_titles()
	return true

func give_codex_shard(kind: String = "") -> String:
	if kind == "" or not GameData.CODEX_ORDER.has(kind):
		var pool: Array = []
		for k in GameData.CODEX_ORDER:
			if int(player.codex.get(k, 0)) < GameData.CODEX_MAX:
				pool.append(k)
		if pool.is_empty():
			return ""
		kind = pool[randi() % pool.size()]
	if int(player.codex.get(kind, 0)) >= GameData.CODEX_MAX:
		return ""
	var was9: int = int(player.codex.get(kind, 0))
	player.codex[kind] = was9 + 1
	player.recalc()
	if hud != null:
		hud.toast("화첩 조각 획득: [%s] %d/%d — 영구 능력치 상승!" % [GameData.MONSTERS[kind]["name"], int(player.codex[kind]), GameData.CODEX_MAX], Ui.GOLD)
	if int(player.codex[kind]) == GameData.CODEX_MAX and was9 < GameData.CODEX_MAX:
		_announce_codex_set(kind)
	_quest_sync_codex()
	return kind

func _codex_on_kill(m: Monster) -> void:
	var k: String = m.kind
	if not GameData.CODEX_ORDER.has(k):
		return
	player.codex_kills[k] = int(player.codex_kills.get(k, 0)) + 1
	var kills: int = int(player.codex_kills[k])
	var want := 0
	if k == "boss":
		want = mini(GameData.CODEX_MAX, kills)
	else:
		for thr in [1, 3, 6]:
			if kills >= thr:
				want += 1
	var cur: int = int(player.codex.get(k, 0))
	if want > cur:
		player.codex[k] = want
		player.recalc()
		if hud != null:
			hud.toast("화첩 등록: [%s] %d/%d — 영구 능력치 상승!" % [GameData.MONSTERS[k]["name"], want, GameData.CODEX_MAX], Ui.GOLD)
		fx.ring(m.pos, 1.6, Color(1.0, 0.85, 0.45), 0.6, 0.2, 2.2)
		if want >= GameData.CODEX_MAX and cur < GameData.CODEX_MAX:
			_announce_codex_set(k)
		_quest_sync_codex()

# ---------------- 장비 / 부적 장착 ----------------

func equip_gear_from_inv(index: int) -> bool:
	if index < 0 or index >= player.gear_inv.size():
		return false
	var it: Dictionary = player.gear_inv[index]
	var slot: String = str(it["slot"])
	var old = player.equipped.get(slot, null)
	player.equipped[slot] = it
	player.gear_inv.remove_at(index)
	if old != null:
		player.gear_inv.append(old)
	player.recalc()
	Sfx.play("click", -2.0, 1.1)
	if hud != null:
		hud.toast("[%s] %s 장착!" % [GameData.RARITY_NAMES[int(it["rarity"])], it["name"]], GameData.RARITY_COLORS[int(it["rarity"])])
	save_game()
	return true

func unequip_gear(slot: String) -> void:
	var old = player.equipped.get(slot, null)
	if old == null:
		return
	if player.gear_inv.size() >= 40:
		if hud != null:
			hud.toast("가방이 가득 차 해제할 수 없습니다")
		return
	player.equipped[slot] = null
	player.gear_inv.append(old)
	player.recalc()
	Sfx.play("click", -2.0, 0.9)
	save_game()

func equip_talisman_from_inv(index: int, slot: int = -1) -> bool:
	if index < 0 or index >= player.talismans.size():
		return false
	if slot < 0:
		for i in GameData.TAL_SLOTS:
			if player.tal_eq[i] == null:
				slot = i
				break
	if slot < 0:
		slot = 0
	var it: Dictionary = player.talismans[index]
	var old = player.tal_eq[slot]
	player.tal_eq[slot] = it
	player.talismans.remove_at(index)
	if old != null:
		player.talismans.append(old)
	player.recalc()
	Sfx.play("talisman", -3.0, 1.15)
	if hud != null:
		hud.toast("부적 장착: %s (%d번 슬롯)" % [it["name"], slot + 1], GameData.TAL_SETS[str(it["set"])]["color"])
	save_game()
	return true

func unequip_talisman(i: int) -> void:
	if i < 0 or i >= GameData.TAL_SLOTS:
		return
	var old = player.tal_eq[i]
	if old == null:
		return
	if player.talismans.size() >= 40:
		if hud != null:
			hud.toast("부적 주머니가 가득 차 해제할 수 없습니다")
		return
	player.tal_eq[i] = null
	player.talismans.append(old)
	player.recalc()
	Sfx.play("click", -2.0, 0.9)
	save_game()

## 최적 장착: 부위별 최고 전투력 장비 + 세트를 고려한 최고 점수 부적 5장을 한 번에 장착
func optimize_equip() -> int:
	var n := 0
	for slot in GameData.GEAR_SLOTS:
		var cur = player.equipped.get(slot, null)
		var best_p: float = GameData.gear_power(cur)
		var best_i := -1
		for i in player.gear_inv.size():
			var it: Dictionary = player.gear_inv[i]
			if str(it["slot"]) != slot:
				continue
			if GameData.gear_power(it) > best_p + 0.5:
				best_p = GameData.gear_power(it)
				best_i = i
		if best_i >= 0:
			equip_gear_from_inv(best_i)
			n += 1
	# 부적: 현재 장착 수를 세트 카운트로 두고, 후보 중 세트 완성 보너스가 큰 순서로 교체
	var changed := true
	var guard := 0
	while changed and guard < 12:
		changed = false
		guard += 1
		var counts := {}
		for i in GameData.TAL_SLOTS:
			if player.tal_eq[i] != null:
				var sid: String = str(player.tal_eq[i]["set"])
				counts[sid] = int(counts.get(sid, 0)) + 1
		var worst_i := 0
		var worst_v := 1e9
		for i in GameData.TAL_SLOTS:
			var v: float = GameData.talisman_power(player.tal_eq[i])
			if v < worst_v:
				worst_v = v
				worst_i = i
		var best_c := -1
		var best_v := worst_v + 0.5
		var best_bonus := 0.0
		for i in player.talismans.size():
			var it2: Dictionary = player.talismans[i]
			var sid2: String = str(it2["set"])
			var c_now: int = int(counts.get(sid2, 0))
			var bonus := 0.0
			if c_now == 1:
				bonus += 60.0
			if c_now == 2:
				bonus += 140.0
			var v2: float = GameData.talisman_power(it2) + bonus
			if v2 > best_v or (v2 > best_v - 0.5 and bonus > best_bonus):
				best_v = v2
				best_c = i
				best_bonus = bonus
		if best_c >= 0:
			var old_eq = player.tal_eq[worst_i]
			player.tal_eq[worst_i] = player.talismans[best_c]
			player.talismans.remove_at(best_c)
			if old_eq != null:
				player.talismans.append(old_eq)
			changed = true
			n += 1
	player.recalc()
	Sfx.play("click", -2.0, 1.15)
	if hud != null:
		if n > 0:
			hud.toast("최적 장착 완료 — %d개 슬롯을 더 강한 장비/부적으로 교체했습니다" % n, Ui.GOLD)
		else:
			hud.toast("이미 최고 전투력 장비·부적을 장착 중입니다")
	save_game()
	return n

func sell_all_extra() -> int:
	var total := 0
	for it in player.gear_inv:
		total += int(it.get("price", 0))
	for it in player.talismans:
		total += int(it.get("price", 0))
	player.gear_inv.clear()
	player.talismans.clear()
	player.gold += total
	if total > 0:
		Sfx.play("coin", 0.0)
		if hud != null:
			hud.toast("미장착 장비·부적을 모두 판매했습니다 (+%s 엽전)" % Ui.fmt(total), Ui.GOLD)
	else:
		if hud != null:
			hud.toast("판매할 장비·부적이 없습니다")
	save_game()
	return total

func on_level_up(_ups: int) -> void:
	var pos: Vector2 = player.pos
	fx.ring(pos, 1.4, Ui.GOLD, 0.8, 0.22, 2.8)
	fx.glow(pos, 2.6, Color(1.0, 0.85, 0.4), 0.7)
	fx.pillar(pos, 1.0, Color(1.0, 0.85, 0.45), 0.6, 5.0)
	fx.popup(pos + Vector2(0, -4.2), "LEVEL UP!  Lv.%d" % player.level, Ui.GOLD, 40, true)
	Sfx.play("levelup", 0.0)
	add_shake(0.5)
	if hud != null:
		hud.toast("레벨 업! Lv.%d — 스탯 상승 및 체력·마나 완전 회복" % player.level, Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.9, 0.5, 0.35), 0.3)

# =====================================================================
#  v0.9.0 — 칭호(업적) 시스템 · 화첩/장비 도감 세트 보너스
# =====================================================================

func chests_opened_total() -> int:
	var n := 0
	for z in GameData.ZONE_ORDER:
		for v in chests_state.get(z, [0, 0, 0]):
			if int(v) == 1:
				n += 1
	return n

func mythic_gear_owned_count() -> int:
	var n := 0
	for sl in GameData.GEAR_SLOTS:
		var it = player.equipped.get(sl, null)
		if it is Dictionary and not (it as Dictionary).is_empty() and int(it.get("rarity", 0)) >= GameData.MYTH_RARITY:
			n += 1
	for it2 in player.gear_inv:
		if it2 is Dictionary and int(it2.get("rarity", 0)) >= GameData.MYTH_RARITY:
			n += 1
	return n

func _title_cur(tid: String) -> int:
	var d: Dictionary = GameData.TITLES.get(tid, {})
	if d.is_empty():
		return 0
	match str(d.get("cond", "")):
		"level":
			return player.level
		"kills":
			return player.kills
		"combo":
			return player.best_combo
		"arena_clear":
			return int(player.arena_clears.get(str(d.get("target", "")), 0))
		"arena_best":
			return int(player.arena_best.get(str(d.get("target", "")), 0))
		"mythic":
			return mythic_gear_owned_count()
		"chests":
			return chests_opened_total()
		"boss_kills":
			return player.boss_kills
		"zone_clear":
			return int(player.zone_clear.get(str(d.get("target", "")), 0))
		"skills":
			return player.unlocked.size()
	return 0

func title_progress(tid: String) -> Dictionary:
	var d: Dictionary = GameData.TITLES.get(tid, {})
	if d.is_empty():
		return {"cur": 0, "need": 1, "done": false, "owned": false}
	var need: int = maxi(1, int(d.get("need", 1)))
	var cur: int = _title_cur(tid)
	return {"cur": cur, "need": need, "done": cur >= need, "owned": int(player.titles_owned.get(tid, 0)) == 1}

func owned_title_count() -> int:
	var n := 0
	for tid in GameData.TITLE_ORDER:
		if int(player.titles_owned.get(tid, 0)) == 1:
			n += 1
	return n

## 조건을 달성한 칭호를 해금한다 (보유만으로 영구 스탯 적용 · 첫 칭호는 자동 장착)
func check_titles(silent: bool = false) -> Array:
	var newly: Array = []
	for tid in GameData.TITLE_ORDER:
		if int(player.titles_owned.get(tid, 0)) == 1:
			continue
		var tp: Dictionary = title_progress(tid)
		if bool(tp["done"]):
			player.titles_owned[tid] = 1
			newly.append(tid)
	if newly.is_empty():
		return newly
	if player.title_eq == "":
		player.title_eq = str(newly[newly.size() - 1])
	player.refresh_title_label()
	player.recalc()
	if not silent and hud != null:
		var first: Dictionary = GameData.TITLES[str(newly[0])]
		hud.banner("칭호 획득 — [%s]" % str(first["name"]), "%s · 보유만으로 영구 보너스 적용!" % str(first["desc"]), first["color"])
		for tid2 in newly:
			var d2: Dictionary = GameData.TITLES[str(tid2)]
			hud.toast("칭호 [%s] 획득! 영구 보너스: %s" % [str(d2["name"]), GameData.bonus_lines(d2["bonus"])], d2["color"])
		Sfx.play("levelup", -4.0, 1.25)
	save_game()
	return newly

func equip_title(tid: String) -> bool:
	if tid != "" and int(player.titles_owned.get(tid, 0)) != 1:
		if hud != null:
			hud.toast("아직 획득하지 않은 칭호입니다 — 조건을 달성하면 자동 획득됩니다", Ui.TEXT_DIM)
		Sfx.play("click", -8.0)
		return false
	if player.title_eq == tid:
		player.title_eq = ""
	else:
		player.title_eq = tid
	player.refresh_title_label()
	player.recalc()
	if hud != null:
		if player.title_eq == "":
			hud.toast("칭호 장착 해제", Ui.TEXT_DIM)
		else:
			var d: Dictionary = GameData.TITLES[player.title_eq]
			hud.toast("칭호 장착: [%s] — 캐릭터 이름 위에 표시됩니다 (보유 보너스는 항상 적용)" % str(d["name"]), d["color"])
	Sfx.play("click", -3.0, 1.15)
	save_game()
	return true

func _announce_codex_set(kind: String) -> void:
	for z in GameData.CODEX_ZONE_SETS.keys():
		var arr: Array = GameData.CODEX_ZONE_SETS[z]
		if not arr.has(kind):
			continue
		if GameData.codex_zone_set_complete(str(z), player.codex) and GameData.CODEX_SET_BONUS.has(str(z)):
			var sb: Dictionary = GameData.CODEX_SET_BONUS[str(z)]
			if hud != null:
				hud.toast("화첩 세트 완성! [%s] — 영구 보너스: %s" % [str(sb["name"]), GameData.bonus_lines(sb["bonus"])], Ui.GOLD)
			fx.ring(player.pos, 1.4, Ui.GOLD, 0.7, 0.24, 3.0)
			Sfx.play("levelup", -5.0, 1.2)

func on_player_died() -> void:
	Sfx.play("death", 0.0, 0.7)
	add_shake(1.0)
	if hud != null:
		hud.toast("쓰러졌습니다... 잠시 후 구역 입구에서 다시 일어납니다")
		hud.damage_vignette()

# =====================================================================
#  보물상자 / 포탈 / NPC
# =====================================================================

func open_chest(idx: int) -> bool:
	var target: Dictionary = {}
	for c in chests:
		if int(c["idx"]) == idx:
			target = c
			break
	if target.is_empty() or target["opened"]:
		return false
	target["opened"] = true
	chests_state[zone_id][idx] = 1
	target["sprite"].modulate = Color(0.45, 0.45, 0.5, 0.55)
	var cp: Vector2 = target["pos"]
	fx.ring(cp, 0.8, Color(1.0, 0.86, 0.45), 0.6, 0.24, 2.6)
	fx.glow(cp, 2.6, Color(1.0, 0.82, 0.4), 0.6)
	fx.pillar(cp, 0.7, Color(1.0, 0.85, 0.45), 0.55, 4.0)
	fx.sparks(cp, Color(1.0, 0.88, 0.5), 18, 5.5, 0.24, true)
	fx.popup(cp + Vector2(0, -2.4), "보물상자 발견!", Color(1.0, 0.86, 0.45), 30, true)
	Sfx.play("chest", 0.0)
	add_shake(0.35)
	var reward: Dictionary = target["reward"]
	var parts: Array = []
	if int(reward.get("gold", 0)) > 0:
		player.gold += int(reward["gold"])
		parts.append("+%s 엽전" % Ui.fmt(int(reward["gold"])))
	if int(reward.get("hp_pot", 0)) > 0:
		player.hp_pot += int(reward["hp_pot"])
		parts.append("체력 물약 %d개" % int(reward["hp_pot"]))
	if int(reward.get("mp_pot", 0)) > 0:
		player.mp_pot += int(reward["mp_pot"])
		parts.append("마나 물약 %d개" % int(reward["mp_pot"]))
	if reward.has("skill"):
		var sk := str(reward["skill"])
		if unlock_skill(sk, true):
			parts.append("새 도술 [%s]" % GameData.skill_name(sk))
		else:
			player.gold += 80
			parts.append("+80 엽전")
	if reward.has("outfit"):
		var of := str(reward["outfit"])
		if not player.outfits_owned.has(of):
			player.outfits_owned.append(of)
			player.outfit = of
			player.recalc()
		parts.append("외형 [%s]" % GameData.OUTFITS[of]["name"])
	if reward.has("mount"):
		var mt := str(reward["mount"])
		if not player.mounts_owned.has(mt):
			player.mounts_owned.append(mt)
			player.mount = mt
			player.recalc()
		parts.append("탈것 [%s]" % GameData.MOUNTS[mt]["name"])
	if reward.has("talisman"):
		var tal: Dictionary = GameData.make_talisman(str(reward["talisman"]), 2, maxi(player.level, 4))
		give_talisman(tal)
		parts.append("부적 [%s]" % tal["name"])
	if int(reward.get("codex", 0)) > 0:
		for k in int(reward["codex"]):
			var got_k: String = give_codex_shard("")
			if got_k != "":
				parts.append("화첩 조각 [%s]" % GameData.MONSTERS[got_k]["name"])
	if int(reward.get("stones", 0)) > 0:
		player.stones += int(reward["stones"])
		parts.append("강화석 %d" % int(reward["stones"]))
	if int(reward.get("break", 0)) > 0:
		player.break_stones += int(reward["break"])
		parts.append("돌파석 %d" % int(reward["break"]))
	if int(reward.get("gi", 0)) > 0:
		player.gi_stones += int(reward["gi"])
		parts.append("기운석 %d" % int(reward["gi"]))
	if str(reward.get("yeongdan", "")) != "":
		var yt: String = str(reward["yeongdan"])
		player.yeongdan[yt] = int(player.yeongdan.get(yt, 0)) + 1
		parts.append("%s 1" % GameData.YEONGDAN_NAMES[yt])
	if hud != null:
		hud.toast("보물상자 개봉!  " + " · ".join(parts), Ui.GOLD)
		hud.bag_pulse = 1.0
	if guide_chest != Vector2.INF and cp.distance_to(guide_chest) < 0.5:
		guide_chest = Vector2.INF
		quest_guide_kind = ""
		if quest_auto_tap:
			quest_auto_tap = false
			auto_hunt = false
			player.auto_move = Vector2.ZERO
	_quest_on_chest()
	_check_zone_clear()
	check_titles()
	save_game()
	return true

## 구역 숨은 보물상자 3/3 달성 → 영구 보상 지급
func _check_zone_clear() -> bool:
	var st: Array = chests_state.get(zone_id, [0, 0, 0])
	var all_open := true
	for v in st:
		if int(v) == 0:
			all_open = false
	if not all_open:
		return false
	if int(player.zone_clear.get(zone_id, 0)) == 1:
		return false
	player.zone_clear[zone_id] = 1
	player.recalc()
	var zb: Dictionary = GameData.ZONE_CLEAR_BONUS[zone_id]
	var zname: String = str(GameData.ZONES[zone_id]["name"])
	fx.ring(player.pos, 1.6, Ui.GOLD, 0.8, 0.24, 3.2)
	fx.glow(player.pos, 3.4, Color(1.0, 0.84, 0.42), 0.8)
	fx.pillar(player.pos, 1.3, Color(1.0, 0.85, 0.45), 0.7, 6.0)
	fx.popup(player.pos + Vector2(0, -4.4), "구역 올클리어!", Ui.GOLD, 38, true)
	if hud != null:
		hud.banner("구역 올클리어!", "%s — 영구 보상: %s" % [zname, str(zb["desc"])], Ui.GOLD)
		hud.toast("◆ %s ◆ 보물상자 3/3 달성! [%s] 영구 보상: %s" % [zname, str(zb["name"]), str(zb["desc"])], Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.86, 0.45, 0.35), 0.35)
	Sfx.play("levelup", -1.0)
	Sfx.play("chest", -2.0, 1.2)
	return true

func near_context() -> Dictionary:
	if player.dead:
		return {}
	if portal_pos != Vector2.ZERO and player.pos.distance_to(portal_pos) < 1.9:
		return {"kind": "portal", "text": "포탈 이동 → %s" % str(GameData.ZONES[portal_to]["name"]), "zone": portal_to}
	for n in npcs:
		if player.pos.distance_to(n["pos"]) < 2.5:
			var nid: String = str(n["id"])
			return {"kind": nid, "text": "[대화] %s" % str(n["name"]), "npc": nid, "name": str(n["name"])}
	return {}

func context_tapped() -> void:
	var ctx: Dictionary = near_context()
	if ctx.is_empty():
		return
	var ck: String = str(ctx["kind"])
	if ck == "portal":
		travel_to_zone(str(ctx["zone"]))
		return
	var nid2: String = str(ctx.get("npc", ""))
	var nd: Dictionary = GameData.NPCS.get(nid2, {})
	if nd.is_empty():
		return
	Sfx.play("click", -3.0)
	match str(nd.get("action", "tab")):
		"shop":
			if game != null:
				game.open_shop(int(nd.get("shop_mode", 0)))
			if hud != null:
				hud.toast("%s — %s" % [str(nd["name"]), str(nd.get("role", ""))], Ui.GOLD)
		"roadmap":
			if game != null:
				game.open_menu(int(nd.get("tab", 11)))
			if hud != null:
				hud.banner("성장 로드맵", "%s — %s" % [str(nd["name"]), str(nd.get("role", ""))], Ui.GOLD)
		_:
			if game != null:
				game.open_menu(int(nd.get("tab", 0)))
			if hud != null:
				hud.toast("%s — %s" % [str(nd["name"]), str(nd.get("role", ""))], Ui.GOLD)

# =====================================================================
#  가이드 퀘스트
# =====================================================================

func quest_def() -> Dictionary:
	return GameData.QUESTS[clampi(quest_idx, 0, GameData.QUESTS.size() - 1)]

func quest_is_done() -> bool:
	return quest_prog >= int(quest_def()["need"])

func _quest_completed_notify() -> void:
	var q: Dictionary = quest_def()
	if hud != null:
		hud.toast("퀘스트 목표 달성! [%s] — 퀘스트 패널을 탭해 보상을 받으세요" % q["title"], Ui.GOLD)
		hud.quest_done_pulse = 1.0
	Sfx.play("click", -2.0, 1.4)

func _quest_sync_codex() -> void:
	var q: Dictionary = quest_def()
	if q["type"] == "codex" and not quest_is_done():
		quest_prog = mini(int(q["need"]), GameData.codex_total_shards(player.codex))
		if quest_is_done():
			_quest_completed_notify()

func _quest_on_kill(m: Monster) -> void:
	var q: Dictionary = quest_def()
	if q["type"] != "kill" or quest_is_done():
		return
	var tgt: String = str(q["target"])
	if tgt != "*" and tgt != m.kind:
		return
	quest_prog = mini(int(q["need"]), quest_prog + 1)
	if quest_is_done():
		_quest_completed_notify()

func _quest_on_chest() -> void:
	var q: Dictionary = quest_def()
	if q["type"] == "chest" and not quest_is_done():
		quest_prog = mini(int(q["need"]), quest_prog + 1)
		if quest_is_done():
			_quest_completed_notify()
	elif q["type"] == "codex":
		_quest_sync_codex()

func _quest_on_ult() -> void:
	var q: Dictionary = quest_def()
	if q["type"] == "ult" and not quest_is_done():
		quest_prog = mini(int(q["need"]), quest_prog + 1)
		if quest_is_done():
			_quest_completed_notify()

func claim_quest_reward() -> bool:
	if not quest_is_done():
		return false
	var q: Dictionary = quest_def()
	var lvl_now: int = player.level
	var parts: Array = []
	var gold_amt: int = int(q.get("gold", 0))
	if gold_amt > 0:
		player.gold += gold_amt
		parts.append("%s 엽전" % Ui.fmt(gold_amt))
	if int(q.get("hp_pot", 0)) > 0:
		player.hp_pot += int(q["hp_pot"])
		parts.append("체력 물약 %d개" % int(q["hp_pot"]))
	if int(q.get("mp_pot", 0)) > 0:
		player.mp_pot += int(q["mp_pot"])
		parts.append("마나 물약 %d개" % int(q["mp_pot"]))
	if int(q.get("stones", 0)) > 0:
		player.stones += int(q["stones"])
		parts.append("강화석 %d" % int(q["stones"]))
	if int(q.get("break", 0)) > 0:
		player.break_stones += int(q["break"])
		parts.append("돌파석 %d" % int(q["break"]))
	if str(q.get("yd", "")) != "" and GameData.YEONGDAN_ORDER.has(str(q["yd"])):
		var qyd: String = str(q["yd"])
		player.yeongdan[qyd] = int(player.yeongdan.get(qyd, 0)) + 1
		parts.append("%s 1" % GameData.YEONGDAN_NAMES[qyd])
	for it_def in q.get("items", []):
		var ilvl: int = maxi(int(it_def.get("ilvl", 1)), lvl_now)
		var item: Dictionary = GameData.make_gear(str(it_def["slot"]), int(it_def["rarity"]), ilvl)
		give_gear(item)
		parts.append("[%s] %s" % [GameData.RARITY_NAMES[int(item["rarity"])], item["name"]])
		if hud != null:
			hud.bag_pulse = 1.0
	if q.has("talisman"):
		var tal: Dictionary = GameData.make_talisman(str(q["talisman"]), 1, lvl_now + 1)
		give_talisman(tal)
		parts.append(tal["name"])
	if str(q.get("skill", "")) != "":
		var sk := str(q["skill"])
		if unlock_skill(sk, true):
			parts.append("새 도술 [%s]" % GameData.skill_name(sk))
	var exp_amt: int = int(q.get("exp", 0))
	if exp_amt > 0:
		parts.append("EXP %d" % exp_amt)
		player.gain_exp(float(exp_amt))
	var claimed_title: String = str(q["title"])
	if bool(q.get("repeat", false)):
		quest_prog = 0
	else:
		quest_idx = mini(quest_idx + 1, GameData.QUESTS.size() - 1)
		quest_prog = 0
	quest_guide_kind = ""
	guide_chest = Vector2.INF
	if quest_auto_tap:
		quest_auto_tap = false
		if auto_hunt:
			auto_hunt = false
	player.auto_move = Vector2.ZERO
	_set_target(null)
	# 다음 퀘스트가 이미 달성 조건이면 즉시 반영 (도감 등)
	if str(quest_def()["type"]) == "codex":
		quest_prog = mini(int(quest_def()["need"]), GameData.codex_total_shards(player.codex))
	if hud != null:
		hud.toast("퀘스트 보상 수령! [%s]  →  %s" % [claimed_title, " · ".join(parts)], Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.85, 0.45, 0.22), 0.3)
	Sfx.play("coin", -1.0)
	Sfx.play("levelup", -8.0, 1.2)
	save_game()
	return true

func quest_panel_tapped() -> void:
	if quest_is_done():
		claim_quest_reward()
		return
	var q: Dictionary = quest_def()
	match str(q["type"]):
		"ult":
			if hud != null:
				hud.toast("우측의 각성비기(궁극기) 버튼을 눌러 [천화폭렬]을 발동하세요!", Ui.GOLD)
				hud.ult_pulse = 1.0
				hud.auto_pulse = 0.0
			Sfx.play("click", -2.0, 1.15)
		"chest":
			_start_chest_guide()
		_:
			var z: String = str(q.get("zone", ""))
			if z != "" and z != zone_id:
				travel_to_zone(z)
			quest_guide_kind = str(q["target"]) if str(q["type"]) == "kill" else "*"
			if quest_guide_kind == "boss" and not boss_alive and GameData.ZONES[zone_id].has("boss_kind"):
				_spawn_boss()
			auto_hunt = true
			quest_auto_tap = true
			auto_target = null
			auto_think = 0.0
			auto_roam_t = 0.0
			auto_stuck_t = 0.0
			if hud != null:
				hud.auto_pulse = 1.0
				hud.toast("[%s] 길잡이 시작 — %s (AUTO)" % [q["title"], str(q["desc"])], Ui.GOLD)
			Sfx.play("click", -2.0, 1.15)

func _start_chest_guide() -> void:
	# 현재 구역에 닫힌 상자가 있으면 그곳으로, 없으면 상자가 남은 구역으로 이동
	var target_pos := Vector2.INF
	var search_zones: Array = [zone_id]
	for z in GameData.ZONE_ORDER:
		if z != zone_id:
			search_zones.append(z)
	for z in search_zones:
		var st: Array = chests_state[z]
		var has_closed := false
		for v in st:
			if int(v) == 0:
				has_closed = true
		if not has_closed:
			continue
		if z != zone_id:
			travel_to_zone(z)
		var best := Vector2.INF
		var bd := 1e9
		for c in chests:
			if not c["opened"]:
				var d: float = c["pos"].distance_to(player.pos)
				if d < bd:
					bd = d
					best = c["pos"]
		target_pos = best
		break
	if target_pos == Vector2.INF:
		if hud != null:
			hud.toast("열 수 있는 보물상자가 없습니다")
		return
	guide_chest = target_pos
	auto_hunt = true
	quest_auto_tap = true
	quest_guide_kind = ""
	if hud != null:
		hud.auto_pulse = 1.0
		hud.toast("[숨은 보물상자] 길잡이 시작 — 가장 가까운 상자로 자동 이동합니다", Ui.GOLD)
	Sfx.play("click", -2.0, 1.15)

# =====================================================================
#  v0.3.0 — 비경(화염의 비경 · 영단의 소굴 · 수련의 탑)
# =====================================================================

func in_dungeon() -> bool:
	return dungeon_id != "" and GameData.DUNGEONS.has(dungeon_id)

func dungeon_def() -> Dictionary:
	return GameData.DUNGEONS.get(dungeon_id, {})

func dungeon_record(did: String) -> int:
	if did == "tower":
		return maxi(player.tower_best, int(player.dungeon_best.get("tower", 0)))
	return int(player.dungeon_best.get(did, 0))

func arena_record(did: String) -> int:
	return int(player.arena_best.get(did, 0))

func _load_dungeon_stage(did: String) -> void:
	_clear_stage_nodes()
	_make_env()
	stage = Node3D.new()
	add_child(stage)
	var dd: Dictionary = GameData.DUNGEONS[did]
	_build_ground(dd)
	_build_backdrop(dd)
	match did:
		"flame": _build_altar()
		"den": _build_bamboo()
		"tower": _build_fog()
		"arena_defense": _build_battlefield_defense()
		"arena_relic": _build_battlefield_relic()
		"arena_trial": _build_battlefield_trial()
		"arena_garden": _build_battlefield_garden()
	if bool(dd.get("arena", false)):
		cam_rig.position = Vector3(player.pos.x, 0.0, player.pos.y)
		return
	# 중앙 표식 링
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.2
	tm.outer_radius = 2.4
	tm.rings = 40
	tm.ring_segments = 6
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ac: Color = dd["accent"]
	rm.albedo_color = Color(ac.r, ac.g, ac.b, 0.5)
	ring.material_override = rm
	ring.position = Vector3(0, 0.06, 0)
	stage.add_child(ring)
	cam_rig.position = Vector3(player.pos.x, 0.0, player.pos.y)

func enter_dungeon(did: String, stage: int = -1) -> bool:
	if not GameData.DUNGEONS.has(did):
		return false
	if in_dungeon():
		if hud != null:
			hud.toast("이미 비경·전장에 입장해 있습니다 — 먼저 나가주세요")
		return false
	if player.dead:
		return false
	field_pos = player.pos
	field_auto = auto_hunt
	dungeon_id = did
	var dd: Dictionary = GameData.DUNGEONS[did]
	dungeon_floor = 0
	dungeon_wave = 0
	dungeon_cleared = 0
	dungeon_kills = 0
	dungeon_yd = 0
	dungeon_time = float(dd.get("time", 0.0))
	dungeon_phase = "rest"
	dungeon_rest = 1.0
	dungeon_spawn_t = 0.2
	guide_chest = Vector2.INF
	quest_guide_kind = ""
	quest_auto_tap = false
	player.pos = Vector2(0.0, 4.4)
	if did == "arena_relic":
		player.pos = Vector2(-9.4, 4.4)
	elif did == "arena_defense":
		player.pos = Vector2(0.0, 3.2)
	elif did == "arena_trial":
		player.pos = Vector2(0.0, 4.2)
	elif did == "arena_garden":
		player.pos = Vector2(0.0, 3.8)
	player.move_input = Vector2.ZERO
	player.auto_move = Vector2.ZERO
	player.vel = Vector2.ZERO
	player.hp = maxf(player.hp, player.max_hp * 0.5)
	if player.hp <= 1.0:
		player.hp = player.max_hp * 0.6
	auto_hunt = true
	auto_target = null
	auto_roam_t = 0.0
	_load_dungeon_stage(did)
	if did == "arena_defense":
		arena_defense_stage = clampi(stage if stage > 0 else GameData.recommended_defense_stage(player.power()), 1, GameData.ARENA_DEFENSE_MAX_STAGE)
	if bool(dd.get("arena", false)):
		_start_arena(did)
	# v0.6.0 — 가호 패시브(봉황): 비경·문파전 시작 시 궁극 게이지 충전
	if in_dungeon() and player.guardian_arena_gauge > 0.0:
		player.add_ult_gauge(player.guardian_arena_gauge)
	update_bgm()
	if hud != null:
		hud.banner(str(dd["name"]), str(dd["sub"]), dd["accent"])
		hud.toast("◆ %s 입장 ◆ %s" % [str(dd["name"]), str(dd["desc"])], dd["accent"])
		hud.auto_pulse = 1.0
	Sfx.play("portal", -1.0, 1.1)
	fx.ring(player.pos, 1.4, dd["accent"], 0.6, 0.2, 2.4)
	return true

## 문파 전장 입장 (결계지 수호전[1~10단계] · 유물 쟁탈전 · 요신 토벌령)
func enter_arena(did: String, stage: int = -1) -> bool:
	if not GameData.ARENA_ORDER.has(did):
		return false
	return enter_dungeon(did, stage)

func exit_dungeon(_abandoned: bool = true) -> void:
	if not in_dungeon():
		return
	var was_id := dungeon_id
	var dd: Dictionary = GameData.DUNGEONS[was_id]
	_reset_arena_state()
	dungeon_id = ""
	dungeon_phase = "rest"
	boss_alive = false
	boss = null
	boss_cd = 0.0
	player.move_input = Vector2.ZERO
	player.auto_move = Vector2.ZERO
	player.vel = Vector2.ZERO
	if player.dead:
		player.dead = false
		player.dead_t = 0.0
		player.hp = player.max_hp * 0.6
		player.mp = player.max_mp * 0.5
	player.pos = field_pos
	load_zone(zone_id)
	player.invuln = maxf(player.invuln, 1.5)
	player.recalc()
	auto_hunt = field_auto
	auto_target = null
	if hud != null:
		hud.toast("◆ %s에서 나왔습니다 ◆" % str(dd["name"]), Ui.GOLD)
	fx.ring(player.pos, 1.2, Color(0.6, 0.9, 1.0), 0.5, 0.2, 2.4)
	save_game()

## v0.5.0 — 사냥터 Lv.1~99 스케일에 맞춰 비경·전장 스폰 레벨을 기존 곡선과 동일한 난이도로 보정
func _legacy_curve_level(raw_level: int) -> int:
	var old_atk: float = 1.0 + 0.10 * float(maxi(0, raw_level - 1))
	var lv: int = maxi(1, raw_level)
	while lv > 1 and GameData.monster_atk_mult(lv) > old_atk:
		lv -= 1
	return lv

func _spawn_dungeon_monster(kind: String, pos: Vector2, level: int, hp_bonus: float = 1.0) -> Monster:
	var m := Monster.new()
	m.setup(self, kind, _legacy_curve_level(maxi(1, level)), pos, hp_bonus)
	add_child(m)
	monsters.append(m)
	return m

func _dungeon_alive_count() -> int:
	var n := 0
	for m in monsters:
		if is_instance_valid(m) and m.alive:
			n += 1
	return n

func dungeon_boss() -> Monster:
	for m in monsters:
		if is_instance_valid(m) and m.alive and m.is_boss:
			return m
	return null

func _dungeon_ring_pos(i: int, total: int, radius: float = 4.6) -> Vector2:
	var a := TAU * float(i) / float(maxi(1, total)) + randf_range(-0.25, 0.25)
	var r := radius * randf_range(0.82, 1.05)
	return Vector2(cos(a) * r, sin(a) * r * 0.72)

func _spawn_wave(w: int) -> void:
	var dd: Dictionary = GameData.DUNGEONS["flame"]
	var wks: Array = dd["wave_kinds"][clampi(w - 1, 0, dd["wave_kinds"].size() - 1)]
	var lv: int = maxi(1, player.level + int(dd["level_bonus"]))
	for i in wks.size():
		_spawn_dungeon_monster(str(wks[i]), _dungeon_ring_pos(i, wks.size(), 5.0), lv, float(dd["hp_bonus"]))
	fx.ring(Vector2.ZERO, 1.0, Color(1.0, 0.55, 0.25), 0.5, 0.2, 3.0)
	if hud != null:
		hud.toast("화염의 비경 — 웨이브 %d / %d" % [w, int(dd["waves"])], Color(1.0, 0.6, 0.3))
	Sfx.play("boss_roar", -6.0, 1.3)

func _spawn_den_mob() -> void:
	var dd: Dictionary = GameData.DUNGEONS["den"]
	var pool: Array = dd["pool"]
	var kind: String = str(pool[randi() % pool.size()])
	var lv: int = maxi(1, player.level + int(dd["level_bonus"]))
	_spawn_dungeon_monster(kind, _dungeon_ring_pos(randi() % 12, 12, 5.6), lv, float(dd["hp_bonus"]))

func _spawn_tower_floor(n: int) -> void:
	var lv: int = player.level + n
	if n % 5 == 0:
		_spawn_dungeon_monster("boss", Vector2(0.0, -1.5), maxi(3, lv - 2), 0.5 + 0.06 * float(n))
		fx.ring(Vector2(0.0, -1.5), 2.0, Color(1.0, 0.4, 0.3), 0.7, 0.3, 2.6)
		if hud != null:
			hud.toast("수련의 탑 %d층 — 수호자 강림!" % n, Color(1.0, 0.6, 0.45))
		Sfx.play("boss_roar", -3.0)
	else:
		var count: int = mini(1 + int(n / 2.0), 4)
		var elite_n: int = 1 if n >= 2 else 0
		var pool: Array = ["kid", "bamboo", "toad", "wraith"]
		for i in count:
			var kind: String = "hunter" if i < elite_n else str(pool[(n + i) % pool.size()])
			_spawn_dungeon_monster(kind, _dungeon_ring_pos(i, count, 4.4), lv, 0.55 + 0.04 * float(n))
		if hud != null:
			hud.toast("수련의 탑 %d층 — 적 %d마리" % [n, count], Color(1.0, 0.84, 0.45))
	Sfx.play("click", -5.0, 1.15)

func _tick_dungeon(delta: float) -> void:
	if not in_dungeon():
		return
	if player.dead:
		return
	var dd: Dictionary = GameData.DUNGEONS[dungeon_id]
	var kind: String = str(dd["kind"])
	if kind == "wave":
		dungeon_time = maxf(0.0, dungeon_time - delta)
		if dungeon_phase == "rest":
			dungeon_rest -= delta
			if dungeon_rest <= 0.0:
				dungeon_wave += 1
				_spawn_wave(dungeon_wave)
				dungeon_phase = "fight"
		elif dungeon_phase == "fight":
			if _dungeon_alive_count() == 0:
				dungeon_cleared = dungeon_wave
				if dungeon_wave >= int(dd["waves"]):
					_finish_dungeon(true)
					return
				dungeon_phase = "rest"
				dungeon_rest = 1.1
				if hud != null:
					hud.toast("웨이브 %d 격파! 다음 웨이브 준비..." % dungeon_wave, Color(1.0, 0.82, 0.45))
				Sfx.play("levelup", -6.0, 1.15)
		if dungeon_time <= 0.0 and in_dungeon():
			_finish_dungeon(false)
	elif kind == "mob":
		dungeon_time = maxf(0.0, dungeon_time - delta)
		dungeon_spawn_t -= delta
		if dungeon_spawn_t <= 0.0 and _dungeon_alive_count() < int(dd["max_alive"]):
			dungeon_spawn_t = float(dd["spawn_interval"])
			_spawn_den_mob()
		if dungeon_time <= 0.0 and in_dungeon():
			_finish_dungeon(true)
	elif kind == "tower":
		if dungeon_phase == "rest":
			dungeon_rest -= delta
			if dungeon_rest <= 0.0:
				dungeon_floor += 1
				_spawn_tower_floor(dungeon_floor)
				dungeon_phase = "fight"
		elif dungeon_phase == "fight":
			if _dungeon_alive_count() == 0:
				_on_tower_floor_clear()
	elif kind == "arena_defense":
		_tick_arena_defense(delta)
	elif kind == "arena_relic":
		_tick_arena_relic(delta)
	elif kind == "arena_trial":
		_tick_arena_trial(delta)
	elif kind == "arena_garden":
		_tick_arena_garden(delta)

func _on_tower_floor_clear() -> void:
	var dd: Dictionary = GameData.DUNGEONS["tower"]
	var rw: Dictionary = dd["reward"]
	var n: int = dungeon_floor
	var coin: int = int(rw["coin_base"]) + n * int(rw["coin_per_floor"])
	player.gold_coin += coin
	player.gi_stones += 1
	dungeon_cleared = n
	var parts: Array = ["금전 +%d" % coin, "기운석 +1"]
	if n > player.tower_best:
		player.tower_best = n
		player.dungeon_best["tower"] = n
		for tm in GameData.TOWER_MILESTONES:
			if int(tm["floor"]) == n:
				var mc: int = int(tm.get("coin", 0))
				if mc > 0:
					player.gold_coin += mc
				parts.append("영구 보상 [%s] %s" % [str(tm["name"]), str(tm["desc"])])
				if hud != null:
					hud.banner("최고층 갱신!  %d층" % n, "%s — %s" % [str(tm["name"]), str(tm["desc"])], dd["accent"])
					hud.flash_screen(Color(1.0, 0.86, 0.45, 0.3), 0.3)
				Sfx.play("levelup", -1.0)
		player.recalc()
		player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.15)
		player.mp = minf(player.max_mp, player.mp + player.max_mp * 0.15)
	else:
		player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.12)
		player.mp = minf(player.max_mp, player.mp + player.max_mp * 0.12)
	if hud != null:
		hud.toast("수련의 탑 %d층 격파!  %s" % [n, " · ".join(parts)], Ui.GOLD)
	Sfx.play("coin", -3.0)
	dungeon_phase = "rest"
	dungeon_rest = 1.4
	save_game()

func _finish_dungeon(success: bool) -> void:
	if not in_dungeon():
		return
	var did := dungeon_id
	var dd: Dictionary = GameData.DUNGEONS[did]
	var rw: Dictionary = dd.get("reward", {})
	var parts: Array = []
	var status_override := ""
	var relic_gain := 0
	match did:
		"flame":
			var w: int = dungeon_cleared
			var all_clear: bool = w >= int(dd["waves"])
			relic_gain = maxi(1, int(ceil(float(w) / 2.0))) + (2 if all_clear else 0)
			var stones: int = w * int(rw["stone"]) + (int(rw["clear_stone"]) if all_clear else 0)
			var breaks: int = int(w / int(rw["break_every"])) + (int(rw["clear_break"]) if all_clear else 0)
			var gold_amt: int = w * int(rw["gold"])
			var coin: int = int(rw["coin_base"]) + w * int(rw["coin"]) + (int(rw["clear_coin"]) if all_clear else 0)
			var exp_amt: int = w * int(rw["exp"]) + (int(rw["clear_exp"]) if all_clear else 0)
			player.stones += stones
			player.break_stones += breaks
			player.gold += gold_amt
			player.gold_coin += coin
			var gi_f: int = w + (2 if all_clear else 0)
			player.gi_stones += gi_f
			player.gain_exp(float(exp_amt))
			parts = ["강화석 +%d" % stones, "돌파석 +%d" % breaks, "엽전 +%s" % Ui.fmt(gold_amt), "금전 +%d" % coin, "기운석 +%d" % gi_f, "EXP +%d" % exp_amt]
			if w > int(player.dungeon_best.get("flame", 0)):
				player.dungeon_best["flame"] = w
			if all_clear and randf() < 0.5:
				var bpid: String = GameData.random_blueprint_id(0.6)
				if give_blueprint(bpid, 1, true):
					parts.append("제작 도안 %s" % str(GameData.blueprint_def(bpid)["bp_name"]))
		"den":
			var k: int = dungeon_kills
			relic_gain = maxi(1, int(k / 10.0))
			var mid: int = int(rw["mid_base"]) + int(k / int(rw["mid_every"]))
			var high: int = int(k / int(rw["high_every"]))
			var shards: int = int(k / int(rw["shard_every"]))
			var coin2: int = int(rw["coin_base"]) + int(k / int(rw["coin_every"]))
			var gold2: int = k * int(rw["gold"])
			var exp2: int = k * int(rw["exp"])
			player.yeongdan["mid"] = int(player.yeongdan.get("mid", 0)) + mid
			player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) + high
			player.skill_shards += shards
			player.gold_coin += coin2
			player.gold += gold2
			var gi_d: int = 1 + int(k / 8.0)
			player.gi_stones += gi_d
			player.gain_exp(float(exp2))
			parts = ["중급 영단 +%d" % mid]
			if high > 0:
				parts.append("상급 영단 +%d" % high)
			if shards > 0:
				parts.append("도술 조각 +%d" % shards)
			parts.append("금전 +%d" % coin2)
			parts.append("엽전 +%s" % Ui.fmt(gold2))
			parts.append("기운석 +%d" % gi_d)
			parts.append("EXP +%d" % exp2)
			if k > int(player.dungeon_best.get("den", 0)):
				player.dungeon_best["den"] = k
		"tower":
			relic_gain = maxi(1, int(ceil(float(dungeon_cleared) / 4.0)))
			parts = ["도달 %d층 · 최고 기록 %d층" % [dungeon_cleared, player.tower_best]]
			if dungeon_cleared > int(player.dungeon_best.get("tower", 0)):
				player.dungeon_best["tower"] = dungeon_cleared
		"arena_defense":
			var sd: Dictionary = GameData.defense_stage(arena_defense_stage)
			var pct: float = arena_lantern_pct()
			if success:
				var contrib: int = int(sd["contrib"]) + int(floor(pct * float(sd["contrib"]) * 0.5))
				relic_gain = 1 + int(arena_defense_stage / 3.0)
				var coin: int = int(sd["coin"]) + int(floor(pct * float(sd["coin"]) * 0.5))
				var tokens: int = int(sd["token"])
				var stn: int = int(sd["stones"])
				var exp_d: int = int(sd["exp"]) + int(floor(pct * float(sd["exp"]) * 0.5))
				player.guild_contrib += contrib
				player.gold_coin += coin
				player.sect_tokens += tokens
				player.stones += stn
				player.gain_exp(float(exp_d))
				player.arena_clears["arena_defense"] = int(player.arena_clears.get("arena_defense", 0)) + 1
				if int(player.arena_best.get("arena_defense", 0)) < int(player.arena_clears["arena_defense"]):
					player.arena_best["arena_defense"] = int(player.arena_clears["arena_defense"])
				if arena_defense_stage > int(player.arena_best.get("arena_defense_stage", 0)):
					player.arena_best["arena_defense_stage"] = arena_defense_stage
				parts = ["석등 잔존 %d%%" % int(round(pct * 100.0)), "공헌도 +%d" % contrib, "금전 +%d" % coin, "무용의 증표 +%d" % tokens, "강화석 +%d" % stn, "EXP +%d" % exp_d]
				status_override = "수호 성공! (%d단계)" % arena_defense_stage
			else:
				var contrib2: int = maxi(8, int(floor(float(sd["contrib"]) / 3.0)))
				var coin2d: int = maxi(2, int(floor(float(sd["coin"]) / 2.0)))
				var tok2: int = 1
				var stn2: int = 1
				player.guild_contrib += contrib2
				player.gold_coin += coin2d
				player.sect_tokens += tok2
				player.stones += stn2
				parts = ["석등 파괴 · 참여 보상 (%d단계)" % arena_defense_stage, "공헌도 +%d" % contrib2, "금전 +%d" % coin2d, "무용의 증표 +%d" % tok2, "강화석 +%d" % stn2]
				status_override = "석등 파괴"
		"arena_relic":
			var rank: int = _arena_relic_rank()
			var rw_r: Dictionary = GameData.ARENA_REWARD_RELIC[clampi(rank, 0, GameData.ARENA_REWARD_RELIC.size() - 1)]
			var c3: int = int(rw_r["contrib"])
			var coin3: int = int(rw_r["coin"])
			var tok3: int = int(rw_r["token"])
			var stn3: int = int(rw_r["stones"])
			var exp3: int = int(rw_r["exp"])
			player.guild_contrib += c3
			player.gold_coin += coin3
			player.sect_tokens += tok3
			player.stones += stn3
			player.gain_exp(float(exp3))
			if rank == 0:
				player.arena_clears["arena_relic"] = int(player.arena_clears.get("arena_relic", 0)) + 1
			relic_gain = 2 if rank == 0 else 1
			var my_score: int = int(arena_scores[0])
			if my_score > int(player.arena_best.get("arena_relic", 0)):
				player.arena_best["arena_relic"] = my_score
			parts = ["%d위 · 여명 %d점 (청람 %d · 적화 %d · 묵야 %d)" % [rank + 1, my_score, int(arena_scores[1]), int(arena_scores[2]), int(arena_scores[3])], "공헌도 +%d" % c3, "금전 +%d" % coin3, "무용의 증표 +%d" % tok3, "강화석 +%d" % stn3]
			status_override = "대회 종료!" if rank == 0 else "대회 종료"
		"arena_trial":
			var grade: String = trial_grade()
			var rw_t: Dictionary = GameData.ARENA_REWARD_TRIAL[grade]
			var c_t: int = int(rw_t["contrib"])
			var coin_t: int = int(rw_t["coin"])
			var tok_t: int = int(rw_t["token"])
			var stn_t: int = int(rw_t["stones"])
			var exp_t: int = int(rw_t["exp"])
			var gok_t: int = int(rw_t["gokok"])
			player.guild_contrib += c_t
			player.gold_coin += coin_t
			player.sect_tokens += tok_t
			player.stones += stn_t
			player.gokok += gok_t
			player.gain_exp(float(exp_t))
			player.arena_clears["arena_trial"] = int(player.arena_clears.get("arena_trial", 0)) + 1
			relic_gain = int({"C": 1, "B": 2, "A": 3, "S": 4}.get(grade, 1))
			var grank: int = int(GameData.ARENA_TRIAL_GRADE_RANK.get(grade, 0))
			if grank > int(player.arena_best.get("arena_trial", 0)):
				player.arena_best["arena_trial"] = grank
			parts = ["%s등급 토벌" % grade, "공헌도 +%d" % c_t, "금전 +%d" % coin_t, "무용의 증표 +%d" % tok_t, "강화석 +%d" % stn_t, "EXP +%d" % exp_t]
			if gok_t > 0:
				parts.append("곡옥 +%d" % gok_t)
			if int(rw_t["bp_count"]) > 0:
				var bp_rar: int = int(rw_t["bp_rarity"])
				var bpid_t: String = GameData.random_blueprint_id(0.8 if bp_rar >= 4 else 0.4, bp_rar)
				if give_blueprint(bpid_t, int(rw_t["bp_count"]), true):
					parts.append("도안 상자: %s" % str(GameData.blueprint_def(bpid_t).get("bp_name", bpid_t)))
			status_override = "토벌 완료! (%s등급)" % grade
		"arena_garden":
			var cleared_g: int = clampi(dungeon_cleared, 0, GameData.GARDEN_STAGE_COUNT)
			var victory_g: bool = success and cleared_g >= GameData.GARDEN_STAGE_COUNT
			var rw_g: Dictionary = GameData.garden_reward(cleared_g, victory_g)
			var gok_g: int = int(rw_g["gokok"])
			var myth_g: int = int(rw_g["myth_stones"])
			var con_g: int = int(rw_g["contrib"])
			var tok_g: int = int(rw_g["tokens"])
			var ydh_g: int = int(rw_g["yd_high"])
			var exp_g: int = int(rw_g["exp"])
			player.gokok += gok_g
			player.myth_stones += myth_g
			player.guild_contrib += con_g
			player.sect_tokens += tok_g
			player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) + ydh_g
			player.gain_exp(float(exp_g))
			player.arena_clears["arena_garden"] = int(player.arena_clears.get("arena_garden", 0)) + 1
			relic_gain = 1 + int(cleared_g / 2.0) + (2 if victory_g else 0)
			if cleared_g > int(player.arena_best.get("arena_garden", 0)):
				player.arena_best["arena_garden"] = cleared_g
			parts = ["%d/%d 스테이지 격파" % [cleared_g, GameData.GARDEN_STAGE_COUNT], "곡옥 +%d" % gok_g, "신화 승급석 +%d" % myth_g, "공헌도 +%d" % con_g, "무용의 증표 +%d" % tok_g]
			if ydh_g > 0:
				parts.append("상급 영단 +%d" % ydh_g)
			parts.append("EXP +%d" % exp_g)
			status_override = "정원 정복!" if victory_g else ("%d스테이지에서 귀환" % cleared_g)
	# v0.6.0 숙제 카운트 (비경/문파전)
	if relic_gain > 0:
		player.relic_shards += relic_gain
		parts.append("신기 조각 +%d" % relic_gain)
	if str(did).begins_with("arena_"):
		_quests_bump("d_arena", 1)
		_quests_bump("w_arena", 1)
	else:
		_quests_bump("d_dungeon", 1)
		_quests_bump("w_dungeon", 1)
	var status_txt: String = "완료!" if success else ("제한 시간 종료" if did != "tower" else "도전 종료")
	if status_override != "":
		status_txt = status_override
	elif did == "arena_defense":
		status_txt = "제한 시간 종료"
	dungeon_last_result = "%s — %s" % [status_txt, " · ".join(parts)]
	exit_dungeon(false)
	check_titles()
	if hud != null:
		hud.banner("%s %s" % [str(dd["name"]), status_txt], " · ".join(parts), dd["accent"])
		hud.toast("◆ %s %s ◆ %s" % [str(dd["name"]), status_txt, " · ".join(parts)], Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.86, 0.45, 0.25), 0.3)
	Sfx.play("levelup", -0.5, 1.1)
	save_game()

func dungeon_timer_text() -> String:
	if not in_dungeon():
		return ""
	var dd: Dictionary = GameData.DUNGEONS[dungeon_id]
	if str(dd["kind"]) == "tower":
		return "무제한"
	if str(dd["kind"]) == "arena_garden":
		return "스테이지 %d/%d" % [clampi(garden_stage, 1, GameData.GARDEN_STAGE_COUNT), GameData.GARDEN_STAGE_COUNT]
	var sec: int = int(ceil(maxf(0.0, dungeon_time)))
	return "%02d:%02d" % [int(sec / 60.0), sec % 60]

func dungeon_progress_text() -> String:
	if not in_dungeon():
		return ""
	var dd: Dictionary = GameData.DUNGEONS[dungeon_id]
	match str(dd["kind"]):
		"wave":
			var cur_w: int = clampi(dungeon_wave + (1 if dungeon_phase == "rest" else 0), 1, int(dd["waves"]))
			return "웨이브 %d / %d · 남은 요괴 %d · 처치 %d" % [cur_w, int(dd["waves"]), _dungeon_alive_count(), dungeon_kills]
		"mob":
			return "처치 %d · 영단 %d · 남은 요괴 %d" % [dungeon_kills, dungeon_yd, _dungeon_alive_count()]
		"tower":
			return "도전 층 %d · 처치 %d · 최고 기록 %d층" % [maxi(1, dungeon_floor), dungeon_kills, player.tower_best]
		"arena_defense":
			return "%d단계 · 웨이브 %d · 처치 %d · 남은 요괴 %d · 동료 %d명" % [arena_defense_stage, arena_wave_n, arena_defense_kills, _defense_enemy_count(), _arena_ally_count()]
		"arena_relic":
			return "여명 %d · 청람 %d · 적화 %d · 묵야 %d (먼저 %d점)" % [int(arena_scores[0]), int(arena_scores[1]), int(arena_scores[2]), int(arena_scores[3]), GameData.ARENA_RELIC_SCORE]
		"arena_trial":
			return "요신 %d%% · 예상 등급 %s · 동료 %d명" % [int(round(trial_damage_ratio() * 100.0)), trial_grade(), _arena_ally_count()]
		"arena_garden":
			if garden_phase == "blessing":
				return "영험한 기운 선택 대기 — 카드 3장 중 1장"
			var gdef: Dictionary = GameData.GARDEN_STAGES[clampi(garden_stage - 1, 0, GameData.GARDEN_STAGE_COUNT - 1)]
			return "%s · 남은 요괴 %d · 처치 %d · 기운 %d" % [str(gdef["title"]), _dungeon_alive_count(), dungeon_kills, garden_picks]
	return ""
	return ""

func _arena_ally_count() -> int:
	var n := 0
	for u in arena_units:
		if is_instance_valid(u) and u.alive and u.team == 0 and u is BattleUnit:
			n += 1
	return n

func relic_state_text() -> String:
	var kind_txt: String = "황금 신기" if relic_type == "golden" else "여명 신기"
	match relic_state:
		"pedestal": return "%s — 중앙 점령석" % kind_txt
		"dropped": return "%s — 낙하 지점 (%d초 후 귀환)" % [kind_txt, maxi(0, int(ceil(GameData.ARENA_RELIC_RETURN - relic_drop_age)))]
		"respawning": return "여명 신기 — 재생성 중 (%.1f초)" % maxf(0.0, relic_respawn_t)
		"carried":
			var ct: int = _relic_carrier_team()
			return "%s — %s 운반 중" % [kind_txt, str(GameData.ARENA_TEAMS[ct]["name"])]
	return ""

# =====================================================================
#  v0.4.0 — 실시간 문파 전장: 결계지 수호전 · 유물 쟁탈전
# =====================================================================

func _start_arena(did: String) -> void:
	# 스테이지 빌더가 세팅한 3D 노드 참조는 유지한 채 상태만 초기화
	var keep_ln := arena_lantern_node
	var keep_lc := arena_lantern_core
	var keep_rn := relic_node
	var keep_rc := relic_core
	_reset_arena_state()
	arena_lantern_node = keep_ln
	arena_lantern_core = keep_lc
	relic_node = keep_rn
	relic_core = keep_rc
	if did == "arena_defense":
		var sd: Dictionary = GameData.defense_stage(arena_defense_stage)
		arena_lantern_pos = GameData.ARENA_DEFENSE_POS
		arena_lantern_max = float(sd["lantern"]) + GameData.ARENA_DEFENSE_LANTERN_PER_LV * float(player.level)
		arena_lantern_hp = arena_lantern_max
		arena_lantern_shield_max = arena_lantern_max * GameData.ARENA_LANTERN_SHIELD_PCT
		arena_lantern_shield = arena_lantern_shield_max
		arena_lantern_last_hit_t = 0.0
		arena_spawn_t = GameData.ARENA_DEFENSE_START_DELAY
		arena_wave_n = 0
		arena_defense_kills = 0
		arena_elapsed = 0.0
		arena_sanctum_t = [12.0, 18.0]
		arena_sanctum_count = [0, 0]
		arena_repair_t = 10.0
		arena_repair_active = false
		# v0.6.0 — 문파 동료 3명: 수호형 · 광역술사 · 치유형
		arena_spawn_unit(0, "keeper", arena_lantern_pos + Vector2(-2.8, 1.4), -1.0)
		arena_spawn_unit(0, "mage", arena_lantern_pos + Vector2(2.8, 1.4), 1.0)
		arena_spawn_unit(0, "healer", arena_lantern_pos + Vector2(0.0, 2.2), 1.0)
		if hud != null:
			hud.toast("결계지 수호전 %s — 180초 사수! 성소 2곳 · 동료 3명 · 중간 정예 관문장 · 마지막 30초 거대 보스" % str(sd["name"]), Color(0.7, 0.9, 1.0))
		Sfx.play("gong", -3.0, 1.0)
	elif did == "arena_relic":
		relic_state = "pedestal"
		relic_type = "normal"
		relic_pos = GameData.ARENA_RELIC_POS
		arena_scores = [0, 0, 0, 0]
		relic_carrier = null
		relic_pickup_lock = 0.0
		relic_drop_age = 0.0
		relic_shrine_cd = [0.0, 0.0]
		relic_shrine_speed_t = 0.0
		relic_shrine_shield_t = 0.0
		for t in 4:
			var home: Vector2 = GameData.ARENA_TEAMS[t]["altar"]
			arena_spawn_unit(t, "fighter", home + Vector2(1.2, -0.9), 1.0)
			arena_spawn_unit(t, "runner", home + Vector2(-1.2, -0.9), -1.0)
		_update_relic_node_pos(0.0)
		if hud != null:
			hud.toast("유물 쟁탈전 — 180초 · 먼저 7점! 90초에 황금 신기(2점) 등장 · 외곽 신속의 제단/수호의 비석", Color(1.0, 0.86, 0.5))
		Sfx.play("gong", -4.0, 1.05)
	elif did == "arena_trial":
		arena_spawn_unit(0, "keeper", Vector2(-2.6, 2.4), -1.0)
		arena_spawn_unit(0, "mage", Vector2(2.6, 2.4), 1.0)
		arena_spawn_unit(0, "healer", Vector2(0.0, 3.4), 1.0)
		_spawn_trial_boss()
		if hud != null:
			hud.toast("요신 토벌령 — 180초간 동료 3명과 거대 요신을 합동 토벌! 등급 S/A/B/C", Color(1.0, 0.72, 0.45))
		Sfx.play("gong", -2.0, 0.9)
	elif did == "arena_garden":
		garden_stage = 0
		garden_phase = "rest"
		garden_rest = 0.9
		garden_choices = []
		garden_pick_t = 0.0
		garden_picks = 0
		garden_counts = {}
		garden_healed = 0.0
		garden_chain_total = 0
		player.reset_garden_mods()
		player.recalc()
		player.hp = player.max_hp
		player.mp = player.max_mp
		if hud != null:
			hud.toast("미혹의 정원 — 5개 스테이지 연전! 격파할 때마다 영험한 기운 3장 중 1장을 고릅니다", Color(0.78, 0.62, 1.0))
		Sfx.play("gong", -3.0, 1.1)

func arena_spawn_unit(team: int, role: String, pos: Vector2, side: float = 1.0) -> BattleUnit:
	if not is_arena():
		return null
	var u := BattleUnit.new()
	add_child(u)
	var lv: int = maxi(1, player.level + (2 if role == "fighter" else 0))
	var hp_mul: float = 1.0 + 0.08 * float(team) if team != 0 else 1.0
	u.setup_unit(self, team, role, lv, pos, side, hp_mul)
	monsters.append(u)
	arena_units.append(u)
	fx.ring(pos, 0.9, GameData.ARENA_TEAMS[team]["color"], 0.4, 0.2, 2.0)
	return u

func _arena_gate(pos: Vector2, col: Color, rot_y: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	root.rotation.y = rot_y
	stage.add_child(root)
	_add_cyl(root, 0.55, 0.7, 0.4, Vector3(0, 0.2, 0), Color(0.32, 0.3, 0.36), 10)
	for sx in [-1.75, 1.75]:
		_add_box(root, Vector3(0.55, 3.6, 0.55), Vector3(sx, 2.1, 0), Color(0.3, 0.28, 0.34))
		_add_sphere(root, 0.26, Vector3(sx, 4.05, 0), col, 1.6)
	_add_box(root, Vector3(4.6, 0.42, 0.7), Vector3(0, 4.1, 0), Color(0.22, 0.2, 0.26))
	_add_prism(root, Vector3(4.9, 0.9, 0.9), Vector3(0, 4.7, 0), Color(0.16, 0.17, 0.24))
	_add_box(root, Vector3(1.5, 0.7, 0.16), Vector3(0, 3.3, 0.3), col, 0.0, 1.2)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.5
	l.omni_range = 8.0
	l.position = Vector3(0, 3.6, 0)
	root.add_child(l)
	var lbl := Label3D.new()
	lbl.text = "결계 관문"
	lbl.font = Ui.sans()
	lbl.font_size = 18
	lbl.outline_size = 8
	lbl.modulate = col.lightened(0.25)
	lbl.outline_modulate = Color(0.03, 0.03, 0.06)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.fixed_size = true
	lbl.pixel_size = 0.00095
	lbl.position = Vector3(0, 5.4, 0)
	root.add_child(lbl)

func _build_battlefield_defense() -> void:
	# 결계지 광장
	_add_cyl(stage, 3.6, 3.9, 0.16, Vector3(0, 0.08, -0.6), Color(0.30, 0.30, 0.36), 28)
	_add_cyl(stage, 6.4, 6.8, 0.1, Vector3(0, 0.05, -0.6), Color(0.20, 0.21, 0.27), 32)
	for i in 20:
		var a := TAU * float(i) / 20.0
		_add_box(stage, Vector3(0.9, 0.04, 0.14), Vector3(cos(a) * 5.0, 0.12, -0.6 + sin(a) * 5.0), Color(0.42, 0.64, 0.86), -a, 0.75)
	# 3방향 관문 + 룬 길
	var gate_cols: Array = [Color(0.55, 0.85, 1.0), Color(0.62, 0.9, 0.75), Color(0.9, 0.7, 1.0)]
	for i in 3:
		var gp: Vector2 = GameData.ARENA_DEFENSE_GATES[i]
		var ry: float = PI * 0.5 if i < 2 else 0.0
		_arena_gate(gp, gate_cols[i], ry)
		var mid: Vector2 = (gp + GameData.ARENA_DEFENSE_POS) * 0.5
		var dirv: Vector2 = GameData.ARENA_DEFENSE_POS - gp
		var blen: float = clampf(dirv.length() - 2.6, 1.0, 12.0)
		var bc: Color = gate_cols[i]
		_add_box(stage, Vector3(blen, 0.045, 1.7), Vector3(mid.x, 0.07, mid.y), Color(bc.r * 0.2, bc.g * 0.2, bc.b * 0.24), -atan2(dirv.y, dirv.x), 0.3)
	# 중앙 수호 석등
	var lroot := Node3D.new()
	lroot.position = Vector3(GameData.ARENA_DEFENSE_POS.x, 0.0, GameData.ARENA_DEFENSE_POS.y)
	stage.add_child(lroot)
	_add_cyl(lroot, 1.9, 2.3, 0.5, Vector3(0, 0.25, 0), Color(0.27, 0.25, 0.29), 12)
	_add_cyl(lroot, 1.35, 1.55, 0.36, Vector3(0, 0.68, 0), Color(0.33, 0.31, 0.35), 12)
	_add_cyl(lroot, 0.62, 0.8, 2.2, Vector3(0, 1.95, 0), Color(0.34, 0.32, 0.37), 10)
	_add_cyl(lroot, 0.86, 0.6, 0.2, Vector3(0, 3.05, 0), Color(0.4, 0.38, 0.42), 10)
	_add_box(lroot, Vector3(1.5, 1.4, 1.5), Vector3(0, 3.85, 0), Color(0.38, 0.52, 0.7), 0.0, 0.55)
	for q in 4:
		var qa := PI * 0.5 * float(q)
		_add_box(lroot, Vector3(0.14, 1.55, 0.14), Vector3(cos(qa) * 0.82, 3.85, sin(qa) * 0.82), Color(0.2, 0.19, 0.23))
	var core := _add_sphere(lroot, 0.4, Vector3(0, 3.85, 0), Color(0.85, 0.95, 1.0), 1.6)
	arena_lantern_core = core
	arena_lantern_node = lroot
	_add_prism(lroot, Vector3(2.5, 1.0, 2.5), Vector3(0, 5.1, 0), Color(0.16, 0.2, 0.3))
	_add_cyl(lroot, 0.1, 0.16, 0.7, Vector3(0, 5.95, 0), Color(0.5, 0.66, 0.85), 8, 0.9)
	_add_sphere(lroot, 0.28, Vector3(0, 6.5, 0), Color(0.7, 0.88, 1.0), 1.7)
	var ll := OmniLight3D.new()
	ll.light_color = Color(0.6, 0.85, 1.0)
	ll.light_energy = 1.25
	ll.omni_range = 11.0
	ll.position = Vector3(0, 4.1, 0)
	lroot.add_child(ll)
	var lbl := Label3D.new()
	lbl.text = "수호 석등"
	lbl.font = Ui.sans()
	lbl.font_size = 22
	lbl.outline_size = 9
	lbl.modulate = Color(0.78, 0.92, 1.0)
	lbl.outline_modulate = Color(0.03, 0.04, 0.08)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.fixed_size = true
	lbl.pixel_size = 0.0010
	lbl.position = Vector3(0, 7.3, 0)
	lroot.add_child(lbl)
	# 주변 장식 (길목 밖에 배치)
	for p in [Vector2(-11.2, -5.6), Vector2(-11.6, 5.2), Vector2(11.2, -5.6), Vector2(11.6, 5.2), Vector2(-6.2, -7.6), Vector2(6.2, -7.6)]:
		_pine(p, 4.8)
	for p in [Vector2(-8.6, -5.4), Vector2(8.6, -5.4), Vector2(-8.8, 4.6), Vector2(8.8, 4.6)]:
		_rock(p, 0.9, Color(0.4, 0.42, 0.5))
	_jangseung(Vector2(-4.6, 5.6), 2.8, Color(0.36, 0.34, 0.42), Color(0.55, 0.85, 1.0))
	_jangseung(Vector2(4.6, 5.6), 2.8, Color(0.36, 0.34, 0.42), Color(0.55, 0.85, 1.0))
	_lantern(Vector2(-2.4, 2.2), Color(0.55, 0.85, 1.0), 2.0)
	_lantern(Vector2(2.4, 2.2), Color(0.55, 0.85, 1.0), 2.0)
	# v0.6.0 — 성소 2곳: 공격의 성소(좌하) · 회복의 성소(우하)
	_arena_altar(GameData.ARENA_SANCTUM_POS[0], Color(1.0, 0.58, 0.28), "공격의 성소")
	_arena_altar(GameData.ARENA_SANCTUM_POS[1], Color(0.45, 0.95, 0.68), "회복의 성소")
	# 푸른 보름달
	_add_sphere(stage, 3.0, Vector3(14.0, 15.5, -27.0), Color(0.72, 0.86, 1.0), 0.85)

func _arena_altar(pos: Vector2, col: Color, label_txt: String) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	stage.add_child(root)
	_add_box(root, Vector3(2.8, 0.05, 2.8), Vector3(0, 0.05, 0), Color(col.r * 0.3, col.g * 0.3, col.b * 0.32), 0.0, 0.3)
	_add_cyl(root, 1.25, 1.45, 0.32, Vector3(0, 0.2, 0), Color(0.42, 0.4, 0.36), 12)
	_add_box(root, Vector3(0.86, 1.05, 0.86), Vector3(0, 0.88, 0), Color(0.5, 0.46, 0.4))
	_add_cyl(root, 0.72, 0.4, 0.36, Vector3(0, 1.56, 0), Color(0.34, 0.3, 0.28), 10)
	_add_sphere(root, 0.34, Vector3(0, 1.95, 0), col, 1.8)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.6
	l.omni_range = 7.5
	l.position = Vector3(0, 2.3, 0)
	root.add_child(l)
	var lbl := Label3D.new()
	lbl.text = label_txt
	lbl.font = Ui.sans()
	lbl.font_size = 20
	lbl.outline_size = 8
	lbl.modulate = col.lightened(0.25)
	lbl.outline_modulate = Color(0.04, 0.03, 0.03)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.fixed_size = true
	lbl.pixel_size = 0.0010
	lbl.position = Vector3(0, 3.0, 0)
	root.add_child(lbl)

func _arena_shrine(pos: Vector2, col: Color, label_txt: String) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.y)
	stage.add_child(root)
	_add_cyl(root, 1.9, 2.2, 0.26, Vector3(0, 0.13, 0), Color(col.r * 0.3, col.g * 0.3, col.b * 0.3), 14)
	_add_cyl(root, 0.8, 1.05, 0.5, Vector3(0, 0.45, 0), Color(0.44, 0.42, 0.4), 10)
	_add_box(root, Vector3(0.8, 1.5, 0.8), Vector3(0, 1.45, 0), Color(0.52, 0.5, 0.47), 0.0, 0.15)
	_add_prism(root, Vector3(1.5, 0.7, 1.5), Vector3(0, 2.4, 0), Color(0.3, 0.3, 0.34))
	_add_sphere(root, 0.36, Vector3(0, 2.95, 0), col, 1.8)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.4
	l.omni_range = 8.5
	l.position = Vector3(0, 2.6, 0)
	root.add_child(l)
	var lbl := Label3D.new()
	lbl.text = label_txt
	lbl.font = Ui.sans()
	lbl.font_size = 20
	lbl.outline_size = 8
	lbl.modulate = col.lightened(0.25)
	lbl.outline_modulate = Color(0.03, 0.03, 0.05)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.fixed_size = true
	lbl.pixel_size = 0.0010
	lbl.position = Vector3(0, 3.9, 0)
	root.add_child(lbl)

func _build_battlefield_relic() -> void:
	# v0.6.0 확장 4색 제단 마당 (36×20)
	_add_cyl(stage, 5.4, 5.8, 0.14, Vector3(0, 0.07, -0.6), Color(0.42, 0.38, 0.36), 30)
	_add_cyl(stage, 9.6, 10.2, 0.08, Vector3(0, 0.04, -0.6), Color(0.3, 0.27, 0.26), 36)
	for i in 28:
		var a0 := TAU * float(i) / 28.0
		_add_box(stage, Vector3(1.0, 0.035, 0.12), Vector3(cos(a0) * 7.8, 0.1, -0.6 + sin(a0) * 7.8), Color(0.62, 0.54, 0.4), -a0, 0.35)
	for i in 4:
		var tm: Dictionary = GameData.ARENA_TEAMS[i]
		var ac: Color = tm["color"]
		var ap: Vector2 = tm["altar"]
		_arena_altar(ap, ac, str(tm["name"]))
		var dirv: Vector2 = GameData.ARENA_RELIC_POS - ap
		var mid: Vector2 = (ap + GameData.ARENA_RELIC_POS) * 0.5
		var blen: float = clampf(dirv.length() - 2.4, 1.0, 16.0)
		_add_box(stage, Vector3(blen, 0.045, 1.2), Vector3(mid.x, 0.06, mid.y), Color(ac.r * 0.26, ac.g * 0.26, ac.b * 0.28), -atan2(dirv.y, dirv.x), 0.35)
	# 중앙 점령석
	var croot := Node3D.new()
	croot.position = Vector3(GameData.ARENA_RELIC_POS.x, 0.0, GameData.ARENA_RELIC_POS.y)
	stage.add_child(croot)
	_add_cyl(croot, 2.2, 2.6, 0.34, Vector3(0, 0.17, 0), Color(0.46, 0.42, 0.36), 16)
	_add_cyl(croot, 1.5, 1.75, 0.34, Vector3(0, 0.5, 0), Color(0.52, 0.48, 0.4), 16)
	_add_cyl(croot, 0.5, 0.68, 1.05, Vector3(0, 1.15, 0), Color(0.42, 0.38, 0.34), 10)
	_add_cyl(croot, 0.92, 0.5, 0.3, Vector3(0, 1.8, 0), Color(0.3, 0.27, 0.25), 10)
	var ring := MeshInstance3D.new()
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 1.7
	tm2.outer_radius = 1.86
	tm2.rings = 32
	tm2.ring_segments = 6
	ring.mesh = tm2
	var rm2 := StandardMaterial3D.new()
	rm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm2.albedo_color = Color(1.0, 0.84, 0.42, 0.75)
	ring.material_override = rm2
	ring.position = Vector3(0, 0.12, 0)
	croot.add_child(ring)
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.86, 0.5)
	cl.light_energy = 1.6
	cl.omni_range = 9.0
	cl.position = Vector3(0, 2.6, 0)
	croot.add_child(cl)
	# 여명 신기 (점령석 위 — 운반 시 추적)
	relic_node = Node3D.new()
	relic_node.position = Vector3(GameData.ARENA_RELIC_POS.x, 0.0, GameData.ARENA_RELIC_POS.y)
	stage.add_child(relic_node)
	var core := _add_sphere(relic_node, 0.5, Vector3(0, 2.35, 0), Color(1.0, 0.86, 0.42), 2.4)
	relic_core = core
	var orb := MeshInstance3D.new()
	var ot := TorusMesh.new()
	ot.inner_radius = 0.72
	ot.outer_radius = 0.82
	ot.rings = 32
	ot.ring_segments = 6
	orb.mesh = ot
	var om := StandardMaterial3D.new()
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	om.albedo_color = Color(1.0, 0.9, 0.55, 0.9)
	orb.material_override = om
	orb.name = "Orbit".to_lower()
	orb.position = Vector3(0, 2.35, 0)
	orb.rotation.x = PI * 0.5
	relic_node.add_child(orb)
	var rl := OmniLight3D.new()
	rl.name = "RelicLight"
	rl.light_color = Color(1.0, 0.86, 0.45)
	rl.light_energy = 2.0
	rl.omni_range = 6.5
	rl.position = Vector3(0, 2.4, 0)
	relic_node.add_child(rl)
	var rlbl := Label3D.new()
	rlbl.text = "여명 신기"
	rlbl.font = Ui.sans()
	rlbl.font_size = 20
	rlbl.outline_size = 8
	rlbl.modulate = Color(1.0, 0.9, 0.55)
	rlbl.outline_modulate = Color(0.06, 0.04, 0.02)
	rlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rlbl.fixed_size = true
	rlbl.pixel_size = 0.0010
	rlbl.position = Vector3(0, 3.5, 0)
	relic_node.add_child(rlbl)
	# v0.6.0 — 외곽 버프 거점: 신속의 제단(상단) · 수호의 비석(하단)
	_arena_shrine(GameData.ARENA_SHRINE_SPEED_POS, Color(0.45, 0.85, 1.0), "신속의 제단")
	_arena_shrine(GameData.ARENA_SHRINE_SHIELD_POS, Color(0.72, 0.95, 0.75), "수호의 비석")
	# 주변 장식 (확장 외곽)
	for p in [Vector2(-16.8, 8.8), Vector2(16.8, 8.8), Vector2(-16.8, -8.8), Vector2(16.8, -8.8), Vector2(-17.0, 0.0), Vector2(17.0, 0.0)]:
		_pine(p, 4.6)
	for p in [Vector2(-15.8, 2.6), Vector2(15.8, -2.6), Vector2(-8.6, 9.0), Vector2(8.6, 9.0), Vector2(-8.6, -9.2), Vector2(8.6, -9.2)]:
		_rock(p, 1.0, Color(0.4, 0.36, 0.34))
	_jangseung(Vector2(4.8, 7.8), 2.9, Color(0.36, 0.28, 0.24), Color(1.0, 0.8, 0.42))
	_jangseung(Vector2(-4.8, -8.6), 2.9, Color(0.36, 0.28, 0.24), Color(1.0, 0.8, 0.42))
	for sx in [-3.2, 3.2]:
		_add_cyl(stage, 0.5, 0.68, 1.2, Vector3(sx, 0.6, 1.8), Color(0.22, 0.2, 0.2), 10)
		_add_sphere(stage, 0.4, Vector3(sx, 1.45, 1.8), Color(1.0, 0.55, 0.2), 1.4, Vector3(1.0, 1.3, 1.0))
	# 붉은 달
	_add_sphere(stage, 3.0, Vector3(-14.0, 15.0, -32.0), Color(1.0, 0.35, 0.3), 0.9)

func _build_battlefield_trial() -> void:
	# 요신 토벌령 — 붉은 제단 원형 투기장
	_add_cyl(stage, 4.2, 4.8, 0.16, Vector3(0, 0.08, -1.4), Color(0.32, 0.2, 0.18), 28)
	_add_cyl(stage, 7.6, 8.2, 0.1, Vector3(0, 0.05, -1.4), Color(0.24, 0.16, 0.16), 34)
	for i in 16:
		var a := TAU * float(i) / 16.0
		_add_box(stage, Vector3(1.1, 0.04, 0.14), Vector3(cos(a) * 6.0, 0.12, -1.4 + sin(a) * 6.0), Color(0.95, 0.5, 0.28), -a, 0.7)
	for i in 6:
		var a2 := TAU * float(i) / 6.0 + 0.26
		var pp := Vector2(cos(a2) * 9.6, -1.4 + sin(a2) * 0.72 * 9.6)
		_add_cyl(stage, 0.42, 0.58, 3.6, Vector3(pp.x, 1.8, pp.y), Color(0.3, 0.24, 0.22), 8)
		_add_sphere(stage, 0.3, Vector3(pp.x, 3.85, pp.y), Color(1.0, 0.52, 0.28), 1.5)
	_jangseung(Vector2(-5.4, 4.8), 3.0, Color(0.4, 0.26, 0.22), Color(1.0, 0.7, 0.4))
	_jangseung(Vector2(5.4, 4.8), 3.0, Color(0.4, 0.26, 0.22), Color(1.0, 0.7, 0.4))
	_lantern(Vector2(-3.4, 0.4), Color(1.0, 0.6, 0.35), 2.2)
	_lantern(Vector2(3.4, 0.4), Color(1.0, 0.6, 0.35), 2.2)
	for p in [Vector2(-11.6, -5.8), Vector2(11.6, -5.8), Vector2(-11.4, 5.6), Vector2(11.4, 5.6), Vector2(-6.4, -7.0), Vector2(6.4, -7.0)]:
		_pine(p, 4.8)
	for p in [Vector2(-9.2, 1.4), Vector2(9.2, 1.4), Vector2(-8.8, -5.2), Vector2(8.8, -5.2)]:
		_rock(p, 1.0, Color(0.42, 0.34, 0.32))
	_add_sphere(stage, 3.0, Vector3(13.0, 15.0, -27.0), Color(1.0, 0.4, 0.3), 0.9)

# =====================================================================
#  v0.8.0 — 미혹의 정원 전장 (보랏빛 안개 정원)
# =====================================================================

func _build_battlefield_garden() -> void:
	# 중앙 원형 석단 + 외곽 룬 링
	_add_cyl(stage, 4.4, 5.0, 0.16, Vector3(0, 0.08, 0), Color(0.24, 0.2, 0.34), 28)
	_add_cyl(stage, 8.0, 8.6, 0.1, Vector3(0, 0.05, 0), Color(0.16, 0.13, 0.24), 36)
	for i in 20:
		var a := TAU * float(i) / 20.0
		_add_box(stage, Vector3(1.0, 0.04, 0.14), Vector3(cos(a) * 5.6, 0.12, sin(a) * 5.6), Color(0.72, 0.52, 1.0), -a, 0.85)
	for i in 12:
		var a2 := TAU * float(i) / 12.0 + 0.15
		_add_sphere(stage, 0.2, Vector3(cos(a2) * 6.8, 0.28, sin(a2) * 6.8), Color(1.0, 0.62, 0.9), 1.3)
	# 꽃나무 · 발광 꽃 다발 6곳
	for i in 6:
		var af := TAU * float(i) / 6.0 + 0.4
		var fp := Vector2(cos(af) * 10.6, sin(af) * 0.72 * 10.6)
		_add_cyl(stage, 0.14, 0.2, 1.5, Vector3(fp.x, 0.75, fp.y), Color(0.24, 0.36, 0.3), 8)
		_add_sphere(stage, 0.52, Vector3(fp.x, 1.7, fp.y), Color(1.0, 0.56, 0.86), 1.5, Vector3(1.0, 0.78, 1.0))
		_add_sphere(stage, 0.34, Vector3(fp.x + 0.36, 1.42, fp.y + 0.2), Color(0.72, 0.62, 1.0), 1.3)
		var fl := OmniLight3D.new()
		fl.light_color = Color(0.86, 0.56, 1.0)
		fl.light_energy = 1.3
		fl.omni_range = 6.5
		fl.position = Vector3(fp.x, 2.1, fp.y)
		stage.add_child(fl)
	# 북쪽 정원 아치 · 남쪽 입구 아치
	_gate_arch(Vector2(0.0, -10.2), 0.0, Color(0.72, 0.52, 1.0), 4.6)
	_gate_arch(Vector2(0.0, 10.4), 0.0, Color(0.52, 0.86, 0.7), 4.2)
	# 등롱 · 장승 · 나무 · 바위
	_lantern(Vector2(-4.6, 1.6), Color(0.86, 0.56, 1.0), 2.3)
	_lantern(Vector2(4.6, 1.6), Color(0.86, 0.56, 1.0), 2.3)
	_lantern(Vector2(-4.2, -5.0), Color(0.6, 0.92, 0.72), 2.2)
	_lantern(Vector2(4.2, -5.0), Color(0.6, 0.92, 0.72), 2.2)
	_jangseung(Vector2(-6.2, 5.8), 3.0, Color(0.34, 0.28, 0.4), Color(1.0, 0.72, 0.92))
	_jangseung(Vector2(6.2, 5.8), 3.0, Color(0.34, 0.28, 0.4), Color(1.0, 0.72, 0.92))
	for p in [Vector2(-12.4, -6.2), Vector2(12.4, -6.2), Vector2(-12.2, 6.0), Vector2(12.2, 6.0), Vector2(-7.0, -8.4), Vector2(7.0, -8.4)]:
		_pine(p, 4.8)
	for p in [Vector2(-9.8, 1.2), Vector2(9.8, 1.2), Vector2(-9.2, -5.4), Vector2(9.2, -5.4)]:
		_rock(p, 0.9, Color(0.4, 0.36, 0.5))
	# 하늘의 초승달 (달빛 보랏빛)
	_add_sphere(stage, 3.0, Vector3(-13.0, 15.5, -30.0), Color(0.86, 0.72, 1.0), 0.95)

# =====================================================================
#  v0.6.0 — 요신 토벌령
# =====================================================================

func _spawn_trial_boss() -> void:
	var raw_lv: int = maxi(1, player.level)
	var m := Monster.new()
	m.setup(self, GameData.ARENA_TRIAL_BOSS_KIND, _legacy_curve_level(raw_lv), Vector2(0.0, -2.4), GameData.ARENA_TRIAL_BOSS_HP_MULT + 0.35 * float(player.level))
	add_child(m)
	monsters.append(m)
	m.mname = GameData.ARENA_TRIAL_BOSS_NAME
	m.is_boss = true
	m.aggro = true
	m.scale = Vector3.ONE * 1.25
	trial_boss = m
	trial_boss_max_hp = m.max_hp
	trial_damage = 0.0
	trial_ally_damage = 0.0
	for c in m.get_children():
		if c is Label3D:
			(c as Label3D).text = m.mname
	fx.ring(m.pos, 2.6, Color(1.0, 0.5, 0.28), 0.8, 0.4, 3.0)
	fx.glow(m.pos, 5.5, Color(1.0, 0.4, 0.2), 0.8)
	fx.pillar(m.pos, 1.8, Color(1.0, 0.55, 0.3), 0.8, 8.0)
	fx.popup(m.pos + Vector2(0, -7.2), "%s 강림!" % m.mname, Color(1.0, 0.62, 0.4), 38, true)
	add_shake(1.2)
	Sfx.play("boss_roar", 0.0)

func trial_damage_ratio() -> float:
	if trial_boss_max_hp <= 0.0:
		return 0.0
	if trial_boss != null and is_instance_valid(trial_boss) and not trial_boss.alive:
		return 1.0
	return clampf((trial_damage + trial_ally_damage) / trial_boss_max_hp, 0.0, 1.0)

func trial_grade() -> String:
	if trial_boss != null and is_instance_valid(trial_boss) and not trial_boss.alive:
		return "S"
	return GameData.trial_grade_from_ratio(trial_damage_ratio())

func _tick_arena_trial(delta: float) -> void:
	dungeon_time = maxf(0.0, dungeon_time - delta)
	if trial_boss == null or not is_instance_valid(trial_boss) or not trial_boss.alive:
		if dungeon_time > 0.0:
			dungeon_cleared = 1
			_finish_dungeon(true)
		return
	if dungeon_time <= 0.0:
		_finish_dungeon(false)

# =====================================================================
#  v0.8.0 — 미혹의 정원 (로그라이트 연전) · 영험한 기운(축복) · 필드 정예 요괴
# =====================================================================

func _spawn_garden_stage(stage_n: int) -> void:
	var sd: Dictionary = GameData.GARDEN_STAGES[clampi(stage_n - 1, 0, GameData.GARDEN_STAGES.size() - 1)]
	var lv: int = maxi(1, player.level + int(sd.get("lv_bonus", 0)))
	var kinds: Array = sd["kinds"]
	var hp_m: float = float(sd.get("hp_mul", 1.0))
	for i in kinds.size():
		_spawn_dungeon_monster(str(kinds[i]), _dungeon_ring_pos(i, kinds.size(), 4.9), lv, hp_m)
	if bool(sd.get("boss", false)):
		var bm: Monster = _spawn_dungeon_monster(str(sd.get("boss_kind", "boss")), Vector2(0.0, -2.4), lv + 1, float(sd.get("boss_hp_mul", 1.6)))
		bm.mname = str(sd.get("boss_name", "미혹의 정원 주인"))
		bm.is_boss = true
		bm.aggro = true
		bm.scale = Vector3.ONE * 1.18
		fx.ring(bm.pos, 2.6, Color(0.78, 0.45, 1.0), 0.85, 0.42, 3.2)
		fx.glow(bm.pos, 5.8, Color(0.72, 0.4, 1.0), 0.85)
		fx.pillar(bm.pos, 1.9, Color(0.8, 0.52, 1.0), 0.85, 8.5)
		fx.popup(bm.pos + Vector2(0, -7.4), "정원의 주인 강림!", Color(0.86, 0.6, 1.0), 36, true)
		add_shake(1.2)
		Sfx.play("boss_roar", -1.0, 1.0)
	else:
		fx.ring(Vector2.ZERO, 1.0, Color(0.72, 0.56, 1.0), 0.5, 0.2, 3.0)
		Sfx.play("boss_roar", -8.0, 1.25)
	if hud != null:
		hud.toast("미혹의 정원 %s — 적 %d마리%s" % [str(sd["title"]), kinds.size() + (1 if bool(sd.get("boss", false)) else 0), " · 최종 보스!" if bool(sd.get("boss", false)) else ""], Color(0.78, 0.62, 1.0))

func _tick_arena_garden(delta: float) -> void:
	if garden_phase == "done":
		return
	if garden_phase == "blessing":
		if player.garden_auto:
			garden_pick_t -= delta
			if garden_pick_t <= 0.0:
				garden_auto_choose()
		return
	if garden_phase == "rest":
		garden_rest -= delta
		if garden_rest <= 0.0:
			if garden_stage >= GameData.GARDEN_STAGE_COUNT:
				garden_phase = "done"
				dungeon_cleared = garden_stage
				_finish_dungeon(true)
				return
			garden_stage += 1
			_spawn_garden_stage(garden_stage)
			garden_phase = "fight"
		return
	if garden_phase == "fight":
		if _dungeon_alive_count() == 0:
			dungeon_cleared = garden_stage
			if garden_stage >= GameData.GARDEN_STAGE_COUNT:
				garden_phase = "done"
				_finish_dungeon(true)
				return
			player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.12)
			player.mp = minf(player.max_mp, player.mp + player.max_mp * 0.18)
			_open_garden_blessings()

func _open_garden_blessings(force_ids: Array = []) -> void:
	if force_ids.size() >= 3:
		garden_choices = [str(force_ids[0]), str(force_ids[1]), str(force_ids[2])]
	else:
		var pool: Array = []
		for b in GameData.GARDEN_BLESSINGS:
			pool.append(str(b["id"]))
		for i in range(pool.size() - 1, 0, -1):
			var j: int = randi() % (i + 1)
			var tmp = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
		garden_choices = [pool[0], pool[1], pool[2]]
	garden_phase = "blessing"
	garden_pick_t = GameData.GARDEN_AUTO_DELAY
	fx.popup(player.pos + Vector2(0, -3.4), "영험한 기운 선택!", Color(0.82, 0.68, 1.0), 34, true)
	fx.ring(player.pos, 1.5, Color(0.78, 0.58, 1.0), 0.6, 0.24, 2.4)
	Sfx.play("shrine_buff", -2.0, 1.12)
	if hud != null:
		if player.garden_auto:
			hud.toast("영험한 기운 3장 — AUTO 최적 선택 대기 중...", Color(0.82, 0.68, 1.0))
		else:
			hud.toast("영험한 기운 3장 중 1장을 선택하세요!", Color(0.82, 0.68, 1.0))

func garden_choice_defs() -> Array:
	var out: Array = []
	for id in garden_choices:
		out.append(GameData.garden_blessing_by_id(str(id)))
	return out

func garden_best_blessing_index() -> int:
	var best := -1
	var best_s := -999999.0
	for i in garden_choices.size():
		var b: Dictionary = GameData.garden_blessing_by_id(str(garden_choices[i]))
		var sc: float = GameData.garden_blessing_score(b, garden_counts)
		if sc > best_s:
			best_s = sc
			best = i
	return best

func garden_auto_choose() -> bool:
	if garden_phase != "blessing":
		return false
	var idx: int = garden_best_blessing_index()
	if idx < 0:
		return false
	return garden_pick_blessing(idx)

func garden_pick_blessing(idx: int) -> bool:
	if garden_phase != "blessing" or idx < 0 or idx >= garden_choices.size():
		return false
	var bid: String = str(garden_choices[idx])
	apply_garden_blessing(bid)
	garden_choices = []
	garden_phase = "rest"
	garden_rest = GameData.GARDEN_REST_TIME
	garden_picks += 1
	return true

func apply_garden_blessing(bid: String) -> bool:
	var b: Dictionary = GameData.garden_blessing_by_id(bid)
	if b.is_empty():
		return false
	garden_counts[bid] = int(garden_counts.get(bid, 0)) + 1
	var v: float = float(b["value"])
	var extra: Dictionary = b.get("extra", {})
	match str(b["stat"]):
		"combo_mult":
			player.garden_combo_mult += v
		"lifesteal":
			player.garden_lifesteal = minf(0.6, player.garden_lifesteal + v)
		"cdr":
			player.garden_cdr = minf(0.7, player.garden_cdr + v)
		"chain_chance":
			player.garden_chain_chance = minf(0.9, player.garden_chain_chance + v)
			player.garden_chain_targets += int(b.get("targets", 2))
		"attack_pct":
			player.garden_atk_pct += v
		"hp_pct":
			player.garden_hp_pct += v
		"crit":
			player.garden_crit_add += v
		"crit_dmg":
			player.garden_crit_mult_add += v
		"skill_dmg":
			player.garden_skill_mult_add += v
		"ult_gain":
			player.garden_ult_gain_add += v
		"dmg_reduce":
			player.garden_dmg_reduce = minf(0.6, player.garden_dmg_reduce + v)
		"move_pct":
			player.garden_move_pct += v
	if extra.has("ult_mult"):
		player.garden_ult_mult_add += float(extra["ult_mult"])
	if extra.has("dodge_cd"):
		player.garden_dodge_cd = minf(0.6, player.garden_dodge_cd + float(extra["dodge_cd"]))
	var old_max: float = player.max_hp
	player.recalc()
	if str(b["stat"]) == "hp_pct":
		player.hp = minf(player.max_hp, player.hp + maxf(player.max_hp * 0.20, player.max_hp - old_max))
	var col: Color = b.get("color", Color(0.82, 0.68, 1.0))
	fx.popup(player.pos + Vector2(0, -3.2), "기운 획득 · %s" % str(b["name"]), col, 30, true)
	fx.ring(player.pos, 1.4, col, 0.5, 0.2, 2.4)
	fx.sparks(player.pos + Vector2(0, -1.5), col, 14, 5.5, 0.24, true)
	Sfx.play("shrine_buff", -2.0, 1.18)
	if hud != null:
		hud.toast("영험한 기운 [%s] — %s (중첩 %d)" % [str(b["name"]), str(b["desc"]), int(garden_counts[bid])], col)
	return true

func garden_mods_summary() -> String:
	if garden_counts.is_empty():
		return "기운 없음"
	var parts: Array = []
	for bid in garden_counts.keys():
		var bd: Dictionary = GameData.garden_blessing_by_id(str(bid))
		parts.append("%s×%d" % [str(bd.get("name", bid)), int(garden_counts[bid])])
	return " · ".join(parts)

func garden_blessing_count(bid: String) -> int:
	return int(garden_counts.get(bid, 0))

# ---- 필드 정예 요괴(네임드) ----

func _named_elite_count() -> int:
	var n := 0
	for m in monsters:
		if is_instance_valid(m) and m.alive and m.is_named_elite:
			n += 1
	return n

func _elite_period() -> float:
	return GameData.ELITE_SPAWN_PERIOD_MIRROR if zone_id == "mirror" else GameData.ELITE_SPAWN_PERIOD

func _zone_elite_kinds(zd: Dictionary) -> Array:
	var out: Array = []
	for sp in zd.get("spots", []):
		var k: String = str(sp.get("kind", ""))
		if GameData.MONSTERS.has(k) and not bool(GameData.MONSTERS[k].get("boss", false)) and not out.has(k):
			out.append(k)
	return out

func spawn_named_elite(kind: String = "", at: Vector2 = Vector2.INF) -> Monster:
	if in_dungeon() or zone_id == "village":
		return null
	var zd: Dictionary = GameData.ZONES.get(zone_id, {})
	var kinds: Array = _zone_elite_kinds(zd)
	if kind == "" or not GameData.MONSTERS.has(kind):
		kind = str(kinds[randi() % kinds.size()]) if kinds.size() > 0 else "kid"
	var pr: Rect2 = play_rect()
	var p: Vector2 = at
	if p == Vector2.INF:
		var a := randf() * TAU
		var r := randf_range(3.6, 5.4)
		p = player.pos + Vector2(cos(a), sin(a) * 0.75) * r
		p.x = clampf(p.x, pr.position.x + 1.4, pr.end.x - 1.4)
		p.y = clampf(p.y, pr.position.y + 1.4, pr.end.y - 1.4)
	var lvl: int = _zone_monster_level(zd)
	var hp_mul := 1.0
	var atk_mul := 1.0
	if bool(zd.get("mirror", false)):
		hp_mul = 1.0 + 0.55 * float(mirror_stage - 1)
		atk_mul = 1.0 + 0.16 * float(mirror_stage - 1)
	var m := Monster.new()
	m.setup(self, kind, lvl, p, hp_mul, atk_mul)
	m.mark_named_elite(GameData.elite_name_for(kind))
	add_child(m)
	monsters.append(m)
	named_elite_total += 1
	elite_spawn_t = _elite_period()
	var gcol := Color(1.0, 0.82, 0.32)
	fx.ring(p, 1.8, gcol, 0.7, 0.32, 2.8)
	fx.glow(p, 3.6, gcol, 0.6)
	fx.pillar(p, 1.1, gcol, 0.6, 5.2)
	fx.popup(p + Vector2(0, -m.height - 0.6), "정예 출현 · %s" % m.mname, gcol, 30, true)
	add_shake(0.5)
	Sfx.play("gong", -5.0, 1.25)
	if hud != null:
		hud.toast("정예 요괴 [%s] 출현! 금빛 링 · HP ×4 · 주황 장판 스킬 예고를 피하세요" % m.mname, gcol)
	return m

func _update_relic_node_pos(delta: float) -> void:
	if relic_node == null or not is_instance_valid(relic_node):
		return
	relic_anim_t += delta
	var vis: bool = relic_state == "pedestal" or relic_state == "dropped" or relic_state == "carried"
	relic_node.visible = vis
	if not vis:
		return
	var base_pos := Vector2.ZERO
	var core_y := 2.35
	var sc := 1.0
	if relic_state == "carried":
		if relic_carrier is String:
			base_pos = player.pos
		elif relic_carrier is BattleUnit and is_instance_valid(relic_carrier):
			base_pos = (relic_carrier as BattleUnit).pos
		else:
			base_pos = relic_pos
		core_y = 4.55
		sc = 0.68
	elif relic_state == "dropped":
		base_pos = relic_pos
		core_y = 1.15
		sc = 0.9
	else:
		base_pos = relic_pos
		core_y = 2.35 + sin(relic_anim_t * 2.2) * 0.16
	relic_node.position = Vector3(base_pos.x, 0.0, base_pos.y)
	var golden: bool = relic_type == "golden"
	if relic_core != null and is_instance_valid(relic_core):
		relic_core.position = Vector3(0, core_y, 0)
		relic_core.scale = Vector3.ONE * sc * (1.28 if golden else 1.0)
		var cm := relic_core.material_override
		if cm is StandardMaterial3D:
			var gc: Color = Color(1.0, 0.78, 0.2) if golden else Color(1.0, 0.86, 0.42)
			(cm as StandardMaterial3D).albedo_color = gc
			(cm as StandardMaterial3D).emission = gc
	var orb := relic_node.get_node_or_null("orbit")
	if orb != null:
		orb.position = Vector3(0, core_y, 0)
		orb.rotation.z += delta * (4.0 if golden else 2.2)
		orb.scale = Vector3.ONE * sc * (1.2 if golden else 1.0)
	var rl := relic_node.get_node_or_null("RelicLight")
	if rl != null:
		rl.position = Vector3(0, core_y, 0)
		if rl is OmniLight3D:
			(rl as OmniLight3D).light_color = Color(1.0, 0.76, 0.22) if golden else Color(1.0, 0.86, 0.45)
	var lbl := relic_node.get_child(relic_node.get_child_count() - 1)
	if lbl is Label3D:
		(lbl as Label3D).position = Vector3(0, core_y + (2.2 if relic_state == "carried" else 1.2), 0)
		(lbl as Label3D).text = "황금 신기" if golden else "여명 신기"
		(lbl as Label3D).modulate = Color(1.0, 0.82, 0.28) if golden else Color(1.0, 0.9, 0.55)

func _tick_arena_extras(delta: float) -> void:
	# 유효 요원 정리
	var i := arena_units.size() - 1
	while i >= 0:
		var u = arena_units[i]
		if not is_instance_valid(u) or u.is_queued_for_deletion():
			arena_units.remove_at(i)
		i -= 1
	if in_defense():
		if arena_lantern_core != null and is_instance_valid(arena_lantern_core):
			var pulse: float = 1.0 + 0.06 * sin(relic_anim_t * 3.0)
			arena_lantern_core.scale = arena_lantern_core.scale.lerp(Vector3.ONE * pulse, clampf(10.0 * delta, 0.0, 1.0))
		if arena_repair_node != null and is_instance_valid(arena_repair_node) and arena_repair_active:
			arena_repair_node.position.y = sin(relic_anim_t * 3.2) * 0.12
		relic_anim_t += delta
	elif in_relic():
		if relic_state == "carried":
			if relic_carrier is String:
				relic_pos = player.pos
			elif relic_carrier is BattleUnit and is_instance_valid(relic_carrier):
				relic_pos = (relic_carrier as BattleUnit).pos
		relic_anim_t += delta
	_update_relic_node_pos(delta)

# =====================================================================
#  v0.6.0 — 결계지 수호전: 180초 다단계(1~10) · 성소 2곳 · 보호막/수리 · 관문장/보스
# =====================================================================

func _tick_arena_defense(delta: float) -> void:
	dungeon_time = maxf(0.0, dungeon_time - delta)
	arena_elapsed += delta
	if arena_lantern_hp <= 0.0:
		_finish_dungeon(false)
		return
	var stage_i: int = arena_defense_stage
	var sd: Dictionary = GameData.defense_stage(stage_i)
	arena_buff_atk_t = maxf(0.0, arena_buff_atk_t - delta)
	arena_buff_heal_t = maxf(0.0, arena_buff_heal_t - delta)
	# 석등 보호막 재생 (4초 무피해 후 초당 8%)
	arena_lantern_last_hit_t += delta
	if arena_lantern_shield < arena_lantern_shield_max and arena_lantern_last_hit_t >= GameData.ARENA_LANTERN_SHIELD_REGEN_DELAY:
		arena_lantern_shield = minf(arena_lantern_shield_max, arena_lantern_shield + arena_lantern_shield_max * GameData.ARENA_LANTERN_SHIELD_REGEN_PER_SEC * delta)
	# 석등 근처 수리 채널 (초당 2% 회복)
	if not player.dead and player.pos.distance_to(arena_lantern_pos) <= GameData.ARENA_LANTERN_REPAIR_RANGE:
		arena_repair_channel += delta
		if arena_repair_channel >= 1.0:
			arena_repair_channel -= 1.0
			var heal_hp: float = arena_lantern_max * GameData.ARENA_LANTERN_REPAIR_CHANNEL_PCT
			arena_lantern_hp = minf(arena_lantern_max, arena_lantern_hp + heal_hp)
			fx.popup(arena_lantern_pos + Vector2(randf_range(-0.8, 0.8), -4.4), "수리 +%d" % int(round(heal_hp)), Color(0.72, 0.95, 1.0), 20, false)
			Sfx.play("repair", -9.0, 1.05)
	else:
		arena_repair_channel = 0.0
	# 수리 영석 스폰 / 획득
	arena_repair_t -= delta
	if not arena_repair_active and arena_repair_t <= 0.0:
		_spawn_repair_stone()
	if arena_repair_active and not player.dead and player.pos.distance_to(arena_repair_pos) <= GameData.ARENA_REPAIR_RADIUS:
		_collect_repair_stone()
	# 성소 2곳 — 30초마다 자동 점령/발동 (영역 안에 있으면 지속 +4초)
	for si in 2:
		arena_sanctum_t[si] = float(arena_sanctum_t[si]) - delta
		if float(arena_sanctum_t[si]) <= 0.0:
			_trigger_sanctum(si)
	# 웨이브 스폰
	arena_spawn_t -= delta
	if arena_spawn_t <= 0.0 and dungeon_time > 0.8:
		var waves: Array = GameData.ARENA_DEFENSE_WAVES
		var wks: Array = waves[arena_wave_n % waves.size()]
		var lv: int = maxi(1, player.level + 2 * (stage_i - 1))
		var gate_start: int = arena_wave_n % 3
		var hp_mul: float = float(sd["enemy"]) * (1.0 + 0.03 * float(arena_wave_n))
		for si in wks.size():
			var gate_i: int = (gate_start + si) % 3
			var gp: Vector2 = GameData.ARENA_DEFENSE_GATES[gate_i]
			var sp: Vector2 = gp
			if gate_i == 2:
				sp.x = clampf(gp.x + (float(si) - float(wks.size() - 1) * 0.5) * 1.3, -4.5, 4.5)
				sp.y = gp.y + 0.4
			else:
				sp.x = gp.x + (-0.4 if gate_i == 0 else 0.4)
				sp.y = clampf(gp.y + (float(si) - float(wks.size() - 1) * 0.5) * 1.2, -4.6, 3.6)
			var m: Monster = _spawn_dungeon_monster(str(wks[si]), sp, lv, hp_mul)
			m.siege_mode = true
			m.aggro = true
		arena_wave_n += 1
		arena_spawn_t = GameData.ARENA_DEFENSE_WAVE_EVERY
		var gcol: Color = [Color(0.55, 0.85, 1.0), Color(0.62, 0.9, 0.75), Color(0.9, 0.7, 1.0)][gate_start]
		fx.ring(GameData.ARENA_DEFENSE_GATES[gate_start], 1.3, gcol, 0.5, 0.22, 2.6)
		fx.pillar(GameData.ARENA_DEFENSE_GATES[gate_start], 0.9, gcol, 0.5, 4.2)
		Sfx.play("boss_roar", -8.0, 1.35)
		if hud != null and (arena_wave_n == 1 or arena_wave_n % 5 == 0):
			hud.toast("결계지 수호전 %d단계 — 웨이브 %d! 3방향 관문에서 요괴가 몰려옵니다" % [stage_i, arena_wave_n], Color(0.72, 0.9, 1.0))
	# 중간 정예 관문장 (경과 90초)
	if not arena_elite_spawned and arena_elapsed >= GameData.ARENA_DEFENSE_ELITE_AT:
		arena_elite_spawned = true
		_spawn_defense_elite(stage_i, sd)
	# 마지막 30초 — 거대 문파 보스 난입
	if not arena_boss_spawned and dungeon_time <= GameData.ARENA_DEFENSE_BOSS_AT:
		arena_boss_spawned = true
		_spawn_defense_boss(stage_i, sd)
	if dungeon_time <= 0.0 and arena_lantern_hp > 0.0:
		dungeon_cleared = 1
		_finish_dungeon(true)

func _spawn_defense_elite(stage_i: int, sd: Dictionary) -> void:
	var gate_i: int = stage_i % 3
	var gp: Vector2 = GameData.ARENA_DEFENSE_GATES[gate_i]
	var lv: int = maxi(1, player.level + 2 * (stage_i - 1))
	var m: Monster = _spawn_dungeon_monster(GameData.ARENA_DEFENSE_ELITE_KIND, gp + Vector2(0.0, 0.6), lv + 1, float(sd["enemy"]) * 3.2)
	m.is_elite = true
	m.mname = str(GameData.ARENA_DEFENSE_ELITE_NAMES[(stage_i - 1) % GameData.ARENA_DEFENSE_ELITE_NAMES.size()])
	m.siege_mode = true
	m.aggro = true
	for c in m.get_children():
		if c is Label3D:
			(c as Label3D).text = m.mname
	fx.ring(m.pos, 2.0, Color(1.0, 0.55, 0.3), 0.7, 0.3, 2.8)
	fx.pillar(m.pos, 1.4, Color(1.0, 0.6, 0.3), 0.6, 6.5)
	fx.popup(m.pos + Vector2(0, -4.8), "%s 강림!" % m.mname, Color(1.0, 0.68, 0.4), 30, true)
	add_shake(0.8)
	Sfx.play("gong", -3.0, 1.1)
	if hud != null:
		hud.toast("중간 보스 — [%s]가 관문을 돌파합니다! 석등을 지키세요" % m.mname, Color(1.0, 0.68, 0.42))

func _spawn_defense_boss(stage_i: int, sd: Dictionary) -> void:
	var lv: int = maxi(1, player.level + 2 * (stage_i - 1))
	var m: Monster = _spawn_dungeon_monster(GameData.ARENA_DEFENSE_BOSS_KIND, Vector2(0.0, -5.2), lv + 2, float(sd["enemy"]) * 1.6)
	m.mname = GameData.ARENA_DEFENSE_BOSS_NAME
	m.is_boss = true
	m.siege_mode = true
	m.aggro = true
	for c in m.get_children():
		if c is Label3D:
			(c as Label3D).text = m.mname
	fx.ring(m.pos, 2.6, Color(1.0, 0.35, 0.25), 0.9, 0.45, 3.2)
	fx.glow(m.pos, 6.0, Color(1.0, 0.3, 0.2), 0.8)
	fx.pillar(m.pos, 2.0, Color(1.0, 0.45, 0.25), 0.8, 8.5)
	fx.popup(m.pos + Vector2(0, -7.6), "거대 문파 보스 난입!", Color(1.0, 0.5, 0.35), 38, true)
	add_shake(1.4)
	Sfx.play("gong", 0.0, 0.85)
	Sfx.play("boss_roar", -1.0, 0.9)
	if hud != null:
		hud.toast("마지막 30초! [%s] 난입 — 석등을 사수하세요!" % m.mname, Color(1.0, 0.5, 0.35))
		hud.flash_screen(Color(1.0, 0.4, 0.3, 0.25), 0.3)

func _trigger_sanctum(si: int) -> void:
	arena_sanctum_t[si] = GameData.ARENA_SANCTUM_PERIOD
	arena_sanctum_count[si] = int(arena_sanctum_count[si]) + 1
	var pos: Vector2 = GameData.ARENA_SANCTUM_POS[si]
	var in_aura: bool = not player.dead and player.pos.distance_to(pos) <= GameData.ARENA_SANCTUM_RADIUS + 0.5
	var bonus: float = 4.0 if in_aura else 0.0
	if si == 0:
		var dur: float = GameData.ARENA_SANCTUM_ATK_TIME + bonus
		arena_buff_atk_t = dur
		player.buff_atk = maxf(player.buff_atk, GameData.ARENA_SANCTUM_ATK_BUFF)
		player.buff_t = maxf(player.buff_t, dur)
		fx.ring(pos, 3.4, Color(1.0, 0.58, 0.28), 0.7, 0.3, 2.8)
		fx.pillar(pos, 1.5, Color(1.0, 0.62, 0.3), 0.6, 6.5)
		fx.popup(pos + Vector2(0, -3.8), "공격의 성소 발동!", Color(1.0, 0.72, 0.38), 28, true)
		if hud != null:
			hud.toast("공격의 성소 — 아군 전체 공격력 +%d%% (%d초%s)" % [int(GameData.ARENA_SANCTUM_ATK_BUFF * 100.0), int(dur), " · 점령 보너스" if in_aura else ""], Color(1.0, 0.7, 0.4))
		Sfx.play("shrine_buff", -2.0, 1.0)
	else:
		var dur2: float = GameData.ARENA_SANCTUM_ATK_TIME + bonus
		arena_buff_heal_t = dur2
		var heal_l: float = arena_lantern_max * GameData.ARENA_SANCTUM_HEAL_LANTERN_PCT
		arena_lantern_hp = minf(arena_lantern_max, arena_lantern_hp + heal_l)
		arena_lantern_shield = arena_lantern_shield_max
		if not player.dead:
			player.heal_amount(player.max_hp * 0.20, false)
		for u in arena_units:
			if is_instance_valid(u) and u is BattleUnit and u.alive and u.team == 0:
				u.hp = minf(u.max_hp, u.hp + u.max_hp * GameData.ARENA_SANCTUM_HEAL_ALLY_PCT)
				fx.ring(u.pos, 1.1, Color(0.55, 0.95, 0.7), 0.4, 0.18, 2.2)
		fx.ring(pos, 3.4, Color(0.45, 0.95, 0.68), 0.7, 0.3, 2.8)
		fx.pillar(pos, 1.5, Color(0.5, 0.95, 0.7), 0.6, 6.5)
		fx.popup(pos + Vector2(0, -3.8), "회복의 성소 발동!", Color(0.6, 0.98, 0.76), 28, true)
		if hud != null:
			hud.toast("회복의 성소 — 석등 +%d%% · 보호막 회복 · 아군 전체 치유" % int(GameData.ARENA_SANCTUM_HEAL_LANTERN_PCT * 100.0), Color(0.6, 0.98, 0.76))
		Sfx.play("shrine_buff", -2.0, 1.15)

func _spawn_repair_stone() -> void:
	arena_repair_t = GameData.ARENA_REPAIR_PERIOD
	var pts: Array = [Vector2(-6.4, 0.4), Vector2(6.4, 0.4), Vector2(0.0, -3.6), Vector2(-3.6, 4.0), Vector2(3.6, 4.0)]
	arena_repair_pos = pts[randi() % pts.size()]
	arena_repair_active = true
	if arena_repair_node != null and is_instance_valid(arena_repair_node):
		arena_repair_node.queue_free()
	var root := Node3D.new()
	root.position = Vector3(arena_repair_pos.x, 0.0, arena_repair_pos.y)
	if stage != null:
		stage.add_child(root)
	else:
		add_child(root)
	_add_cyl(root, 0.24, 0.38, 0.9, Vector3(0, 0.45, 0), Color(0.5, 0.85, 1.0), 8, 1.2)
	_add_sphere(root, 0.22, Vector3(0, 1.1, 0), Color(0.75, 0.96, 1.0), 1.8)
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 0.88, 1.0)
	l.light_energy = 1.3
	l.omni_range = 5.0
	l.position = Vector3(0, 1.2, 0)
	root.add_child(l)
	arena_repair_node = root
	fx.ring(arena_repair_pos, 1.2, Color(0.55, 0.88, 1.0), 0.5, 0.2, 2.2)
	Sfx.play("repair", -5.0, 1.2)
	if hud != null:
		hud.toast("수리 영석 등장! 밟으면 수호 석등 +%d%% · 보호막 완충" % int(GameData.ARENA_REPAIR_HEAL_PCT * 100.0), Color(0.65, 0.9, 1.0))

func _collect_repair_stone() -> void:
	arena_repair_active = false
	arena_repair_t = GameData.ARENA_REPAIR_PERIOD
	if arena_repair_node != null and is_instance_valid(arena_repair_node):
		arena_repair_node.queue_free()
	arena_repair_node = null
	var heal_amt: float = arena_lantern_max * GameData.ARENA_REPAIR_HEAL_PCT
	arena_lantern_hp = minf(arena_lantern_max, arena_lantern_hp + heal_amt)
	arena_lantern_shield = arena_lantern_shield_max
	var pos: Vector2 = arena_repair_pos
	fx.ring(pos, 1.6, Color(0.6, 0.92, 1.0), 0.5, 0.22, 2.4)
	fx.popup(arena_lantern_pos + Vector2(0, -4.6), "석등 수리 +%d!" % int(round(heal_amt)), Color(0.7, 0.95, 1.0), 26, true)
	Sfx.play("repair", -3.0, 1.0)
	if hud != null:
		hud.toast("수리 영석 획득 — 수호 석등 +%d%% · 보호막 완충!" % int(GameData.ARENA_REPAIR_HEAL_PCT * 100.0), Color(0.65, 0.92, 1.0))

func _tick_arena_relic(delta: float) -> void:
	dungeon_time = maxf(0.0, dungeon_time - delta)
	arena_elapsed += delta
	relic_pickup_lock = maxf(0.0, relic_pickup_lock - delta)
	relic_shrine_speed_t = maxf(0.0, relic_shrine_speed_t - delta)
	relic_shrine_shield_t = maxf(0.0, relic_shrine_shield_t - delta)
	for si in 2:
		relic_shrine_cd[si] = maxf(0.0, float(relic_shrine_cd[si]) - delta)
		if float(relic_shrine_cd[si]) <= 0.0 and not player.dead:
			var spos: Vector2 = GameData.ARENA_SHRINE_SPEED_POS if si == 0 else GameData.ARENA_SHRINE_SHIELD_POS
			if player.pos.distance_to(spos) <= GameData.ARENA_SHRINE_RADIUS:
				_trigger_relic_shrine(si)
	# 경기 중반(90초) — 중앙에 황금 신기(2점) 1회 등장
	if not relic_golden_spawned and arena_elapsed >= GameData.ARENA_RELIC_GOLDEN_AT:
		relic_golden_spawned = true
		if relic_state == "pedestal":
			relic_type = "golden"
			_announce_golden_relic()
		else:
			relic_golden_pending = true
			if hud != null:
				hud.toast("황금 신기 출현 예고 — 현재 신기 반납 후 중앙에 2점짜리 황금 신기가 나타납니다!", Color(1.0, 0.8, 0.3))
	if relic_state == "respawning":
		relic_respawn_t -= delta
		if relic_respawn_t <= 0.0:
			_arena_relic_respawn()
	elif relic_state == "dropped":
		relic_drop_age += delta
		if relic_drop_age > GameData.ARENA_RELIC_RETURN:
			_arena_relic_reset("%s 중앙 점령석으로 돌아갔습니다" % ("황금 신기가" if relic_type == "golden" else "여명 신기가"))
	if not player.dead and not player_carry and relic_pickup_lock <= 0.0 and (relic_state == "pedestal" or relic_state == "dropped"):
		if player.pos.distance_to(relic_pos) < 1.6:
			arena_relic_pickup("player")
	if player_carry and not player.dead:
		var home0: Vector2 = GameData.ARENA_TEAMS[0]["altar"]
		if player.pos.distance_to(home0) < 1.8:
			arena_relic_deliver(0)
	if _arena_relic_max_score() >= GameData.ARENA_RELIC_SCORE or dungeon_time <= 0.0:
		dungeon_cleared = _arena_relic_max_score()
		_finish_dungeon(true)

func _announce_golden_relic() -> void:
	fx.ring(relic_pos, 2.2, Color(1.0, 0.8, 0.25), 0.8, 0.35, 3.0)
	fx.pillar(relic_pos, 1.4, Color(1.0, 0.82, 0.3), 0.7, 7.5)
	fx.glow(relic_pos, 4.0, Color(1.0, 0.8, 0.3), 0.7)
	fx.popup(relic_pos + Vector2(0, -4.0), "황금 신기 등장! (2점)", Color(1.0, 0.82, 0.3), 32, true)
	add_shake(0.6)
	Sfx.play("golden_relic", -1.0, 1.0)
	if hud != null:
		hud.toast("◆ 황금 신기 등장! ◆ 중앙 점령석 — 반납 시 2점!", Color(1.0, 0.84, 0.3))
		hud.flash_screen(Color(1.0, 0.82, 0.3, 0.22), 0.3)

func _trigger_relic_shrine(si: int) -> void:
	relic_shrine_cd[si] = GameData.ARENA_SHRINE_CD
	var pos: Vector2 = GameData.ARENA_SHRINE_SPEED_POS if si == 0 else GameData.ARENA_SHRINE_SHIELD_POS
	if si == 0:
		relic_shrine_speed_t = GameData.ARENA_SHRINE_BUFF_TIME
		fx.ring(pos, 2.6, Color(0.45, 0.85, 1.0), 0.6, 0.28, 2.6)
		fx.pillar(pos, 1.2, Color(0.5, 0.88, 1.0), 0.55, 5.5)
		fx.popup(pos + Vector2(0, -3.4), "신속의 가호! 이동속도 +%d%%" % int(GameData.ARENA_SHRINE_SPEED_BONUS * 100.0), Color(0.6, 0.9, 1.0), 24, true)
		Sfx.play("shrine_buff", -3.0, 1.3)
	else:
		relic_shrine_shield_t = GameData.ARENA_SHRINE_BUFF_TIME
		player.shield_hp = maxf(player.shield_hp, player.max_hp * 0.35)
		player.shield_t = GameData.ARENA_SHRINE_BUFF_TIME
		fx.ring(pos, 2.6, Color(0.72, 0.95, 0.75), 0.6, 0.28, 2.6)
		fx.pillar(pos, 1.2, Color(0.75, 0.97, 0.8), 0.55, 5.5)
		fx.popup(pos + Vector2(0, -3.4), "수호의 가호! 보호막 + 피해 감소", Color(0.75, 0.97, 0.8), 24, true)
		Sfx.play("shrine_buff", -3.0, 1.05)

func player_speed_mult() -> float:
	if in_relic() and relic_shrine_speed_t > 0.0:
		return 1.0 + GameData.ARENA_SHRINE_SPEED_BONUS
	return 1.0

func _arena_relic_max_score() -> int:
	var m := 0
	for s in arena_scores:
		m = maxi(m, int(s))
	return m

## 아군(여명 문파) 순위 — 0=1위. 나보다 점수가 높은 팀 수 (동점이면 상위 팀은 없음)
func _arena_relic_rank() -> int:
	var rank := 0
	var my: int = int(arena_scores[0])
	for i in range(1, 4):
		if int(arena_scores[i]) > my:
			rank += 1
	return rank

func _relic_carrier_team() -> int:
	if relic_carrier is BattleUnit:
		return int((relic_carrier as BattleUnit).team)
	return 0

func arena_relic_pickup(who) -> bool:
	if relic_state != "pedestal" and relic_state != "dropped":
		return false
	if relic_pickup_lock > 0.0:
		return false
	var rname: String = "황금 신기" if relic_type == "golden" else "여명 신기"
	var rcol: Color = Color(1.0, 0.8, 0.25) if relic_type == "golden" else Color(1.0, 0.86, 0.42)
	if who is BattleUnit:
		var u = who
		if not is_instance_valid(u) or not u.alive or u.carrying:
			return false
		u.carrying = true
		relic_state = "carried"
		relic_carrier = u
		relic_pos = u.pos
		fx.ring(u.pos, 1.2, rcol, 0.45, 0.2, 2.2)
		fx.popup(u.pos + Vector2(0, -3.4), "%s 획득!" % rname, GameData.ARENA_TEAMS[u.team]["color"] if relic_type != "golden" else rcol, 22, true)
		Sfx.play("golden_relic" if relic_type == "golden" else "talisman", -4.0, 1.15)
		return true
	# 플레이어("player")
	if player.dead or player_carry:
		return false
	player_carry = true
	relic_state = "carried"
	relic_carrier = "player"
	relic_pos = player.pos
	player.carry_slow = GameData.ARENA_RELIC_SPEED
	fx.ring(player.pos, 1.4, rcol, 0.5, 0.22, 2.4)
	fx.pillar(player.pos, 0.9, Color(1.0, 0.86, 0.45), 0.5, 5.0)
	fx.popup(player.pos + Vector2(0, -4.2), "%s 획득!" % rname, Color(1.0, 0.88, 0.45), 30, true)
	Sfx.play("golden_relic" if relic_type == "golden" else "talisman", -1.0, 1.2)
	if hud != null:
		hud.flash_screen(Color(1.0, 0.86, 0.42, 0.24), 0.25)
		var sc_txt: String = "반납 시 2점!" if relic_type == "golden" else "반납 시 1점"
		hud.toast("%s 획득! 아군 제단으로 운반하세요 (%s · 이속 %d%% · 피격 시 드랍)" % [rname, sc_txt, int(GameData.ARENA_RELIC_SPEED * 100.0)], Color(1.0, 0.86, 0.45))
	return true

func arena_relic_drop(carrier) -> void:
	if relic_state != "carried":
		return
	if relic_carrier != carrier:
		return
	var drop_pos: Vector2 = relic_pos
	if carrier is String:
		drop_pos = player.pos
		player_carry = false
		player.carry_slow = 1.0
	elif carrier is BattleUnit and is_instance_valid(carrier):
		drop_pos = (carrier as BattleUnit).pos
		(carrier as BattleUnit).carrying = false
	relic_carrier = null
	relic_state = "dropped"
	relic_pos = drop_pos
	relic_pickup_lock = GameData.ARENA_RELIC_DROP_LOCK
	relic_drop_age = 0.0
	fx.ring(drop_pos, 1.2, Color(1.0, 0.55, 0.35), 0.45, 0.22, 2.4)
	fx.sparks(drop_pos, Color(1.0, 0.82, 0.42), 14, 5.0, 0.24, true)
	fx.popup(drop_pos + Vector2(0, -3.0), "신기 드랍!", Color(1.0, 0.68, 0.42), 28, true)
	Sfx.play("slam", -4.0, 1.2)
	if carrier is String and hud != null:
		hud.toast("피격으로 %s를 떨어뜨렸습니다! 다시 주우세요" % ("황금 신기" if relic_type == "golden" else "여명 신기"), Color(1.0, 0.68, 0.45))

func arena_relic_deliver(team: int) -> void:
	if relic_state != "carried":
		return
	var team_i: int = clampi(team, 0, 3)
	if _relic_carrier_team() != team_i:
		return
	var was_golden: bool = relic_type == "golden"
	var add_score: int = GameData.ARENA_RELIC_GOLDEN_SCORE if was_golden else 1
	arena_scores[team_i] = int(arena_scores[team_i]) + add_score
	var tcol: Color = GameData.ARENA_TEAMS[team_i]["color"]
	if relic_carrier is BattleUnit:
		(relic_carrier as BattleUnit).carrying = false
	elif relic_carrier is String:
		player_carry = false
		player.carry_slow = 1.0
	relic_carrier = null
	relic_state = "respawning"
	relic_respawn_t = GameData.ARENA_RELIC_RESPAWN
	if was_golden:
		relic_type = "normal"
		relic_golden_pending = false
	var altar: Vector2 = GameData.ARENA_TEAMS[team_i]["altar"]
	fx.ring(altar, 1.4, tcol, 0.6, 0.28, 2.8)
	fx.glow(altar, 3.2, tcol, 0.6)
	fx.pillar(altar, 1.2, tcol, 0.6, 6.0)
	fx.popup(altar + Vector2(0, -3.8), "%s +%d점%s!" % [str(GameData.ARENA_TEAMS[team_i]["name"]), add_score, " (황금)" if was_golden else ""], tcol.lightened(0.2), 30, true)
	Sfx.play("golden_relic" if was_golden else "levelup", -2.0, 1.15 if team_i == 0 else 0.85)
	if team_i == 0:
		add_shake(0.6)
		if hud != null:
			hud.flash_screen(Color(tcol.r, tcol.g, tcol.b, 0.28), 0.3)
			hud.toast("◆ 여명 문파 득점! (%d점) ◆ %s반납 완료" % [int(arena_scores[0]), "황금 신기 " if was_golden else ""], tcol)
	else:
		if hud != null:
			hud.toast("%s 득점 (%d점) — 여명 %d : 청람 %d : 적화 %d : 묵야 %d" % [str(GameData.ARENA_TEAMS[team_i]["name"]), int(arena_scores[team_i]), int(arena_scores[0]), int(arena_scores[1]), int(arena_scores[2]), int(arena_scores[3])], tcol)

func _arena_relic_respawn() -> void:
	relic_state = "pedestal"
	relic_pos = GameData.ARENA_RELIC_POS
	relic_carrier = null
	relic_pickup_lock = 0.0
	relic_drop_age = 0.0
	if relic_golden_pending:
		relic_golden_pending = false
		relic_type = "golden"
		_announce_golden_relic()
		return
	fx.ring(relic_pos, 1.6, Color(1.0, 0.85, 0.42), 0.6, 0.24, 2.6)
	fx.pillar(relic_pos, 1.0, Color(1.0, 0.86, 0.45), 0.6, 6.0)
	if hud != null:
		hud.toast("여명 신기가 중앙 점령석에 다시 나타났습니다!", Color(1.0, 0.86, 0.45))
	Sfx.play("talisman", -3.0, 1.3)

func _arena_relic_reset(msg: String) -> void:
	relic_state = "pedestal"
	relic_pos = GameData.ARENA_RELIC_POS
	relic_carrier = null
	relic_pickup_lock = 0.0
	relic_drop_age = 0.0
	fx.ring(relic_pos, 1.4, Color(1.0, 0.85, 0.42), 0.5, 0.22, 2.4)
	if hud != null and msg != "":
		hud.toast(msg, Color(1.0, 0.86, 0.45))

func on_battle_unit_killed(unit: BattleUnit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var pos: Vector2 = unit.pos
	var tcol: Color = unit.team_color
	fx.sparks(pos, tcol.lightened(0.2), 14, 6.0, 0.24, true)
	fx.ring(pos, 1.2, tcol, 0.4, 0.2, 2.4)
	fx.popup(pos + Vector2(0, -3.2), "%s 격파!" % ("문파 동료" if unit.is_ally else "적 요원"), tcol.lightened(0.2), 22, false)
	Sfx.play("death", -4.0, 1.1)
	if unit.carrying:
		arena_relic_drop(unit)
		unit.carrying = false
	if not is_arena():
		return
	var team: int = unit.team
	var role: String = unit.role
	var side: float = unit.guard_side
	var resp: float = 7.0 if (in_defense() or in_trial()) else 5.5
	var spawn_pos: Vector2 = arena_lantern_pos + Vector2(side * 4.2, 1.2)
	if in_relic():
		var home: Vector2 = GameData.ARENA_TEAMS[team]["altar"]
		spawn_pos = home + Vector2(side * 1.2, -0.9)
	elif in_trial():
		spawn_pos = Vector2(side * 2.6, 2.6)
	_later(resp, self, "_arena_respawn_unit", [team, role, spawn_pos, side])

func _arena_respawn_unit(team: int, role: String, pos: Vector2, side: float) -> void:
	if not is_arena():
		return
	if (in_defense() or in_trial()) and team != 0:
		return
	var u: BattleUnit = arena_spawn_unit(team, role, pos, side)
	if u != null and team == 0 and (in_defense() or in_trial()) and hud != null:
		hud.toast("문파 동료가 가호로 다시 합류했습니다!", Color(1.0, 0.86, 0.5))

## AI 요원 간의 공격 적중 (v0.6.0 — mult · 성소 공격 버프 · 수호의 비석 피해 감소 · 토벌 피해 집계)
func arena_unit_hit(attacker: BattleUnit, target: Monster, mult: float = 1.0) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		return
	var dmg: float = maxf(1.0, attacker.atk * mult * randf_range(0.9, 1.1) - target.defense * 0.5)
	if attacker.team == 0 and arena_buff_atk_t > 0.0:
		dmg *= 1.0 + GameData.ARENA_SANCTUM_ATK_BUFF
	if target is BattleUnit and (target as BattleUnit).team == 0 and attacker.team != 0 and relic_shrine_shield_t > 0.0:
		dmg *= 1.0 - GameData.ARENA_SHRINE_SHIELD_REDUCE
	target.take_damage(dmg, false, attacker.pos, 2.2 if not target.is_boss else 0.0, 0.0)
	if in_trial() and target.is_boss:
		trial_ally_damage += dmg
	fx.popup(target.pos + Vector2(0, -target.height - 0.2), str(int(round(dmg))), attacker.team_color.lightened(0.25), 20, false)
	fx.sparks(target.pos, attacker.team_color, 4, 3.6, 0.16, false)
	Sfx.play("hit", -9.0, randf_range(0.95, 1.15))
	if target is BattleUnit and (target as BattleUnit).alive and (target as BattleUnit).carrying:
		arena_relic_drop(target)

func damage_lantern(dmg: float) -> void:
	if arena_lantern_hp <= 0.0:
		return
	var d: float = maxf(1.0, dmg * 0.75)
	arena_lantern_last_hit_t = 0.0
	var shield_was_active: bool = arena_lantern_shield > 0.0
	# v0.6.0 — 석등 보호막이 먼저 피해를 흡수
	if arena_lantern_shield > 0.0:
		var absorbed: float = minf(arena_lantern_shield, d)
		arena_lantern_shield -= absorbed
		d -= absorbed
		fx.popup(arena_lantern_pos + Vector2(randf_range(-0.6, 0.6), -4.6), "보호막 -%d" % int(round(absorbed)), Color(0.55, 0.85, 1.0), 20, false)
		if arena_lantern_shield <= 0.0:
			fx.ring(arena_lantern_pos, 2.0, Color(0.55, 0.85, 1.0), 0.5, 0.25, 2.6)
			fx.sparks(arena_lantern_pos + Vector2(0, 0.9), Color(0.65, 0.9, 1.0), 18, 6.0, 0.24, true)
			fx.popup(arena_lantern_pos + Vector2(0, -5.6), "보호막 파괴!", Color(0.6, 0.88, 1.0), 26, true)
			Sfx.play("shield_break", -3.0, 1.0)
		if d <= 0.0:
			Sfx.play("slam", -11.0, 1.5)
			add_shake(0.12)
			return
	elif shield_was_active:
		pass
	arena_lantern_hp = maxf(0.0, arena_lantern_hp - d)
	fx.popup(arena_lantern_pos + Vector2(randf_range(-0.6, 0.6), -4.6), "-%d" % int(round(d)), Color(1.0, 0.55, 0.45), 22, false)
	fx.sparks(arena_lantern_pos + Vector2(randf_range(-0.6, 0.6), 0.9), Color(0.6, 0.85, 1.0), 6, 4.0, 0.2, true)
	if hud != null:
		hud.damage_vignette()
	add_shake(0.22)
	Sfx.play("slam", -9.0, 1.35)
	if arena_lantern_core != null and is_instance_valid(arena_lantern_core):
		arena_lantern_core.scale = Vector3.ONE * 1.3
	if arena_lantern_hp <= 0.0:
		fx.ring(arena_lantern_pos, 2.6, Color(1.0, 0.4, 0.3), 0.8, 0.4, 3.2)
		fx.pillar(arena_lantern_pos, 2.0, Color(1.0, 0.45, 0.3), 0.8, 8.0)
		fx.popup(arena_lantern_pos + Vector2(0, -5.2), "수호 석등 파괴!", Color(1.0, 0.42, 0.35), 40, true)
		add_shake(1.4)
		Sfx.play("boss_roar", 0.0)
		if arena_lantern_core != null and is_instance_valid(arena_lantern_core):
			arena_lantern_core.visible = false

func heal_lantern(amount: float, show: bool = true) -> float:
	if arena_lantern_hp <= 0.0 or amount <= 0.0:
		return 0.0
	var before: float = arena_lantern_hp
	arena_lantern_hp = minf(arena_lantern_max, arena_lantern_hp + amount)
	var got: float = arena_lantern_hp - before
	if show and got > 0.5:
		fx.popup(arena_lantern_pos + Vector2(randf_range(-0.8, 0.8), -4.2), "+%d" % int(round(got)), Color(0.62, 0.95, 0.75), 20, false)
	return got

func arena_lantern_pct() -> float:
	return clampf(arena_lantern_hp / maxf(arena_lantern_max, 1.0), 0.0, 1.0)

func arena_lantern_shield_pct() -> float:
	return clampf(arena_lantern_shield / maxf(arena_lantern_shield_max, 1.0), 0.0, 1.0)

func _defense_enemy_count() -> int:
	var n := 0
	for m in monsters:
		if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit):
			n += 1
	return n

func _revive_arena_player() -> void:
	if not is_arena():
		return
	if player_carry:
		arena_relic_drop("player")
	player.dead = false
	player.dead_t = 0.0
	player.hp = player.max_hp * 0.7
	player.mp = player.max_mp * 0.6
	player.invuln = 2.0
	player.sprite.rotation.z = 0.0
	player.pos = Vector2(-9.4, 4.4) if in_relic() else Vector2(0.0, 3.2)
	fx.ring(player.pos, 1.8, Ui.GOLD, 0.6, 0.22, 2.6)
	fx.pillar(player.pos, 1.0, Ui.GOLD, 0.5, 5.0)
	fx.popup(player.pos + Vector2(0, -4.2), "분신의 가호!", Ui.GOLD, 30, true)
	Sfx.play("levelup", -3.0, 1.2)
	if hud != null:
		hud.toast("분신의 가호로 다시 일어났습니다! (%s 제단/석등으로 귀환)" % ("아군" if in_relic() else "수호"), Ui.GOLD)

func _try_arena_ult(any: bool = false) -> void:
	var fam: String = player.active_ult_family()
	if fam == "" or player.ult_gauge < 100.0 or player.dead:
		return
	var u: Dictionary = GameData.ULTIMATES[fam]
	var rad: float = float(u.get("radius", 6.0)) + 1.0
	var n_enemy := 0
	for m in _monsters_in_radius(player.pos, rad):
		if not m.is_ally:
			n_enemy += 1
	var need: int = 1 if any else 2
	if n_enemy >= need or (fam == "guard" and player.hp < player.max_hp * 0.5):
		cast_ult(Vector2(float(player.facing), 0))

func _try_arena_auto_attack(t: Monster, dist: float, dirn: Vector2) -> void:
	_try_arena_ult(false)
	_auto_use_skills(t, dist, dirn)
	if dist <= player.attack_range() - 0.4 and player.atk_cd <= 0.0:
		do_basic_attack(dirn)

## 결계지 수호전 AUTO — 석등 주변 방어 · 수리 영석 회수 · 성소/동료 지원
func _auto_defense(delta: float) -> void:
	player.auto_move = Vector2.ZERO
	if player.dead:
		return
	var auto_pct: int = player.potion_auto_pct
	if auto_pct > 0 and player.hp < player.max_hp * float(auto_pct) / 100.0 and player.hp_pot > 0:
		player.use_hp_potion()
	if player.mp < player.max_mp * 0.22 and player.mp_pot > 0:
		player.use_mp_potion()
	if player.dodge_cd <= 0.0 and player.dodge_t <= 0.0:
		for tp in telegraphs:
			if float(tp["t"]) <= 0.24 and float(tp["t"]) > 0.0:
				if player.pos.distance_to(tp["pos"]) <= float(tp["radius"]) + 0.35:
					var away: Vector2 = (player.pos - tp["pos"])
					if away.length() < 0.05:
						away = Vector2(randf_range(-1, 1), randf_range(-1, 1))
					player.try_dodge(away.normalized())
					break
	if dash_t > 0.0:
		return
	auto_think -= delta
	if auto_think <= 0.0:
		auto_think = 0.15
		var best: Monster = null
		var bs := 1e9
		for m in monsters:
			if is_instance_valid(m) and m.alive and not m.is_ally and not (m is BattleUnit):
				var dm: float = m.pos.distance_to(player.pos)
				if dm < 12.0:
					var near_l: float = m.pos.distance_to(arena_lantern_pos)
					var sc: float = dm + near_l * 0.35
					if m.is_boss:
						sc -= 2.0
					if sc < bs:
						bs = sc
						best = m
		auto_target = best
		_set_target(best)
	# 수리 영석이 근처면 회수 우선
	if arena_repair_active and player.pos.distance_to(arena_repair_pos) < 9.0 and arena_lantern_hp < arena_lantern_max * 0.85:
		var dr: Vector2 = arena_repair_pos - player.pos
		if dr.length() > 0.3:
			player.auto_move = dr.normalized()
			if absf(dr.x) > 0.1:
				player.facing = 1 if dr.x > 0.0 else -1
			return
	var t: Monster = auto_target
	if t != null and (not is_instance_valid(t) or not t.alive):
		t = null
		auto_target = null
		_set_target(null)
	# 석등에서 너무 멀어지지 않게 (석등 반경 10m 밖 적은 무시하고 석등 곁으로 복귀)
	if t == null or t.pos.distance_to(arena_lantern_pos) > 10.0:
		var back: Vector2 = (arena_lantern_pos + Vector2(1.8, 1.6)) - player.pos
		if back.length() > 0.6:
			player.auto_move = back.normalized()
		_try_arena_ult(true)
		return
	var d2: float = t.pos.distance_to(player.pos)
	var dirn: Vector2 = (t.pos - player.pos).normalized()
	player.aim = dirn
	if absf(dirn.x) > 0.1:
		player.facing = 1 if dirn.x > 0.0 else -1
	_try_arena_ult(false)
	_auto_use_skills(t, d2, dirn)
	var reach: float = player.attack_range() - 0.55
	if d2 > reach:
		player.auto_move = dirn
	elif player.atk_cd <= 0.0:
		do_basic_attack(dirn)

func _auto_relic(delta: float) -> void:
	player.auto_move = Vector2.ZERO
	if player.dead:
		return
	var auto_pct: int = player.potion_auto_pct
	if auto_pct > 0 and player.hp < player.max_hp * float(auto_pct) / 100.0 and player.hp_pot > 0:
		player.use_hp_potion()
	if player.mp < player.max_mp * 0.22 and player.mp_pot > 0:
		player.use_mp_potion()
	if player.dodge_cd <= 0.0 and player.dodge_t <= 0.0:
		for tp in telegraphs:
			if float(tp["t"]) <= 0.24 and float(tp["t"]) > 0.0:
				if player.pos.distance_to(tp["pos"]) <= float(tp["radius"]) + 0.35:
					var away: Vector2 = (player.pos - tp["pos"])
					if away.length() < 0.05:
						away = Vector2(randf_range(-1, 1), randf_range(-1, 1))
					player.try_dodge(away.normalized())
					break
	if dash_t > 0.0:
		return
	auto_think -= delta
	if auto_think <= 0.0:
		auto_think = 0.15
		var best_u: Monster = null
		var bd := 7.5
		for u in arena_units:
			if is_instance_valid(u) and u.alive and not u.is_ally:
				var d: float = u.pos.distance_to(player.pos)
				if d < bd:
					bd = d
					best_u = u
		auto_target = best_u
		_set_target(best_u)
	var t: Monster = auto_target
	if t != null and (not is_instance_valid(t) or not t.alive):
		t = null
		auto_target = null
		_set_target(null)
	# 1) 운반 중 → 아군 제단으로
	if player_carry:
		var home: Vector2 = GameData.ARENA_TEAMS[0]["altar"]
		var dh: Vector2 = home - player.pos
		if t != null:
			var dt0: float = t.pos.distance_to(player.pos)
			var dir_t: Vector2 = (t.pos - player.pos).normalized()
			if dt0 < 3.4:
				player.aim = dir_t
				_try_arena_auto_attack(t, dt0, dir_t)
		if dh.length() > 0.35:
			player.auto_move = dh.normalized()
			if absf(dh.x) > 0.1:
				player.facing = 1 if dh.x > 0.0 else -1
		return
	# 2) 신기 획득 가능 → 점령석/낙하 지점으로
	if relic_pickup_lock <= 0.0 and (relic_state == "pedestal" or relic_state == "dropped"):
		var dr: Vector2 = relic_pos - player.pos
		if t != null:
			var dt: float = t.pos.distance_to(player.pos)
			var dir_t2: Vector2 = (t.pos - player.pos).normalized()
			if dt < 3.4:
				player.aim = dir_t2
				_try_arena_auto_attack(t, dt, dir_t2)
		if dr.length() > 0.3:
			player.auto_move = dr.normalized()
			if absf(dr.x) > 0.1:
				player.facing = 1 if dr.x > 0.0 else -1
		return
	# 2-1) v0.6.0 — 신기 대기 시간에 외곽 버프 거점(신속의 제단 / 수호의 비석) 점령
	if relic_state == "respawning" or relic_pickup_lock > 0.0:
		for shi in 2:
			if float(relic_shrine_cd[shi]) <= 0.0:
				var shp: Vector2 = GameData.ARENA_SHRINE_SPEED_POS if shi == 0 else GameData.ARENA_SHRINE_SHIELD_POS
				if player.pos.distance_to(shp) < 7.0:
					var dsh: Vector2 = shp - player.pos
					if t != null:
						var dtc: float = t.pos.distance_to(player.pos)
						if dtc < 3.2:
							var dirc: Vector2 = (t.pos - player.pos).normalized()
							player.aim = dirc
							_try_arena_auto_attack(t, dtc, dirc)
					if dsh.length() > 0.5:
						player.auto_move = dsh.normalized()
						if absf(dsh.x) > 0.1:
							player.facing = 1 if dsh.x > 0.0 else -1
					return
	# 3) 신기 없음 → 적 요원과 교전
	if t == null:
		var dc: Vector2 = Vector2(0.0, 0.6) - player.pos
		if dc.length() > 1.2:
			player.auto_move = dc.normalized()
		_try_arena_ult(true)
		return
	var d2: float = t.pos.distance_to(player.pos)
	var dirn: Vector2 = (t.pos - player.pos).normalized()
	player.aim = dirn
	if absf(dirn.x) > 0.1:
		player.facing = 1 if dirn.x > 0.0 else -1
	_try_arena_ult(false)
	_auto_use_skills(t, d2, dirn)
	var reach: float = player.attack_range() - 0.55
	if d2 > reach:
		player.auto_move = dirn
	else:
		if player.atk_cd <= 0.0:
			do_basic_attack(dirn)

# =====================================================================
#  v0.6.0 — 보상 감소 · 이면 사냥터 · 가호 · 환전소 · 일일/주간 숙제 · 전투 BGM
# =====================================================================

func update_bgm(force: bool = false) -> void:
	var kind := "field"
	if in_dungeon() or zone_id == "mirror" or boss_alive or world_boss_alive:
		kind = "battle"
	Sfx.set_bgm(kind)

func current_reward_zone_rec() -> float:
	if zone_id == "mirror":
		return GameData.mirror_rec_power(mirror_stage)
	var zd: Dictionary = GameData.ZONES.get(zone_id, {})
	return float(zd.get("rec_power", 0.0))

func current_reward_factor() -> float:
	if in_dungeon() or zone_id == "village":
		return 1.0
	return GameData.reward_factor(player.power(), current_reward_zone_rec())

func current_reward_state() -> String:
	if in_dungeon() or zone_id == "village":
		return "normal"
	return GameData.reward_state(player.power(), current_reward_zone_rec())

## 이면 사냥터 입장 (1~20단계 · 전투력 상한 없음)
func enter_mirror(stage: int) -> bool:
	if in_dungeon():
		if hud != null:
			hud.toast("비경·문파전에서는 이면 사냥터에 입장할 수 없습니다 — 먼저 나가주세요")
		return false
	if player.dead:
		return false
	mirror_stage = clampi(stage, 1, GameData.MIRROR_MAX_STAGE)
	player.mirror_stage = mirror_stage
	if mirror_stage > player.mirror_best:
		player.mirror_best = mirror_stage
	zone_id = "mirror"
	player.pos = GameData.ZONES["mirror"]["spawn_point"]
	player.move_input = Vector2.ZERO
	player.auto_move = Vector2.ZERO
	player.vel = Vector2.ZERO
	auto_target = null
	auto_roam_t = 0.0
	guide_chest = Vector2.INF
	load_zone("mirror")
	Sfx.play("portal", -1.5)
	fx.ring(player.pos, 1.4, Color(0.78, 0.55, 1.0), 0.6, 0.2, 2.4)
	if hud != null:
		var rec: float = GameData.mirror_rec_power(mirror_stage)
		var w: String = GameData.reward_pct_text(player.power(), rec)
		hud.toast("◆ 이면 사냥터 %d단계 ◆ 권장 전투력 %s · 엽전 ×%.2f%s" % [mirror_stage, Ui.fmt(int(rec)), GameData.mirror_gold_mult(mirror_stage), ("  " + w) if w != "" else ""], Color(0.82, 0.62, 1.0))
	save_game()
	return true

func exit_mirror() -> void:
	if zone_id == "mirror":
		travel_to_zone("village")

func arena_record_text(did: String) -> String:
	if did == "arena_trial":
		var rank: int = clampi(arena_record("arena_trial"), 0, 3)
		return "%s등급" % str(GameData.ARENA_TRIAL_RANK_GRADE[rank])
	var dd: Dictionary = GameData.DUNGEONS.get(did, {})
	return "%d %s" % [arena_record(did), str(dd.get("record_unit", ""))]

## 가호(수호령) — 수집(해금) · 장착 · 강화 · 각성
func guardian_state(id: String) -> Dictionary:
	if not GameData.GUARDIANS.has(id):
		return {}
	if not player.guardians.has(id):
		return {"owned": 0, "lv": 0, "awaken": 0}
	return player.guardians[id]

func guardian_owned(id: String) -> bool:
	return player.guardians.has(id) and int((player.guardians[id] as Dictionary).get("owned", 0)) == 1

func guardian_unlock(id: String) -> bool:
	if not GameData.GUARDIANS.has(id) or guardian_owned(id):
		return false
	var cost: int = int(GameData.GUARDIAN_UNLOCK_GI.get(id, 99))
	if player.gi_stones < cost:
		if hud != null:
			hud.toast("기운석이 부족합니다 — 가호 [%s] 수집에 기운석 %d 필요" % [str(GameData.GUARDIANS[id]["name"]), cost], Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return false
	player.gi_stones -= cost
	player.guardians[id] = {"owned": 1, "lv": 1, "awaken": 0}
	if player.guardian_eq == "":
		player.guardian_eq = id
	player.recalc()
	if hud != null:
		hud.toast("가호 수집 완료 — [%s] %s (기운석 -%d)" % [str(GameData.GUARDIANS[id]["name"]), "장착됨" if player.guardian_eq == id else "메뉴 [가호]에서 장착", cost], GameData.GUARDIANS[id]["color"])
		hud.bag_pulse = 1.0
	Sfx.play("guardian_call", -2.0, 1.0)
	save_game()
	return true

func guardian_equip(id: String) -> bool:
	if id == "":
		player.guardian_eq = ""
		player.recalc()
		save_game()
		if hud != null:
			hud.toast("가호 장착 해제", Ui.TEXT_DIM)
		return true
	if not guardian_owned(id):
		return false
	if player.guardian_eq == id:
		return false
	player.guardian_eq = id
	player.recalc()
	Sfx.play("guardian_call", -4.0, 1.15)
	if hud != null:
		hud.toast("가호 장착: [%s]" % str(GameData.GUARDIANS[id]["name"]), GameData.GUARDIANS[id]["color"])
	save_game()
	return true

func guardian_enhance(id: String) -> bool:
	if not guardian_owned(id):
		return false
	var st: Dictionary = player.guardians[id]
	var lv: int = int(st["lv"])
	if lv >= GameData.GUARDIAN_MAX_LV:
		if hud != null:
			hud.toast("이미 최고 레벨(Lv.%d)입니다 — 각성으로 한계를 돌파하세요" % GameData.GUARDIAN_MAX_LV, Ui.GOLD)
		return false
	var cg: int = GameData.guardian_lv_cost_gold(lv)
	var cgi: int = GameData.guardian_lv_cost_gi(lv)
	if player.gold < cg or player.gi_stones < cgi:
		if hud != null:
			hud.toast("가호 강화 재료 부족 — 엽전 %s · 기운석 %d 필요" % [Ui.fmt(cg), cgi], Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return false
	player.gold -= cg
	player.gi_stones -= cgi
	st["lv"] = lv + 1
	player.recalc()
	Sfx.play("guardian_call", -3.0, 1.05 + 0.02 * float(lv))
	if hud != null:
		hud.toast("가호 강화 성공! [%s] Lv.%d (엽전 -%s · 기운석 -%d)" % [str(GameData.GUARDIANS[id]["name"]), lv + 1, Ui.fmt(cg), cgi], GameData.GUARDIANS[id]["color"])
	save_game()
	return true

func guardian_awaken(id: String) -> bool:
	if not guardian_owned(id):
		return false
	var st: Dictionary = player.guardians[id]
	var lv: int = int(st["lv"])
	var aw: int = int(st["awaken"])
	if aw >= GameData.GUARDIAN_AWAKEN_MAX:
		if hud != null:
			hud.toast("이미 최대 각성(★%d) 상태입니다" % GameData.GUARDIAN_AWAKEN_MAX, Ui.GOLD)
		return false
	var need_lv: int = int(GameData.GUARDIAN_AWAKEN_LV[clampi(aw, 0, GameData.GUARDIAN_AWAKEN_LV.size() - 1)])
	var cost: int = int(GameData.GUARDIAN_AWAKEN_COST_GOKOK[clampi(aw, 0, GameData.GUARDIAN_AWAKEN_COST_GOKOK.size() - 1)])
	if lv < need_lv:
		if hud != null:
			hud.toast("각성 %d단계는 Lv.%d 이상 필요 (현재 Lv.%d)" % [aw + 1, need_lv, lv], Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return false
	if player.gokok < cost:
		if hud != null:
			hud.toast("곡옥이 부족합니다 — 각성에 곡옥 %d 필요 (이면 사냥터·토벌령·주간 숙제)" % cost, Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return false
	player.gokok -= cost
	st["awaken"] = aw + 1
	player.recalc()
	Sfx.play("guardian_call", -1.0, 1.2)
	if hud != null:
		hud.toast("가호 각성 성공! [%s] ★%d (곡옥 -%d)" % [str(GameData.GUARDIANS[id]["name"]), aw + 1, cost], Color(1.0, 0.84, 0.4))
		hud.flash_screen(Color(1.0, 0.84, 0.4, 0.22), 0.25)
		hud.bag_pulse = 1.0
	save_game()
	return true

## 환전소 — 금전 1 = 엽전 300 (단방향)
const EXCHANGE_GOLD_PER_COIN := 300
func exchange_coin_to_gold(coins: int) -> int:
	coins = maxi(0, coins)
	if coins <= 0 or player.gold_coin < coins:
		if hud != null:
			hud.toast("금전이 부족합니다 (보유 금전 %d)" % player.gold_coin, Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return 0
	player.gold_coin -= coins
	var gained: int = coins * EXCHANGE_GOLD_PER_COIN
	player.gold += gained
	Sfx.play("coin", -2.0, 0.9)
	if hud != null:
		hud.toast("환전 완료 — 금전 -%d → 엽전 +%s (1:%d)" % [coins, Ui.fmt(gained), EXCHANGE_GOLD_PER_COIN], Ui.GOLD)
	save_game()
	return gained

## 일일/주간 숙제 갱신 · 카운트 · 수령
func _quests_refresh(_force: bool = false) -> void:
	var now_u: float = Time.get_unix_time_from_system()
	var dk: int = GameData.quest_day_key(now_u)
	var wk: int = GameData.quest_week_key(now_u)
	if player.daily_key != dk:
		player.daily_key = dk
		for q in GameData.DAILY_QUESTS:
			player.daily_prog[str(q["id"])] = 0
			player.daily_claimed[str(q["id"])] = 0
	if player.weekly_key != wk:
		player.weekly_key = wk
		for q in GameData.WEEKLY_QUESTS:
			player.weekly_prog[str(q["id"])] = 0
			player.weekly_claimed[str(q["id"])] = 0

func _quests_bump(id: String, n: int = 1) -> void:
	if n <= 0:
		return
	_quests_refresh()
	var qd: Dictionary = GameData.quest_def(GameData.DAILY_QUESTS, id)
	if not qd.is_empty():
		if int(player.daily_claimed.get(id, 0)) != 1:
			player.daily_prog[id] = mini(int(qd["need"]), int(player.daily_prog.get(id, 0)) + n)
		return
	var qw: Dictionary = GameData.quest_def(GameData.WEEKLY_QUESTS, id)
	if not qw.is_empty():
		if int(player.weekly_claimed.get(id, 0)) != 1:
			player.weekly_prog[id] = mini(int(qw["need"]), int(player.weekly_prog.get(id, 0)) + n)

func _quests_bump_kill(m: Monster) -> void:
	if in_dungeon() and is_arena():
		return
	_quests_bump("d_kill", 1)
	_quests_bump("w_kill", 1)
	if m.is_boss:
		_quests_bump("w_boss", 1)

func _grant_quest_reward(qd: Dictionary) -> String:
	var parts: Array = []
	if int(qd.get("gold", 0)) > 0:
		player.gold += int(qd["gold"])
		parts.append("엽전 +%s" % Ui.fmt(int(qd["gold"])))
	if int(qd.get("gi", 0)) > 0:
		player.gi_stones += int(qd["gi"])
		parts.append("기운석 +%d" % int(qd["gi"]))
	if int(qd.get("coin", 0)) > 0:
		player.gold_coin += int(qd["coin"])
		parts.append("금전 +%d" % int(qd["coin"]))
	if int(qd.get("token", 0)) > 0:
		player.sect_tokens += int(qd["token"])
		parts.append("무용의 증표 +%d" % int(qd["token"]))
	if int(qd.get("stones", 0)) > 0:
		player.stones += int(qd["stones"])
		parts.append("강화석 +%d" % int(qd["stones"]))
	if int(qd.get("gokok", 0)) > 0:
		player.gokok += int(qd["gokok"])
		parts.append("곡옥 +%d" % int(qd["gokok"]))
	return " · ".join(parts)

func claim_daily(id: String) -> bool:
	_quests_refresh()
	var qd: Dictionary = GameData.quest_def(GameData.DAILY_QUESTS, id)
	if qd.is_empty() or int(player.daily_claimed.get(id, 0)) == 1:
		return false
	if int(player.daily_prog.get(id, 0)) < int(qd["need"]):
		return false
	player.daily_claimed[id] = 1
	var txt: String = _grant_quest_reward(qd)
	Sfx.play("levelup", -4.0, 1.2)
	if hud != null:
		hud.toast("일일 숙제 보상 [%s] 수령 — %s" % [str(qd["name"]), txt], Ui.GOLD)
	save_game()
	return true

func claim_weekly(id: String) -> bool:
	_quests_refresh()
	var qw: Dictionary = GameData.quest_def(GameData.WEEKLY_QUESTS, id)
	if qw.is_empty() or int(player.weekly_claimed.get(id, 0)) == 1:
		return false
	if int(player.weekly_prog.get(id, 0)) < int(qw["need"]):
		return false
	player.weekly_claimed[id] = 1
	var txt: String = _grant_quest_reward(qw)
	Sfx.play("levelup", -2.0, 1.15)
	if hud != null:
		hud.toast("주간 숙제 보상 [%s] 수령 — %s" % [str(qw["name"]), txt], Ui.GOLD)
		hud.bag_pulse = 1.0
	save_game()
	return true

func test_give_guardians() -> int:
	var n := 0
	for gid in GameData.GUARDIAN_ORDER:
		if not guardian_owned(gid):
			player.guardians[gid] = {"owned": 1, "lv": 1, "awaken": 0}
			n += 1
	if player.guardian_eq == "":
		player.guardian_eq = "dokkaebi"
	player.recalc()
	if hud != null:
		hud.toast("TEST: 가호 5종 전체 수집 완료", Ui.GOLD)
	Sfx.play("guardian_call", -3.0)
	return n

func test_give_gokok(amount: int = 5) -> int:
	player.gokok += amount
	if hud != null:
		hud.toast("TEST: 곡옥 +%d" % amount, Ui.GOLD)
	return amount

func give_blueprint(bp_id: String, n: int = 1, silent: bool = false) -> bool:
	var d: Dictionary = GameData.blueprint_def(bp_id)
	if d.is_empty():
		return false
	player.blueprints[bp_id] = int(player.blueprints.get(bp_id, 0)) + n
	if hud != null and not silent:
		hud.toast("제작 도안 획득: %s ×%d — 메뉴 [대장간]에서 제작!" % [str(d["bp_name"]), n], GameData.RARITY_COLORS[int(d["rarity"])])
		hud.bag_pulse = 1.0
	Sfx.play("talisman", -5.0, 1.25)
	return true

func blueprint_owned(bp_id: String) -> int:
	return int(player.blueprints.get(bp_id, 0))

func can_craft(bp_id: String) -> bool:
	var d: Dictionary = GameData.blueprint_def(bp_id)
	if d.is_empty() or blueprint_owned(bp_id) < 1:
		return false
	var c: Dictionary = d["cost"]
	return player.gold >= int(c["gold"]) and player.stones >= int(c["stones"]) and player.break_stones >= int(c["break"]) and player.gold_coin >= int(c["coin"])

func craft_gear(bp_id: String, set_kind: String = "hunt") -> bool:
	var d: Dictionary = GameData.blueprint_def(bp_id)
	if d.is_empty():
		return false
	if blueprint_owned(bp_id) < 1:
		if hud != null:
			hud.toast("보유한 [%s]이(가) 없습니다 — 보스·비경·문파·거래소에서 획득" % str(d.get("bp_name", "")), Ui.TEXT_DIM)
		Sfx.play("click", -8.0)
		return false
	if not can_craft(bp_id):
		var c0: Dictionary = d["cost"]
		if hud != null:
			hud.toast("제작 재료 부족 — 필요: 엽전 %s · 강화석 %d · 돌파석 %d · 금전 %d" % [Ui.fmt(int(c0["gold"])), int(c0["stones"]), int(c0["break"]), int(c0["coin"])])
		Sfx.play("click", -8.0)
		return false
	var c: Dictionary = d["cost"]
	player.gold -= int(c["gold"])
	player.stones -= int(c["stones"])
	player.break_stones -= int(c["break"])
	player.gold_coin -= int(c["coin"])
	player.blueprints[bp_id] = blueprint_owned(bp_id) - 1
	if int(player.blueprints[bp_id]) <= 0:
		player.blueprints.erase(bp_id)
	var ilvl: int = GameData.blueprint_ilvl(int(d["rarity"]), player.level)
	var item: Dictionary = GameData.make_gear(str(d["slot"]), int(d["rarity"]), ilvl, str(d.get("weapon_type", "")), -1.0, true)
	# v0.6.0 — 영웅/전설 제작 장비 세트 특화 (사냥 특화 / 전장 특화)
	if int(d["rarity"]) >= 3 and GameData.GEAR_SETS.has(set_kind):
		item["set"] = set_kind
	give_gear(item)
	if hud != null:
		hud.banner("제작 완료!", "%s — %s" % [str(d["bp_name"]), GameData.gear_display_name(item)], GameData.RARITY_COLORS[int(d["rarity"])])
		hud.flash_screen(Color(1.0, 0.86, 0.45, 0.3), 0.3)
	Sfx.play("levelup", -3.0, 1.2)
	save_game()
	return true

# =====================================================================
#  v0.3.0 — 사냥 지표 · 절전 모드 · 오프라인 자동사냥 정산
# =====================================================================

func _push_ev(kind: String, amount: float) -> void:
	match kind:
		"kills": ev_kills.append([metric_t, amount])
		"exp": ev_exp.append([metric_t, amount])
		"gold": ev_gold.append([metric_t, amount])
		"yd": ev_yd.append([metric_t, amount])
		"coin": ev_coin.append([metric_t, amount])

func _prune_one(arr: Array) -> void:
	var cutoff: float = metric_t - 62.0
	while arr.size() > 0 and float(arr[0][0]) < cutoff:
		arr.pop_front()

func _prune_metrics() -> void:
	_prune_one(ev_kills)
	_prune_one(ev_exp)
	_prune_one(ev_gold)
	_prune_one(ev_yd)
	_prune_one(ev_coin)

func _rate_per_hour(arr: Array) -> float:
	var total := 0.0
	var cutoff: float = metric_t - 60.0
	for e in arr:
		if float(e[0]) >= cutoff:
			total += float(e[1])
	var window: float = clampf(metric_t, 5.0, 60.0)
	return total * (3600.0 / window)

func kills_per_min() -> float:
	return _rate_per_hour(ev_kills) / 60.0

func yeongdan_per_hour() -> float:
	return _rate_per_hour(ev_yd)

func exp_per_hour() -> float:
	return _rate_per_hour(ev_exp)

func gold_per_hour() -> float:
	return _rate_per_hour(ev_gold)

func set_sleep(on: bool) -> void:
	if sleep_mode == on:
		return
	sleep_mode = on
	if on:
		sleep_time = 0.0
		sleep_exp = 0.0
		sleep_gold = 0
		sleep_kills = 0
		sleep_yd = 0
		if not auto_hunt:
			auto_hunt = true
		if hud != null:
			hud.toast("절전 모드 — 자동사냥을 이어갑니다. 화면을 탭하거나 밀어서 해제", Ui.GOLD)
		Sfx.play("click", -3.0, 0.8)
	else:
		if hud != null:
			hud.toast("절전 모드 해제 — 처치 %d · EXP %d · 엽전 %s · 영단 %d" % [sleep_kills, int(sleep_exp), Ui.fmt(sleep_gold), sleep_yd], Ui.GOLD)
		Sfx.play("click", -3.0, 1.15)

func zone_offline_kpm() -> float:
	return float(GameData.OFFLINE_KPM.get(zone_id, 12.0))

func compute_offline_reward(elapsed_sec: float) -> Dictionary:
	var sec: float = clampf(elapsed_sec, 0.0, GameData.OFFLINE_MAX_SEC)
	if sec < GameData.OFFLINE_MIN_SEC:
		return {}
	var minutes: float = sec / 60.0
	var kpm: float = zone_offline_kpm() * GameData.OFFLINE_EFF
	var kills: int = maxi(1, int(round(kpm * minutes)))
	var zd: Dictionary = GameData.ZONES.get(zone_id, GameData.ZONES["village"])
	var lv: int = maxi(1, player.level)
	var exp_sum := 0.0
	var gold_sum := 0.0
	var n_kinds := 0
	var sp_list: Array = zd.get("spots", [])
	if sp_list.is_empty():
		sp_list = zd.get("spawns", [])
	for sp in sp_list:
		var md: Dictionary = GameData.MONSTERS.get(str(sp["kind"]), {})
		if md.is_empty():
			continue
		exp_sum += float(md["exp"]) * (1.0 + 0.06 * float(lv - 1))
		gold_sum += float(int(md["gold"][0]) + int(md["gold"][1])) * 0.5 * (1.0 + 0.1 * float(lv - 1))
		n_kinds += 1
	if n_kinds <= 0:
		n_kinds = 1
		exp_sum = 12.0
		gold_sum = 6.0
	var avg_exp: float = exp_sum / float(n_kinds)
	var avg_gold: float = gold_sum / float(n_kinds)
	var exp_gain: int = int(round(avg_exp * kills * 0.7))
	var gold_gain: int = int(round(avg_gold * kills * 0.7))
	var yd_total: float = kills * 0.32
	var low: int = int(round(yd_total * 0.86))
	var mid: int = int(round(yd_total * 0.14))
	var stones: int = int(round(kills * 0.28))
	return {"seconds": sec, "zone": zone_id, "kills": kills, "exp": exp_gain, "gold": gold_gain, "yeongdan": {"low": low, "mid": mid}, "stones": stones, "kills_pm": kpm}

func offer_offline_settlement(elapsed_sec: float) -> Dictionary:
	var rw: Dictionary = compute_offline_reward(elapsed_sec)
	if rw.is_empty():
		return {}
	pending_offline = rw
	if hud != null:
		hud.open_offline_modal(rw)
	return rw

func claim_offline_reward() -> Dictionary:
	if pending_offline.is_empty():
		return {}
	var rw: Dictionary = pending_offline
	pending_offline = {}
	player.gain_exp(float(rw["exp"]))
	player.gold += int(rw["gold"])
	player.stones += int(rw["stones"])
	var yd_rw: Dictionary = rw["yeongdan"]
	player.yeongdan["low"] = int(player.yeongdan.get("low", 0)) + int(yd_rw.get("low", 0))
	player.yeongdan["mid"] = int(player.yeongdan.get("mid", 0)) + int(yd_rw.get("mid", 0))
	if hud != null:
		hud.modal_open = false
		hud.toast("오프라인 자동사냥 보상 수령!  EXP %d · 엽전 %s · 영단 하급 %d · 중급 %d · 강화석 %d" % [int(rw["exp"]), Ui.fmt(int(rw["gold"])), int(yd_rw.get("low", 0)), int(yd_rw.get("mid", 0)), int(rw["stones"])], Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.85, 0.45, 0.22), 0.3)
	Sfx.play("levelup", -2.0, 1.15)
	save_game()
	return rw

# =====================================================================
#  v0.3.0 — 금전 거래소 (비귀속 장비 · 도안 · 돌파석 · 영단)
# =====================================================================

func _load_market_from_save(st: Dictionary) -> void:
	market_listings = []
	var ml: Array = st.get("market_listings", [])
	if ml is Array:
		for l in ml:
			if l is Dictionary and not l.is_empty():
				var ld: Dictionary = l
				ld["color"] = Color(str(ld.get("color", "#ffffff")))
				market_listings.append(ld)
	market_pending = []
	var mp: Array = st.get("market_pending", [])
	if mp is Array:
		for p in mp:
			if p is Dictionary and not p.is_empty():
				var pd: Dictionary = p
				pd["color"] = Color(str(pd.get("color", "#ffffff")))
				market_pending.append(pd)
	market_refresh_t = float(st.get("market_refresh_t", 0.0))
	market_next_id = maxi(1, int(st.get("market_next_id", 1)))
	if market_listings.is_empty():
		gen_market_listings()

func _market_for_save(arr: Array) -> Array:
	var out: Array = []
	for l in arr:
		var c: Dictionary = (l as Dictionary).duplicate(true)
		var col = c.get("color", Color(1, 1, 1))
		c["color"] = ("#" + (col as Color).to_html(false)) if col is Color else "#ffffff"
		out.append(c)
	return out

func gen_market_listings() -> void:
	market_listings = []
	for i in GameData.MARKET_SIZE:
		var l: Dictionary = {}
		match i:
			0, 1:
				var it: Dictionary = GameData.roll_gear(player.level + 1, 0.35)
				it["bound"] = 0
				l = {"kind": "gear", "name": "%s [%s]" % [str(it["name"]), GameData.RARITY_NAMES[int(it["rarity"])]], "desc": GameData.gear_summary(it), "price": GameData.market_gear_price(it), "payload": it, "icon": str(GameData.GEAR_ICONS.get(str(it["slot"]), "icon_weapon.png")), "color": GameData.RARITY_COLORS[int(it["rarity"])]}
			2:
				var bpid: String = GameData.random_blueprint_id(0.4)
				var bd: Dictionary = GameData.blueprint_def(bpid)
				l = {"kind": "blueprint", "name": str(bd["bp_name"]), "desc": str(bd["desc"]), "price": GameData.market_bp_price(bpid), "payload": {"bp_id": bpid}, "icon": "icon_blueprint.png", "color": bd["color"]}
			3:
				l = {"kind": "breakstone", "name": "돌파석 ×2", "desc": "개방·돌파·도안 제작 재료", "price": GameData.MARKET_COIN_BREAK * 2, "payload": {"n": 2}, "icon": "icon_breakstone.png", "color": Color(1.0, 0.6, 0.5)}
			4:
				var high_t: bool = randf() < 0.45
				var yt: String = "high" if high_t else "mid"
				var yn: int = 1 if high_t else 2
				l = {"kind": "yeongdan", "name": "%s ×%d" % [str(GameData.YEONGDAN_NAMES[yt]), yn], "desc": "개봉 시 재화·도술 조각·장비", "price": int(GameData.MARKET_COIN_YEONGDAN[yt]) * yn, "payload": {"tier": yt, "n": yn}, "icon": str(GameData.YEONGDAN_ICONS[yt]), "color": GameData.YEONGDAN_COLORS[yt]}
			_:
				l = {"kind": "stones", "name": "강화석 ×10", "desc": "장비 강화 재료", "price": GameData.MARKET_COIN_STONES10, "payload": {"n": 10}, "icon": "icon_stone.png", "color": Color(1.0, 0.82, 0.45)}
		l["id"] = "m%d" % market_next_id
		market_next_id += 1
		market_listings.append(l)
	market_refresh_t = GameData.MARKET_REFRESH_SEC

func market_tick(delta: float) -> void:
	if delta <= 0.0:
		return
	market_refresh_t = maxf(0.0, market_refresh_t - delta)
	var i := market_pending.size() - 1
	while i >= 0:
		var p: Dictionary = market_pending[i]
		p["t"] = float(p.get("t", 0.0)) - delta
		if float(p["t"]) <= 0.0:
			var gross: int = int(p.get("price", 1))
			var net: int = maxi(1, int(floor(float(gross) * (1.0 - GameData.MARKET_FEE))))
			player.gold_coin += net
			market_pending.remove_at(i)
			if hud != null:
				hud.toast("거래소 판매 완료: %s  →  금전 +%d" % [str(p.get("name", "")), net], Ui.GOLD)
			Sfx.play("coin", -4.0, 0.95)
		i -= 1
	if market_refresh_t <= 0.0 and market_pending.is_empty():
		market_refresh()

func market_refresh() -> void:
	gen_market_listings()
	if hud != null:
		hud.toast("거래소에 새 매물이 등록되었습니다", Ui.GOLD)
	market_refresh_t = GameData.MARKET_REFRESH_SEC

func market_buy(listing_id: String) -> bool:
	var idx := -1
	for i in market_listings.size():
		if str(market_listings[i].get("id", "")) == listing_id:
			idx = i
			break
	if idx < 0:
		return false
	var l: Dictionary = market_listings[idx]
	var price: int = int(l.get("price", 0))
	if player.gold_coin < price:
		if hud != null:
			hud.toast("금전이 부족합니다 — 필요 %d 금전 (보유 %d)" % [price, player.gold_coin])
		Sfx.play("click", -8.0)
		return false
	player.gold_coin -= price
	market_listings.remove_at(idx)
	match str(l["kind"]):
		"gear":
			var it: Dictionary = l["payload"]
			it["bound"] = 1
			give_gear(it)
		"blueprint":
			give_blueprint(str(l["payload"]["bp_id"]), 1)
		"breakstone":
			player.break_stones += int(l["payload"].get("n", 1))
		"yeongdan":
			var tier: String = str(l["payload"].get("tier", "mid"))
			player.yeongdan[tier] = int(player.yeongdan.get(tier, 0)) + int(l["payload"].get("n", 1))
		"stones":
			player.stones += int(l["payload"].get("n", 10))
	if hud != null:
		hud.toast("거래소 구매: %s  (-%d 금전)" % [str(l["name"]), price], Ui.GOLD)
	Sfx.play("coin", -2.0)
	save_game()
	return true

## 거래소 등록 가능한 비귀속 장비 인덱스 (강화·제작·구매 이력 없는 필드 드랍 장비)
func market_sellable_gear_indices() -> Array:
	var out: Array = []
	for i in player.gear_inv.size():
		var it: Dictionary = player.gear_inv[i]
		if int(it.get("bound", 0)) == 1:
			continue
		if int(it.get("enh", 0)) > 0 or int(it.get("opened", 0)) > 0 or int(it.get("break_lv", 0)) > 0 or int(it.get("awaken", 0)) > 0:
			continue
		out.append(i)
	return out

func _queue_market_sale(kind: String, sname: String, price: int, icon: String, color: Color) -> void:
	market_pending.append({"kind": kind, "name": sname, "price": price, "icon": icon, "color": color, "t": GameData.MARKET_PENDING_SEC, "id": "p%d" % market_next_id})
	market_next_id += 1

func market_register_gear(idx: int) -> bool:
	if idx < 0 or idx >= player.gear_inv.size():
		return false
	if not market_sellable_gear_indices().has(idx):
		if hud != null:
			hud.toast("이 장비는 귀속되어 거래소에 등록할 수 없습니다 (강화·제작·구매 장비)", Ui.TEXT_DIM)
		Sfx.play("click", -8.0)
		return false
	var it: Dictionary = player.gear_inv[idx]
	var price: int = GameData.market_gear_price(it)
	var gname: String = "%s [%s]" % [str(it["name"]), GameData.RARITY_NAMES[int(it["rarity"])]]
	var col: Color = GameData.RARITY_COLORS[int(it["rarity"])]
	var icon: String = str(GameData.GEAR_ICONS.get(str(it["slot"]), "icon_weapon.png"))
	player.gear_inv.remove_at(idx)
	_queue_market_sale("gear", gname, price, icon, col)
	if hud != null:
		hud.toast("거래소 등록: %s  →  %d 금전 예상 (수수료 5%%)" % [gname, price], Ui.GOLD)
	Sfx.play("talisman", -4.0, 1.1)
	save_game()
	return true

func market_register_blueprint(bp_id: String) -> bool:
	var d: Dictionary = GameData.blueprint_def(bp_id)
	if d.is_empty() or int(player.blueprints.get(bp_id, 0)) < 1:
		return false
	player.blueprints[bp_id] = int(player.blueprints[bp_id]) - 1
	if int(player.blueprints[bp_id]) <= 0:
		player.blueprints.erase(bp_id)
	var price: int = GameData.market_bp_price(bp_id)
	_queue_market_sale("blueprint", str(d["bp_name"]), price, "icon_blueprint.png", d["color"])
	if hud != null:
		hud.toast("거래소 등록: %s  →  %d 금전 예상" % [str(d["bp_name"]), price], Ui.GOLD)
	Sfx.play("talisman", -4.0, 1.1)
	save_game()
	return true

func market_register_breakstone() -> bool:
	if player.break_stones < 1:
		return false
	player.break_stones -= 1
	_queue_market_sale("breakstone", "돌파석 ×1", GameData.MARKET_COIN_BREAK, "icon_breakstone.png", Color(1.0, 0.6, 0.5))
	if hud != null:
		hud.toast("거래소 등록: 돌파석 ×1  →  %d 금전 예상" % GameData.MARKET_COIN_BREAK, Ui.GOLD)
	Sfx.play("talisman", -4.0, 1.1)
	save_game()
	return true

func market_register_yeongdan(tier: String) -> bool:
	if not GameData.MARKET_COIN_YEONGDAN.has(tier):
		return false
	if int(player.yeongdan.get(tier, 0)) < 1:
		return false
	player.yeongdan[tier] = int(player.yeongdan[tier]) - 1
	var price: int = int(GameData.MARKET_COIN_YEONGDAN[tier])
	_queue_market_sale("yeongdan", "%s ×1" % str(GameData.YEONGDAN_NAMES[tier]), price, str(GameData.YEONGDAN_ICONS[tier]), GameData.YEONGDAN_COLORS[tier])
	if hud != null:
		hud.toast("거래소 등록: %s  →  %d 금전 예상" % [str(GameData.YEONGDAN_NAMES[tier]), price], Ui.GOLD)
	Sfx.play("talisman", -4.0, 1.1)
	save_game()
	return true

func market_best_yeongdan_tier() -> String:
	for t in ["high", "mid", "low"]:
		if int(player.yeongdan.get(t, 0)) > 0:
			return str(t)
	return ""

func market_best_blueprint() -> String:
	var best := ""
	var best_r := -1
	for bpid in player.blueprints.keys():
		if int(player.blueprints[bpid]) < 1:
			continue
		var d: Dictionary = GameData.blueprint_def(str(bpid))
		if d.is_empty():
			continue
		if int(d["rarity"]) > best_r:
			best_r = int(d["rarity"])
			best = str(bpid)
	return best

# =====================================================================
#  v0.2.0 — 장비 강화·개방·돌파·각성 / 분해 환급
# =====================================================================

func _enhance_once(it: Dictionary) -> Dictionary:
	if it == null or it.is_empty():
		return {"ok": false, "reason": "none", "from": 0, "to": 0}
	GameData.normalize_gear(it)
	var lvl0: int = int(it.get("enh", 0))
	if lvl0 >= GameData.ENH_MAX:
		return {"ok": false, "reason": "max", "from": lvl0, "to": lvl0}
	var gate: Dictionary = GameData.enh_gate(it, lvl0 + 1)
	if not bool(gate["ok"]):
		return {"ok": false, "reason": "gate", "need": str(gate["need"]), "from": lvl0, "to": lvl0}
	var c: Dictionary = GameData.enh_cost(lvl0)
	var need_g: int = int(c["gold"])
	var need_s: int = int(c["stone"])
	if player.gold < need_g or player.stones < need_s:
		return {"ok": false, "reason": "poor", "gold": need_g, "stone": need_s, "from": lvl0, "to": lvl0}
	player.gold -= need_g
	player.stones -= need_s
	it["enh"] = lvl0 + 1
	it["inv_gold"] = int(it.get("inv_gold", 0)) + need_g
	it["inv_stone"] = int(it.get("inv_stone", 0)) + need_s
	return {"ok": true, "reason": "", "from": lvl0, "to": lvl0 + 1, "gold": need_g, "stone": need_s}

func _enhance_fail_msg(res: Dictionary) -> String:
	match str(res.get("reason", "")):
		"max":
			return "이미 +%d 최대 강화(만강)입니다" % GameData.ENH_MAX
		"gate":
			return "+%d 초월 강화에는 [%s] 완료가 필요합니다 — +50 이후는 개방·돌파·각성과 연계됩니다" % [int(res.get("from", 0)) + 1, str(res.get("need", ""))]
		"poor":
			return "강화 재료 부족 — 필요: %s 엽전 · 강화석 %d (보유 %s 엽전 · %d)" % [Ui.fmt(int(res.get("gold", 0))), int(res.get("stone", 0)), Ui.fmt(player.gold), player.stones]
	return "강화할 수 없습니다"

func enhance_gear(it: Dictionary) -> bool:
	var res: Dictionary = _enhance_once(it)
	if not bool(res["ok"]):
		if hud != null:
			hud.toast(_enhance_fail_msg(res), Ui.GOLD if str(res["reason"]) == "max" else Ui.TEXT)
		Sfx.play("click", -8.0)
		return false
	var lvl: int = int(res["to"])
	player.recalc()
	if hud != null:
		var next_lbl: String = "+%d" % lvl
		if lvl == GameData.ENH_OPEN_REQ:
			hud.toast("강화 완료! [%s] +%d — [개방] 가능! (실패 없는 강화)" % [it["name"], GameData.ENH_OPEN_REQ], Ui.GOLD)
		elif lvl == GameData.ENH_MAX:
			hud.toast("만강 달성! [%s] +%d — 초월 강화 완료!" % [it["name"], GameData.ENH_MAX], Ui.GOLD)
		elif lvl > GameData.ENH_OPEN_REQ:
			hud.toast("초월 강화 성공! [%s] %s (재료 %s 엽전 · 강화석 %d · 실패 없음)" % [it["name"], next_lbl, Ui.fmt(int(res["gold"])), int(res["stone"])], Color(1.0, 0.78, 0.42))
		else:
			hud.toast("강화 성공! [%s] %s (재료 %s 엽전 · 강화석 %d · 실패 없음)" % [it["name"], next_lbl, Ui.fmt(int(res["gold"])), int(res["stone"])], Color(1.0, 0.86, 0.5))
	Sfx.play("click", -3.0, 1.05 + 0.004 * float(lvl - 1))
	if lvl % 10 == 0:
		Sfx.play("levelup", -8.0, 1.2)
		if hud != null:
			hud.bag_pulse = 1.0
	_quests_bump("d_enhance", 1)
	_quests_bump("w_enhance", 1)
	if _is_gear_in_inventory(it):
		_check_gear_auto_equip_hint(it)
	save_game()
	return true

## v0.9.0 — 연속 강화 공통 루프 (실패/게이트/재료부족 시 중단)
func _enhance_many(it: Dictionary, limit: int) -> Dictionary:
	if it == null or it.is_empty():
		return {"count": 0, "from": 0, "to": 0, "reason": "none", "last": {}}
	GameData.normalize_gear(it)
	var from: int = int(it.get("enh", 0))
	var cnt := 0
	var last: Dictionary = {}
	for i in mini(maxi(1, limit), GameData.ENH_MAX):
		last = _enhance_once(it)
		if not bool(last["ok"]):
			break
		cnt += 1
	var to: int = int(it.get("enh", 0))
	if cnt > 0:
		player.recalc()
		_quests_bump("d_enhance", cnt)
		_quests_bump("w_enhance", cnt)
		if _is_gear_in_inventory(it):
			_check_gear_auto_equip_hint(it)
		save_game()
	var reason: String = ""
	if not (last as Dictionary).is_empty() and not bool(last["ok"]):
		reason = str(last.get("reason", ""))
	return {"count": cnt, "from": from, "to": to, "reason": reason, "last": last, "name": str(it.get("name", ""))}

## v0.9.0 — 장비 +10회 연속 강화 버튼
func enhance_gear_batch(it: Dictionary, times: int = 10) -> Dictionary:
	var r: Dictionary = _enhance_many(it, times)
	var cnt: int = int(r["count"])
	if cnt > 0:
		if hud != null:
			var stop_txt: String = ""
			if str(r["reason"]) != "":
				stop_txt = " · 중단: " + _enhance_fail_msg(r["last"])
			hud.toast("연속 강화 %d회 완료! [%s] +%d → +%d (실패 없음)%s" % [cnt, str(r["name"]), int(r["from"]), int(r["to"]), stop_txt], Color(1.0, 0.84, 0.48))
			if int(r["to"]) / 10 > int(r["from"]) / 10 or int(r["to"]) >= GameData.ENH_MAX:
				hud.bag_pulse = 1.0
		Sfx.play("click", -3.0, 1.1 + 0.004 * float(r["to"]))
		if int(r["to"]) % 10 == 0 or int(r["to"]) >= GameData.ENH_MAX:
			Sfx.play("levelup", -8.0, 1.2)
	else:
		if hud != null:
			hud.toast(_enhance_fail_msg(r["last"]) if not (r["last"] as Dictionary).is_empty() else "강화할 수 없습니다", Ui.TEXT)
		Sfx.play("click", -8.0)
	return r

## v0.9.0 — 자동 목표 강화: 가능한 한계(다음 개방/돌파/각성 게이트·재료·+100)까지 자동 강화
func auto_enhance_gear(it: Dictionary) -> Dictionary:
	var r: Dictionary = _enhance_many(it, GameData.ENH_MAX)
	var cnt: int = int(r["count"])
	if cnt > 0:
		if hud != null:
			var stop_txt: String = ""
			if str(r["reason"]) != "":
				stop_txt = " · 다음 목표: " + _enhance_fail_msg(r["last"])
			hud.toast("자동 목표 강화 완료! [%s] +%d → +%d (%d회)%s" % [str(r["name"]), int(r["from"]), int(r["to"]), cnt, stop_txt], Color(1.0, 0.84, 0.48))
			if int(r["to"]) >= GameData.ENH_MAX:
				hud.banner("만강 달성! +%d" % GameData.ENH_MAX, "%s — 자동 목표 강화 완료" % str(r["name"]), Ui.GOLD)
				hud.bag_pulse = 1.0
		Sfx.play("levelup" if int(r["to"]) >= GameData.ENH_MAX else "click", -4.0, 1.15)
	else:
		if hud != null:
			hud.toast(_enhance_fail_msg(r["last"]) if not (r["last"] as Dictionary).is_empty() else "강화할 수 없습니다", Ui.TEXT)
		Sfx.play("click", -8.0)
	return r

func _is_gear_in_inventory(it: Dictionary) -> bool:
	for g in player.gear_inv:
		if is_same(g, it):
			return true
	return false

func _check_gear_auto_equip_hint(_it: Dictionary) -> void:
	pass

func open_gear(it: Dictionary) -> bool:
	if it == null or it.is_empty():
		return false
	GameData.normalize_gear(it)
	if int(it.get("enh", 0)) < GameData.ENH_OPEN_REQ:
		if hud != null:
			hud.toast("%s 개방에는 +%d 강화가 필요합니다 (현재 +%d)" % [it["name"], GameData.ENH_OPEN_REQ, int(it.get("enh", 0))])
		Sfx.play("click", -8.0)
		return false
	if int(it.get("opened", 0)) == 1:
		if hud != null:
			hud.toast("이미 개방된 장비입니다 — [돌파]로 성장하세요")
		return false
	var c: Dictionary = GameData.open_cost()
	if player.gold < int(c["gold"]) or player.break_stones < int(c["break"]):
		if hud != null:
			hud.toast("개방 재료 부족 — 필요: %s 엽전 · 돌파석 %d (보유 %d)" % [Ui.fmt(int(c["gold"])), int(c["break"]), player.break_stones])
		Sfx.play("click", -8.0)
		return false
	player.gold -= int(c["gold"])
	player.break_stones -= int(c["break"])
	it["opened"] = 1
	it["inv_gold"] = int(it.get("inv_gold", 0)) + int(c["gold"])
	it["inv_break"] = int(it.get("inv_break", 0)) + int(c["break"])
	player.recalc()
	if hud != null:
		hud.toast("개방 성공! [%s] — 능력치 +10%% · 돌파 %d단계 개방 (돌파석 %d · %s 엽전)" % [it["name"], GameData.BREAK_MAX, int(c["break"]), Ui.fmt(int(c["gold"]))], Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.8, 0.4, 0.18), 0.25)
	Sfx.play("levelup", -4.0, 1.05)
	save_game()
	return true

func breakthrough_gear(it: Dictionary) -> bool:
	if it == null or it.is_empty():
		return false
	GameData.normalize_gear(it)
	if int(it.get("opened", 0)) != 1:
		if hud != null:
			hud.toast("먼저 [+50 강화 → 개방]을 완료하세요")
		Sfx.play("click", -8.0)
		return false
	var bl: int = int(it.get("break_lv", 0))
	if bl >= GameData.BREAK_MAX:
		if hud != null:
			hud.toast("이미 최대 돌파(%d/%d) — [각성]에 도전하세요" % [GameData.BREAK_MAX, GameData.BREAK_MAX], Ui.GOLD)
		return false
	var c: Dictionary = GameData.break_cost(bl)
	if player.gold < int(c["gold"]) or player.break_stones < int(c["break"]):
		if hud != null:
			hud.toast("돌파 재료 부족 — 필요: %s 엽전 · 돌파석 %d (보유 %d)" % [Ui.fmt(int(c["gold"])), int(c["break"]), player.break_stones])
		Sfx.play("click", -8.0)
		return false
	player.gold -= int(c["gold"])
	player.break_stones -= int(c["break"])
	it["break_lv"] = bl + 1
	it["inv_gold"] = int(it.get("inv_gold", 0)) + int(c["gold"])
	it["inv_break"] = int(it.get("inv_break", 0)) + int(c["break"])
	player.recalc()
	if hud != null:
		hud.toast("돌파 성공! [%s] 돌파 %d/%d — 능력치 상승 (돌파석 %d · %s 엽전)" % [it["name"], bl + 1, GameData.BREAK_MAX, int(c["break"]), Ui.fmt(int(c["gold"]))], Ui.GOLD)
	Sfx.play("levelup", -4.0, 1.12)
	if bl + 1 == GameData.BREAK_MAX:
		Sfx.play("ult", -10.0, 1.3)
	save_game()
	return true

func find_duplicate_gear_index(it: Dictionary) -> int:
	for i in player.gear_inv.size():
		if is_same(player.gear_inv[i], it):
			continue
		if GameData.is_duplicate_gear(it, player.gear_inv[i]):
			return i
	return -1

func awaken_gear(it: Dictionary) -> bool:
	if it == null or it.is_empty():
		return false
	GameData.normalize_gear(it)
	if int(it.get("break_lv", 0)) < GameData.BREAK_MAX:
		if hud != null:
			hud.toast("각성에는 돌파 %d/%d 완료가 필요합니다" % [GameData.BREAK_MAX, GameData.BREAK_MAX])
		Sfx.play("click", -8.0)
		return false
	var aw: int = int(it.get("awaken", 0))
	if aw >= GameData.AWAKEN_MAX:
		if hud != null:
			hud.toast("이미 최대 각성(%d/%d)입니다" % [GameData.AWAKEN_MAX, GameData.AWAKEN_MAX], Ui.GOLD)
		return false
	var dup: int = find_duplicate_gear_index(it)
	if dup < 0:
		if hud != null:
			hud.toast("동일 장비가 필요합니다 — 같은 이름의 [%s]를 1개 더 모으세요" % str(it["name"]))
		Sfx.play("click", -8.0)
		return false
	var c: Dictionary = GameData.awaken_cost(aw)
	if player.gold < int(c["gold"]):
		if hud != null:
			hud.toast("각성 재료 부족 — 필요: %s 엽전" % Ui.fmt(int(c["gold"])))
		Sfx.play("click", -8.0)
		return false
	player.gold -= int(c["gold"])
	player.gear_inv.remove_at(dup)
	it["awaken"] = aw + 1
	it["inv_gold"] = int(it.get("inv_gold", 0)) + int(c["gold"])
	player.recalc()
	if hud != null:
		hud.toast("각성 성공! [%s] 각성 %d/%d — 동일 장비 1개 소모, 능력치 +%d%%" % [it["name"], aw + 1, GameData.AWAKEN_MAX, int(GameData.AWAKEN_PCT_PER * 100.0)], Ui.GOLD)
		hud.banner("각성 성공!", "%s  각성 %d" % [it["name"], aw + 1], Color(1.0, 0.82, 0.45))
		hud.flash_screen(Color(1.0, 0.86, 0.45, 0.28), 0.3)
	Sfx.play("ult", -10.0, 1.45)
	Sfx.play("levelup", -3.0)
	save_game()
	return true

## 분해: 소모된 강화 재료(엽전·강화석·돌파석)를 100% 환급하여 상위 장비로 손해 없이 갈아탄다
func dismantle_gear(it: Dictionary) -> bool:
	if it == null or it.is_empty():
		return false
	var removed := false
	for i in player.gear_inv.size():
		if is_same(player.gear_inv[i], it):
			player.gear_inv.remove_at(i)
			removed = true
			break
	if not removed:
		for sl in GameData.GEAR_SLOTS:
			if is_same(player.equipped.get(sl, null), it):
				player.equipped[sl] = null
				removed = true
				break
	if not removed:
		return false
	var r: Dictionary = GameData.gear_refund(it)
	player.gold += int(r["gold"])
	player.stones += int(r["stone"])
	player.break_stones += int(r["break"])
	player.recalc()
	if hud != null:
		var parts: Array = ["+%s 엽전" % Ui.fmt(int(r["gold"]))]
		if int(r["stone"]) > 0:
			parts.append("강화석 +%d" % int(r["stone"]))
		if int(r["break"]) > 0:
			parts.append("돌파석 +%d" % int(r["break"]))
		hud.toast("분해 완료 [%s] — 강화 재료 환급: %s" % [str(it["name"]), " · ".join(parts)], Ui.GOLD)
	Sfx.play("coin", -1.0, 1.15)
	save_game()
	return true

# =====================================================================
#  v0.2.0 — 도술 프리셋 A/B · 물약 자동 %
# =====================================================================

func switch_preset(p: String) -> bool:
	if not player.set_active_preset(p):
		return false
	if hud != null:
		hud._refresh_textures()
		var role: String = str(player.preset_names.get(p, "사냥 광역" if p == "A" else "보스 단일"))
		hud.toast("도술 프리셋 %s [%s] 원터치 전환 — 스킬 탭으로 편집!" % [p, role], Ui.GOLD)
	Sfx.play("click", -2.0, 1.15 if p == "A" else 0.88)
	save_game()
	return true

## v0.9.0 — 프리셋 A/B 이름 변경 (최대 12자 · 빈 이름은 기본값)
func rename_preset(p: String, new_name: String) -> bool:
	if not ["A", "B"].has(p):
		return false
	var nm: String = new_name.strip_edges()
	if nm == "":
		nm = "사냥 광역" if p == "A" else "보스 단일"
	if nm.length() > 12:
		nm = nm.substr(0, 12)
	player.preset_names[p] = nm
	if hud != null:
		hud.toast("도술 프리셋 %s 이름 변경: %s" % [p, nm], Ui.GOLD)
	Sfx.play("click", -4.0, 1.1)
	save_game()
	return true

## v0.9.0 — 자동 사냥 타겟 우선순위 (nearest 가까운 적 / elite 정예 우선 / boss 보스 우선)
func set_auto_target_mode(mode: String) -> bool:
	if not ["nearest", "elite", "boss"].has(mode):
		return false
	player.auto_target_mode = mode
	var lbl: String = "가까운 적" if mode == "nearest" else ("정예 우선" if mode == "elite" else "보스 우선")
	if hud != null:
		hud.toast("자동 사냥 타겟 우선순위: %s" % lbl, Ui.GOLD)
	Sfx.play("click", -4.0, 1.1)
	save_game()
	return true

func auto_target_mode_label() -> String:
	match player.auto_target_mode:
		"boss": return "보스 우선"
		"elite": return "정예 우선"
	return "가까운 적"

func cycle_preset() -> String:
	var nxt: String = "B" if player.active_preset == "A" else "A"
	switch_preset(nxt)
	return nxt

func set_potion_auto(pct: int) -> void:
	if not [0, 30, 50, 70].has(pct):
		pct = 50
	player.potion_auto_pct = pct
	if hud != null:
		var lbl: String = "끄기" if pct == 0 else "%d%% 이하" % pct
		hud.toast("체력 물약 자동 복용: %s" % lbl, Color(1.0, 0.62, 0.58) if pct > 0 else Ui.TEXT_DIM)
	Sfx.play("click", -4.0, 1.05)
	save_game()

func cycle_potion_auto() -> int:
	var arr: Array = [0, 30, 50, 70]
	var i: int = arr.find(player.potion_auto_pct)
	var nxt: int = int(arr[(i + 1) % arr.size()]) if i >= 0 else 50
	set_potion_auto(nxt)
	return nxt

# =====================================================================
#  v0.2.0 — 영단(요괴 구슬) 개봉
# =====================================================================

func give_yeongdan(tier: String, n: int = 1) -> void:
	if not GameData.YEONGDAN_ORDER.has(tier):
		return
	player.yeongdan[tier] = int(player.yeongdan.get(tier, 0)) + n

func open_yeongdan_tier(tier: String, count: int = 1) -> Array:
	if not GameData.YEONGDAN_ORDER.has(tier):
		return []
	var have: int = int(player.yeongdan.get(tier, 0))
	count = mini(count, have)
	if count <= 0:
		if hud != null:
			hud.toast("%s이(가) 부족합니다 — 사냥·상자·퀘스트로 모으세요" % GameData.YEONGDAN_NAMES[tier])
		Sfx.play("click", -8.0)
		return []
	player.yeongdan[tier] = have - count
	_quests_bump("d_yeongdan", count)
	var acc := {"gold": 0, "stones": 0, "break": 0, "shards": 0, "items": [], "talismans": []}
	for i in count:
		_roll_yeongdan(tier, acc)
	var lines: Array = []
	if int(acc["gold"]) > 0:
		player.gold += int(acc["gold"])
		lines.append({"text": "+%s 엽전" % Ui.fmt(int(acc["gold"])), "color": Ui.GOLD, "kind": "gold"})
	if int(acc["stones"]) > 0:
		player.stones += int(acc["stones"])
		lines.append({"text": "강화석 +%d" % int(acc["stones"]), "color": Color(1.0, 0.82, 0.45)})
	if int(acc["break"]) > 0:
		player.break_stones += int(acc["break"])
		lines.append({"text": "돌파석 +%d" % int(acc["break"]), "color": Color(1.0, 0.55, 0.5)})
	if int(acc["shards"]) > 0:
		player.skill_shards += int(acc["shards"])
		lines.append({"text": "도술 조각 +%d" % int(acc["shards"]), "color": Color(0.85, 0.75, 1.0)})
	# v0.9.0 — 일괄 개봉 결과 요약: 같은 장비·부적은 수량으로 묶어 표시
	var item_counts := {}
	for it in acc["items"]:
		give_gear(it, true)
		var ikey: String = "[%s] %s" % [GameData.RARITY_NAMES[int(it["rarity"])], str(it["name"])]
		if not item_counts.has(ikey):
			item_counts[ikey] = {"n": 0, "color": GameData.RARITY_COLORS[int(it["rarity"])]}
		item_counts[ikey]["n"] = int(item_counts[ikey]["n"]) + 1
	for ikey2 in item_counts.keys():
		var ic9: Dictionary = item_counts[ikey2]
		var n9: int = int(ic9["n"])
		lines.append({"text": str(ikey2) + ((" ×%d" % n9) if n9 > 1 else ""), "color": ic9["color"]})
	var tal_counts := {}
	for t in acc["talismans"]:
		give_talisman(t, true)
		var tkey: String = str(t["name"])
		tal_counts[tkey] = int(tal_counts.get(tkey, 0)) + 1
	for tk in tal_counts.keys():
		lines.append({"text": "부적: %s%s" % [str(tk), (" ×%d" % int(tal_counts[tk])) if int(tal_counts[tk]) > 1 else ""], "color": Color(0.85, 0.78, 1.0)})
	if lines.is_empty():
		lines.append({"text": "변방의 티끌... (+0 엽전)", "color": Ui.TEXT_DIM})
	save_game()
	return lines

## v0.9.0 — 해당 등급 영단 전체 일괄 개봉
func open_yeongdan_all(tier: String) -> Array:
	if not GameData.YEONGDAN_ORDER.has(tier):
		return []
	var have: int = int(player.yeongdan.get(tier, 0))
	if have <= 0:
		if hud != null:
			hud.toast("%s이(가) 부족합니다 — 사냥·상자·퀘스트로 모으세요" % GameData.YEONGDAN_NAMES[tier])
		Sfx.play("click", -8.0)
		return []
	return open_yeongdan_tier(tier, have)

func _roll_yeongdan(tier: String, acc: Dictionary) -> void:
	var lvl: int = player.level
	var nslots: int = GameData.GEAR_SLOTS.size()
	match tier:
		"low":
			acc["gold"] = int(acc["gold"]) + randi_range(35, 80)
			if randf() < 0.50:
				acc["stones"] = int(acc["stones"]) + 1
			if randf() < 0.18:
				acc["stones"] = int(acc["stones"]) + 1
			if randf() < 0.10:
				acc["shards"] = int(acc["shards"]) + 1
			if randf() < 0.05:
				acc["items"].append(GameData.make_gear(GameData.GEAR_SLOTS[randi() % nslots], 0 if randf() < 0.8 else 1, maxi(1, lvl)))
			if randf() < 0.06:
				acc["gold"] = int(acc["gold"]) + 60
		"mid":
			acc["gold"] = int(acc["gold"]) + randi_range(140, 280)
			acc["stones"] = int(acc["stones"]) + randi_range(2, 4)
			if randf() < 0.45:
				acc["break"] = int(acc["break"]) + 1
			if randf() < 0.32:
				acc["shards"] = int(acc["shards"]) + 1
			if randf() < 0.32:
				acc["items"].append(GameData.make_gear(GameData.GEAR_SLOTS[randi() % nslots], randi_range(1, 2), lvl + 1))
			if randf() < 0.14:
				var ts: Array = GameData.TAL_SET_ORDER
				acc["talismans"].append(GameData.make_talisman(str(ts[randi() % ts.size()]), 1, lvl + 1))
		"high":
			acc["gold"] = int(acc["gold"]) + randi_range(400, 750)
			acc["stones"] = int(acc["stones"]) + randi_range(5, 9)
			acc["break"] = int(acc["break"]) + randi_range(1, 2)
			acc["shards"] = int(acc["shards"]) + 1 + (1 if randf() < 0.4 else 0)
			acc["items"].append(GameData.make_gear(GameData.GEAR_SLOTS[randi() % nslots], 2 + (1 if randf() < 0.4 else 0), lvl + 2))
			if randf() < 0.35:
				var ts2: Array = GameData.TAL_SET_ORDER
				acc["talismans"].append(GameData.make_talisman(str(ts2[randi() % ts2.size()]), 2, lvl + 2))

func exchange_skill_shards() -> Dictionary:
	var cost: int = GameData.SHARD_EXCHANGE_COST
	if player.skill_shards < cost:
		if hud != null:
			hud.toast("도술 조각이 부족합니다 (%d / %d)" % [player.skill_shards, cost])
		Sfx.play("click", -8.0)
		return {}
	var locked: Array = []
	for sid in GameData.SKILLS.keys():
		if not player.unlocked.has(sid):
			locked.append(sid)
	player.skill_shards -= cost
	var out: Dictionary = {}
	if locked.is_empty():
		player.gold += GameData.SHARD_FALLBACK_GOLD
		out = {"text": "도술 조각 %d개 → +%s 엽전" % [cost, Ui.fmt(GameData.SHARD_FALLBACK_GOLD)], "color": Ui.GOLD}
	else:
		var got: String = str(locked[randi() % locked.size()])
		unlock_skill(got, true)
		out = {"text": "도술 조각 %d개 → 새 도술 [%s] 해금!" % [cost, GameData.skill_name(got)], "color": Ui.GOLD}
	if hud != null:
		hud.toast(str(out["text"]), Ui.GOLD)
	Sfx.play("levelup", -5.0, 1.25)
	save_game()
	return out

# =====================================================================
#  v0.2.0 — 문파(길드) 프로토타입: 협력 수련 · 분신 토벌령 · 문파 상점
# =====================================================================

func _week_id() -> int:
	return int(Time.get_unix_time_from_system() / 604800.0)

func _guild_refresh_week() -> void:
	if player == null:
		return
	var wid: int = _week_id()
	if player.guild_week_id != wid:
		player.guild_week_id = wid
		player.guild_weekly_dmg = 0.0
		player.guild_weekly_claimed = false

func guild_train(idx: int) -> bool:
	if idx < 0 or idx >= GameData.GUILD_LANTERNS.size():
		return false
	var gd: Dictionary = GameData.GUILD_LANTERNS[idx]
	var lv: int = int(player.guild_lanterns[idx])
	if lv >= int(gd["max"]):
		if hud != null:
			hud.toast("%s은(는) 이미 최고 단계입니다" % str(gd["name"]), Ui.GOLD)
		return false
	var cost: int = int(gd["cost_base"]) + lv * int(gd["cost_grow"])
	if player.guild_contrib < cost:
		if hud != null:
			hud.toast("문파 공헌도가 부족합니다 — 필요 %d (보유 %d)" % [cost, player.guild_contrib])
		Sfx.play("click", -8.0)
		return false
	player.guild_contrib -= cost
	player.guild_lanterns[idx] = lv + 1
	player.recalc()
	var msg: String = "%s Lv.%d 달성! %s" % [str(gd["name"]), lv + 1, str(gd["desc"])]
	if int(gd.get("slot_at", -1)) == lv + 1:
		var slots: int = player.deck_slots()
		msg = "통찰 석등 Lv.%d 달성 — 도술 슬롯 %d칸으로 확장!" % [lv + 1, slots]
		if hud != null:
			hud.banner("도술 슬롯 확장!", "문파 협력 수련 — 도술 슬롯 %d칸 해금" % slots, Ui.GOLD)
			hud._refresh_textures()
		Sfx.play("levelup", -1.0)
	else:
		Sfx.play("levelup", -6.0, 1.1)
	if hud != null:
		hud.toast(msg, Ui.GOLD)
	save_game()
	return true

func guild_weekly_tier() -> int:
	_guild_refresh_week()
	var t := -1
	for i in GameData.GUILD_WEEKLY_TIERS.size():
		if player.guild_weekly_dmg >= float(GameData.GUILD_WEEKLY_TIERS[i]["dmg"]):
			t = i
	return t

func guild_claim_weekly() -> Dictionary:
	_guild_refresh_week()
	var t: int = guild_weekly_tier()
	if t < 0:
		if hud != null:
			hud.toast("분신 토벌령 기록이 부족합니다 — 보스 누적 딜 3,000 이상 필요 (현재 %s)" % Ui.fmt(int(player.guild_weekly_dmg)))
		Sfx.play("click", -8.0)
		return {}
	if player.guild_weekly_claimed:
		if hud != null:
			hud.toast("이번 주 분신 토벌령 보상은 이미 수령했습니다 — 다음 주에 다시 기록하세요")
		return {}
	var tier: Dictionary = GameData.GUILD_WEEKLY_TIERS[t]
	player.guild_weekly_claimed = true
	player.guild_contrib += int(tier["contrib"])
	player.stones += int(tier["stones"])
	player.break_stones += int(tier["break"])
	var parts: Array = ["공헌도 +%d" % int(tier["contrib"]), "강화석 +%d" % int(tier["stones"])]
	if int(tier["break"]) > 0:
		parts.append("돌파석 +%d" % int(tier["break"]))
	if int(tier.get("yd_high", 0)) > 0:
		player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) + int(tier["yd_high"])
		parts.append("상급 영단 +%d" % int(tier["yd_high"]))
	if int(tier.get("coin", 0)) > 0:
		player.gold_coin += int(tier["coin"])
		parts.append("금전 +%d" % int(tier["coin"]))
	for bi in int(tier.get("bp", 0)):
		var gbpid: String = GameData.random_blueprint_id(0.5)
		if give_blueprint(gbpid, 1, true):
			parts.append("도안 %s" % str(GameData.blueprint_def(gbpid)["bp_name"]))
	if hud != null:
		hud.toast("분신 토벌령 주간 보상 [%s] 수령!  %s" % [str(tier["name"]), " · ".join(parts)], Ui.GOLD)
		hud.flash_screen(Color(1.0, 0.84, 0.42, 0.25), 0.3)
	Sfx.play("coin", -1.0)
	Sfx.play("levelup", -8.0, 1.15)
	save_game()
	return tier

func guild_buy(id: String) -> bool:
	_guild_refresh_week()
	var def: Dictionary = {}
	var is_skill := false
	for d in GameData.GUILD_SHOP:
		if str(d["id"]) == id:
			def = d
			break
	if def.is_empty():
		for d2 in GameData.GUILD_SKILL_SHOP:
			if str(d2["id"]) == id:
				def = d2
				is_skill = true
				break
	if def.is_empty():
		return false
	var cost: int = int(def["cost"])
	if player.guild_contrib < cost:
		if hud != null:
			hud.toast("문파 공헌도가 부족합니다 — %d 필요 (보유 %d)" % [cost, player.guild_contrib])
		Sfx.play("click", -8.0)
		return false
	if is_skill:
		var sk: String = str(def["skill"])
		if player.unlocked.has(sk):
			if hud != null:
				hud.toast("이미 습득한 특수 도술입니다: [%s] — 메뉴 [도술]에서 돌파·각성하세요" % GameData.skill_name(sk), Ui.GOLD)
			Sfx.play("click", -7.0)
			return false
		var tok: int = int(def.get("tokens", 0))
		if player.sect_tokens < tok:
			if hud != null:
				hud.toast("무용의 증표가 부족합니다 — %d개 필요 (보유 %d) · 문파 전장에서 획득" % [tok, player.sect_tokens])
			Sfx.play("click", -8.0)
			return false
		player.guild_contrib -= cost
		player.sect_tokens -= tok
		unlock_skill(sk, true)
		Sfx.play("levelup", -2.0, 1.22)
		if hud != null:
			hud.banner("특수 도술 해금!", "[%s] — 메뉴 [스킬 덱]에서 장착" % GameData.skill_name(sk), def.get("color", Ui.GOLD))
			hud.toast("문파 상점 교환: 특수 도술 [%s] 해금 (공헌도 %d · 무용의 증표 %d)" % [GameData.skill_name(sk), cost, tok], Ui.GOLD)
			hud.flash_screen(Color(1.0, 0.86, 0.5, 0.25), 0.3)
		save_game()
		return true
	player.guild_contrib -= cost
	match id:
		"stones":
			player.stones += 5
		"breakstone":
			player.break_stones += 1
		"yeongdan_mid":
			player.yeongdan["mid"] = int(player.yeongdan.get("mid", 0)) + 1
		"yeongdan_high":
			player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) + 1
		"shards":
			player.skill_shards += 2
		"talisman":
			var ts: Array = GameData.TAL_SET_ORDER
			give_talisman(GameData.make_talisman(str(ts[randi() % ts.size()]), 1 + (1 if randf() < 0.3 else 0), player.level + 2), true)
	Sfx.play("talisman", -4.0, 1.1)
	if hud != null:
		hud.toast("문파 상점 교환: %s (-%d 공헌도)" % [str(def["name"]), cost], Ui.GOLD)
	save_game()
	return true

# =====================================================================
#  v0.7.0 — 문파 창고(보관/꺼내기) · 문파 공헌 버프 3종
# =====================================================================

func guild_deposit(kind: String) -> bool:
	if not GameData.GUILD_WAREHOUSE.has(kind):
		return false
	var wd: Dictionary = GameData.GUILD_WAREHOUSE[kind]
	var unit: int = int(wd["unit"])
	var ok := false
	match kind:
		"stones":
			if player.stones >= unit:
				player.stones -= unit
				ok = true
		"gistone":
			if player.gi_stones >= unit:
				player.gi_stones -= unit
				ok = true
		"yeongdan_high":
			if int(player.yeongdan.get("high", 0)) >= unit:
				player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) - unit
				ok = true
	if not ok:
		if hud != null:
			hud.toast("[%s]이(가) 부족합니다 — %d개 필요" % [str(wd["name"]), unit], Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return false
	player.guild_warehouse[kind] = int(player.guild_warehouse.get(kind, 0)) + 1
	Sfx.play("talisman", -5.0, 1.08)
	if hud != null:
		hud.toast("문파 창고 보관: %s %d개 (+%d 창고 포인트) · 총 %d점" % [str(wd["name"]), unit, int(wd["points"]), GameData.guild_warehouse_points(player.guild_warehouse)], Ui.GOLD)
	save_game()
	return true

func guild_withdraw(kind: String) -> bool:
	if not GameData.GUILD_WAREHOUSE.has(kind):
		return false
	var wd: Dictionary = GameData.GUILD_WAREHOUSE[kind]
	if int(player.guild_warehouse.get(kind, 0)) < 1:
		if hud != null:
			hud.toast("문파 창고에 꺼낼 [%s]이(가) 없습니다" % str(wd["name"]))
		Sfx.play("click", -8.0)
		return false
	player.guild_warehouse[kind] = int(player.guild_warehouse.get(kind, 0)) - 1
	var unit: int = int(wd["unit"])
	match kind:
		"stones":
			player.stones += unit
		"gistone":
			player.gi_stones += unit
		"yeongdan_high":
			player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) + unit
	Sfx.play("coin", -6.0, 1.1)
	if hud != null:
		hud.toast("문파 창고에서 꺼냄: %s %d개" % [str(wd["name"]), unit], Ui.GOLD)
	save_game()
	return true

func guild_buff_level(idx: int) -> int:
	if idx < 0 or idx >= GameData.GUILD_BUFFS.size() or idx >= player.guild_buffs.size():
		return 0
	return int(player.guild_buffs[idx])

func guild_buy_buff(idx: int) -> bool:
	if idx < 0 or idx >= GameData.GUILD_BUFFS.size():
		return false
	var bd: Dictionary = GameData.GUILD_BUFFS[idx]
	var lv: int = guild_buff_level(idx)
	if lv >= int(bd["max"]):
		if hud != null:
			hud.toast("[%s] 버프는 이미 최고 단계(Lv.%d)입니다" % [str(bd["name"]), int(bd["max"])], Ui.GOLD)
		return false
	var cost: int = GameData.guild_buff_cost(idx, lv)
	if player.guild_contrib < cost:
		if hud != null:
			hud.toast("문파 공헌도가 부족합니다 — [%s] Lv.%d 비용 %d (보유 %d)" % [str(bd["name"]), lv + 1, cost, player.guild_contrib], Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return false
	player.guild_contrib -= cost
	player.guild_buffs[idx] = lv + 1
	player.recalc()
	Sfx.play("levelup", -5.0, 1.12)
	if hud != null:
		hud.toast("문파 공헌 버프 활성화! [%s] Lv.%d — %s (공헌도 -%d)" % [str(bd["name"]), lv + 1, str(bd["desc"]), cost], bd["color"])
	save_game()
	return true

# =====================================================================
#  v0.4.0 — 도술 돌파·각성 / 기운 발현 / 내면의 길
# =====================================================================

func skill_breakthrough(sid: String) -> bool:
	if not GameData.SKILLS.has(sid) or not player.unlocked.has(sid):
		return false
	var lv: int = player.skill_bt_level(sid)
	if lv >= GameData.SKILL_BREAK_MAX:
		if hud != null:
			hud.toast("[%s]은(는) 이미 6돌파 완성 — [도술 각성]으로 남는 조각을 쓰세요" % GameData.skill_name(sid), Ui.GOLD)
		return false
	var cost: int = GameData.skill_break_cost(lv)
	if player.skill_shards < cost:
		if hud != null:
			hud.toast("도술 조각이 부족합니다 — 필요 %d개 (보유 %d) · 사냥·영단·비경·전장으로 모으세요" % [cost, player.skill_shards])
		Sfx.play("click", -8.0)
		return false
	player.skill_shards -= cost
	player.skill_bt[sid] = lv + 1
	var sname: String = GameData.skill_name(sid)
	var to_max: bool = lv + 1 >= GameData.SKILL_BREAK_MAX
	# 돌파 성공 피드백: 금빛 기둥·링 + 화면 플래시 + 전용 효과음
	var bpos: Vector2 = player.pos
	fx.ring(bpos, 1.4, Color(1.0, 0.84, 0.4), 0.55, 0.24, 2.8)
	fx.pillar(bpos, 0.9, Color(1.0, 0.85, 0.45), 0.6, 5.5)
	fx.sparks(bpos, Color(1.0, 0.88, 0.5), 16, 5.5, 0.24, true)
	fx.popup(bpos + Vector2(0, -4.2), "도술 돌파 %d/6!" % (lv + 1), Color(1.0, 0.86, 0.45), 30, true)
	if hud != null:
		hud._refresh_textures()
		if to_max:
			hud.banner("도술 6돌파 완성!", "%s — %s" % [sname, GameData.skill_bonus_text(sid)], Color(1.0, 0.84, 0.42))
			hud.flash_screen(Color(1.0, 0.86, 0.45, 0.34), 0.32)
		else:
			hud.toast("도술 돌파 성공! [%s] %d/6 — 피해 +6%% · 쿨타임 -3%% (조각 %d 소모)" % [sname, lv + 1, cost], Color(1.0, 0.86, 0.5))
			hud.flash_screen(Color(1.0, 0.86, 0.45, 0.18), 0.22)
	if to_max:
		Sfx.play("ult", -9.0, 1.35)
		add_shake(0.35)
	Sfx.play("levelup", -4.0, 1.05 + 0.04 * float(lv))
	save_game()
	return true

func skill_awaken() -> bool:
	var lv: int = player.skill_awaken_lv
	if lv >= GameData.SKILL_AWAKEN_MAX:
		if hud != null:
			hud.toast("도술 각성이 이미 최고 단계(%d/%d)입니다" % [GameData.SKILL_AWAKEN_MAX, GameData.SKILL_AWAKEN_MAX], Ui.GOLD)
		return false
	var cost: int = GameData.skill_awaken_cost(lv)
	if player.skill_shards < cost:
		if hud != null:
			hud.toast("도술 조각이 부족합니다 — 각성 %d→%d에 %d개 필요 (보유 %d)" % [lv, lv + 1, cost, player.skill_shards])
		Sfx.play("click", -8.0)
		return false
	player.skill_shards -= cost
	player.skill_awaken_lv = lv + 1
	player.recalc()
	var apos: Vector2 = player.pos
	fx.ring(apos, 1.5, Color(0.72, 0.62, 1.0), 0.55, 0.24, 2.8)
	fx.glow(apos, 3.0, Color(0.72, 0.6, 1.0), 0.6)
	fx.sparks(apos, Color(0.85, 0.75, 1.0), 14, 5.0, 0.22, true)
	fx.popup(apos + Vector2(0, -4.2), "도술 각성 Lv.%d!" % (lv + 1), Color(0.82, 0.72, 1.0), 30, true)
	if hud != null:
		hud.toast("도술 각성 Lv.%d — 영구 스탯: 공격력 +%d%% · 스킬 피해 +%d%% (조각 %d 소모)" % [lv + 1, int(round(float(lv + 1) * GameData.SKILL_AWAKEN_ATK * 100.0)), int(round(float(lv + 1) * GameData.SKILL_AWAKEN_SKILL * 100.0)), cost], Color(0.85, 0.78, 1.0))
		hud.flash_screen(Color(0.72, 0.62, 1.0, 0.26), 0.28)
		if lv + 1 >= GameData.SKILL_AWAKEN_MAX:
			hud.banner("도술 각성 최고 단계!", "Lv.%d — 공격력 +%d%% · 스킬 피해 +%d%%" % [lv + 1, int(round(float(lv + 1) * GameData.SKILL_AWAKEN_ATK * 100.0)), int(round(float(lv + 1) * GameData.SKILL_AWAKEN_SKILL * 100.0))], Color(0.85, 0.78, 1.0))
			hud.bag_pulse = 1.0
	Sfx.play("levelup", -3.0, 1.12)
	if lv + 1 >= GameData.SKILL_AWAKEN_MAX:
		Sfx.play("ult", -10.0, 1.3)
	save_game()
	return true

func gi_unlock(branch: int) -> bool:
	if branch < 0 or branch >= GameData.GI_BRANCH_ORDER.size():
		return false
	var lv: int = int(player.gi_nodes[branch])
	var bid: String = str(GameData.GI_BRANCH_ORDER[branch])
	var bd: Dictionary = GameData.GI_BRANCHES[bid]
	if lv >= GameData.GI_NODE_MAX:
		if hud != null:
			hud.toast("%s 별자리가 이미 완성되었습니다" % str(bd["name"]), Ui.GOLD)
		return false
	var cost: int = GameData.gi_node_cost(lv)
	if player.gi_stones < cost:
		if hud != null:
			hud.toast("기운석이 부족합니다 — 필요 %d개 (보유 %d) · 사냥·보물상자·비경에서 획득" % [cost, player.gi_stones])
		Sfx.play("click", -8.0)
		return false
	player.gi_stones -= cost
	player.gi_nodes[branch] = lv + 1
	player.recalc()
	var bcol: Color = bd["color"]
	fx.ring(player.pos, 1.3, bcol, 0.55, 0.22, 2.6)
	fx.glow(player.pos, 2.8, bcol, 0.55)
	fx.sparks(player.pos, bcol.lightened(0.2), 14, 5.0, 0.22, true)
	fx.popup(player.pos + Vector2(0, -4.2), "%s 노드 %d/6!" % [str(bd["name"]), lv + 1], bcol.lightened(0.2), 28, true)
	if lv + 1 >= GameData.GI_NODE_MAX:
		fx.pillar(player.pos, 1.2, bcol, 0.7, 6.0)
		if hud != null:
			hud.banner("별자리 완성! %s" % str(bd["name"]), str(bd["full"]), bcol)
			hud.flash_screen(Color(bcol.r, bcol.g, bcol.b, 0.28), 0.3)
		Sfx.play("ult", -10.0, 1.3)
	if hud != null:
		hud.toast("기운 발현 — %s 노드 %d/6 해금: %s (기운석 %d 소모)" % [str(bd["name"]), lv + 1, str(bd["desc"]), cost], bcol.lightened(0.15))
	Sfx.play("talisman", -4.0, 1.05 + 0.05 * float(lv))
	save_game()
	return true

func inner_appraise(slot: int) -> bool:
	if slot < 0 or slot >= GameData.INNER_SLOTS:
		return false
	var cur: Dictionary = player.inner_path[slot]
	if not cur.is_empty():
		return inner_reroll(slot)
	if player.gold < GameData.INNER_APPRAISE_GOLD or player.gi_stones < GameData.INNER_GI_COST:
		if hud != null:
			hud.toast("내면의 길 감정 재료 부족 — 엽전 %s · 기운석 %d 필요" % [Ui.fmt(GameData.INNER_APPRAISE_GOLD), GameData.INNER_GI_COST])
		Sfx.play("click", -8.0)
		return false
	player.gold -= GameData.INNER_APPRAISE_GOLD
	player.gi_stones -= GameData.INNER_GI_COST
	var opt: Dictionary = GameData.inner_roll()
	opt["locked"] = 0
	player.inner_path[slot] = opt
	player.recalc()
	_feedback_inner(slot, opt, "감정")
	save_game()
	return true

func inner_reroll(slot: int) -> bool:
	if slot < 0 or slot >= GameData.INNER_SLOTS:
		return false
	var cur: Dictionary = player.inner_path[slot]
	if cur.is_empty():
		return inner_appraise(slot)
	if player.gold < GameData.INNER_REROLL_GOLD or player.gi_stones < GameData.INNER_GI_COST:
		if hud != null:
			hud.toast("내면의 길 리롤 재료 부족 — 엽전 %s · 기운석 %d 필요" % [Ui.fmt(GameData.INNER_REROLL_GOLD), GameData.INNER_GI_COST])
		Sfx.play("click", -8.0)
		return false
	var was_locked: int = int(cur.get("locked", 0))
	player.gold -= GameData.INNER_REROLL_GOLD
	player.gi_stones -= GameData.INNER_GI_COST
	var opt: Dictionary = GameData.inner_roll()
	opt["locked"] = was_locked
	player.inner_path[slot] = opt
	player.recalc()
	_feedback_inner(slot, opt, "리롤")
	save_game()
	return true

func inner_reroll_unlocked() -> int:
	# 잠금이 걸리지 않은 슬롯을 한꺼번에 리롤 (잠긴 슬롯은 유지)
	var n_unlocked := 0
	for i in GameData.INNER_SLOTS:
		if int((player.inner_path[i] as Dictionary).get("locked", 0)) != 1:
			n_unlocked += 1
	if n_unlocked <= 0:
		if hud != null:
			hud.toast("잠금이 걸리지 않은 슬롯이 없습니다 — 잠금을 해제하세요")
		Sfx.play("click", -8.0)
		return 0
	var need_gold: int = GameData.INNER_REROLL_GOLD * n_unlocked
	var need_gi: int = GameData.INNER_GI_COST * n_unlocked
	for i in GameData.INNER_SLOTS:
		var d: Dictionary = player.inner_path[i]
		if int(d.get("locked", 0)) != 1 and d.is_empty():
			need_gold += GameData.INNER_APPRAISE_GOLD - GameData.INNER_REROLL_GOLD
	if player.gold < need_gold or player.gi_stones < need_gi:
		if hud != null:
			hud.toast("전체 리롤 재료 부족 — 엽전 %s · 기운석 %d 필요" % [Ui.fmt(need_gold), need_gi])
		Sfx.play("click", -8.0)
		return 0
	player.gold -= need_gold
	player.gi_stones -= need_gi
	var best_r := -1
	var best_slot := -1
	var counted := 0
	for i in GameData.INNER_SLOTS:
		var d2: Dictionary = player.inner_path[i]
		if int(d2.get("locked", 0)) == 1:
			continue
		var opt: Dictionary = GameData.inner_roll()
		opt["locked"] = 0
		player.inner_path[i] = opt
		counted += 1
		if int(opt["rarity"]) > best_r:
			best_r = int(opt["rarity"])
			best_slot = i
	player.recalc()
	if best_slot >= 0:
		_feedback_inner(best_slot, player.inner_path[best_slot], "전체 리롤")
	if hud != null:
		hud.toast("내면의 길 전체 리롤 — 잠금 %d칸 유지 · %d칸 재감정 (엽전 %s · 기운석 %d)" % [GameData.INNER_SLOTS - counted, counted, Ui.fmt(need_gold), need_gi], Color(0.86, 0.82, 1.0))
	save_game()
	return counted

func inner_toggle_lock(slot: int) -> bool:
	if slot < 0 or slot >= GameData.INNER_SLOTS:
		return false
	var cur: Dictionary = player.inner_path[slot]
	if cur.is_empty():
		if hud != null:
			hud.toast("먼저 감정을 해야 잠글 수 있습니다")
		Sfx.play("click", -7.0)
		return false
	cur["locked"] = 0 if int(cur.get("locked", 0)) == 1 else 1
	Sfx.play("click", -4.0, 1.2 if int(cur["locked"]) == 1 else 0.9)
	if hud != null:
		hud.toast("내면의 길 %d번 슬롯 %s: %s" % [slot + 1, "잠금" if int(cur["locked"]) == 1 else "잠금 해제", GameData.inner_stat_text(cur)], Color(0.86, 0.82, 1.0) if int(cur["locked"]) == 1 else Ui.TEXT_DIM)
	save_game()
	return true

func _feedback_inner(slot: int, opt: Dictionary, action: String) -> void:
	var rc: Color = GameData.RARITY_COLORS[int(opt.get("rarity", 0))]
	fx.ring(player.pos, 1.2, rc, 0.5, 0.22, 2.4)
	fx.sparks(player.pos, rc.lightened(0.15), 12, 4.6, 0.22, true)
	fx.popup(player.pos + Vector2(0, -4.2), "내면의 길 %s — [%s] %s" % [action, GameData.RARITY_NAMES[int(opt.get("rarity", 0))], GameData.inner_stat_text(opt)], rc.lightened(0.2), 24, true)
	if hud != null:
		hud.toast("내면의 길 %d번 슬롯 %s → [%s] %s" % [slot + 1, action, GameData.RARITY_NAMES[int(opt.get("rarity", 0))], GameData.inner_stat_text(opt)], rc.lightened(0.15))
		if int(opt.get("rarity", 0)) >= 3:
			hud.flash_screen(Color(rc.r, rc.g, rc.b, 0.26), 0.3)
			hud.banner("%s 등장!" % GameData.RARITY_NAMES[int(opt["rarity"])], "내면의 길 — %s" % GameData.inner_stat_text(opt), rc)
			Sfx.play("ult", -12.0, 1.35)
	Sfx.play("talisman", -3.0, 1.0 + 0.08 * float(int(opt.get("rarity", 0))))

# =====================================================================
#  개발자 TEST 패널
# =====================================================================

func run_test_action(action: String) -> void:
	match action:
		"gold": test_grant_gold()
		"coin": test_grant_coin()
		"blueprint": test_give_blueprints()
		"offline": test_offline_2h()
		"market": market_refresh()
		"level": test_level_up()
		"levelmax": test_level_max()
		"skills": test_unlock_all_skills()
		"cosmetics": test_unlock_cosmetics()
		"talismans": test_give_talismans()
		"gear": test_give_hero_gear()
		"stones": test_give_stones()
		"breakstones": test_give_breakstones()
		"yeongdan": test_give_yeongdan()
		"contrib": test_give_contrib()
		"boss":
			if zone_id != "altar":
				travel_to_zone("altar")
			_spawn_boss()
			if hud != null:
				hud.modal_close()
		"chests": test_reset_chests()
		"codex": test_fill_codex()
		"heal": test_full_heal()
		"quest_skip": test_skip_quest()
		"shards": test_give_shards()
		"gistones": test_give_gistones()
		"tokens": test_give_tokens()
		"skillmax": test_skill_max()
		"guardians": test_give_guardians()
		"gokok": test_give_gokok()
		"worldboss": test_summon_world_boss()
		"combo": test_combo_demo()
		"mythgear": test_give_mythic_gear()
		"mythstone": test_give_myth_stones()
		"elite": test_spawn_field_elite()
		"relicshards": test_give_relic_shards()
		"relicmax": test_unlock_all_relics()
		_:
			pass

## v0.7.0 — 월드 보스 즉시 소환 (TEST 패널 · 자동 테스트)
func test_summon_world_boss(bid: String = "") -> bool:
	var target_id: String = bid
	if target_id == "":
		target_id = GameData.world_boss_for_zone(zone_id)
	if target_id == "" or not GameData.WORLD_BOSSES.has(target_id):
		target_id = "gumiho"
	var wb: Dictionary = GameData.WORLD_BOSSES.get(target_id, {})
	if wb.is_empty():
		return false
	if in_dungeon():
		exit_dungeon(true)
	var zid: String = str(wb["zone"])
	if zone_id != zid:
		travel_to_zone(zid)
	if hud != null:
		hud.modal_close()
	var ok: bool = _spawn_world_boss(target_id)
	if ok and hud != null:
		hud.toast("TEST: 월드 보스 [%s] 소환 — %s" % [str(wb["name"]), str(GameData.ZONES[zid]["name"])], Ui.GOLD)
	return ok

## v0.7.0 — 연계 콤보 시연 (표식 + 화상 → 업화 폭발)
func test_combo_demo() -> String:
	if hud != null:
		hud.modal_close()
	var spawn_p: Vector2 = player.pos + Vector2(2.8, 0.0)
	var m := Monster.new()
	m.setup(self, "kid", maxi(5, player.level), spawn_p, 4.0)
	add_child(m)
	monsters.append(m)
	m.apply_status("mark", 8.0, player.atk * 0.45)
	m.apply_status("burn", 6.0, player.atk * 0.45)
	return combo_last

## v0.8.0 — TEST: 신화 장비 6부위 지급
func test_give_mythic_gear() -> int:
	var ilvl: int = maxi(player.level + 3, 6)
	for sl in GameData.GEAR_SLOTS:
		var wt: String = "sword" if sl == "weapon" else ""
		give_gear(GameData.make_gear(sl, GameData.MYTH_RARITY, ilvl, wt), true)
	if hud != null:
		hud.toast("TEST: 신화 장비 6부위(무기·법의·투구·장갑·팔찌·허리띠) 지급 — 고유 옵션 + 신화 세트", GameData.MYTH_STONE_COLOR)
	Sfx.play("levelup", -3.0, 1.3)
	return GameData.GEAR_SLOTS.size()

## v0.8.0 — TEST: 신화 승급석 지급
func test_give_myth_stones(n: int = 10) -> int:
	player.myth_stones += n
	if hud != null:
		hud.toast("TEST: 신화 승급석 +%d 지급" % n, GameData.MYTH_STONE_COLOR)
	Sfx.play("talisman", -3.0, 1.2)
	return n

## v0.8.0 — TEST: 필드 정예 요괴 즉시 소환
func test_spawn_field_elite() -> Monster:
	if in_dungeon():
		exit_dungeon(true)
	if hud != null:
		hud.modal_close()
	if zone_id == "village":
		travel_to_zone("bamboo")
	player.auto_move = Vector2.ZERO
	if zone_id == "mirror":
		player.invuln = maxf(player.invuln, 9.0)
	var pr: Rect2 = play_rect()
	var sp: Vector2 = player.pos + Vector2(3.2, -1.2)
	sp.x = clampf(sp.x, pr.position.x + 1.4, pr.end.x - 1.4)
	sp.y = clampf(sp.y, pr.position.y + 1.4, pr.end.y - 1.4)
	var m: Monster = spawn_named_elite("", sp)
	return m

# ---- v0.8.0 — 대장간: 전설 → 신화 승급 ----
func myth_candidates() -> Array:
	var out: Array = []
	for sl in GameData.GEAR_SLOTS:
		var it = player.equipped.get(sl, null)
		if it is Dictionary and not (it as Dictionary).is_empty() and int(it.get("rarity", 0)) == 4:
			out.append({"src": "eq", "key": sl, "item": it})
	for i in player.gear_inv.size():
		var g = player.gear_inv[i]
		if g is Dictionary and not (g as Dictionary).is_empty() and int(g.get("rarity", 0)) == 4:
			out.append({"src": "inv", "key": str(i), "item": g})
	return out

func can_promote_myth() -> bool:
	return player.myth_stones >= int(GameData.MYTH_COST["myth_stones"]) and player.gokok >= int(GameData.MYTH_COST["gokok"])

func promote_mythic(src: String, key) -> bool:
	var it = null
	if src == "eq":
		it = player.equipped.get(str(key), null)
	elif src == "inv":
		var idx: int = int(key)
		if idx >= 0 and idx < player.gear_inv.size():
			it = player.gear_inv[idx]
	if not (it is Dictionary) or (it as Dictionary).is_empty():
		return false
	if int(it.get("rarity", 0)) != 4:
		if hud != null:
			hud.toast("전설 등급 장비만 신화로 승급할 수 있습니다", Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return false
	var need_m: int = int(GameData.MYTH_COST["myth_stones"])
	var need_g: int = int(GameData.MYTH_COST["gokok"])
	if player.myth_stones < need_m or player.gokok < need_g:
		if hud != null:
			hud.toast("신화 승급 재료 부족 — 신화 승급석 %d(보유 %d) · 곡옥 %d(보유 %d) · 월드 보스·미혹의 정원·이면 사냥터" % [need_m, player.myth_stones, need_g, player.gokok], Color(0.95, 0.6, 0.5))
		Sfx.play("click", -8.0)
		return false
	player.myth_stones -= need_m
	player.gokok -= need_g
	GameData.promote_gear_to_mythic(it)
	player.register_gear_codex(it)
	if src == "eq":
		player.recalc()
	check_titles()
	if hud != null:
		hud.toast("★ 신화 승급! [신화] %s — 고유: %s" % [str(it["name"]), GameData.mythic_unique_text(str(it.get("slot", "")))], GameData.MYTH_STONE_COLOR)
		hud.flash_screen(Color(0.86, 0.36, 1.0, 0.28), 0.3)
	fx.ring(player.pos, 1.6, GameData.MYTH_FRAME_PURPLE, 0.6, 0.24, 2.6)
	fx.pillar(player.pos, 1.1, GameData.MYTH_FRAME_PURPLE, 0.6, 5.5)
	Sfx.play("levelup", -1.0, 1.25)
	save_game()
	return true

func test_grant_gold(amount: int = 10000) -> void:
	player.gold += amount
	if hud != null:
		hud.toast("TEST: +%s 엽전 지급" % Ui.fmt(amount), Ui.GOLD)
	Sfx.play("coin", -3.0)

func test_level_up(n: int = 5) -> bool:
	var ups := 0
	while ups < n and player.level < GameData.MAX_LEVEL:
		player.gain_exp(float(GameData.exp_needed(player.level) - player.exp))
		ups += 1
	if hud != null:
		hud.toast("TEST: +%d 레벨 → Lv.%d" % [ups, player.level], Ui.GOLD)
	return ups > 0

## v0.9.0 — Lv.150 즉시 달성 (초월 사냥터·태고의 도사 테스트용)
func test_level_max() -> bool:
	if player.level >= GameData.MAX_LEVEL:
		return false
	var guard := 0
	while player.level < GameData.MAX_LEVEL and guard < 200:
		guard += 1
		player.gain_exp(float(GameData.exp_needed(player.level) - player.exp))
	check_titles()
	if hud != null:
		hud.toast("TEST: Lv.%d 달성 — 초월 사냥터 9·10구역 해금!" % GameData.MAX_LEVEL, Ui.GOLD)
		if hud.world == self and hud.quest_done_pulse >= 0.0:
			hud.banner("Lv.%d 달성!" % GameData.MAX_LEVEL, "태고의 심연 — 태고의 도사 칭호 획득!", Ui.GOLD)
	Sfx.play("levelup", -2.0, 1.3)
	return true

## v0.5.0 — 금전상 금옥: 금전 전용 보조 상점 구매
func buy_gold_shop(id: String) -> bool:
	var def: Dictionary = {}
	for d in GameData.GOLD_SHOP:
		if str(d["id"]) == id:
			def = d
			break
	if def.is_empty():
		return false
	var price: int = int(def["price"])
	if player.gold_coin < price:
		if hud != null:
			hud.toast("금전이 부족합니다 — %d 필요 (보유 %d) · 보스·문파·비경·거래소에서 획득" % [price, player.gold_coin])
		Sfx.play("click", -8.0)
		return false
	player.gold_coin -= price
	var n: int = int(def.get("n", 1))
	match str(def["kind"]):
		"break":
			player.break_stones += n
		"stones":
			player.stones += n
		"yeongdan_high":
			player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) + n
		"shards":
			player.skill_shards += n
		"gi":
			player.gi_stones += n
		"tokens":
			player.sect_tokens += n
		"blueprint3":
			give_blueprint(GameData.random_blueprint_id(0.0, 3), n, true)
		"blueprint4":
			give_blueprint(GameData.random_blueprint_id(0.0, 4), n, true)
	var msg: String = "금전상 금옥: [%s] 구매 완료 (-%d 금전)" % [str(def["name"]), price]
	if str(def["kind"]) == "blueprint3" or str(def["kind"]) == "blueprint4":
		msg = "금전상 금옥: %s %d장 획득 (-%d 금전)" % [str(def["name"]), n, price]
	if hud != null:
		hud.toast(msg, Ui.GOLD)
	Sfx.play("talisman", -3.0, 1.1)
	save_game()
	return true

func test_unlock_all_skills() -> int:
	var n := 0
	for id in GameData.SKILLS.keys():
		if not player.unlocked.has(id):
			player.unlocked.append(id)
			n += 1
	if hud != null:
		hud.toast("TEST: 전체 도술 %d종 해금 완료" % player.unlocked.size(), Ui.GOLD)
	Sfx.play("levelup", -5.0, 1.2)
	return n

func test_unlock_cosmetics() -> void:
	for o in GameData.OUTFIT_ORDER:
		if not player.outfits_owned.has(o):
			player.outfits_owned.append(o)
	for m in GameData.MOUNT_ORDER:
		if not player.mounts_owned.has(m):
			player.mounts_owned.append(m)
	for hh in GameData.HAT_ORDER:
		if not player.hats_owned.has(hh):
			player.hats_owned.append(hh)
	for ww in GameData.WEAPON_SKIN_ORDER:
		if not player.weapon_skins_owned.has(ww):
			player.weapon_skins_owned.append(ww)
	for aa in GameData.AURA_ORDER:
		if not player.auras_owned.has(aa):
			player.auras_owned.append(aa)
	if hud != null:
		hud.toast("TEST: 전체 외형(도포 %d·갓 %d·무기 %d) · 오라 %d · 탈것 %d종 해금" % [player.outfits_owned.size(), player.hats_owned.size(), player.weapon_skins_owned.size(), player.auras_owned.size(), player.mounts_owned.size()], Ui.GOLD)
	Sfx.play("talisman", -3.0, 1.1)

func test_give_talismans(n: int = 5) -> int:
	for i in n:
		give_talisman(GameData.make_talisman(GameData.TAL_SET_ORDER[i % GameData.TAL_SET_ORDER.size()], 3 if i < 3 else 2, player.level + 3))
	if hud != null:
		hud.toast("TEST: 고등급 부적 %d장 지급" % n, Ui.GOLD)
	return n

func test_give_hero_gear() -> int:
	var ilvl: int = maxi(player.level + 3, 6)
	for sl in GameData.GEAR_SLOTS:
		give_gear(GameData.make_gear(sl, 3, ilvl), true)
	if hud != null:
		hud.toast("TEST: 영웅 장비 6부위(무기·법의·투구·장갑·팔찌·허리띠) 지급", Ui.GOLD)
	return GameData.GEAR_SLOTS.size()

func test_give_stones(n: int = 30) -> int:
	player.stones += n
	if hud != null:
		hud.toast("TEST: 강화석 +%d 지급" % n, Color(1.0, 0.82, 0.45))
	Sfx.play("coin", -3.0, 1.2)
	return n

func test_give_breakstones(n: int = 10) -> int:
	player.break_stones += n
	if hud != null:
		hud.toast("TEST: 돌파석 +%d 지급" % n, Color(1.0, 0.55, 0.5))
	Sfx.play("talisman", -3.0, 0.9)
	return n

func test_give_yeongdan(low: int = 5, mid: int = 3, high: int = 2) -> void:
	player.yeongdan["low"] = int(player.yeongdan.get("low", 0)) + low
	player.yeongdan["mid"] = int(player.yeongdan.get("mid", 0)) + mid
	player.yeongdan["high"] = int(player.yeongdan.get("high", 0)) + high
	if hud != null:
		hud.toast("TEST: 영단 하급 +%d · 중급 +%d · 상급 +%d 지급" % [low, mid, high], Color(0.85, 0.75, 1.0))
	Sfx.play("potion", -3.0, 1.3)

func test_give_contrib(n: int = 100) -> int:
	player.guild_contrib += n
	if hud != null:
		hud.toast("TEST: 문파 공헌도 +%d 지급" % n, Ui.GOLD)
	Sfx.play("talisman", -3.0, 1.1)
	return n

func test_give_shards(n: int = 30) -> int:
	player.skill_shards += n
	if hud != null:
		hud.toast("TEST: 도술 조각 +%d 지급" % n, Color(0.85, 0.75, 1.0))
	Sfx.play("talisman", -3.0, 1.15)
	return n

func test_give_gistones(n: int = 20) -> int:
	player.gi_stones += n
	if hud != null:
		hud.toast("TEST: 기운석 +%d 지급" % n, Color(0.55, 0.94, 0.88))
	Sfx.play("talisman", -3.0, 1.3)
	return n

func test_give_tokens(n: int = 10) -> int:
	player.sect_tokens += n
	if hud != null:
		hud.toast("TEST: 무용의 증표 +%d 지급" % n, Ui.GOLD)
	Sfx.play("talisman", -3.0, 1.0)
	return n

func test_skill_max() -> int:
	var n := 0
	for id in GameData.SKILLS.keys():
		if not player.unlocked.has(id):
			player.unlocked.append(id)
		if player.skill_bt_level(str(id)) < GameData.SKILL_BREAK_MAX:
			player.skill_bt[str(id)] = GameData.SKILL_BREAK_MAX
			n += 1
	if hud != null:
		hud.toast("TEST: 전체 도술 %d종 6돌파 완성 (새 돌파 %d종)" % [GameData.SKILLS.size(), n], Ui.GOLD)
		hud._refresh_textures()
	Sfx.play("levelup", -3.0, 1.2)
	return n

func test_reset_chests() -> void:
	for z in GameData.ZONE_ORDER:
		chests_state[z] = [0, 0, 0]
	player.pos = Vector2(0.0, 0.0)
	load_zone(zone_id)
	if hud != null:
		hud.toast("TEST: 모든 구역 보물상자 초기화", Ui.GOLD)

func test_fill_codex() -> void:
	for k in GameData.CODEX_ORDER:
		player.codex[k] = GameData.CODEX_MAX
	player.recalc()
	_quest_sync_codex()
	if hud != null:
		hud.toast("TEST: 요괴 도감(화첩) 전체 완성", Ui.GOLD)

func test_full_heal() -> void:
	if not player.dead:
		player.hp = player.max_hp
		player.mp = player.max_mp
	if hud != null:
		hud.toast("TEST: HP/MP 완전 회복")
	Sfx.play("heal", -3.0)

func test_skip_quest() -> void:
	quest_prog = int(quest_def()["need"])
	_quest_completed_notify()

func test_grant_coin(amount: int = 100) -> int:
	player.gold_coin += amount
	if hud != null:
		hud.toast("TEST: 금전 +%d 지급" % amount, Color(1.0, 0.8, 0.3))
	Sfx.play("coin", -3.0, 0.9)
	return amount

func test_give_blueprints(n: int = 3) -> int:
	var got: int = 0
	for i in n:
		var bpid: String = GameData.random_blueprint_id(0.0, int(GameData.BP_RARITIES[i % GameData.BP_RARITIES.size()]))
		give_blueprint(bpid, 1, true)
		got += 1
	# 무기 4유형 중 도검 희귀 도안 확정 1장
	var sword_bp: String = GameData.blueprint_id(2, "sword")
	give_blueprint(sword_bp, 1, true)
	got += 1
	if hud != null:
		hud.toast("TEST: 제작 도안 %d장 지급 (희귀·영웅·전설)" % got, Ui.GOLD)
	Sfx.play("talisman", -3.0, 1.15)
	return got

func test_offline_2h() -> void:
	var rw: Dictionary = offer_offline_settlement(7200.0)
	if hud != null and not rw.is_empty():
		hud.modal_open = true
		hud.modal_kind = "offline"

# =====================================================================
#  저장 / 이어하기
# =====================================================================

func save_game() -> void:
	if player == null or player.dead or player.hp <= 0.0 or not pending_offline.is_empty():
		return
	player.mirror_stage = mirror_stage
	var d: Dictionary = player.to_save()
	d["zone"] = zone_id
	var spos: Vector2 = field_pos if in_dungeon() else player.pos
	d["pos"] = [spos.x, spos.y]
	d["chests"] = chests_state.duplicate(true)
	d["quest_idx"] = quest_idx
	d["quest_prog"] = quest_prog
	d["auto"] = field_auto if in_dungeon() else auto_hunt
	d["saved_at"] = int(Time.get_unix_time_from_system())
	d["market_listings"] = _market_for_save(market_listings)
	d["market_pending"] = _market_for_save(market_pending)
	d["market_refresh_t"] = market_refresh_t
	d["market_next_id"] = market_next_id
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()

static func read_save() -> Dictionary:
	if not FileAccess.file_exists("user://save.json"):
		return {}
	var f := FileAccess.open("user://save.json", FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary and int(parsed.get("ver", 0)) in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10] and parsed.has("deck"):
		return parsed
	return {}

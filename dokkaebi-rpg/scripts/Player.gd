class_name Player
extends Node3D
## 플레이어 (여명 도사) — 2.5D 빌보드 스프라이트 + 능력치/회피기/외형/탈것

const HERO_H := 3.3

var world = null
var level := 1
var exp := 0
var gold := 0
var hp_pot := 5
var mp_pot := 3
var stones := 0
var break_stones := 0
var skill_shards := 0
var gold_coin := 0
var blueprints := {}
var tower_best := 0
var dungeon_best := {"flame": 0, "den": 0, "tower": 0}
var yeongdan := {"low": 0, "mid": 0, "high": 0}
var kills := 0
var boss_kills := 0
var playtime := 0.0
var evade_count := 0
var potion_auto_pct := 50
var potion_cd := 0.0

var presets := {"A": ["fireball", "fireburst", "fireblade", "rush", "heal", ""], "B": ["fireblade", "rush", "thunder", "fireball", "heal", ""]}
var active_preset := "A"
var zone_clear := {"village": 0, "bamboo": 0, "fog": 0, "altar": 0, "waste": 0, "cave": 0, "ruins": 0, "pass": 0}
var guild_contrib := 0
var guild_lanterns := [0, 0, 0]
var guild_weekly_dmg := 0.0
var guild_week_id := 0
var guild_weekly_claimed := false

# ---- v0.4.0: 문파 증표 · 도술 돌파/각성 · 기운 발현 · 내면의 길 · 문파 전장 ----
var sect_tokens := 0
var gi_stones := 0
var skill_bt := {}
var skill_awaken_lv := 0
var gi_nodes := [0, 0, 0, 0, 0]
var inner_path: Array = [{}, {}, {}, {}]
var arena_clears := {"arena_defense": 0, "arena_relic": 0, "arena_trial": 0, "arena_garden": 0}
var arena_best := {"arena_defense": 0, "arena_relic": 0, "arena_trial": 0, "arena_garden": 0}
var carry_slow := 1.0
# v0.6.0 — 곡옥 · 가호 · 숙제 · 이면 · 장비 세트
var gokok := 0
var mirror_best := 0
var mirror_stage := 1
# v0.8.0 — 신화 승급석 · 미혹의 정원 AUTO 기운 선택 · 신화/정원 보정
var myth_stones := 0
var garden_auto := false
var cooldown_reduce := 0.0
var dmg_reduce := 0.0
var lifesteal := 0.0
var all_dmg_bonus := 0.0
var garden_atk_pct := 0.0
var garden_hp_pct := 0.0
var garden_crit_add := 0.0
var garden_crit_mult_add := 0.0
var garden_skill_mult_add := 0.0
var garden_ult_mult_add := 0.0
var garden_move_pct := 0.0
var garden_dodge_cd := 0.0
var garden_ult_gain_add := 0.0
var garden_dmg_reduce := 0.0
var garden_lifesteal := 0.0
var garden_combo_mult := 0.0
var garden_cdr := 0.0
var garden_chain_chance := 0.0
var garden_chain_targets := 0
var guardians := {}
var guardian_eq := ""
var daily_prog := {}
var daily_claimed := {}
var daily_key := 0
var weekly_prog := {}
var weekly_claimed := {}
var weekly_key := 0
var pve_dmg_bonus := 0.0
var boss_dmg_bonus := 0.0
var pvp_dmg_bonus := 0.0
var pvp_dmg_reduce := 0.0
var guardian_pve_bonus := 0.0
var guardian_arena_gauge := 0.0
var gear_set_counts := {}

var unlocked: Array = []
var deck: Array = []
var ult_gauge := 100.0
var equipped := {"weapon": null, "armor": null, "helm": null, "gloves": null, "bracelet": null, "belt": null}
var gear_inv: Array = []
var talismans: Array = []
var tal_eq: Array = [null, null, null, null, null]
var outfit := "default"
var mount := "none"
var outfits_owned: Array = ["default"]
var mounts_owned: Array = ["none"]
# v0.7.0 — 순수 외형 확장 (갓 · 무기 외형 · 염색 · 오라) + 문파 창고/버프 + 월드 보스 기록
var hat := "none"
var weapon_skin := "none"
var dye := "none"
var aura := "none"
var hats_owned: Array = ["none"]
var weapon_skins_owned: Array = ["none"]
var auras_owned: Array = ["none"]
var guild_warehouse := {"stones": 0, "gistone": 0, "yeongdan_high": 0}
var guild_buffs := [0, 0, 0]
var world_boss_kills := 0
var world_boss_best := {}
var combo_total := 0
var codex := {}
var codex_kills := {}
# ---- v0.9.0: 칭호 · 프리셋 이름 · 자동 타겟 우선순위 · 장비 도감 · 최고 콤보 ----
var titles_owned := {}
var title_eq := ""
var preset_names := {"A": "사냥 광역", "B": "보스 단일"}
var auto_target_mode := "nearest"
var gear_codex := {}
var best_combo := 0
# v1.0.0 — 신기(神器) 6종 · 신기 조각 · 오프닝 스토리 시청 기록
var relic_shards := 0
var relics := {}
var story_seen := 0

# ---- derived ----
var max_hp := 260.0
var max_mp := 100.0
var atk := 30.0
var defense := 10.0
var spd := 5.3
var crit := 0.08
var crit_mult := 1.6
var skill_mult := 1.0
var ult_mult := 1.0
var heal_mult := 1.0
var ult_gain_mult := 1.0
var dodge_cd_mult := 1.0
var move_mult := 1.0
var evade_bonus := 25.0
var regen_pct := 0.0
var regen_flat := 0.0
var accuracy := 0.0
var range_bonus := 0.0
var evasion := 0.0
var has_evade_ult_bonus := false
var buff_atk := 0.0
var buff_t := 0.0
var buff_def := 0.0
var shield_hp := 0.0
var shield_t := 0.0

# ---- runtime ----
var hp := 260.0
var mp := 100.0
var pos := Vector2.ZERO
var move_input := Vector2.ZERO
var auto_move := Vector2.ZERO
var input_locked := 0.0
var facing := 1
var aim := Vector2(1, 0)
var atk_cd := 0.0
var skill_cd := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var dodge_cd := 0.0
var dodge_inv := 0.0
var dodge_t := 0.0
var dodge_age := 9.0
var dodge_dir := Vector2.RIGHT
var dodge_in_danger := false
var dead := false
var dead_t := 0.0
var invuln := 0.0
var hurt_flash := 0.0
var attack_anim := 0.0
var potion_anim := 0.0
var walk_t := 0.0
var moving := false
var vel := Vector2.ZERO
var dust_t := 0.0
var wind_t := 0.0
var sprinting := false
var mount_phase := 0.0
var levelup_glow := 0.0
var time_alive := 0.0
var last_hurt_time := -10.0
var last_dodge_time := -10.0

# v1.0.0 — 역동 모션 상태 (호흡·바운스·탄성 스케일·돌진·도약·잔상)
var visual_facing := 1
var flip_punch_t := 0.0
var step_lunge_t := 0.0
var step_lunge_max := 0.12
var step_lunge_dir := Vector2.ZERO
var step_lunge_speed := 0.0
var ult_jump_t := 0.0
var ult_jump_max := 0.42
var ult_jump_h := 0.0
var afterimages: Array = []
var afterimage_total := 0
var _afterimage_spawn_t := 0.0
var motion_idle_breath := 0.0
var motion_run_bounce := 0.0
var motion_squash := 0.0

var sprite: Sprite3D
var mount_sprite: Sprite3D
var shadow: MeshInstance3D
var ring_node: MeshInstance3D
var _hero_tex: Texture2D
# v0.7.0 외형 비주얼 노드
var look_root: Node3D
var hat_root: Node3D
var weapon_root: Node3D
var aura_node: MeshInstance3D
var aura_particles: CPUParticles3D
var mount_trail: CPUParticles3D
var _hat_style := ""
var _weapon_style := ""
# v0.9.0 — 캐릭터 이름 · 장착 칭호 네임플레이트
var name_label: Label3D
var title_label: Label3D

func setup(p_world) -> void:
	world = p_world
	_hero_tex = _sheet_tex("char_hero.png", "char_hero_sheet.png")
	sprite = make_billboard(_hero_tex, HERO_H, true, 8)
	add_child(sprite)
	mount_sprite = make_billboard(_sheet_tex("mount_tiger.png", "mount_tiger_sheet.png"), 2.3, true, 8)
	mount_sprite.visible = false
	add_child(mount_sprite)
	# 발밑 그림자
	shadow = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	shadow.mesh = qm
	shadow.material_override = _shadow_mat()
	shadow.rotation.x = -PI * 0.5
	shadow.position = Vector3(0, 0.035, 0)
	shadow.scale = Vector3(1.7, 1.0, 1.1)
	add_child(shadow)
	# 발밑 계열 링
	ring_node = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 28
	tm.ring_segments = 4
	ring_node.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.85, 0.5, 0.55)
	ring_node.material_override = m
	ring_node.position = Vector3(0, 0.05, 0)
	ring_node.scale = Vector3(1.05, 1.0, 1.05)
	add_child(ring_node)
	# v0.9.0 — 캐릭터 이름 + 장착 칭호 [칭호] (이름 위에 빛나는 표시)
	name_label = Label3D.new()
	name_label.text = "시우주"
	name_label.font = Ui.serif()
	name_label.font_size = 26
	name_label.outline_size = 8
	name_label.modulate = Color(0.96, 0.93, 0.84)
	name_label.outline_modulate = Color(0.06, 0.04, 0.03)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.fixed_size = true
	name_label.pixel_size = 0.00095
	name_label.no_depth_test = true
	name_label.position = Vector3(0.0, HERO_H + 0.72, 0.0)
	add_child(name_label)
	title_label = Label3D.new()
	title_label.font = Ui.serif()
	title_label.font_size = 31
	title_label.outline_size = 12
	title_label.modulate = Color(1.0, 0.84, 0.38)
	title_label.outline_modulate = Color(0.28, 0.14, 0.02)
	title_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title_label.fixed_size = true
	title_label.pixel_size = 0.00102
	title_label.no_depth_test = true
	title_label.position = Vector3(0.0, HERO_H + 1.52, 0.0)
	title_label.visible = false
	add_child(title_label)
	# v0.7.0 — 갓 · 무기 외형 · 오라 · 탈것 흔적 노드
	look_root = Node3D.new()
	add_child(look_root)
	hat_root = Node3D.new()
	look_root.add_child(hat_root)
	weapon_root = Node3D.new()
	weapon_root.position = Vector3(0.82, 1.46, 0.18)
	look_root.add_child(weapon_root)
	aura_node = MeshInstance3D.new()
	var aq := QuadMesh.new()
	aq.size = Vector2(4.0, 4.0)
	aura_node.mesh = aq
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	am.albedo_texture = Ui.texture("res://assets/img/glow.png")
	am.albedo_color = Color(1, 1, 1, 0.4)
	am.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	am.billboard_keep_scale = true
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	aura_node.material_override = am
	aura_node.position = Vector3(0, 1.5, -0.35)
	aura_node.visible = false
	add_child(aura_node)
	aura_particles = _make_particle_node(14, 1.2, 0.95, Vector3(0, 1.0, 0), 0.18, 0.65, 0.09, 0.18)
	aura_particles.color = Color(1.0, 0.85, 0.45)
	aura_particles.emitting = false
	add_child(aura_particles)
	mount_trail = _make_particle_node(16, 0.55, 0.55, Vector3(0, 0.25, 0), 0.5, 1.5, 0.12, 0.26)
	mount_trail.color = Color(1.0, 0.8, 0.5)
	mount_trail.emitting = false
	add_child(mount_trail)
	_apply_look()

func _shadow_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Ui.texture("res://assets/img/shadow.png")
	m.albedo_color = Color(1, 1, 1, 1)
	m.no_depth_test = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _sheet_tex(single: String, sheet: String) -> Texture2D:
	if ResourceLoader.exists("res://assets/img/" + sheet):
		return Ui.texture("res://assets/img/" + sheet)
	return Ui.texture("res://assets/img/" + single)

func make_billboard(tex: Texture2D, h: float, discard: bool = true, frames: int = 1) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = false
	s.double_sided = true
	s.centered = true
	if frames > 1:
		s.hframes = frames
		s.frame = 6 if frames == 8 else 0
		if tex.get_width() < int(tex.get_height()) * 4:
			s.hframes = 1
			s.frame = 0
	if discard:
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.alpha_scissor_threshold = 0.4
	else:
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var th: float = maxf(1.0, float(tex.get_height()))
	s.pixel_size = h / th
	s.offset = Vector2(0, th * 0.5)
	return s

func _make_particle_node(amount_i: int, life: float, radius: float, grav: Vector3, vmin: float, vmax: float, smin: float, smax: float) -> CPUParticles3D:
	var cp := CPUParticles3D.new()
	cp.amount = amount_i
	cp.lifetime = life
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = radius
	cp.gravity = grav
	cp.initial_velocity_min = vmin
	cp.initial_velocity_max = vmax
	cp.scale_amount_min = smin
	cp.scale_amount_max = smax
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	cp.mesh = qm
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.albedo_texture = Ui.texture("res://assets/img/glow.png")
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	cp.material_override = pm
	cp.position = Vector3(0, 1.4, 0)
	cp.local_coords = false
	return cp

func _clear_children(n: Node) -> void:
	if n == null:
		return
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

func _cosmetic_mat(col: Color, emis: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.45
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emis
	else:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.05
	return m

func _rebuild_hat(style: String, col: Color, emis: float) -> void:
	if _hat_style == style and style != "none":
		var existing = hat_root.get_child(0) if hat_root.get_child_count() > 0 else null
		if existing != null:
			var mi: MeshInstance3D = existing.get_child(0) if existing.get_child_count() > 0 else null
			if mi != null and mi.material_override is StandardMaterial3D:
				var mm: StandardMaterial3D = mi.material_override
				mm.albedo_color = col
				mm.emission = col
		return
	_clear_children(hat_root)
	_hat_style = style
	hat_root.visible = style != "none"
	if style == "none":
		return
	var mat := _cosmetic_mat(col, emis)
	match style:
		"gat":
			var brim := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.74
			bm.bottom_radius = 0.74
			bm.height = 0.035
			bm.radial_segments = 20
			brim.mesh = bm
			brim.material_override = mat
			brim.position = Vector3(0, 2.86, 0)
			hat_root.add_child(brim)
			var crown := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.24
			cm.bottom_radius = 0.31
			cm.height = 0.34
			cm.radial_segments = 16
			crown.mesh = cm
			crown.material_override = mat
			crown.position = Vector3(0, 3.04, 0)
			hat_root.add_child(crown)
		"satgat":
			var cone := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.03
			sm.bottom_radius = 0.88
			sm.height = 0.42
			sm.radial_segments = 20
			cone.mesh = sm
			cone.material_override = mat
			cone.position = Vector3(0, 3.03, 0)
			hat_root.add_child(cone)
		"crown":
			var band := MeshInstance3D.new()
			var cm2 := CylinderMesh.new()
			cm2.top_radius = 0.34
			cm2.bottom_radius = 0.36
			cm2.height = 0.16
			cm2.radial_segments = 18
			band.mesh = cm2
			band.material_override = mat
			band.position = Vector3(0, 2.92, 0)
			hat_root.add_child(band)
			for k in 5:
				var a := TAU * float(k) / 5.0
				var prong := MeshInstance3D.new()
				var pbox := BoxMesh.new()
				pbox.size = Vector3(0.08, 0.26 + 0.08 * float(k % 2), 0.06)
				prong.mesh = pbox
				prong.material_override = mat
				prong.position = Vector3(cos(a) * 0.3, 3.1, sin(a) * 0.3)
				prong.rotation.z = -cos(a) * 0.22
				prong.rotation.x = sin(a) * 0.22
				hat_root.add_child(prong)
			var gem := MeshInstance3D.new()
			var gs := SphereMesh.new()
			gs.radius = 0.1
			gs.height = 0.2
			gem.mesh = gs
			gem.material_override = _cosmetic_mat(Color(1.0, 0.95, 0.7), 1.4)
			gem.position = Vector3(0, 2.94, 0.36)
			hat_root.add_child(gem)

func _rebuild_weapon(style: String, col: Color, emis: float) -> void:
	if _weapon_style == style and style != "none":
		var ex = weapon_root.get_child(0) if weapon_root.get_child_count() > 0 else null
		if ex != null:
			var mi: MeshInstance3D = ex.get_child(0) if ex.get_child_count() > 0 else null
			if mi != null and mi.material_override is StandardMaterial3D:
				var mm: StandardMaterial3D = mi.material_override
				mm.albedo_color = col
				mm.emission = col
		return
	_clear_children(weapon_root)
	_weapon_style = style
	weapon_root.visible = style != "none"
	if style == "none":
		return
	var mat := _cosmetic_mat(col, emis)
	match style:
		"sword":
			var blade := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(0.09, 1.32, 0.035)
			blade.mesh = bb
			blade.material_override = mat
			blade.position = Vector3(0, 0.55, 0)
			blade.rotation.z = -0.32
			weapon_root.add_child(blade)
			var guard := MeshInstance3D.new()
			var gb := BoxMesh.new()
			gb.size = Vector3(0.34, 0.07, 0.08)
			guard.mesh = gb
			guard.material_override = _cosmetic_mat(col.darkened(0.35), 0.4)
			guard.position = Vector3(-0.14, -0.08, 0)
			weapon_root.add_child(guard)
		"staff":
			var rod := MeshInstance3D.new()
			var rc := CylinderMesh.new()
			rc.top_radius = 0.045
			rc.bottom_radius = 0.055
			rc.height = 1.95
			rc.radial_segments = 10
			rod.mesh = rc
			rod.material_override = _cosmetic_mat(col.darkened(0.25), 0.5)
			rod.position = Vector3(0.06, 0.7, 0)
			rod.rotation.z = -0.18
			weapon_root.add_child(rod)
			var orb := MeshInstance3D.new()
			var os := SphereMesh.new()
			os.radius = 0.2
			os.height = 0.4
			orb.mesh = os
			orb.material_override = mat
			orb.position = Vector3(-0.11, 1.74, 0)
			weapon_root.add_child(orb)
		"fan":
			var leaf := MeshInstance3D.new()
			var lb := BoxMesh.new()
			lb.size = Vector3(0.62, 0.4, 0.035)
			leaf.mesh = lb
			leaf.material_override = mat
			leaf.position = Vector3(0.22, 0.24, 0)
			leaf.rotation.z = -0.5
			weapon_root.add_child(leaf)
		"bow":
			for side in [-1.0, 1.0]:
				var limb := MeshInstance3D.new()
				var lbb := BoxMesh.new()
				lbb.size = Vector3(0.06, 0.78, 0.05)
				limb.mesh = lbb
				limb.material_override = mat
				limb.position = Vector3(0.1, 0.35, 0)
				limb.rotation.z = 0.5 * side
				limb.position.x = 0.1 - 0.2 * absf(side) * 0.0
				limb.position.y = 0.35 + side * 0.33
				limb.position.x = 0.1 + (0.22 if side < 0.0 else -0.02)
				weapon_root.add_child(limb)

func effective_dye_color() -> Color:
	return GameData.effective_dye(outfit, dye)

func guild_exp_bonus() -> float:
	return float(GameData.GUILD_BUFFS[1]["per"]) * float(int(guild_buffs[1])) if guild_buffs.size() > 1 else 0.0

func guild_drop_bonus() -> float:
	return float(GameData.GUILD_BUFFS[2]["per"]) * float(int(guild_buffs[2])) if guild_buffs.size() > 2 else 0.0

func _apply_look() -> void:
	var dye_c: Color = effective_dye_color()
	sprite.modulate = dye_c
	var md: Dictionary = GameData.MOUNTS.get(mount, GameData.MOUNTS["none"])
	if str(md["sprite"]) != "":
		var single: String = str(md["sprite"])
		var sheet: String = single.replace(".png", "_sheet.png")
		mount_sprite.texture = _sheet_tex(single, sheet)
		if mount_sprite.texture.get_width() >= mount_sprite.texture.get_height() * 4:
			mount_sprite.hframes = 8
			mount_sprite.frame = 6
		else:
			mount_sprite.hframes = 1
			mount_sprite.frame = 0
		var th: float = maxf(1.0, float(mount_sprite.texture.get_height()))
		mount_sprite.pixel_size = float(md["h"]) / th
		mount_sprite.offset = Vector2(0, th * 0.5)
		mount_sprite.visible = true
		mount_sprite.modulate = dye_c.lerp(Color(1, 1, 1), 0.55)
		sprite.position = Vector3(0, 0.72, 0)
		shadow.scale = Vector3(2.4, 1.0, 1.5)
	else:
		mount_sprite.visible = false
		sprite.position = Vector3(0, 0, 0)
		shadow.scale = Vector3(1.7, 1.0, 1.1)
	if mount_trail != null:
		var tc: Color = md.get("trail", Color(1.0, 0.85, 0.5))
		mount_trail.color = tc
	# v0.7.0 — 갓 · 무기 · 염색 · 오라 실제 비주얼 반영
	var hd: Dictionary = GameData.HATS.get(hat, GameData.HATS["none"])
	if hat_root != null:
		if str(hd.get("style", "none")) == "none":
			_clear_children(hat_root)
			_hat_style = "none"
			hat_root.visible = false
		else:
			_rebuild_hat(str(hd["style"]), hd["color"], float(hd.get("emis", 0.0)))
			hat_root.visible = true
	var wd: Dictionary = GameData.WEAPON_SKINS.get(weapon_skin, GameData.WEAPON_SKINS["none"])
	if weapon_root != null:
		if str(wd.get("style", "none")) == "none":
			_clear_children(weapon_root)
			_weapon_style = "none"
			weapon_root.visible = false
		else:
			_rebuild_weapon(str(wd["style"]), wd["color"], float(wd.get("emis", 0.0)))
			weapon_root.visible = true
	var ad: Dictionary = GameData.AURAS.get(aura, GameData.AURAS["none"])
	var ac: Color = ad["color"]
	if aura_node != null:
		if aura == "none":
			aura_node.visible = false
		else:
			aura_node.visible = true
			var am: StandardMaterial3D = aura_node.material_override
			am.albedo_color = Color(ac.r, ac.g, ac.b, 0.26)
	if aura_particles != null:
		aura_particles.emitting = aura != "none"
		if aura != "none":
			aura_particles.color = ac
	var rm: StandardMaterial3D = ring_node.material_override
	var fam := GameData.synergy_family(deck)
	var c: Color = GameData.family_color(fam) if fam != "" else Color(1.0, 0.85, 0.5)
	if aura != "none":
		c = ac
	rm.albedo_color = Color(c.r, c.g, c.b, 0.5)

func apply_save(save: Dictionary) -> void:
	level = int(save.get("level", 1))
	exp = int(save.get("exp", 0))
	gold = int(save.get("gold", 0))
	hp_pot = int(save.get("hp_pot", 5))
	mp_pot = int(save.get("mp_pot", 3))
	stones = int(save.get("stones", 0))
	break_stones = int(save.get("break_stones", 0))
	skill_shards = int(save.get("skill_shards", 0))
	gold_coin = maxi(0, int(save.get("gold_coin", 0)))
	blueprints = {}
	var bps: Dictionary = save.get("blueprints", {})
	if bps is Dictionary:
		for bpid in bps.keys():
			var bd: Dictionary = GameData.blueprint_def(str(bpid))
			if not bd.is_empty() and int(bps[bpid]) > 0:
				blueprints[str(bpid)] = int(bps[bpid])
	tower_best = maxi(0, int(save.get("tower_best", 0)))
	dungeon_best = {"flame": 0, "den": 0, "tower": 0}
	var db: Dictionary = save.get("dungeon_best", {})
	if db is Dictionary:
		for dk in GameData.DUNGEON_ORDER:
			dungeon_best[dk] = maxi(0, int(db.get(dk, 0)))
	dungeon_best["tower"] = maxi(int(dungeon_best["tower"]), tower_best)
	yeongdan = {"low": 0, "mid": 0, "high": 0}
	var yd: Dictionary = save.get("yeongdan", {})
	for k in GameData.YEONGDAN_ORDER:
		yeongdan[k] = maxi(0, int(yd.get(k, 0)))
	potion_auto_pct = int(save.get("potion_auto_pct", 50))
	if not [0, 30, 50, 70].has(potion_auto_pct):
		potion_auto_pct = 50
	kills = int(save.get("kills", 0))
	boss_kills = int(save.get("boss_kills", 0))
	playtime = float(save.get("playtime", 0.0))
	evade_count = int(save.get("evade_count", 0))
	unlocked = []
	for id in save.get("unlocked", GameData.STARTER_SKILLS):
		if GameData.SKILLS.has(str(id)) and not unlocked.has(str(id)):
			unlocked.append(str(id))
	deck = []
	for id in save.get("deck", GameData.STARTER_DECK):
		var sid := str(id)
		if sid != "" and (not unlocked.has(sid) or GameData.SKILLS.has(sid)):
			deck.append(sid if unlocked.has(sid) else "")
		else:
			deck.append("")
	while deck.size() < GameData.MAX_DECK:
		deck.append("")
	if deck.size() > GameData.MAX_DECK:
		deck.resize(GameData.MAX_DECK)
	# 프리셋 A/B
	active_preset = str(save.get("active_preset", "A"))
	if active_preset != "A" and active_preset != "B":
		active_preset = "A"
	presets = {}
	var sp: Dictionary = save.get("presets", {})
	if sp is Dictionary and not sp.is_empty():
		for pk in ["A", "B"]:
			var arr: Array = []
			var src: Array = sp.get(pk, [])
			for i in GameData.MAX_DECK:
				var sid2 := str(src[i]) if i < src.size() else ""
				arr.append(sid2 if (sid2 != "" and unlocked.has(sid2) and GameData.SKILLS.has(sid2)) else "")
			presets[pk] = arr
	else:
		var pa: Array = deck.duplicate()
		var pb: Array = []
		for i in GameData.MAX_DECK:
			var sid3 := str(GameData.DEFAULT_PRESET_B[i]) if i < GameData.DEFAULT_PRESET_B.size() else ""
			pb.append(sid3 if unlocked.has(sid3) else "")
		presets = {"A": pa, "B": pb}
	if presets[active_preset] != deck:
		# 저장된 덱을 활성 프리셋으로 동기화 (없거나 비어 있을 때만)
		var cur_arr: Array = presets.get(active_preset, [])
		var has_any := false
		for v in cur_arr:
			if str(v) != "":
				has_any = true
		if not has_any:
			presets[active_preset] = deck.duplicate()
		else:
			deck = cur_arr.duplicate()
	# 구역 올클리어
	zone_clear = {}
	var zc: Dictionary = save.get("zone_clear", {})
	for z in GameData.ZONE_ORDER:
		zone_clear[z] = 1 if int(zc.get(z, 0)) == 1 else 0
	# 문파
	guild_contrib = maxi(0, int(save.get("guild_contrib", 0)))
	guild_lanterns = [0, 0, 0]
	var gl: Array = save.get("guild_lanterns", [0, 0, 0])
	for i in 3:
		guild_lanterns[i] = clampi(int(gl[i]) if i < gl.size() else 0, 0, int(GameData.GUILD_LANTERNS[i]["max"]))
	guild_weekly_dmg = maxf(0.0, float(save.get("guild_weekly_dmg", 0.0)))
	guild_week_id = int(save.get("guild_week_id", 0))
	guild_weekly_claimed = bool(save.get("guild_weekly_claimed", false))
	# v0.4.0
	sect_tokens = maxi(0, int(save.get("sect_tokens", 0)))
	gi_stones = maxi(0, int(save.get("gi_stones", 0)))
	skill_bt = {}
	var sbt: Dictionary = save.get("skill_bt", {})
	if sbt is Dictionary:
		for sid_k in sbt.keys():
			if GameData.SKILLS.has(str(sid_k)):
				var blv: int = clampi(int(sbt[sid_k]), 0, GameData.SKILL_BREAK_MAX)
				if blv > 0:
					skill_bt[str(sid_k)] = blv
	skill_awaken_lv = clampi(int(save.get("skill_awaken_lv", 0)), 0, GameData.SKILL_AWAKEN_MAX)
	gi_nodes = [0, 0, 0, 0, 0]
	var gn: Array = save.get("gi_nodes", [0, 0, 0, 0, 0])
	for i in 5:
		gi_nodes[i] = clampi(int(gn[i]) if i < gn.size() else 0, 0, GameData.GI_NODE_MAX)
	inner_path = [{}, {}, {}, {}]
	var ip: Array = save.get("inner_path", [])
	if ip is Array:
		for i in GameData.INNER_SLOTS:
			if i < ip.size() and ip[i] is Dictionary and not (ip[i] as Dictionary).is_empty():
				var idict: Dictionary = ip[i]
				if not GameData.inner_option_def(str(idict.get("option", ""))).is_empty():
					inner_path[i] = {"option": str(idict["option"]), "rarity": clampi(int(idict.get("rarity", 0)), 0, 4), "value": float(idict.get("value", 0.0)), "locked": 1 if int(idict.get("locked", 0)) == 1 else 0}
	arena_clears = {}
	arena_best = {}
	var ac_s: Dictionary = save.get("arena_clears", {})
	var ab_s: Dictionary = save.get("arena_best", {})
	for ak in GameData.ARENA_ORDER:
		arena_clears[ak] = maxi(0, int(ac_s.get(ak, 0)))
		arena_best[ak] = maxi(0, int(ab_s.get(ak, 0)))
	carry_slow = 1.0
	ult_gauge = clampf(float(save.get("ult_gauge", 100.0)), 0.0, 100.0)
	var eq: Dictionary = save.get("equipped", {})
	for sl in GameData.GEAR_SLOTS:
		var it = eq.get(sl, null)
		if it is Dictionary and not it.is_empty():
			equipped[sl] = GameData.normalize_gear((it as Dictionary).duplicate(true))
		else:
			equipped[sl] = null
	gear_inv = []
	for it in save.get("gear_inv", []):
		if it is Dictionary and not it.is_empty():
			gear_inv.append(GameData.normalize_gear((it as Dictionary).duplicate(true)))
	talismans = []
	for it in save.get("talismans", []):
		if it is Dictionary and not it.is_empty():
			talismans.append(it)
	var teq: Array = save.get("tal_eq", [null, null, null, null, null])
	for i in GameData.TAL_SLOTS:
		var t = teq[i] if i < teq.size() else null
		tal_eq[i] = t if (t is Dictionary and not t.is_empty()) else null
	outfit = str(save.get("outfit", "default"))
	if not GameData.OUTFITS.has(outfit):
		outfit = "default"
	outfits_owned = []
	for o in save.get("outfits_owned", ["default"]):
		if GameData.OUTFITS.has(str(o)) and not outfits_owned.has(str(o)):
			outfits_owned.append(str(o))
	if not outfits_owned.has(outfit):
		outfits_owned.append("default")
		outfit = "default"
	mount = str(save.get("mount", "none"))
	if not GameData.MOUNTS.has(mount):
		mount = "none"
	mounts_owned = []
	for mm in save.get("mounts_owned", ["none"]):
		if GameData.MOUNTS.has(str(mm)) and not mounts_owned.has(str(mm)):
			mounts_owned.append(str(mm))
	if not mounts_owned.has(mount):
		mounts_owned.append("none")
		mount = "none"
	# v0.7.0 — 갓 · 무기 외형 · 염색 · 오라
	hat = str(save.get("hat", "none"))
	if not GameData.HATS.has(hat):
		hat = "none"
	hats_owned = []
	for hh in save.get("hats_owned", ["none"]):
		if GameData.HATS.has(str(hh)) and not hats_owned.has(str(hh)):
			hats_owned.append(str(hh))
	if not hats_owned.has(hat):
		hats_owned.append("none")
		hat = "none"
	weapon_skin = str(save.get("weapon_skin", "none"))
	if not GameData.WEAPON_SKINS.has(weapon_skin):
		weapon_skin = "none"
	weapon_skins_owned = []
	for ww in save.get("weapon_skins_owned", ["none"]):
		if GameData.WEAPON_SKINS.has(str(ww)) and not weapon_skins_owned.has(str(ww)):
			weapon_skins_owned.append(str(ww))
	if not weapon_skins_owned.has(weapon_skin):
		weapon_skins_owned.append("none")
		weapon_skin = "none"
	dye = str(save.get("dye", "none"))
	if not GameData.DYES.has(dye):
		dye = "none"
	aura = str(save.get("aura", "none"))
	if not GameData.AURAS.has(aura):
		aura = "none"
	auras_owned = []
	for aa in save.get("auras_owned", ["none"]):
		if GameData.AURAS.has(str(aa)) and not auras_owned.has(str(aa)):
			auras_owned.append(str(aa))
	if not auras_owned.has(aura):
		auras_owned.append("none")
		aura = "none"
	guild_warehouse = {"stones": 0, "gistone": 0, "yeongdan_high": 0}
	var gw_in = save.get("guild_warehouse", {})
	if gw_in is Dictionary:
		for wk in GameData.GUILD_WAREHOUSE_ORDER:
			guild_warehouse[wk] = maxi(0, int((gw_in as Dictionary).get(wk, 0)))
	guild_buffs = [0, 0, 0]
	var gb_in = save.get("guild_buffs", [0, 0, 0])
	if gb_in is Array:
		for bi in GameData.GUILD_BUFFS.size():
			guild_buffs[bi] = clampi(int(gb_in[bi]) if bi < gb_in.size() else 0, 0, int(GameData.GUILD_BUFFS[bi]["max"]))
	world_boss_kills = maxi(0, int(save.get("world_boss_kills", 0)))
	world_boss_best = {}
	var wb_in = save.get("world_boss_best", {})
	if wb_in is Dictionary:
		for bid in GameData.WORLD_BOSS_ORDER:
			var gtxt: String = str((wb_in as Dictionary).get(bid, ""))
			if gtxt != "":
				world_boss_best[bid] = gtxt
	combo_total = maxi(0, int(save.get("combo_total", 0)))
	codex = {}
	var sc: Dictionary = save.get("codex", {})
	for k in GameData.CODEX_ORDER:
		codex[k] = clampi(int(sc.get(k, 0)), 0, GameData.CODEX_MAX)
	codex_kills = {}
	var sk: Dictionary = save.get("codex_kills", {})
	for k in GameData.CODEX_ORDER:
		codex_kills[k] = int(sk.get(k, 0))
	# v0.9.0 — 칭호 · 프리셋 이름 · 자동 타겟 우선순위 · 장비 도감 · 최고 콤보
	titles_owned = {}
	var to_in = save.get("titles_owned", {})
	if to_in is Dictionary:
		for tid in GameData.TITLE_ORDER:
			if int((to_in as Dictionary).get(tid, 0)) == 1:
				titles_owned[tid] = 1
	title_eq = str(save.get("title_eq", ""))
	if title_eq != "" and not titles_owned.has(title_eq):
		title_eq = ""
	preset_names = {}
	var pn_in = save.get("preset_names", {})
	for pk in ["A", "B"]:
		var pnm: String = str((pn_in as Dictionary).get(pk, "")) if pn_in is Dictionary else ""
		pnm = pnm.strip_edges()
		if pnm == "":
			pnm = "사냥 광역" if pk == "A" else "보스 단일"
		preset_names[pk] = pnm.substr(0, 12)
	auto_target_mode = str(save.get("auto_target_mode", "nearest"))
	if not ["nearest", "elite", "boss"].has(auto_target_mode):
		auto_target_mode = "nearest"
	gear_codex = {}
	var gc_in = save.get("gear_codex", {})
	if gc_in is Dictionary:
		for gk in (gc_in as Dictionary).keys():
			if int((gc_in as Dictionary)[gk]) == 1:
				gear_codex[str(gk)] = 1
	best_combo = maxi(0, int(save.get("best_combo", 0)))
	# v1.0.0 — 신기 조각 · 보유 신기(★1~★5) · 스토리 시청 기록
	relic_shards = maxi(0, int(save.get("relic_shards", 0)))
	relics = {}
	var rl_in = save.get("relics", {})
	if rl_in is Dictionary:
		for rid in GameData.RELIC_ORDER:
			var rstar: int = clampi(int((rl_in as Dictionary).get(rid, 0)), 0, GameData.RELIC_MAX_STAR)
			if rstar >= 1:
				relics[rid] = rstar
	story_seen = 1 if int(save.get("story_seen", 0)) == 1 else 0
	refresh_title_label()
	# v0.6.0 — 곡옥 · 가호 · 숙제 · 이면
	gokok = maxi(0, int(save.get("gokok", 0)))
	mirror_best = clampi(int(save.get("mirror_best", 0)), 0, GameData.MIRROR_MAX_STAGE)
	mirror_stage = clampi(int(save.get("mirror_stage", 1)), 1, GameData.MIRROR_MAX_STAGE)
	myth_stones = maxi(0, int(save.get("myth_stones", 0)))
	garden_auto = bool(save.get("garden_auto", false))
	reset_garden_mods()
	guardians = {}
	var gs = save.get("guardians", {})
	if gs is Dictionary and not (gs as Dictionary).is_empty():
		for gid in GameData.GUARDIAN_ORDER:
			if (gs as Dictionary).has(gid) and gs[gid] is Dictionary and int((gs[gid] as Dictionary).get("owned", 0)) == 1:
				var gd: Dictionary = gs[gid]
				guardians[str(gid)] = {"owned": 1, "lv": clampi(int(gd.get("lv", 1)), 1, GameData.GUARDIAN_MAX_LV), "awaken": clampi(int(gd.get("awaken", 0)), 0, GameData.GUARDIAN_AWAKEN_MAX)}
	else:
		guardians = GameData.guardian_default_state()
	guardian_eq = str(save.get("guardian_eq", "dokkaebi"))
	if guardian_eq != "" and not guardians.has(guardian_eq):
		guardian_eq = ""
	daily_prog = {}
	daily_claimed = {}
	var dp_in = save.get("daily_prog", {})
	var dc_in = save.get("daily_claimed", {})
	for q in GameData.DAILY_QUESTS:
		var qid: String = str(q["id"])
		daily_prog[qid] = maxi(0, int((dp_in as Dictionary).get(qid, 0)) if dp_in is Dictionary else 0)
		daily_claimed[qid] = 1 if (dc_in is Dictionary and int((dc_in as Dictionary).get(qid, 0)) == 1) else 0
	weekly_prog = {}
	weekly_claimed = {}
	var wp_in = save.get("weekly_prog", {})
	var wc_in = save.get("weekly_claimed", {})
	for q in GameData.WEEKLY_QUESTS:
		var qid2: String = str(q["id"])
		weekly_prog[qid2] = maxi(0, int((wp_in as Dictionary).get(qid2, 0)) if wp_in is Dictionary else 0)
		weekly_claimed[qid2] = 1 if (wc_in is Dictionary and int((wc_in as Dictionary).get(qid2, 0)) == 1) else 0
	daily_key = int(save.get("daily_key", 0))
	weekly_key = int(save.get("weekly_key", 0))
	# v0.9.0 — 보유 장비를 장비 도감에 자동 등록 (v8 이하 세이브 호환)
	for sl9 in GameData.GEAR_SLOTS:
		var gi9 = equipped.get(sl9, null)
		if gi9 is Dictionary and not (gi9 as Dictionary).is_empty():
			register_gear_codex(gi9)
	for gi9b in gear_inv:
		register_gear_codex(gi9b)
	recalc()
	var sh: float = float(save.get("hp", -1.0))
	var sm: float = float(save.get("mp", -1.0))
	hp = max_hp if sh < 0.0 else clampf(sh, 1.0, max_hp)
	mp = max_mp if sm < 0.0 else clampf(sm, 0.0, max_mp)
	_apply_look()

func to_save() -> Dictionary:
	sync_preset()
	var eq_out := {}
	for sl in GameData.GEAR_SLOTS:
		eq_out[sl] = equipped.get(sl, null)
	return {
		"ver": GameData.SAVE_VER, "level": level, "exp": exp, "gold": gold, "gold_coin": gold_coin, "hp_pot": hp_pot, "mp_pot": mp_pot,
		"stones": stones, "break_stones": break_stones, "skill_shards": skill_shards, "yeongdan": yeongdan.duplicate(),
		"blueprints": blueprints.duplicate(), "tower_best": tower_best, "dungeon_best": dungeon_best.duplicate(),
		"kills": kills, "boss_kills": boss_kills, "playtime": playtime, "evade_count": evade_count,
		"unlocked": unlocked.duplicate(), "deck": deck.duplicate(), "presets": presets.duplicate(true), "active_preset": active_preset,
		"potion_auto_pct": potion_auto_pct, "ult_gauge": ult_gauge,
		"equipped": eq_out,
		"gear_inv": gear_inv.duplicate(true),
		"talismans": talismans.duplicate(true), "tal_eq": tal_eq.duplicate(true),
		"outfit": outfit, "mount": mount, "outfits_owned": outfits_owned.duplicate(), "mounts_owned": mounts_owned.duplicate(),
		"hat": hat, "weapon_skin": weapon_skin, "dye": dye, "aura": aura,
		"hats_owned": hats_owned.duplicate(), "weapon_skins_owned": weapon_skins_owned.duplicate(), "auras_owned": auras_owned.duplicate(),
		"guild_warehouse": guild_warehouse.duplicate(), "guild_buffs": guild_buffs.duplicate(),
		"world_boss_kills": world_boss_kills, "world_boss_best": world_boss_best.duplicate(), "combo_total": combo_total,
		"codex": codex.duplicate(), "codex_kills": codex_kills.duplicate(), "zone_clear": zone_clear.duplicate(),
		"titles_owned": titles_owned.duplicate(), "title_eq": title_eq, "preset_names": preset_names.duplicate(),
		"auto_target_mode": auto_target_mode, "gear_codex": gear_codex.duplicate(), "best_combo": best_combo,
		"relic_shards": relic_shards, "relics": relics.duplicate(), "story_seen": story_seen,
		"guild_contrib": guild_contrib, "guild_lanterns": guild_lanterns.duplicate(), "guild_weekly_dmg": guild_weekly_dmg,
		"guild_week_id": guild_week_id, "guild_weekly_claimed": guild_weekly_claimed,
		"sect_tokens": sect_tokens, "gi_stones": gi_stones, "skill_bt": skill_bt.duplicate(true), "skill_awaken_lv": skill_awaken_lv,
		"gi_nodes": gi_nodes.duplicate(), "inner_path": inner_path.duplicate(true),
		"arena_clears": arena_clears.duplicate(), "arena_best": arena_best.duplicate(),
		"gokok": gokok, "mirror_best": mirror_best, "mirror_stage": mirror_stage, "myth_stones": myth_stones, "garden_auto": garden_auto,
		"guardians": guardians.duplicate(true), "guardian_eq": guardian_eq,
		"daily_prog": daily_prog.duplicate(), "daily_claimed": daily_claimed.duplicate(), "daily_key": daily_key,
		"weekly_prog": weekly_prog.duplicate(), "weekly_claimed": weekly_claimed.duplicate(), "weekly_key": weekly_key,
		"hp": hp, "mp": mp,
	}

## 현재 도술 슬롯 수 (기본 5칸 + 문파 통찰 석등 Lv.5 해금 1칸)
func deck_slots() -> int:
	var n: int = GameData.DECK_SIZE
	if guild_lanterns.size() > 2 and int(guild_lanterns[2]) >= int(GameData.GUILD_LANTERNS[2].get("slot_at", 999)):
		n += 1
	return mini(n, GameData.MAX_DECK)

func sync_preset() -> void:
	if presets == null or presets.is_empty():
		return
	var arr: Array = deck.duplicate()
	while arr.size() < GameData.MAX_DECK:
		arr.append("")
	if arr.size() > GameData.MAX_DECK:
		arr.resize(GameData.MAX_DECK)
	if deck_slots() < GameData.MAX_DECK:
		for i in range(deck_slots(), GameData.MAX_DECK):
			arr[i] = ""
	presets[active_preset] = arr

## 도술 프리셋 A/B 원터치 전환
func set_active_preset(p: String) -> bool:
	if not presets.has(p) or p == active_preset:
		return false
	sync_preset()
	active_preset = p
	var src: Array = presets.get(p, [])
	deck = []
	var slots: int = deck_slots()
	for i in GameData.MAX_DECK:
		var sid := str(src[i]) if i < src.size() else ""
		if i < slots and sid != "" and unlocked.has(sid) and GameData.SKILLS.has(sid):
			deck.append(sid)
		else:
			deck.append("")
	recalc()
	return true

func add_guild_weekly_damage(dmg: float) -> void:
	if dmg > 0.0:
		guild_weekly_dmg += dmg

func attack_range() -> float:
	return 3.3 + range_bonus

## 능력치 재계산 (레벨 + 장비 + 부적 세트 + 도감 + 구역 올클리어 + 문파 협력 수련)
func recalc() -> void:
	var b: Dictionary = GameData.base_stats(level)
	var e_atk := 0.0
	var e_def := 0.0
	var e_hp := 0.0
	var e_crit := 0.0
	var e_acc := 0.0
	var e_rng := 0.0
	var e_eva := 0.0
	var e_regen := 0.0
	for sl in GameData.GEAR_SLOTS:
		var it = equipped.get(sl, null)
		if it != null and it is Dictionary and not it.is_empty():
			var gs: Dictionary = GameData.gear_stats(it)
			e_atk += float(gs["atk"])
			e_def += float(gs["def"])
			e_hp += float(gs["hp"])
			e_crit += float(gs["crit"])
			e_acc += float(gs["acc"])
			e_rng += float(gs["rng"])
			e_eva += float(gs["eva"])
			e_regen += float(gs["regen"])
	# 부적 개별 능력치
	var t_atk := 0.0
	var t_hp := 0.0
	var t_def := 0.0
	var t_crit := 0.0
	var set_counts := {}
	for i in GameData.TAL_SLOTS:
		var t = tal_eq[i]
		if t != null:
			t_atk += float(t.get("atk", 0))
			t_hp += float(t.get("hp", 0))
			t_def += float(t.get("def", 0))
			t_crit += float(t.get("crit", 0))
			var sid: String = str(t.get("set", ""))
			set_counts[sid] = int(set_counts.get(sid, 0)) + 1
	# 세트 효과
	crit_mult = 1.6
	skill_mult = 1.0
	ult_mult = 1.0
	heal_mult = 1.0
	ult_gain_mult = 1.0
	dodge_cd_mult = 1.0
	move_mult = 1.0
	evade_bonus = 25.0
	regen_pct = 0.0
	has_evade_ult_bonus = false
	var atk_mult := 1.0
	var hp_mult := 1.0
	var def_mult := 1.0
	if int(set_counts.get("rabbit", 0)) >= 2:
		move_mult += 0.08
		dodge_cd_mult -= 0.15
	if int(set_counts.get("rabbit", 0)) >= 3:
		evade_bonus = 40.0
		has_evade_ult_bonus = true
	if int(set_counts.get("lotus", 0)) >= 2:
		heal_mult += 0.20
	if int(set_counts.get("lotus", 0)) >= 3:
		regen_pct = 0.012
	if int(set_counts.get("dokkaebi", 0)) >= 2:
		atk_mult += 0.08
	if int(set_counts.get("dokkaebi", 0)) >= 3:
		skill_mult += 0.15
	if int(set_counts.get("butterfly", 0)) >= 2:
		t_crit += 0.08
	if int(set_counts.get("butterfly", 0)) >= 3:
		crit_mult += 0.30
	if int(set_counts.get("phoenix", 0)) >= 2:
		ult_gain_mult += 0.25
	if int(set_counts.get("phoenix", 0)) >= 3:
		ult_mult += 0.30
	# 도감 영구 보너스
	var shards: int = GameData.codex_total_shards(codex)
	atk_mult += float(shards) * float(GameData.CODEX_BONUS_PER["atk_pct"])
	hp_mult += float(shards) * float(GameData.CODEX_BONUS_PER["hp_pct"])
	var codex_crit: float = float(shards) * float(GameData.CODEX_BONUS_PER["crit"])
	# 구역 올클리어 영구 보상
	var zc_crit := 0.0
	var zc_crit_mult := 0.0
	var zc_all_dmg := 0.0
	for z in GameData.ZONE_ORDER:
		if int(zone_clear.get(z, 0)) == 1 and GameData.ZONE_CLEAR_BONUS.has(z):
			var zb: Dictionary = GameData.ZONE_CLEAR_BONUS[z]
			atk_mult += float(zb.get("atk_pct", 0.0))
			hp_mult += float(zb.get("hp_pct", 0.0))
			def_mult += float(zb.get("def_pct", 0.0))
			skill_mult += float(zb.get("skill_pct", 0.0))
			ult_mult += float(zb.get("ult_pct", 0.0))
			zc_crit += float(zb.get("crit", 0.0))
			zc_crit_mult += float(zb.get("crit_mult", 0.0))
			zc_all_dmg += float(zb.get("all_dmg", 0.0))
	# 문파 협력 수련(석등 3종) 공용 스탯
	for i in 3:
		if i >= GameData.GUILD_LANTERNS.size():
			break
		var gd: Dictionary = GameData.GUILD_LANTERNS[i]
		var glv: int = int(guild_lanterns[i]) if i < guild_lanterns.size() else 0
		if glv <= 0:
			continue
		atk_mult += float(gd.get("atk_pct", 0.0)) * float(glv)
		hp_mult += float(gd.get("hp_pct", 0.0)) * float(glv)
		def_mult += float(gd.get("def_pct", 0.0)) * float(glv)
		skill_mult += float(gd.get("skill_pct", 0.0)) * float(glv)
	# v0.7.0 — 문파 공헌 버프 (전투의 가호: 공격력)
	if guild_buffs.size() > 0:
		atk_mult += float(GameData.GUILD_BUFFS[0]["per"]) * float(int(guild_buffs[0]))
	# 수련의 탑 최고층 영구 보상
	var tower_crit := 0.0
	for tm in GameData.TOWER_MILESTONES:
		if tower_best >= int(tm["floor"]):
			atk_mult += float(tm.get("atk_pct", 0.0))
			hp_mult += float(tm.get("hp_pct", 0.0))
			def_mult += float(tm.get("def_pct", 0.0))
			ult_mult += float(tm.get("ult_pct", 0.0))
			tower_crit += float(tm.get("crit", 0.0))
	# ---- v0.4.0: 도술 각성 영구 스탯 ----
	atk_mult += GameData.SKILL_AWAKEN_ATK * float(skill_awaken_lv)
	skill_mult += GameData.SKILL_AWAKEN_SKILL * float(skill_awaken_lv)
	# ---- v0.4.0: 기운 발현 노드 (별자리) ----
	var gi_crit := 0.0
	var gi_crit_dmg := 0.0
	var gi_acc := 0.0
	for bi in GameData.GI_BRANCH_ORDER.size():
		var bid: String = str(GameData.GI_BRANCH_ORDER[bi])
		var bd: Dictionary = GameData.GI_BRANCHES[bid]
		var nlv: int = int(gi_nodes[bi]) if bi < gi_nodes.size() else 0
		if nlv <= 0:
			continue
		var per: float = float(bd["per"])
		var total: float = per * float(nlv)
		var full: bool = nlv >= GameData.GI_NODE_MAX
		match bid:
			"atk":
				atk_mult += total + (0.05 if full else 0.0)
			"def":
				def_mult += total + (0.05 if full else 0.0)
			"hp":
				hp_mult += total + (0.06 if full else 0.0)
			"crit":
				gi_crit += total
				if full:
					gi_crit_dmg += 0.08
			"acc":
				gi_acc += total + (8.0 if full else 0.0)
				if full:
					skill_mult += 0.03
	# ---- v0.4.0: 내면의 길 잠재 옵션 ----
	var inner_crit := 0.0
	var inner_crit_dmg := 0.0
	var inner_acc := 0.0
	for sl in GameData.INNER_SLOTS:
		if sl >= inner_path.size():
			break
		var opt: Dictionary = inner_path[sl]
		if opt.is_empty() or not opt.has("option"):
			continue
		var v: float = float(opt.get("value", 0.0))
		match str(opt["option"]):
			"atk_pct": atk_mult += v / 100.0
			"def_pct": def_mult += v / 100.0
			"hp_pct": hp_mult += v / 100.0
			"crit": inner_crit += v / 100.0
			"acc": inner_acc += v
			"skill_pct": skill_mult += v / 100.0
			"ult_pct": ult_mult += v / 100.0
			"crit_dmg": inner_crit_dmg += v / 100.0
	crit_mult += gi_crit_dmg + inner_crit_dmg
	# ---- v1.0.0: 신기(神器) 6종 고유 패시브 (★ 수치 비례 · 세트/정원 보정 뒤에 합산) ----
	var relic_crit := 0.0
	# ---- v0.6.0: 장비 세트 효과 (사냥 특화 / 전장 특화 2·4·6세트) ----
	pve_dmg_bonus = 0.0
	boss_dmg_bonus = 0.0
	pvp_dmg_bonus = 0.0
	pvp_dmg_reduce = 0.0
	cooldown_reduce = 0.0
	dmg_reduce = 0.0
	lifesteal = 0.0
	all_dmg_bonus = 0.0
	gear_set_counts = {}
	var myth_acc := 0.0
	for sl2 in GameData.GEAR_SLOTS:
		var git = equipped.get(sl2, null)
		if git != null and git is Dictionary and not git.is_empty():
			var gset: String = str(git.get("set", ""))
			if int(git.get("rarity", 0)) >= GameData.MYTH_RARITY and gset == "":
				gset = "myth"
			if GameData.GEAR_SETS.has(gset) and int(git.get("rarity", 0)) >= 3:
				gear_set_counts[gset] = int(gear_set_counts.get(gset, 0)) + 1
			# v0.8.0 — 신화 장비 부위별 고유 옵션
			if int(git.get("rarity", 0)) >= GameData.MYTH_RARITY:
				var mu: Dictionary = GameData.mythic_unique(str(git.get("slot", "")))
				if not mu.is_empty():
					atk_mult += float(mu.get("atk_pct", 0.0))
					hp_mult += float(mu.get("hp_pct", 0.0))
					skill_mult += float(mu.get("skill_mult", 0.0))
					ult_mult += float(mu.get("ult_mult", 0.0))
					crit_mult += float(mu.get("crit_mult", 0.0))
					ult_gain_mult += float(mu.get("ult_gain", 0.0))
					cooldown_reduce += float(mu.get("cdr", 0.0))
					dmg_reduce += float(mu.get("dmg_reduce", 0.0))
					lifesteal += float(mu.get("lifesteal", 0.0))
					myth_acc += float(mu.get("acc", 0.0))
	for gsk in GameData.GEAR_SETS.keys():
		var scnt: int = int(gear_set_counts.get(gsk, 0))
		for tier in GameData.GEAR_SETS[gsk]["tiers"]:
			if scnt >= int(tier["count"]):
				pve_dmg_bonus += float(tier.get("pve", 0.0))
				boss_dmg_bonus += float(tier.get("boss", 0.0))
				pvp_dmg_bonus += float(tier.get("pvp", 0.0))
				pvp_dmg_reduce += float(tier.get("reduce", 0.0))
				atk_mult += float(tier.get("atk_pct", 0.0))
				hp_mult += float(tier.get("hp_pct", 0.0))
				skill_mult += float(tier.get("skill_pct", 0.0))
				crit_mult += float(tier.get("crit_mult", 0.0))
				ult_mult += float(tier.get("ult_mult", 0.0))
				ult_gain_mult += float(tier.get("ult_gain", 0.0))
				all_dmg_bonus += float(tier.get("all_dmg", 0.0))
				dmg_reduce += float(tier.get("dmg_reduce", 0.0))
				lifesteal += float(tier.get("lifesteal", 0.0))
	# v0.8.0 — 미혹의 정원 기운(축복) 런 한정 누적 보정
	atk_mult += garden_atk_pct
	hp_mult += garden_hp_pct
	crit_mult += garden_crit_mult_add
	skill_mult += garden_skill_mult_add
	ult_mult += garden_ult_mult_add
	move_mult += garden_move_pct
	dodge_cd_mult -= garden_dodge_cd
	ult_gain_mult += garden_ult_gain_add
	# ---- v1.0.0: 신기(神器) 6종 고유 패시브 (★ 수치 비례) ----
	for rid10 in GameData.RELIC_ORDER:
		var rstar10: int = GameData.relic_star(relics, str(rid10))
		if rstar10 <= 0 or not GameData.RELICS.has(str(rid10)):
			continue
		var rpd10: Dictionary = GameData.RELICS[str(rid10)]["passive"]
		for rk10 in rpd10.keys():
			var rv10: float = float(rpd10[rk10]) * float(rstar10)
			match str(rk10):
				"atk_pct": atk_mult += rv10
				"hp_pct": hp_mult += rv10
				"def_pct": def_mult += rv10
				"crit": relic_crit += rv10
				"crit_mult": crit_mult += rv10
				"skill_pct": skill_mult += rv10
				"ult_gain": ult_gain_mult += rv10
				"move": move_mult += rv10
				"dodge_cd": dodge_cd_mult -= rv10
				"regen_pct": regen_pct += rv10
				"boss_dmg": boss_dmg_bonus += rv10
				"dmg_reduce": dmg_reduce += rv10
	# ---- v0.9.0: 구역 올클리어 추가 보너스 + 칭호(보유만으로 영구) + 화첩 구역 세트 + 장비 도감 등급 세트 ----
	crit_mult += zc_crit_mult
	all_dmg_bonus += zc_all_dmg
	var acc9 := {"atk": 0.0, "hp": 0.0, "def": 0.0, "crit": 0.0, "crit_mult": 0.0, "skill": 0.0, "ult": 0.0, "ult_gain": 0.0, "all_dmg": 0.0, "pve": 0.0, "boss": 0.0, "dmg_reduce": 0.0, "lifesteal": 0.0, "cdr": 0.0, "move": 0.0}
	for tid in GameData.TITLE_ORDER:
		if int(titles_owned.get(tid, 0)) == 1 and GameData.TITLES.has(tid):
			_merge_bonus9(acc9, GameData.TITLES[tid]["bonus"])
	for z9 in GameData.ZONE_ORDER:
		if GameData.CODEX_SET_BONUS.has(z9) and GameData.codex_zone_set_complete(z9, codex):
			_merge_bonus9(acc9, GameData.CODEX_SET_BONUS[z9]["bonus"])
	for row9 in GameData.GEAR_CODEX_TIERS:
		if GameData.gear_codex_rarity_complete(int(row9["rarity"]), gear_codex):
			_merge_bonus9(acc9, row9["bonus"])
	atk_mult += float(acc9["atk"])
	hp_mult += float(acc9["hp"])
	def_mult += float(acc9["def"])
	crit_mult += float(acc9["crit_mult"])
	skill_mult += float(acc9["skill"])
	ult_mult += float(acc9["ult"])
	ult_gain_mult += float(acc9["ult_gain"])
	all_dmg_bonus += float(acc9["all_dmg"])
	pve_dmg_bonus += float(acc9["pve"])
	boss_dmg_bonus += float(acc9["boss"])
	dmg_reduce += float(acc9["dmg_reduce"])
	lifesteal += float(acc9["lifesteal"])
	cooldown_reduce += float(acc9["cdr"])
	move_mult += float(acc9["move"])
	# ---- v0.6.0: 가호(수호령) 영구 스탯 + 패시브 ----
	guardian_pve_bonus = 0.0
	guardian_arena_gauge = 0.0
	var g_crit := 0.0
	if guardian_eq != "" and guardians.has(guardian_eq):
		var gdef: Dictionary = GameData.GUARDIANS.get(guardian_eq, {})
		if not gdef.is_empty():
			var gst: Dictionary = guardians[guardian_eq]
			var glv: int = int(gst.get("lv", 1))
			var gaw: int = int(gst.get("awaken", 0))
			var plv: Dictionary = gdef["per_lv"]
			var paw: Dictionary = gdef["awaken"]
			for k in plv.keys():
				var v: float = float(plv[k]) * float(glv) + float(paw.get(k, 0.0)) * float(gaw)
				match str(k):
					"atk_pct": atk_mult += v
					"hp_pct": hp_mult += v
					"def_pct": def_mult += v
					"move_pct": move_mult += v
					"dodge_cd_pct": dodge_cd_mult += v
					"crit": g_crit += v
					"crit_mult": crit_mult += v
					"ult_mult": ult_mult += v
					"ult_gain": ult_gain_mult += v
					"acc": inner_acc += v
			for k2 in paw.keys():
				if not plv.has(k2):
					var v2: float = float(paw[k2]) * float(gaw)
					match str(k2):
						"atk_pct": atk_mult += v2
						"hp_pct": hp_mult += v2
						"def_pct": def_mult += v2
						"move_pct": move_mult += v2
						"crit": g_crit += v2
						"crit_mult": crit_mult += v2
						"ult_mult": ult_mult += v2
			var pscale: float = 1.0 + 0.25 * float(gaw)
			match str(gdef.get("passive", "")):
				"pve":
					guardian_pve_bonus += float(gdef["passive_per"]) * float(glv) * pscale
				"regen":
					regen_pct += float(gdef["passive_per"]) * float(glv) * pscale
				"arena_gauge":
					guardian_arena_gauge = float(gdef["passive_per"]) * float(gaw)
	max_hp = (float(b["max_hp"]) + e_hp + t_hp) * hp_mult
	max_mp = float(b["max_mp"])
	atk = (float(b["atk"]) + e_atk + t_atk) * atk_mult
	defense = (float(b["def"]) + e_def + t_def) * def_mult
	spd = float(b["spd"]) * move_mult
	crit = float(b["crit"]) + e_crit + t_crit + codex_crit + zc_crit + tower_crit + gi_crit + inner_crit + g_crit + garden_crit_add + float(acc9["crit"]) + relic_crit
	accuracy = e_acc + gi_acc + inner_acc + myth_acc
	range_bonus = e_rng
	evasion = e_eva
	regen_flat = e_regen
	hp = minf(hp, max_hp)
	mp = minf(mp, max_mp)
	_apply_look()

func power() -> float:
	return atk * 3.0 + defense * 2.2 + max_hp * 0.32 + crit * 420.0

## v0.9.0 — 영구 보너스 딕셔너리를 recalc 누적 버퍼에 합산
func _merge_bonus9(acc: Dictionary, b: Dictionary) -> void:
	if b.has("atk_pct"): acc["atk"] = float(acc["atk"]) + float(b["atk_pct"])
	if b.has("hp_pct"): acc["hp"] = float(acc["hp"]) + float(b["hp_pct"])
	if b.has("def_pct"): acc["def"] = float(acc["def"]) + float(b["def_pct"])
	if b.has("crit"): acc["crit"] = float(acc["crit"]) + float(b["crit"])
	if b.has("crit_mult"): acc["crit_mult"] = float(acc["crit_mult"]) + float(b["crit_mult"])
	if b.has("skill_pct"): acc["skill"] = float(acc["skill"]) + float(b["skill_pct"])
	if b.has("ult_pct"): acc["ult"] = float(acc["ult"]) + float(b["ult_pct"])
	if b.has("ult_gain"): acc["ult_gain"] = float(acc["ult_gain"]) + float(b["ult_gain"])
	if b.has("all_dmg"): acc["all_dmg"] = float(acc["all_dmg"]) + float(b["all_dmg"])
	if b.has("pve"): acc["pve"] = float(acc["pve"]) + float(b["pve"])
	if b.has("boss_dmg"): acc["boss"] = float(acc["boss"]) + float(b["boss_dmg"])
	if b.has("dmg_reduce"): acc["dmg_reduce"] = float(acc["dmg_reduce"]) + float(b["dmg_reduce"])
	if b.has("lifesteal"): acc["lifesteal"] = float(acc["lifesteal"]) + float(b["lifesteal"])
	if b.has("cdr"): acc["cdr"] = float(acc["cdr"]) + float(b["cdr"])
	if b.has("move"): acc["move"] = float(acc["move"]) + float(b["move"])

## v0.9.0 — 장비 도감 등록 (등급 × 부위). 새로 등록되면 true
func register_gear_codex(it) -> bool:
	if it == null or not (it is Dictionary) or (it as Dictionary).is_empty():
		return false
	if not (it as Dictionary).has("slot"):
		return false
	var rar: int = clampi(int(it.get("rarity", 0)), 0, GameData.MYTH_RARITY)
	var sl: String = str(it.get("slot", ""))
	if not GameData.GEAR_SLOTS.has(sl):
		return false
	var key: String = GameData.gear_codex_key(rar, sl)
	if int(gear_codex.get(key, 0)) == 1:
		return false
	gear_codex[key] = 1
	return true

## v0.9.0 — 장착 칭호 [칭호] 네임플레이트 갱신 (캐릭터 이름 위 · 빛나는 표시)
func refresh_title_label() -> void:
	if title_label == null:
		return
	if title_eq != "" and int(titles_owned.get(title_eq, 0)) == 1 and GameData.TITLES.has(title_eq):
		title_label.text = "[%s]" % str(GameData.TITLES[title_eq]["name"])
		title_label.visible = true
	else:
		title_label.visible = false

func skill_bt_level(sid: String) -> int:
	return clampi(int(skill_bt.get(sid, 0)), 0, GameData.SKILL_BREAK_MAX)

func gi_total_nodes() -> int:
	var n := 0
	for v in gi_nodes:
		n += int(v)
	return n

func inner_locked_count() -> int:
	var n := 0
	for opt in inner_path:
		if not (opt as Dictionary).is_empty() and int(opt.get("locked", 0)) == 1:
			n += 1
	return n

## v0.8.0 — 미혹의 정원 기운(축복) 런 한정 보정 초기화
func reset_garden_mods() -> void:
	garden_atk_pct = 0.0
	garden_hp_pct = 0.0
	garden_crit_add = 0.0
	garden_crit_mult_add = 0.0
	garden_skill_mult_add = 0.0
	garden_ult_mult_add = 0.0
	garden_move_pct = 0.0
	garden_dodge_cd = 0.0
	garden_ult_gain_add = 0.0
	garden_dmg_reduce = 0.0
	garden_lifesteal = 0.0
	garden_combo_mult = 0.0
	garden_cdr = 0.0
	garden_chain_chance = 0.0
	garden_chain_targets = 0

func has_garden_mods() -> bool:
	return garden_atk_pct > 0.0 or garden_hp_pct > 0.0 or garden_crit_add > 0.0 or garden_crit_mult_add > 0.0 or garden_skill_mult_add > 0.0 or garden_ult_mult_add > 0.0 or garden_move_pct > 0.0 or garden_dodge_cd > 0.0 or garden_ult_gain_add > 0.0 or garden_dmg_reduce > 0.0 or garden_lifesteal > 0.0 or garden_combo_mult > 0.0 or garden_cdr > 0.0 or garden_chain_chance > 0.0

func active_ult_family() -> String:
	return GameData.synergy_family(deck)

func gain_exp(amount: float) -> void:
	if amount <= 0.0:
		return
	if level >= GameData.MAX_LEVEL:
		exp = 0
		return
	exp += int(round(amount * (1.0 + guild_exp_bonus())))
	var ups := 0
	while exp >= GameData.exp_needed(level) and level < GameData.MAX_LEVEL:
		exp -= GameData.exp_needed(level)
		level += 1
		ups += 1
	if level >= GameData.MAX_LEVEL:
		exp = 0
	recalc()
	if ups > 0:
		hp = max_hp
		mp = max_mp
		levelup_glow = 1.2
		if world != null:
			world.on_level_up(ups)

func add_ult_gauge(amount: float) -> void:
	ult_gauge = clampf(ult_gauge + amount * ult_gain_mult, 0.0, 100.0)

func in_buff_atk() -> float:
	return buff_atk if buff_t > 0.0 else 0.0

func is_invulnerable() -> bool:
	return invuln > 0.0 or dodge_inv > 0.0

func take_damage(dmg: float) -> float:
	if dead or is_invulnerable():
		return 0.0
	# 팔찌 회피: 수치만큼 피격을 무효화할 확률
	if evasion > 0.0 and randf() < clampf(evasion * 0.002, 0.0, 0.25):
		invuln = 0.18
		if world != null:
			world.fx.popup(pos, "회피!", Color(0.65, 0.9, 1.0), 24)
		Sfx.play("dash", -6.0, 1.3)
		return 0.0
	var raw_dmg: float = dmg
	if world != null and world.is_arena():
		raw_dmg *= maxf(0.3, 1.0 - pvp_dmg_reduce)
	raw_dmg *= maxf(0.25, 1.0 - dmg_reduce)
	var reduced: float = maxf(1.0, raw_dmg - (defense + buff_def) * 0.6)
	if shield_hp > 0.0:
		var absorbed: float = minf(shield_hp, reduced)
		shield_hp -= absorbed
		reduced -= absorbed
		if world != null:
			world.fx.popup(pos, "보호막 -%d" % int(round(absorbed)), Color(0.55, 0.85, 1.0), 20)
	if reduced <= 0.0:
		invuln = 0.25
		return 0.0
	hp -= reduced
	invuln = 0.25
	hurt_flash = 0.22
	if world != null:
		world.fx.popup(pos, "-%d" % int(round(reduced)), Ui.RED, 26)
		world.fx.sparks(pos, Color(1.0, 0.32, 0.26), 6, 4.5, 0.18)
		world.add_shake(0.35)
		if world.hud != null:
			world.hud.damage_vignette()
		Sfx.play("hurt", -5.0)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		dead_t = 2.6
		if world != null:
			world.on_player_died()
	return reduced

func use_hp_potion() -> bool:
	if hp_pot <= 0 or dead:
		if world != null and not dead and world.hud != null:
			world.hud.toast("체력 물약이 부족합니다!")
			Sfx.play("click", -8.0)
		return false
	if hp >= max_hp - 0.5 or potion_cd > 0.0:
		return false
	hp_pot -= 1
	potion_cd = 0.7
	var amt: float = (max_hp * 0.45 + 40.0) * heal_mult
	hp = minf(max_hp, hp + amt)
	potion_anim = 0.35
	Sfx.play("potion", -2.0)
	if world != null:
		world.fx.popup(pos, "+%d" % int(amt), Ui.GREEN, 26)
		world.fx.ring(pos, 1.2, Ui.GREEN, 0.4)
	return true

func use_mp_potion() -> bool:
	if mp_pot <= 0 or dead:
		if world != null and not dead and world.hud != null:
			world.hud.toast("마나 물약이 부족합니다!")
			Sfx.play("click", -8.0)
		return false
	if mp >= max_mp - 0.5:
		return false
	mp_pot -= 1
	var amt: float = max_mp * 0.5 + 20.0
	mp = minf(max_mp, mp + amt)
	potion_anim = 0.35
	Sfx.play("potion", -2.0, 1.15)
	if world != null:
		world.fx.popup(pos, "+%d" % int(amt), Ui.BLUE, 24)
		world.fx.ring(pos, 1.2, Ui.BLUE, 0.4)
	return true

func heal_amount(amount: float, show: bool = true) -> float:
	var before := hp
	hp = minf(max_hp, hp + amount)
	var got: float = hp - before
	if show and got > 0.5 and world != null:
		world.fx.popup(pos, "+%d" % int(round(got)), Ui.GREEN, 28)
	return got

func face_toward(dir: Vector2) -> void:
	if dir.length() < 0.01:
		return
	aim = dir.normalized()
	if absf(aim.x) > 0.15:
		facing = 1 if aim.x > 0.0 else -1

func get_inp() -> Vector2:
	if input_locked > 0.0 or dead:
		return Vector2.ZERO
	if move_input.length() > 0.08:
		return move_input.limit_length(1.0)
	return auto_move.limit_length(1.0)

## v1.0.0 — 평타·근접 도술: 적 방향으로 살짝 파고드는 스텝 돌진
func start_lunge(dir: Vector2, dist: float = 0.55, dur: float = 0.12) -> void:
	if dead or dir.length() < 0.05:
		return
	step_lunge_dir = dir.normalized()
	step_lunge_t = maxf(0.02, dur)
	step_lunge_max = step_lunge_t
	step_lunge_speed = dist / maxf(dur, 0.01)

## v1.0.0 — 각성비기: 짧은 도약(Jump Arc) 후 내리찍기 + 착지 충격파
func start_ult_jump() -> void:
	ult_jump_t = 0.42
	ult_jump_max = 0.42
	ult_jump_h = 0.0
	spawn_afterimage(Color(1.0, 0.86, 0.5, 0.62), 1.08)
	spawn_afterimage(Color(1.0, 0.8, 0.42, 0.45), 0.97)

func is_jumping() -> bool:
	return ult_jump_t > 0.0

## v1.0.0 — 반투명 잔상 Sprite3D 생성 (안개보·돌진·각성비기)
func spawn_afterimage(tint: Color = Color(0.62, 0.86, 1.0, 0.5), scale_mul: float = 1.0) -> void:
	if world == null or sprite == null or sprite.texture == null:
		return
	var spr := Sprite3D.new()
	spr.texture = sprite.texture
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.shaded = false
	spr.double_sided = true
	spr.centered = true
	spr.hframes = sprite.hframes
	spr.vframes = sprite.vframes
	spr.frame = sprite.frame
	spr.flip_h = sprite.flip_h
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	spr.texture_filter = sprite.texture_filter
	spr.pixel_size = sprite.pixel_size
	spr.offset = sprite.offset
	spr.transparent = true
	spr.modulate = tint
	var wp: Vector3 = Vector3(pos.x, 0.0, pos.y) + Vector3(sprite.position.x, sprite.position.y, 0.0)
	spr.position = wp
	spr.rotation.z = sprite.rotation.z
	var bs: Vector3 = sprite.scale * scale_mul
	spr.scale = bs
	world.add_child(spr)
	afterimages.append({"node": spr, "t": 0.36, "max": 0.36, "tint": tint, "base": bs})
	afterimage_total += 1

## v1.0.0 — 이동/돌진 중 잔상 주기적 생성
func trail_afterimage(delta: float, tint: Color = Color(0.62, 0.86, 1.0, 0.5), interval: float = 0.055) -> void:
	_afterimage_spawn_t -= delta
	if _afterimage_spawn_t <= 0.0:
		_afterimage_spawn_t = interval
		spawn_afterimage(tint)

func _tick_afterimages(delta: float) -> void:
	if afterimages.is_empty():
		return
	var i: int = afterimages.size() - 1
	while i >= 0:
		var a: Dictionary = afterimages[i]
		a["t"] = float(a["t"]) - delta
		var node = a["node"]
		if float(a["t"]) <= 0.0 or node == null or not is_instance_valid(node):
			if node != null and is_instance_valid(node):
				node.queue_free()
			afterimages.remove_at(i)
		else:
			var k: float = clampf(float(a["t"]) / float(a["max"]), 0.0, 1.0)
			var tint: Color = a["tint"]
			(node as Sprite3D).modulate = Color(tint.r, tint.g, tint.b, tint.a * k)
			var bs: Vector3 = a["base"]
			(node as Sprite3D).scale = bs * (1.0 + (1.0 - k) * 0.22)
		i -= 1

func _ult_land_shockwave() -> void:
	if world == null:
		return
	var p: Vector2 = pos
	world.fx.ring(p, 0.8, Color(1.0, 0.85, 0.45), 0.5, 0.4, 5.2)
	world.fx.ring(p, 0.5, Color(1.0, 0.96, 0.8), 0.38, 0.25, 3.6)
	world.fx.glow(p, 5.4, Color(1.0, 0.8, 0.4), 0.5)
	world.fx.sparks(p + Vector2(0, -0.2), Color(1.0, 0.88, 0.55), 22, 8.0, 0.26, true)
	world.fx.pillar(p, 1.2, Color(1.0, 0.82, 0.42), 0.4, 6.0)
	world.add_shake(1.0)
	Sfx.play("slam", -3.0, 0.85)

## 안개보 (회피기): 무적 판정 + 짧은 도약. 성공하면 회피 보너스.
func try_dodge(dir: Vector2) -> bool:
	if dead or dodge_cd > 0.0 or dodge_t > 0.0:
		return false
	if dir.length() < 0.05:
		dir = Vector2(-facing, 0)
	dodge_dir = dir.normalized()
	dodge_cd = 2.2 * dodge_cd_mult
	dodge_inv = 0.55
	dodge_t = 0.24
	dodge_age = 0.0
	input_locked = 0.0
	last_dodge_time = time_alive
	# 위험 장판 안에서 회피기를 썼는지 기록
	dodge_in_danger = false
	if world != null and world.is_in_telegraph(pos, 0.4):
		dodge_in_danger = true
	world.fx.ring(pos, 0.8, Color(0.55, 0.85, 1.0), 0.35, 0.12, 2.2)
	world.fx.glow(pos, 1.8, Color(0.5, 0.75, 1.0), 0.3)
	world.fx.popup(pos, "안개보!", Color(0.75, 0.92, 1.0), 22)
	Sfx.play("dash", -3.0)
	# v1.0.0 — 안개보 잔상 트레일 (진하게 1장 + 옅게 1장)
	spawn_afterimage(Color(0.66, 0.88, 1.0, 0.68), 1.03)
	spawn_afterimage(Color(0.76, 0.94, 1.0, 0.42), 0.96)
	return true

func on_perfect_dodge() -> void:
	evade_count += 1
	add_ult_gauge(evade_bonus)
	dodge_cd = maxf(0.0, dodge_cd * 0.5)
	if world != null:
		world.fx.popup(pos, "회피 성공!  궁극 +%d" % int(round(evade_bonus * ult_gain_mult)), Color(0.6, 0.95, 1.0), 30, true)
		world.fx.ring(pos, 1.0, Color(0.6, 0.95, 1.0), 0.45, 0.14, 2.6)
		world.fx.slash(pos, aim.angle(), 1.6, 200.0, Color(0.65, 0.9, 1.0), 0.28, 10.0, 80.0)
		world.add_shake(0.25)
		Sfx.play("talisman", -2.0, 1.25)
		if world.hud != null:
			world.hud.evade_pulse = 1.0

func update(delta: float) -> void:
	time_alive += delta
	if dead:
		dead_t -= delta
		sprite.modulate = Color(0.55, 0.55, 0.62, 0.7)
		sprite.rotation.z = lerpf(sprite.rotation.z, deg_to_rad(80.0 * facing), clampf(8.0 * delta, 0.0, 1.0))
		if mount_sprite.visible:
			mount_sprite.modulate = Color(0.5, 0.5, 0.55, 0.5)
		_apply_pos()
		return
	playtime += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	potion_cd = maxf(0.0, potion_cd - delta)
	for i in GameData.MAX_DECK:
		skill_cd[i] = maxf(0.0, skill_cd[i] - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	dodge_inv = maxf(0.0, dodge_inv - delta)
	dodge_age += delta
	invuln = maxf(0.0, invuln - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	input_locked = maxf(0.0, input_locked - delta)
	attack_anim = maxf(0.0, attack_anim - delta)
	flip_punch_t = maxf(0.0, flip_punch_t - delta)
	step_lunge_t = maxf(0.0, step_lunge_t - delta)
	_tick_afterimages(delta)
	# v1.0.0 — 각성비기 도약 아크 + 착지 충격파
	if ult_jump_t > 0.0:
		ult_jump_t = maxf(0.0, ult_jump_t - delta)
		var jp: float = 1.0 - ult_jump_t / maxf(ult_jump_max, 0.01)
		ult_jump_h = sin(jp * PI) * 1.45
		trail_afterimage(delta, Color(1.0, 0.86, 0.5, 0.5), 0.085)
		if ult_jump_t <= 0.0:
			ult_jump_h = 0.0
			_ult_land_shockwave()
	potion_anim = maxf(0.0, potion_anim - delta)
	levelup_glow = maxf(0.0, levelup_glow - delta)
	shield_t = maxf(0.0, shield_t - delta)
	if shield_t <= 0.0:
		shield_hp = 0.0
	buff_t = maxf(0.0, buff_t - delta)
	if buff_t <= 0.0:
		buff_atk = 0.0
		buff_def = 0.0
	if regen_pct > 0.0:
		hp = minf(max_hp, hp + max_hp * regen_pct * delta)
	if regen_flat > 0.0:
		hp = minf(max_hp, hp + regen_flat * delta)

	if dodge_t > 0.0:
		dodge_t -= delta
		pos += dodge_dir * 23.0 * delta
		trail_afterimage(delta, Color(0.66, 0.88, 1.0, 0.56), 0.06)
		if world != null and int(time_alive * 60.0) % 3 == 0:
			world.fx.sparks(pos, Color(0.6, 0.82, 1.0), 1, 1.5, 0.22, true)
		_clamp_pos()
		if dodge_t <= 0.0:
			dodge_t = 0.0
		_update_visual(delta)
		_apply_pos()
		return

	var inp := get_inp()
	var want_move: bool = inp.length() > 0.08
	# 부드러운 가속·감속(관성) — 여명 신기 운반 중이면 이속 감소(carry_slow)
	var eff_spd: float = spd * carry_slow
	if world != null and world.has_method("player_speed_mult"):
		eff_spd *= world.player_speed_mult()
	if want_move:
		var target_vel: Vector2 = inp.limit_length(1.0) * eff_spd
		vel = vel.lerp(target_vel, clampf(10.0 * delta, 0.0, 1.0))
		if absf(inp.x) > 0.1:
			facing = 1 if inp.x > 0.0 else -1
	else:
		vel = vel.lerp(Vector2.ZERO, clampf(13.0 * delta, 0.0, 1.0))
		if vel.length() < 0.08:
			vel = Vector2.ZERO
	pos += vel * delta
	# v1.0.0 — 스텝 돌진 (평타·근접 도술)
	if step_lunge_t > 0.0:
		var lr: float = clampf(step_lunge_t / maxf(step_lunge_max, 0.01), 0.0, 1.0)
		pos += step_lunge_dir * step_lunge_speed * (0.35 + 0.65 * lr) * delta
	var cur_spd: float = vel.length()
	moving = cur_spd > 0.25
	var run_ratio: float = clampf((cur_spd / maxf(eff_spd, 0.01) - 0.62) / 0.38, 0.0, 1.0)
	sprinting = moving and run_ratio > 0.35
	if moving:
		var cadence: float = 1.12 if sprinting else 1.0
		walk_t += delta * (10.0 + cur_spd * 0.9) * cadence
		if mount_sprite.visible:
			mount_phase += delta * (9.5 + cur_spd * 1.7) * cadence
		else:
			mount_phase += delta * (4.0 + cur_spd * 0.6) * cadence
		hp = minf(max_hp, hp + max_hp * 0.004 * delta)
		mp = minf(max_mp, mp + max_mp * 0.012 * delta)
		# 발밑 먼지 / 발굽 파티클 + 질주 바람 선
		dust_t -= delta
		wind_t -= delta
		var back_dir: Vector2 = vel.normalized() * -1.0 if cur_spd > 0.3 else Vector2(-float(facing), 0.0)
		if dust_t <= 0.0 and world != null:
			if mount_sprite.visible:
				dust_t = 0.058 if sprinting else 0.085
				var dp: Vector2 = pos + Vector2(-float(facing) * 0.7, 0.1)
				world.fx.ring(dp, 0.2 + 0.08 * run_ratio, Color(0.88, 0.78, 0.58, 0.55), 0.28, 0.15, 0.95 + 0.35 * run_ratio)
				world.fx.sparks(dp, Color(0.85, 0.74, 0.55), 2 + int(run_ratio * 2.0), 1.3 + run_ratio, 0.13)
				world.fx.sparks(dp + back_dir * 0.25, Color(0.78, 0.66, 0.5), 1, 0.8, 0.1)
			else:
				dust_t = 0.105 if sprinting else 0.17
				world.fx.sparks(pos + Vector2(-float(facing) * 0.45, 0.05), Color(0.8, 0.72, 0.58), 2 if sprinting else 1, 1.0 + run_ratio * 0.5, 0.15)
		if world != null and wind_t <= 0.0 and run_ratio > 0.15:
			wind_t = 0.11
			var wp: Vector2 = pos + back_dir * (1.0 + 0.5 * run_ratio)
			world.fx.sparks(wp, Color(0.86, 0.94, 1.0, 0.85), 2 if not mount_sprite.visible else 3, 0.9 + 0.9 * run_ratio, 0.12, true)
			if mount_sprite.visible:
				# 탈것 질주 바람 선 — 뒤쪽으로 뻗는 밝은 궤적
				world.fx.slash(pos + back_dir * 1.3, back_dir.angle(), 2.2 + 0.7 * run_ratio, 60.0, Color(0.9, 0.97, 1.0, 0.68), 0.26, 13.0, 200.0)
	else:
		walk_t = lerpf(walk_t, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		mount_phase = lerpf(mount_phase, 0.0, clampf(8.0 * delta, 0.0, 1.0))
		sprinting = false
		wind_t = 0.0
		hp = minf(max_hp, hp + max_hp * 0.015 * delta)
		mp = minf(max_mp, mp + max_mp * 0.035 * delta)
	_clamp_pos()
	_update_visual(delta)
	_apply_pos()

func _clamp_pos() -> void:
	var r: Rect2 = world.play_rect() if world != null else GameData.PLAY_RECT
	pos.x = clampf(pos.x, r.position.x, r.end.x)
	pos.y = clampf(pos.y, r.position.y, r.end.y)

func _apply_pos() -> void:
	position = Vector3(pos.x, 0.0, pos.y)

func _update_visual(delta: float) -> void:
	# v1.0.0 — 방향 전환: 즉시 반전 대신 0.12초 탄성 스케일 펀치 (중간에 부드럽게 반전)
	if facing != visual_facing:
		if flip_punch_t <= 0.0:
			flip_punch_t = 0.12
		if flip_punch_t <= 0.06:
			visual_facing = facing
	elif flip_punch_t <= 0.0:
		visual_facing = facing
	sprite.flip_h = visual_facing < 0
	mount_sprite.flip_h = visual_facing < 0
	var cur_spd: float = vel.length()
	var spd_ratio: float = clampf(cur_spd / maxf(spd, 0.01), 0.0, 1.0)
	var fsign: float = float(visual_facing)
	# ---- 프레임 애니메이션 (8프레임 시트: 0..3 보행, 4..5 공격, 6 대기, 7 시전/웅크림) ----
	var atk_phase: float = 0.0
	if attack_anim > 0.0:
		atk_phase = clampf(1.0 - attack_anim / 0.3, 0.0, 1.0)
	var rider_frame := 6
	if attack_anim > 0.0:
		rider_frame = 4 if attack_anim > 0.14 else 5
	elif moving:
		rider_frame = posmod(int(walk_t * (0.70 if sprinting else 0.55)), 4)
	if sprite.hframes > 1:
		sprite.frame = rider_frame
	var mount_frame := 6
	if attack_anim > 0.0:
		mount_frame = 4 if attack_anim > 0.14 else 5
	elif moving:
		mount_frame = posmod(int(mount_phase * (0.80 if sprinting else 0.62)), 4)
	if mount_sprite.hframes > 1:
		mount_sprite.frame = mount_frame
	var bob: float = 0.0
	var lunge := 0.0
	if attack_anim > 0.0:
		lunge = sin(clampf(attack_anim / 0.2, 0.0, 1.0) * PI) * 0.46 * fsign
	var tilt_t := 0.0
	var sq := 0.0  # 스쿼시&스트레치 (+면 납작해짐)
	var base_y := 0.0
	var run_ratio: float = clampf((spd_ratio - 0.62) / 0.38, 0.0, 1.0)
	var idle_w: float = 1.0 if (not moving and attack_anim <= 0.0 and ult_jump_t <= 0.0 and dodge_t <= 0.0 and not dead) else 0.0
	if idle_w > 0.0:
		# v1.0.0 — 대기 호흡: Y스케일 미세 신축 + 상하 부유 + 미세 흔들림
		var breath: float = sin(time_alive * 2.15)
		motion_idle_breath = breath
		base_y += (0.5 + 0.5 * breath) * 0.055
		sq += -breath * 0.022
		tilt_t += sin(time_alive * 1.35) * 0.016 * fsign
	else:
		motion_idle_breath = 0.0
	if mount_sprite.visible:
		# 탈것: 질주 바운스(발굽 리듬) + 전방 기울임, 기수는 위상이 다른 탄성 바운드
		var m_bounce: float = absf(sin(mount_phase)) * (0.28 + 0.07 * run_ratio) * (0.3 + 0.7 * spd_ratio)
		var m_tilt: float = (sin(mount_phase * 0.5) * 0.075 * spd_ratio + (0.07 + 0.06 * run_ratio) * spd_ratio) * fsign + sin(atk_phase * PI) * 0.16 * fsign
		mount_sprite.position = Vector3(lunge * 0.5, m_bounce, 0.0)
		mount_sprite.rotation.z = lerpf(mount_sprite.rotation.z, -m_tilt, clampf(12.0 * delta, 0.0, 1.0))
		var r_bounce: float = absf(sin(mount_phase - 0.75)) * 0.20 * (0.3 + 0.7 * spd_ratio)
		base_y += 0.72 + r_bounce
		motion_run_bounce = absf(sin(mount_phase - 0.75)) * spd_ratio
		tilt_t = (sin(mount_phase - 0.75) * 0.09 * spd_ratio + (0.06 + 0.055 * run_ratio) * spd_ratio) * fsign + sin(atk_phase * PI) * 0.18 * fsign
		sq = (absf(sin(mount_phase - 0.75)) - 0.5) * 0.065 * spd_ratio
	else:
		if moving:
			# 2박자 바운스 아크 + 속도 비례 전방 기울기
			var stride: float = pow(absf(sin(walk_t * 0.55)), 1.25)
			motion_run_bounce = stride * spd_ratio
			bob = stride * (0.13 + 0.055 * run_ratio) * spd_ratio + sin(walk_t * 1.1) * 0.018 * spd_ratio
			sq = (stride - 0.5) * (0.065 + 0.014 * run_ratio) * spd_ratio
			tilt_t = (0.055 + 0.095 * run_ratio) * spd_ratio * fsign
		else:
			motion_run_bounce = 0.0
		base_y += bob
	if attack_anim > 0.0:
		var ap: float = sin(pow(atk_phase, 0.8) * PI)
		# v1.0.0 — 웅크림(압축) → 타격 순간 신장 → 탄성 복원
		if atk_phase < 0.28:
			sq += 0.075 * sin(atk_phase / 0.28 * PI * 0.5)
		elif atk_phase < 0.62:
			sq += -0.13 * sin((atk_phase - 0.28) / 0.34 * PI)
		else:
			sq += 0.055 * sin((atk_phase - 0.62) / 0.38 * PI)
		tilt_t += 0.16 * ap * fsign
		if mount_sprite.visible:
			base_y += 0.065 * ap
	motion_squash = sq
	# 각성비기 도약 높이
	base_y += ult_jump_h
	# 방향 전환 탄성 스케일 펀치 (0.12초)
	var punch: float = sin(clampf(flip_punch_t / 0.12, 0.0, 1.0) * PI)
	var tilt: float = sin(walk_t) * 0.02 if moving and not mount_sprite.visible else 0.0
	sprite.position = Vector3(lunge, base_y, 0.0)
	sprite.rotation.z = lerpf(sprite.rotation.z, tilt - tilt_t, clampf(12.0 * delta, 0.0, 1.0))
	sprite.scale = Vector3((1.0 + sq) * (1.0 - 0.34 * punch), (1.0 - sq) * (1.0 + 0.12 * punch), 1.0)
	if mount_sprite.visible:
		mount_sprite.scale = Vector3(1.0 - 0.18 * punch, 1.0 + 0.08 * punch, 1.0)
	if not mount_sprite.visible:
		mount_sprite.position = Vector3(lunge * 0.5, 0.0, 0.0)
	# v0.7.0 — 갓·무기·오라·탈것 흔적을 스프라이트 위치/방향에 실시간 연동
	if look_root != null:
		look_root.position = Vector3(sprite.position.x, sprite.position.y, 0.0)
		look_root.scale = Vector3(fsign, 1.0, 1.0)
	if weapon_root != null and weapon_root.visible:
		# v1.0.0 — 대기 미세 흔들림 + 공격 스윙 호 궤적 강조
		var w_idle: float = sin(time_alive * 2.15 + 0.6) * 0.07 if idle_w > 0.0 else 0.0
		var w_run: float = sin(walk_t * 0.55) * 0.06 * spd_ratio if moving else 0.0
		var wtarget: float = -0.3 + w_idle + w_run + sin(atk_phase * PI) * -1.5
		weapon_root.rotation.z = lerpf(weapon_root.rotation.z, wtarget, clampf(14.0 * delta, 0.0, 1.0))
		var wpop_t: float = 1.0 + (0.22 * sin(clampf(atk_phase / 0.6, 0.0, 1.0) * PI) if attack_anim > 0.0 else 0.0)
		weapon_root.scale = weapon_root.scale.lerp(Vector3(wpop_t, wpop_t, wpop_t), clampf(16.0 * delta, 0.0, 1.0))
	if hat_root != null:
		# v1.0.0 — 갓·투구 미세 흔들림 (대기 호흡 · 이동 바운스 · 타격 반동)
		var h_idle: float = sin(time_alive * 1.75 + 0.3) * 0.034 if idle_w > 0.0 else 0.0
		var h_move: float = sin(walk_t * 0.55) * 0.03 * spd_ratio if moving else 0.0
		hat_root.rotation.z = lerpf(hat_root.rotation.z, h_idle + h_move + sin(atk_phase * PI) * 0.06, clampf(12.0 * delta, 0.0, 1.0))
	if aura_node != null and aura_node.visible:
		var psc: float = 1.0 + 0.06 * sin(time_alive * 3.2)
		aura_node.scale = Vector3(psc, psc, 1.0)
	if aura_particles != null and aura != "none":
		aura_particles.position = Vector3(0.0, 1.35 + 0.06 * sin(time_alive * 2.5), 0.0)
	if mount_trail != null:
		mount_trail.emitting = mount_sprite.visible and moving
	var dye_c: Color = effective_dye_color()
	var col := Color(dye_c.r, dye_c.g, dye_c.b, 1.0)
	if invuln > 0.0 and hurt_flash <= 0.0:
		col = Color(1.0, 0.82, 0.82, 0.92)
	if hurt_flash > 0.0:
		col = Color(1.0, 0.45, 0.4, 1.0)
	elif potion_anim > 0.0:
		col = Color(0.55, 1.0, 0.7, 1.0)
	elif dodge_inv > 0.0:
		col = Color(0.6, 0.85, 1.0, 0.72)
	sprite.modulate = col
	if mount_sprite.visible:
		mount_sprite.modulate = Color(dye_c.r, dye_c.g, dye_c.b, 1.0).lerp(Color(1, 1, 1), 0.55)
		if hurt_flash > 0.0:
			mount_sprite.modulate = Color(1.0, 0.5, 0.45, 1.0)
	elif dodge_inv > 0.0:
		mount_sprite.modulate = Color(0.62, 0.85, 1.0, 0.78)
	ring_node.visible = true
	var sc: float = 1.05 + (0.25 if levelup_glow > 0.0 else 0.0)
	ring_node.scale = Vector3(sc, 1.0, sc)
	if levelup_glow > 0.0:
		var a: float = clampf(levelup_glow / 1.2, 0.0, 1.0)
		var rm: StandardMaterial3D = ring_node.material_override
		rm.albedo_color = Color(1.0, 0.85, 0.35, a * 0.9)

	if title_label != null and title_label.visible:
		var pulse9: float = 0.72 + 0.28 * sin(time_alive * 4.2)
		title_label.modulate = Color(1.0, 0.84, 0.38).lerp(Color(1.0, 0.98, 0.78), pulse9)
		title_label.outline_modulate = Color(0.28, 0.14, 0.02).lerp(Color(0.62, 0.36, 0.08), pulse9)

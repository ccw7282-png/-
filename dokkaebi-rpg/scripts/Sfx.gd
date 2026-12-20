extends Node
## 사운드 매니저 (오토로드)

const SOUNDS := ["swing", "hit", "crit", "fire", "lightning", "talisman", "heal", "levelup", "coin", "potion", "boss_roar", "slam", "death", "click", "hurt", "dash", "ult", "whirl", "curse", "chest", "portal",
	# v0.6.0 타격 사운드 보강
	"hit_heavy", "swing_heavy", "gong", "shrine_buff", "repair", "shield_break", "guardian_call", "golden_relic",
	# v0.7.0 상태이상 연계 콤보 전용 타격음
	"combo"]

## v0.4.1 — K-판타지 인스트루멘탈 메인 BGM (90초, 루프 재생)
const BGM_PATH := "res://assets/sfx/bgm_field.mp3"
const BGM_FALLBACK_PATH := "res://assets/sfx/bgm.wav"
## v0.6.0 — 필드 BGM / 전투 전용 K-판타지 BGM (90초, 비경·문파전·보스전 자동 전환)
const BGM_FIELD_PATH := "res://assets/sfx/bgm_field.mp3"
const BGM_BATTLE_PATH := "res://assets/sfx/bgm_battle.mp3"
const BGM_VOLUME_DB := -11.0
const BGM_BATTLE_VOLUME_DB := -9.5

var streams := {}
var pool: Array = []
var pool_idx := 0
var bgm: AudioStreamPlayer
var music_on := true
var current_bgm := "field"
var bgm_streams := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in SOUNDS:
		var p := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(p):
			streams[n] = load(p)
	for i in 12:
		var ap := AudioStreamPlayer.new()
		ap.bus = "Master"
		add_child(ap)
		pool.append(ap)
	bgm = AudioStreamPlayer.new()
	bgm.bus = "Master"
	add_child(bgm)
	for kind in ["field", "battle"]:
		var bp: String = BGM_FIELD_PATH if kind == "field" else BGM_BATTLE_PATH
		if not ResourceLoader.exists(bp) and kind == "field" and ResourceLoader.exists(BGM_FALLBACK_PATH):
			bp = BGM_FALLBACK_PATH
		if ResourceLoader.exists(bp):
			var st: AudioStream = load(bp)
			# 임포트 설정(loop=true)과 함께 런타임에서도 루프를 보장한다
			if st is AudioStreamMP3:
				(st as AudioStreamMP3).loop = true
			elif st is AudioStreamWAV:
				(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			bgm_streams[kind] = st
	if bgm_streams.has("field"):
		bgm.stream = bgm_streams["field"]
		bgm.volume_db = BGM_VOLUME_DB
		bgm.finished.connect(_on_bgm_finished)
		if music_on:
			bgm.play()

func _on_bgm_finished() -> void:
	if music_on and bgm.stream != null:
		bgm.play()

## v0.6.0 — 필드("field") ↔ 전투("battle") BGM 자동 전환
func set_bgm(kind: String) -> bool:
	if not bgm_streams.has(kind):
		return false
	if kind == current_bgm and bgm.stream == bgm_streams[kind]:
		return false
	current_bgm = kind
	bgm.stream = bgm_streams[kind]
	bgm.volume_db = BGM_VOLUME_DB if kind == "field" else BGM_BATTLE_VOLUME_DB
	if music_on:
		bgm.play()
	return true

## BGM ON/OFF 토글 — HUD [BGM] 버튼·테스트에서 호출
func set_music_on(enabled: bool) -> void:
	music_on = enabled
	if bgm == null:
		return
	if enabled:
		if bgm.stream != null and not bgm.playing:
			bgm.play()
	elif bgm.playing:
		bgm.stop()

func play(name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not streams.has(name):
		return
	var ap: AudioStreamPlayer = null
	for i in pool.size():
		var cand: AudioStreamPlayer = pool[(pool_idx + i) % pool.size()]
		if not cand.playing:
			ap = cand
			pool_idx = (pool_idx + i + 1) % pool.size()
			break
	if ap == null:
		ap = pool[pool_idx]
		pool_idx = (pool_idx + 1) % pool.size()
	ap.stream = streams[name]
	ap.volume_db = vol_db
	ap.pitch_scale = pitch
	ap.play()

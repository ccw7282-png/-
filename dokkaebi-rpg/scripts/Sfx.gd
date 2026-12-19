extends Node
## 사운드 매니저 (오토로드)

const SOUNDS := ["swing", "hit", "crit", "fire", "lightning", "talisman", "heal", "levelup", "coin", "potion", "boss_roar", "slam", "death", "click", "hurt", "dash", "ult", "whirl", "curse", "chest", "portal"]

var streams := {}
var pool: Array = []
var pool_idx := 0
var bgm: AudioStreamPlayer
var music_on := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in SOUNDS:
		var p := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(p):
			streams[n] = load(p)
	for i in 10:
		var ap := AudioStreamPlayer.new()
		ap.bus = "Master"
		add_child(ap)
		pool.append(ap)
	bgm = AudioStreamPlayer.new()
	add_child(bgm)
	var bp := "res://assets/sfx/bgm.wav"
	if ResourceLoader.exists(bp):
		bgm.stream = load(bp)
		bgm.volume_db = -13.0
		bgm.finished.connect(_on_bgm_finished)
		bgm.play()

func _on_bgm_finished() -> void:
	if music_on and bgm.stream != null:
		bgm.play()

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

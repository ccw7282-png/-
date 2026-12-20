extends Node
## Sfx 오토로드 — SFX 풀 + BGM 크로스페이드

const SFX_DIR := "res://assets/sfx/"
var cache := {}
var pool: Array = []
var pool_i := 0
var bgm: AudioStreamPlayer
var bgm_name := ""
var sfx_vol := 0.85
var bgm_vol := 0.42
var muted := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bgm = AudioStreamPlayer.new()
	bgm.bus = "Master"
	bgm.volume_db = linear_to_db(bgm_vol)
	add_child(bgm)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)

func _stream(name: String) -> AudioStream:
	if cache.has(name): return cache[name]
	var path: String = SFX_DIR + name + ".wav"
	if not ResourceLoader.exists(path):
		cache[name] = null
		return null
	var st: AudioStream = load(path)
	cache[name] = st
	return st

func play(name: String, pitch_var: float = 0.06) -> void:
	if muted: return
	var st: AudioStream = _stream(name)
	if st == null: return
	var p: AudioStreamPlayer = pool[pool_i % pool.size()]
	pool_i += 1
	p.stream = st
	p.volume_db = linear_to_db(sfx_vol)
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()

func play_bgm(name: String, restart: bool = false) -> void:
	if name == bgm_name and bgm.playing and not restart: return
	bgm_name = name
	var st: AudioStream = _stream(name)
	if st == null: return
	if st is AudioStreamWAV:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * float(st.mix_rate))
	bgm.stream = st
	bgm.volume_db = linear_to_db(bgm_vol if not muted else 0.0)
	bgm.play()

func stop_bgm() -> void:
	bgm.stop()
	bgm_name = ""

func set_boss_mode(_on: bool) -> void:
	pass

func set_muted(m: bool) -> void:
	muted = m
	bgm.volume_db = linear_to_db(bgm_vol if not m else 0.0001)
	if m: bgm.stop()
	elif bgm_name != "": play_bgm(bgm_name, true)

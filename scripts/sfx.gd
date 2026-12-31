extends Node
## Sonido: reserva de reproductores, voces por personaje y música.
var pool: Array[AudioStreamPlayer] = []
var i := 0
var cache := {}
var music: AudioStreamPlayer
var cur := ""
var last := {}
var hush := false      # calla los efectos de la pelea de fondo del menú

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Musica", "Efectos"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var lim := AudioEffectHardLimiter.new(); AudioServer.add_bus_effect(0, lim)
	for k in 28: var p := AudioStreamPlayer.new(); p.bus = "Efectos"; add_child(p); pool.append(p)
	music = AudioStreamPlayer.new(); music.bus = "Musica"; add_child(music); volumes()

func volumes() -> void:
	for a in [["Musica", Game.opt.music], ["Efectos", Game.opt.sfx]]: var b := AudioServer.get_bus_index(a[0]); AudioServer.set_bus_volume_db(b, linear_to_db(maxf(0.0001, a[1] / 10.0))); AudioServer.set_bus_mute(b, a[1] <= 0)

func _get_s(n: String) -> AudioStream:
	if not cache.has(n): var p := "res://audio/%s.wav" % n; cache[n] = load(p) if ResourceLoader.exists(p) else null
	return cache[n]

func play(n: String, _at = null, var_pitch := 0.0, db := 0.0, pitch := 1.0) -> void:
	if hush and not n.begins_with("ui_"): return
	var s := _get_s(n)
	if s == null: return
	var now := Time.get_ticks_msec()
	if now - last.get(n, -100) < 35: return
	if Red.emite and not n.begins_with("ui_"): Red.ev(["son", n, var_pitch, db, pitch])
	last[n] = now; i = (i + 1) % pool.size(); var p := pool[i]; p.stream = s; p.pitch_scale = maxf(0.1, pitch + randf_range(-var_pitch, var_pitch)); p.volume_db = db; p.play()

func voice(f, kind: String) -> void: play("v_%s%d" % [kind, randi() % 2], null, 0.05, -5, Game.CHARS[f.pd.chr].pitch)

func song(n: String, pitch := 1.0) -> void:
	if Red.emite: Red.ev(["mus", n, pitch])
	music.pitch_scale = pitch
	if cur == n and music.playing: return
	cur = n; var p := "res://audio/%s.ogg" % n
	if n == "" or not ResourceLoader.exists(p): music.stop(); return
	var s: AudioStreamOggVorbis = load(p); s.loop = true; music.stream = s; music.volume_db = 0; music.play()

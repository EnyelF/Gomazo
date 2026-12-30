extends SceneTree
# Graba una toma para el video (o con hoja=1 saca una hoja de contactos). args clave=valor
var a := {"modo": "clasico", "arena": "volcan", "n": "5", "desde": "4", "dura": "4", "seed": "1", "hud": "0", "cam": "juego", "dist": "9", "k": ".7", "pitch": "24", "yaw": "0", "giro": "0", "alto": "0", "sorp": "", "armas": "3", "fov": "42", "equipos": "0", "nivel": "2", "chars": "", "zoom": "1", "tam": "", "fps": "60", "hoja": "0", "paso": "15", "duelo": "", "golpe": ".5", "sep": "3", "mira": "0,1,0", "suave": "3", "remate": "", "limpia": "1", "cx": "0", "cz": "1.5"}
var M; var cam: Camera3D; var foc := Vector3.ZERO; var t := 0.0; var G; var A; var B; var guion; var golpes := 0
func _init() -> void:
	for x in OS.get_cmdline_user_args(): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var fps := float(a.fps); Engine.set_meta("fps", fps); RenderingServer.render_loop_enabled = false
	if a.has("callado"): Engine.set_meta("sin_palabras", true)
	await process_frame; G = root.get_node("Game"); G.test = true; G.opt.music = 0; root.get_node("Sfx").volumes(); G.cfg.mode = a.modo; G.cfg.teams = int(a.equipos); G.cfg.rounds = 99; G.cfg.weapons = 0 if a.duelo != "" else int(a.armas); G.cfg.bot_level = int(a.nivel); G.cfg.sorpresa = 2 if a.sorp != "" else 0
	if a.sorp != "": G.set_meta("sorpresa", a.sorp)
	if a.tam != "": G.cfg.size = int(a.tam)
	if a.remate != "": G.set_meta("con_remate", 1)
	seed(int(a.seed)); var ids: Array = G.CHARS.keys() if a.chars == "" else Array(a.chars.split(","))
	for i in int(a.n): var p = G.PlayerData.new(); p.name = G.CHARS[ids[i]].name; p.chr = ids[i]; p.bot = a.duelo == "" and a.remate == "" and not a.has("guion"); p.slot = i; p.dev = 0 if a.remate != "" and i == 0 else -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); p.team = i % G.teams() if G.teams() > 0 else -1; G.players.append(p)
	M = load("res://scripts/match.gd").new(); M.forced = a.arena; root.add_child(M); M.hud.visible = a.hud == "1"
	if a.has("vertical"): root.content_scale_size = Vector2i(1080, 1920); M.camr.keep_aspect = Camera3D.KEEP_WIDTH   # video vertical: lo que entraba de alto pasa a entrar de ancho
	if a.remate != "":
		for i in 10: await process_frame
		G.players[0].score = 3; G.players[1].score = 2; M.last_winner = G.players[0]; M.hud.visible = not a.has("vertical"); M._remate(G.players[0] if a.has("fin") else null)
	else:
		while M.state != "pelea": await process_frame
	if a.duelo != "": await _duelo()
	if a.has("guion"): guion = load("res://tomas/%s.gd" % a.guion).new(); await guion.armar(self)
	if a.has("callado"): Engine.set_meta("sin_palabras", true)
	var f0 := int(a.f0) if a.has("f0") else int(float(a.desde) * fps); var gf := int(a.golpef) if a.has("golpef") else int(float(a.golpe) * fps)
	for i in f0:
		_tick(1.0 / fps)
		if gf < 0 and i == f0 + gf: _pega()
		await process_frame
	if a.has("busca"): await _busca(fps); return
	if a.cam != "juego" and a.remate == "": cam = Camera3D.new(); cam.fov = float(a.fov); cam.far = 260; cam.keep_aspect = M.camr.keep_aspect; M.add_child(cam); cam.current = true; foc = _cumulo() if a.cam == "cumulo" else _centro()
	print("MARCA ", Engine.get_process_frames()); t = 0.0; var hoja: Image; var paso := int(a.paso); var N := int(a.nf) if a.has("nf") else int(float(a.dura) * fps); var W := 180 if a.has("vertical") else 320; var H := 320 if a.has("vertical") else 180
	if a.hoja == "1": hoja = Image.create(W * 8, H * ceili(N / float(paso) / 8.0), false, Image.FORMAT_RGB8)
	else:
		RenderingServer.render_loop_enabled = true; root.msaa_3d = Viewport.MSAA_4X; RenderingServer.directional_shadow_atlas_set_size(4096, true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	for i in N:
		_tick(1.0 / fps)
		if guion: guion.cuadro(self, i)
		if cam: _mueve(1.0 / fps)
		if i == gf: _pega()
		await process_frame
		if B and is_instance_valid(B) and A.pd.stats.hits != golpes: golpes = A.pd.stats.hits; print("GOLPE ", i, " total ", golpes)
		if hoja and i % paso == 0:
			RenderingServer.force_draw(false); var f := root.get_texture().get_image(); f.convert(Image.FORMAT_RGB8); f.resize(W, H, Image.INTERPOLATE_BILINEAR); var k := i / paso; hoja.blit_rect(f, Rect2i(0, 0, W, H), Vector2i(k % 8 * W, k / 8 * H))
	if hoja: hoja.save_png("%s/hoja_%s.png" % [a.get("en", "/tmp"), a.id])
	print("FIN ", Engine.get_process_frames(), " estado=", M.state, " t=", M.round_time); quit()
func _busca(fps: float) -> void:
	var N := int(float(a.dura) * fps); var ev := []; var h0 := 0; var sc0 := []; var L: Array = G.players
	for i in N:
		await process_frame
		if M.state != "pelea": break
		var h := 0; var sp := 0; var outs := 0
		for p in L: h += p.stats.hits; sp += p.stats.supers; outs += p.stats.outs
		var c := _cumulo(); var near := 0
		for f in M.fighters: if f.alive and f.center().distance_to(c) < 4.0: near += 1
		ev.append([h, sp, outs, near]); var sc: Array = M.modo.side_score() if M.modo and M.modo.has_method("side_score") else []
		if sc != sc0: print("  TANTO ", a.id, " t=%.2f " % (float(a.desde) + i / fps), sc); sc0 = sc.duplicate()
	var W := 80; var best := []
	for i in range(0, ev.size() - W, 10): var q: Array = ev[i]; var r: Array = ev[i + W]; best.append([(r[0] - q[0]) + 4 * (r[1] - q[1]) + 4 * (r[2] - q[2]) + 1.2 * (q[3] + r[3] + ev[i + W / 2][3]) / 3.0, float(a.desde) + i / fps, r[0] - q[0], r[1] - q[1], r[2] - q[2], ev[i + W / 2][3]])
	best.sort_custom(func(x, y): return x[0] > y[0]); var out := []
	for b in best: if out.size() < 3 and out.all(func(o): return absf(o[1] - b[1]) > 1.2): out.append(b)
	for b in out: print("TOP %s seed=%s t=%.2f nota=%.1f golpes=%d super=%d caidas=%d cerca=%d" % [a.id, a.seed, b[1], b[0], b[2], b[3], b[4], b[5]])
	quit()
func _cumulo() -> Vector3:
	var bc := Vector3.ZERO; var bn := -1
	for f in M.fighters:
		if not f.alive or f.pos().y < -1.5: continue
		var c := Vector3.ZERO; var n := 0
		for g in M.fighters: if g.alive and g.center().distance_to(f.center()) < 3.6: c += g.center(); n += 1
		if n > bn: bn = n; bc = c / n
	return bc
func _duelo() -> void:
	M.arena.set_physics_process(false); M.st = -99.0; A = M.fighters[0]; B = M.fighters[1]
	if a.limpia == "1": for g in get_nodes_in_group("prop"): g.queue_free()
	var c := Vector3(float(a.cx), 1.2, float(a.cz)); var d := float(a.sep); A.teleport(c - Vector3(d * .5, 0, 0)); B.teleport(c + Vector3(d * .5, 0, 0)); A.facing = Vector3.RIGHT; B.facing = Vector3.LEFT
	for i in range(2, M.fighters.size()): M.fighters[i].teleport(c + Vector3(float(a.get("espx", "0")) + (i - 1 - (M.fighters.size() - 1) * .5) * float(a.get("espd", "2.1")), 0, float(a.get("espz", "-4.2")) - .5 * (i % 2))); M.fighters[i].facing = Vector3.BACK
	if a.duelo == "super": A.pd.sup = 99.0
	elif Weapons_has(a.duelo): M.weapons.give(A, a.duelo)
	for i in int(.9 * float(a.fps)): await process_frame
	A.facing = Vector3.RIGHT
func _pega() -> void:
	if a.remate != "": G.players[0].ctrl.press(a.remate)
	elif a.duelo != "" and a.duelo != "nada": A.ctl.press("grab" if a.duelo == "agarre" else "punch")
func Weapons_has(id: String) -> bool: return load("res://scripts/weapons.gd").DB.has(id)
func _tick(_dt: float) -> void:
	if a.duelo == "": return
	if guion: for i in range(2, M.fighters.size()): if randf() < .02: M.fighters[i].ctl.press("jump") 
	if guion: for i in range(2, M.fighters.size()): if randf() < .1: M.fighters[i].ctl.held.clear()
	if guion: return
	for i in range(2, M.fighters.size()): if randf() < .02: M.fighters[i].ctl.press("jump")
	for f in M.fighters: if f != A or a.duelo != "agarre": f.ctl.held.clear()
func _centro() -> Vector3:
	if a.duelo != "": var p: Vector3 = A.center(); return p.lerp(B.center(), .5) if is_instance_valid(B) and B.alive and B.pos().distance_to(A.pos()) < 9.0 else p
	var c := Vector3.ZERO; var n := 0
	for f in M.fighters: if f.alive and f.pos().y > -2.0: c += f.center(); n += 1
	return c / maxi(n, 1)
func _mueve(dt: float) -> void:
	t += dt; var p := deg_to_rad(float(a.pitch)); var y := deg_to_rad(float(a.yaw) + float(a.giro) * t); var d := float(a.dist)
	match a.cam.get_slice(":", 0):
		"victima":   # encuadra a los dos y, cuando el golpeado sale volando, se va con él
			if is_instance_valid(B): var pa: Vector3 = A.center(); var pb: Vector3 = B.center(); foc = foc.lerp(pa.lerp(pb, clampf(.5 + (pa.distance_to(pb) - float(a.sep) - .4) * .22, .5, .92)), 1.0 - exp(-float(a.suave) * dt))
		"cine", "duelo": foc = foc.lerp(_centro(), 1.0 - exp(-float(a.suave) * dt))
		"cumulo": foc = foc.lerp(_cumulo(), 1.0 - exp(-float(a.suave) * dt))
		"pelota":
			var bl = M.modo.ball if M.modo and "ball" in M.modo else null
			if is_instance_valid(bl): foc = foc.lerp(Vector3(bl.global_position.x, 1.2 + bl.global_position.y * .3, bl.global_position.z), 1.0 - exp(-float(a.suave) * dt))
		"fijo": var v: PackedStringArray = a.mira.split(","); foc = Vector3(float(v[0]), float(v[1]), float(v[2]))
		"sigue": for f in M.fighters: if f.pd.chr == a.cam.get_slice(":", 1): foc = foc.lerp(f.center(), 1.0 - exp(-8.0 * dt))
		"cerca": foc = M.cam_f; d = M.cam_d * float(a.k)
	d *= pow(float(a.zoom), t); var s: float = M.trauma * M.trauma
	cam.position = foc + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * d + Vector3(0, float(a.alto), 0); cam.look_at(foc + Vector3(0, .3, 0)); cam.v_offset = float(a.get("sube", "0")); cam.position += (cam.basis.x * sin(t * 47.0) + cam.basis.y * sin(t * 53.0 + 2.0)) * s * .35

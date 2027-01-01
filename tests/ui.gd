extends SceneTree
# Recorre el juego real con 8 controles simulados. args: lista de pasos "botón dispositivo" en un guion. Saca capturas.
var G; var main; var shot := 0; var out := "/tmp/ui_" + OS.get_environment("OUT")
func _init() -> void:
	await process_frame; G = root.get_node("Game"); G.test = true; G.cfg.sorpresa = 0; G.cfg.mode = "clasico"; var a := OS.get_cmdline_user_args(); seed(3)
	if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false
	main = load("res://main.tscn").instantiate(); root.add_child(main); await wait(.3)
	for step in FileAccess.get_file_as_string(a[0]).split("\n"):
		var p := step.strip_edges().split(" ", false)
		if p.is_empty() or p[0].begins_with("#"): continue
		match p[0]:
			"wait": await wait(float(p[1]))
			"shot": await snap(p[1] if p.size() > 1 else "")
			"b": for d in p[1].split(","): await btn(int(d), int(p[2]), int(p[3]) if p.size() > 3 else 1)
			"axis": var e := InputEventJoypadMotion.new(); e.device = int(p[1]); e.axis = int(p[2]); e.axis_value = float(p[3]); Input.parse_input_event(e); await wait(.06)
			"key": await key(OS.find_keycode_from_string(p[1]))
			"mouse": await mouse(float(p[1]), float(p[2]))
			"toca": await dedo(9, float(p[1]), float(p[2]), true); await wait(.05); await dedo(9, float(p[1]), float(p[2]), false); await wait(.05)   # x y en 1920 x 1080
			"apoya": await dedo(int(p[1]), float(p[2]), float(p[3]), true)
			"desliza": var ds := InputEventScreenDrag.new(); ds.index = int(p[1]); ds.position = _px(float(p[2]), float(p[3])); Input.parse_input_event(ds); await wait(.03)
			"levanta": await dedo(int(p[1]), 0, 0, false)
			"type": await typ(int(p[1]), p[2])
			"cfg": G.cfg[p[1]] = str_to_var(p[2])
			"forced": main.match_.forced = p[1]
			"print": print(p[1], " → ", main.cur, " busy=", main.busy, " roster=", main.roster.map(func(q): return "%s/%s/%s/t%d%s" % [q.name, q.chr, q.dev, q.team, "/bot" if q.bot else ""]))
			"gd": var gs := GDScript.new(); gs.source_code = "extends RefCounted\nfunc f(main, G, m):\n\t" + step.strip_edges().substr(3); gs.reload(); await gs.new().f(main, G, main.match_)
			"eval": var x := Expression.new(); x.parse(" ".join(p.slice(1)), ["main", "G"]); print(p.slice(1), " = ", x.execute([main, G], self))
	quit()
func wait(s: float) -> void:
	var t := 0.0
	while t < s: await process_frame; t += 1.0 / 60
func btn(d: int, b: int, n := 1) -> void:
	for i in n:
		for on in [true, false]: var e := InputEventJoypadButton.new(); e.device = d; e.button_index = b; e.pressed = on; Input.parse_input_event(e); await wait(.034)
func _px(x: float, y: float) -> Vector2: return root.get_final_transform() * Vector2(x + maxf(0.0, (root.get_visible_rect().size.x - 1920.0) * .5), y)   # sirve con franjas a los lados o arriba
func dedo(i: int, x: float, y: float, on: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = _px(x, y); e.pressed = on; Input.parse_input_event(e); await wait(.034)
func mouse(x: float, y: float) -> void:
	var k := Vector2(root.size) / Vector2(1920, 1080); var mm := InputEventMouseMotion.new(); mm.position = Vector2(x, y) * k; mm.global_position = mm.position; Input.parse_input_event(mm); await wait(.05)
	for on in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = on; e.position = Vector2(x, y) * k; e.global_position = e.position; Input.parse_input_event(e); await wait(.034)
func key(k: int) -> void:
	for on in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); await wait(.034)
# escribe con el teclado en pantalla moviendo la cruceta
func typ(d: int, w: String) -> void:
	for ch in w:
		var L = main.screen; var s = L.slot_of(d); var ty := 0; var tx := 0
		for y in 4: if L.KB[y].find(ch) >= 0: ty = y; tx = L.KB[y].find(ch)
		while s.cy != ty: await btn(d, 12)
		while s.cx != tx: await btn(d, 14)
		await btn(d, 0)
func snap(n: String) -> void:
	await process_frame
	RenderingServer.force_draw(false); await process_frame; RenderingServer.force_draw(false); root.get_texture().get_image().save_png("%s_%02d%s.png" % [out, shot, n]); shot += 1

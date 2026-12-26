extends SceneTree
# Mide qué pasa cada vez que un bot carga a otro. args: arena n segundos semilla [modo]
var M
func arg(i: int, d): var a := OS.get_cmdline_user_args(); return a[i] if a.size() > i else d
func _init() -> void:
	await process_frame; var G = root.get_node("Game"); G.test = true; G.cfg.mode = arg(4, "clasico"); G.cfg.teams = 0; G.cfg.rounds = 99; G.cfg.sorpresa = 0; G.cfg.weapons = 1; G.cfg.bot_level = 1; seed(int(arg(3, "1")))
	var ids: Array = G.CHARS.keys(); var n := int(arg(1, "4"))
	for i in n: var p = G.PlayerData.new(); p.name = G.CHARS[ids[i]].name; p.chr = ids[i]; p.bot = true; p.slot = i; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	M = load("res://scripts/match.gd").new(); M.forced = arg(0, "disco"); root.add_child(M)
	var t := 0.0; var secs := float(arg(2, "120")); var car := {}; var rel := {}; var lifts := 0; var kos := 0; var out := 0; var out_ko := 0; var hold := 0.0; var walk := 0.0; var walkn := 0; var deaths := {}; var tot := 0; var alive0 := {}
	while t < secs:
		await physics_frame; t += 1.0 / 60.0
		for f in M.fighters:
			var id: int = f.get_instance_id(); alive0[id] = f
			if f.carried_by != null:
				if not car.has(id): car[id] = [t, f.ko]; lifts += 1; kos += int(f.ko)
				walk += Vector2(f.carried_by.vel().x, f.carried_by.vel().z).length(); walkn += 1
			elif car.has(id): hold += t - car[id][0]; rel[id] = [t, car[id][1]]; car.erase(id)
		for id in alive0.keys():
			var f = alive0[id]
			if not is_instance_valid(f) or not f.alive:
				alive0.erase(id); tot += 1
				if car.has(id) or rel.has(id) and t - rel[id][0] < 3.0:
					out += 1; if (car[id][1] if car.has(id) else rel[id][1]): out_ko += 1
				car.erase(id); rel.erase(id)
	print("CARGA %s n=%d cargas=%d (noqueados %d) terminan_en_caida=%d (noq %d) %.0f%% | caidas=%d por_carga=%.0f%% | dura %.1f s, camina a %.1f m/s | rondas=%d" % [arg(0, ""), n, lifts, kos, out, out_ko, 100.0 * out / maxf(1, lifts), tot, 100.0 * out / maxf(1, tot), hold / maxf(1, lifts), walk / maxf(1, walkn), M.round_n]); quit()

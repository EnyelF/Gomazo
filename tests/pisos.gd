extends SceneTree
# compara lo que se ve con lo que se pisa. args: arena. Informa zonas donde el piso dibujado y el físico difieren más de 12 cm
func _init() -> void:
	await process_frame; var G = root.get_node("Game"); G.test = true; seed(2)
	for i in 2: var p = G.PlayerData.new(); p.name = "X"; p.chr = "chile"; p.bot = true; p.slot = i; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	var a: String = OS.get_cmdline_user_args()[0]; var M = load("res://scripts/match.gd").new(); M.forced = a; root.add_child(M)
	for i in 20: await physics_frame
	var ar = M.arena; var ms := []
	for n in ar.find_children("*", "MeshInstance3D", true, false):
		if not n.is_visible_in_tree() or n.mesh is PlaneMesh or n.mesh == null: continue
		var own = n.get_parent(); var skip := false
		while own != ar: skip = skip or own is RigidBody3D; own = own.get_parent()
		if n.material_override is ShaderMaterial and not n.material_override.shader.resource_path.get_file() in ["toy.gdshader", "belt.gdshader", "vinyl.gdshader", ""]: print("  (sin contar ", n.material_override.shader.resource_path.get_file(), ")"); continue
		if not skip: var tm: TriangleMesh = n.mesh.generate_triangle_mesh(); if tm: ms.append([tm, n.global_transform.affine_inverse(), n.global_transform, n.mesh.resource_path.get_file(), n.global_transform * n.mesh.get_aabb()])
	var sp = ar.get_world_3d().direct_space_state; var bad := {}; var tot := 0; var sum := 0
	var mapa := []; var z: float = -ar.bounds.y
	while z <= ar.bounds.y:
		var x: float = -ar.bounds.x; var fila := ""
		while x <= ar.bounds.x:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 5, z), Vector3(x, -4, z), 1); var ex := []; var h := {}
			for k in 5:
				q.exclude = ex; h = sp.intersect_ray(q)
				if h.is_empty() or not h.collider is RigidBody3D: break
				ex.append(h.rid)
			var py: float = h.position.y if not h.is_empty() else -99.0; var vy := -99.0; var who := "nada"
			for e in ms:
				if x < e[4].position.x or x > e[4].end.x or z < e[4].position.z or z > e[4].end.z: continue
				var r = e[0].intersect_ray(e[1] * Vector3(x, 5, z), (e[1].basis * Vector3.DOWN).normalized())
				if r: var y: float = (e[2] * r.position).y; if y > vy: vy = y; who = e[3]
			tot += 1
			if absf(vy - py) > .12 and not (vy < -3 and py < -3): sum += 1; var k2 := "%s %s" % [who, "más alto que el piso" if vy > py else "más bajo que el piso"]; var b = bad.get(k2, [0, 0.0, Vector2.ZERO]); b[0] += 1; if absf(vy - py) > b[1]: b[1] = absf(vy - py); b[2] = Vector2(x, z)
			if absf(vy - py) > .12 and not (vy < -3 and py < -3) and not bad.has("%s %s" % [who, "más alto que el piso" if vy > py else "más bajo que el piso"]): bad["%s %s" % [who, "más alto que el piso" if vy > py else "más bajo que el piso"]] = [1, absf(vy - py), Vector2(x, z)]
			fila += "." if vy < -3 and py < -3 else ("x" if vy < -3 else ("O" if py < -3 else ("+" if vy - py > .12 else ("-" if py - vy > .12 else " ")))); x += .3
		mapa.append(fila); z += .3
	if OS.has_environment("MAPA"): print("\n".join(mapa))
	print("PISO %s: %d de %d puntos difieren" % [a, sum, tot])
	for k in bad: print("   %s: %d puntos, máximo %.2f m en %s" % [k, bad[k][0], bad[k][1], bad[k][2]])
	quit()

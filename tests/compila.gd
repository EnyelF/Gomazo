extends SceneTree
# Carga todos los scripts: avisa de los que no compilan (los que se cargan sobre la marcha no los revisa nadie más)
func _init() -> void:
	await process_frame; var mal := 0; var n := 0; var pila := ["res://scripts"]
	while not pila.is_empty():
		var d: String = pila.pop_back()
		for s in DirAccess.get_directories_at(d): pila.append(d + "/" + s)
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"): continue
			n += 1; var r = load(d + "/" + f)
			if r == null or not r.can_instantiate(): mal += 1; print("NO COMPILA ", d, "/", f)
	print("scripts: %d  mal: %d" % [n, mal]); quit()

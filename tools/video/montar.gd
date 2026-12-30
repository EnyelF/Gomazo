extends SceneTree
# Arranca el montaje: godot … --write-movie salida.avi --script tomas/montar.gd -- ini=0 fin=4140 cuadros=/ruta   (o foto=100,200 para sacar cuadros sueltos; vertical=1 para el video vertical)
func _init() -> void:
	await process_frame; root.get_node("Game").test = true; var g = load("res://tomas/%s.gd" % ("vertical" if "vertical=1" in OS.get_cmdline_user_args() else "montaje"))
	if not g.can_instantiate(): quit(1); return
	var n = g.new()
	for x in OS.get_cmdline_user_args(): n.a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	root.add_child(n)

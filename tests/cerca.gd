extends SceneTree
# Un "celular" que encuentra solo la sala de la PC en la misma red y juega con los dedos. Se usa con tests/cerca.sh
func _init() -> void: await process_frame; root.add_child(load("res://tests/cerca_run.gd").new())

extends SceneTree
# Sala online de verdad con dos juegos abiertos. Se usa con tests/red.sh
func _init() -> void: await process_frame; root.add_child(load("res://tests/red_run.gd").new())

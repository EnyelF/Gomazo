extends SceneTree
# arranque: espera a que existan los autoloads y corre despertar_run.gd
func _init() -> void: await process_frame; root.add_child(load("res://tests/despertar_run.gd").new())

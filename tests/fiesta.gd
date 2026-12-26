extends SceneTree
# arranque: espera a que existan los autoloads y corre fiesta_run.gd
func _init() -> void: await process_frame; root.add_child(load("res://tests/fiesta_run.gd").new())

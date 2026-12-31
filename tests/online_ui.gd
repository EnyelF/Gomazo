extends SceneTree
# Capturas de las pantallas de salas online (datos de mentira). OUT=carpeta IDI=es|en
func _init() -> void: await process_frame; root.add_child(load("res://tests/online_ui_run.gd").new())

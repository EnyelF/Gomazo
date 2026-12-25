extends SceneTree
# un control se desconecta en plena partida y vuelve con otro número: debe pausar y devolvérselo a su dueño
func _init() -> void: await process_frame; root.add_child(load("res://tests/reconexion_run.gd").new())

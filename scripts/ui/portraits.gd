extends Node
## Retratos de cada personaje, dibujados una sola vez al arrancar.
var tex := {}
func _ready() -> void:
	for k in Game.CHARS: var v := Doll.view(Vector2i(160, 160), k, true); add_child(v); v.render_target_update_mode = SubViewport.UPDATE_ONCE; tex[k] = v.get_texture(); v.get_node("doll").process_mode = Node.PROCESS_MODE_DISABLED

extends "res://scripts/arenas/cancha.gd"
## Canchas de los minijuegos nuevos: mismo piso y misma tribuna que las deportivas, cada una con su color y su decorado.
const SKY := {
	"pintura": {"song": "batalla4", "edge": "#b48ad8", "stand": "#7a4de0", "tint": 1.0, "look": {"top": "#5a3fd0", "mid": "#c08aff", "low": "#ffd0f0", "clouds": .6, "cloud": "#ffe6ff", "amb": "#ece4ff", "amb_e": .44, "sun": "#fff4e0", "sun_e": .80, "sun_dir": Vector3(-60, 28, 0), "fill": "#ff9ae0", "fill_e": .22, "glow": .4}},
	"quemados": {"song": "batalla2", "edge": "#e8743a", "stand": "#3a86e0", "tint": .82, "look": {"top": "#2f8ff0", "mid": "#a8e6ff", "low": "#fff0d0", "clouds": .7, "cloud": "#ffffff", "amb": "#e4eeff", "amb_e": .46, "sun": "#fff0cc", "sun_e": .90, "sun_dir": Vector3(-56, -30, 0), "glow": .4}},
	"mudanza": {"song": "batalla1", "edge": "#e8577a", "stand": "#19a88a", "tint": .74, "look": {"top": "#ff7ab0", "mid": "#ffb8d4", "low": "#fff0c8", "clouds": .6, "cloud": "#fff6ff", "amb": "#ffe8f4", "amb_e": .44, "sun": "#fff2dc", "sun_e": .86, "sun_dir": Vector3(-58, 30, 0), "fill": "#a0b0ff", "fill_e": .24, "glow": .4}},
	"carrito": {"song": "batalla3", "edge": "#7a4de0", "stand": "#d8437a", "tint": .80, "look": {"top": "#1c1450", "mid": "#8a3f9a", "low": "#ffb06a", "clouds": .25, "stars": .6, "cloud": "#ffc49a", "amb": "#ffdcc8", "amb_e": .52, "sun": "#ffe2b8", "sun_e": .84, "sun_dir": Vector3(-50, 40, 0), "fill": "#a06aff", "fill_e": .32, "glow": .6}},
	"pato": {"song": "batalla4", "edge": "#2fa86a", "stand": "#ff8a3a", "tint": .84, "look": {"top": "#22a0d8", "mid": "#9ff0e8", "low": "#fffad0", "clouds": .7, "cloud": "#ffffff", "amb": "#e2fbff", "amb_e": .44, "sun": "#fff4d0", "sun_e": .88, "sun_dir": Vector3(-56, 34, 0), "glow": .4}}}
var ground: MeshInstance3D
func build() -> void:
	var o: Dictionary = SKY[id]; court = true; bounds = U * Z; kill_y = -9.0; fall_word = "¡A LA TRIBUNA!"; song = o.song; look = o.look; gw = -99.0; stand = Color(o.stand)
	cam = {"pitch": 47.0, "min": 15.5, "max": 20.5, "center": Vector3(0, .5, .4), "fov": 42.0}; if id == "pato": cam.pitch = 42.0; cam.min = 19.0; cam.center = Vector3(1.0, .5, 0)
	var bx := bounds.x; var bz := bounds.y; var fl := static_body(Vector3.ZERO, true, .75); shape_box(fl, Vector3(bx * 2 + 5.0, 1.0, bz * 2 + 2.4), Vector3(0, -.5, 0))
	var pm := PlaneMesh.new(); pm.size = bounds * 2.0; ground = MeshInstance3D.new(); ground.mesh = pm; ground.position.y = .012; var sm := StandardMaterial3D.new(); sm.albedo_texture = load("res://textures/piso_%s.png" % id); sm.albedo_color = Color.WHITE * float(o.tint); sm.albedo_color.a = 1.0; sm.roughness = .55; sm.metallic_specular = .3; sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; ground.material_override = sm; add_child(ground)
	_box(Vector3(bx * 2 + 5.0, 1.0, bz * 2 + 2.4), Vector3(0, -.5, 0), Color(o.edge)); _box(Vector3(bx * 2 + 15.0, .8, bz * 2 + 11.0), Vector3(0, -1.4, -2.2), Color(o.edge).darkened(.45))
	var wl := static_body(Vector3.ZERO, false, .2); wl.set_meta("resbala", true); var air := StaticBody3D.new(); air.collision_layer = 32; air.collision_mask = 0; var apm := PhysicsMaterial.new(); apm.bounce = .5; apm.friction = .1; air.physics_material_override = apm; wl.physics_material_override.bounce = .5; add_child(air)
	for s in [-1.0, 1.0]:
		_rail(Vector3(-bx, 0, s * (bz + .12)), Vector3(bx, 0, s * (bz + .12)), wl); shape_box(air, Vector3(bx * 2 + 6, 14, 1.0), Vector3(0, 7.9, s * (bz + .55)))
		_rail(Vector3(s * (bx + .12), 0, -bz), Vector3(s * (bx + .12), 0, bz), wl); shape_box(air, Vector3(1.0, 14, bz * 2 + 2), Vector3(s * (bx + .55), 7.9, 0))
	_crowd(bx, bz)
	match id:
		"pintura": for q in [[-1, 1.0], [1, -.6]]: model("paleta", Vector3(q[0] * (bx + 9.0), -1.5, -bz - 9.0), q[1], 1.5)
		"mudanza": for q in [[-10, 2.6, .5], [10, 2.8, -.4], [0, 3.2, .2]]: var d := model("dulce", Vector3(q[0] * Z, 7.0, -bz - 12.0), q[2], q[1]); d.rotation.z = q[2]
		"carrito": for q in [[-12, 2.4], [12, 2.6], [-5, 2.0], [5.5, 2.1]]: model("algodon", Vector3(q[0] * Z, 2.5, -bz - 11.0), q[0], q[1])
## En las carreras todos salen de la misma línea.
func spawns_for(ps: Array) -> Array:
	if id != "pato": return super(ps)
	var o := []; var k := range(ps.size()); k.shuffle()
	for i in ps.size(): o.append(Vector3(-bounds.x * .90, 0, ((k[i] + .5) / ps.size() - .5) * bounds.y * 1.8))
	return o

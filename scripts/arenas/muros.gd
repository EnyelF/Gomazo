extends Arena
## Pasarela de caramelo flotando en el cielo. Las paredes las manda modo_muros.gd.
func build() -> void:
	bounds = Vector2(5.6 * Z, 2.5 * sqrt(Z)); kill_y = -6.0; song = "batalla2"; fall_word = "¡A VOLAR!"
	cam = {"pitch": 37.0, "min": 14.5, "max": 17.5, "center": Vector3(0, .6, -1.0), "fov": 42.0}
	look = {"top": "#1f7fe0", "mid": "#7fd8ff", "low": "#ffe6f2", "cloud": "#ffffff", "clouds": .85, "amb": "#dff0ff", "amb_e": .44, "sun": "#fff2d8", "sun_e": .88, "sun_dir": Vector3(-52, 26, 0), "fill": "#ffb0e0", "fill_e": .22, "glow": .4}
	var b := static_body(); shape_box(b, Vector3(bounds.x * 2, 1.0, bounds.y * 2), Vector3(0, -.5, 0)); var n := int(bounds.x * 2 / 1.4); var w := bounds.x * 2 / n; var cs := [Color("#ff5a8a"), Color("#fff3d6")]
	for i in n: var v := model("bloque", Vector3(-bounds.x + (i + .5) * w, -.5, 0)); v.scale = Vector3(w * 1.0, 1.0, bounds.y * 2.0 + .06); v.material_override = toy(cs[i % 2])
	for s in [-1.0, 1.0]: var r := model("bloque", Vector3(0, -.62, s * (bounds.y - .02))); r.scale = Vector3(bounds.x * 2 + .3, .5, .34); r.material_override = toy(Color("#7a4de0"))
	for q in [[-19, -9, -12, 2.0], [19, -10, -14, 2.2], [-9, -15, -26, 2.6], [12, -16, -30, 3.0], [-30, -10, -34, 3.0], [32, -9, -36, 3.2], [-12, -9, 3, 1.4], [13, -9, 3, 1.5]]: model("algodon", Vector3(q[0] * Z * .8, q[1], q[2]), q[0], q[3])
	for q in [[-14.5, -7, -7, 1.2, .2], [15, -7, -8, 1.3, -.2]]: model("paleta", Vector3(q[0] * Z * .75, q[1], q[2]), q[4], q[3])
func fall_fx(f: Fighter) -> void: Fx.puff(f.pos(), 14, Color("#ffffff"))

class_name Sorpresa extends Node3D
## Ruleta de sorpresas: antes de la ronda se sortea una regla loca que vale para todos. Sirve en cualquier modo.
const DB := {
	"luna": {"name": "GRAVEDAD LUNAR", "tip": "Saltos enormes y caídas lentas", "col": Color("#8f9dff"), "no": ["futbol", "basquet", "hockey"]},
	"turbo": {"name": "TURBO", "tip": "Todos corren como locos", "col": Color("#ff7a1a")},
	"cabeza": {"name": "CABEZONES", "tip": "El cabezazo pega el doble", "col": Color("#ff4fa3")},
	"goma": {"name": "BRAZOS DE CHICLE", "tip": "Golpes y agarres a distancia para todos", "col": Color("#ff66d9")},
	"super": {"name": "SÚPER GRATIS", "tip": "El súper se carga solo", "col": Color("#ffc81a")},
	"golpe": {"name": "GOLPES DOBLES", "tip": "Cada golpe manda el doble de lejos", "col": Color("#ff2e4d")},
	"jabon": {"name": "PISO ENJABONADO", "tip": "Nadie puede frenar", "col": Color("#5ad1ff"), "no": ["hockey"]},
	"noche": {"name": "SE CORTÓ LA LUZ", "tip": "Solo se ve lo que cada uno alumbra", "col": Color("#5a4aa8"), "no": ["futbol", "basquet", "hockey"]},
	"lluvia": {"name": "LLUEVEN TRASTOS", "tip": "Mira hacia arriba, y agarra lo que caiga", "col": Color("#a8743a"), "no": ["futbol", "basquet", "hockey"]},
	"armas": {"name": "LLUEVEN ARMAS", "tip": "Hay para todos", "col": Color("#19c7b7"), "no": ["futbol", "basquet", "hockey"], "armas": true},
	"resorte": {"name": "PIES DE RESORTE", "tip": "Imposible quedarse quieto", "col": Color("#2fd36b"), "no": ["futbol", "basquet", "hockey"]},
	"pegote": {"name": "MANOS PEGAJOSAS", "tip": "Se trepa más rápido y sin cansarse", "col": Color("#b04dff"), "solo": ["escalada", "marea"]}}
const SPIN := 1.7            # lo que tarda la ruleta
static var last := ""
var m; var id := ""; var on := false; var t := 0.0; var reel: Array = []; var tic := -1; var lamps := {}; var dim: Array = []

static func options(mode: String) -> Array:
	return DB.keys().filter(func(k): return (not Game.MODES[mode].has("sorp") or k in Game.MODES[mode].sorp) and not mode in DB[k].get("no", []) and (not DB[k].has("solo") or mode in DB[k].solo) and (not DB[k].has("armas") or Game.cfg.weapons > 0))
static func pick(mode: String) -> String:
	var o := options(mode); if o.size() > 1: o = o.filter(func(k): return k != last)
	last = o.pick_random(); return last
static func reset(n: Node) -> void:
	Fighter.gk = 1.0; Fighter.sp_k = 1.0; Fighter.hit_k = 1.0; Fighter.slick = 1.0; Fighter.hop = 0.0; Fighter.no_tire = false; FighterVisual.big = 1.0; _gravity(n, 1.0)
static func _gravity(n: Node, k: float) -> void:
	if n.is_inside_tree(): PhysicsServer3D.area_set_param(n.get_viewport().find_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, 16.0 * k)

func _ready() -> void:
	var o := options(m.mode); o.shuffle()
	for i in 15: reel.append(o[i % o.size()])
	reel[13] = id if o.size() < 2 or reel[12] != id else reel[13]; reel.resize(13); reel.append(id)
## Dónde está el carrete ahora: 0 al empezar, 13 al frenar en la elegida.
func roll() -> float: var k := clampf(t / SPIN, 0.0, 1.0); return 13.0 * (1.0 - pow(1.0 - k, 2.6))
func _physics_process(dt: float) -> void:
	t += dt
	if not on:
		if int(roll()) != tic: tic = int(roll()); Sfx.play("ruleta_tic", null, 0.0, -4, .9 + tic * .02)
		if t >= SPIN: on = true; Sfx.play("ruleta_fin"); _apply()
		return
	match id:
		"goma": for f in m.fighters: if f.alive: f.rubber_t = maxf(f.rubber_t, .5)
		"noche": _lamps()
	if m.state != "pelea": return
	match id:
		"super": for f in m.fighters: if f.alive and not f.is_limp(): f.charge(dt * .55)
		"armas": m.drop_t = minf(m.drop_t, 1.1)
		"lluvia": m.arena.stock_t = minf(m.arena.stock_t, 1.0)
func _apply() -> void:
	match id:
		"luna": Fighter.gk = .42; _gravity(self, .42)
		"turbo": Fighter.sp_k = 1.42
		"cabeza": FighterVisual.big = 1.75
		"golpe": Fighter.hit_k = 1.65
		"jabon": Fighter.slick = .14
		"resorte": Fighter.hop = 6.4
		"pegote": Fighter.no_tire = true; m.arena.climb_k = 1.45
		"noche": _dark()
func _dark() -> void:
	for n in m.arena.get_children():
		if n is DirectionalLight3D: n.create_tween().tween_property(n, "light_energy", n.light_energy * .07, .5)
		elif n is OmniLight3D: n.create_tween().tween_property(n, "light_energy", n.light_energy * .5, .5)
		elif n is WorldEnvironment: var e: Environment = n.environment; var tw: Tween = n.create_tween().set_parallel(); tw.tween_property(e, "ambient_light_energy", e.ambient_light_energy * .22, .5); tw.tween_property(e, "background_energy_multiplier", .10, .5)
	_lamps()
func _lamps() -> void:
	for f in m.fighters:
		if not lamps.has(f): var l := OmniLight3D.new(); l.omni_range = 5.2; l.light_energy = 0.0; l.omni_attenuation = .8; l.light_color = f.pd.color().lerp(Color("#fff0d0"), .72); l.shadow_enabled = false; add_child(l); lamps[f] = l; l.create_tween().tween_property(l, "light_energy", 1.8, .4)
	for f in lamps.keys():
		if not is_instance_valid(f) or not f.alive: lamps[f].queue_free(); lamps.erase(f); continue
		lamps[f].global_position = f.head_pos() + Vector3(0, 1.0, .5)

## Ventanita de la ruleta durante la cuenta, y después un cartelito fijo.
func paint(h) -> void:
	var c: Control = h.c
	if m.state == "intro":
		var k := Kit.back(minf(1.0, t * 5.0)); var w := 760.0 * k; var r := Rect2(960 - w / 2, 330, w, 128); var d: Dictionary = DB[id]
		Kit.rrect(c, r.grow(8), Kit.INK, 30); Kit.rrect(c, r, d.col if on else Kit.CREAM, 24)
		if k < .9: return
		if on:
			var b := 1.0 + maxf(0.0, .35 - (t - SPIN)) * .8; Kit.text(c, Kit.big(), Vector2(960, 378), d.name, int(Kit.fit(Kit.big(), d.name, 52, 700) * b), Kit.CREAM, 16); Kit.text(c, Kit.ui(), Vector2(960, 428), d.tip, 30, Kit.CREAM, 8); return
		var p := roll(); var i := int(p); var u := p - i
		for q in [[i, 0.0], [i + 1, 1.0]]:
			var y: float = 394 + (float(q[1]) - u) * 66.0; if absf(y - 394) > 42: continue
			var nm: String = DB[reel[mini(q[0], 13)]].name; Kit.text(c, Kit.big(), Vector2(960, y), nm, int(Kit.fit(Kit.big(), nm, 48, 700) * (1.0 - absf(y - 394) / 190.0)), Color(DB[reel[mini(q[0], 13)]].col, 1.0 - pow(absf(y - 394) / 46.0, 4)), 10, Color(Kit.INK, 1.0 - pow(absf(y - 394) / 46.0, 4)))
		Kit.text(c, Kit.big(), Vector2(960, 312), "¡SORPRESA!", 34, Kit.YEL, 12); return
	if m.state == "pelea": var nm2: String = DB[id].name; var w2 := Kit.width(Kit.big(), nm2, 24) + 44; Kit.rrect(c, Rect2(24, 84, w2, 48), DB[id].col.darkened(.12), 24, 4, Kit.INK, 4); Kit.text(c, Kit.big(), Vector2(24 + w2 / 2, 108), nm2, 24, Kit.CREAM, 9)

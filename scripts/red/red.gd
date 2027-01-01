extends Node
## Salas online. La PC que crea la sala juega la partida de verdad; las demás mandan sus botones y reciben lo que pasa.
## No hay servidores propios: el código de sala lleva la dirección de quien la creó.
signal cambio()
const VER := 3               # se cambia cuando dos versiones del juego ya no se entienden
const PUERTA_CASA := 24800   # para encontrarse dentro de la misma red
const STUN := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478]]   # solo contestan "te veo en esta dirección"
const LENTO := 150; const MUY_LENTO := 250   # ms desde los que se avisa
enum { NADA, ANFITRION, INVITADO }
enum { K_CUADRO = 1, K_BOTONES = 2, K_MAS = 3, K_PULSO = 4, K_LISTA = 0x10, K_LISTA_Z = 0x11 }

class Cli:   # un invitado, visto desde la PC que manda
	var peer: ENetPacketPeer; var n := 0; var ficha := ""; var ok := false; var nuevo := false; var seq := -1; var suyo := 0; var suyo_en := 0; var lag := 0; var cnt := {}; var mudo := false; var mal := 0.0

var rol := NADA; var estado := ""; var error := ""; var codigo := ""; var dados: Array = []; var main; var enet: ENetConnection; var emite := false
var puerta := 0; var llave := 0; var ip_casa := ""; var ip_fuera := ""; var puerta_fuera := 0; var abierta := false; var simetrica := false
var clis: Array[Cli] = []; var idos := {}; var espejo: Espejo; var cola: Array = []; var cur_e := ""; var lob_e = null; var pulso_en := 0; var pausa_e := false
var udp: PacketPeerUDP; var casa: PacketPeerUDP; var t := 0.0; var fase_t := 0.0; var stun_ip := {}; var stun_r := []; var stun_en := 0.0; var viva_en := 0.0; var upnp_h: Thread; var upnp_o: UPNP; var perfora := []; var upnp_r = null
var mando := false           # el celular hace solo de control: la partida se mira en la otra pantalla
var radar: PacketPeerUDP; var radar_t := 0.0; var cercanas := {}   # salas abiertas en la misma red: código -> [nombre, versión, hora]
var avisos: Array = []       # [texto, segundos que le quedan]
var prueba := {}             # solo para las pruebas: {"ip", "stun", "casa", "upnp"}
# --- invitado
var destino := {}; var jefe: ENetPacketPeer; var yo := -1; var disp := {}; var cnt := {}; var seq := 0; var ficha := ""; var cfg0 := {}; var lista: Array = []; var cuadros: Array = []; var difs: Array = []; var piso := 0.0; var freno := 60.0; var T := 0.0; var lag := 0.0; var ult_ht := 0; var espera := ""; var reintento := 0.0; var intentos := 0; var usada := false; var resp := ""; var perdido := 0.0; var anf_en := false; var gente := []
var ritmo := 16.0; var rx := 0; var tx := 0; var rx_s := 0.0; var tx_s := 0.0; var rx_t := 0.0; var pausado := false; var cola_max := 0

class Tarde extends Node:
	func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 1000
	func _process(_dt: float) -> void: get_parent()._tarde()
	func _physics_process(_dt: float) -> void: get_parent()._tic()
var capa: CanvasLayer
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = -1000; process_physics_priority = -1000; add_child(Tarde.new()); Pads.pulso.connect(_pulso)
	capa = load("res://scripts/ui/red_hud.gd").new(); add_child(capa); var r := RandomNumberGenerator.new(); r.randomize(); ficha = "%08x%08x" % [r.randi(), r.randi()]
	if OS.has_environment("GOMAZO_RED"): prueba = JSON.parse_string(OS.get_environment("GOMAZO_RED"))   # pruebas: internet de mentira
func _exit_tree() -> void: _cerrar()
func invitado() -> bool: return rol == INVITADO
func anfitrion() -> bool: return rol == ANFITRION
func ms() -> int: return Time.get_ticks_msec()
func aviso(tx: String, s := 4.0) -> void:
	avisos.append([tx, s])
	if avisos.size() > 3: avisos.pop_front()
func _est(e: String, err := "") -> void: estado = e; error = err; fase_t = 0.0; cambio.emit()

# ================================================================ abrir y cerrar
func crear() -> void:
	salir(false); no_mirar(); rol = ANFITRION; llave = randi() % 128; codigo = ""; abierta = false; simetrica = false; ip_fuera = ""; puerta_fuera = 0; ip_casa = _mi_ip(); clis.clear(); idos.clear(); cur_e = ""; lob_e = null; cola.clear(); dados.clear()
	udp = PacketPeerUDP.new(); puerta = 0
	for i in 16: if udp.bind(Codigo.PUERTA + i) == OK: puerta = Codigo.PUERTA + i; break
	if puerta == 0: _est("fallo", "No se pudo abrir la sala"); rol = NADA; return
	_stun_ya(); casa = PacketPeerUDP.new(); casa.set_broadcast_enabled(true); casa.bind(PUERTA_CASA)
	if prueba.get("upnp", true): upnp_r = null; upnp_h = Thread.new(); upnp_h.start(_upnp.bind(puerta))
	else: upnp_r = {}
	_est("abriendo")
## Le pide al router que deje pasar a los invitados. Tarda un par de segundos, por eso va en otro hilo.
func _upnp(p: int) -> Dictionary:
	var u := UPNP.new(); if u.discover(2000, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS or u.get_gateway() == null or not u.get_gateway().is_valid_gateway(): return {}
	if u.add_port_mapping(p, p, "GOMAZO", "UDP", 43200) != UPNP.UPNP_RESULT_SUCCESS and u.add_port_mapping(p, p, "GOMAZO", "UDP", 0) != UPNP.UPNP_RESULT_SUCCESS: return {}
	return {"ip": u.query_external_address(), "u": u}
func _mi_ip() -> String:
	var mejor := "127.0.0.1"; var v := 0
	for a in IP.get_local_addresses(): var q := 3 if a.begins_with("192.168.") else (2 if a.begins_with("10.") else (1 if Codigo.ip_n(a) > 0 and not a.begins_with("127.") and not a.begins_with("169.254.") else 0)); if q > v: v = q; mejor = a
	return prueba.get("casa_ip", mejor)
func _abrir() -> bool:
	if udp: udp.close(); udp = null
	enet = ENetConnection.new()
	if enet.create_host_bound("*", puerta, 12, 3) != OK: _est("fallo", "No se pudo abrir la sala"); return false
	enet.compress(ENetConnection.COMPRESS_RANGE_CODER); return true
func _codigo() -> void:
	var ip := ip_fuera; var p := puerta_fuera
	if abierta: p = puerta
	if ip == "": ip = ip_casa; p = puerta
	var c := Codigo.hacer(ip, p, llave); if c != codigo: codigo = c; dados.append(c); cambio.emit()
func salir(volver := true) -> void:
	var era := rol; _cerrar(); rol = NADA; emite = false
	if era == INVITADO: Game.cfg = cfg0; Game.live = ""; Pads.far.clear(); Engine.time_scale = 1.0
	if volver and main and era != NADA: main.busy = false; main.go("title")
	_est("")
func _cerrar() -> void:
	if enet:
		for c in clis: if c.peer: c.peer.peer_disconnect(9)
		if jefe and jefe.get_state() == ENetPacketPeer.STATE_CONNECTED: jefe.peer_disconnect(9)
		enet.flush(); enet.destroy(); enet = null
	if udp: udp.close(); udp = null
	if casa: casa.close(); casa = null
	if espejo: espejo.soltar(); espejo = null
	for c in clis: _sin_controles(c)
	clis.clear(); jefe = null
	if upnp_h: upnp_h.wait_to_finish(); upnp_h = null
	if upnp_o: upnp_o.delete_port_mapping(puerta, "UDP"); upnp_o = null
	lista.clear(); cuadros.clear(); difs.clear(); disp.clear(); cnt.clear(); espera = ""; perfora.clear(); yo = -1; pausado = false; lag = 0.0; T = 0.0

# ================================================================ ¿con qué dirección me ven desde afuera?
func _stun_ya() -> void:
	stun_ip.clear(); stun_r.clear(); stun_en = 0.0
	for s in prueba.get("stun", STUN): stun_ip[s[0] + ":" + str(int(s[1]))] = [IP.resolve_hostname_queue_item(s[0], IP.TYPE_IPV4), int(s[1]), ""]
static func _stun_q() -> PackedByteArray:
	var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]); for i in 12: b.append(randi() & 255)
	return b
static func _stun_a(b: PackedByteArray) -> Array:   # [ip, puerta]
	if b.size() < 20 or b[0] != 1 or b[1] != 1: return []
	var i := 20
	while i + 4 <= b.size():
		var ty := b[i] << 8 | b[i + 1]; var l := b[i + 2] << 8 | b[i + 3]
		if (ty == 0x20 or ty == 1) and l >= 8 and i + 12 <= b.size() and b[i + 5] == 1:
			var x := ty == 0x20; var p := (b[i + 6] ^ (0x21 if x else 0)) << 8 | (b[i + 7] ^ (0x12 if x else 0)); var k := [0x21, 0x12, 0xA4, 0x42] if x else [0, 0, 0, 0]
			return ["%d.%d.%d.%d" % [b[i + 8] ^ k[0], b[i + 9] ^ k[1], b[i + 10] ^ k[2], b[i + 11] ^ k[3]], p]
		i += 4 + l + (4 - l % 4) % 4
	return []
func _stun_paso(dt: float) -> void:
	stun_en -= dt
	for k in stun_ip:
		var s: Array = stun_ip[k]
		if s[2] == "" and s[0] >= 0 and IP.get_resolve_item_status(s[0]) == IP.RESOLVER_STATUS_DONE: s[2] = IP.get_resolve_item_address(s[0]); IP.erase_resolve_item(s[0]); s[0] = -1; stun_en = 0.0
	if stun_en <= 0.0:
		stun_en = .3
		for k in stun_ip: if stun_ip[k][2] != "": udp.set_dest_address(stun_ip[k][2], stun_ip[k][1]); udp.put_packet(_stun_q())
	while udp.get_available_packet_count() > 0:
		var a := _stun_a(udp.get_packet()); if not a.is_empty(): var de := udp.get_packet_ip() + ":" + str(udp.get_packet_port()); if not stun_r.any(func(q): return q[0] == de): stun_r.append([de, a[0], a[1]])
func _stun_fin() -> void:
	if stun_r.is_empty(): return
	ip_fuera = stun_r[0][1]; puerta_fuera = stun_r[0][2]; simetrica = stun_r.size() > 1 and stun_r[0][2] != stun_r[1][2]

# ================================================================ cada cuadro
func _physics_process(_dt: float) -> void: if enet: _sondeo()
func _process(dt: float) -> void:
	dt = minf(dt / maxf(Engine.time_scale, .01), .25); t += dt; fase_t += dt
	for a in avisos: a[1] -= dt
	avisos = avisos.filter(func(a): return a[1] > 0.0)
	rx_t += dt; if rx_t >= 1.0: rx_s = rx / rx_t; tx_s = tx / rx_t; rx = 0; tx = 0; rx_t = 0.0
	if rol == ANFITRION: _anf(dt)
	elif rol == INVITADO: _inv(dt)
func _tarde() -> void:
	if rol == ANFITRION and enet: _enviar()
	if enet: enet.flush()
func _sondeo() -> void:
	for i in 400:
		if enet == null: return
		var e: Array = enet.service(0); var ty: int = e[0]
		if ty == ENetConnection.EVENT_NONE or ty == ENetConnection.EVENT_ERROR: return
		var p: ENetPacketPeer = e[1]
		match ty:
			ENetConnection.EVENT_CONNECT: _entro(p, e[2])
			ENetConnection.EVENT_DISCONNECT: _se_fue(p, e[2])
			ENetConnection.EVENT_RECEIVE: var d := p.get_packet(); rx += d.size() + 40; _llego(p, d)
func _manda(p: ENetPacketPeer, canal: int, d: PackedByteArray, seguro: bool) -> void:
	if p and p.get_state() == ENetPacketPeer.STATE_CONNECTED: p.send(canal, d, ENetPacketPeer.FLAG_RELIABLE if seguro else ENetPacketPeer.FLAG_UNSEQUENCED); tx += d.size() + 40
static func _emp(ht: int, c: Array) -> PackedByteArray:
	var b := var_to_bytes(c); var h := PackedByteArray([K_LISTA, 0, 0, 0, 0, 0, 0, 0, 0]); h.encode_u32(1, ht); h.encode_u32(5, b.size())
	if b.size() > 400: h[0] = K_LISTA_Z; b = b.compress(FileAccess.COMPRESSION_ZSTD)
	h.append_array(b); return h
static func _des(d: PackedByteArray) -> Array:   # [hora, lista]
	if d.size() < 9: return []
	var n := d.decode_u32(5); if n > 24000000: return []
	var b := d.slice(9); if d[0] == K_LISTA_Z: b = b.decompress(n, FileAccess.COMPRESSION_ZSTD)
	var v = bytes_to_var(b) if b.size() >= 4 else null; return [d.decode_u32(1), v] if v is Array else []

# ================================================================ la PC que manda
func hay() -> bool: return clis.any(func(c): return c.ok)
func _anf(dt: float) -> void:
	if estado == "abriendo":
		_stun_paso(dt)
		if stun_r.size() >= stun_ip.size() or fase_t > 1.5: _stun_fin(); if _abrir(): espejo = Espejo.new(self); _est("abierta"); _codigo() if ip_fuera != "" or upnp_r != null else cambio.emit()
		return
	if enet == null: return
	if upnp_h and not upnp_h.is_alive():
		upnp_r = upnp_h.wait_to_finish(); upnp_h = null
		if upnp_r.has("u"):
			upnp_o = upnp_r.u
			if not Codigo.privada(upnp_r.ip): abierta = ip_fuera == "" or ip_fuera == upnp_r.ip; if ip_fuera == "": ip_fuera = upnp_r.ip
		_codigo()
	_sondeo(); _casa()
	# que el router no se olvide de la puerta mientras se espera gente
	viva_en -= dt
	if viva_en <= 0.0: viva_en = 12.0; for k in stun_ip: if stun_ip[k][2] != "": enet.socket_send(stun_ip[k][2], stun_ip[k][1], _stun_q())
	for q in perfora: q[2] -= dt; if int(q[2] * 5.0) != q[3]: q[3] = int(q[2] * 5.0); enet.socket_send(q[0], q[1], PackedByteArray([0]))
	perfora = perfora.filter(func(q): return q[2] > 0.0)
	for c in clis:
		if c.ok and not c.mudo and c.suyo_en > 0 and ms() - c.suyo_en > 600: c.mudo = true; for d in range(200 + c.n * 8, 208 + c.n * 8): if Pads.far.has(d): Pads.remoto(d, Vector2.ZERO, 0, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])   # no llega nada: que no siga corriendo solo hasta caerse
		if c.ok and (c.lag > LENTO or c.mudo): c.mal += dt
		else: c.mal = maxf(0.0, c.mal - dt)
## Alguien de la misma casa pregunta a los gritos quién tiene la sala: se le contesta directo.
func _casa() -> void:
	while casa and casa.get_available_packet_count() > 0:
		var q := casa.get_packet().get_string_from_ascii(); if q == "GOMAZO?" and codigo != "": casa.set_dest_address(casa.get_packet_ip(), casa.get_packet_port()); casa.put_packet(("GOMAZO+ %d %s %s" % [VER, codigo, _mi_nombre().uri_encode()]).to_ascii_buffer())
		if q.begins_with("GOMAZO? ") and q.substr(8) in dados: casa.set_dest_address(casa.get_packet_ip(), casa.get_packet_port()); casa.put_packet(("GOMAZO! %s %d" % [q.substr(8), puerta]).to_ascii_buffer())
## Le habla a toda la red de la casa. Algunos aparatos ignoran la dirección general, así que también va a la de cada red.
func _gritar(u: PacketPeerUDP, s: String) -> void:
	var a := [prueba.get("difusion", "255.255.255.255")]
	if not prueba.has("difusion"): for ip in IP.get_local_addresses(): if Codigo.ip_n(ip) > 0 and Codigo.privada(ip) and not ip.begins_with("127."): a.append(ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + ".255")
	for d in a: u.set_dest_address(d, PUERTA_CASA); u.put_packet(s.to_ascii_buffer())
## Con qué nombre ven la sala los que están en la misma casa.
func _mi_nombre() -> String:
	if main: for p in main.roster: if not p.bot and Pads.mine(p.dev): return p.name
	for d in [Pads.last, -1, Pads.DEDO]: var n: String = Game.names.get("kb%d" % d, ""); if n != "": return n
	return ""
## Busca salas en la misma red mientras se está en el menú.
func mirar(dt: float) -> void:
	if rol != NADA: no_mirar(); return
	if radar == null: radar = PacketPeerUDP.new(); radar.set_broadcast_enabled(true); radar.bind(0); radar_t = 0.0; cercanas.clear()
	radar_t -= dt; if radar_t <= 0.0: radar_t = 1.0; _gritar(radar, "GOMAZO?")
	while radar.get_available_packet_count() > 0:
		var q := radar.get_packet().get_string_from_ascii().left(200).split(" "); if q.size() < 3 or q[0] != "GOMAZO+" or Codigo.leer(q[2]).is_empty(): continue
		if cercanas.size() < 6 or cercanas.has(q[2]): cercanas[q[2]] = [Codigo_nick(q[3].uri_decode()) if q.size() > 3 else "", int(q[1]), ms()]
	for k in cercanas.keys(): if ms() - cercanas[k][2] > 4000: cercanas.erase(k)
func no_mirar() -> void: if radar: radar.close(); radar = null; cercanas.clear()
## Ayuda para routers cerrados: se toca la puerta del invitado desde acá para que el router lo deje pasar.
func ayudar(cod: String) -> bool:
	var d := Codigo.leer(cod); if d.is_empty() or enet == null: return false
	perfora.append([d.ip, d.puerta, 60.0, -1]); return true
func _cli(p: ENetPacketPeer) -> Cli:
	for c in clis: if c.peer == p: return c
	return null
func _entro(p: ENetPacketPeer, dato: int) -> void:
	p.set_timeout(16, 4000, 8000); p.throttle_configure(5000, 32, 0)
	if rol == INVITADO: jefe = p; _saludo(); return
	if dato >> 8 != VER: p.peer_disconnect_later(1); return
	if dato & 255 != llave: p.peer_disconnect_later(2); return
	var c := Cli.new(); c.peer = p; clis.append(c)
func _se_fue(p: ENetPacketPeer, dato: int) -> void:
	if rol == INVITADO:
		if p == jefe: jefe = null; _corte(dato)
		return
	var c := _cli(p); if c == null: return
	clis.erase(c); if not c.ok: return
	aviso(Idioma.t("%s se fue de la sala") % _nombre(c)); idos[c.ficha] = c.n; if main: main.se_fueron(range(200 + c.n * 8, 208 + c.n * 8))
	_sin_controles(c); cambio.emit()
func _sin_controles(c: Cli) -> void: for d in range(200 + c.n * 8, 208 + c.n * 8): if Pads.far.has(d): Pads.soltar_remoto(d)
func _nombre(c: Cli) -> String:
	var l := []
	if main: for p in main.roster: if (p.dev if p.dev >= 200 else p.get_meta("ido", -1)) / 8 - 25 == c.n and not p.name in l: l.append(p.name)
	return ", ".join(l) if not l.is_empty() else Idioma.t("Un invitado")
func _llego(p: ENetPacketPeer, d: PackedByteArray) -> void:
	if d.is_empty(): return
	if rol == INVITADO: _oye(d); return
	var c := _cli(p); if c == null: return
	if d[0] == K_BOTONES:
		if c.ok: _botones(c, d)
	elif d.size() < 4000 and d[0] == K_LISTA:
		var v := _des(d); if v.is_empty(): return
		for q in v[1]: if q is Array and not q.is_empty(): _pide(c, q)
func _pide(c: Cli, q: Array) -> void:
	match q[0]:
		"hola":
			if c.ok or q.size() < 2 or not q[1] is Dictionary: return
			c.ficha = str(q[1].get("ficha", "")).left(32)
			for o in clis.duplicate(): if o != c and o.ficha == c.ficha: clis.erase(o); idos[o.ficha] = o.n; _sin_controles(o); if o.peer: o.peer.peer_disconnect_now()   # volvió antes de que se notara el corte
			var vuelve := idos.has(c.ficha); c.n = idos.get(c.ficha, -1); idos.erase(c.ficha)
			if c.n < 0 or clis.any(func(o): return o != c and o.ok and o.n == c.n):
				c.n = 0; while clis.any(func(o): return o != c and o.ok and o.n == c.n) or idos.values().has(c.n): c.n += 1
			if c.n > 25: c.peer.peer_disconnect_later(3); return
			c.ok = true; c.nuevo = true; c.set_meta("vuelve", vuelve); aviso("Volvió alguien a la sala" if vuelve else "¡Entró alguien a la sala!"); Sfx.play("ui_ok"); cambio.emit()
		"disp":
			if not c.ok or q.size() < 3 or not q[1] is int or q[1] < 0 or q[1] > 7 or not q[2] is Dictionary: return
			var o: Dictionary = q[2]; var mp := {}; var pm = o.get("map", {})
			if pm is Dictionary: for a in pm: if a is String and a in Pads.ACTS and pm[a] is Array and pm[a].size() == 2 and pm[a][0] in ["b", "a"] and pm[a][1] is int: mp[a] = [pm[a]]
			var dev: int = 200 + c.n * 8 + q[1]; Pads.far[dev] = {"kind": o.kind if o.get("kind") in ["xbox", "ps", "gen", "key", "touch"] else "xbox", "kb": o.kb if o.get("kb") in [-1, -2] else dev, "map": mp, "nick": Codigo_nick(str(o.get("nick", "")))}
			c.cnt[q[1]] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; if main: main.volvio(dev)
			ev(["lejos", dev, Pads.far[dev]])
		"letra": if c.ok and q.size() > 2 and q[1] is int and q[2] is String and q[2].length() == 1 and main and main.cur == "lobby" and main.screen and main.screen.has_method("letra"): main.screen.letra(200 + c.n * 8 + clampi(q[1], 0, 7), q[2])
		"chau": c.peer.peer_disconnect_later(9)
static func Codigo_nick(s: String) -> String:   # solo letras que el juego sabe dibujar
	var o := ""
	for ch in s.to_upper().left(10): if "ABCDEFGHIJKLMNÑOPQRSTUVWXYZÁÉÍÓÚ0123456789 -._".contains(ch): o += ch
	return o.strip_edges()
func _botones(c: Cli, d: PackedByteArray) -> void:
	if d.size() < 10: return
	var s := d.decode_u16(1); if c.seq >= 0 and (s - c.seq & 0xffff) > 0x8000 or s == c.seq: return   # llegó tarde: ya hay algo más nuevo
	c.seq = s; c.suyo = d.decode_u32(3); c.suyo_en = ms(); c.mudo = false; c.lag = d.decode_u16(7); var i := 10
	for k in d[9]:
		if i + 16 > d.size(): return
		var j := d[i]; var dev := 200 + c.n * 8 + j; if not c.cnt.has(j) or not Pads.far.has(dev): i += 16; continue
		var ve := []; for q in 11: var n: int = d[i + 5 + q]; ve.append(mini(3, n - c.cnt[j][q] & 255)); c.cnt[j][q] = n
		Pads.remoto(dev, Vector2(d.decode_s8(i + 1), d.decode_s8(i + 2)) / 127.0, d.decode_u16(i + 3), ve); i += 16

## Algo que pasó y hay que contarle a todos (efectos, sonidos, carteles).
func ev(c: Array) -> void: if rol == ANFITRION: cola.append(c.map(espejo.enc) if espejo else c)
func hud(f: String, a: Array) -> void:
	if not emite: return
	if main.match_ and espejo.m == main.match_ and espejo.world == main.match_.world: espejo.ver(cola)   # primero el marcador, después el cartel
	ev(["hud", f, a])
func duele(f, p: float) -> void: if emite: ev(["duele", f, p])
func vibra(dev: int, a: float, b: float, s: float) -> void:
	if rol == ANFITRION: for c in clis: if c.ok and c.n == dev / 8 - 25: _manda(c.peer, 0, _emp(ms(), [["vibra", dev % 8, a, b, s]]), true)
func _pant() -> Array:
	match main.cur:
		"lobby": return ["pant", "lobby", {"cfg": Game.cfg, "en": Idioma.en}]
		"match": return ["pant", "match", {"cfg": Game.cfg, "en": Idioma.en, "jug": espejo.jugadores()}]
		"results":
			var js := espejo.jugadores(); for i in js.size(): js[i].stats = Game.players[i].stats
			return ["pant", "results", {"cfg": Game.cfg, "en": Idioma.en, "jug": js, "champ": Game.players.find(main.champ)}]
	return ["pant", "sala", {"cfg": Game.cfg, "en": Idioma.en}]
## La hora de la sala avanza con la física y no con el reloj: así el movimiento les llega parejo aunque acá los cuadros salgan disparejos.
var tk := 0; var tk_e := 0; var hs := 0.0; var env_en := 0; var ht_e := 0
func _tic() -> void:
	tk += 1; var n := float(ms()); hs += 1000.0 / Engine.physics_ticks_per_second / maxf(Engine.time_scale, .05); hs += clampf((n - hs) * .05, -2.0, 2.0)
	if hs > n + 12.0 or hs < n - 60.0: hs = n
func _enviar() -> void:
	var now := ms(); emite = hay() and main != null and main.cur in ["match", "lobby", "results"]
	if not hay(): cola.clear(); cur_e = ""; return
	ritmo = 1000.0 / 60.0 if clis.size() <= 3 else 1000.0 / 30.0
	if tk - tk_e < (1 if clis.size() <= 3 else 2) and now - env_en < ritmo + 6.0: return
	var real := (now - env_en) / 1000.0; env_en = now; if tk > tk_e: now = int(hs)
	now = maxi(now, ht_e + 1); ht_e = now; tk_e = tk
	var c := cola; cola = []
	if main.cur != cur_e: cur_e = main.cur; lob_e = null; c.append(_pant())
	if main.cur == "lobby" and main.screen and main.screen.has_method("foto"): var l = main.screen.foto(); if l != lob_e: lob_e = l; c.append(["lob", l])
	if get_tree().paused != pausa_e: pausa_e = get_tree().paused; c.append(["pausa", pausa_e])
	var m: MatchScene = main.match_ if main.cur == "match" else null; var mov := []
	if m and is_instance_valid(m) and m.world:
		var ep := espejo.epoca; mov = espejo.mirar(m, clampf(real, .001, .1), c)
		if espejo.epoca != ep: c.append_array(espejo.completo())
	if not c.is_empty(): var d := _emp(now, c); for q in clis: if q.ok and not q.nuevo: _manda(q.peer, 0, d, true)
	for q in clis:
		if not q.ok or not q.nuevo: continue
		q.nuevo = false; var f := [["bien", q.n, Pads.far], _pant(), ["pausa", pausa_e]]
		if main.cur == "lobby" and lob_e != null: f.append(["lob", lob_e])
		if m and espejo.m == m and espejo.world == m.world: f.append_array(espejo.completo())
		_manda(q.peer, 0, _emp(now, f), true)
	if m and is_instance_valid(m) and m.world: _cuadro(m, mov, now)
	elif now - pulso_en > 90: pulso_en = now; var b := PackedByteArray([K_PULSO, 0, 0, 0, 0, 0, 0, 0, 0, 0]); b.encode_u32(2, now); _a_todos(b, now)
func _a_todos(d: PackedByteArray, now: int) -> void:   # a cada uno le vuelve su propia hora: así mide su retraso
	for q in clis: if q.ok: d.encode_u32(6, q.suyo + now - q.suyo_en if q.suyo_en > 0 else 0); _manda(q.peer, 1, d, false)
func _cuadro(m: MatchScene, mov: Array, now: int) -> void:
	var b := StreamPeerBuffer.new(); b.put_u8(K_CUADRO); b.put_u8(espejo.epoca); b.put_u32(now); b.put_u32(0); b.put_u8(clampi(int(Engine.time_scale * 200.0), 0, 255) if not get_tree().paused else 0)
	var c := m.camr; var q := c.global_basis.get_rotation_quaternion(); var p := c.global_position; b.put_float(p.x); b.put_float(p.y); b.put_float(p.z); for k in [q.x, q.y, q.z, q.w]: b.put_16(roundi(k * 32767))
	b.put_half(c.fov); b.put_half(c.h_offset); b.put_half(m.trauma); var fo: Array = m.focos() if m.state in ["intro", "pelea", "fin"] else []; b.put_u8(fo.size()); for v in fo: for j in 3: b.put_half(v[j])
	var fs := m.fighters.filter(func(f): return is_instance_valid(f) and f.alive and not f.b.is_empty() and espejo.fids.has(f)); b.put_u8(fs.size())
	for f in fs: Marco.poner(b, espejo.fids[f], f)
	var i := 0
	while true:
		var n := mini(mov.size() - i, maxi(0, (1180 - b.get_position()) / 27)); b.put_u8(n)
		for k in n: Marco.poner_nodo(b, mov[i][0], mov[i][1], mov[i][2]); i += 1
		_a_todos(b.data_array, now)
		if i >= mov.size(): return
		b = StreamPeerBuffer.new(); b.put_u8(K_MAS); b.put_u8(espejo.epoca); b.put_u32(now); b.put_u32(0)

# ================================================================ el invitado
func entrar(cod: String) -> bool:
	var d := Codigo.leer(cod); if d.is_empty(): error = "Ese código no es válido: revísalo letra por letra"; cambio.emit(); return false
	salir(false); no_mirar(); mando = false; rol = INVITADO; cfg0 = Game.cfg; Game.cfg = Game.cfg.duplicate(); destino = d; llave = d.llave; codigo = Codigo.limpio(cod); intentos = 0; resp = ""; _buscar(); return true
func _buscar() -> void:
	udp = PacketPeerUDP.new(); puerta = 0
	for i in 30: var p := 26000 + randi() % 20000; if udp.bind(p) == OK: puerta = p; break
	_stun_ya(); casa = PacketPeerUDP.new(); casa.set_broadcast_enabled(true); casa.bind(0); _est("buscando")
func _llamar() -> void:
	reintento = 3.0 if intentos < 3 else 4.0; intentos += 1
	if usada:   # el intento anterior no sirvió: se empieza de cero
		for q in enet.get_peers(): q.reset()
		enet.destroy(); enet = ENetConnection.new(); if enet.create_host_bound("*", puerta, 2, 3) != OK: enet.create_host(2, 3)
		enet.compress(ENetConnection.COMPRESS_RANGE_CODER)
	usada = true
	jefe = enet.connect_to_host(destino.ip, destino.puerta, 3, VER << 8 | llave); if jefe: jefe.set_timeout(16, 3000, 6000)
func _saludo() -> void: _manda(jefe, 0, _emp(0, [["hola", {"ficha": ficha}]]), true); for k in disp: _presenta(k)
func _corte(dato: int) -> void:
	if estado == "dentro" and dato == 0: _est("cortada"); perdido = 0.0; reintento = 0.0; return
	if estado == "entrando" and dato == 0: return   # todavía se está intentando
	if estado in ["dentro", "entrando", "cortada"]:
		var tx: String = {1: "Tienen versiones distintas del juego: descarguen la misma", 2: "Ese código ya no sirve: pide uno nuevo", 3: "La sala está llena"}.get(dato, "Se cerró la sala"); salir(main != null and main.cur != "online"); _est("fallo", tx); aviso(tx, 6.0)
func _inv(dt: float) -> void:
	if estado == "buscando":
		_stun_paso(dt); if int(fase_t * 6.0) != int((fase_t - dt) * 6.0): if prueba.get("en_casa", true): _gritar(casa, "GOMAZO? %s" % codigo)
		var cerca := false
		while casa.get_available_packet_count() > 0:
			var q := casa.get_packet().get_string_from_ascii().split(" "); if q.size() == 3 and q[0] == "GOMAZO!" and q[1] == codigo: destino = {"ip": casa.get_packet_ip(), "puerta": int(q[2])}; cerca = true
		if cerca or fase_t > .7 and stun_r.size() >= stun_ip.size() or fase_t > 1.6:
			_stun_fin(); udp.close(); udp = null; casa.close(); casa = null; enet = ENetConnection.new()
			if enet.create_host_bound("*", puerta, 2, 3) != OK and enet.create_host(2, 3) != OK: salir(false); _est("fallo", "No se pudo abrir la conexión"); return
			enet.compress(ENetConnection.COMPRESS_RANGE_CODER); resp = Codigo.hacer(ip_fuera, puerta_fuera, 0) if ip_fuera != "" and not cerca else ""; usada = false; _est("entrando"); _llamar()
		return
	if enet == null: return
	_sondeo(); if enet == null: return
	if estado == "entrando" or estado == "cortada":
		if jefe == null or jefe.get_state() != ENetPacketPeer.STATE_CONNECTED:
			reintento -= dt; if reintento <= 0.0: _llamar()
			if estado == "cortada":
				perdido += dt; if perdido > 25.0: salir(true); aviso("Se perdió la conexión con la sala", 6.0); return
			elif fase_t > 180.0: salir(false); _est("fallo", "No se pudo entrar. Prueben que la sala la cree la otra persona"); return
	_reloj(dt); _cobrar(); _dibuja(); _mandar_botones()

## A qué hora de la otra PC corresponde lo que se está viendo. Se deja un margen chico para que los atrasos sueltos no se noten.
func _reloj(dt: float) -> void:
	var now := ms(); while difs.size() > 8 and now - difs[0][0] > 2500: difs.pop_front()
	if difs.is_empty(): return
	var l := difs.map(func(q): return q[1]); l.sort(); piso = l[0]; var jit: float = l[int((l.size() - 1) * .92)] - piso; var meta := clampf(jit + 6.0 + maxf(0.0, ritmo_v - 20.0) * .6, 10.0, 260.0)   # lo poco que falte se adivina (ver MatchRed.pintar)
	freno = lerpf(freno, meta, 1.0 - exp(-dt * (4.0 if meta > freno else .8))); var o := now - piso - freno
	T = maxf(T + dt * 200.0, o) if absf(o - T) < 400.0 and o < T else o
	if not cuadros.is_empty():
		var q = null; for c in cuadros: if c.t <= T or q == null: q = c
		if q.eco > 0: lag = lerpf(lag, now - (q.eco + (T - q.t)), 1.0 - exp(-dt * 3.0)) if lag > 0.0 else now - (q.eco + (T - q.t))
var ritmo_v := 17.0; var ult_c := 0
func _marca(ht: int) -> void:
	difs.append([ms(), float(ms() - ht)]); if ht > ult_c: ritmo_v = lerpf(ritmo_v, clampf(ht - ult_c, 10, 100), .05); ult_c = ht
var oido := 0
## Segundos sin que llegue nada de la sala.
func silencio() -> float: return (ms() - oido) / 1000.0 if rol == INVITADO and estado == "dentro" and oido > 0 else 0.0
func _oye(d: PackedByteArray) -> void:
	oido = ms()
	match d[0]:
		K_LISTA, K_LISTA_Z: var v := _des(d); if not v.is_empty(): lista.append(v); if estado != "dentro": _est("dentro"); perdido = 0.0; intentos = 0
		K_PULSO: if d.size() >= 10: _marca(d.decode_u32(2)); _guarda({"t": d.decode_u32(2), "eco": d.decode_u32(6), "ep": -1, "f": {}})
		K_CUADRO, K_MAS:
			if d.size() < 11: return
			var b := StreamPeerBuffer.new(); b.data_array = d; b.get_u8(); var ep := b.get_u8(); var ht := b.get_u32(); var eco := b.get_u32(); var q := {"t": ht, "eco": eco, "ep": ep, "f": {}, "n": []}
			if d[0] == K_CUADRO:
				_marca(ht); q.ts = b.get_u8() / 200.0; q.cp = Vector3(b.get_float(), b.get_float(), b.get_float()); q.cq = Quaternion(b.get_16() / 32767.0, b.get_16() / 32767.0, b.get_16() / 32767.0, b.get_16() / 32767.0).normalized(); q.fov = b.get_half(); q.ho = b.get_half(); q.tr = b.get_half(); q.fo = []; for i in b.get_u8(): q.fo.append(Vector3(b.get_half(), b.get_half(), b.get_half()))
				for i in b.get_u8(): var f := Marco.sacar(b); q.f[f.id] = f
			for i in b.get_u8(): q.n.append(Marco.sacar_nodo(b))
			if d[0] == K_CUADRO: _guarda(q)
			if main and main.match_ is MatchRed: main.match_.mueve(ep, ht, q.n)
			elif d[0] == K_CUADRO: pass
func _guarda(q: Dictionary) -> void:
	var i := cuadros.size(); while i > 0 and cuadros[i - 1].t > q.t: i -= 1
	cuadros.insert(i, q); while cuadros.size() > 2 and cuadros[1].t < T - 100.0 or cuadros.size() > 120: cuadros.pop_front()
## Hace lo que mandó la otra PC, en orden y a su hora.
func _cobrar() -> void:
	while not lista.is_empty():
		var v: Array = lista[0]
		if v[0] > T and v[0] < T + 3000.0: return
		while not v[1].is_empty():
			if espera != "":
				if main.cur == espera and main.wt < 0.0 or main.cur == espera and main.wdone: espera = ""
				else: return
			_orden(v[1].pop_front(), T - v[0]); if rol != INVITADO: return
		lista.pop_front()
func _orden(q: Array, tarde: float) -> void:
	var m = main.match_ if main and main.match_ is MatchRed else null
	match q[0]:
		"bien": yo = q[1]; for d in q[2]: if d / 8 - 25 != yo: Pads.far[d] = q[2][d]
		"lejos": if q[1] / 8 - 25 != yo: Pads.far[q[1]] = q[2]
		"pant":
			Game.cfg = q[2].cfg; anf_en = q[2].en; if q[2].has("jug"): _jugadores(q[2].jug)
			if q[1] == "results": main.champ = Game.players[maxi(0, q[2].champ)]
			if q[1] == "sala" and main.cur == "sala": return
			espera = q[1]; main.busy = false; main.go(q[1])
		"lob": if main.screen and main.screen.has_method("poner"): main.screen.poner(q[1])
		"pausa": pausado = q[1]
		"vibra": for d in disp: if disp[d] == q[1]: Pads.rumble(d, q[2], q[3], q[4])
		"son": if tarde < 400.0: Sfx.play(q[1], null, q[2], q[3], q[4])
		"mus": Sfx.song(q[1], q[2])
		"jug": _jugadores(q[1])
		_: if m: m.orden(q, tarde)
## Los números de control que son míos se ven como los míos.
const DEL_JEFE := 448   # los controles de la PC de la sala, vistos desde otra
func a_mio(d: int) -> int:
	if d < 200 and d > -9: return DEL_JEFE + clampi(d + 3, 0, 31)
	if d < 200 or d / 8 - 25 != yo: return d
	for k in disp: if disp[k] == d % 8: return k
	return d
func _jugadores(l: Array) -> void:
	for i in l.size():
		if i >= Game.players.size(): Game.players.append(Game.PlayerData.new())
		var p = Game.players[i]; var d: Dictionary = l[i]; if p.stats.is_empty(): p.reset_stats()
		for k in ["name", "chr", "team", "bot", "score", "kth", "sup", "guest", "slot"]: p.set(k, d[k])
		p.name = traduce(p.name); p.dev = a_mio(d.dev); if d.has("stats"): p.stats = d.stats
		if p.ctrl == null: p.ctrl = Pads.Ctrl.new()
	Game.players.resize(l.size())
## Texto que vino ya traducido al idioma de la otra PC.
func traduce(s: String) -> String:
	if anf_en == Idioma.en: return s
	if not anf_en: return Idioma.t(s)
	for k in TextosEN.T: if TextosEN.T[k] == s: return k
	return s
func _dibuja() -> void: if main and main.match_ is MatchRed: main.match_.pintar(T, cuadros)
## ¿Estos botones van a la otra PC, o los usa un menú de esta?
func _pasa(dev: int, a: String) -> bool:
	if estado != "dentro" or main == null or not main.over.is_empty() or a == "select": return false
	if main.cur == "lobby": return main.screen != null and (a != "start" or dev >= 0 or dev == Pads.DEDO) and (a != "head" or main.screen.slot_of(dev) != null)
	if main.cur == "match": return a != "start" or main.match_ is MatchRed and (main.match_.state in ["info", "arma"] or main.match_.stage != null)
	return false
func _pulso(dev: int, a: String) -> void:
	if rol != INVITADO or not Pads.mine(dev) or not _pasa(dev, a): return
	if not disp.has(dev):
		if disp.size() >= 8: return
		var k := 0; while disp.values().has(k): k += 1
		disp[dev] = k; cnt[dev] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; _presenta(dev)
	if main.match_ is MatchRed: main.match_.anticipa(dev, a)
	var i := Pads.TODAS.find(a); cnt[dev][i] = cnt[dev][i] + 1 & 255
## Un toque de botón que no salió de un botón (ESC en la sala de personajes vale como VOLVER).
func letra(dev: int, ch: String) -> void: if disp.has(dev): _manda(jefe, 0, _emp(0, [["letra", disp[dev], ch]]), true)
func toca(dev: int, a: String) -> void: if disp.has(dev): var i := Pads.TODAS.find(a); cnt[dev][i] = cnt[dev][i] + 1 & 255
func _presenta(dev: int) -> void:
	cnt[dev] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; var mp := {}; if dev >= 0 and Pads.custom.has(Pads.guid(dev)): var o: Dictionary = Pads.map_of(dev); for a in Pads.ACTS: if o.has(a) and not o[a].is_empty(): mp[a] = [o[a][0][0], int(o[a][0][1])]
	_manda(jefe, 0, _emp(0, [["disp", disp[dev], {"kind": Pads.kind(dev), "kb": dev if dev < 0 else 0, "map": mp, "nick": Game.names.get("kb%d" % dev if dev < 0 else "%s_%d" % [Pads.guid(dev), dev], "")}]]), true)
var bot_en := 0
func _mandar_botones() -> void:
	if estado != "dentro" or ms() - bot_en < 14: return
	bot_en = ms(); seq = seq + 1 & 0xffff; var b := StreamPeerBuffer.new(); b.put_u8(K_BOTONES); b.put_u16(seq); b.put_u32(ms()); b.put_u16(clampi(int(lag), 0, 9999)); b.put_u8(disp.size())
	for d in disp:
		var c := Pads.get_ctrl(d); var libre := _pasa(d, "jump"); var h := 0; if libre: for i in 11: if c.on(Pads.TODAS[i]): h |= 1 << i
		b.put_u8(disp[d]); b.put_8(roundi(c.move.x * 127.0) if libre else 0); b.put_8(roundi(c.move.y * 127.0) if libre else 0); b.put_u16(h); for n in cnt[d]: b.put_u8(n)
	_manda(jefe, 1, b.data_array, false)

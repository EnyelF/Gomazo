class_name Codigo
## Código de sala: la dirección de quien la crea, una llave y un control de errores, en letras que no se confunden (sin I, L, O ni U).
## 10 letras si se usa una de las 16 puertas de siempre; 12 si el router eligió otra.
const ABC := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const PUERTA := 24816        # primera de las 16 puertas del juego
const MEZCLA := 0x5A3C96E1   # para que no se lea la dirección a simple vista (no es una protección)

static func ip_n(ip: String) -> int:
	var q := ip.split("."); if q.size() != 4: return -1
	var n := 0
	for s in q:
		if not s.is_valid_int() or int(s) < 0 or int(s) > 255: return -1
		n = n * 256 + int(s)
	return n
static func ip_t(n: int) -> String: return "%d.%d.%d.%d" % [n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255]
static func _suma(v: int, k: int) -> int:   # 5 bits de control
	var h := 7 + k
	while v > 0: h = (h * 31 + (v & 31)) % 8191; v >>= 5
	return h % 31
## llave: 0..127, evita que entre alguien que encontró la dirección sin tener el código.
static func hacer(ip: String, puerta: int, llave: int) -> String:
	var n := ip_n(ip); if n < 0: return ""
	llave &= 127
	n = n ^ MEZCLA ^ (llave * 0x00810204 & 0xffffffff); var v: int; var k: int
	if puerta >= PUERTA and puerta < PUERTA + 16: v = (n << 13) | ((puerta - PUERTA) << 9) | llave; k = 10
	else: v = (n << 23) | ((puerta & 0xffff) << 7) | llave; k = 12
	v = (v << 5) | _suma(v, k); var s := ""
	for i in k: s = ABC[v & 31] + s; v >>= 5
	return s
## Lo que escribió alguien, sin guiones ni espacios y con las letras parecidas corregidas.
static func limpio(s: String) -> String:
	var o := ""
	for c in s.to_upper(): var q: String = {"O": "0", "I": "1", "L": "1", "U": "V"}.get(c, c); if ABC.contains(q): o += q
	return o
static func bonito(s: String) -> String: return s if s.length() < 6 else ("%s-%s" % [s.left(5), s.substr(5)] if s.length() <= 10 else "%s-%s-%s" % [s.left(4), s.substr(4, 4), s.substr(8)])
## {"ip", "puerta", "llave"} o vacío si el código está mal copiado.
static func leer(s: String) -> Dictionary:
	s = limpio(s); if s.length() != 10 and s.length() != 12: return {}
	var v := 0
	for c in s: v = (v << 5) | ABC.find(c)
	var k := v & 31; v >>= 5
	if v < 0 or _suma(v, s.length()) != k: return {}
	var ll: int; var p: int; var n: int
	if s.length() == 10: ll = v & 127; p = PUERTA + (v >> 9 & 15); n = v >> 13
	else: ll = v & 127; p = v >> 7 & 0xffff; n = v >> 23
	if p == 0: return {}
	return {"ip": ip_t(n ^ MEZCLA ^ (ll * 0x00810204 & 0xffffffff)), "puerta": p, "llave": ll}
## Direcciones que no se ven desde internet (la casa, o el proveedor que comparte una entre varios clientes).
static func privada(ip: String) -> bool:
	var n := ip_n(ip); if n < 0: return true
	for r in [["10.0.0.0", 8], ["172.16.0.0", 12], ["192.168.0.0", 16], ["100.64.0.0", 10], ["127.0.0.0", 8], ["169.254.0.0", 16], ["0.0.0.0", 8]]: if n >> (32 - r[1]) == ip_n(r[0]) >> (32 - r[1]): return true
	return false

extends Screen
## Lo que ve un invitado mientras la otra PC elige las reglas.
const TIPS := ["Mantén AGARRAR contra una pared y camina hacia ella para trepar.", "Un rival noqueado se levanta enseguida: aprovecha para cargarlo.", "Si te noquean, marca la combinación que aparece sobre tu cabeza.", "Una patada en el aire pega más fuerte que un puño.", "Los eliminados vuelven como fantasmas y tiran tomates."]
func back() -> void: main.open(main.make("pause"))
func click(_i) -> void: Tactil.cambiar()
func act(_d: int, a: String) -> void: if a in ["head", "start"]: back()
func paint() -> void:
	Kit.stripes(self, size, Color("#1f6f5c"), Color("#257a66"), t); title("¡YA ESTÁS EN LA SALA!"); Kit.text(self, Kit.big(), Vector2(960, 330), Idioma.t("SE ESTÁN ELIGIENDO LAS REGLAS") + ".".repeat(int(t * 3) % 4), 46, Kit.YEL, 14)
	var k := Game.CHARS.keys()
	for i in 6: var x := 960.0 + (i - 2.5) * 210.0; draw_texture_rect(Portraits.tex[k[(i + int(t / 6.0)) % k.size()]], Rect2(x - 90, 430 - absf(sin(t * 4.0 + i * .7)) * 46.0, 180, 180), false)
	var tip: String = TIPS[int(t / 5.0) % TIPS.size()]; var r := Rect2(360, 700, 1200, 130); Kit.rrect(self, r, Color(Kit.INK, .6), 28); Instrucciones.para(self, Kit.ui(), r.get_center(), tip, 34, 1100, Kit.CREAM, 0, 1.15, 0, true)
	if Pads.tactil:
		var b := Rect2(560, 980, 800, 76); Kit.rrect(self, b, Kit.PURP if not Red.mando else Kit.MINT.darkened(.15), 34, 5, Kit.INK, 5); hot.append([b, "mando"]); Kit.text(self, Kit.big(), b.get_center(), "SOLO COMO CONTROL: SÍ" if Red.mando else "SOLO COMO CONTROL: NO", 27, Kit.CREAM, 9)
	if Red.lag > 0.0: Kit.text(self, Kit.ui(), Vector2(960, 900), Idioma.t("Retraso: %d ms") % int(Red.lag), 34, RedHud.color(Red.lag), 10); Kit.text(self, Kit.ui(), Vector2(960, 948), RedHud.dice(Red.lag), 28, Kit.CREAM, 8)

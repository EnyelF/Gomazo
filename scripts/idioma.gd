class_name Idioma
## Español (el idioma de los textos del código) e inglés. Kit.text, Fx.word y los avisos traducen solos;
## las frases armadas con datos se traducen antes de completarlas: Idioma.t("¡GANA %s!") % nombre.
static var en := false
static func t(s: String) -> String: return TextosEN.T.get(s, s) if en else s
## "es" o "en". Con "" decide el idioma del sistema: español si está en español, inglés en cualquier otro caso.
## Corriendo desde el proyecto (pruebas y videos) arranca en español, salvo que GOMAZO_IDIOMA diga otra cosa.
static func usar(l: String) -> void:
	if l == "": l = OS.get_environment("GOMAZO_IDIOMA")
	if l == "": l = "es" if OS.has_feature("editor") or OS.get_locale_language() == "es" else "en"
	en = l == "en"
## Imagen con letras pintadas: usa la versión en inglés si existe. ruta sin extensión.
static func img(ruta: String, ext: String) -> String: var p := "%s_en.%s" % [ruta, ext]; return p if en and ResourceLoader.exists(p) else "%s.%s" % [ruta, ext]
## Si es el nombre de fábrica de un personaje, en cualquiera de los dos idiomas, lo devuelve en el actual.
static func nombre(n: String, chr_: String) -> String: var d: String = Game.CHARS[chr_].name; return t(d) if n in [d, TextosEN.T.get(d, d)] else n

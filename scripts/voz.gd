class_name Voz
extends RefCounted
## Voz de los diálogos con el sintetizador del teléfono (TTS de Android).
## Cada personaje que habla ("Nombre: frase") recibe un tono distinto; la narración usa otra voz.

static var activa := true
static var _voces: Array = []
static var _listo := false


static func _preparar() -> void:
	if _listo:
		return
	_listo = true
	var v: PackedStringArray = DisplayServer.tts_get_voices_for_language("es")
	for x in v:
		_voces.append(str(x))


static func parar() -> void:
	DisplayServer.tts_stop()


static func alternar() -> bool:
	activa = not activa
	if not activa:
		parar()
	return activa


## Dice un texto con la voz de "quien". Se encola detrás de lo que ya suena.
## Los textos largos se parten en frases para que se lean completos.
static func decir(texto: String, quien: String = "narrador") -> void:
	if not activa:
		return
	_preparar()
	var h: int = absi(quien.hash())
	var voz := ""
	if _voces.size() > 0:
		if quien == "narrador":
			voz = str(_voces[0])
		else:
			voz = str(_voces[h % _voces.size()])
	var tono := 0.85
	var vel := 0.95
	if quien != "narrador":
		tono = 0.7 + float(h % 75) / 100.0
		vel = 1.05
	var t: String = texto.replace("•", "").replace("\n", ". ").replace("  ", " ").strip_edges()
	var trozo := ""
	for frase in t.split(". "):
		var f: String = str(frase).strip_edges()
		if f == "":
			continue
		if trozo.length() + f.length() > 260 and trozo != "":
			DisplayServer.tts_speak(trozo, voz, 90, tono, vel, 0, false)
			trozo = ""
		trozo += f + ". "
	if trozo.strip_edges().length() > 1:
		DisplayServer.tts_speak(trozo, voz, 90, tono, vel, 0, false)


## Grito de combate: solo suena si no hay otra voz hablando (para no acumular).
static func grito(texto: String, quien: String, prioridad: bool = false) -> void:
	if not activa:
		return
	if DisplayServer.tts_is_speaking():
		if not prioridad:
			return
		DisplayServer.tts_stop()
	decir(texto, quien)


## Una línea: si empieza con "Nombre: frase" habla el personaje, si no, el narrador.
static func linea(l: String) -> void:
	var rx := RegEx.new()
	rx.compile("^[•\\s\\d\\)]*([A-ZÁÉÍÓÚÑ][A-Za-zÁÉÍÓÚÑáéíóúñ' ]{1,24}): (.+)$")
	var m: RegExMatch = rx.search(l.strip_edges())
	if m != null:
		decir(m.get_string(2), m.get_string(1))
	else:
		decir(l)


## Lee un texto largo línea por línea.
static func leer(cuerpo: String) -> void:
	if not activa:
		return
	parar()
	var total := 0
	for l in cuerpo.split("\n"):
		var s: String = str(l).strip_edges()
		if s.length() < 2:
			continue
		linea(s)
		total += s.length()
		if total > 3000:
			break

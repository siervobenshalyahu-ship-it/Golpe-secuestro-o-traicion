class_name GameUI
extends CanvasLayer
## Pantallas de historia: texto + opciones. Se usa con: var i: int = await ui.ask(...)

signal picked(index: int)

var root: Control
var voz_btn: Button


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	# Botón de voz siempre visible (arriba a la derecha)
	voz_btn = Button.new()
	voz_btn.text = "Voz: sí"
	voz_btn.add_theme_font_size_override("font_size", 20)
	voz_btn.anchor_left = 1.0
	voz_btn.anchor_right = 1.0
	voz_btn.offset_left = -170.0
	voz_btn.offset_right = -16.0
	voz_btn.offset_top = 62.0
	voz_btn.offset_bottom = 108.0
	voz_btn.pressed.connect(func():
		voz_btn.text = "Voz: sí" if Voz.alternar() else "Voz: no"
	)
	add_child(voz_btn)


const INTRO_VIDEO := "res://assets/video/introduccion.ogv"


## Video de introducción (pantalla completa, con botón para saltarlo).
func intro_video() -> void:
	var st := load(INTRO_VIDEO) as VideoStream
	if st == null:
		return
	Voz.parar()
	for c in root.get_children():
		c.queue_free()
	root.visible = true
	var fondo := ColorRect.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0, 0, 0, 1)
	root.add_child(fondo)
	var marco := AspectRatioContainer.new()
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.ratio = 540.0 / 964.0
	marco.stretch_mode = AspectRatioContainer.STRETCH_FIT
	root.add_child(marco)
	var vp := VideoStreamPlayer.new()
	vp.stream = st
	vp.expand = true
	vp.volume_db = 0.0
	marco.add_child(vp)
	var saltar := Button.new()
	saltar.text = "Saltar introducción"
	saltar.add_theme_font_size_override("font_size", 26)
	saltar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	saltar.offset_left = -330.0
	saltar.offset_right = -20.0
	saltar.offset_top = 20.0
	saltar.offset_bottom = 80.0
	root.add_child(saltar)
	var estado := {"fin": false}
	vp.finished.connect(func(): estado["fin"] = true)
	saltar.pressed.connect(func(): estado["fin"] = true)
	vp.play()
	while not estado["fin"]:
		await get_tree().process_frame
	vp.stop()
	for c in root.get_children():
		c.queue_free()


func ask(title: String, body: String, options: Array, style: String = "normal") -> int:
	for c in root.get_children():
		c.queue_free()
	root.visible = true
	var black: bool = style == "black"

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 1.0) if black else Color(0.02, 0.03, 0.05, 0.6)
	root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1000, 480) if black else Vector2(980, 650)
	var sb := StyleBoxFlat.new()
	if black:
		sb.bg_color = Color(0, 0, 0, 0)
	else:
		sb.bg_color = Color(0.06, 0.07, 0.09, 0.95)
		sb.border_color = Color(1.0, 0.7, 0.2)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var tl := Label.new()
	tl.text = title
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.add_theme_font_size_override("font_size", 54 if black else 36)
	tl.add_theme_color_override("font_color", Color(1.0, 0.75, 0.2))
	if black:
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tl)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	var bl := Label.new()
	bl.text = body
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bl.add_theme_font_size_override("font_size", 30 if black else 24)
	bl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.94))
	if black:
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc.add_child(bl)

	Voz.leer(title + "\n" + body)
	var btns: Array = []
	for i in options.size():
		var b := Button.new()
		var label: String = str(options[i])
		b.text = label
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 80 if label.length() > 52 else 62)
		b.add_theme_font_size_override("font_size", 24)
		var idx: int = i
		b.pressed.connect(func():
			for x in btns:
				x.disabled = true
			picked.emit(idx)
		)
		vb.add_child(b)
		btns.append(b)

	if black:
		# Sello del creador en la pantalla de inicio
		var sello := TextureRect.new()
		sello.texture = load("res://assets/marca_benshalyahu.png")
		sello.custom_minimum_size = Vector2(96, 96)
		sello.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sello.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sello.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(sello)
		var firma := Label.new()
		firma.text = "BENSHALYAHU · El hebreo de Venezuela"
		firma.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		firma.add_theme_font_size_override("font_size", 22)
		firma.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
		vb.add_child(firma)

	var result: int = await picked
	Voz.parar()
	root.visible = false
	return result


## Acerca de: sello del autor, descripción y huella digital oficial de la app.
func acerca_de() -> void:
	for c in root.get_children():
		c.queue_free()
	root.visible = true
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 1.0)
	root.add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)
	var ancho: float = root.get_viewport_rect().size.x * 0.8
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(ancho, 0)
	vb.position = Vector2((root.get_viewport_rect().size.x - ancho) * 0.5, 0)
	vb.add_theme_constant_override("separation", 18)
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", int((root.get_viewport_rect().size.x - ancho) * 0.5))
	margen.add_theme_constant_override("margin_right", int((root.get_viewport_rect().size.x - ancho) * 0.5))
	margen.add_theme_constant_override("margin_top", 30)
	margen.add_theme_constant_override("margin_bottom", 40)
	margen.add_child(vb)
	sc.add_child(margen)
	var sello := TextureRect.new()
	sello.texture = load("res://assets/marca_benshalyahu.png")
	sello.custom_minimum_size = Vector2(ancho, 320)
	sello.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sello.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(sello)
	var huella: String = Huella.SHA256
	if huella == "":
		huella = "Solo aparece en la versión oficial firmada."
	var filas := [
		["t", "ACERCA DE"],
		["g", "GOLPE, SECUESTRO O TRAICIÓN"],
		["m", "Obra de ficción inspirada en hechos reales. Los personajes y diálogos son inventados."],
		["h", "AUTOR"],
		["n", "BENSHALYAHU · El hebreo de Venezuela"],
		["m", "Idea, guion y dirección."],
		["h", "SELLO OFICIAL"],
		["m", "El sello de arriba identifica las obras originales de Benshalyahu."],
		["h", "HUELLA DIGITAL OFICIAL"],
		["m", "Huella SHA-256 del certificado con que se firma esta app. Si la que ves en tu teléfono no coincide con la publicada en la página de Chamos, esa copia no es la oficial."],
		["f", huella],
		["m", "Se descarga solo desde la página de Chamos."],
		["h", "MAPA DE CARACAS"],
		["m", "Datos del mapa © colaboradores de OpenStreetMap (ODbL). Elevación: Copernicus DEM GLO-30 (© DLR e.V. y Airbus). Modelo hecho con TerraPrinter (terraprinter.com)."],
	]
	for fl in filas:
		var l := Label.new()
		l.text = str(fl[1])
		l.custom_minimum_size = Vector2(ancho, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY if fl[0] == "f" else TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		match str(fl[0]):
			"t":
				l.add_theme_font_size_override("font_size", 46)
				l.add_theme_color_override("font_color", Color(0.83, 0.69, 0.22))
			"g":
				l.add_theme_font_size_override("font_size", 34)
				l.add_theme_color_override("font_color", Color(1, 1, 1))
			"h":
				l.add_theme_font_size_override("font_size", 28)
				l.add_theme_color_override("font_color", Color(0.83, 0.69, 0.22))
			"f":
				l.add_theme_font_size_override("font_size", 22)
				l.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
			_:
				l.add_theme_font_size_override("font_size", 26)
				l.add_theme_color_override("font_color", Color(0.86, 0.86, 0.9))
		vb.add_child(l)
	var b := Button.new()
	b.text = "Volver"
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(0, 70)
	b.pressed.connect(func(): picked.emit(0))
	vb.add_child(b)
	await picked
	root.visible = false


## Créditos de cine: suben y suben sin acabarse. "Saltar" los cierra.
const CREDITOS := [
	["t", "GOLPE, SECUESTRO O TRAICIÓN"],
	["s", ""],
	["m", "Obra de ficción inspirada en hechos reales"],
	["s", ""],
	["m", "Un juego de"],
	["img", ""],
	["g", "BENSHALYAHU"],
	["m", "el hebreo de Venezuela"],
	["s", ""],
	["h", "IDEA, GUION Y DIRECCIÓN"],
	["n", "Benshalyahu, el hebreo de Venezuela"],
	["s", ""],
	["h", "REPARTO"],
	["n", "Los que mandan"],
	["n", "Los que obedecen"],
	["n", "Los que cambian de bando a medianoche"],
	["n", "Los que dijeron «yo no sabía nada»"],
	["s", ""],
	["h", "DECISIONES"],
	["n", "Todas las que tomaste"],
	["n", "Y las que dejaste de tomar"],
	["s", ""],
	["h", "AGRADECIMIENTOS ESPECIALES"],
	["n", "A quienes jugaron hasta el final"],
	["n", "A quienes lo jugaron otra vez para ver qué pasaba"],
	["n", "A todos los que esperan un país mejor"],
	["s", ""],
	["m", "Hecho en Venezuela."],
	["s", ""],
	["g", "GRACIAS POR JUGAR"],
	["s", ""],
	["m", "Y cuando creas que se acabaron los créditos…"],
	["m", "empiezan otra vez."],
	["s", ""],
	["s", ""],
]


func _bloque_creditos(vb: VBoxContainer, ancho: float) -> void:
	for l in CREDITOS:
		var tipo: String = l[0]
		if tipo == "s":
			var e := Control.new()
			e.custom_minimum_size = Vector2(0, 90)
			vb.add_child(e)
		elif tipo == "img":
			var m := TextureRect.new()
			m.texture = load("res://assets/marca_benshalyahu.png")
			m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			m.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			m.custom_minimum_size = Vector2(ancho, 260)
			vb.add_child(m)
		else:
			var t := Label.new()
			t.text = str(l[1])
			t.custom_minimum_size = Vector2(ancho, 0)
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			match tipo:
				"t":
					t.add_theme_font_size_override("font_size", 46)
					t.add_theme_color_override("font_color", Color(0.83, 0.69, 0.22))
				"g":
					t.add_theme_font_size_override("font_size", 52)
					t.add_theme_color_override("font_color", Color(1, 1, 1))
				"h":
					t.add_theme_font_size_override("font_size", 24)
					t.add_theme_color_override("font_color", Color(0.83, 0.69, 0.22))
				"m":
					t.add_theme_font_size_override("font_size", 28)
					t.add_theme_color_override("font_color", Color(0.8, 0.78, 0.7))
				_:
					t.add_theme_font_size_override("font_size", 32)
					t.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
			vb.add_child(t)


func creditos() -> void:
	for c in root.get_children():
		c.queue_free()
	root.visible = true
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 1.0)
	root.add_child(bg)
	var clip := Control.new()
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip.clip_contents = true
	root.add_child(clip)
	var ancho: float = root.get_viewport_rect().size.x * 0.8
	var rollo := VBoxContainer.new()
	rollo.position = Vector2((root.get_viewport_rect().size.x - ancho) * 0.5, 0)
	rollo.custom_minimum_size = Vector2(ancho, 0)
	rollo.add_theme_constant_override("separation", 14)
	clip.add_child(rollo)
	# Dos copias seguidas: al acabar la primera, la segunda ocupa su lugar y el ciclo recomienza sin corte.
	for _i in 2:
		var esp := Control.new()
		esp.custom_minimum_size = Vector2(0, root.get_viewport_rect().size.y)
		rollo.add_child(esp)
		_bloque_creditos(rollo, ancho)
	var b := Button.new()
	b.text = "Saltar ✕"
	b.add_theme_font_size_override("font_size", 24)
	b.custom_minimum_size = Vector2(170, 64)
	b.position = Vector2(root.get_viewport_rect().size.x - 190, 20)
	b.pressed.connect(func(): picked.emit(0))
	root.add_child(b)
	await get_tree().process_frame
	await get_tree().process_frame
	var alto: float = rollo.size.y * 0.5
	var tw := create_tween().set_loops()
	tw.tween_property(rollo, "position:y", -alto, maxf(40.0, alto / 55.0)).from(0.0)
	await picked
	tw.kill()
	root.visible = false


# ------------------------------------------------------------------ minijuegos
func _panel_minijuego(titulo: String, texto: String) -> VBoxContainer:
	for c in root.get_children():
		c.queue_free()
	root.visible = true
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.05, 0.9)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(900, 0)
	vb.add_theme_constant_override("separation", 18)
	center.add_child(vb)
	var tl := Label.new()
	tl.text = titulo
	tl.add_theme_font_size_override("font_size", 38)
	tl.add_theme_color_override("font_color", Color(1.0, 0.75, 0.2))
	vb.add_child(tl)
	var xl := Label.new()
	xl.text = texto
	xl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	xl.add_theme_font_size_override("font_size", 24)
	vb.add_child(xl)
	return vb


## Radio: toca SINTONIZAR cuando la marca pase por la zona verde. 3 aciertos en 5 intentos.
func minijuego_sintonia(nivel: int) -> bool:
	var vb: VBoxContainer = _panel_minijuego("Sintoniza la radio",
		"Hay interferencia. Toca SINTONIZAR cuando la marca pase por la zona verde: 3 aciertos en 5 intentos.")
	var ancho := 860.0
	var zona_w := maxf(150.0 - float(nivel) * 10.0, 80.0)
	var pista := Control.new()
	pista.custom_minimum_size = Vector2(ancho, 70)
	vb.add_child(pista)
	var fondo := ColorRect.new()
	fondo.color = Color(0.15, 0.17, 0.22)
	fondo.size = Vector2(ancho, 70)
	pista.add_child(fondo)
	var verde := ColorRect.new()
	verde.color = Color(0.2, 0.8, 0.35, 0.85)
	verde.size = Vector2(zona_w, 70)
	pista.add_child(verde)
	var marca := ColorRect.new()
	marca.color = Color(1, 1, 1)
	marca.size = Vector2(12, 70)
	pista.add_child(marca)
	var estado := Label.new()
	estado.add_theme_font_size_override("font_size", 26)
	vb.add_child(estado)
	var btn := Button.new()
	btn.text = "SINTONIZAR"
	btn.custom_minimum_size = Vector2(0, 90)
	btn.add_theme_font_size_override("font_size", 32)
	vb.add_child(btn)
	var st := {"p": false}
	btn.pressed.connect(func(): st["p"] = true)
	var aciertos := 0
	var intentos := 0
	var pos := 0.0
	var dir := 1.0
	var vel := 520.0 + float(nivel) * 70.0
	verde.position.x = randf_range(60.0, ancho - zona_w - 60.0)
	estado.text = "Aciertos 0/3 · Intentos 0/5"
	while intentos < 5 and aciertos < 3:
		await get_tree().process_frame
		pos += dir * vel * get_process_delta_time()
		if pos >= ancho - 12.0:
			pos = ancho - 12.0
			dir = -1.0
		elif pos <= 0.0:
			pos = 0.0
			dir = 1.0
		marca.position.x = pos
		if bool(st["p"]):
			st["p"] = false
			intentos += 1
			var centro: float = pos + 6.0
			if centro >= verde.position.x and centro <= verde.position.x + zona_w:
				aciertos += 1
				verde.position.x = randf_range(60.0, ancho - zona_w - 60.0)
			estado.text = "Aciertos %d/3 · Intentos %d/5" % [aciertos, intentos]
	root.visible = false
	return aciertos >= 3


## Señales de luz: memoriza la secuencia y repítela.
func minijuego_secuencia(largo: int) -> bool:
	var vb: VBoxContainer = _panel_minijuego("Señales de luz",
		"Un contacto te manda un código con luces. Memoriza el orden y repítelo.")
	var estado := Label.new()
	estado.add_theme_font_size_override("font_size", 28)
	estado.text = "Mira con atención..."
	vb.add_child(estado)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	vb.add_child(fila)
	var colores: Array = [Color(0.9, 0.2, 0.2), Color(0.2, 0.7, 0.3), Color(0.25, 0.45, 0.95), Color(0.95, 0.8, 0.15)]
	var btns: Array = []
	var st := {"entrada": [], "esperando": false}
	for k in 4:
		var b := Button.new()
		b.custom_minimum_size = Vector2(200, 160)
		b.text = str(k + 1)
		b.add_theme_font_size_override("font_size", 40)
		var c: Color = colores[k]
		b.modulate = c.darkened(0.5)
		var idx: int = k
		b.pressed.connect(func():
			if bool(st["esperando"]):
				(st["entrada"] as Array).append(idx)
		)
		fila.add_child(b)
		btns.append(b)
	var seq: Array = []
	for k in largo:
		seq.append(randi() % 4)
	await get_tree().create_timer(0.8).timeout
	for v in seq:
		var bb: Button = btns[int(v)]
		bb.modulate = colores[int(v)]
		await get_tree().create_timer(0.5).timeout
		bb.modulate = (colores[int(v)] as Color).darkened(0.5)
		await get_tree().create_timer(0.2).timeout
	estado.text = "Tu turno: repite la secuencia (%d luces)" % largo
	st["esperando"] = true
	var ok := true
	while ok:
		await get_tree().process_frame
		var ent: Array = st["entrada"]
		if ent.size() > 0 and int(ent[ent.size() - 1]) != int(seq[ent.size() - 1]):
			ok = false
		elif ent.size() >= seq.size():
			break
	root.visible = false
	return ok

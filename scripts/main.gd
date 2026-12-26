extends Node
## Flujo del juego: título -> elegir protagonista -> 7 capítulos -> final.
## Cada capítulo: salto de tiempo, resumen, teléfono, combate 3D, decisión e infiltrado.

const ORDER := ["miliciano", "colectivo", "soldado", "pie"]

var ui: GameUI
var hud: Hud
var touch: TouchControls
var world: CityWorld
var chapters: Array = []
var prots: Dictionary = {}


func _ready() -> void:
	randomize()
	chapters = StoryData.chapters()
	prots = StoryData.protagonists()
	ui = GameUI.new()
	add_child(ui)
	hud = Hud.new()
	add_child(hud)
	touch = TouchControls.new()
	add_child(touch)
	hud.visible = false
	touch.visible = false
	touch.active = false
	_run_game()


func _run_game() -> void:
	await ui.intro_video()
	while true:
		await _title_and_select()
		for i in chapters.size():
			GameState.chapter = i
			await _play_chapter(i)
		await _show_ending()


# ------------------------------------------------------------------ título
func _title_and_select() -> void:
	while true:
		var op: int = await ui.ask("GOLPE, SECUESTRO O TRAICIÓN",
			"Obra de ficción inspirada en hechos reales.\nLos personajes y diálogos son inventados. El poder se representa con cargos: el Presidente, la Presidenta Encargada, el Comandante en Jefe.\n\nSiete capítulos. El tiempo pasa entre uno y otro. Cada decisión reescribe lo que viene.",
			["Comenzar", "Ver la introducción", "Créditos", "Acerca de", "Caracas abierta (explorar)"], "black")
		if op == 0:
			break
		if op == 2:
			await ui.creditos()
			continue
		if op == 3:
			await ui.acerca_de()
			continue
		if op == 4:
			await _caracas_libre()
			continue
		await ui.intro_video()
	var opts: Array = []
	var body := "Elige quién eres. Cada uno ve la misma historia desde otro lugar.\n\n"
	for key in ORDER:
		var p: Dictionary = prots[key]
		opts.append("%s · %s" % [p["name"], p["role"]])
		body += "%s: %s\n\n" % [p["role"], p["desc"]]
	var idx: int = await ui.ask("¿Quién eres?", body, opts)
	var dopts: Array = []
	var dbody := "Elige la dificultad.\n\n"
	for d in GameState.DIFICULTADES:
		dopts.append(str(d["nombre"]))
		dbody += "%s: %s\n\n" % [d["nombre"], d["desc"]]
	var di: int = await ui.ask("Dificultad", dbody, dopts)
	GameState.reset(str(ORDER[idx]))
	GameState.dificultad = di


# ------------------------------------------------------------------ Caracas abierta
## Recorrido libre por Caracas real. Las zonas se cargan y se sueltan según dónde estés.
func _caracas_libre() -> void:
	var prot: Dictionary = prots[ORDER[0]]
	var sitio: int = await ui.ask("Caracas abierta", "¿Dónde quieres empezar?\n\nLa ciudad es real: 4 x 4 km con relieve. Se carga por zonas mientras caminas.",
		["Plaza Bolívar (centro)", "Cuartel de la Montaña 4F (23 de Enero)"])
	world = CityWorld.new()
	if sitio == 1:
		world.inicio_caracas = Caracas.SPAWN_CUARTEL
	add_child(world)
	world.build(chapters[0]["env"], prot, "caracas", 0)
	var player: Player = world.player
	var fin := {"salir": false}
	player.died.connect(func(): fin["salir"] = true)
	player.hp_changed.connect(hud.set_hp)
	player.estado.connect(hud.set_estado)
	player.damaged.connect(hud.flash)
	hud.visible = true
	touch.visible = true
	touch.bind(player)
	touch.active = true
	player.controls_enabled = true
	world.idle = false
	hud.set_title("Caracas abierta · explora la ciudad")
	hud.set_hp(player.hp, player.max_hp)
	hud.set_estado(player.armor, player.ammo, player.misiles)
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	var btn := Button.new()
	btn.text = "Salir"
	btn.add_theme_font_size_override("font_size", 24)
	btn.custom_minimum_size = Vector2(150, 64)
	btn.position = Vector2(20, 150)
	btn.pressed.connect(func(): fin["salir"] = true)
	capa.add_child(btn)
	var mini := Minimapa.new()
	mini.objetivo = player
	capa.add_child(mini)
	while not bool(fin["salir"]):
		await get_tree().process_frame
	touch.active = false
	touch.release_all()
	touch.visible = false
	hud.visible = false
	player.controls_enabled = false
	capa.queue_free()
	world.queue_free()
	world = null


# ------------------------------------------------------------------ capítulo
func _play_chapter(i: int) -> void:
	var ch: Dictionary = chapters[i]
	var prot: Dictionary = prots[GameState.protagonist]

	# 1. Salto de tiempo (la historia ya viene reescrita por tus decisiones)
	var skip_body := "%s\n%s" % [ch["time_sub"], str(Misiones.para(i)["sitio"])]
	var between: String = StoryData.between_text(i, GameState.stats)
	if between != "":
		skip_body += "\n\n" + between
	await ui.ask(str(ch["time"]), skip_body, ["Continuar"], "black")

	# 2. Escenario 3D (queda de fondo mientras lees)
	world = CityWorld.new()
	add_child(world)
	var mis0: Dictionary = Misiones.para(i)
	world.build(ch["env"], prot, str(mis0["lugar"]), int(mis0["aa"]))
	world.heli_derribado.connect(_on_heli_derribado)
	world.idle = true

	# 3. Resumen
	var by: Dictionary = ch["by"]
	var brief := "%s\n\n%s" % [ch["brief"], by[GameState.protagonist]]
	await ui.ask("Capítulo %d · %s" % [i + 1, ch["title"]], brief, ["Revisar el teléfono"])

	# 4. Teléfono: ¿en qué mensaje confías?
	var feed: Dictionary = ch["feed"]
	var msgs: Array = feed["msgs"]
	var fbody := "Tu teléfono vibra. Tres mensajes llegan a la vez:\n\n"
	for k in msgs.size():
		fbody += "%d) %s\n\n" % [k + 1, msgs[k]]
	var pick: int = await ui.ask("Teléfono · Barrio Alerta", fbody,
		["Confiar en el 1", "Confiar en el 2", "Confiar en el 3", "Verificar primero (pierdes tiempo, ganas claridad)"])
	var truth: int = int(feed["truth"])
	var extra := 0
	var feed_txt := ""
	if pick == 3:
		GameState.add({"clarity": 1})
		extra += 2
		feed_txt = "Verificas. Pasan los minutos y confirmas que el confiable era el %d. %s\nLa demora te cuesta: llegan más enemigos." % [truth + 1, feed["why"]]
	elif pick == truth:
		GameState.add({"clarity": 1})
		feed_txt = "Acertaste. %s" % feed["why"]
	else:
		GameState.add({"clarity": -1})
		extra += 3
		feed_txt = "Era una trampa. El mensaje confiable era el %d. %s\nTu error atrae más enemigos." % [truth + 1, feed["why"]]
	await ui.ask("Lo que creíste", feed_txt, ["Continuar"])

	# 4b. Interludio: minijuego entre el teléfono y el combate
	var mj_titulo := "Interludio · Radio" if i % 2 == 0 else "Interludio · Señales de luz"
	var mj_texto := "Antes de salir, aprovechas para prepararte. Si lo logras, llegan menos enemigos y ganas claridad. Si fallas, el enemigo te encuentra desprevenido."
	var mj: int = await ui.ask(mj_titulo, mj_texto, ["Jugar el interludio", "Saltarlo (llegan más enemigos)"])
	if mj == 0:
		var gano: bool = false
		if i % 2 == 0:
			gano = await ui.minijuego_sintonia(i)
		else:
			gano = await ui.minijuego_secuencia(3 + i / 2)
		if gano:
			GameState.add({"clarity": 1})
			extra -= 2
			await ui.ask("¡Lo lograste!", "Todo sale como lo planeaste. Entras en acción con ventaja: menos enemigos y la cabeza fría.", ["Entrar en acción"])
		else:
			extra += 1
			await ui.ask("Fallaste", "Te distraes justo cuando importaba. Entras en acción con el enemigo más cerca de lo que querías.", ["Entrar en acción"])
	else:
		extra += 2

	# 5. Combate 3D
	var result: String = await _combat(i, extra)
	var combat_txt := ""
	if result == "dead":
		GameState.add({"trust": -1, "guilt": 1, "wounds": 1})
		combat_txt = "Caes herido. Otros te cargan fuera de la zona.\n\n"
	elif result == "clear":
		GameState.add({"trust": 1})
		combat_txt = "Misión cumplida: %s. Respiras por primera vez en horas.\n\n" % str(Misiones.para(i)["titulo"])
	else:
		GameState.add({"trust": -1})
		combat_txt = "Se acaba el tiempo y la misión queda a medias. El costo lo pagan otros.\n\n"

	# 6. Decisión del capítulo
	var dec: Dictionary = ch["decision"]
	var opts: Array = dec["options"]
	var labels: Array = []
	for o in opts:
		labels.append(str(o["label"]))
	var di: int = await ui.ask(str(dec["title"]), combat_txt + str(dec["text"]), labels)
	var chosen: Dictionary = opts[di]
	GameState.add(chosen["fx"])
	var dec_result: String = str(chosen["result"])
	if i == 1:
		if GameState.get_stat("prevent") >= 3 and GameState.get_stat("clarity") >= 1:
			GameState.stats["captured"] = 0
			dec_result += "\n\nContra todo pronóstico, la operación falla: el objetivo no estaba donde la potencia creía. El Presidente sigue en el país."
		else:
			GameState.stats["captured"] = 1
			dec_result += "\n\nAl amanecer se confirma lo que todos temían: el Presidente fue sacado del país por la fuerza."

	# 7. Infiltrado: señalar y reaccionar
	var inf: Dictionary = ch["infiltrator"]
	var sus: Array = (inf["suspects"] as Array).duplicate(true)
	sus.shuffle()
	var ibody: String = "%s\n\nINFILTRADO: %s\n%s\n\nPistas:\n" % [dec_result, inf["type"], inf["intro"]]
	var ilabels: Array = []
	for s in sus:
		ibody += "• %s: %s\n" % [s["name"], s["clue"]]
		ilabels.append("Señalar a " + str(s["name"]))
	ilabels.append("No acusar a nadie por ahora")
	var who: int = await ui.ask("¿Quién juega doble?", ibody, ilabels)
	var inf_txt := ""
	if who >= sus.size():
		GameState.add({"hidden": 1})
		inf_txt = "No acusas a nadie. La duda se queda contigo y el infiltrado sigue trabajando."
	else:
		var suspect: Dictionary = sus[who]
		var correct: bool = bool(suspect.get("culprit", false))
		var r: int = await ui.ask("Tu reacción",
			"Señalaste a %s. ¿Qué haces?" % suspect["name"],
			["Denunciarlo ante el grupo", "Vigilarlo sin que lo sepa", "Sacarlo del juego por la fuerza", "Aceptar su oferta y unirte a él"])
		var res: Dictionary = _resolve(correct, r, str(suspect["name"]), inf)
		GameState.add(res["fx"])
		inf_txt = str(res["text"])

	var last_label := "Ver el final" if i == chapters.size() - 1 else "Pasar al siguiente capítulo"
	await ui.ask("Consecuencia", inf_txt, [last_label])

	world.queue_free()
	world = null
	await get_tree().process_frame


# ------------------------------------------------------------------ combate
var _jefe_ya := false


func _on_heli_derribado() -> void:
	hud.aviso("¡Helicóptero derribado!")
	Voz.grito("¡Le dieron! ¡Cae el helicóptero! ¡Viva la antiaérea!", "milicia 1")


func _on_objetivo(tipo: String, _pos: Vector3) -> void:
	var nombre: String = str(prots[GameState.protagonist]["name"])
	match tipo:
		"rescate":
			GameState.add({"civ": 1})
			hud.aviso("¡Civil a salvo!")
			Voz.decir("¡Por aquí, rápido, yo los cubro!", nombre)
		"aviso":
			hud.aviso("¡Vecino avisado!")
			Voz.decir("¡Vienen drones, métanse a la casa!", nombre)
		"sabotaje":
			hud.aviso("¡Antena apagada!")
			Voz.decir("Antena apagada. Una menos.", nombre)
		"zona":
			hud.aviso("¡Posición asegurada!")
			Voz.decir("Aguantamos. La antena sigue en pie.", nombre)
		"salida":
			hud.aviso("¡Refugio alcanzado!")
			Voz.decir("¡Estoy dentro! Cierren la puerta.", nombre)


func _iniciar_fase(fase: Dictionary) -> void:
	var tipo: String = str(fase["tipo"])
	var texto: String = str(fase.get("texto", ""))
	match tipo:
		"aviso", "rescate", "sabotaje", "salida", "puerta":
			world.crear_objetivos(tipo, int(fase.get("n", 1)), texto)
		"zona":
			world.crear_objetivos("zona", 1, texto, float(fase["secs"]))
		"jefe":
			world.limpiar_objetivos()
			world.spawn_enemy("boss")
			_jefe_ya = true
			hud.aviso("¡DRON NODRIZA!")
			Voz.decir("Alerta. El Dron Nodriza ha entrado en el área. Todos los cañones sobre él.", "Radio")
	hud.aviso(texto)


func _nombre_zona(l: String) -> String:
	match l:
		"avenida":
			return "Avenida"
		"miraflores":
			return "Plaza de Miraflores"
	return "Barrio"


func _combat(i: int, extra: int) -> String:
	var ch: Dictionary = chapters[i]
	var cdata: Dictionary = ch["combat"]
	var player: Player = world.player
	var mis: Dictionary = Misiones.para(i)
	var fases: Array = mis["fases"]

	var total: int = int(cdata["enemies"]) + extra
	if i > 0:
		var route: String = GameState.dominant_route()
		if route == "escalate":
			total += 3
		elif route == "prevent":
			total -= 2
	total += mini(GameState.get_stat("hidden"), 4)
	total = maxi(int(round(float(total) * 1.7 * GameState.dif("cant"))), 3)

	var heli: int = maxi(int(cdata["heli"]) + (1 if int(mis["aa"]) > 0 else 0) + (1 if str(mis["lugar"]) == "miraflores" else 0), 1)
	var queue: Array = []
	for n in total:
		queue.append("drone")
	for h in heli:
		queue.insert(int(float(total) * float(h + 1) / float(heli + 1)), "heli")

	var time_total: float = float(mis["tiempo"]) * 2.4 * GameState.dif("tiempo")
	var t_left: float = time_total
	var cs := {"dead": false}
	player.died.connect(func(): cs["dead"] = true)
	player.hp_changed.connect(hud.set_hp)
	player.estado.connect(hud.set_estado)
	player.damaged.connect(hud.flash)
	world.objetivo_completo.connect(_on_objetivo)
	_jefe_ya = false

	if bool(ch["env"].get("noche", false)):
		player.poner_linterna()
	hud.visible = true
	touch.visible = true
	touch.bind(player)
	touch.active = true
	player.controls_enabled = true
	world.idle = false
	world.crear_aliados(clampi(4 + i, 4, 9))
	hud.set_title("Cap. %d · %s" % [i + 1, mis["titulo"]])
	hud.set_hp(player.hp, player.max_hp)
	hud.set_estado(player.armor, player.ammo, player.misiles)
	hud.radio(str(mis["voz"]))

	var radio: Array = ch["radio"]
	var radio_i := 0
	var radio_t := 14.0
	var spawn_t := 3.0
	var interval: float = clampf(time_total * 0.6 / float(maxi(queue.size(), 1)), 1.0, 6.0)
	var result := "time"
	var fi := 0
	var fase_activa := false
	var ladrido_hp := false
	var nombre_p: String = str(prots[GameState.protagonist]["name"])

	while true:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		t_left -= dt
		radio_t -= dt
		if radio_t <= 0.0 and radio.size() > 0:
			hud.radio(str(radio[radio_i % radio.size()]))
			radio_i += 1
			radio_t = 18.0

		if not fase_activa and fi < fases.size():
			_iniciar_fase(fases[fi])
			fase_activa = true

		# Oleadas de enemigos
		spawn_t -= dt
		var vivos: int = world.alive_count()
		if queue.size() > 0 and (spawn_t <= 0.0 or vivos == 0):
			world.spawn_enemy(str(queue.pop_front()))
			spawn_t = interval
		elif spawn_t <= 0.0:
			if vivos < 4:
				world.spawn_enemy("drone")
			spawn_t = 6.0

		world.actualizar_objetivos(dt)

		# Estado de la fase actual
		var texto := ""
		if fase_activa:
			var fase: Dictionary = fases[fi]
			var tipo: String = str(fase["tipo"])
			var terminada := false
			if tipo == "jefe":
				var jefes: Array = get_tree().get_nodes_in_group("jefe")
				terminada = _jefe_ya and jefes.size() == 0
				if jefes.size() > 0:
					var bj: Enemy = jefes[0]
					hud.set_boss(bj.hp, bj.max_hp, true)
					texto = str(fase["texto"])
				else:
					hud.set_boss(0.0, 1.0, false)
			elif tipo == "limpiar":
				terminada = queue.size() == 0 and vivos == 0
				texto = "Elimina a todos los enemigos"
			else:
				var tot: int = world.objetivos.size()
				terminada = tot > 0 and world.hechos >= tot
				if tipo == "aviso" or tipo == "rescate" or tipo == "sabotaje":
					texto = "%s: %d/%d" % [str(fase["texto"]), world.hechos, tot]
				else:
					texto = str(fase["texto"])
				var g: String = world.guia()
				if g != "":
					texto += "\n" + g
			if terminada:
				if tipo == "puerta":
					player.controls_enabled = false
					hud.aviso("Zona nueva")
					await hud.fundir(1.0, 0.5)
					world.cambiar_zona(str(fase["lugar"]), int(fase.get("aa", mis["aa"])))
					world.crear_aliados(clampi(4 + i, 4, 9))
					t_left += 30.0
					await get_tree().create_timer(0.4).timeout
					await hud.fundir(0.0, 0.6)
					player.controls_enabled = true
					hud.set_title("Cap. %d · %s · %s" % [i + 1, mis["titulo"], _nombre_zona(str(fase["lugar"]))])
				fi += 1
				fase_activa = false
				hud.set_boss(0.0, 1.0, false)
				if fi < fases.size():
					hud.aviso("¡Objetivo cumplido!")
					Voz.decir("Objetivo cumplido. Siguiente fase.", "Radio")
		hud.set_objetivo(texto)

		if not ladrido_hp and player.hp < player.max_hp * 0.3 and player.alive:
			ladrido_hp = true
			Voz.decir("¡Estoy herido! Necesito cubrirme y buscar un botiquín.", nombre_p)

		hud.set_time(t_left)
		hud.set_enemies(world.alive_count() + queue.size())
		if bool(cs["dead"]):
			result = "dead"
			break
		if fi >= fases.size():
			result = "clear"
			break
		if t_left <= 0.0:
			result = "time"
			break

	touch.active = false
	touch.release_all()
	touch.visible = false
	hud.visible = false
	hud.set_boss(0.0, 1.0, false)
	hud.set_objetivo("")
	player.controls_enabled = false
	world.limpiar_objetivos()
	world.limpiar_aliados()
	world.clear_enemies()
	world.idle = true
	Voz.parar()
	return result


# ------------------------------------------------------------------ infiltrados
func _resolve(correct: bool, reaction: int, who: String, inf: Dictionary) -> Dictionary:
	var goal: String = str(inf["goal"])
	if correct:
		match reaction:
			0:
				return {"fx": {"trust": 2, "caught": 1},
					"text": "Presentas lo que viste. El grupo expulsa a %s y su plan de %s queda frustrado. Pero ahora tiene motivos para vengarse." % [who, goal]}
			1:
				return {"fx": {"clarity": 2, "caught": 1},
					"text": "Vigilas a %s sin que lo sepa. Descubres a quién responde y puedes pasarle información falsa." % who}
			2:
				return {"fx": {"guilt": 1, "caught": 1, "escalate": 1, "hidden": 1},
					"text": "Sacas a %s por la fuerza. Su red toma represalias y otro ocupa su lugar." % who}
			_:
				return {"fx": {"pact": 2, "trust": -1, "permit": 1, "guilt": 1},
					"text": "Aceptas la oferta de %s. Te abre puertas que antes estaban cerradas, y te cierra otras para siempre." % who}
	else:
		match reaction:
			0:
				return {"fx": {"trust": -2, "wrongly": 1, "hidden": 1},
					"text": "Acusas a %s sin pruebas y era inocente. El grupo se divide y el verdadero infiltrado se oculta mejor." % who}
			1:
				return {"fx": {"clarity": -1, "hidden": 1},
					"text": "Pierdes días vigilando a %s. Mientras tanto, el verdadero infiltrado sigue trabajando." % who}
			2:
				return {"fx": {"guilt": 3, "wrongly": 1, "hidden": 1, "trust": -3},
					"text": "Sacas del juego a %s por la fuerza. Era inocente. Nadie vuelve a mirarte igual." % who}
			_:
				return {"fx": {"pact": 1, "trust": -2, "hidden": 1},
					"text": "Te unes a %s, pero no tenía nada que ofrecer. Solo te marcó ante los demás." % who}


# ------------------------------------------------------------------ final
func _show_ending() -> void:
	var s: Dictionary = GameState.stats
	var e: Dictionary = StoryData.ending(s)
	var prot: Dictionary = prots[GameState.protagonist]
	var body: String = "%s\n\n%s\n\nInfiltrados descubiertos: %d · Inocentes acusados: %d · Civiles salvados: %d" % [
		e["text"], prot["epilogue"], int(s.get("caught", 0)), int(s.get("wrongly", 0)), int(s.get("civ", 0))]
	await ui.ask("FINAL · " + str(e["title"]), body, ["Ver los créditos"], "black")
	await ui.creditos()

class_name StoryData
extends RefCounted
## Datos de la historia: protagonistas, 7 capítulos, infiltrados y finales.
## Todos los personajes son ficticios. El poder se representa con cargos.


static func protagonists() -> Dictionary:
	return {
		"miliciano": {
			"name": "Yorman Díaz", "role": "Miliciano",
			"color": Color(0.78, 0.2, 0.18),
			"hp": 100.0, "dmg": 1.0, "speed": 1.0, "regen": 0.0,
			"desc": "24 años. Defiende su barrio y obedece una cadena de mando que quizá lo usa. Equilibrado.",
			"epilogue": "Yorman bajó de la azotea una última vez. Todavía no sabe si fue un héroe o una pieza de otro.",
		},
		"colectivo": {
			"name": "Luisa 'la Flaca' Pérez", "role": "Colectivo",
			"color": Color(0.9, 0.55, 0.1),
			"hp": 80.0, "dmg": 0.9, "speed": 1.25, "regen": 0.0,
			"desc": "29 años. Controla calles y motos para su grupo. Rápida y frágil.",
			"epilogue": "Luisa conoce cada callejón del barrio. Ahora también sabe cuánto cuesta cada nombre que dijo y cada nombre que calló.",
		},
		"soldado": {
			"name": "Sargento Andrés Molina", "role": "Soldado del ejército",
			"color": Color(0.3, 0.42, 0.25),
			"hp": 125.0, "dmg": 1.35, "speed": 0.88, "regen": 0.0,
			"desc": "31 años. Manda una sección en un cuartel. Resistente y con más daño, pero lento.",
			"epilogue": "Andrés guardó el uniforme. Las órdenes que obedeció y las que no, lo van a acompañar más que cualquier medalla.",
		},
		"pie": {
			"name": "Ricardo Ortega", "role": "Hombre de a pie",
			"color": Color(0.25, 0.45, 0.7),
			"hp": 90.0, "dmg": 0.7, "speed": 1.1, "regen": 3.0,
			"desc": "38 años. Repartidor y padre. Poco daño; se recupera al cubrirse. Vive de saber qué creer.",
			"epilogue": "Ricardo le dijo a su hija la verdad que pudo. Lo demás se lo contará cuando ella tenga edad para no creerlo todo.",
		},
	}


static func _env(sky: Color, fog: Color, density: float, ambient: Color, sun: Color, light: float,
		tint: Color, window: Color, fires: bool, blasts: float) -> Dictionary:
	return {
		"sky": sky, "fog": fog, "fog_density": density, "ambient": ambient, "sun": sun,
		"light": light, "tint": tint, "window": window, "lamp": Color(1.0, 0.78, 0.45),
		"fires": fires, "blasts": blasts,
		# Modo nocturno: cielo oscuro con estrellas, luna, reflectores, trazadoras y linterna
		"noche": (sky.r + sky.g + sky.b) < 0.45,
	}


static func chapters() -> Array:
	return [
		# ---------------------------------------------------------------- 1
		{
			"title": "Las 72 horas",
			"time": "JUEVES · 06:00",
			"time_sub": "Faltan 72 horas",
			"place": "Consejo comunal · Barrio de Caracas",
			"env": _env(Color(0.33, 0.38, 0.5), Color(0.45, 0.48, 0.58), 0.012, Color(0.5, 0.52, 0.62),
				Color(1.0, 0.85, 0.7), 1.1, Color(0.46, 0.43, 0.4), Color(1.0, 0.85, 0.5), false, 0.0),
			"brief": "Llevas semanas oyendo aviones y viendo buques en las noticias. Esta mañana el consejo comunal se reúne en la cancha. Alguien dice que no pasa nada; otro, que algo viene. Tu teléfono no para de vibrar.",
			"by": {
				"miliciano": "Tu jefe te pidió reportar a quien 'alarme a la gente'.",
				"colectivo": "Tu colectivo controla las motos y las calles. El Jefe quiere saber quién habla de más.",
				"soldado": "Eres sargento del cuartel cercano. Hoy bajaste al barrio de tu familia con permiso.",
				"pie": "Eres repartidor. Tu hija preguntó si hay clases. Tú solo quieres saber qué creer.",
			},
			"variants": {},
			"feed": {
				"msgs": [
					"URGENTE: ya negociaron todo. No hay ataque, duerman tranquilos.",
					"Buques y aviones se mueven en el Caribe desde hace semanas. Mejor tener un plan de barrio.",
					"Todos a la plaza hoy a las 8 pm: reparten comida y armas.",
				],
				"truth": 1,
				"why": "Los movimientos militares llevaban semanas a la vista; tener un plan de barrio era lo sensato.",
			},
			"radio": [
				"La Voz: Mantengan la calma. Todo está bajo control.",
				"Vecina: ¿Alguien sabe si hay agua para el fin de semana?",
				"Radio comunitaria: se reportan aviones sin identificar sobre el mar.",
			],
			"combat": {"time": 45, "enemies": 4, "heli": 0},
			"decision": {
				"title": "Reunión del consejo comunal",
				"text": "El consejo te pide opinión sobre qué hacer con las alertas.",
				"options": [
					{"label": "Alertar al barrio y organizar rutas de salida", "fx": {"prevent": 2, "trust": 1},
						"result": "Las familias arman bolsos y rutas. Algunos te llaman alarmista; otros te lo agradecen."},
					{"label": "Reforzar la guardia con lo que haya", "fx": {"escalate": 2, "trust": 1},
						"result": "El barrio se arma como puede. La plaza se llena de barricadas improvisadas."},
					{"label": "Mantener la calma y no mover a nadie", "fx": {"permit": 2},
						"result": "Evitas el pánico, pero nadie queda preparado para lo que viene."},
				],
			},
			"infiltrator": {
				"type": "Operador de la oposición",
				"intro": "Dentro del consejo, alguien siembra dudas sobre la cadena de mando y busca apoyos. Puede ser quien menos esperas.",
				"goal": "sembrar dudas y reclutar apoyos entre los vecinos",
				"suspects": [
					{"name": "Delegado Arévalo", "clue": "Pide que todos entreguen sus listas de vecinos 'por seguridad'."},
					{"name": "Profesora Mireya", "clue": "Habla en voz baja de amnistías y de 'salidas ordenadas' para militares.", "culprit": true},
					{"name": "Don Gilberto", "clue": "Solo se queja de la comida y de la luz. Nada más."},
				],
			},
		},
		# ---------------------------------------------------------------- 2
		{
			"title": "La noche del ataque",
			"time": "SÁBADO · 02:00",
			"time_sub": "72 horas después",
			"place": "Azotea y cuartel · Caracas, La Guaira, Miranda y Aragua",
			"env": _env(Color(0.02, 0.03, 0.07), Color(0.12, 0.06, 0.06), 0.016, Color(0.18, 0.2, 0.3),
				Color(0.6, 0.7, 1.0), 0.45, Color(0.28, 0.27, 0.27), Color(1.0, 0.8, 0.4), true, 4.0),
			"brief": "El cielo se enciende. Explosiones en la costa y en la capital, apagón total. Una potencia extranjera ataca de madrugada. La radio da órdenes contradictorias y los teléfonos se llenan de mensajes.",
			"by": {
				"miliciano": "Te toca una azotea con vista a la autopista y a la base. Chino está a tu lado.",
				"colectivo": "Tu colectivo bloquea las calles con motos y contenedores. El Jefe grita por radio.",
				"soldado": "El cuartel entra en alerta. Repartes armas a reclutas que no saben si es un simulacro.",
				"pie": "Se fue la luz. Tomas a tu hija de la mano y sales por los callejones.",
			},
			"variants": {
				"prevent": "Tus alertas hicieron que varias familias ya tuvieran el bolso listo.",
				"permit": "Nadie estaba preparado: el estruendo agarró a todos en la cama.",
				"escalate": "Las barricadas ya estaban puestas, pero también las miradas de desconfianza.",
			},
			"feed": {
				"msgs": [
					"URGENTE: el Presidente ya salió del país, el ataque terminó. Bajen las armas.",
					"Movimiento aéreo sobre la autopista. No salgan por la avenida principal.",
					"El cuartel central cayó. Entreguen las armas en la plaza.",
				],
				"truth": 1,
				"why": "El mensaje útil era el que hablaba de algo que podías ver con tus ojos.",
			},
			"radio": [
				"La Voz: Mantengan posiciones. Repito, mantengan posiciones.",
				"Vecino: ¡Están bajando por la autopista!",
				"La Voz: Ignoren los mensajes. Es propaganda enemiga.",
				"Desconocido: Retírense, esto no tiene sentido.",
			],
			"combat": {"time": 90, "enemies": 12, "heli": 1},
			"decision": {
				"title": "Tu puesto",
				"text": "Es la peor hora de la noche. Tienes que decidir qué defiendes.",
				"options": [
					{"label": "Defender el objetivo hasta el final", "fx": {"escalate": 2, "trust": 1},
						"result": "Te quedas. Cada metro cuesta más que el anterior."},
					{"label": "Coordinar la defensa con otras facciones", "fx": {"prevent": 2, "trust": 1, "clarity": 1},
						"result": "Por primera vez, milicia, ejército y barrio comparten una frecuencia de radio."},
					{"label": "Evacuar a los civiles", "fx": {"permit": 1, "civ": 2},
						"result": "Abres paso a familias enteras. El puesto queda débil, pero hay gente viva."},
					{"label": "Abandonar el puesto", "fx": {"permit": 2, "guilt": 2, "trust": -2},
						"result": "Corres. Nadie te detiene, y eso te pesa más que cualquier orden."},
				],
			},
			"infiltrator": {
				"type": "Informante del aparato de seguridad",
				"intro": "Alguien de tu grupo anota quién duda y quién quiere rendirse, y lo reporta arriba.",
				"goal": "detectar a quien quiere rendirse",
				"suspects": [
					{"name": "Cabo Ramírez", "clue": "Anota nombres de quien duda en una libreta pequeña.", "culprit": true},
					{"name": "Chino", "clue": "Se le cayó el celular: solo había mensajes con su mamá."},
					{"name": "Comandante Rondón", "clue": "Recibe una oferta por radio y huye antes de la segunda oleada."},
				],
			},
		},
		# ---------------------------------------------------------------- 3
		{
			"title": "El día después",
			"time": "+9 DÍAS · LUNES 07:30",
			"time_sub": "Nueve días después",
			"place": "Cuartel y puestos de control",
			"env": _env(Color(0.5, 0.52, 0.56), Color(0.55, 0.56, 0.58), 0.014, Color(0.6, 0.6, 0.62),
				Color(1.0, 0.95, 0.9), 1.3, Color(0.5, 0.5, 0.48), Color(0.9, 0.9, 0.7), false, 0.0),
			"brief": "La ciudad tiene otro ritmo. Hay nuevas órdenes, nuevos mandos y rumores de pactos. Los puestos de control ya no saben a quién responden.",
			"by": {
				"miliciano": "Tu comandante ya no aparece. Te dicen que sigas en la guardia 'hasta nuevo aviso'.",
				"colectivo": "El Jefe pide más control del barrio y menos preguntas.",
				"soldado": "Llega una orden por una vía no oficial: retirarse de una puerta del cuartel.",
				"pie": "Haces fila para comprar comida. Cada fila trae un rumor distinto.",
			},
			"variants": {
				"prevent": "Las alertas que diste salvaron gente, y eso cambió quién te escucha. Algunos mandos te piden consejo.",
				"permit": "Como no te opusiste, tu zona está más tranquila y más vigilada. Algunos te ven como colaborador.",
				"escalate": "Tu resistencia dejó barricadas y heridos. La zona está caliente y los mandos desconfían de ti.",
			},
			"feed": {
				"msgs": [
					"El Comandante en Jefe prometió liberar el país y repartir el petróleo entre todos.",
					"Circula una oferta entre mandos medios: quien entregue su puesto recibe pago y salida segura.",
					"Todo está normalizado. Vuelvan a sus casas, no hay nada que ver.",
				],
				"truth": 1,
				"why": "La oferta era real y podía comprobarse preguntando a un superior directo.",
			},
			"radio": [
				"Mando: Mantengan el puesto hasta recibir relevo.",
				"Soldado: Dicen que mañana cambian a todo el mando.",
				"Radio: se reportan drones de vigilancia sobre los cuarteles.",
			],
			"combat": {"time": 60, "enemies": 8, "heli": 0},
			"decision": {
				"title": "Orden contradictoria",
				"text": "Te llegan dos órdenes opuestas: una oficial y otra por un canal no oficial.",
				"options": [
					{"label": "Obedecer la nueva orden", "fx": {"permit": 2, "pact": 1},
						"result": "Cumples. El puesto cambia de manos sin un solo tiro."},
					{"label": "Desobedecer y mantener el puesto", "fx": {"escalate": 2, "trust": 1},
						"result": "Te quedas. Unos te siguen; otros te miran como a un problema."},
					{"label": "Negociar desde el puesto: ni rendirse ni atacar", "fx": {"prevent": 1, "clarity": 1, "trust": 1},
						"result": "Ganas tiempo. Nadie queda contento, pero nadie dispara."},
				],
			},
			"infiltrator": {
				"type": "Agente de inteligencia extranjera",
				"intro": "Un oficial de rango medio compra lealtades con ofertas personales.",
				"goal": "comprar lealtades entre los mandos",
				"suspects": [
					{"name": "Mayor Becerra", "clue": "Gasta dólares y tiene contactos fuera del país."},
					{"name": "Teniente Salas", "clue": "Cuestiona las órdenes, pero sigue cumpliéndolas."},
					{"name": "Capitán Duarte", "clue": "Hace preguntas de más sobre rutas, relevos y arsenales.", "culprit": true},
				],
			},
		},
		# ---------------------------------------------------------------- 4
		{
			"title": "Transición bajo tutela",
			"time": "+6 SEMANAS · MARTES 17:45",
			"time_sub": "Seis semanas después",
			"place": "Consejo comunal · Reparto de comida y combustible",
			"env": _env(Color(0.55, 0.38, 0.3), Color(0.6, 0.42, 0.34), 0.013, Color(0.62, 0.5, 0.45),
				Color(1.0, 0.7, 0.45), 1.0, Color(0.5, 0.42, 0.38), Color(1.0, 0.8, 0.5), false, 0.0),
			"brief": "La ayuda llega en cajas con sellos que nadie entiende. El consejo reparte comida y combustible, pero hay dos listas y nadie sabe cuál es la verdadera.",
			"by": {
				"miliciano": "Cuidas el camión de combustible. Todos te miran como si fueras el dueño.",
				"colectivo": "Tu colectivo cobra 'protección' en las colas. Unos lo llaman orden; otros, extorsión.",
				"soldado": "Te piden escoltar convoyes. Los choferes cambian de ruta sin avisarte.",
				"pie": "Eres el que firma la lista de tu cuadra. Cada firma pesa.",
			},
			"variants": {
				"prevent": "La confianza que ganaste abrió puertas: otras facciones comparten información contigo.",
				"permit": "La tutela extranjera ya se siente: hay cajas, cámaras y gente nueva que da órdenes con otro acento.",
				"escalate": "La zona sigue en pie de guerra. Las cajas llegan menos y la gente te culpa.",
			},
			"feed": {
				"msgs": [
					"Las cajas con sello extranjero traen listas de quién vota y quién no.",
					"Habrá reparto doble mañana para todo el barrio.",
					"El consejo se queda con la mitad de la comida para su gente.",
				],
				"truth": 0,
				"why": "Las cajas se podían abrir y revisar. Lo demás eran promesas y acusaciones sin prueba.",
			},
			"radio": [
				"Consejo: Las colas se organizan por cuadras. Paciencia.",
				"Vecina: No llegó el gas otra vez.",
				"Convoy: Cambio de ruta. Rodeen por el puente.",
			],
			"combat": {"time": 70, "enemies": 10, "heli": 0},
			"decision": {
				"title": "El reparto",
				"text": "Tienes poder sobre quién come y quién espera.",
				"options": [
					{"label": "Repartir parejo con el consejo", "fx": {"trust": 2, "civ": 1, "prevent": 1},
						"result": "Las colas se vuelven largas pero justas. Nadie se va sin algo."},
					{"label": "Aceptar la ayuda de afuera con condiciones", "fx": {"permit": 1, "pact": 1, "civ": 2},
						"result": "La comida llega rápido. Las condiciones llegan después."},
					{"label": "Retener el reparto para tu grupo", "fx": {"escalate": 1, "trust": -1, "guilt": 1},
						"result": "Tu gente come primero. El resto del barrio lo recuerda."},
				],
			},
			"infiltrator": {
				"type": "Doble agente",
				"intro": "Alguien juega para dos bandos y decide quién recibe qué.",
				"goal": "controlar el reparto de comida y combustible",
				"suspects": [
					{"name": "Marta, tesorera del consejo", "clue": "Lleva dos cuentas: una que todos ven y otra que nadie ha visto.", "culprit": true},
					{"name": "Pastor Elías", "clue": "Recibe cajas con sellos extranjeros y las reparte entre todos."},
					{"name": "Don Pedro", "clue": "Ofrece 'rutas seguras' a cambio de favores."},
				],
			},
		},
		# ---------------------------------------------------------------- 5
		{
			"title": "Rumores y trampas",
			"time": "+4 MESES · VIERNES 21:10",
			"time_sub": "Cuatro meses después",
			"place": "Redes sociales y calle",
			"env": _env(Color(0.05, 0.03, 0.12), Color(0.14, 0.08, 0.22), 0.016, Color(0.25, 0.2, 0.4),
				Color(0.6, 0.5, 1.0), 0.5, Color(0.28, 0.25, 0.35), Color(0.6, 0.9, 1.0), false, 0.0),
			"brief": "Los grupos de chat arden. Videos sin fecha, audios anónimos, cuentas nuevas. La gente ya no se pregunta qué es verdad, sino qué le conviene creer. Esta noche hay convocatoria de marcha.",
			"by": {
				"miliciano": "Tu jefe te pide 'frenar la marcha'. Sabes que la mitad de los mensajes ni siquiera son de aquí.",
				"colectivo": "Tus muchachos reenvían todo sin leer. Alguien te manda un video tuyo, editado.",
				"soldado": "Te llegan órdenes en capturas de pantalla. Nadie sabe quién las firma.",
				"pie": "Tu mamá te reenvía cadenas. Tu hija te pregunta qué es 'fake'.",
			},
			"variants": {
				"prevent": "Tu fama de verificar antes de actuar te precede. Algunos te mandan los mensajes para que los revises.",
				"permit": "Tu silencio fue leído como complicidad. Hay mensajes que te mencionan y no los escribiste.",
				"escalate": "Tus acciones fuertes se vuelven videos virales. Cada bando los usa a su favor.",
			},
			"feed": {
				"msgs": [
					"Video: tropas disparando contra una multitud en la plaza. (Sin fecha ni lugar.)",
					"El consejo confirma: la marcha de esta noche sale del polideportivo, con ruta aprobada.",
					"Todos a la marcha con armas: aquí se decide todo.",
				],
				"truth": 1,
				"why": "Era el único mensaje con una fuente que podías ubicar y llamar.",
			},
			"radio": [
				"Moderador: Compartan este video, es urgente.",
				"Vecino: Mi primo dice que eso es de otro país.",
				"La Voz: No reenvíen nada que no puedan comprobar.",
			],
			"combat": {"time": 75, "enemies": 12, "heli": 0},
			"decision": {
				"title": "Video viral",
				"text": "Un video convoca a una marcha. Si lo difundes, se llena la calle; si lo desmientes, quizá te acusen de encubrir.",
				"options": [
					{"label": "Desmentirlo con pruebas", "fx": {"clarity": 2, "prevent": 1, "trust": 1},
						"result": "Muestras la fecha y el lugar real. Muchos se quedan en casa; algunos no te perdonan."},
					{"label": "Difundirlo", "fx": {"escalate": 2, "clarity": -1},
						"result": "La calle se llena. Nadie sabe bien por qué, y todos están furiosos."},
					{"label": "Callar y no tocarlo", "fx": {"permit": 1, "clarity": -1},
						"result": "El video corre solo. Tu silencio se interpreta de mil maneras."},
				],
			},
			"infiltrator": {
				"type": "Operador de desinformación",
				"intro": "Alguien fabrica y empuja los mensajes que mueven a la gente.",
				"goal": "mover multitudes hacia los lugares equivocados",
				"suspects": [
					{"name": "Cuenta @LaVozDelBarrio", "clue": "Publica siempre minutos antes de que ocurran los hechos."},
					{"name": "Moderador del grupo de chat", "clue": "Borra los mensajes que contradicen la versión oficial del grupo.", "culprit": true},
					{"name": "Radio comunitaria", "clue": "Repite los mismos mensajes que circulan en los dos bandos."},
				],
			},
		},
		# ---------------------------------------------------------------- 6
		{
			"title": "La purga",
			"time": "+8 MESES · JUEVES 05:20",
			"time_sub": "Ocho meses después",
			"place": "Todas las facciones",
			"env": _env(Color(0.1, 0.1, 0.13), Color(0.16, 0.16, 0.2), 0.02, Color(0.3, 0.3, 0.36),
				Color(0.7, 0.75, 0.9), 0.5, Color(0.3, 0.3, 0.32), Color(1.0, 0.75, 0.4), true, 7.0),
			"brief": "Alguien empieza a hacer listas. Los que dudaron, los que hablaron, los que ayudaron al bando equivocado. Las detenciones llegan de madrugada y nadie sabe quién da las órdenes.",
			"by": {
				"miliciano": "Te piden firmar una lista con nombres de vecinos. Reconoces a la mitad.",
				"colectivo": "Tu Jefe quiere la lista de 'traidores' del barrio. Tú sabes que algunos solo tuvieron miedo.",
				"soldado": "Te ordenan custodiar detenidos que ni siquiera tienen cargos claros.",
				"pie": "Tocan la puerta de un vecino. Después nadie lo vuelve a ver.",
			},
			"variants": {
				"prevent": "Las alianzas que tejiste ahora se ponen a prueba: algunos te avisan de quién está en la lista.",
				"permit": "Tu lealtad al pacto te protege, pero tu nombre aparece en listas que antes no existían.",
				"escalate": "Tu resistencia te hizo respetado, y también el blanco de la lista principal.",
			},
			"feed": {
				"msgs": [
					"Lista filtrada: aparecen nombres de gente que ya murió.",
					"Hoy no habrá detenciones en el barrio. Pueden dormir.",
					"Quien entregue un nombre se salva de la lista.",
				],
				"truth": 0,
				"why": "La lista tenía errores que se veían a simple vista, y eso dice quién la hizo.",
			},
			"radio": [
				"La Voz: Hay traidores entre nosotros. Estén atentos.",
				"Vecino: Se llevaron a la señora de la esquina.",
				"Mando: Entreguen la lista al amanecer.",
			],
			"combat": {"time": 80, "enemies": 14, "heli": 2},
			"decision": {
				"title": "La lista",
				"text": "Te ponen una lista de nombres en las manos. Tú decides qué hacer con ella.",
				"options": [
					{"label": "Entregar la lista tal como está", "fx": {"permit": 1, "guilt": 2, "trust": -1},
						"result": "La entregas. A la mañana siguiente faltan cuatro vecinos."},
					{"label": "Quemar la lista", "fx": {"prevent": 1, "trust": 1, "hidden": 1},
						"result": "El papel arde. Alguien te vio hacerlo, y eso tendrá precio."},
					{"label": "Usar la lista para presionar a otros", "fx": {"escalate": 1, "pact": 1, "guilt": 1},
						"result": "Ganas poder. Y pierdes la posibilidad de volver a mirar a la gente a los ojos."},
				],
			},
			"infiltrator": {
				"type": "Informante que acusa a inocentes",
				"intro": "Alguien alimenta las listas con nombres para eliminar a quien lo incomoda.",
				"goal": "eliminar a quienes dudan",
				"suspects": [
					{"name": "Comisario Paredes", "clue": "Su lista de 'sospechosos' solo incluye a quien le debe favores.", "culprit": true},
					{"name": "Madre Rosalía", "clue": "Consuela a todos y se niega a firmar listas."},
					{"name": "Sargento Ibarra", "clue": "Aparece en cada detención y nadie sabe quién lo envía."},
				],
			},
		},
		# ---------------------------------------------------------------- 7
		{
			"title": "El desenlace",
			"time": "+1 AÑO · SÁBADO 06:00",
			"time_sub": "Un año después",
			"place": "El mismo barrio donde empezó todo",
			"env": _env(Color(0.7, 0.5, 0.36), Color(0.75, 0.55, 0.42), 0.012, Color(0.7, 0.58, 0.5),
				Color(1.0, 0.75, 0.5), 1.2, Color(0.5, 0.42, 0.38), Color(1.0, 0.85, 0.55), true, 6.0),
			"brief": "Volviste al lugar donde empezó todo. Hay gente que ya no está y otra que juró no volver a hablarte. Esta madrugada se decide quién manda de verdad.",
			"by": {
				"miliciano": "La misma azotea. Menos amigos. Más humo.",
				"colectivo": "Tu Jefe te cita en la cancha. Tienes que decidir de qué lado amaneces.",
				"soldado": "Tu sección quedó reducida. Llega una orden que lo cambia todo.",
				"pie": "Tu hija creció un año en este tiempo. Hoy tienes que protegerla otra vez.",
			},
			"variants": {
				"prevent": "La coalición que armaste aguanta, pero tiene grietas que todos conocen.",
				"permit": "El orden pactado se sostiene sobre gente cansada y una promesa que nadie revisa.",
				"escalate": "El país se endureció a tu alrededor. Cada calle tiene dueño y cada dueño, enemigos.",
			},
			"feed": {
				"msgs": [
					"Las fuerzas extranjeras se retiran hoy. El país queda a su suerte.",
					"Hay una reunión secreta entre mandos y emisarios esta madrugada.",
					"Los colectivos tomarán la plaza al amanecer.",
				],
				"truth": 1,
				"why": "La reunión explicaba todos los movimientos raros de las últimas horas.",
			},
			"radio": [
				"La Voz: Hoy se decide todo. No dejen sus puestos.",
				"Vecino: Se oyen motores en la avenida.",
				"Desconocido: Si quieres salir con vida, ven al puente.",
			],
			"combat": {"time": 100, "enemies": 16, "heli": 2},
			"decision": {
				"title": "Elección final",
				"text": "Todo lo que hiciste te trajo hasta aquí. Ahora decides cómo termina.",
				"options": [
					{"label": "Resistir hasta el final", "fx": {"escalate": 3},
						"result": "Te quedas, con quien quede. No hay vuelta atrás."},
					{"label": "Negociar una salida", "fx": {"prevent": 2, "permit": 1, "clarity": 1},
						"result": "Hablas con quien nadie quería hablar. Se abre una puerta pequeña."},
					{"label": "Entregar el control", "fx": {"permit": 3, "pact": 1},
						"result": "Bajas las armas. La gente te mira sin saber si agradecerte."},
				],
			},
			"infiltrator": {
				"type": "El Contacto",
				"intro": "Hubo un hilo que conectó todo: alguien que sabía quién hablaba con quién desde el principio.",
				"goal": "conectar a todos los bandos y decidir quién caía",
				"suspects": [
					{"name": "La Voz de la radio", "clue": "Sus órdenes siempre convienen a alguien más."},
					{"name": "Tu compañero de ronda", "clue": "Sabe cosas que nunca le contaste.", "culprit": true},
					{"name": "El que reparte la ayuda", "clue": "Siempre llega justo después de cada crisis."},
				],
			},
		},
	]


static func _route(s: Dictionary) -> String:
	var p: int = int(s.get("prevent", 0))
	var m: int = int(s.get("permit", 0))
	var e: int = int(s.get("escalate", 0))
	if p >= m and p >= e:
		return "prevent"
	if m >= e:
		return "permit"
	return "escalate"


## Líneas que reescriben la historia según lo que hiciste.
static func rewrite_lines(s: Dictionary) -> Array:
	var out: Array = []
	if int(s.get("wrongly", 0)) > 0:
		out.append("El barrio aún habla de la acusación injusta. Hay quien no te mira a los ojos.")
	if int(s.get("hidden", 0)) >= 2:
		out.append("Algo no cuadra: la información se filtra y nadie sabe por dónde.")
	elif int(s.get("hidden", 0)) == 0 and int(s.get("caught", 0)) >= 1:
		out.append("Tu red está limpia por ahora. Eso se nota.")
	if int(s.get("trust", 0)) >= 4:
		out.append("La gente te escucha. Eso es un poder y también una carga.")
	elif int(s.get("trust", 0)) <= -1:
		out.append("Te miran con recelo. Cada orden tuya se discute.")
	if int(s.get("clarity", 0)) >= 3:
		out.append("Aprendiste a desconfiar del primer mensaje que llega.")
	elif int(s.get("clarity", 0)) <= -2:
		out.append("Ya no sabes qué creer. Todo suena a trampa.")
	if int(s.get("pact", 0)) >= 2:
		out.append("Hay quien te ve como colaborador del bando extranjero.")
	if int(s.get("guilt", 0)) >= 3:
		out.append("Cargas con cosas que no le cuentas a nadie.")
	if int(s.get("civ", 0)) >= 3:
		out.append("Hay familias que te deben la vida.")
	if int(s.get("wounds", 0)) >= 1:
		out.append("Todavía te duele donde caíste herido.")
	if out.size() > 4:
		out = out.slice(0, 4)
	return out


## Texto del salto de tiempo entre capítulos.
static func between_text(i: int, s: Dictionary) -> String:
	if i == 0:
		return ""
	var ch: Dictionary = chapters()[i]
	var v: Dictionary = ch["variants"]
	var parts: Array = []
	if v.has(_route(s)):
		parts.append(str(v[_route(s)]))
	for l in rewrite_lines(s):
		parts.append(str(l))
	return "\n\n".join(PackedStringArray(parts))


static func ending(s: Dictionary) -> Dictionary:
	var route: String = _route(s)
	var trust: int = int(s.get("trust", 0))
	var hidden: int = int(s.get("hidden", 0))
	var clarity: int = int(s.get("clarity", 0))
	var pact: int = int(s.get("pact", 0))
	var guilt: int = int(s.get("guilt", 0))
	var title: String = ""
	var text: String = ""
	if route == "prevent":
		if hidden >= 3:
			title = "Purga interna"
			text = "Ganaste tiempo, pero perdiste a tus aliados. Los infiltrados que dejaste correr terminaron decidiendo quién cae y quién sobrevive."
		elif trust >= 3 and hidden <= 1:
			title = "Tregua frágil"
			text = "Entre alianzas, verificaciones y mucha cautela, el país no se rompió del todo. La tregua es frágil, pero hay gente viva que sin ti no lo estaría."
		else:
			title = "Traición posterior"
			text = "La coalición aguantó hasta que uno de los tuyos, el que menos pensabas, abrió una puerta. La paz que armaste se quebró desde adentro."
	elif route == "permit":
		if pact >= 2 and guilt <= 2:
			title = "Transición pactada"
			text = "Aceptaste el pacto. Hay luz, comida y orden, bajo supervisión de otros. Unos te llaman realista; otros, colaborador."
		elif clarity <= 0:
			title = "Pueblo desencantado"
			text = "Nadie supo qué creer y todos terminaron cansados. El poder cambió de manos mientras la gente miraba pantallas. El silencio se volvió costumbre."
		else:
			title = "Resistencia clandestina"
			text = "Callaste en público y organizaste en secreto. Los barrios ya no confían en nadie, pero quedan células que no se rindieron."
	else:
		if hidden >= 3:
			title = "Colapso interno"
			text = "La resistencia dura dependía de una confianza que ya no existía. Se rompió desde adentro, entre acusaciones y traiciones."
		elif clarity >= 2 and trust >= 3:
			title = "Retirada negociada"
			text = "Tu resistencia costó caro, pero obligó a todos a sentarse a negociar. Hay retirada y hay cuentas pendientes."
		else:
			title = "Guerra sin fin"
			text = "Resistir sin aliados convirtió el conflicto en un desgaste. Cada barrio es una trinchera y cada familia, una baja posible. Nadie sabe cuándo termina."
	var cap: String = ""
	if int(s.get("captured", 1)) == 1:
		cap = "El Presidente fue sacado del país por la fuerza y será juzgado lejos de su tierra. "
	else:
		cap = "La captura nunca ocurrió, pero el país ya no es el mismo. "
	return {"title": title, "text": cap + text}

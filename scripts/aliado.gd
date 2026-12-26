class_name Aliado
extends Node3D
## Defensor del barrio (milicia, colectivo o gente común): dispara a los drones y grita consignas.

const GRITOS := {
	"milicia": ["¡Aquí no pasan!", "¡Firmes, defendemos la patria!", "¡Cúbranse, vienen por el este!", "¡Fuego, fuego!", "¡Tumba esa mierda!"],
	"colectivo": ["¡Este barrio es nuestro!", "¡Tumba esa mierda, mi pana!", "¡No nos vamos a dejar!", "¡Por la calle, por la calle!"],
	"eeuu": ["¡Apoyo estadounidense, cubran el flanco!", "¡Contacto al frente, fuego!", "¡Estamos con ustedes, vamos!", "¡Aire en camino, aguanten!"],
	"gente": ["¡Defendamos nuestra casa!", "¡Que viva Venezuela!", "¡Fuera de aquí!", "¡Ayuda, vienen más!", "¡Aaah, cuidado!"],
}

var rol := "milicia"
var indice := 0
var cd := 1.0
var grito_t := 4.0
var t := 0.0


func setup(r: String, k: int) -> void:
	rol = r
	indice = k
	cd = randf_range(0.4, 1.6)
	grito_t = randf_range(2.0, 7.0)
	t_estado = randf_range(1.0, 4.0)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _pieza(mesh: Mesh, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	add_child(mi)
	return mi


var humano: Node3D
var t_tiro := 0.0
var destino := Vector3.ZERO
var estado := "cubierto"
var t_estado := 0.0
var cd_misil := 4.0
const VEL := 4.2


func _ready() -> void:
	var col_h := Color(0.3, 0.38, 0.22)
	var rol_h := "Miliciano" if indice % 2 == 0 else "Militar"
	var arma_h := "q"
	if rol == "colectivo":
		col_h = Color(0.14, 0.14, 0.17)
		rol_h = "Colectivo"
		arma_h = "j"
	elif rol == "gente":
		col_h = Color(0.3 + 0.1 * float(indice % 3), 0.42, 0.62 - 0.1 * float(indice % 3))
		rol_h = "Civil"
		arma_h = "k"
	if rol == "eeuu":
		col_h = Color(0.55, 0.49, 0.35)
		rol_h = "Soldado EEUU"
	if arma_h == "q":
		arma_h = "r"
	humano = Modelos.humano(col_h, rol_h, arma_h, rol == "milicia", true)
	if humano != null:
		add_child(humano)
		Modelos.anim(humano, "Crouch_Idle", 0.0)
		return
	var ropa := Color(0.3, 0.38, 0.22)
	var gorro := Color(0.75, 0.12, 0.12)
	if rol == "colectivo":
		ropa = Color(0.12, 0.12, 0.14)
		gorro = Color(0.9, 0.55, 0.1)
	elif rol == "gente":
		ropa = Color(0.25 + 0.1 * float(indice % 3), 0.4, 0.6 - 0.1 * float(indice % 3))
		gorro = Color(0.85, 0.8, 0.7)
	var torso := CapsuleMesh.new()
	torso.radius = 0.28
	torso.height = 1.0
	_pieza(torso, Vector3(0, 1.0, 0), ropa)
	var cab := SphereMesh.new()
	cab.radius = 0.19
	cab.height = 0.38
	_pieza(cab, Vector3(0, 1.7, 0), Color(0.72, 0.52, 0.4))
	var sombrero := BoxMesh.new()
	sombrero.size = Vector3(0.4, 0.09, 0.4)
	_pieza(sombrero, Vector3(0, 1.88, 0), gorro)
	if rol == "colectivo":
		var bufanda := BoxMesh.new()
		bufanda.size = Vector3(0.36, 0.16, 0.36)
		_pieza(bufanda, Vector3(0, 1.52, 0), Color(0.9, 0.55, 0.1))
	var pierna := BoxMesh.new()
	pierna.size = Vector3(0.17, 0.7, 0.19)
	_pieza(pierna, Vector3(-0.11, 0.36, 0), Color(0.1, 0.1, 0.12))
	_pieza(pierna, Vector3(0.11, 0.36, 0), Color(0.1, 0.1, 0.12))
	var arma := BoxMesh.new()
	arma.size = Vector3(0.1, 0.12, 0.7 if rol != "gente" else 0.35)
	_pieza(arma, Vector3(0.25, 1.15, -0.35), Color(0.08, 0.08, 0.1))
	var brazo := BoxMesh.new()
	brazo.size = Vector3(0.11, 0.11, 0.5)
	_pieza(brazo, Vector3(0.25, 1.2, -0.2), ropa)


func _buscar() -> Node3D:
	var mejor: Node3D = null
	var md := 46.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var n3 := e as Node3D
		if n3 == null:
			continue
		var d: float = n3.global_position.distance_to(global_position)
		if d < md:
			md = d
			mejor = n3
	return mejor


func _elegir_cubierta(w: Node, amenaza: Vector3) -> void:
	var lista: Array = w.get("cubiertas")
	if lista == null or lista.is_empty():
		return
	var centro: Vector3 = Vector3.ZERO
	var jug: Variant = w.get("player")
	if jug != null:
		centro = (jug as Node3D).global_position
	var elegido := Vector3.ZERO
	var hay := false
	for _i in 8:
		var c: Vector3 = lista[randi() % lista.size()]
		if Vector2(c.x - centro.x, c.z - centro.z).length() < 24.0 and global_position.distance_to(c) > 3.0:
			elegido = c
			hay = true
			break
	if not hay:
		return
	var detras: Vector3 = Vector3(elegido.x - amenaza.x, 0.0, elegido.z - amenaza.z)
	if detras.length() < 0.1:
		detras = Vector3(0, 0, 1)
	destino = elegido + detras.normalized() * 1.7
	destino.y = 0.0
	estado = "moviendo"


func _buscar_aereo() -> Node3D:
	var mejor: Node3D = null
	var md := 95.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or en.kind == "drone":
			continue
		var d: float = en.global_position.distance_to(global_position)
		if d < md:
			md = d
			mejor = en
	return mejor


func _process(delta: float) -> void:
	var w: Node = get_parent()
	if w == null or bool(w.get("idle")):
		return
	t += delta
	var objetivo: Node3D = _buscar()
	var amenaza: Vector3 = global_position + Vector3(0, 0, -10)
	if objetivo != null:
		amenaza = objetivo.global_position

	# Moverse entre barricadas y agacharse tras ellas
	t_estado -= delta
	if estado == "moviendo":
		var hacia: Vector3 = Vector3(destino.x - global_position.x, 0.0, destino.z - global_position.z)
		if hacia.length() < 0.4:
			estado = "cubierto"
			t_estado = randf_range(6.0, 11.0)
		else:
			var paso: Vector3 = hacia.normalized() * VEL * delta
			global_position += paso
			look_at(global_position + hacia.normalized(), Vector3.UP)
			if humano != null:
				Modelos.anim(humano, "Jog_Fwd", 0.2)
	elif t_estado <= 0.0:
		_elegir_cubierta(w, amenaza)
		t_estado = 2.0

	if estado != "moviendo" and objetivo != null:
		if Vector2(amenaza.x - global_position.x, amenaza.z - global_position.z).length() > 0.5:
			look_at(Vector3(amenaza.x, global_position.y, amenaza.z), Vector3.UP)
	if objetivo != null:
		cd -= delta
		if cd <= 0.0:
			cd = randf_range(0.9, 1.7)
			w.call("disparo_aliado", global_position + Vector3(0, 1.2, 0), objetivo)
			if humano != null:
				t_tiro = 0.4
				Modelos.anim(humano, "Pistol_Shoot", 0.05)

	# Los milicianos lanzan misiles contra helicópteros y el Dron Nodriza
	if rol == "milicia" or rol == "eeuu":
		cd_misil -= delta
		if cd_misil <= 0.0:
			var aereo: Node3D = _buscar_aereo()
			if aereo != null:
				cd_misil = randf_range(7.0, 11.0)
				w.call("lanzar_misil", global_position + Vector3(0, 1.6, 0), aereo)
				var frase: String = ["¡Tumba esa mierda!", "¡Misil al helicóptero!", "¡Tumba esa mierda!"][randi() % 3]
				Voz.grito(frase, "%s %d" % [rol, indice], true)
				var hud_n: Node = get_tree().get_first_node_in_group("hud")
				if hud_n != null and hud_n.has_method("aviso"):
					hud_n.call("aviso", frase)
			else:
				cd_misil = 1.5

	t_tiro = maxf(t_tiro - delta, 0.0)
	if humano != null and t_tiro <= 0.0 and estado != "moviendo":
		Modelos.anim(humano, "Crouch_Idle", 0.25)
	grito_t -= delta
	if grito_t <= 0.0:
		grito_t = randf_range(5.0, 10.0)
		var frases: Array = GRITOS[rol]
		Voz.grito(str(frases[randi() % frases.size()]), "%s %d" % [rol, indice])

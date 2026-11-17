class_name Aliado
extends Node3D
## Defensor del barrio (milicia, colectivo o gente común): dispara a los drones y grita consignas.

const GRITOS := {
	"milicia": ["¡Aquí no pasan!", "¡Firmes, defendemos la patria!", "¡Cúbranse, vienen por el este!", "¡Fuego, fuego!"],
	"colectivo": ["¡Este barrio es nuestro!", "¡Tumben ese dron, mi pana!", "¡No nos vamos a dejar!", "¡Por la calle, por la calle!"],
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


func _ready() -> void:
	var col_h := Color(0.3, 0.38, 0.22)
	var rol_h := "Miliciano"
	var arma_h := "q"
	if rol == "colectivo":
		col_h = Color(0.14, 0.14, 0.17)
		rol_h = "Colectivo"
		arma_h = "j"
	elif rol == "gente":
		col_h = Color(0.3 + 0.1 * float(indice % 3), 0.42, 0.62 - 0.1 * float(indice % 3))
		rol_h = "Civil"
		arma_h = "k"
	if arma_h == "q":
		arma_h = "r"
	humano = Modelos.humano(col_h, rol_h, arma_h)
	if humano != null:
		add_child(humano)
		Modelos.anim(humano, "Pistol_Idle_Loop", 0.0)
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


func _process(delta: float) -> void:
	var w: Node = get_parent()
	if w == null or bool(w.get("idle")):
		return
	t += delta
	var objetivo: Node3D = _buscar()
	if objetivo != null:
		var p: Vector3 = objetivo.global_position
		if Vector2(p.x - global_position.x, p.z - global_position.z).length() > 0.5:
			look_at(Vector3(p.x, global_position.y, p.z), Vector3.UP)
		cd -= delta
		if cd <= 0.0:
			cd = randf_range(0.9, 1.7)
			w.call("disparo_aliado", global_position + Vector3(0, 1.2, 0), objetivo)
			if humano != null:
				t_tiro = 0.4
				Modelos.anim(humano, "Pistol_Shoot", 0.05)
	t_tiro = maxf(t_tiro - delta, 0.0)
	if humano != null and t_tiro <= 0.0:
		Modelos.anim(humano, "Pistol_Idle_Loop", 0.2)
	grito_t -= delta
	if grito_t <= 0.0:
		grito_t = randf_range(5.0, 10.0)
		var frases: Array = GRITOS[rol]
		Voz.grito(str(frases[randi() % frases.size()]), "%s %d" % [rol, indice])

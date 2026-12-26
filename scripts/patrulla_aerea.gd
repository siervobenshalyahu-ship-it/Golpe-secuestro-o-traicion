class_name PatrullaAerea
extends Node3D
## Helicóptero o dron de adorno que da vueltas sobre el jugador en Caracas (rotor girando).

var centro: Node3D = null
var radio := 160.0
var altura := 90.0
var vel := 0.12        # rad/s
var ang := 0.0
var rotor: Node3D = null
var gira_y := true
var ataca := false              # aliado: dispara a los enemigos
var mundo: Node = null
var alcance := 80.0
var cd := 1.0
var cd_misil := 6.0
var con_misil := false


static func crear(nombre: String, escala: float, giro: float) -> PatrullaAerea:
	var m: Node3D = Modelos.vehiculo(nombre)
	if m == null:
		return null
	var p := PatrullaAerea.new()
	m.scale = Vector3(escala, escala, escala)
	# El Bell mira hacia +Z en su archivo: se gira para que el morro vaya adelante (-Z)
	m.rotation.y = giro
	p.add_child(m)
	p.rotor = Modelos.rotor_principal(m)
	return p


## Etiqueta verde sobre el aparato aliado
func marcar_aliado() -> void:
	add_to_group("aliados_aereos")
	var l := Label3D.new()
	l.text = "ALIADO"
	l.font_size = 40
	l.pixel_size = 0.012
	l.modulate = Color(0.3, 1.0, 0.45)
	l.outline_size = 8
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 3.2, 0)
	add_child(l)


func _process(delta: float) -> void:
	if centro == null or not is_instance_valid(centro):
		return
	ang += vel * delta
	var c: Vector3 = centro.global_position
	var pos := Vector3(c.x + cos(ang) * radio, c.y + altura + sin(ang * 3.0) * 4.0, c.z + sin(ang) * radio)
	var sig := Vector3(c.x + cos(ang + 0.05) * radio, pos.y, c.z + sin(ang + 0.05) * radio)
	global_position = pos
	if sig.distance_to(pos) > 0.01:
		look_at(sig, Vector3.UP)
	if rotor != null:
		rotor.rotation.y += delta * 28.0
	if ataca and mundo != null and is_instance_valid(mundo) and not bool(mundo.get("idle")):
		_combatir(delta)


func _combatir(delta: float) -> void:
	var mejor: Node3D = null
	var md := alcance
	for e in get_tree().get_nodes_in_group("enemies"):
		var n3 := e as Node3D
		if n3 == null or bool(e.get("dead")):
			continue
		var d: float = n3.global_position.distance_to(global_position)
		if d < md:
			md = d
			mejor = n3
	if mejor == null:
		return
	cd -= delta
	if cd <= 0.0:
		cd = randf_range(0.4, 0.8)
		mundo.call("disparo_aliado", global_position + Vector3(0, -0.5, 0), mejor)
	if con_misil:
		cd_misil -= delta
		if cd_misil <= 0.0:
			cd_misil = randf_range(8.0, 12.0)
			if str(mejor.get("kind")) != "drone":
				mundo.call("lanzar_misil", global_position + Vector3(0, -1.0, 0), mejor)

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

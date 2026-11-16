class_name AntiAereo
extends Node3D
## Batería antiaérea: apunta a los helicópteros (y al Dron Nodriza), dispara trazadoras y los derriba.

var torre: Node3D
var cd := 1.0
var rng := RandomNumberGenerator.new()


func _mat(c: Color, em: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if em > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = em
	return m


func _pieza(padre: Node3D, mesh: Mesh, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	padre.add_child(mi)
	return mi


func _ready() -> void:
	rng.randomize()
	var verde := Color(0.25, 0.32, 0.2)
	var base := CylinderMesh.new()
	base.top_radius = 1.3
	base.bottom_radius = 1.5
	base.height = 0.8
	_pieza(self, base, Vector3(0, 0.4, 0), verde)
	# Sacos de arena alrededor
	var saco := BoxMesh.new()
	saco.size = Vector3(1.0, 0.5, 0.5)
	for k in 10:
		var a: float = TAU * float(k) / 10.0
		var s: MeshInstance3D = _pieza(self, saco, Vector3(cos(a) * 2.1, 0.25, sin(a) * 2.1), Color(0.55, 0.48, 0.32))
		s.rotation.y = -a + PI * 0.5
	torre = Node3D.new()
	torre.position = Vector3(0, 1.2, 0)
	add_child(torre)
	var caja := BoxMesh.new()
	caja.size = Vector3(1.4, 0.8, 1.6)
	_pieza(torre, caja, Vector3(0, 0, 0), verde.lightened(0.1))
	var canon_mesh := CylinderMesh.new()
	canon_mesh.top_radius = 0.07
	canon_mesh.bottom_radius = 0.09
	canon_mesh.height = 2.6
	for sx in [-0.3, 0.3]:
		var c: MeshInstance3D = _pieza(torre, canon_mesh, Vector3(sx, 0.15, -1.6), Color(0.08, 0.08, 0.1))
		c.rotation.x = PI * 0.5


func _buscar() -> Node3D:
	var mejor: Node3D = null
	var md := 85.0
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
	var objetivo: Node3D = _buscar()
	if objetivo == null:
		return
	var p: Vector3 = objetivo.global_position
	if p.distance_to(torre.global_position) > 1.0:
		torre.look_at(p, Vector3.UP)
	cd -= delta
	if cd <= 0.0:
		cd = 0.45
		var boca: Vector3 = torre.global_position + (-torre.global_transform.basis.z) * 2.6
		w.call("disparo_antiaereo", boca, objetivo)

class_name Tanque
extends Node3D
## Tanque del ejército venezolano (aliado): gira la torreta hacia el enemigo más cercano y dispara obuses.

var torreta: Node3D
var punta: Node3D
var espera := 2.5
var destello: MeshInstance3D


func _mat(c: Color, em: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if em > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = em
	return m


func _caja(padre: Node3D, tam: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat(c)
	mi.position = pos
	padre.add_child(mi)
	return mi


func _ready() -> void:
	var verde := Color(0.2, 0.27, 0.15)
	var oscuro := Color(0.07, 0.07, 0.08)
	# Casco y orugas
	_caja(self, Vector3(3.0, 0.8, 5.6), Vector3(0, 0.95, 0), verde)
	_caja(self, Vector3(2.8, 0.25, 1.8), Vector3(0, 1.25, -2.5), verde)
	for lado in [-1.0, 1.0]:
		_caja(self, Vector3(0.85, 0.95, 6.4), Vector3(lado * 1.85, 0.55, 0), oscuro)
		_caja(self, Vector3(0.95, 0.25, 6.0), Vector3(lado * 1.85, 1.1, 0), verde)
		for k in 5:
			var rm := CylinderMesh.new()
			rm.top_radius = 0.42
			rm.bottom_radius = 0.42
			rm.height = 0.9
			var rueda := MeshInstance3D.new()
			rueda.mesh = rm
			rueda.material_override = _mat(Color(0.14, 0.14, 0.15))
			rueda.rotation.z = PI * 0.5
			rueda.position = Vector3(lado * 1.85, 0.5, -2.4 + float(k) * 1.2)
			add_child(rueda)
	# Torreta y cañón
	torreta = Node3D.new()
	torreta.position = Vector3(0, 1.35, 0.3)
	add_child(torreta)
	_caja(torreta, Vector3(2.3, 0.85, 2.8), Vector3(0, 0.42, 0), verde)
	_caja(torreta, Vector3(1.0, 0.18, 1.0), Vector3(0.5, 0.94, 0.5), Color(0.15, 0.2, 0.11))
	_caja(torreta, Vector3(0.7, 0.55, 0.5), Vector3(0, 0.45, -1.5), Color(0.17, 0.23, 0.13))
	var cm := CylinderMesh.new()
	cm.top_radius = 0.13
	cm.bottom_radius = 0.15
	cm.height = 4.4
	var cano := MeshInstance3D.new()
	cano.mesh = cm
	cano.material_override = _mat(Color(0.12, 0.14, 0.11))
	cano.rotation.x = PI * 0.5
	cano.position = Vector3(0, 0.45, -3.5)
	torreta.add_child(cano)
	punta = Node3D.new()
	punta.position = Vector3(0, 0.45, -5.75)
	torreta.add_child(punta)
	var fm := SphereMesh.new()
	fm.radius = 0.45
	fm.height = 0.9
	destello = MeshInstance3D.new()
	destello.mesh = fm
	destello.material_override = _mat(Color(1.0, 0.7, 0.2), 6.0)
	destello.visible = false
	punta.add_child(destello)
	# Franjas con los colores de la bandera en los costados de la torreta
	var cols: Array = [Color(0.98, 0.8, 0.05), Color(0.05, 0.2, 0.65), Color(0.8, 0.07, 0.07)]
	for lado in [-1.0, 1.0]:
		for fi in 3:
			_caja(torreta, Vector3(0.04, 0.18, 0.5), Vector3(lado * 1.17, 0.5, -0.5 + float(fi) * 0.5), cols[fi])
	# Colisión
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.0, 2.2, 6.4)
	cs.shape = bs
	cs.position = Vector3(0, 1.1, 0)
	sb.add_child(cs)
	add_child(sb)


func _process(delta: float) -> void:
	var w: Node = get_parent()
	if w == null or not w.has_method("lanzar_misil"):
		return
	espera -= delta
	var mejor: Node3D = null
	var md := 80.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var n3 := e as Node3D
		if n3 == null:
			continue
		var d: float = n3.global_position.distance_to(global_position)
		if d < md:
			md = d
			mejor = n3
	if mejor == null:
		return
	var v: Vector3 = mejor.global_position - torreta.global_position
	var objetivo_yaw: float = atan2(-v.x, -v.z) - global_rotation.y
	torreta.rotation.y = lerp_angle(torreta.rotation.y, objetivo_yaw, clampf(2.5 * delta, 0.0, 1.0))
	var falta: float = absf(angle_difference(torreta.rotation.y, objetivo_yaw))
	if espera <= 0.0 and falta < 0.2:
		espera = randf_range(3.2, 4.8)
		w.call("lanzar_misil", punta.global_position, mejor)
		destello.visible = true
		var tw := destello.create_tween()
		tw.tween_interval(0.1)
		tw.tween_callback(func(): destello.visible = false)

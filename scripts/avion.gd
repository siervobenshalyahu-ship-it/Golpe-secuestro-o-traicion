class_name Avion
extends Node3D
## Caza de la Aviación Militar Bolivariana (tipo Su-30) que cruza el cielo dejando humo tricolor.

var dir := Vector3.FORWARD
var vel := 62.0
var vida := 6.0


func _mat(c: Color, em: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	if em > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = em
	return m


func _caja(tam: Vector3, pos: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, em: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat(c, em)
	mi.position = pos
	mi.rotation = rot
	add_child(mi)
	return mi


func _ready() -> void:
	var gris := Color(0.45, 0.5, 0.56)
	var oscuro := Color(0.25, 0.28, 0.33)
	# Fuselaje con la nariz hacia -Z
	_caja(Vector3(1.3, 1.0, 11.0), Vector3(0, 0, 0), gris)
	var nm := CylinderMesh.new()
	nm.top_radius = 0.0
	nm.bottom_radius = 0.65
	nm.height = 3.2
	var nariz := MeshInstance3D.new()
	nariz.mesh = nm
	nariz.material_override = _mat(gris)
	nariz.rotation.x = -PI * 0.5
	nariz.position = Vector3(0, 0, -7.0)
	add_child(nariz)
	_caja(Vector3(0.8, 0.5, 2.4), Vector3(0, 0.65, -2.6), Color(0.1, 0.2, 0.3))
	# Alas
	_caja(Vector3(13.0, 0.18, 4.2), Vector3(0, -0.1, 1.2), gris)
	_caja(Vector3(5.0, 0.15, 2.2), Vector3(0, 0.0, -3.0), oscuro)
	# Deriva doble y estabilizadores
	for lado in [-1.0, 1.0]:
		_caja(Vector3(0.18, 2.2, 1.9), Vector3(lado * 1.3, 1.2, 4.0), oscuro, Vector3(0, 0, lado * -0.25))
		_caja(Vector3(3.0, 0.15, 1.6), Vector3(lado * 2.4, 0, 5.0), oscuro)
		# Tobera con fuego
		var tm := CylinderMesh.new()
		tm.top_radius = 0.42
		tm.bottom_radius = 0.34
		tm.height = 0.7
		var tobera := MeshInstance3D.new()
		tobera.mesh = tm
		tobera.material_override = _mat(Color(1.0, 0.55, 0.15), 4.0)
		tobera.rotation.x = PI * 0.5
		tobera.position = Vector3(lado * 0.5, 0, 5.6)
		add_child(tobera)
	# Franjas amarilla, azul y roja en las alas
	var cols: Array = [Color(0.98, 0.8, 0.05), Color(0.05, 0.2, 0.65), Color(0.8, 0.07, 0.07)]
	for lado in [-1.0, 1.0]:
		for fi in 3:
			_caja(Vector3(0.9, 0.02, 0.5), Vector3(lado * 4.2, 0.0, 0.2 + float(fi) * 0.5), cols[fi])
	# Humo tricolor desde las puntas y el centro
	for fi in 3:
		var ps := CPUParticles3D.new()
		ps.local_coords = false
		ps.amount = 36
		ps.lifetime = 3.2
		ps.direction = Vector3.UP
		ps.spread = 6.0
		ps.initial_velocity_min = 0.1
		ps.initial_velocity_max = 0.4
		ps.gravity = Vector3.ZERO
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		ps.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(cols[fi].r, cols[fi].g, cols[fi].b, 0.8)
		ps.material_override = mat
		ps.position = Vector3((float(fi) - 1.0) * 0.9, 0, 6.2)
		add_child(ps)
	scale = Vector3(1.4, 1.4, 1.4)


func _process(delta: float) -> void:
	vida -= delta
	global_position += dir * vel * delta
	if vida <= 0.0:
		queue_free()

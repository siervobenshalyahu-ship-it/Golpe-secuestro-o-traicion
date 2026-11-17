class_name Misil
extends Node3D
## Misil portátil: persigue a un helicóptero o al Dron Nodriza, deja estela de humo y explota al impactar.

var objetivo: Node3D
var vel := 27.0
var vida := 7.0
var edad := 0.0


func _mat(c: Color, em: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	if em > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = em
	return m


func _ready() -> void:
	# Cuerpo (eje a lo largo de -Z), punta y llama
	var cuerpo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.07
	cm.height = 0.9
	cuerpo.mesh = cm
	cuerpo.material_override = _mat(Color(0.85, 0.85, 0.8))
	cuerpo.rotation.x = PI * 0.5
	add_child(cuerpo)
	var punta := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.0
	pm.bottom_radius = 0.07
	pm.height = 0.25
	punta.mesh = pm
	punta.material_override = _mat(Color(0.8, 0.15, 0.1))
	punta.rotation.x = -PI * 0.5
	punta.position = Vector3(0, 0, -0.55)
	add_child(punta)
	var llama := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.12
	lm.height = 0.3
	llama.mesh = lm
	llama.material_override = _mat(Color(1.0, 0.6, 0.15), 5.0)
	llama.position = Vector3(0, 0, 0.5)
	add_child(llama)
	# Estela de humo que se queda en el aire
	var ps := CPUParticles3D.new()
	ps.local_coords = false
	ps.amount = 40
	ps.lifetime = 1.4
	ps.direction = Vector3.UP
	ps.spread = 20.0
	ps.initial_velocity_min = 0.2
	ps.initial_velocity_max = 0.8
	ps.gravity = Vector3(0, 0.4, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	ps.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ps.material_override = mat
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.7, 0.9))
	g.set_color(1, Color(0.7, 0.7, 0.7, 0.0))
	ps.color_ramp = g
	ps.position = Vector3(0, 0, 0.6)
	add_child(ps)


func _process(delta: float) -> void:
	edad += delta
	vida -= delta
	var w: Node = get_parent()
	if vida <= 0.0 or objetivo == null or not is_instance_valid(objetivo):
		if w != null and w.has_method("spawn_explosion"):
			w.call("spawn_explosion", global_position, 2.5)
		queue_free()
		return
	var hacia: Vector3 = objetivo.global_position - global_position
	var dir: Vector3 = hacia.normalized()
	var fwd: Vector3 = -global_transform.basis.z
	# Primero sube un poco, luego persigue con giro limitado
	var giro: float = 1.2 if edad < 0.5 else 3.6
	var nuevo: Vector3 = fwd.slerp(dir, clampf(giro * delta, 0.0, 1.0)).normalized()
	if edad < 0.5:
		nuevo = (nuevo + Vector3(0, 0.35, 0)).normalized()
	var arriba: Vector3 = Vector3.UP
	if absf(nuevo.y) > 0.98:
		arriba = Vector3.RIGHT
	look_at(global_position + nuevo, arriba)
	global_position += nuevo * vel * delta
	if hacia.length() < 3.0:
		if w != null and w.has_method("spawn_explosion"):
			w.call("spawn_explosion", global_position, 5.0)
		if objetivo.has_method("take_damage"):
			var en := objetivo as Enemy
			objetivo.call("take_damage", 55.0 if (en != null and en.kind == "boss") else 130.0)
		queue_free()

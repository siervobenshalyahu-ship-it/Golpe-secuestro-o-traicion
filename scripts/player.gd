class_name Player
extends CharacterBody3D
## Jugador en tercera persona (cámara sobre el hombro). Todo el modelo se arma por código.

signal hp_changed(hp: float, max_hp: float)
signal damaged
signal died
signal estado(armor: float, ammo: float, misiles: int)

const GRAVITY := 22.0
const SALTO := 8.4          # impulso del salto (≈1,6 m de altura)
const ALCANCE_TREPAR := 2.6  # altura máxima de un borde al que se puede trepar
const MAX_VIDA := 100.0
const MAX_CHALECO := 100.0
const MAX_BALAS := 100.0
const MAX_MISILES := 5

var max_hp := 100.0
var hp := 100.0
var speed := 6.0
var dmg_mult := 1.0
var regen := 0.0
var color := Color(0.8, 0.2, 0.2)
var role := ""
var emp_cd := 0.0
var escala_dano := 1.0
var armor := 0.0
var ammo := 100.0
var misiles := 3
var misil_cd := 0.0
var sin_balas_t := 0.0

var controls_enabled := false
var alive := true
var crouching := false
var firing := false
var move_input := Vector2.ZERO
var look_delta := Vector2.ZERO
var yaw := 0.0
var pitch := -0.18

var cam_rig: Node3D
var pitch_node: Node3D
var spring: SpringArm3D
var camera: Camera3D
var body_root: Node3D
var muzzle: Node3D
var flash_mesh: MeshInstance3D
var fire_cd := 0.0
var walk_t := 0.0
var pierna_i: Node3D
var humano: Node3D
var t_disparo := 0.0
var pierna_d: Node3D

# Parkour
var coyote := 0.0
var salto_buf := 0.0
var trepando := false
var t_accion := 0.0
var enfriar_trepar := 0.0
var en_aire := false
var vel_caida := 0.0
var corriendo := false


func setup(p: Dictionary) -> void:
	# La vida llega como maximo a 100%; la resistencia de cada personaje se aplica al dano recibido.
	max_hp = MAX_VIDA
	hp = max_hp
	escala_dano = MAX_VIDA / maxf(float(p["hp"]), 1.0)
	speed = 6.0 * float(p["speed"])
	dmg_mult = float(p["dmg"])
	regen = float(p.get("regen", 0.0))
	color = p["color"]
	role = str(p.get("role", ""))


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	_build_body()
	_build_camera()


# ------------------------------------------------------------------ modelo
func _mat(c: Color, emissive: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissive
	return m


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_body() -> void:
	body_root = Node3D.new()
	add_child(body_root)
	# Personaje animado (Quaternius) con arma de Kenney; si no está, se usa el cuerpo de cajas
	var h: Node3D = Modelos.humano(color, role, "r")
	if h != null:
		humano = h
		body_root.add_child(h)
		Modelos.anim(h, "Pistol_Idle", 0.0)
		muzzle = Node3D.new()
		muzzle.position = Vector3(0.12, 1.3, -0.9)
		body_root.add_child(muzzle)
		var fm0 := SphereMesh.new()
		fm0.radius = 0.12
		fm0.height = 0.24
		flash_mesh = _mesh(body_root, fm0, Vector3(0.12, 1.3, -0.95), _mat(Color(1.0, 0.85, 0.3), 5.0))
		flash_mesh.visible = false
		return
	var cloth := _mat(color)
	var dark := _mat(Color(0.12, 0.13, 0.15))
	var vest := _mat(Color(0.18, 0.2, 0.22))
	var skin := _mat(Color(0.75, 0.55, 0.42))
	var boot := _mat(Color(0.05, 0.05, 0.06))
	var metal := _mat(Color(0.1, 0.1, 0.12))
	metal.metallic = 0.6

	# Torso, chaleco y mochila
	var torso := CapsuleMesh.new()
	torso.radius = 0.3
	torso.height = 1.0
	_mesh(body_root, torso, Vector3(0, 1.0, 0), cloth)
	var chaleco := BoxMesh.new()
	chaleco.size = Vector3(0.66, 0.55, 0.42)
	_mesh(body_root, chaleco, Vector3(0, 1.1, 0), vest)
	var mochila := BoxMesh.new()
	mochila.size = Vector3(0.42, 0.5, 0.2)
	_mesh(body_root, mochila, Vector3(0, 1.1, 0.3), dark)

	# Cabeza
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.4
	_mesh(body_root, head, Vector3(0, 1.72, 0), skin)
	var gafas := BoxMesh.new()
	gafas.size = Vector3(0.34, 0.07, 0.06)
	_mesh(body_root, gafas, Vector3(0, 1.75, -0.18), _mat(Color(0.05, 0.05, 0.08)))

	# Gorro o casco según el personaje
	if role == "Miliciano":
		var boina := CylinderMesh.new()
		boina.top_radius = 0.26
		boina.bottom_radius = 0.22
		boina.height = 0.1
		var bn: MeshInstance3D = _mesh(body_root, boina, Vector3(0.04, 1.9, 0), _mat(Color(0.7, 0.1, 0.1)))
		bn.rotation.z = 0.15
	elif role == "Colectivo":
		var casco := SphereMesh.new()
		casco.radius = 0.25
		casco.height = 0.4
		_mesh(body_root, casco, Vector3(0, 1.8, 0), _mat(Color(0.05, 0.05, 0.06)))
		var bufanda := BoxMesh.new()
		bufanda.size = Vector3(0.4, 0.18, 0.4)
		_mesh(body_root, bufanda, Vector3(0, 1.55, 0), _mat(Color(0.85, 0.5, 0.1)))
	elif role == "Soldado del ejército":
		var cs := SphereMesh.new()
		cs.radius = 0.26
		cs.height = 0.42
		_mesh(body_root, cs, Vector3(0, 1.82, 0), _mat(Color(0.22, 0.32, 0.18)))
	else:
		var gorra := BoxMesh.new()
		gorra.size = Vector3(0.46, 0.12, 0.46)
		_mesh(body_root, gorra, Vector3(0, 1.9, 0), _mat(Color(0.2, 0.4, 0.75)))
		var visera := BoxMesh.new()
		visera.size = Vector3(0.36, 0.04, 0.22)
		_mesh(body_root, visera, Vector3(0, 1.86, -0.3), _mat(Color(0.2, 0.4, 0.75)))

	# Piernas y botas
	var muslo := CapsuleMesh.new()
	muslo.radius = 0.1
	muslo.height = 0.78
	var bota := BoxMesh.new()
	bota.size = Vector3(0.2, 0.14, 0.32)
	pierna_i = Node3D.new()
	pierna_i.position = Vector3(-0.12, 0.8, 0)
	body_root.add_child(pierna_i)
	_mesh(pierna_i, muslo, Vector3(0, -0.4, 0), dark)
	_mesh(pierna_i, bota, Vector3(0, -0.74, -0.04), boot)
	pierna_d = Node3D.new()
	pierna_d.position = Vector3(0.12, 0.8, 0)
	body_root.add_child(pierna_d)
	_mesh(pierna_d, muslo, Vector3(0, -0.4, 0), dark)
	_mesh(pierna_d, bota, Vector3(0, -0.74, -0.04), boot)

	# Brazos sosteniendo el fusil
	var brazo := BoxMesh.new()
	brazo.size = Vector3(0.12, 0.12, 0.55)
	var br1: MeshInstance3D = _mesh(body_root, brazo, Vector3(0.28, 1.2, -0.22), cloth)
	br1.rotation.y = -0.12
	var br2: MeshInstance3D = _mesh(body_root, brazo, Vector3(0.02, 1.15, -0.42), cloth)
	br2.rotation.y = -0.45

	# Fusil con cargador y mira
	var gun := BoxMesh.new()
	gun.size = Vector3(0.12, 0.14, 0.8)
	_mesh(body_root, gun, Vector3(0.3, 1.15, -0.4), metal)
	var cargador := BoxMesh.new()
	cargador.size = Vector3(0.09, 0.3, 0.12)
	_mesh(body_root, cargador, Vector3(0.3, 0.95, -0.3), metal)
	var mira := BoxMesh.new()
	mira.size = Vector3(0.06, 0.08, 0.22)
	_mesh(body_root, mira, Vector3(0.3, 1.26, -0.45), metal)

	muzzle = Node3D.new()
	muzzle.position = Vector3(0.3, 1.15, -0.82)
	body_root.add_child(muzzle)

	var fm := SphereMesh.new()
	fm.radius = 0.12
	fm.height = 0.24
	flash_mesh = _mesh(body_root, fm, Vector3(0.3, 1.15, -0.9), _mat(Color(1.0, 0.85, 0.3), 5.0))
	flash_mesh.visible = false


func _build_camera() -> void:
	cam_rig = Node3D.new()
	add_child(cam_rig)
	pitch_node = Node3D.new()
	pitch_node.position = Vector3(0.55, 1.6, 0)
	cam_rig.add_child(pitch_node)
	spring = SpringArm3D.new()
	spring.spring_length = 3.6
	spring.margin = 0.25
	spring.collision_mask = 1
	pitch_node.add_child(spring)
	spring.add_excluded_object(get_rid())
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.far = 220.0
	spring.add_child(camera)
	camera.current = true


# ------------------------------------------------------------------ control
func set_crouch(v: bool) -> void:
	crouching = v
	body_root.scale = Vector3(1.0, 0.7 if v else 1.0, 1.0)
	pitch_node.position.y = 1.2 if v else 1.6


func _physics_process(delta: float) -> void:
	if not alive:
		return
	var mv: Vector2 = move_input if controls_enabled else Vector2.ZERO
	if controls_enabled:
		yaw -= look_delta.x * 0.0038
		pitch = clampf(pitch - look_delta.y * 0.0038, -0.9, 0.55)
	look_delta = Vector2.ZERO
	cam_rig.rotation.y = yaw
	pitch_node.rotation.x = pitch

	t_accion = maxf(t_accion - delta, 0.0)
	enfriar_trepar = maxf(enfriar_trepar - delta, 0.0)
	if trepando:
		return  # subiendo un borde: el movimiento lo lleva la animación de trepar
	var dir: Vector3 = Vector3(mv.x, 0.0, mv.y).rotated(Vector3.UP, yaw)
	corriendo = mv.length() > 0.92 and not crouching and not firing
	var spd: float = speed * (0.5 if crouching else (1.3 if corriendo else 1.0))
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	if is_on_floor():
		if en_aire and vel_caida < -13.0:
			t_accion = 0.5
			Modelos.anim(humano, "Roll", 0.05)  # aterrizaje con voltereta
		en_aire = false
		vel_caida = 0.0
		velocity.y = 0.0
		coyote = 0.12
	else:
		coyote -= delta
		en_aire = true
		velocity.y -= GRAVITY * delta
		vel_caida = velocity.y
	salto_buf = maxf(salto_buf - delta, 0.0)
	if salto_buf > 0.0 and not crouching:
		if _intentar_trepar(dir):
			salto_buf = 0.0
			return
		elif coyote > 0.0:
			velocity.y = SALTO
			coyote = 0.0
			salto_buf = 0.0
			t_accion = 0.25
			Modelos.anim(humano, "Jump_Start", 0.05)
	elif not is_on_floor() and velocity.y < 4.0 and mv.length() > 0.3 and enfriar_trepar <= 0.0:
		# En el aire, contra un borde alcanzable: se agarra y sube solo (como en los juegos de parkour)
		if _intentar_trepar(dir):
			return
	move_and_slide()

	var face_yaw: float = yaw
	if dir.length() > 0.1 and not firing:
		face_yaw = atan2(-dir.x, -dir.z)
	body_root.rotation.y = lerp_angle(body_root.rotation.y, face_yaw, 12.0 * delta)

	t_disparo = maxf(t_disparo - delta, 0.0)
	if humano != null:
		if alive:
			if t_accion > 0.0:
				pass
			elif not is_on_floor():
				Modelos.anim(humano, "Jump", 0.1)
			elif dir.length() > 0.1:
				Modelos.anim(humano, "Sprint" if corriendo else "Jog_Fwd", 0.2)
			elif t_disparo > 0.0:
				Modelos.anim(humano, "Pistol_Shoot", 0.05)
			else:
				Modelos.anim(humano, "Pistol_Idle", 0.2)
	elif dir.length() > 0.1:
		walk_t += delta * (6.0 if crouching else 10.0)
		body_root.position.y = absf(sin(walk_t)) * 0.05
		pierna_i.rotation.x = sin(walk_t) * 0.7
		pierna_d.rotation.x = -sin(walk_t) * 0.7
	else:
		body_root.position.y = 0.0
		pierna_i.rotation.x = lerpf(pierna_i.rotation.x, 0.0, 10.0 * delta)
		pierna_d.rotation.x = lerpf(pierna_d.rotation.x, 0.0, 10.0 * delta)

	if crouching and regen > 0.0 and hp < max_hp:
		heal(regen * delta)


## Pide un salto (botón SALTAR). Si hay un borde delante, trepa en vez de saltar.
func pedir_salto() -> void:
	if controls_enabled and alive:
		salto_buf = 0.18


func _rayo(desde: Vector3, hasta: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(desde, hasta, 1)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


## Busca un borde delante (muro bajo, valla, caja, azotea) y, si se puede, sube a él.
func _intentar_trepar(dir: Vector3) -> bool:
	if trepando or not alive:
		return false
	var d: Vector3 = dir
	if d.length() < 0.1:
		d = Vector3(0, 0, -1).rotated(Vector3.UP, body_root.rotation.y)
	d = d.normalized()
	var p: Vector3 = global_position
	var r1: Dictionary = _rayo(p + Vector3(0, 0.45, 0), p + Vector3(0, 0.45, 0) + d * 1.0)
	var r2: Dictionary = _rayo(p + Vector3(0, 1.3, 0), p + Vector3(0, 1.3, 0) + d * 1.0)
	var muro: Dictionary = r1 if not r1.is_empty() else r2
	if muro.is_empty():
		return false
	var punto: Vector3 = muro["position"] + d * 0.4
	var arriba: Dictionary = _rayo(Vector3(punto.x, p.y + 2.9, punto.z), Vector3(punto.x, p.y + 0.2, punto.z))
	if arriba.is_empty():
		return false
	var cima: float = (arriba["position"] as Vector3).y
	var h: float = cima - p.y
	if h < 0.5 or h > ALCANCE_TREPAR:
		return false
	if (arriba["normal"] as Vector3).y < 0.7:
		return false
	var libre: Dictionary = _rayo(Vector3(punto.x, cima + 0.15, punto.z), Vector3(punto.x, cima + 1.8, punto.z))
	if not libre.is_empty():
		return false
	_trepar(Vector3(punto.x, cima + 0.04, punto.z), h, d)
	return true


func _trepar(destino: Vector3, h: float, d: Vector3) -> void:
	trepando = true
	velocity = Vector3.ZERO
	body_root.rotation.y = atan2(-d.x, -d.z)
	var salta: bool = h > 1.2
	t_accion = 0.9
	Modelos.anim(humano, "Jump_Start" if salta else "Roll", 0.05)
	var sube: Vector3 = Vector3(global_position.x, destino.y, global_position.z)
	var tw := create_tween()
	tw.tween_property(self, "global_position", sube, 0.18 + h * 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", destino, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.finished.connect(func():
		trepando = false
		velocity = Vector3.ZERO
		t_accion = 0.0
		enfriar_trepar = 0.5
	)


## Linterna para las misiones nocturnas.
func poner_linterna() -> void:
	if camera == null or camera.get_node_or_null("Linterna") != null:
		return
	var sl := SpotLight3D.new()
	sl.name = "Linterna"
	sl.light_color = Color(1.0, 0.95, 0.8)
	sl.light_energy = 2.6
	sl.spot_range = 45.0
	sl.spot_angle = 30.0
	sl.spot_attenuation = 0.8
	camera.add_child(sl)


func usar_emp() -> void:
	if emp_cd > 0.0 or not alive or not controls_enabled:
		return
	emp_cd = 14.0
	var w: Node = get_parent()
	if w != null and w.has_method("emp"):
		w.call("emp", global_position)


func _process(delta: float) -> void:
	fire_cd -= delta
	emp_cd = maxf(emp_cd - delta, 0.0)
	if controls_enabled and alive and Input.is_key_pressed(KEY_E):
		usar_emp()
	misil_cd = maxf(misil_cd - delta, 0.0)
	sin_balas_t = maxf(sin_balas_t - delta, 0.0)
	if controls_enabled and alive and firing and fire_cd <= 0.0:
		fire_cd = 0.16
		if ammo >= 1.0:
			ammo -= 1.0
			_shoot()
			estado.emit(armor, ammo, misiles)
		elif sin_balas_t <= 0.0:
			sin_balas_t = 1.0
			Sfx.tocar(self, "clic", -8.0)
			var h: Node = get_tree().get_first_node_in_group("hud")
			if h != null and h.has_method("aviso"):
				h.call("aviso", "SIN BALAS")


func _shoot() -> void:
	var origin: Vector3 = camera.global_position
	var dir: Vector3 = -camera.global_transform.basis.z
	# Asistencia de apuntado: engancha al enemigo más cercano a la mira (~9 grados).
	var best: Node3D = null
	var best_ang := 0.16
	for e in get_tree().get_nodes_in_group("enemies"):
		var n3 := e as Node3D
		if n3 == null:
			continue
		var to: Vector3 = n3.global_position - origin
		var ang: float = dir.angle_to(to)
		if ang < best_ang:
			best_ang = ang
			best = n3
	if best != null:
		dir = (best.global_position - origin).normalized()

	var far: Vector3 = origin + dir * 90.0
	var q := PhysicsRayQueryParameters3D.create(origin, far, 3)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = far
	if not hit.is_empty():
		end = hit["position"]
		var c = hit["collider"]
		if c != null and c.has_method("take_damage"):
			c.take_damage(12.0 * dmg_mult)
		_spark(end)
	_tracer(muzzle.global_position, end)
	Sfx.tocar(self, "disparo", -12.0)
	t_disparo = 0.25

	flash_mesh.visible = true
	var tw := flash_mesh.create_tween()
	tw.tween_interval(0.04)
	tw.tween_callback(func(): flash_mesh.visible = false)


func _tracer(a: Vector3, b: Vector3) -> void:
	var dist: float = a.distance_to(b)
	if dist < 0.5:
		return
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.04, 0.04, dist)
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.4)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	get_parent().add_child(m)
	m.global_position = (a + b) * 0.5
	var up: Vector3 = Vector3.UP
	if absf((b - a).normalized().y) > 0.99:
		up = Vector3.RIGHT
	m.look_at(b, up)
	var tw := m.create_tween()
	tw.tween_interval(0.05)
	tw.tween_callback(m.queue_free)


func _spark(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.7, 0.2)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	get_parent().add_child(m)
	m.global_position = pos
	var tw := m.create_tween()
	tw.tween_interval(0.12)
	tw.tween_callback(m.queue_free)


# ------------------------------------------------------------------ vida
func take_damage(amount: float) -> void:
	if not alive:
		return
	var a: float = amount * (0.5 if crouching else 1.0) * escala_dano
	# El chaleco absorbe el dano primero
	if armor > 0.0:
		var absorbe: float = minf(armor, a)
		armor -= absorbe
		a -= absorbe
		estado.emit(armor, ammo, misiles)
	hp = maxf(hp - a, 0.0)
	hp_changed.emit(hp, max_hp)
	damaged.emit()
	Sfx.tocar(self, "dano", -8.0)
	if hp <= 0.0:
		alive = false
		firing = false
		if humano != null:
			Modelos.anim(humano, "Death01", 0.1)
		else:
			body_root.rotation.z = PI * 0.5
			body_root.position.y = 0.3
		died.emit()


func heal(a: float) -> void:
	hp = minf(hp + a, max_hp)
	hp_changed.emit(hp, max_hp)


## Recoge un objeto del suelo. Devuelve false si ya tienes ese recurso al tope (el objeto se queda).
func recoger(tipo: String) -> bool:
	match tipo:
		"vida":
			if hp >= max_hp - 0.01:
				return false
			heal(35.0)
		"chaleco":
			if armor >= MAX_CHALECO - 0.01:
				return false
			armor = minf(armor + 50.0, MAX_CHALECO)
		"balas":
			if ammo >= MAX_BALAS - 0.01:
				return false
			ammo = minf(ammo + 35.0, MAX_BALAS)
		"misil":
			if misiles >= MAX_MISILES:
				return false
			misiles += 1
		_:
			return false
	estado.emit(armor, ammo, misiles)
	return true


## Dispara un misil teledirigido al enemigo más cercano a la mira (prefiere helicópteros y jefe).
func usar_misil() -> void:
	if not alive or not controls_enabled or misil_cd > 0.0:
		return
	if misiles <= 0:
		var h: Node = get_tree().get_first_node_in_group("hud")
		if h != null and h.has_method("aviso"):
			h.call("aviso", "SIN MISILES")
		return
	var dir: Vector3 = -camera.global_transform.basis.z
	var origen: Vector3 = camera.global_position
	var mejor: Node3D = null
	var mejor_p := 9999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null:
			continue
		var ang: float = dir.angle_to(en.global_position - origen)
		var p: float = ang - (0.35 if en.kind != "drone" else 0.0)
		if ang < 0.9 and p < mejor_p:
			mejor_p = p
			mejor = en
	if mejor == null:
		return
	var w: Node = get_parent()
	if w != null and w.has_method("lanzar_misil"):
		misiles -= 1
		misil_cd = 1.4
		w.call("lanzar_misil", global_position + Vector3(0, 1.7, 0) + dir * 0.8, mejor)
		estado.emit(armor, ammo, misiles)

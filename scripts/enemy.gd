class_name Enemy
extends Area3D
## Dron de combate ("drone"), helicóptero ("heli") o Dron Nodriza ("boss"). Vuela alrededor del jugador y dispara.

signal died(pos: Vector3)

var kind := "drone"
var target: Player
var world: Node3D
var hp := 30.0
var max_hp := 30.0
var speed := 5.5
var shoot_cd := 2.2
var shoot_t := 1.5
var hover := 4.5
var orbit := 13.0
var strafe := 1.0
var bullet_damage := 6.0
var t := 0.0
var dead := false
var spinners: Array = []
var luz: MeshInstance3D
var luz_mat: StandardMaterial3D
var summon_t := 10.0
var humo: CPUParticles3D
var soldados: Array = []
var lado_tiro := 1.0


func setup(k: String, tgt: Player, w: Node3D) -> void:
	kind = k
	target = tgt
	world = w
	if kind == "heli":
		hp = 240.0
		speed = 4.0
		shoot_cd = 0.45
		hover = 8.0
		orbit = 22.0
		bullet_damage = 3.5
		shoot_cd = 0.8
	elif kind == "boss":
		hp = 900.0
		speed = 3.4
		shoot_cd = 1.5
		hover = 9.5
		orbit = 19.0
		bullet_damage = 7.0
		add_to_group("jefe")
	hp *= GameState.dif("vida")
	bullet_damage *= GameState.dif("dano")
	max_hp = hp
	collision_layer = 2
	collision_mask = 0
	strafe = 1.0 if randf() < 0.5 else -1.0
	shoot_t = randf_range(0.8, shoot_cd + 1.0)
	add_to_group("enemies")
	_build()


func _add_mesh(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _mat(c: Color, em: float = 0.0, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.45
	m.metallic = metal
	if em > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = em
	return m


func _drone_glb() -> bool:
	var m: Node3D = Modelos.vehiculo("dron")
	if m == null:
		return false
	add_child(m)
	m.position = Vector3(0, -0.1, 0)
	var lm := SphereMesh.new()
	lm.radius = 0.06
	lm.height = 0.12
	luz_mat = _mat(Color(0.2, 0.6, 1.0), 4.0)
	luz = _add_mesh(lm, Vector3(0, 0.2, 0.0), luz_mat)
	return true


## Helicoptero de combate con el modelo gratuito (rotor girando) y soldados en los patines.
func _heli_glb() -> bool:
	var m: Node3D = Modelos.vehiculo("heli_chopper")
	if m == null:
		return false
	m.scale = Vector3(0.85, 0.85, 0.85)
	m.position = Vector3(0, -1.2, 0.8)
	add_child(m)
	var rot: Node3D = Modelos.rotor_principal(m)
	if rot != null:
		spinners.append(rot)
	var lm := SphereMesh.new()
	lm.radius = 0.15
	lm.height = 0.3
	luz_mat = _mat(Color(1.0, 0.2, 0.2), 4.0)
	luz = _add_mesh(lm, Vector3(0, 1.9, 0), luz_mat)
	for lado in [-1.0, 1.0]:
		var sold: Node3D = Modelos.humano(Color(0.16, 0.17, 0.19), "Mercenario", "r")
		if sold != null:
			sold.scale = Vector3(0.85, 0.85, 0.85)
			sold.position = Vector3(lado * 1.2, -1.05, 0.5)
			sold.rotation_degrees.y = -90.0 * lado
			add_child(sold)
			Modelos.anim(sold, "Pistol_Idle", 0.0)
			soldados.append(sold)
	return true


func _build() -> void:
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.9
	if kind == "heli":
		sh.radius = 2.6
	elif kind == "boss":
		sh.radius = 3.4
	cs.shape = sh
	add_child(cs)

	var grey: StandardMaterial3D = _mat(Color(0.16, 0.17, 0.2), 0.0, 0.5)
	var plate: StandardMaterial3D = _mat(Color(0.3, 0.32, 0.36), 0.0, 0.6)
	var red: StandardMaterial3D = _mat(Color(1.0, 0.1, 0.1), 3.0)

	if kind == "drone" and _drone_glb():
		pass
	elif kind == "heli" and _heli_glb():
		pass
	elif kind == "drone":
		var body := BoxMesh.new()
		body.size = Vector3(0.9, 0.22, 0.9)
		_add_mesh(body, Vector3.ZERO, grey)
		var top := BoxMesh.new()
		top.size = Vector3(0.5, 0.14, 0.5)
		_add_mesh(top, Vector3(0, 0.15, 0), plate)
		var eye := SphereMesh.new()
		eye.radius = 0.14
		eye.height = 0.28
		_add_mesh(eye, Vector3(0, -0.05, -0.5), red)
		var arm := BoxMesh.new()
		arm.size = Vector3(1.5, 0.06, 0.08)
		var a1: MeshInstance3D = _add_mesh(arm, Vector3.ZERO, plate)
		a1.rotation.y = PI * 0.25
		var a2: MeshInstance3D = _add_mesh(arm, Vector3.ZERO, plate)
		a2.rotation.y = -PI * 0.25
		for sx in [-0.55, 0.55]:
			for sz in [-0.55, 0.55]:
				var disc := CylinderMesh.new()
				disc.top_radius = 0.34
				disc.bottom_radius = 0.34
				disc.height = 0.03
				var r: MeshInstance3D = _add_mesh(disc, Vector3(sx, 0.16, sz), _mat(Color(0.5, 0.55, 0.6, 1.0)))
				spinners.append(r)
		# Luz que parpadea
		var lm := SphereMesh.new()
		lm.radius = 0.07
		lm.height = 0.14
		luz_mat = _mat(Color(0.2, 0.6, 1.0), 4.0)
		luz = _add_mesh(lm, Vector3(0, 0.24, 0.3), luz_mat)
		# Patas
		var leg := BoxMesh.new()
		leg.size = Vector3(0.05, 0.3, 0.05)
		for sx in [-0.3, 0.3]:
			_add_mesh(leg, Vector3(sx, -0.2, 0.2), grey)
	elif kind == "heli":
		var body := CapsuleMesh.new()
		body.radius = 0.95
		body.height = 4.0
		var b: MeshInstance3D = _add_mesh(body, Vector3.ZERO, grey)
		b.rotation.x = PI * 0.5
		var glass := SphereMesh.new()
		glass.radius = 0.9
		glass.height = 1.8
		_add_mesh(glass, Vector3(0, 0.1, -1.6), _mat(Color(0.2, 0.5, 0.8), 1.2))
		var tail := BoxMesh.new()
		tail.size = Vector3(0.35, 0.4, 3.6)
		_add_mesh(tail, Vector3(0, 0.3, 3.7), grey)
		var fin := BoxMesh.new()
		fin.size = Vector3(0.1, 1.1, 0.7)
		_add_mesh(fin, Vector3(0, 0.9, 5.3), grey)
		var eye := SphereMesh.new()
		eye.radius = 0.3
		eye.height = 0.6
		_add_mesh(eye, Vector3(0, -0.6, -2.0), red)
		var skid := BoxMesh.new()
		skid.size = Vector3(0.12, 0.12, 3.2)
		_add_mesh(skid, Vector3(-1.0, -1.1, 0), plate)
		_add_mesh(skid, Vector3(1.0, -1.1, 0), plate)
		var gun := CylinderMesh.new()
		gun.top_radius = 0.1
		gun.bottom_radius = 0.1
		gun.height = 1.4
		var g: MeshInstance3D = _add_mesh(gun, Vector3(0.8, -0.6, -1.3), plate)
		g.rotation.x = PI * 0.5
		var rotor := BoxMesh.new()
		rotor.size = Vector3(9.0, 0.05, 0.35)
		var r1: MeshInstance3D = _add_mesh(rotor, Vector3(0, 1.2, 0), plate)
		spinners.append(r1)
		var r2 := MeshInstance3D.new()
		r2.mesh = rotor
		r2.material_override = plate
		r2.rotation.y = PI * 0.5
		r1.add_child(r2)
		var lm := SphereMesh.new()
		lm.radius = 0.15
		lm.height = 0.3
		luz_mat = _mat(Color(1.0, 0.2, 0.2), 4.0)
		luz = _add_mesh(lm, Vector3(0, 1.4, 0), luz_mat)
		# Soldados de pie sobre los patines, disparando por las puertas laterales
		for lado in [-1.0, 1.0]:
			var sold: Node3D = Modelos.humano(Color(0.16, 0.17, 0.19), "Mercenario", "r")
			if sold != null:
				sold.scale = Vector3(0.85, 0.85, 0.85)
				sold.position = Vector3(lado * 1.15, -1.05, 0.5)
				sold.rotation_degrees.y = -90.0 * lado
				add_child(sold)
				Modelos.anim(sold, "Pistol_Idle", 0.0)
				soldados.append(sold)
	else:
		# Dron Nodriza: plato grande con anillo de luces y cañones
		var disc := SphereMesh.new()
		disc.radius = 2.6
		disc.height = 5.2
		var d: MeshInstance3D = _add_mesh(disc, Vector3.ZERO, grey)
		d.scale = Vector3(1.0, 0.4, 1.0)
		var dome := SphereMesh.new()
		dome.radius = 1.2
		dome.height = 2.4
		_add_mesh(dome, Vector3(0, 0.7, 0), plate)
		var ring := CylinderMesh.new()
		ring.top_radius = 2.9
		ring.bottom_radius = 2.9
		ring.height = 0.12
		_add_mesh(ring, Vector3(0, 0.0, 0), plate)
		for k in 10:
			var a: float = TAU * float(k) / 10.0
			var lamp := SphereMesh.new()
			lamp.radius = 0.16
			lamp.height = 0.32
			_add_mesh(lamp, Vector3(cos(a) * 2.9, 0.05, sin(a) * 2.9), red)
		var eye := SphereMesh.new()
		eye.radius = 0.7
		eye.height = 1.4
		_add_mesh(eye, Vector3(0, -0.5, -1.6), red)
		var cannon := CylinderMesh.new()
		cannon.top_radius = 0.18
		cannon.bottom_radius = 0.22
		cannon.height = 1.8
		for k in 4:
			var a2: float = TAU * float(k) / 4.0 + PI * 0.25
			var c: MeshInstance3D = _add_mesh(cannon, Vector3(cos(a2) * 1.6, -0.9, sin(a2) * 1.6), plate)
			c.rotation.x = PI * 0.15
		var rot := CylinderMesh.new()
		rot.top_radius = 3.4
		rot.bottom_radius = 3.4
		rot.height = 0.04
		var rmat: StandardMaterial3D = _mat(Color(0.4, 0.4, 0.45, 0.3))
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var rr: MeshInstance3D = _add_mesh(rot, Vector3(0, 1.4, 0), rmat)
		spinners.append(rr)
		luz_mat = _mat(Color(1.0, 0.3, 0.2), 4.0)
		var lm := SphereMesh.new()
		lm.radius = 0.22
		lm.height = 0.44
		luz = _add_mesh(lm, Vector3(0, 1.9, 0), luz_mat)


func _physics_process(delta: float) -> void:
	if dead or target == null or not is_instance_valid(target):
		return
	t += delta
	for s in spinners:
		var sn: Node3D = s
		sn.rotation.y += delta * 30.0
	if humo == null and kind != "drone" and hp < max_hp * 0.55:
		humo = CPUParticles3D.new()
		humo.amount = 24
		humo.lifetime = 1.6
		humo.direction = Vector3.UP
		humo.spread = 25.0
		humo.initial_velocity_min = 0.5
		humo.initial_velocity_max = 1.5
		humo.gravity = Vector3(0, 0.3, 0)
		var hm := SphereMesh.new()
		hm.radius = 0.35
		hm.height = 0.7
		humo.mesh = hm
		var hmat := StandardMaterial3D.new()
		hmat.vertex_color_use_as_albedo = true
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		humo.material_override = hmat
		var hg := Gradient.new()
		hg.set_color(0, Color(0.1, 0.1, 0.1, 0.9))
		hg.set_color(1, Color(0.3, 0.3, 0.3, 0.0))
		humo.color_ramp = hg
		humo.position = Vector3(0, 0.6, 1.0)
		add_child(humo)
	if luz_mat != null:
		luz_mat.emission_energy_multiplier = 1.0 + 4.0 * absf(sin(t * 6.0))

	var tp: Vector3 = target.global_position
	var to: Vector3 = tp - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	var dist: float = flat.length()
	var dir := Vector3.ZERO
	if dist > 0.1:
		var fn: Vector3 = flat.normalized()
		if dist > orbit:
			dir += fn
		elif dist < orbit * 0.6:
			dir -= fn
		dir += fn.cross(Vector3.UP) * strafe * 0.6
		dir.y = 0.0
		if dir.length() > 0.01:
			global_position += dir.normalized() * speed * delta
		look_at(Vector3(tp.x, global_position.y, tp.z), Vector3.UP)
	var desired_h: float = tp.y + hover + sin(t * 2.0) * 0.5
	global_position.y = lerpf(global_position.y, desired_h, 2.0 * delta)

	if kind == "boss" and world != null:
		summon_t -= delta
		if summon_t <= 0.0:
			summon_t = 13.0
			world.call("spawn_enemy", "drone")
			world.call("spawn_enemy", "drone")

	if not target.alive:
		return
	shoot_t -= delta
	if shoot_t <= 0.0 and dist < 38.0 and world != null:
		shoot_t = shoot_cd * randf_range(0.8, 1.3)
		var shots: int = 3 if kind == "boss" else (2 if kind == "heli" else 1)
		for s in shots:
			var b := Bullet.new()
			b.target = target
			b.damage = bullet_damage
			world.add_child(b)
			b.global_position = global_position + Vector3(0, -0.2, 0)
			if kind == "heli":
				lado_tiro = -lado_tiro
				b.global_position = global_transform * Vector3(lado_tiro * 1.5, -0.5, -0.3)
			var spread: float = 0.8 if kind != "boss" else 2.4
			var aim: Vector3 = tp + Vector3(randf_range(-spread, spread), randf_range(0.5, 1.4), randf_range(-spread, spread))
			b.velocity = (aim - b.global_position).normalized() * 24.0
		for sd in soldados:
			Modelos.anim(sd, "Pistol_Shoot", 0.05)


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	if hp <= 0.0:
		dead = true
		remove_from_group("enemies")
		remove_from_group("jefe")
		died.emit(global_position)
		queue_free()

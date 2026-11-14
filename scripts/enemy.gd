class_name Enemy
extends Area3D
## Dron de combate ("drone") o helicóptero ("heli"). Vuela alrededor del jugador y dispara.

signal died(pos: Vector3)

var kind := "drone"
var target: Player
var world: Node3D
var hp := 30.0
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
		bullet_damage = 4.0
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


func _build() -> void:
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.9 if kind == "drone" else 2.6
	cs.shape = sh
	add_child(cs)

	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.16, 0.17, 0.2)
	grey.roughness = 0.5
	grey.metallic = 0.4
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1.0, 0.1, 0.1)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.1, 0.1)
	red.emission_energy_multiplier = 3.0

	if kind == "drone":
		var body := BoxMesh.new()
		body.size = Vector3(0.9, 0.22, 0.9)
		_add_mesh(body, Vector3.ZERO, grey)
		var eye := SphereMesh.new()
		eye.radius = 0.14
		eye.height = 0.28
		_add_mesh(eye, Vector3(0, -0.05, -0.5), red)
		for sx in [-0.55, 0.55]:
			for sz in [-0.55, 0.55]:
				var disc := CylinderMesh.new()
				disc.top_radius = 0.34
				disc.bottom_radius = 0.34
				disc.height = 0.04
				var r := _add_mesh(disc, Vector3(sx, 0.16, sz), grey)
				spinners.append(r)
	else:
		var body := BoxMesh.new()
		body.size = Vector3(2.2, 1.7, 4.4)
		_add_mesh(body, Vector3.ZERO, grey)
		var tail := BoxMesh.new()
		tail.size = Vector3(0.4, 0.4, 3.6)
		_add_mesh(tail, Vector3(0, 0.3, 3.9), grey)
		var eye := SphereMesh.new()
		eye.radius = 0.35
		eye.height = 0.7
		_add_mesh(eye, Vector3(0, -0.2, -2.3), red)
		var rotor := CylinderMesh.new()
		rotor.top_radius = 4.5
		rotor.bottom_radius = 4.5
		rotor.height = 0.05
		var r := _add_mesh(rotor, Vector3(0, 1.1, 0), grey)
		spinners.append(r)


func _physics_process(delta: float) -> void:
	if dead or target == null or not is_instance_valid(target):
		return
	t += delta
	for s in spinners:
		var sn: Node3D = s
		sn.rotation.y += delta * 30.0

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

	if not target.alive:
		return
	shoot_t -= delta
	if shoot_t <= 0.0 and dist < 34.0 and world != null:
		shoot_t = shoot_cd * randf_range(0.8, 1.3)
		var b := Bullet.new()
		b.target = target
		b.damage = bullet_damage
		world.add_child(b)
		b.global_position = global_position + Vector3(0, -0.2, 0)
		var aim: Vector3 = tp + Vector3(randf_range(-0.8, 0.8), randf_range(0.5, 1.4), randf_range(-0.8, 0.8))
		b.velocity = (aim - b.global_position).normalized() * 24.0


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	if hp <= 0.0:
		dead = true
		remove_from_group("enemies")
		died.emit(global_position)
		queue_free()

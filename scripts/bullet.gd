class_name Bullet
extends Node3D
## Proyectil enemigo. Las barricadas, edificios y coberturas lo detienen.

var velocity := Vector3.ZERO
var life := 5.0
var damage := 6.0
var target: Player


func _ready() -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.12
	s.height = 0.24
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.2, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.2, 0.1)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	add_child(m)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var from: Vector3 = global_position
	var to: Vector3 = from + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		queue_free()
		return
	global_position = to
	if target != null and is_instance_valid(target) and target.alive:
		var c: Vector3 = target.global_position + Vector3(0, 1.0, 0)
		if global_position.distance_to(c) < 0.9:
			target.take_damage(damage)
			queue_free()

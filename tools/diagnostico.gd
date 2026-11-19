extends SceneTree
## Diagnóstico de los personajes: comprueba animaciones, huesos y que las poses cambian.


func _init() -> void:
	_probar_maniqui()
	_probar_nuevo()
	quit()


func _probar_maniqui() -> void:
	var ps := load("res://assets/personajes/mannequin.glb") as PackedScene
	print("DIAG cargado: ", ps != null)
	if ps == null:
		return
	var esc: Node = ps.instantiate()
	root.add_child(esc)
	var ap := esc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk := esc.find_child("Skeleton3D", true, false) as Skeleton3D
	if ap == null or sk == null:
		print("DIAG maniqui sin AP o esqueleto")
		return
	var i: int = sk.find_bone("thigh_l")
	var antes: Quaternion = sk.get_bone_pose_rotation(i)
	ap.play("Jog_Fwd")
	ap.advance(0.2)
	print("DIAG maniqui muslo antes ", antes, " despues ", sk.get_bone_pose_rotation(i))
	var an0: Animation = ap.get_animation("Jog_Fwd")
	print("DIAG maniqui pista0 ", an0.track_get_path(0))


func _probar_nuevo() -> void:
	var h: Node3D = Modelos.humano(Color(0.8, 0.1, 0.1), "Miliciano", "r", true, false)
	print("DIAG nuevo: ", h)
	if h == null:
		return
	root.add_child(h)
	var ap2 := h.get_meta("anim") as AnimationPlayer
	print("DIAG nuevo AP: ", ap2, " animaciones ", ap2.get_animation_list().size() if ap2 != null else -1)
	var sk2 := h.find_child("Skeleton3D", true, false) as Skeleton3D
	print("DIAG nuevo Skeleton: ", sk2, " huesos ", sk2.get_bone_count() if sk2 != null else -1)
	if ap2 == null or sk2 == null:
		return
	var an: Animation = ap2.get_animation("Jog_Fwd")
	var p0: String = str(an.track_get_path(0))
	print("DIAG nuevo pista0 ", p0, " resuelve ", ap2.get_node(ap2.root_node).has_node(NodePath(p0.split(":")[0])))
	var i: int = sk2.find_bone("thigh_l")
	var antes: Quaternion = sk2.get_bone_pose_rotation(i)
	ap2.play("Jog_Fwd")
	ap2.advance(0.2)
	print("DIAG nuevo muslo antes ", antes, " despues ", sk2.get_bone_pose_rotation(i))
	for m in h.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		print("DIAG nuevo malla ", mi.name, " aabb ", mi.get_aabb().size)

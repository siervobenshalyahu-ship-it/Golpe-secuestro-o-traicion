extends SceneTree
## Diagnóstico del maniquí: comprueba animaciones, huesos y que las poses cambian.

func _init() -> void:
	var ps := load("res://assets/personajes/mannequin.glb") as PackedScene
	print("DIAG cargado: ", ps != null)
	if ps == null:
		_probar_nuevo()
	quit()


func _probar_nuevo() -> void:
	var h: Node3D = Modelos.humano(Color(0.8, 0.1, 0.1), "Miliciano", "r", true, false)
	print("DIAG nuevo: ", h)
	if h == null:
		return
	root.add_child(h)
	var ap2 := h.get_meta("anim") as AnimationPlayer
	print("DIAG nuevo AP: ", ap2, " animaciones ", ap2.get_animation_list().size() if ap2 != null else -1)
	var sk2 := h.find_child("Skeleton3D", true, false) as Skeleton3D
	print("DIAG nuevo Skeleton: ", sk2, " huesos ", sk2.get_bone_count() if sk2 != null else -1, " ruta ", h.get_path_to(sk2) if sk2 != null else "")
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
		return
	var esc: Node = ps.instantiate()
	root.add_child(esc)
	print("DIAG raiz: ", esc.name, " hijos: ", esc.get_children())
	var ap := esc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	print("DIAG AnimationPlayer: ", ap)
	if ap != null:
		print("DIAG animaciones: ", ap.get_animation_list().size(), " ", ap.get_animation_list())
		for n in ["Jog_Fwd", "Pistol_Idle", "Pistol_Shoot", "Death01", "Idle"]:
			print("DIAG tiene ", n, ": ", ap.has_animation(n))
		if ap.has_animation("Jog_Fwd"):
			var an: Animation = ap.get_animation("Jog_Fwd")
			print("DIAG jog duracion ", an.length, " pistas ", an.get_track_count(), " loop ", an.loop_mode)
			for ti in mini(an.get_track_count(), 4):
				print("DIAG pista", ti, ": ", an.track_get_path(ti))
	var sk := esc.find_child("Skeleton3D", true, false) as Skeleton3D
	print("DIAG Skeleton3D: ", sk)
	if sk != null and ap != null:
		print("DIAG huesos: ", sk.get_bone_count())
		var i: int = sk.find_bone("thigh_l")
		var antes: Quaternion = sk.get_bone_pose_rotation(i)
		ap.play("Jog_Fwd")
		print("DIAG root_node ", ap.root_node, " active ", ap.active, " playing ", ap.current_animation)
		ap.advance(0.2)
		print("DIAG muslo antes ", antes, " despues ", sk.get_bone_pose_rotation(i))
		var ib: int = sk.find_bone("pelvis")
		print("DIAG pelvis rest ", sk.get_bone_global_rest(ib).origin)
	for m in esc.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		print("DIAG malla ", mi.name, " aabb ", mi.get_aabb(), " superficies ", mi.mesh.get_surface_count(), " skeleton ", mi.skeleton)
	quit()

extends SceneTree
## Diagnóstico del maniquí: comprueba animaciones, huesos y que las poses cambian.

func _init() -> void:
	var ps := load("res://assets/personajes/mannequin.glb") as PackedScene
	print("DIAG cargado: ", ps != null)
	if ps == null:
		quit()
		return
	var esc: Node = ps.instantiate()
	root.add_child(esc)
	print("DIAG raiz: ", esc.name, " hijos: ", esc.get_children())
	var ap := esc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	print("DIAG AnimationPlayer: ", ap)
	if ap != null:
		print("DIAG animaciones: ", ap.get_animation_list().size(), " ", ap.get_animation_list())
		for n in ["Jog_Fwd_Loop", "Pistol_Idle_Loop", "Pistol_Shoot", "Death01", "Idle_Loop"]:
			print("DIAG tiene ", n, ": ", ap.has_animation(n))
		if ap.has_animation("Jog_Fwd_Loop"):
			var an: Animation = ap.get_animation("Jog_Fwd_Loop")
			print("DIAG jog duracion ", an.length, " pistas ", an.get_track_count(), " loop ", an.loop_mode)
			if an.get_track_count() > 0:
				print("DIAG pista0: ", an.track_get_path(0))
	var sk := esc.find_child("Skeleton3D", true, false) as Skeleton3D
	print("DIAG Skeleton3D: ", sk)
	if sk != null and ap != null:
		print("DIAG huesos: ", sk.get_bone_count())
		var i: int = sk.find_bone("thigh_l")
		var antes: Quaternion = sk.get_bone_pose_rotation(i)
		ap.play("Jog_Fwd_Loop")
		ap.advance(0.2)
		print("DIAG muslo antes ", antes, " despues ", sk.get_bone_pose_rotation(i))
		var ib: int = sk.find_bone("pelvis")
		print("DIAG pelvis rest ", sk.get_bone_global_rest(ib).origin)
	for m in esc.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		print("DIAG malla ", mi.name, " aabb ", mi.get_aabb(), " superficies ", mi.mesh.get_surface_count(), " skeleton ", mi.skeleton)
	quit()

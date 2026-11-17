class_name Modelos
extends RefCounted
## Carga de modelos 3D (Kenney y Quaternius, licencia CC0) y del maniquí animado.

const MANIQUI := "res://assets/personajes/mannequin.glb"


static func cargar(ruta: String) -> Node3D:
	if not ResourceLoader.exists(ruta):
		return null
	var ps := load(ruta) as PackedScene
	if ps == null:
		return null
	return ps.instantiate() as Node3D


## Caja que envuelve todas las mallas del modelo, en el espacio del propio modelo.
static func caja(n: Node3D) -> AABB:
	var res := AABB()
	var primero := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var t := Transform3D.IDENTITY
		var cur: Node = m
		while cur != null and cur != n:
			t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var a: AABB = t * m.get_aabb()
		if primero:
			res = a
			primero = false
		else:
			res = res.merge(a)
	return res


static func anim(raiz: Node, nombre: String, mezcla: float = 0.2) -> void:
	if raiz == null or not raiz.has_meta("anim"):
		return
	var ap := raiz.get_meta("anim") as AnimationPlayer
	if ap == null or not ap.has_animation(nombre):
		return
	# Recuerda lo pedido: si el modelo aun no esta en el arbol, se reproduce al entrar.
	raiz.set_meta("pedida", nombre)
	if not ap.is_inside_tree():
		return
	if str(raiz.get_meta("activa", "")) != nombre or not ap.is_playing():
		ap.play(nombre, mezcla)
		raiz.set_meta("activa", nombre)


static func _al_entrar(raiz: Node, ap: AnimationPlayer) -> void:
	if not is_instance_valid(raiz) or not is_instance_valid(ap):
		return
	var n: String = str(raiz.get_meta("pedida", ""))
	if n != "" and ap.has_animation(n):
		ap.play(n, 0.0)
		raiz.set_meta("activa", n)


static func _adjuntar(skel: Skeleton3D, hueso: String, nodo: Node3D, deseado: Transform3D) -> void:
	var idx: int = skel.find_bone(hueso)
	if idx < 0:
		nodo.queue_free()
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = hueso
	skel.add_child(ba)
	ba.add_child(nodo)
	nodo.transform = skel.get_bone_global_rest(idx).affine_inverse() * deseado


static func _pieza(mesh: Mesh, c: Color, em: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if em > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = em
	mi.material_override = m
	return mi


## Fusil de madera y metal (tipo AK), apuntando hacia -Z, con la empuñadura en el origen.
static func _fusil() -> Node3D:
	var f := Node3D.new()
	var metal := Color(0.07, 0.07, 0.08)
	var madera := Color(0.38, 0.22, 0.1)
	var partes: Array = [
		[Vector3(0.05, 0.07, 0.36), Vector3(0, 0.05, -0.12), metal],
		[Vector3(0.045, 0.05, 0.26), Vector3(0, 0.03, -0.43), madera],
		[Vector3(0.04, 0.09, 0.3), Vector3(0, 0.0, 0.2), madera],
		[Vector3(0.035, 0.16, 0.06), Vector3(0, -0.1, -0.12), metal],
		[Vector3(0.03, 0.08, 0.05), Vector3(0, -0.06, 0.02), madera],
		[Vector3(0.025, 0.03, 0.03), Vector3(0, 0.1, -0.52), metal],
	]
	for pt in partes:
		var bm := BoxMesh.new()
		bm.size = pt[0]
		var mi: MeshInstance3D = _pieza(bm, pt[2])
		mi.position = pt[1]
		f.add_child(mi)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.011
	cm.bottom_radius = 0.011
	cm.height = 0.5
	var ca: MeshInstance3D = _pieza(cm, metal)
	ca.rotation.x = PI * 0.5
	ca.position = Vector3(0, 0.055, -0.62)
	f.add_child(ca)
	return f


## Maniquí humano animado, mirando hacia -Z. Roles: Miliciano (camisa y boina rojas, bolso tricolor),
## Militar (camuflado y boina roja), Soldado del ejército (camuflado y casco), Colectivo y Civil.
## Devuelve null si el modelo no está disponible (se usa entonces el cuerpo hecho con cajas).
static func humano(color: Color, rol: String, _arma: String, lanzamisiles: bool = false) -> Node3D:
	var esc: Node3D = cargar(MANIQUI)
	if esc == null:
		return null
	var skel := esc.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		esc.queue_free()
		return null
	var raiz := Node3D.new()
	esc.rotation.y = PI
	raiz.add_child(esc)
	var camisa: Color = color
	var pantalon := Color(0.14, 0.18, 0.3)
	var camuflado := false
	var manga := 0.62
	var militar := rol == "Soldado del ejército"
	var caqui := rol == "Miliciano" or rol == "Militar"
	if caqui:
		# Uniforme caqui de la milicia, con franela roja debajo
		camisa = Color(0.62, 0.58, 0.42)
		pantalon = Color(0.56, 0.52, 0.38)
		manga = 0.9
	elif rol == "Colectivo":
		pantalon = Color(0.07, 0.07, 0.08)
	elif militar:
		camuflado = true
		manga = 0.9
		camisa = Color(0.28, 0.33, 0.2)
		pantalon = Color(0.26, 0.31, 0.19)
	var ropa: ShaderMaterial = Sombreadores.ropa(camisa, pantalon, Color(0.72, 0.52, 0.4), camuflado, manga, caqui)
	for mi in esc.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = ropa
	var ap := esc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		ap.active = true
		raiz.set_meta("anim", ap)
		ap.tree_entered.connect(func(): _al_entrar(raiz, ap))

	var cabeza: Vector3 = Vector3.ZERO
	var ih: int = skel.find_bone("Head")
	if ih >= 0:
		cabeza = skel.get_bone_global_rest(ih).origin
	# Cubrecabeza
	var gorro: MeshInstance3D
	var altura := 0.19
	var inclina := Basis.IDENTITY
	if rol == "Militar":
		# Boina roja ladeada
		var bo := SphereMesh.new()
		bo.radius = 0.17
		bo.height = 0.13
		gorro = _pieza(bo, Color(0.78, 0.05, 0.05))
		altura = 0.16
		inclina = Basis.from_euler(Vector3(0.0, 0.0, 0.22))
	elif rol == "Miliciano":
		# Gorra caqui con visera
		var cg := CylinderMesh.new()
		cg.top_radius = 0.15
		cg.bottom_radius = 0.155
		cg.height = 0.1
		gorro = _pieza(cg, Color(0.6, 0.56, 0.4))
		var vi := BoxMesh.new()
		vi.size = Vector3(0.2, 0.015, 0.11)
		var visera: MeshInstance3D = _pieza(vi, Color(0.5, 0.46, 0.33))
		visera.position = Vector3(0, -0.035, 0.17)
		gorro.add_child(visera)
		altura = 0.15
	elif rol == "Colectivo":
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.22
		gorro = _pieza(sm, Color(0.05, 0.05, 0.06))
		altura = 0.14
	elif rol == "Soldado del ejército":
		var sm2 := SphereMesh.new()
		sm2.radius = 0.15
		sm2.height = 0.24
		gorro = _pieza(sm2, Color(0.2, 0.28, 0.15))
		altura = 0.14
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.07, 0.28)
		gorro = _pieza(bm, Color(0.2, 0.4, 0.75))
	_adjuntar(skel, "Head", gorro, Transform3D(inclina, cabeza + Vector3(0, altura, 0.01)))

	var ic: int = skel.find_bone("spine_03")
	if ic >= 0:
		var pecho: Vector3 = skel.get_bone_global_rest(ic).origin
		if militar:
			# Chaleco y, para el soldado, mochila
			var vm := BoxMesh.new()
			vm.size = Vector3(0.36, 0.3, 0.24)
			_adjuntar(skel, "spine_03", _pieza(vm, Color(0.16, 0.2, 0.14)), Transform3D(Basis.IDENTITY, pecho + Vector3(0, 0.05, 0.0)))
			if rol == "Soldado del ejército":
				var mm := BoxMesh.new()
				mm.size = Vector3(0.26, 0.34, 0.14)
				_adjuntar(skel, "spine_03", _pieza(mm, Color(0.14, 0.18, 0.12)), Transform3D(Basis.IDENTITY, pecho + Vector3(0, 0.03, -0.2)))
		if lanzamisiles:
			# Tubo lanzamisiles sobre el hombro derecho (en este esqueleto la derecha es -X y el frente +Z)
			var tm := CylinderMesh.new()
			tm.top_radius = 0.07
			tm.bottom_radius = 0.07
			tm.height = 1.0
			var tubo: MeshInstance3D = _pieza(tm, Color(0.2, 0.25, 0.17))
			var boca := CylinderMesh.new()
			boca.top_radius = 0.085
			boca.bottom_radius = 0.085
			boca.height = 0.1
			var bo2: MeshInstance3D = _pieza(boca, Color(0.05, 0.05, 0.05))
			bo2.position = Vector3(0, 0.5, 0)
			tubo.add_child(bo2)
			_adjuntar(skel, "spine_03", tubo, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pecho + Vector3(-0.2, 0.14, 0.08)))
	# Bolso tricolor (amarillo, azul y rojo) en la cadera
	var ip: int = skel.find_bone("pelvis")
	if ip >= 0 and (rol == "Miliciano" or rol == "Militar"):
		var cadera: Vector3 = skel.get_bone_global_rest(ip).origin
		var bolso := Node3D.new()
		var franjas: Array = [Color(0.98, 0.8, 0.05), Color(0.05, 0.2, 0.65), Color(0.8, 0.07, 0.07)]
		for fi in 3:
			var fb := BoxMesh.new()
			fb.size = Vector3(0.1, 0.075, 0.24)
			var fm: MeshInstance3D = _pieza(fb, franjas[fi])
			fm.position = Vector3(0, (1.0 - float(fi)) * 0.075, 0)
			bolso.add_child(fm)
		_adjuntar(skel, "pelvis", bolso, Transform3D(Basis.IDENTITY, cadera + Vector3(0.27, 0.1, 0.02)))
	# Fusil en la mano derecha: el cañón sigue el antebrazo
	if rol != "Civil":
		var ih2: int = skel.find_bone("hand_r")
		if ih2 >= 0:
			var mano: Vector3 = skel.get_bone_global_rest(ih2).origin
			var b := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
			_adjuntar(skel, "hand_r", _fusil(), Transform3D(b, mano + Vector3(-0.05, -0.02, 0.0)))
	return raiz

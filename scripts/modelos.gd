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


## Maniquí humano animado, mirando hacia -Z, con color, accesorios según el rol y un arma en la mano.
## Devuelve null si el modelo no está disponible (se usa entonces el cuerpo hecho con cajas).
static func humano(color: Color, rol: String, arma: String, lanzamisiles: bool = false) -> Node3D:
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
	var pantalon := Color(0.14, 0.18, 0.3)
	if rol == "Miliciano":
		pantalon = Color(0.22, 0.28, 0.18)
	elif rol == "Colectivo":
		pantalon = Color(0.07, 0.07, 0.08)
	elif rol == "Soldado del ejército":
		pantalon = Color(0.2, 0.3, 0.17)
	var ropa: ShaderMaterial = Sombreadores.ropa(color, pantalon, Color(0.72, 0.52, 0.4))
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
	# Gorro o casco
	var gorro: MeshInstance3D
	var altura := 0.19
	if rol == "Miliciano":
		var cm := CylinderMesh.new()
		cm.top_radius = 0.15
		cm.bottom_radius = 0.13
		cm.height = 0.05
		gorro = _pieza(cm, Color(0.75, 0.1, 0.1))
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
		gorro = _pieza(sm2, Color(0.22, 0.32, 0.18))
		altura = 0.14
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.07, 0.28)
		gorro = _pieza(bm, Color(0.2, 0.4, 0.75))
	_adjuntar(skel, "Head", gorro, Transform3D(Basis.IDENTITY, cabeza + Vector3(0, altura, 0.01)))
	# Chaleco y mochila
	var ic: int = skel.find_bone("spine_03")
	if ic >= 0:
		var pecho: Vector3 = skel.get_bone_global_rest(ic).origin
		var vm := BoxMesh.new()
		vm.size = Vector3(0.38, 0.32, 0.26)
		_adjuntar(skel, "spine_03", _pieza(vm, Color(0.16, 0.18, 0.2)), Transform3D(Basis.IDENTITY, pecho + Vector3(0, 0.05, 0.0)))
		var mm := BoxMesh.new()
		mm.size = Vector3(0.26, 0.34, 0.14)
		_adjuntar(skel, "spine_03", _pieza(mm, Color(0.12, 0.13, 0.15)), Transform3D(Basis.IDENTITY, pecho + Vector3(0, 0.03, -0.2)))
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
			var bo: MeshInstance3D = _pieza(boca, Color(0.05, 0.05, 0.05))
			bo.position = Vector3(0, 0.5, 0)
			tubo.add_child(bo)
			_adjuntar(skel, "spine_03", tubo, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pecho + Vector3(-0.2, 0.14, 0.08)))
		if rol == "Colectivo":
			var bf := BoxMesh.new()
			bf.size = Vector3(0.2, 0.08, 0.2)
			_adjuntar(skel, "spine_03", _pieza(bf, Color(0.9, 0.55, 0.1)), Transform3D(Basis.IDENTITY, pecho + Vector3(0, 0.2, 0.02)))
	# Arma en la mano derecha: cañón hacia delante del antebrazo, parte alta hacia el pulgar
	var g: Node3D = cargar("res://assets/armas/blaster-%s.glb" % arma)
	var ih2: int = skel.find_bone("hand_r")
	if g != null and ih2 >= 0:
		var mano: Vector3 = skel.get_bone_global_rest(ih2).origin
		var b := Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
		var s := 1.1
		var agarre := Vector3(0, -0.08, -0.08) * s
		_adjuntar(skel, "hand_r", g, Transform3D(b, mano + Vector3(-0.03, 0.0, 0.0) - b * agarre))
		g.scale = Vector3(s, s, s)
	elif g != null:
		g.queue_free()
	return raiz

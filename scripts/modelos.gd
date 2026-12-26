class_name Modelos
extends RefCounted
## Carga de modelos 3D (Kenney y Quaternius, licencia CC0) y del maniquí animado.

const PERSONAJES := "res://assets/humanos/"
static var _biblio: AnimationLibrary
static var _biblio_ruta := ""

const MANIQUI := "res://assets/personajes/mannequin.glb"
const COLECTIVO := "res://assets/personajes/colectivo_rig.glb"
const PERSONAJES_RIG := "res://assets/personajes/"


static func cargar(ruta: String) -> Node3D:
	if not ResourceLoader.exists(ruta):
		return null
	var ps := load(ruta) as PackedScene
	if ps == null:
		return null
	return ps.instantiate() as Node3D


## Vehiculo gratuito convertido (res://assets/vehiculos/<nombre>.glb); null si no esta.
static func vehiculo(nombre: String) -> Node3D:
	return cargar("res://assets/vehiculos/%s.glb" % nombre)


## El rotor principal: la pieza "rotor"/"baling" de mayor extension horizontal.
static func rotor_principal(raiz: Node) -> Node3D:
	var mejor: Node3D = null
	var mx := 0.0
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name).to_lower()
		if nm.contains("rotor") or nm.contains("baling"):
			var a: AABB = (mi as MeshInstance3D).get_aabb()
			var ext: float = maxf(a.size.x, a.size.z)
			if ext > mx:
				mx = ext
				mejor = mi
	return mejor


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


## Lanzamisiles portátil ruso (tipo Igla): tubo verde oliva con boquilla, empuñadura y mira.
## El eje del tubo es Y (la boca mira a +Y).
static func _igla() -> Node3D:
	var n := Node3D.new()
	var verde := Color(0.22, 0.27, 0.16)
	var negro := Color(0.06, 0.06, 0.07)
	var tm := CylinderMesh.new()
	tm.top_radius = 0.045
	tm.bottom_radius = 0.045
	tm.height = 1.5
	n.add_child(_pieza(tm, verde))
	var fm := CylinderMesh.new()
	fm.top_radius = 0.07
	fm.bottom_radius = 0.05
	fm.height = 0.16
	var fl: MeshInstance3D = _pieza(fm, Color(0.3, 0.32, 0.2))
	fl.position = Vector3(0, 0.72, 0)
	n.add_child(fl)
	var bm := CylinderMesh.new()
	bm.top_radius = 0.06
	bm.bottom_radius = 0.06
	bm.height = 0.1
	var bc: MeshInstance3D = _pieza(bm, negro)
	bc.position = Vector3(0, -0.72, 0)
	n.add_child(bc)
	var gm := BoxMesh.new()
	gm.size = Vector3(0.05, 0.22, 0.1)
	var gr: MeshInstance3D = _pieza(gm, negro)
	gr.position = Vector3(0, 0.1, 0.09)
	n.add_child(gr)
	var pm := BoxMesh.new()
	pm.size = Vector3(0.14, 0.12, 0.1)
	var bat: MeshInstance3D = _pieza(pm, Color(0.12, 0.14, 0.1))
	bat.position = Vector3(0, 0.3, 0.1)
	n.add_child(bat)
	var mm := BoxMesh.new()
	mm.size = Vector3(0.03, 0.2, 0.05)
	var mira: MeshInstance3D = _pieza(mm, negro)
	mira.position = Vector3(0.06, 0.15, -0.04)
	n.add_child(mira)
	return n


## Franjas amarilla, azul y roja apiladas, para el bolso tricolor.
static func _tricolor(ancho: float, alto: float, fondo: float) -> Node3D:
	var bolso := Node3D.new()
	var franjas: Array = [Color(0.98, 0.8, 0.05), Color(0.05, 0.2, 0.65), Color(0.8, 0.07, 0.07)]
	for fi in 3:
		var fb := BoxMesh.new()
		fb.size = Vector3(ancho, alto / 3.0, fondo)
		var fm: MeshInstance3D = _pieza(fb, franjas[fi])
		fm.position = Vector3(0, (1.0 - float(fi)) * alto / 3.0, 0)
		bolso.add_child(fm)
	return bolso


## Copia las animaciones del maniqui al esqueleto del personaje (mismos huesos), ajustando las rutas.
static func _rest_mundo(sk: Skeleton3D, i: int) -> Basis:
	var b := Basis.IDENTITY
	while i >= 0:
		b = sk.get_bone_rest(i).basis * b
		i = sk.get_bone_parent(i)
	return b


static func _biblioteca(ruta: String, skel_o: Skeleton3D = null) -> AnimationLibrary:
	if _biblio != null and _biblio_ruta == ruta:
		return _biblio
	var man: Node3D = cargar(MANIQUI)
	if man == null:
		return null
	var ap_m := man.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk_m := man.find_child("Skeleton3D", true, false) as Skeleton3D
	if ap_m == null or sk_m == null:
		man.free()
		return null
	var pref: String = str(ap_m.get_node(ap_m.root_node).get_path_to(sk_m))
	var lib := AnimationLibrary.new()
	for nombre in ap_m.get_animation_list():
		var a: Animation = ap_m.get_animation(nombre).duplicate()
		for t in a.get_track_count():
			var tp: String = str(a.track_get_path(t))
			if tp.begins_with(pref):
				a.track_set_path(t, NodePath(ruta + tp.substr(pref.length())))
				# Reposo distinto entre maniqui y personaje: q = Wo(p)^-1 Wm(p) q_m Wm(b)^-1 Wo(b)
				if skel_o != null and a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					var hueso := String(NodePath(tp).get_concatenated_subnames())
					var ib := sk_m.find_bone(hueso)
					var io := skel_o.find_bone(hueso)
					if ib >= 0 and io >= 0:
						var pm := sk_m.get_bone_parent(ib)
						var po := skel_o.get_bone_parent(io)
						var wpm := _rest_mundo(sk_m, pm) if pm >= 0 else Basis.IDENTITY
						var wpo := _rest_mundo(skel_o, po) if po >= 0 else Basis.IDENTITY
						var izq := wpo.inverse() * wpm
						var der := _rest_mundo(sk_m, ib).inverse() * _rest_mundo(skel_o, io)
						for k in a.track_get_key_count(t):
							var q: Quaternion = a.track_get_key_value(t, k)
							var r := izq * Basis(q) * der
							a.track_set_key_value(t, k, r.get_rotation_quaternion())
		lib.add_animation(nombre, a)
	man.free()
	_biblio = lib
	_biblio_ruta = ruta
	return lib


static func _animar(esc: Node3D, skel: Skeleton3D) -> AnimationPlayer:
	var lib: AnimationLibrary = _biblioteca(str(esc.get_path_to(skel)), skel)
	if lib == null:
		return null
	var ap := AnimationPlayer.new()
	esc.add_child(ap)
	ap.add_animation_library("", lib)
	return ap


## Peinado, cejas y barba segun el rol (los cascos y pasamontañas no dejan ver el pelo).
static func _peinar(skel: Skeleton3D, rol: String, mujer: bool, con_gorra: bool) -> void:
	if rol == "Colectivo" or rol == "Mercenario":
		return
	var opciones: Array = ["Hair_Buns", "Hair_Long", "Hair_BuzzedFemale"] if mujer else ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Buzzed"]
	if con_gorra:
		opciones = ["Hair_BuzzedFemale"] if mujer else ["Hair_Buzzed"]
	var nombres: Array = [opciones[randi() % opciones.size()]]
	if not mujer and randi() % 10 < 3:
		nombres.append("Hair_Beard")
	for n in nombres:
		var h: Node3D = cargar(PERSONAJES + str(n) + ".gltf")
		if h == null:
			continue
		for m in h.find_children("*", "MeshInstance3D", true, false):
			var mi := MeshInstance3D.new()
			mi.mesh = (m as MeshInstance3D).mesh
			_adjuntar(skel, "Head", mi, Transform3D.IDENTITY)
		h.free()


## Elige el modelo propio (atado al mismo esqueleto) que corresponde al rol; "" si no hay.
static func _modelo_completo(rol: String, mujer: bool) -> String:
	match rol:
		"Colectivo":
			var r: int = randi() % 4
			if r == 2:
				return PERSONAJES_RIG + "pasamontanas_rig.glb"
			if r == 3:
				return PERSONAJES_RIG + "encapuchado_rig.glb"
			return COLECTIVO
		"Mercenario":
			return PERSONAJES_RIG + "mercenario_rig.glb"
		"Miliciano":
			return PERSONAJES_RIG + ("miliciana_rig.glb" if mujer else "miliciano_rig.glb")
		"Militar", "Soldado del ejército":
			return PERSONAJES_RIG + "soldado_boina_rig.glb"
		"Soldado EEUU":
			return PERSONAJES_RIG + "soldado_eeuu_rig.glb"
	return PERSONAJES_RIG + ("estudiante_mujer_rig.glb" if mujer else "estudiante_rig.glb")


## El colectivo ya trae boina, chaqueta, chaleco y ametralladora al pecho: solo falta el fusil en la mano derecha.
static func _arma_colectivo(skel: Skeleton3D) -> void:
	var ih2: int = skel.find_bone("hand_r")
	if ih2 >= 0:
		var mano: Vector3 = skel.get_bone_global_rest(ih2).origin
		var b := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
		_adjuntar(skel, "hand_r", _fusil(), Transform3D(b, mano + Vector3(-0.05, -0.02, 0.0)))


## Maniquí humano animado, mirando hacia -Z. Roles:
## Miliciano (uniforme caqui, gorra, franela roja), Militar y Soldado del ejército (camuflado verde,
## boina roja, pañuelo rojo), Colectivo (franela roja, pasamontañas y chaleco negro),
## Mercenario (uniforme gris oscuro y casco) y Civil (ropa de calle y morral tricolor).
## Devuelve null si el modelo no está disponible (se usa entonces el cuerpo hecho con cajas).
static func humano(color: Color, rol: String, _arma: String, lanzamisiles: bool = false, permite_mujer: bool = false) -> Node3D:
	# Personaje de Quaternius (cara, ojos y peinados); si no esta, se usa el maniqui liso.
	var mujer: bool = permite_mujer and randi() % 10 < 3
	# El colectivo tiene su propio modelo (boina roja, chaqueta roja, camuflado), atado al mismo esqueleto
	var ruta_rig := _modelo_completo(rol, mujer)
	var completo: bool = ruta_rig != "" and ResourceLoader.exists(ruta_rig)
	var esc: Node3D = null
	if completo:
		mujer = ruta_rig.contains("mujer") or ruta_rig.contains("miliciana")
		esc = cargar(ruta_rig)
		completo = esc != null
	if esc == null:
		esc = cargar(PERSONAJES + ("Superhero_Female_FullBody.gltf" if mujer else "Superhero_Male_FullBody.gltf"))
	var nuevo: bool = esc != null
	if esc == null:
		mujer = false
		esc = cargar(MANIQUI)
	if esc == null:
		return null
	var skel := esc.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		esc.queue_free()
		return null
	var raiz := Node3D.new()
	esc.rotation.y = PI
	raiz.add_child(esc)
	var ejercito := rol == "Militar" or rol == "Soldado del ejército" or rol == "Soldado EEUU"
	var caqui := rol == "Miliciano"
	var colectivo := rol == "Colectivo"
	var merc := rol == "Mercenario"
	var civil := not (ejercito or caqui or colectivo or merc)
	var camisa: Color = color
	var pantalon := Color(0.16, 0.2, 0.32)
	var manga := 0.62
	if ejercito:
		camisa = Color(0.2, 0.3, 0.13)
		pantalon = Color(0.2, 0.3, 0.13)
		manga = 0.9
	elif caqui:
		camisa = Color(0.62, 0.58, 0.42)
		pantalon = Color(0.56, 0.52, 0.38)
		manga = 0.9
	elif colectivo:
		camisa = Color(0.8, 0.07, 0.07)
		pantalon = Color(0.07, 0.07, 0.08)
		manga = 0.9
	elif merc:
		camisa = Color(0.16, 0.17, 0.19)
		pantalon = Color(0.12, 0.13, 0.15)
		manga = 0.9
	var textura: Texture2D = null
	if nuevo:
		# Mangas largas llegan a la muneca; las cortas, a medio brazo
		manga = 0.62 if manga > 0.7 else 0.34
		var piel := "Piel_%s_%s.png" % ["Mujer" if mujer else "Hombre", "Clara" if randi() % 2 == 0 else "Oscura"]
		if ResourceLoader.exists(PERSONAJES + piel):
			textura = load(PERSONAJES + piel) as Texture2D
	var ropa: Material = Sombreadores.ropa(camisa, pantalon, Color(0.72, 0.52, 0.4), ejercito, manga, caqui or ejercito, textura)
	if completo:
		var mc := StandardMaterial3D.new()
		mc.vertex_color_use_as_albedo = true
		mc.roughness = 0.92
		mc.metallic_specular = 0.15
		ropa = mc
	for mi in esc.find_children("*", "MeshInstance3D", true, false):
		var nm: String = str(mi.name)
		if nuevo and (nm.begins_with("Eyes") or nm.begins_with("Eyebrows")):
			continue
		(mi as MeshInstance3D).material_override = ropa
	var ap: AnimationPlayer
	if nuevo:
		ap = _animar(esc, skel)
	else:
		ap = esc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		ap.active = true
		raiz.set_meta("anim", ap)
		ap.tree_entered.connect(func(): _al_entrar(raiz, ap))

	if completo:
		if rol in ["Miliciano", "Colectivo", "Mercenario", "Militar", "Soldado del ejército", "Soldado EEUU", "Civil"]:
			_arma_colectivo(skel)
		return raiz
	var cabeza: Vector3 = Vector3.ZERO
	var ih: int = skel.find_bone("Head")
	if ih >= 0:
		cabeza = skel.get_bone_global_rest(ih).origin
	# Cubrecabeza
	var gorro: MeshInstance3D
	var altura := 0.19
	var inclina := Basis.IDENTITY
	if ejercito:
		var bo := SphereMesh.new()
		bo.radius = 0.17
		bo.height = 0.13
		gorro = _pieza(bo, Color(0.78, 0.05, 0.05))
		altura = 0.16
		inclina = Basis.from_euler(Vector3(0.0, 0.0, 0.22))
	elif caqui:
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
	elif colectivo:
		var sm := SphereMesh.new()
		sm.radius = 0.145
		sm.height = 0.24
		gorro = _pieza(sm, Color(0.05, 0.05, 0.06))
		altura = 0.13
	elif merc:
		var sm2 := SphereMesh.new()
		sm2.radius = 0.16
		sm2.height = 0.16
		sm2.is_hemisphere = true
		gorro = _pieza(sm2, Color(0.07, 0.07, 0.08))
		altura = 0.09 if nuevo else 0.14
	else:
		# Gorra de calle con visera
		var gc := CylinderMesh.new()
		gc.top_radius = 0.14
		gc.bottom_radius = 0.15
		gc.height = 0.1
		var tonos: Array = [Color(0.15, 0.3, 0.7), Color(0.75, 0.1, 0.1), Color(0.1, 0.1, 0.12)]
		var tono: Color = tonos[int(absf(color.r * 10.0)) % 3]
		gorro = _pieza(gc, tono)
		var vi2 := BoxMesh.new()
		vi2.size = Vector3(0.2, 0.015, 0.1)
		var visera2: MeshInstance3D = _pieza(vi2, tono)
		visera2.position = Vector3(0, -0.035, 0.16)
		gorro.add_child(visera2)
		altura = 0.15
	_adjuntar(skel, "Head", gorro, Transform3D(inclina, cabeza + Vector3(0, altura, 0.01)))
	if nuevo:
		_peinar(skel, rol, mujer, ejercito or caqui or merc)

	var ic: int = skel.find_bone("spine_03")
	if ic >= 0:
		var pecho: Vector3 = skel.get_bone_global_rest(ic).origin
		if ejercito or colectivo or merc:
			# Chaleco tactico
			var vm := BoxMesh.new()
			vm.size = Vector3(0.44, 0.34, 0.3)
			var cv := Color(0.14, 0.2, 0.12)
			if colectivo or merc:
				cv = Color(0.07, 0.07, 0.08)
			_adjuntar(skel, "spine_03", _pieza(vm, cv), Transform3D(Basis.IDENTITY, pecho + Vector3(0, 0.05, 0.0)))
		if merc:
			var mm := BoxMesh.new()
			mm.size = Vector3(0.3, 0.38, 0.16)
			_adjuntar(skel, "spine_03", _pieza(mm, Color(0.08, 0.08, 0.09)), Transform3D(Basis.IDENTITY, pecho + Vector3(0, 0.03, -0.24)))
		if civil:
			# Morral tricolor a la espalda
			_adjuntar(skel, "spine_03", _tricolor(0.28, 0.38, 0.14), Transform3D(Basis.IDENTITY, pecho + Vector3(0, 0.03, -0.22)))
		if lanzamisiles:
			# Lanzamisiles portatil sobre el hombro derecho (en este esqueleto la derecha es -X y el frente +Z)
			_adjuntar(skel, "spine_03", _igla(), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pecho + Vector3(-0.2, 0.14, 0.2)))
	# Bolso tricolor en la cadera de los milicianos
	var ip: int = skel.find_bone("pelvis")
	if ip >= 0 and caqui:
		var cadera: Vector3 = skel.get_bone_global_rest(ip).origin
		_adjuntar(skel, "pelvis", _tricolor(0.1, 0.22, 0.24), Transform3D(Basis.IDENTITY, cadera + Vector3(0.27, 0.1, 0.02)))
	# Parche con la bandera en el brazo izquierdo del ejercito
	if ejercito:
		var ib: int = skel.find_bone("upperarm_l")
		if ib >= 0:
			var hombro: Vector3 = skel.get_bone_global_rest(ib).origin
			var parche := Node3D.new()
			var cols: Array = [Color(0.98, 0.8, 0.05), Color(0.05, 0.2, 0.65), Color(0.8, 0.07, 0.07)]
			for fi in 3:
				var pb := BoxMesh.new()
				pb.size = Vector3(0.1, 0.012, 0.03)
				var pm2: MeshInstance3D = _pieza(pb, cols[fi])
				pm2.position = Vector3(0, 0, (float(fi) - 1.0) * 0.03)
				parche.add_child(pm2)
			_adjuntar(skel, "upperarm_l", parche, Transform3D(Basis.IDENTITY, hombro + Vector3(0.17, 0.045, 0.0)))
	# Fusil de asalto en la mano derecha: el cañón sigue el antebrazo
	var ih2: int = skel.find_bone("hand_r")
	if ih2 >= 0:
		var mano: Vector3 = skel.get_bone_global_rest(ih2).origin
		var b := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
		_adjuntar(skel, "hand_r", _fusil(), Transform3D(b, mano + Vector3(-0.05, -0.02, 0.0)))
	return raiz

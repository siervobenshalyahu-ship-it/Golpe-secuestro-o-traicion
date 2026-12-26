class_name CityWorld
extends Node3D
## Escenario 3D generado por código: calle, edificios con ventanas, barricadas, luces,
## fuego, niebla y explosiones lejanas. El aspecto cambia en cada capítulo.

signal objetivo_completo(tipo: String, pos: Vector3)
signal heli_derribado


class Objetivo extends RefCounted:
	var nodo: Node3D
	var tipo := ""
	var nombre := ""
	var hecho := false
	var prog := 0.0
	var meta := 0.0
	var radio := 2.6
	var etiqueta: Label3D


var player: Player
var objetivos: Array = []
var hechos := 0
var pickups: Array = []
var aliados: Array = []
var cubiertas: Array = []
var amb_t := 1.0
var avion_t := 6.0
var idle := true
var rng := RandomNumberGenerator.new()
var flicker_lights: Array = []
var blast_t := 3.0
var env_data: Dictionary = {}
var lugar := "barrio"
var salida_pos := Vector3(18.0, 0.0, 0.0)
var antiaereos: Array = []
var caracas_nodo: Caracas = null
var inicio_caracas := Vector3(9.8, 62.6, -32.9)
## Los capitulos ocurren en Caracas: punto de la ciudad (x, altura del suelo, z) donde empieza cada zona.
const ZONAS_CAP := {
	"barrio": Vector3(-1628.0, 109.96, -357.0),
	"avenida": Vector3(-200.0, 61.96, -40.0),
	"miraflores": Vector3(-425.0, 49.5, 175.0),
}
var calles: Array = []          # puntos de calle (relativos al inicio de la zona) para colocar cosas al aire libre
var inicio_cap := Vector3(0.0, 2.0, 0.0)


## Mini mapa de los capítulos (zona, enemigos, aliados, objetivos y salida)
func _poner_radar() -> void:
	var viejo := get_node_or_null("CapaRadar")
	if viejo != null:
		viejo.queue_free()
	var capa := CanvasLayer.new()
	capa.name = "CapaRadar"
	capa.layer = 5
	var r := Radar.new()
	r.mundo = self
	r.jugador = player
	r.titulo = {"barrio": "Barrio", "avenida": "Avenida", "miraflores": "Miraflores"}.get(lugar, "Caracas")
	capa.add_child(r)
	add_child(capa)


func _es_abierto() -> bool:
	return lugar == "caracas" or ZONAS_CAP.has(lugar)


func _cargar_calles() -> void:
	calles.clear()
	var f := "res://assets/caracas/calles_zonas.json"
	if not FileAccess.file_exists(f):
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(f))
	if j is Dictionary and (j as Dictionary).has(lugar):
		for q in (j as Dictionary)[lugar]:
			if absf(float(q[1])) <= 4.0:
				calles.append(Vector3(float(q[0]), float(q[1]), float(q[2])))


## Lleva un punto del antiguo escenario cerrado a una calle cercana de Caracas (con su altura).
func _ajustar(p: Vector3) -> Vector3:
	if calles.is_empty():
		return p
	var cand: Array = []
	for c in calles:
		cand.append([Vector2(c.x - p.x, c.z - p.z).length_squared(), c])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var q: Vector3 = cand[rng.randi() % mini(8, cand.size())][1]
	return q + Vector3(0.0, 0.2, 0.0)


func _punto_salida() -> Vector3:
	var mejor := Vector3.ZERO
	var dm := -1.0
	for c in calles:
		var d: float = Vector2(c.x, c.z).length()
		if d >= 55.0 and d <= 100.0 and rng.randf() < 0.1:
			return c + Vector3(0.0, 0.2, 0.0)
		if d > dm and d <= 100.0:
			dm = d
			mejor = c
	return mejor + Vector3(0.0, 0.2, 0.0)


func _inicio_en_calle() -> Vector3:
	var mejor := Vector3(0.0, 0.0, 0.0)
	var dm := 1.0e9
	for c in calles:
		var d: float = Vector2(c.x, c.z).length()
		if d < dm:
			dm = d
			mejor = c
	return mejor + Vector3(0.0, 1.5, 0.0)


func build(env: Dictionary, pdata: Dictionary, sitio: String = "barrio", n_aa: int = 0) -> void:
	env_data = env
	lugar = sitio
	rng.randomize()
	_construir(n_aa)
	player = Player.new()
	player.setup(pdata)
	add_child(player)
	player.position = Vector3(0, 0.1, 0)
	player.yaw = rng.randf() * TAU
	if caracas_nodo != null:
		player.position = inicio_caracas if lugar == "caracas" else inicio_cap
		caracas_nodo.objetivo = player
		if lugar != "caracas":
			_poner_radar()
		_aire_aliado()


## Helicópteros (Bell y EC135) y un dron patrullan el cielo de Caracas.
func _poblar_aire() -> void:
	if player == null:
		return
	var lista := [["heli_bell", 0.9, PI, 105.0, 65.0, 0.12, 0.0], ["heli_chopper", 0.9, 0.0, 135.0, 80.0, -0.10, 2.5], ["dron", 2.0, 0.0, 38.0, 16.0, 0.35, 1.0]]
	for d in lista:
		var pa: PatrullaAerea = PatrullaAerea.crear(str(d[0]), float(d[1]), float(d[2]))
		if pa == null:
			continue
		pa.centro = player
		pa.radio = float(d[3])
		pa.altura = float(d[4])
		pa.vel = float(d[5])
		pa.ang = float(d[6])
		add_child(pa)


func _construir(n_aa: int) -> void:
	_build_environment()
	if lugar == "caracas":
		# Caracas abierta: ciudad real por zonas, sin la arena de combate
		caracas_nodo = Caracas.new()
		caracas_nodo.name = "Caracas"
		add_child(caracas_nodo)
		caracas_nodo.cargar_inicial(inicio_caracas)
		call_deferred("_poblar_aire")
		return
	if ZONAS_CAP.has(lugar):
		# Capitulo dentro de Caracas: el mapa real se desplaza para que el inicio de la zona quede en el origen
		var z: Vector3 = ZONAS_CAP[lugar]
		caracas_nodo = Caracas.new()
		caracas_nodo.name = "Caracas"
		caracas_nodo.desplaz = Vector3(-z.x, -z.y, -z.z)
		caracas_nodo.spawn_mundo = Vector3(0.0, 3.0, 0.0)
		add_child(caracas_nodo)
		caracas_nodo.cargar_inicial(Vector3.ZERO)
		_cargar_calles()
		inicio_cap = _inicio_en_calle()
		salida_pos = _punto_salida()
		_esparcir_items()
		_build_antiaereos(n_aa)
		call_deferred("_build_cobertura")
		return
	_build_ground()
	_build_city()
	_build_props()
	_build_carros()
	_build_tanques()
	_esparcir_items()
	salida_pos = Vector3(0.0, 0.0, -17.0)
	if lugar == "miraflores":
		_build_miraflores()
		salida_pos = Vector3(0.0, 0.0, -21.0)
	elif lugar == "avenida":
		_build_avenida()
	else:
		_build_cuartel()
	_build_antiaereos(n_aa)


## Pasa a otra escena (barrio, avenida, plaza de Miraflores) conservando al jugador.
func cambiar_zona(nuevo: String, n_aa: int) -> void:
	limpiar_objetivos()
	limpiar_aliados()
	clear_enemies()
	for h in get_children():
		if h != player:
			h.queue_free()
	pickups.clear()
	cubiertas.clear()
	flicker_lights.clear()
	antiaereos.clear()
	reflectores.clear()
	lugar = nuevo
	caracas_nodo = null
	_construir(n_aa)
	if caracas_nodo != null:
		player.global_position = inicio_cap
		caracas_nodo.objetivo = player
		_poner_radar()
		_aire_aliado()
	else:
		player.global_position = Vector3(0.0, 0.1, 16.0)
	player.yaw = 0.0


# ------------------------------------------------------------------ helpers
func _mat(c: Color, em: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.92
	if em > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = em
	return m


func _box(size: Vector3, pos: Vector3, color: Color, solid: bool = true, em: float = 0.0) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color, em)
	if not solid:
		mi.position = pos
		add_child(mi)
		return mi
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(mi)
	sb.position = pos
	add_child(sb)
	return sb


func _edificio(size: Vector3, pos: Vector3, color: Color, ventana: Color) -> Node3D:
	var sb := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Sombreadores.fachada(color, ventana, rng.randf() * 50.0)
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.position = pos
	add_child(sb)
	return sb


func _shade(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0.0, 1.0), clampf(c.g * f, 0.0, 1.0), clampf(c.b * f, 0.0, 1.0))


# ------------------------------------------------------------------ construcción
func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var cielo := Sky.new()
	var noche: bool = bool(env_data.get("noche", false))
	if noche:
		var sh := Shader.new()
		sh.code = SHADER_NOCHE
		var snm := ShaderMaterial.new()
		snm.shader = sh
		var topc: Color = env_data["sky"]
		var hor: Color = env_data["fog"]
		snm.set_shader_parameter("top", Vector3(topc.r, topc.g, topc.b))
		snm.set_shader_parameter("horizon", Vector3(hor.r * 0.8, hor.g * 0.8, hor.b * 0.9))
		snm.set_shader_parameter("moon_dir", Vector3(-0.44, 0.64, -0.63))
		cielo.sky_material = snm
	else:
		var psm := ProceduralSkyMaterial.new()
		psm.sky_top_color = env_data["sky"]
		psm.sky_horizon_color = env_data["fog"]
		psm.ground_horizon_color = env_data["fog"]
		psm.ground_bottom_color = Color(0.05, 0.05, 0.06)
		psm.sun_angle_max = 25.0
		cielo.sky_material = psm
	e.sky = cielo
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = env_data["ambient"]
	e.ambient_light_energy = 1.5 if noche else 1.0
	e.fog_enabled = true
	e.fog_light_color = env_data["fog"]
	e.fog_density = float(env_data["fog_density"])
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if _es_abierto():
		# Más contraste y color para la ciudad abierta: menos luz ambiental, niebla suave y ajuste de imagen
		e.ambient_light_energy = 0.7
		e.fog_density = maxf(minf(float(env_data["fog_density"]), 0.012), 0.008)
		e.adjustment_enabled = true
		e.adjustment_contrast = 1.1
		e.adjustment_saturation = 1.2
	we.environment = e
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = env_data["sun"]
	sun.light_energy = float(env_data["light"])
	sun.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	if noche:
		# La luna esta donde esta la luz: se calcula la direccion hacia ella
		sun.rotation_degrees = Vector3(-40.0, 215.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 100.0 if _es_abierto() else 90.0
	add_child(sun)
	if noche:
		_crear_noche(sun)


const SHADER_NOCHE := """
shader_type sky;
uniform vec3 top = vec3(0.02, 0.03, 0.07);
uniform vec3 horizon = vec3(0.1, 0.08, 0.12);
uniform vec3 moon_dir = vec3(0.45, 0.62, 0.64);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float t = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon, top, pow(t, 0.55));
	if (d.y < 0.0) {
		col = horizon * 0.5;
	} else {
		vec3 g = floor(d * 150.0);
		float h = hash(g);
		float star = step(0.9965, h) * smoothstep(0.02, 0.3, d.y);
		col += vec3(star) * (0.5 + 0.5 * hash(g + 7.0));
		float m = dot(d, normalize(moon_dir));
		col += vec3(0.9, 0.93, 1.0) * smoothstep(0.9988, 0.9993, m);
		col += vec3(0.18, 0.22, 0.32) * pow(max(m, 0.0), 80.0);
	}
	COLOR = col;
}
"""

var noche_t := 0.0
var reflectores: Array = []


## Modo nocturno: reflectores que barren el cielo y fuego antiaéreo lejano.
func _crear_noche(sun: DirectionalLight3D) -> void:
	sun.light_energy = maxf(sun.light_energy, 0.8)
	for i in 3:
		var ang: float = TAU * float(i) / 3.0 + 0.6
		var r: float = rng.randf_range(55.0, 85.0)
		var haz := Node3D.new()
		haz.position = Vector3(cos(ang) * r, 0, sin(ang) * r)
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 0.3
		cm.height = 150.0
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.85, 0.92, 1.0, 0.12)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		mi.position = Vector3(0, 75.0, 0)
		haz.add_child(mi)
		add_child(haz)
		haz.rotation = Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		haz.set_meta("fase", rng.randf() * TAU)
		haz.set_meta("vel", rng.randf_range(0.15, 0.35))
		reflectores.append(haz)


func _actualizar_noche(delta: float) -> void:
	noche_t += delta
	for hz in reflectores:
		var h: Node3D = hz
		var f: float = float(h.get_meta("fase")) + noche_t * float(h.get_meta("vel"))
		h.rotation = Vector3(sin(f) * 0.45, 0, cos(f * 0.8) * 0.45)
	# Trazadoras de fuego antiaéreo subiendo al cielo
	trazadora_t -= delta
	if trazadora_t <= 0.0:
		trazadora_t = rng.randf_range(0.12, 0.45)
		var a: float = rng.randf() * TAU
		var rr: float = rng.randf_range(45.0, 95.0)
		var origen := Vector3(cos(a) * rr, 0.5, sin(a) * rr)
		var dir := Vector3(rng.randf_range(-0.25, 0.25), 1.0, rng.randf_range(-0.25, 0.25)).normalized()
		var tr := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.14, 4.0)
		tr.mesh = bm
		var tm := StandardMaterial3D.new()
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tm.albedo_color = Color(1.0, 0.75, 0.25)
		tr.material_override = tm
		add_child(tr)
		tr.global_position = origen
		tr.look_at(origen + dir, Vector3.RIGHT)
		var tw := tr.create_tween()
		tw.tween_property(tr, "global_position", origen + dir * 150.0, 1.6)
		tw.tween_callback(tr.queue_free)


var trazadora_t := 1.0


func _build_ground() -> void:
	var suelo: Node3D = _box(Vector3(220, 1, 220), Vector3(0, -0.5, 0), Color(0.11, 0.11, 0.12))
	for hijo in suelo.get_children():
		var mesh_i := hijo as MeshInstance3D
		if mesh_i != null:
			mesh_i.material_override = Sombreadores.asfalto(Color(0.11, 0.11, 0.12))
	var con_kit: bool = ResourceLoader.exists("res://assets/calles/road-straight.glb")
	if not con_kit:
		# Líneas de la calle
		for i in range(-8, 9):
			_box(Vector3(0.3, 0.03, 3.0), Vector3(0, 0.02, i * 6.0), Color(0.75, 0.7, 0.4), false)
		# Pasos de cebra
		for zz in [-18.0, 18.0]:
			for k in range(-4, 5):
				_box(Vector3(0.7, 0.03, 2.2), Vector3(k * 1.3, 0.025, zz), Color(0.8, 0.8, 0.78), false)
	# Aceras
	_box(Vector3(5, 0.25, 220), Vector3(-9, 0.12, 0), Color(0.22, 0.22, 0.23), false)
	_box(Vector3(5, 0.25, 220), Vector3(9, 0.12, 0), Color(0.22, 0.22, 0.23), false)
	if con_kit:
		_calles_kenney()


func _build_city() -> void:
	var tint: Color = env_data["tint"]
	var win: Color = env_data["window"]
	for i in 30:
		var ang: float = TAU * float(i) / 30.0 + rng.randf_range(-0.08, 0.08)
		var r: float = rng.randf_range(26.0, 42.0)
		var w: float = rng.randf_range(8.0, 14.0)
		var d: float = rng.randf_range(8.0, 14.0)
		var h: float = rng.randf_range(10.0, 34.0)
		if lugar == "miraflores" and sin(ang) * r < -14.0:
			continue
		if _edificio_kenney(ang, r):
			continue
		var pos := Vector3(cos(ang) * r, h * 0.5, sin(ang) * r)
		var b: Node3D = _edificio(Vector3(w, h, d), pos, _shade(tint, rng.randf_range(0.75, 1.15)), win)
		b.rotation.y = -ang
		# Azotea: aire acondicionado y antena con luz roja
		var ac := MeshInstance3D.new()
		var acm := BoxMesh.new()
		acm.size = Vector3(2.0, 1.1, 2.0)
		ac.mesh = acm
		ac.material_override = _mat(Color(0.3, 0.3, 0.32))
		ac.position = Vector3(rng.randf_range(-w * 0.3, w * 0.3), h * 0.5 + 0.55, rng.randf_range(-d * 0.3, d * 0.3))
		b.add_child(ac)
		var ant := MeshInstance3D.new()
		var anm := BoxMesh.new()
		anm.size = Vector3(0.15, 5.0, 0.15)
		ant.mesh = anm
		ant.material_override = _mat(Color(0.12, 0.12, 0.13))
		ant.position = Vector3(w * 0.3, h * 0.5 + 2.5, d * 0.3)
		b.add_child(ant)
		var tip := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = 0.2
		tm.height = 0.4
		tip.mesh = tm
		tip.material_override = _mat(Color(1.0, 0.1, 0.1), 4.0)
		tip.position = Vector3(w * 0.3, h * 0.5 + 5.1, d * 0.3)
		b.add_child(tip)
		# Bandera colgada en algunas fachadas
		if i % 3 == 0:
			var cols: Array = [Color(0.95, 0.8, 0.1), Color(0.1, 0.25, 0.7), Color(0.8, 0.1, 0.1)]
			for fi in 3:
				var fm := MeshInstance3D.new()
				var fb := BoxMesh.new()
				fb.size = Vector3(0.06, 0.5, 2.4)
				fm.mesh = fb
				fm.material_override = _mat(cols[fi])
				fm.position = Vector3(-w * 0.5 - 0.06, h * 0.1 - float(fi) * 0.5, 0.0)
				b.add_child(fm)
	# Silueta lejana
	for i in 26:
		var ang2: float = TAU * float(i) / 26.0 + rng.randf_range(-0.1, 0.1)
		var r2: float = rng.randf_range(62.0, 95.0)
		var h2: float = rng.randf_range(20.0, 60.0)
		if lugar == "barrio" and sin(ang2) * r2 < -45.0 and absf(cos(ang2) * r2) < 60.0:
			continue
		if _lejano_kenney(ang2, r2):
			continue
		var lejos: Node3D = _edificio(Vector3(rng.randf_range(10.0, 20.0), h2, rng.randf_range(10.0, 20.0)),
			Vector3(cos(ang2) * r2, h2 * 0.5, sin(ang2) * r2), _shade(tint, 0.55), win)
		lejos.rotation.y = -ang2


## Pone un modelo 3D. esc > 0: escala fija; esc < 0: se escala para que su lado mayor mida -esc metros.
func _modelo(ruta: String, pos: Vector3, rot_y: float = 0.0, esc: float = 1.0, solido: bool = false, por_planta: bool = false) -> Node3D:
	var m: Node3D = Modelos.cargar(ruta)
	if m == null:
		return null
	var a: AABB = Modelos.caja(m)
	var e: float = esc
	if esc < 0.0:
		var mayor: float = maxf(a.size.x, maxf(a.size.y, a.size.z))
		if por_planta:
			mayor = maxf(a.size.x, a.size.z)
		e = (-esc / mayor) if mayor > 0.0 else 1.0
	var cont: Node3D
	if solido:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = a.size * e
		cs.shape = bs
		cs.position = a.get_center() * e
		sb.add_child(cs)
		cont = sb
	else:
		cont = Node3D.new()
	m.scale = Vector3(e, e, e)
	# apoyar sobre el suelo
	m.position.y = -a.position.y * e
	cont.add_child(m)
	cont.position = pos
	cont.rotation_degrees.y = rot_y
	add_child(cont)
	return cont


const TILE := 12.0


func _calles_kenney() -> void:
	var base := "res://assets/calles/"
	for k in range(-9, 10):
		var nombre := "road-crossing" if (k == 2 or k == -2) else "road-straight"
		_modelo(base + nombre + ".glb", Vector3(0, 0, float(k) * TILE), 90.0, TILE)
	# Farolas a ambos lados, con el brazo hacia la calle
	for k in range(-4, 5):
		var lado: float = 1.0 if k % 2 == 0 else -1.0
		_modelo(base + "light-square.glb", Vector3(lado * 5.7, 0, float(k) * 22.0 + 6.0), 90.0 * lado, TILE)
	# Semáforos en los pasos de peatones
	for zz in [-26.0, 26.0]:
		_modelo(base + "traffic-light.glb", Vector3(5.6, 0, zz), 0.0, TILE)
		_modelo(base + "traffic-light.glb", Vector3(-5.6, 0, -zz), 180.0, TILE)
	# Postes de electricidad
	for k in range(-3, 4):
		_modelo(base + "electricity-pole.glb", Vector3(-6.6, 0, float(k) * 30.0 + 12.0), 0.0, TILE)
	# Conos y vallas de obra alrededor de la zona de combate
	for k in 8:
		var a: float = TAU * float(k) / 8.0 + rng.randf_range(-0.2, 0.2)
		var r: float = rng.randf_range(5.0, 11.0)
		_modelo(base + "construction-cone.glb", Vector3(cos(a) * r, 0, sin(a) * r), rng.randf() * 360.0, 10.0)
	# Contenedores de basura
	for k in 4:
		var zz2: float = (float(k) - 1.5) * 24.0
		_modelo(base + "dumpster.glb", Vector3(7.6 if k % 2 == 0 else -7.6, 0, zz2), 90.0, 8.0, true)


const LETRAS_C := ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n"]
const LETRAS_B := ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "q", "r", "s", "t", "u"]


## Edificio del City Kit de Kenney mirando al centro. Devuelve false si no hay modelos.
var heroes_usados := 0


## Edificios completos de Quaternius (Downtown City MegaKit): pocos, porque tienen muchos poligonos.
func _edificio_heroe(ang: float, r: float) -> bool:
	if lugar == "barrio" or heroes_usados >= 6 or rng.randf() > 0.22:
		return false
	var nombre: String = ["Building_Small_1", "Building_Medium_2_001", "Building_Small_1", "Building_Medium_2_001", "Building_Large_2"][rng.randi() % 5]
	if nombre == "Building_Large_2" and heroes_usados > 2:
		nombre = "Building_Medium_2_001"
	var ruta: String = "res://assets/downtown/%s.gltf" % nombre
	if not ResourceLoader.exists(ruta):
		return false
	# El frente del modelo mira a +Z y el cuerpo se extiende hacia atras
	var rot: float = rad_to_deg(atan2(-cos(ang), -sin(ang)))
	var m: Node3D = _modelo(ruta, Vector3(cos(ang) * (r - 4.0), 0.0, sin(ang) * (r - 4.0)), rot, 1.0, true)
	if m != null:
		heroes_usados += 1
	return m != null


func _edificio_kenney(ang: float, r: float) -> bool:
	if _edificio_heroe(ang, r):
		return true
	var ruta := ""
	var ancho: float = rng.randf_range(10.0, 14.0)
	if lugar == "barrio":
		ruta = "res://assets/barrio/building-type-%s.glb" % LETRAS_B[rng.randi() % LETRAS_B.size()]
		ancho = rng.randf_range(11.0, 15.0)
	elif rng.randf() < 0.4:
		ruta = "res://assets/ciudad/building-skyscraper-%s.glb" % ["a", "b", "c", "d", "e"][rng.randi() % 5]
		ancho = rng.randf_range(11.0, 15.0)
	else:
		ruta = "res://assets/ciudad/building-%s.glb" % LETRAS_C[rng.randi() % LETRAS_C.size()]
	if not ResourceLoader.exists(ruta):
		return false
	var rot: float = rad_to_deg(atan2(-cos(ang), -sin(ang)))
	var m: Node3D = _modelo(ruta, Vector3(cos(ang) * r, 0.0, sin(ang) * r), rot, -ancho, true, true)
	return m != null


## Silueta lejana con edificios de poco detalle.
func _lejano_kenney(ang: float, r: float) -> bool:
	var ruta := "res://assets/ciudad/low-detail-building-%s.glb" % LETRAS_C[rng.randi() % LETRAS_C.size()]
	if not ResourceLoader.exists(ruta):
		return false
	var rot: float = rad_to_deg(atan2(-cos(ang), -sin(ang)))
	var m: Node3D = _modelo(ruta, Vector3(cos(ang) * r, 0.0, sin(ang) * r), rot, -rng.randf_range(14.0, 24.0), false, true)
	return m != null


## Carros abandonados y arboles: dan vida a la calle y sirven de cobertura.
## Punto al azar entre dos radios, siempre fuera del carril central para no cerrar el camino.
func _punto_libre(rmin: float, rmax: float) -> Vector3:
	for _i in 12:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(rmin, rmax)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if absf(p.x) >= 4.5:
			return p
	return Vector3(5.5 if rng.randf() < 0.5 else -5.5, 0.0, rng.randf_range(-rmax, rmax))


func _build_carros() -> void:
	var tipos: Array = ["sedan", "taxi", "police", "truck", "van", "suv", "suv-luxury", "delivery", "ambulance", "hatchback-sports", "sedan-sports", "garbage-truck", "firetruck"]
	# En fila a los lados de la avenida
	for k in range(-6, 7):
		if k % 3 == 0 and rng.randf() < 0.6:
			var lado: float = 1.0 if rng.randf() < 0.5 else -1.0
			var t: String = tipos[rng.randi() % tipos.size()]
			_modelo("res://assets/carros/%s.glb" % t, Vector3(lado * 7.6, 0, float(k) * 7.5 + rng.randf_range(-2.0, 2.0)), 90.0 + (0.0 if lado > 0 else 180.0) + rng.randf_range(-6.0, 6.0), 1.5, true)
	# Atravesados como barricada
	for i in 2:
		var p: Vector3 = _punto_libre(10.0, 20.0)
		var t2: String = tipos[rng.randi() % tipos.size()]
		var c: Node3D = _modelo("res://assets/carros/%s.glb" % t2, p, rng.randf() * 360.0, 1.5, true)
		if c != null:
			cubiertas.append(p)
	# Aires acondicionados no, pero si bolardos y materas a los lados de la avenida
	for k in range(-8, 9):
		if k % 2 != 0:
			_modelo("res://assets/downtown/Prop_Bollard.gltf", Vector3(6.2, 0, float(k) * 6.0), 0.0, 1.0)
			_modelo("res://assets/downtown/Prop_Bollard.gltf", Vector3(-6.2, 0, float(k) * 6.0), 0.0, 1.0)
	for k in range(-6, 7):
		if k % 3 == 0:
			_modelo("res://assets/downtown/Prop_Planter_Single.gltf", Vector3(7.6, 0, float(k) * 6.0 + 3.0), 0.0, 1.0, true)
	if lugar == "barrio":
		for i in 14:
			var a2: float = rng.randf() * TAU
			var r2: float = rng.randf_range(14.0, 30.0)
			_modelo("res://assets/barrio/tree-large.glb", Vector3(cos(a2) * r2, 0, sin(a2) * r2), rng.randf() * 360.0, -rng.randf_range(6.0, 9.0))


func _build_props() -> void:
	var metal := Color(0.22, 0.26, 0.24)
	# Muros de sacos de arena: cobertura para los defensores
	for i in 4:
		var sp: Vector3 = _punto_libre(8.0, 18.0)
		var rot: float = rng.randf() * 180.0
		var muro := Node3D.new()
		add_child(muro)
		muro.position = sp
		muro.rotation_degrees.y = rot
		for fila in 3:
			for k in 4:
				var saco := _box(Vector3(0.95, 0.42, 0.55), Vector3(0, 0, 0), Color(0.56, 0.49, 0.33), fila == 0)
				saco.reparent(muro, false)
				saco.position = Vector3(-1.5 + float(k) * 1.0 + (0.5 if fila % 2 == 1 else 0.0), 0.21 + float(fila) * 0.42, 0.0)
		cubiertas.append(sp)
	# Barricadas
	for i in 4:
		var bp: Vector3 = _punto_libre(8.0, 16.0)
		cubiertas.append(bp)
		var bar: Node3D = _modelo("res://assets/calles/construction-barrier.glb", bp, rng.randf() * 180.0, -3.2, true)
		if bar == null:
			bar = _box(Vector3(3.5, 1.1, 0.7), bp + Vector3(0, 0.55, 0), metal)
			bar.rotation.y = rng.randf() * PI
	# Cajas
	for i in 3:
		var cp: Vector3 = _punto_libre(6.0, 18.0)
		var cr: Node3D = _modelo("res://assets/armas/crate-medium.glb", cp, rng.randf() * 360.0, -1.6, true)
		if cr == null:
			cr = _box(Vector3(1.2, 1.2, 1.2), cp + Vector3(0, 0.6, 0), Color(0.35, 0.26, 0.16))
			cr.rotation.y = rng.randf() * PI
	# Tanques de agua
	for i in 1:
		var tp: Vector3 = _punto_libre(10.0, 20.0)
		var tank := StaticBody3D.new()
		var tm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.2
		cm.bottom_radius = 1.2
		cm.height = 2.2
		tm.mesh = cm
		tm.material_override = _mat(Color(0.2, 0.3, 0.45))
		tank.add_child(tm)
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 1.2
		sh.height = 2.2
		cs.shape = sh
		tank.add_child(cs)
		tank.position = tp + Vector3(0, 1.1, 0)
		add_child(tank)
	# Autos abandonados
	for i in 0:
		var car := _box(Vector3(4.2, 1.0, 1.9), _punto_libre(9.0, 20.0) + Vector3(0, 0.5, 0), Color(0.3, 0.12, 0.1))
		car.rotation.y = rng.randf() * PI
		var cab := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(2.2, 0.8, 1.7)
		cab.mesh = cb
		cab.material_override = _mat(Color(0.18, 0.1, 0.09))
		cab.position = Vector3(-0.2, 0.9, 0)
		car.add_child(cab)
		for wx in [-1.4, 1.4]:
			for wz in [-0.95, 0.95]:
				var wh := MeshInstance3D.new()
				var wc := CylinderMesh.new()
				wc.top_radius = 0.4
				wc.bottom_radius = 0.4
				wc.height = 0.3
				wh.mesh = wc
				wh.material_override = _mat(Color(0.04, 0.04, 0.04))
				wh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				wh.position = Vector3(wx, -0.25, wz)
				car.add_child(wh)
		for lz in [-0.6, 0.6]:
			var hl := MeshInstance3D.new()
			var hb := BoxMesh.new()
			hb.size = Vector3(0.1, 0.2, 0.3)
			hl.mesh = hb
			hl.material_override = _mat(Color(1.0, 0.95, 0.7), 2.0)
			hl.position = Vector3(-2.1, 0.1, lz)
			car.add_child(hl)
	# Postes de luz
	var lamp: Color = env_data["lamp"]
	for i in 6:
		var ang: float = TAU * float(i) / 6.0 + 0.3
		var r: float = 15.0
		var p := Vector3(cos(ang) * r, 0, sin(ang) * r)
		_box(Vector3(0.15, 5.0, 0.15), p + Vector3(0, 2.5, 0), Color(0.1, 0.1, 0.1))
		_box(Vector3(0.6, 0.2, 0.6), p + Vector3(0, 5.1, 0), lamp, false, 4.0)
		var ol := OmniLight3D.new()
		ol.light_color = lamp
		ol.omni_range = 16.0
		ol.light_energy = 1.4
		ol.position = p + Vector3(0, 4.8, 0)
		add_child(ol)
	# Barriles con fuego
	if bool(env_data["fires"]):
		for i in 3:
			var ang: float = rng.randf() * TAU
			var r: float = rng.randf_range(7.0, 12.0)
			var p := Vector3(cos(ang) * r, 0, sin(ang) * r)
			_box(Vector3(0.7, 1.0, 0.7), p + Vector3(0, 0.5, 0), Color(0.3, 0.1, 0.05))
			_box(Vector3(0.5, 0.4, 0.5), p + Vector3(0, 1.1, 0), Color(1.0, 0.45, 0.1), false, 3.0)
			var fl := OmniLight3D.new()
			fl.light_color = Color(1.0, 0.5, 0.2)
			fl.omni_range = 12.0
			fl.light_energy = 1.8
			fl.position = p + Vector3(0, 1.6, 0)
			add_child(fl)
			flicker_lights.append(fl)
			_llamas(p + Vector3(0, 1.2, 0))


# ------------------------------------------------------------------ efectos
func _llamas(pos: Vector3, padre: Node = null) -> void:
	var ps := CPUParticles3D.new()
	ps.amount = 20
	ps.lifetime = 1.3
	ps.direction = Vector3.UP
	ps.spread = 14.0
	ps.initial_velocity_min = 1.2
	ps.initial_velocity_max = 2.4
	ps.gravity = Vector3(0, 0.6, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	ps.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ps.material_override = mat
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.65, 0.1, 1.0))
	g.set_color(1, Color(0.15, 0.15, 0.15, 0.0))
	ps.color_ramp = g
	ps.position = pos
	if padre != null:
		padre.add_child(ps)
	else:
		add_child(ps)


func spawn_explosion(pos: Vector3, size: float, sonido: bool = true) -> void:
	if sonido:
		Sfx.tocar(self, "explosion", -4.0 if size > 4.0 else -9.0)
	var deb := CPUParticles3D.new()
	deb.one_shot = true
	deb.emitting = true
	deb.explosiveness = 1.0
	deb.amount = 16
	deb.lifetime = 0.9
	deb.spread = 180.0
	deb.initial_velocity_min = 5.0
	deb.initial_velocity_max = 11.0
	deb.gravity = Vector3(0, -14.0, 0)
	var dm := BoxMesh.new()
	dm.size = Vector3(0.18, 0.18, 0.18)
	deb.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.15, 0.15, 0.17)
	deb.material_override = dmat
	add_child(deb)
	deb.global_position = pos
	get_tree().create_timer(1.2).timeout.connect(deb.queue_free)
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.15, 0.9)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.45, 0.1)
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.scale = Vector3.ONE * 0.2
	add_child(m)
	m.global_position = pos
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * size, 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(m.queue_free)


func spawn_enemy(kind: String) -> void:
	var e := Enemy.new()
	e.setup(kind, player, self)
	add_child(e)
	var ang: float = rng.randf() * TAU
	var r: float = rng.randf_range(28.0, 36.0)
	e.global_position = player.global_position + Vector3(cos(ang) * r, rng.randf_range(7.0, 12.0), sin(ang) * r)
	var big: bool = kind != "drone"
	if kind == "boss":
		e.global_position = player.global_position + Vector3(cos(ang) * 30.0, 14.0, sin(ang) * 30.0)
	e.died.connect(func(pos: Vector3):
		_primera_baja()
		if kind == "heli":
			spawn_wreck(pos)
			heli_derribado.emit()
			soltar_item("misil", pos + Vector3(2.0, 0, 1.0))
			soltar_item("balas", pos + Vector3(-2.0, 0, -1.0))
			return
		spawn_explosion(pos, 8.0 if kind == "boss" else (5.0 if big else 2.5))
		if kind == "boss":
			spawn_explosion(pos + Vector3(3, 1, 0), 6.0)
			spawn_explosion(pos + Vector3(-3, -1, 2), 6.0)
		_soltar_botin(pos, kind)
	)


var primera_baja := false


## El primer enemigo caído del capítulo: un aliado lo grita (con voz y texto).
func _primera_baja() -> void:
	if primera_baja or idle:
		return
	primera_baja = true
	var frase := "¡Cayó el primero!"
	var quien := "milicia 1"
	var vivos: Array = []
	for a in aliados:
		if is_instance_valid(a):
			vivos.append(a)
	if not vivos.is_empty():
		var al: Node = vivos[rng.randi() % vivos.size()]
		quien = "%s %d" % [str(al.get("rol")), int(al.get("indice"))]
	Voz.grito(frase, quien, true)
	var h: Node = get_tree().get_first_node_in_group("hud")
	if h != null and h.has_method("aviso"):
		h.call("aviso", frase)


func alive_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


func clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()


func _process(delta: float) -> void:
	if idle and player != null:
		player.yaw += delta * 0.12
	_actualizar_botiquines(delta)
	if bool(env_data.get("noche", false)):
		_actualizar_noche(delta)
	if not idle:
		avion_t -= delta
		if avion_t <= 0.0:
			avion_t = rng.randf_range(70.0, 110.0)
			_lanzar_aviones()
	if not idle:
		amb_t -= delta
		if amb_t <= 0.0:
			amb_t = rng.randf_range(1.8, 3.5)
			Sfx.tocar(self, "disparo", rng.randf_range(-30.0, -22.0))
	if not idle and player != null and _es_abierto():
		_ambiente_guerra(delta)
		heli_desemb_t -= delta
		if heli_desemb_t <= 0.0:
			heli_desemb_t = rng.randf_range(40.0, 60.0)
			helicoptero_desembarco()
	var tms: float = float(Time.get_ticks_msec()) * 0.012
	for i in flicker_lights.size():
		var l: OmniLight3D = flicker_lights[i]
		l.light_energy = 1.8 + sin(tms + float(i) * 2.0) * 0.4 + rng.randf_range(-0.15, 0.15)
	var blasts: float = float(env_data.get("blasts", 0.0))
	if blasts > 0.0:
		blast_t -= delta
		if blast_t <= 0.0:
			blast_t = blasts * rng.randf_range(0.6, 1.4)
			var a: float = rng.randf() * TAU
			var rr: float = rng.randf_range(50.0, 80.0)
			spawn_explosion(Vector3(cos(a) * rr, rng.randf_range(1.0, 10.0), sin(a) * rr), rng.randf_range(6.0, 12.0))


## Explosiones lejanas y misiles de ambiente alrededor del jugador (baratos: sin luces)
var exp_t := 2.0
var misil_amb_t := 6.0


func _ambiente_guerra(delta: float) -> void:
	exp_t -= delta
	if exp_t <= 0.0:
		exp_t = rng.randf_range(1.6, 3.8)
		var a: float = rng.randf() * TAU
		var rr: float = rng.randf_range(35.0, 110.0)
		var c: Vector3 = player.global_position
		spawn_explosion(Vector3(c.x + cos(a) * rr, c.y + rng.randf_range(0.5, 6.0), c.z + sin(a) * rr), rng.randf_range(4.0, 10.0))
	misil_amb_t -= delta
	if misil_amb_t <= 0.0:
		misil_amb_t = rng.randf_range(5.0, 9.0)
		var c2: Vector3 = player.global_position
		var a1: float = rng.randf() * TAU
		var a2: float = a1 + rng.randf_range(-0.8, 0.8)
		var blanco := Node3D.new()
		add_child(blanco)
		blanco.global_position = c2 + Vector3(cos(a2) * rng.randf_range(70.0, 120.0), 0.5, sin(a2) * rng.randf_range(70.0, 120.0))
		get_tree().create_timer(7.0).timeout.connect(blanco.queue_free)
		lanzar_misil(c2 + Vector3(cos(a1) * 28.0, 14.0, sin(a1) * 28.0), blanco)


# ------------------------------------------------------------------ objetos en el suelo
## Tipos: vida (botiquín), chaleco, balas (cartuchos) y misil.
func soltar_item(tipo: String, pos: Vector3) -> void:
	var n := Node3D.new()
	n.set_meta("tipo", tipo)
	var etiqueta := ""
	var col := Color(1, 1, 1)
	match tipo:
		"vida":
			etiqueta = "VIDA"
			col = Color(0.2, 0.9, 0.35)
			var caja := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.6, 0.5, 0.6)
			caja.mesh = bm
			caja.material_override = _mat(Color(0.9, 0.9, 0.9), 0.6)
			n.add_child(caja)
			var c1 := MeshInstance3D.new()
			var b1 := BoxMesh.new()
			b1.size = Vector3(0.62, 0.14, 0.14)
			c1.mesh = b1
			c1.material_override = _mat(Color(0.9, 0.1, 0.1), 2.0)
			n.add_child(c1)
			var c2 := MeshInstance3D.new()
			var b2 := BoxMesh.new()
			b2.size = Vector3(0.14, 0.52, 0.62)
			c2.mesh = b2
			c2.material_override = _mat(Color(0.9, 0.1, 0.1), 2.0)
			n.add_child(c2)
		"chaleco":
			etiqueta = "CHALECO"
			col = Color(0.35, 0.6, 1.0)
			var torso := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(0.6, 0.7, 0.28)
			torso.mesh = tb
			torso.material_override = _mat(Color(0.12, 0.2, 0.45), 1.0)
			n.add_child(torso)
			for lado in [-1.0, 1.0]:
				var hb := BoxMesh.new()
				hb.size = Vector3(0.16, 0.22, 0.3)
				var hm := MeshInstance3D.new()
				hm.mesh = hb
				hm.material_override = _mat(Color(0.12, 0.2, 0.45), 1.0)
				hm.position = Vector3(lado * 0.2, 0.42, 0)
				n.add_child(hm)
			var pl := MeshInstance3D.new()
			var pb := BoxMesh.new()
			pb.size = Vector3(0.36, 0.34, 0.31)
			pl.mesh = pb
			pl.material_override = _mat(Color(0.5, 0.7, 1.0), 1.4)
			n.add_child(pl)
		"balas":
			etiqueta = "BALAS"
			col = Color(1.0, 0.8, 0.2)
			var cj := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(0.6, 0.3, 0.4)
			cj.mesh = cb
			cj.material_override = _mat(Color(0.25, 0.3, 0.2), 0.6)
			n.add_child(cj)
			for k in 5:
				var cm := CylinderMesh.new()
				cm.top_radius = 0.045
				cm.bottom_radius = 0.045
				cm.height = 0.3
				var cu := MeshInstance3D.new()
				cu.mesh = cm
				cu.material_override = _mat(Color(1.0, 0.78, 0.2), 1.8)
				cu.position = Vector3(-0.2 + float(k) * 0.1, 0.28, 0)
				n.add_child(cu)
		"misil":
			etiqueta = "MISIL"
			col = Color(1.0, 0.5, 0.2)
			var tb2 := CylinderMesh.new()
			tb2.top_radius = 0.09
			tb2.bottom_radius = 0.09
			tb2.height = 1.0
			var tu := MeshInstance3D.new()
			tu.mesh = tb2
			tu.material_override = _mat(Color(0.22, 0.27, 0.16), 0.8)
			tu.rotation.z = PI * 0.5
			n.add_child(tu)
			var pm := CylinderMesh.new()
			pm.top_radius = 0.0
			pm.bottom_radius = 0.09
			pm.height = 0.25
			var pu := MeshInstance3D.new()
			pu.mesh = pm
			pu.material_override = _mat(Color(0.9, 0.15, 0.1), 2.0)
			pu.rotation.z = -PI * 0.5
			pu.position = Vector3(0.6, 0, 0)
			n.add_child(pu)
	var lb := Label3D.new()
	lb.text = etiqueta
	lb.font_size = 40
	lb.pixel_size = 0.012
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = col
	lb.outline_size = 10
	lb.position = Vector3(0, 0.85, 0)
	n.add_child(lb)
	add_child(n)
	if caracas_nodo != null and lugar != "caracas":
		var q: Vector3 = _ajustar(pos)
		n.global_position = Vector3(q.x, q.y + 0.9, q.z)
	else:
		n.global_position = Vector3(pos.x, 0.9, pos.z)
	pickups.append(n)


func soltar_botiquin(pos: Vector3) -> void:
	soltar_item("vida", pos)


## Lo que sueltan los enemigos al caer.
func _soltar_botin(pos: Vector3, kind: String) -> void:
	var k: float = GameState.dif("botiquin")
	if kind == "drone":
		var r: float = rng.randf()
		if r < 0.18 * k:
			soltar_item("vida", pos)
		elif r < 0.18 * k + 0.3:
			soltar_item("balas", pos)
		elif r < 0.18 * k + 0.3 + 0.07 * k:
			soltar_item("chaleco", pos)
		elif r < 0.18 * k + 0.3 + 0.07 * k + 0.05:
			soltar_item("misil", pos)
	else:
		soltar_item("vida", pos + Vector3(1.5, 0, 0))
		soltar_item("chaleco", pos + Vector3(-1.5, 0, 0))
		soltar_item("balas", pos + Vector3(0, 0, 1.5))
		soltar_item("misil", pos + Vector3(0, 0, -1.5))


## Reparte objetos por el suelo al empezar el capítulo.
func _esparcir_items() -> void:
	var k: float = GameState.dif("botiquin")
	var lista: Array = []
	for i in maxi(int(round(5.0 * k)), 2):
		lista.append("vida")
	for i in maxi(int(round(4.0 * k)), 1):
		lista.append("chaleco")
	for i in 9:
		lista.append("balas")
	for i in 3:
		lista.append("misil")
	for t in lista:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(5.0, 24.0)
		soltar_item(str(t), Vector3(cos(a) * r, 0, sin(a) * r))


func _actualizar_botiquines(delta: float) -> void:
	if player == null or pickups.is_empty():
		return
	var t: float = float(Time.get_ticks_msec()) * 0.003
	for n in pickups.duplicate():
		var nd: Node3D = n
		nd.rotation.y += delta * 2.0
		nd.position.y = 0.9 + sin(t + nd.position.x) * 0.12
		if nd.global_position.distance_to(player.global_position + Vector3(0, 1.0, 0)) < 1.9:
			if player.recoger(str(nd.get_meta("tipo", "vida"))):
				Sfx.tocar(self, "recoger")
				pickups.erase(n)
				nd.queue_free()


## Tanques del ejército que defienden la zona.
func _build_tanques() -> void:
	var cant: int = 2 if (lugar == "avenida" or lugar == "miraflores") else 1
	for i in cant:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(14.0, 23.0)
		var tk := Tanque.new()
		add_child(tk)
		tk.position = Vector3(cos(a) * r, 0, sin(a) * r)
		tk.rotation.y = rng.randf() * TAU
		cubiertas.append(tk.position)


## Cazas venezolanos que cruzan el cielo en formación dejando humo tricolor.
func _lanzar_aviones() -> void:
	var ang: float = rng.randf() * TAU
	var dir := Vector3(cos(ang), 0, sin(ang))
	var lado := Vector3(-dir.z, 0, dir.x)
	var alto: float = rng.randf_range(48.0, 64.0)
	var desvio: float = rng.randf_range(-20.0, 20.0)
	for k in 3:
		var av := Avion.new()
		add_child(av)
		av.dir = dir
		var fila: float = float(k) - 1.0
		av.global_position = dir * -190.0 + lado * (desvio + fila * 16.0) + dir * (-absf(fila) * 14.0) + Vector3(0, alto, 0)
		av.look_at(av.global_position + dir, Vector3.UP)
	Sfx.tocar(self, "jet", -6.0)


# ------------------------------------------------------------------ objetivos de misión
func limpiar_objetivos() -> void:
	for o in objetivos:
		var ob: Objetivo = o
		if is_instance_valid(ob.nodo):
			ob.nodo.queue_free()
	objetivos.clear()
	hechos = 0


func crear_objetivos(tipo: String, n: int, nombre: String, secs: float = 0.0) -> void:
	limpiar_objetivos()
	var base_ang: float = rng.randf() * TAU
	for k in n:
		var ang: float = base_ang + TAU * float(k) / float(maxi(n, 1)) + rng.randf_range(-0.3, 0.3)
		var r: float = rng.randf_range(9.0, 19.0)
		var p := Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if tipo == "salida" or tipo == "puerta":
			p = salida_pos
		elif tipo == "zona":
			p = Vector3(cos(base_ang) * 10.0, 0.0, sin(base_ang) * 10.0)
		_nuevo_objetivo(tipo, p, nombre, secs)


func _nuevo_objetivo(tipo: String, p: Vector3, nombre: String, secs: float) -> void:
	var o := Objetivo.new()
	o.tipo = tipo
	o.nombre = nombre
	var col := Color(0.3, 1.0, 0.5)
	match tipo:
		"rescate":
			col = Color(1.0, 0.85, 0.2)
		"sabotaje":
			col = Color(0.3, 0.85, 1.0)
			o.meta = 2.5
			o.radio = 3.4
		"zona":
			col = Color(1.0, 0.6, 0.2)
			o.meta = secs
			o.radio = 8.0
		"salida":
			col = Color(1.0, 1.0, 1.0)
			o.radio = 3.0
		"puerta":
			col = Color(0.4, 0.85, 1.0)
			o.radio = 3.5
	var nodo := Node3D.new()
	add_child(nodo)
	nodo.position = p if (tipo == "puerta" or tipo == "salida" or caracas_nodo == null) else _ajustar(p)
	o.nodo = nodo
	# Columna de luz
	var pil := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.7
	pm.bottom_radius = 0.7
	pm.height = 14.0
	pil.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(col.r, col.g, col.b, 0.28)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pil.material_override = pmat
	pil.position = Vector3(0, 7.0, 0)
	nodo.add_child(pil)
	if tipo == "zona":
		var aro := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = o.radio
		am.bottom_radius = o.radio
		am.height = 0.08
		aro.mesh = am
		var amat := StandardMaterial3D.new()
		amat.albedo_color = Color(col.r, col.g, col.b, 0.22)
		amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		aro.material_override = amat
		aro.position = Vector3(0, 0.06, 0)
		nodo.add_child(aro)
	if tipo == "rescate" or tipo == "aviso":
		var cuerpo := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.26
		cm.height = 1.4
		cuerpo.mesh = cm
		cuerpo.material_override = _mat(col.darkened(0.2))
		cuerpo.position = Vector3(0, 0.7, 0)
		nodo.add_child(cuerpo)
		var cab := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.2
		hm.height = 0.4
		cab.mesh = hm
		cab.material_override = _mat(Color(0.75, 0.55, 0.42))
		cab.position = Vector3(0, 1.55, 0)
		nodo.add_child(cab)
	if tipo == "sabotaje" or tipo == "zona":
		var torre := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.8, 3.2, 0.8)
		torre.mesh = tm
		torre.material_override = _mat(Color(0.15, 0.17, 0.2))
		torre.position = Vector3(0, 1.6, 0)
		nodo.add_child(torre)
		var luz := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.35
		lm.height = 0.7
		luz.mesh = lm
		luz.material_override = _mat(col, 4.0)
		luz.position = Vector3(0, 3.4, 0)
		nodo.add_child(luz)
	var lb := Label3D.new()
	lb.text = nombre
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = 44
	lb.pixel_size = 0.01
	lb.outline_size = 14
	lb.modulate = col
	lb.no_depth_test = true
	lb.position = Vector3(0, 4.4, 0)
	nodo.add_child(lb)
	o.etiqueta = lb
	objetivos.append(o)


func actualizar_objetivos(delta: float) -> void:
	if player == null:
		return
	for o in objetivos:
		var ob: Objetivo = o
		if ob.hecho:
			continue
		var d: float = Vector2(player.global_position.x - ob.nodo.global_position.x,
			player.global_position.z - ob.nodo.global_position.z).length()
		var dentro: bool = d <= ob.radio
		var completo := false
		if ob.meta <= 0.0:
			completo = dentro
		else:
			if dentro:
				ob.prog += delta
			elif ob.tipo == "zona":
				ob.prog = maxf(ob.prog - delta * 0.5, 0.0)
			ob.etiqueta.text = "%s %d%%" % [ob.nombre, int(clampf(ob.prog / ob.meta, 0.0, 1.0) * 100.0)]
			completo = ob.prog >= ob.meta
		if completo:
			ob.hecho = true
			hechos += 1
			Sfx.tocar(self, "recoger")
			var pos: Vector3 = ob.nodo.global_position
			ob.nodo.queue_free()
			objetivo_completo.emit(ob.tipo, pos)


## Texto de ayuda: distancia y hacia dónde queda el objetivo pendiente más cercano.
func guia() -> String:
	if player == null:
		return ""
	var mejor: Objetivo = null
	var md := 1e9
	for o in objetivos:
		var ob: Objetivo = o
		if ob.hecho:
			continue
		var d: float = ob.nodo.global_position.distance_to(player.global_position)
		if d < md:
			md = d
			mejor = ob
	if mejor == null:
		return ""
	var to: Vector3 = mejor.nodo.global_position - player.global_position
	var loc: Vector3 = to.rotated(Vector3.UP, -player.yaw)
	var a: float = rad_to_deg(atan2(loc.x, -loc.z))
	var dir := "ADELANTE"
	if absf(a) > 140.0:
		dir = "ATRÁS"
	elif a > 35.0:
		dir = "A LA DERECHA"
	elif a < -35.0:
		dir = "A LA IZQUIERDA"
	return "%d m · %s" % [int(md), dir]


# ------------------------------------------------------------------ EMP
func emp(pos: Vector3) -> void:
	Sfx.tocar(self, "emp", -3.0)
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.8, 1.0, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	add_child(m)
	m.global_position = pos + Vector3(0, 1.0, 0)
	m.scale = Vector3.ONE * 0.5
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * 26.0, 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(m.queue_free)
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en != null and en.global_position.distance_to(pos) < 27.0:
			en.take_damage(40.0 if en.kind == "boss" else 70.0)


# ------------------------------------------------------------------ defensores del barrio
func crear_aliados(n: int) -> void:
	limpiar_aliados()
	var roles: Array = ["milicia", "colectivo", "milicia", "gente"]
	var total: int = n + clampi(n / 2, 2, 4)      # los últimos son soldados estadounidenses
	if lugar == "miraflores":
		total += 6                                 # guardia extra que defiende el Palacio
	for k in total:
		var a := Aliado.new()
		a.setup("eeuu" if k >= n else str(roles[k % 4]), k)
		add_child(a)
		var ang: float = TAU * float(k) / float(maxi(total, 1)) + rng.randf_range(-0.3, 0.3)
		var r: float = rng.randf_range(7.0, 15.0)
		a.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if caracas_nodo != null and lugar != "caracas":
			a.position = _ajustar(a.position)
		aliados.append(a)


## Vehículos, tanques y contenedores de basura repartidos por las calles: sirven para cubrirse (los aliados también los usan)
func _build_cobertura() -> void:
	if calles.is_empty():
		return
	var tipos: Array = ["truck", "garbage-truck", "firetruck", "van", "delivery", "police", "suv", "sedan", "taxi", "ambulance"]
	for i in 14:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(8.0, 38.0)
		var p: Vector3 = _ajustar(Vector3(cos(a) * r, 0.0, sin(a) * r))
		if Vector2(p.x, p.z).length() < 4.0:
			continue
		var t: String = tipos[rng.randi() % tipos.size()]
		var grande: bool = t in ["truck", "garbage-truck", "firetruck", "delivery", "ambulance", "van"]
		var c: Node3D = _modelo("res://assets/carros/%s.glb" % t, p, rng.randf() * 360.0, -(7.0 if grande else 4.4), true, true)
		if c != null:
			cubiertas.append(p)
	for i in 8:
		var a2: float = rng.randf() * TAU
		var r2: float = rng.randf_range(7.0, 30.0)
		var p2: Vector3 = _ajustar(Vector3(cos(a2) * r2, 0.0, sin(a2) * r2))
		var cont := Node3D.new()
		add_child(cont)
		cont.position = p2
		cont.rotation.y = rng.randf() * TAU
		var cuerpo: Node3D = _box(Vector3(1.9, 1.3, 1.0), Vector3(0, 0.65, 0), Color(0.12, 0.34, 0.2), true)
		cuerpo.reparent(cont, false)
		cuerpo.position = Vector3(0, 0.65, 0)
		var tapa: Node3D = _box(Vector3(2.0, 0.12, 1.1), Vector3(0, 1.36, 0), Color(0.08, 0.2, 0.12), false)
		tapa.reparent(cont, false)
		tapa.position = Vector3(0, 1.36, 0)
		cubiertas.append(p2)
	for i in 3:
		var a3: float = rng.randf() * TAU
		var p3: Vector3 = _ajustar(Vector3(cos(a3) * 24.0, 0.0, sin(a3) * 24.0))
		var tk := Tanque.new()
		add_child(tk)
		tk.position = p3
		tk.rotation.y = rng.randf() * TAU
		cubiertas.append(p3)


## Un helicóptero aliado desciende, aterriza, baja soldados y vuelve a despegar.
func helicoptero_desembarco() -> void:
	if player == null or not _es_abierto():
		return
	var m: Node3D = Modelos.vehiculo("heli_bell")
	if m == null:
		return
	var a: float = rng.randf() * TAU
	var suelo: Vector3 = _ajustar(player.global_position + Vector3(cos(a) * 30.0, 0.0, sin(a) * 30.0))
	var h := Node3D.new()
	m.scale = Vector3(0.9, 0.9, 0.9)
	m.rotation.y = PI
	h.add_child(m)
	add_child(h)
	h.global_position = suelo + Vector3(cos(a) * 90.0, 70.0, sin(a) * 90.0)
	h.look_at(suelo, Vector3.UP)
	var rotor: Node3D = Modelos.rotor_principal(m)
	var giro := get_tree().create_tween().set_loops()
	if rotor != null:
		giro.tween_property(rotor, "rotation:y", TAU, 0.08).as_relative()
	Sfx.tocar(self, "canon", -12.0)
	var tw := get_tree().create_tween()
	tw.tween_property(h, "global_position", suelo + Vector3(0, 0.15, 0), 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		for k in 4:
			var al := Aliado.new()
			al.setup("eeuu", 40 + k)
			add_child(al)
			var ang: float = TAU * float(k) / 4.0 + 0.6
			al.global_position = suelo + Vector3(cos(ang) * 3.5, 0.2, sin(ang) * 3.5)
			aliados.append(al)
		Voz.decir("¡Refuerzos en tierra, cubran la zona!", "Radio"))
	tw.tween_interval(3.5)
	tw.tween_property(h, "global_position", suelo + Vector3(-cos(a) * 60.0, 80.0, -sin(a) * 60.0), 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		giro.kill()
		h.queue_free())


var heli_desemb_t := 25.0


## Helicópteros y drones aliados que combaten junto al jugador, y soldados estadounidenses de apoyo
func _aire_aliado() -> void:
	for n in get_tree().get_nodes_in_group("aliados_aereos"):
		n.queue_free()
	if player == null:
		return
	# nombre, escala, giro, radio, altura, velocidad, fase, alcance, misil
	var lista := [
		["heli_bell", 0.9, PI, 48.0, 30.0, 0.16, 0.0, 95.0, true],
		["heli_chopper", 0.9, 0.0, 62.0, 38.0, -0.13, 2.1, 95.0, true],
		["heli_bell", 0.9, PI, 80.0, 46.0, 0.10, 4.2, 100.0, true],
		["dron", 2.0, 0.0, 14.0, 9.0, 0.5, 0.0, 50.0, false],
		["dron", 2.0, 0.0, 22.0, 13.0, -0.4, 2.0, 50.0, false],
		["dron", 2.0, 0.0, 30.0, 11.0, 0.3, 4.0, 50.0, false],
	]
	for d in lista:
		var pa: PatrullaAerea = PatrullaAerea.crear(str(d[0]), float(d[1]), float(d[2]))
		if pa == null:
			continue
		pa.centro = player
		pa.radio = float(d[3])
		pa.altura = float(d[4])
		pa.vel = float(d[5])
		pa.ang = float(d[6])
		pa.alcance = float(d[7])
		pa.con_misil = bool(d[8])
		pa.ataca = true
		pa.mundo = self
		add_child(pa)
		pa.marcar_aliado()


func limpiar_aliados() -> void:
	for a in aliados:
		if is_instance_valid(a):
			(a as Node).queue_free()
	aliados.clear()


func disparo_aliado(desde: Vector3, objetivo: Node3D) -> void:
	if objetivo == null or not is_instance_valid(objetivo):
		return
	var hasta: Vector3 = objetivo.global_position + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.5, 1.5))
	var dist: float = hasta.distance_to(desde)
	if dist < 0.5:
		return
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, dist)
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 1.0, 0.6)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	add_child(m)
	m.global_position = (desde + hasta) * 0.5
	var up: Vector3 = Vector3.UP
	if absf((hasta - desde).normalized().y) > 0.99:
		up = Vector3.RIGHT
	m.look_at(hasta, up)
	var tw := m.create_tween()
	tw.tween_interval(0.06)
	tw.tween_callback(m.queue_free)
	var d: float = 20.0
	if player != null:
		d = player.global_position.distance_to(desde)
	Sfx.tocar(self, "disparo", clampf(-13.0 - d * 0.35, -40.0, -13.0))
	if rng.randf() < 0.5 and objetivo.has_method("take_damage"):
		objetivo.call("take_damage", 2.5)


# ------------------------------------------------------------------ baterías antiaéreas
func _build_antiaereos(n: int) -> void:
	for k in n:
		var a := AntiAereo.new()
		add_child(a)
		var ang: float = TAU * (float(k) + 0.5) / float(maxi(n, 1)) + 0.4
		var r: float = rng.randf_range(13.0, 17.0)
		a.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if caracas_nodo != null and lugar != "caracas":
			a.position = _ajustar(a.position)
		antiaereos.append(a)


func disparo_antiaereo(desde: Vector3, objetivo: Node3D) -> void:
	if objetivo == null or not is_instance_valid(objetivo):
		return
	var hasta: Vector3 = objetivo.global_position + Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(-0.8, 0.8), rng.randf_range(-1.2, 1.2))
	var dist: float = hasta.distance_to(desde)
	if dist < 1.0:
		return
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.12, dist)
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.15)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.1)
	mat.emission_energy_multiplier = 3.0
	m.material_override = mat
	add_child(m)
	m.global_position = (desde + hasta) * 0.5
	var up: Vector3 = Vector3.UP
	if absf((hasta - desde).normalized().y) > 0.99:
		up = Vector3.RIGHT
	m.look_at(hasta, up)
	var tw := m.create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(m.queue_free)
	var d: float = 20.0
	if player != null:
		d = player.global_position.distance_to(desde)
	Sfx.tocar(self, "canon", clampf(-8.0 - d * 0.2, -34.0, -8.0))
	if rng.randf() < 0.65 and objetivo.has_method("take_damage"):
		var en := objetivo as Enemy
		var dano_hit: float = 6.0 if (en != null and en.kind == "boss") else 16.0
		objetivo.call("take_damage", dano_hit)
		spawn_explosion(hasta, 1.4, false)


## Un helicóptero derribado cae girando, echando fuego y humo, y explota al tocar el suelo.
func spawn_wreck(pos: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = pos
	var cuerpo := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.95
	cm.height = 4.0
	cuerpo.mesh = cm
	cuerpo.material_override = _mat(Color(0.1, 0.1, 0.12))
	cuerpo.rotation.x = PI * 0.5
	n.add_child(cuerpo)
	var cola := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.35, 0.4, 3.6)
	cola.mesh = tm
	cola.material_override = _mat(Color(0.1, 0.1, 0.12))
	cola.position = Vector3(0, 0.3, 3.7)
	n.add_child(cola)
	var rotor := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(9.0, 0.05, 0.35)
	rotor.mesh = rm
	rotor.material_override = _mat(Color(0.3, 0.3, 0.33))
	rotor.position = Vector3(0, 1.2, 0)
	n.add_child(rotor)
	_llamas(Vector3(0, 0.4, 0.8), n)
	# Los soldados caen con el helicóptero
	for lado in [-1.0, 1.0]:
		var sd: Node3D = Modelos.humano(Color(0.16, 0.17, 0.19), "Mercenario", "r")
		if sd != null:
			sd.scale = Vector3(0.85, 0.85, 0.85)
			sd.position = Vector3(lado * 1.3, -1.0, 0.5)
			n.add_child(sd)
			Modelos.anim(sd, "Death01", 0.0)
	Sfx.tocar(self, "explosion", -8.0)
	var dur: float = clampf(pos.y / 7.0, 0.9, 2.2)
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "global_position:y", 0.8, dur).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "rotation:y", 14.0, dur)
	tw.tween_property(n, "rotation:z", 1.1, dur)
	tw.tween_property(rotor, "rotation:y", 40.0, dur)
	tw.chain().tween_callback(func():
		spawn_explosion(n.global_position, 8.0)
		n.queue_free()
	)


# ------------------------------------------------------------------ lugares
func _palma(p: Vector3) -> void:
	var alto: float = rng.randf_range(5.0, 7.5)
	var tr := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.18
	tm.bottom_radius = 0.28
	tm.height = alto
	tr.mesh = tm
	tr.material_override = _mat(Color(0.35, 0.26, 0.16))
	tr.position = p + Vector3(0, alto * 0.5, 0)
	add_child(tr)
	for k in 7:
		var hoja := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.35, 0.06, 3.2)
		hoja.mesh = hm
		hoja.material_override = _mat(Color(0.12, 0.4, 0.15))
		hoja.position = p + Vector3(0, alto + 0.1, 0)
		hoja.rotation_degrees = Vector3(-25.0, float(k) * 51.0, 0.0)
		hoja.translate_object_local(Vector3(0, 0, -1.4))
		add_child(hoja)


## Cuartel de la Montaña (4F): edificio crema con techo rojo, torres, arcos y la explanada roja con el sol.
func _build_cuartel() -> void:
	# Cerro al fondo del barrio, con el cuartel en la cima (se ve a lo lejos, de frente)
	var n0: int = get_child_count()
	_cuartel_modelo()
	var pivote := Node3D.new()
	add_child(pivote)
	pivote.position = Vector3(0.0, 20.0, -92.0)
	pivote.rotation_degrees.y = -90.0
	pivote.scale = Vector3(1.3, 1.3, 1.3)
	var piezas: Array = []
	for k in range(n0, get_child_count() - 1):
		piezas.append(get_child(k))
	for pz in piezas:
		var nodo: Node3D = pz
		nodo.reparent(pivote, false)
		nodo.position += Vector3(31.0, 0.0, 0.0)
	var cerro := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 24.0
	cm.bottom_radius = 62.0
	cm.height = 20.0
	cm.radial_segments = 16
	cerro.mesh = cm
	cerro.material_override = _mat(Color(0.2, 0.34, 0.16).lerp(env_data["tint"], 0.25))
	add_child(cerro)
	cerro.position = Vector3(0.0, 10.0, -92.0)
	# Árboles en la ladera
	for k in 22:
		var a: float = rng.randf() * TAU
		var rr: float = rng.randf_range(26.0, 52.0)
		var h: float = 20.0 * (1.0 - (rr - 24.0) / 38.0)
		var tr := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = rng.randf_range(2.5, 4.0)
		tm.height = tm.radius * 2.0
		tr.mesh = tm
		tr.material_override = _mat(Color(0.1, 0.27, 0.1))
		add_child(tr)
		tr.position = Vector3(cos(a) * rr, h + 1.0, -92.0 + sin(a) * rr)


## Edificio del Cuartel de la Montaña (4F), centrado cerca de x = -31, fachada hacia +X.
func _cuartel_modelo() -> void:
	var crema := Color(0.93, 0.84, 0.62)
	var rojo := Color(0.62, 0.1, 0.08)
	var blanco := Color(0.96, 0.94, 0.88)
	var cx := -31.0
	# Cuerpo principal (de dos plantas) y bloque central más alto
	_box(Vector3(14.0, 7.0, 26.0), Vector3(cx, 3.5, 0.0), crema)
	_box(Vector3(15.0, 0.5, 27.0), Vector3(cx, 7.25, 0.0), rojo)
	_box(Vector3(12.0, 3.0, 9.0), Vector3(cx, 8.5, 0.0), crema)
	_box(Vector3(13.0, 0.5, 10.0), Vector3(cx, 10.25, 0.0), rojo)
	# Torres laterales con cúpula roja
	for tz in [-11.0, 11.0]:
		_box(Vector3(3.0, 11.0, 3.0), Vector3(cx + 1.0, 5.5, tz), blanco)
		_box(Vector3(3.8, 0.5, 3.8), Vector3(cx + 1.0, 11.2, tz), rojo)
		_box(Vector3(2.0, 1.6, 2.0), Vector3(cx + 1.0, 12.0, tz), rojo)
	# Arcos y ventanas en la fachada (mira hacia la calle, +X)
	var fx: float = cx + 7.05
	for k in range(-5, 6):
		if k == 0:
			continue
		var zz: float = float(k) * 2.2
		_box(Vector3(0.2, 2.4, 1.2), Vector3(fx, 1.6, zz), Color(0.2, 0.1, 0.06), false, 0.8)
		_box(Vector3(0.2, 2.0, 1.0), Vector3(fx, 5.0, zz), Color(1.0, 0.85, 0.5), false, 2.0)
	_box(Vector3(0.25, 3.4, 2.6), Vector3(fx, 1.7, 0.0), Color(0.25, 0.12, 0.06), false, 0.6)
	# Cornisas blancas
	_box(Vector3(0.3, 0.3, 26.0), Vector3(fx, 3.6, 0.0), blanco, false)
	# Letrero 4F en el techo, iluminado
	var l4 := Label3D.new()
	l4.text = "4F"
	l4.font_size = 220
	l4.pixel_size = 0.012
	l4.outline_size = 24
	l4.modulate = Color(1.0, 0.15, 0.1)
	l4.shaded = false
	l4.no_depth_test = false
	add_child(l4)
	l4.position = Vector3(cx + 6.5, 12.2, 0.0)
	l4.rotation_degrees.y = 90.0
	# Explanada roja con el sol amarillo y el 4F
	_box(Vector3(12.0, 0.06, 18.0), Vector3(cx + 14.0, 0.05, 0.0), Color(0.7, 0.14, 0.14), false, 0.5)
	var sol := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 2.2
	sm.bottom_radius = 2.2
	sm.height = 0.04
	sol.mesh = sm
	sol.material_override = _mat(Color(1.0, 0.8, 0.15), 1.2)
	add_child(sol)
	sol.position = Vector3(cx + 14.0, 0.1, 0.0)
	var suelo4 := Label3D.new()
	suelo4.text = "4F"
	suelo4.font_size = 200
	suelo4.pixel_size = 0.012
	suelo4.outline_size = 16
	suelo4.modulate = Color(0.95, 0.9, 0.85)
	suelo4.shaded = false
	add_child(suelo4)
	suelo4.position = Vector3(cx + 14.0, 0.16, 0.0)
	suelo4.rotation_degrees = Vector3(-90.0, 90.0, 0.0)
	var rot := Label3D.new()
	rot.text = "Cuartel de la Montaña"
	rot.font_size = 44
	rot.pixel_size = 0.01
	rot.outline_size = 12
	rot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rot.modulate = Color(1.0, 0.85, 0.4)
	add_child(rot)
	rot.position = Vector3(cx + 7.0, 14.5, 0.0)
	# Bandera tricolor en un mástil
	_box(Vector3(0.12, 7.0, 0.12), Vector3(cx + 11.0, 3.5, 9.5), Color(0.8, 0.8, 0.8))
	var cols: Array = [Color(0.95, 0.8, 0.1), Color(0.1, 0.25, 0.7), Color(0.8, 0.1, 0.1)]
	for fi in 3:
		_box(Vector3(0.05, 0.4, 1.8), Vector3(cx + 11.0, 6.6 - float(fi) * 0.4, 10.4), cols[fi], false)
	# Luz cálida sobre la fachada y la explanada
	for lz in [-8.0, 0.0, 8.0]:
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.75, 0.45)
		ol.omni_range = 16.0
		ol.light_energy = 1.6
		ol.position = Vector3(cx + 10.0, 5.0, lz)
		add_child(ol)


func _build_avenida() -> void:
	# Avenida con palmeras, quioscos y un autobús abandonado
	for k in range(-5, 6):
		_palma(Vector3(-7.0, 0.0, float(k) * 7.5))
		_palma(Vector3(7.0, 0.0, float(k) * 7.5))
	_box(Vector3(2.4, 2.6, 6.0), Vector3(-12.0, 1.3, 10.0), Color(0.9, 0.75, 0.1))
	_box(Vector3(2.4, 0.3, 6.0), Vector3(-12.0, 2.75, 10.0), Color(0.15, 0.15, 0.17))
	for k in 3:
		_box(Vector3(2.0, 2.2, 2.0), Vector3(12.0, 1.1, -6.0 + float(k) * 8.0), Color(0.75, 0.2, 0.15))


func _build_miraflores() -> void:
	var crema := Color(0.93, 0.88, 0.68)
	var blanco := Color(0.95, 0.95, 0.92)
	# Palacio: bloque principal, techo rojo, columnas, ventanas, torre con cúpula
	_box(Vector3(46, 10, 14), Vector3(0, 5, -32), crema)
	_box(Vector3(47, 1.2, 15), Vector3(0, 10.6, -32), Color(0.45, 0.15, 0.1), false)
	for k in 13:
		_box(Vector3(0.8, 9.0, 0.8), Vector3(-19.2 + float(k) * 3.2, 4.5, -24.6), blanco)
	_box(Vector3(46, 0.6, 2.4), Vector3(0, 9.3, -24.2), blanco, false)
	for fila in 2:
		for k in 14:
			var lit: bool = rng.randf() < 0.4
			_box(Vector3(1.2, 1.8, 0.1), Vector3(-20.0 + float(k) * 3.1, 3.0 + float(fila) * 4.2, -24.95),
				Color(1.0, 0.85, 0.5) if lit else Color(0.1, 0.15, 0.25), false, 2.0 if lit else 0.0)
	_box(Vector3(9, 9, 9), Vector3(0, 14.5, -32), crema, false)
	var cup := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 4.6
	sm.height = 4.6
	cup.mesh = sm
	cup.material_override = _mat(Color(0.2, 0.45, 0.4))
	cup.position = Vector3(0, 19.0, -32)
	add_child(cup)
	# Puerta principal
	_box(Vector3(4.0, 5.0, 0.2), Vector3(0, 2.5, -24.9), Color(0.25, 0.15, 0.1), false)
	# Astas con bandera
	var cols: Array = [Color(0.95, 0.8, 0.1), Color(0.1, 0.25, 0.7), Color(0.8, 0.1, 0.1)]
	for sx in [-11.0, 11.0]:
		_box(Vector3(0.18, 14.0, 0.18), Vector3(sx, 7.0, -18.0), Color(0.8, 0.8, 0.82), false)
		for fi in 3:
			_box(Vector3(2.8, 0.45, 0.06), Vector3(sx + 1.5, 13.2 - float(fi) * 0.45, -18.0), cols[fi], false)
	# Reja frontal con entrada abierta (hueco en el centro)
	for sx in [-15.0, 15.0]:
		_box(Vector3(18.0, 1.6, 0.3), Vector3(sx, 0.8, -14.0), Color(0.12, 0.12, 0.14))
	# Sacos de arena en la entrada
	for sx in [-5.5, 5.5]:
		for k in 3:
			_box(Vector3(1.4, 0.55, 0.6), Vector3(sx, 0.28 + float(k) * 0.55, -13.2), Color(0.55, 0.48, 0.32))
	# Fuente en la plaza
	var fu := MeshInstance3D.new()
	var fc := CylinderMesh.new()
	fc.top_radius = 2.6
	fc.bottom_radius = 2.8
	fc.height = 0.7
	fu.mesh = fc
	fu.material_override = _mat(Color(0.6, 0.6, 0.62))
	fu.position = Vector3(0, 0.35, -6.0)
	add_child(fu)
	var agua := MeshInstance3D.new()
	var ac := CylinderMesh.new()
	ac.top_radius = 2.3
	ac.bottom_radius = 2.3
	ac.height = 0.05
	agua.mesh = ac
	agua.material_override = _mat(Color(0.2, 0.5, 0.8), 1.2)
	agua.position = Vector3(0, 0.72, -6.0)
	add_child(agua)
	# Palmeras en la plaza
	for k in 8:
		var a: float = TAU * float(k) / 8.0
		_palma(Vector3(cos(a) * 12.0, 0.0, -9.5 + sin(a) * 4.5))


# ------------------------------------------------------------------ misiles portátiles
func lanzar_misil(desde: Vector3, objetivo: Node3D) -> void:
	if objetivo == null or not is_instance_valid(objetivo):
		return
	var m := Misil.new()
	m.objetivo = objetivo
	add_child(m)
	m.global_position = desde
	Sfx.tocar(self, "canon", -7.0)

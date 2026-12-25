class_name Caracas
extends Node3D
## Caracas real (4 x 4 km, centro en la Plaza Bolívar) cortada en 64 zonas de 500 m.
## Solo se cargan las zonas cercanas al jugador y se sueltan las lejanas, para que el teléfono no se ahogue.
## Datos del mapa: © OpenStreetMap (ODbL). Elevación: Copernicus DEM GLO-30 (© DLR e.V. y Airbus). Modelo: TerraPrinter.

const N := 8
const T := 500.0
const L := 4000.0
const RUTA := "res://assets/caracas/t_%d_%d.glb"
const CARGAR_RADIO := 1     # 1 = las 9 zonas alrededor (3 x 3)
const SOLTAR_RADIO := 2
const SPAWN := Vector3(9.8, 0.2, -32.9)   # una calle junto a la Plaza Bolívar

var objetivo: Node3D = null
var cargadas: Dictionary = {}
var pidiendo: Dictionary = {}
var mat: StandardMaterial3D


func _init() -> void:
	mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.metallic = 0.0


func _clave(p: Vector3) -> Vector2i:
	return Vector2i(int(floor((p.x + L * 0.5) / T)), int(floor((p.z + L * 0.5) / T)))


func _valida(k: Vector2i) -> bool:
	return k.x >= 0 and k.y >= 0 and k.x < N and k.y < N


## Carga de golpe las zonas de alrededor (pantalla de carga) para que el jugador no caiga al vacío.
func cargar_inicial(pos: Vector3) -> void:
	var c: Vector2i = _clave(pos)
	for dx in range(-CARGAR_RADIO, CARGAR_RADIO + 1):
		for dz in range(-CARGAR_RADIO, CARGAR_RADIO + 1):
			var k := Vector2i(c.x + dx, c.y + dz)
			if _valida(k) and not cargadas.has(k):
				var ps: PackedScene = load(RUTA % [k.x, k.y]) as PackedScene
				if ps != null:
					_montar(k, ps)


func _process(_delta: float) -> void:
	if objetivo == null or not is_instance_valid(objetivo):
		return
	var gp: Vector3 = objetivo.global_position
	if gp.y < -20.0:
		objetivo.global_position = SPAWN
	elif absf(gp.x) > L * 0.5 - 6.0 or absf(gp.z) > L * 0.5 - 6.0:
		objetivo.global_position = Vector3(clampf(gp.x, -L * 0.5 + 8.0, L * 0.5 - 8.0), gp.y, clampf(gp.z, -L * 0.5 + 8.0, L * 0.5 - 8.0))
	var c: Vector2i = _clave(objetivo.global_position)
	# Soltar las lejanas
	for k in cargadas.keys():
		if absi(k.x - c.x) > SOLTAR_RADIO or absi(k.y - c.y) > SOLTAR_RADIO:
			(cargadas[k] as Node).queue_free()
			cargadas.erase(k)
	# Pedir las cercanas (primero las más próximas)
	var cerca: Array = []
	for dx in range(-CARGAR_RADIO, CARGAR_RADIO + 1):
		for dz in range(-CARGAR_RADIO, CARGAR_RADIO + 1):
			var k := Vector2i(c.x + dx, c.y + dz)
			if _valida(k) and not cargadas.has(k) and not pidiendo.has(k):
				cerca.append(k)
	cerca.sort_custom(func(a: Vector2i, b: Vector2i): return (a - c).length_squared() < (b - c).length_squared())
	for k in cerca:
		var ruta: String = RUTA % [k.x, k.y]
		if ResourceLoader.load_threaded_request(ruta) == OK:
			pidiendo[k] = ruta
	# Recoger las que ya llegaron (una por cuadro, para no dar tirones)
	for k in pidiendo.keys():
		var ruta2: String = pidiendo[k]
		var st: int = ResourceLoader.load_threaded_get_status(ruta2)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var ps: PackedScene = ResourceLoader.load_threaded_get(ruta2) as PackedScene
			pidiendo.erase(k)
			if ps != null and absi(k.x - c.x) <= SOLTAR_RADIO and absi(k.y - c.y) <= SOLTAR_RADIO:
				_montar(k, ps)
			break
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			pidiendo.erase(k)
			break


func _montar(k: Vector2i, ps: PackedScene) -> void:
	var zona := Node3D.new()
	zona.name = "Zona_%d_%d" % [k.x, k.y]
	zona.position = Vector3(-L * 0.5 + (float(k.x) + 0.5) * T, 0.0, -L * 0.5 + (float(k.y) + 0.5) * T)
	var raiz: Node = ps.instantiate()
	zona.add_child(raiz)
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.material_override = mat
		var nm: String = str(m.name)
		if nm.begins_with("Edificios"):
			m.create_trimesh_collision()
		elif nm.begins_with("Arboles"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Suelo plano que sostiene al jugador
	var cuerpo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(T, 1.0, T)
	cs.shape = caja
	cs.position = Vector3(0, -0.5, 0)
	cuerpo.add_child(cs)
	zona.add_child(cuerpo)
	add_child(zona)
	cargadas[k] = zona

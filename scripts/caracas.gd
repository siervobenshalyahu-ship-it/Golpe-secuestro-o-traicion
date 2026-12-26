class_name Caracas
extends Node3D
## Caracas real con relieve (4 x 4 km, centro en la Plaza Bolívar) cortada en 256 zonas de 250 m.
## Solo se cargan las zonas cercanas al jugador y se sueltan las lejanas, para que el teléfono no se ahogue.
## Datos del mapa: © OpenStreetMap (ODbL). Elevación: Copernicus DEM GLO-30 (© DLR e.V. y Airbus). Modelo: TerraPrinter.

const N := 16
const T := 250.0
const L := 4000.0
const RUTA := "res://assets/caracas/t_%d_%d.glb"
const CARGAR_RADIO := 1     # 1 = las 9 zonas alrededor (3 x 3)
const SOLTAR_RADIO := 2
const SPAWN := Vector3(9.8, 62.6, -32.9)   # una calle junto a la Plaza Bolívar
const SPAWN_CUARTEL := Vector3(-1428.1, 115.0, -109.2)   # calle junto al Cuartel de la Montaña 4F (10.5073, -66.9268)

var objetivo: Node3D = null
var desplaz := Vector3.ZERO          # en los capitulos el mapa se corre para que el inicio quede en el origen
var spawn_mundo := SPAWN
var cargadas: Dictionary = {}
var pidiendo: Dictionary = {}
var mat: ShaderMaterial
var mat_edif: ShaderMaterial

## Color de los vértices + granulado; en los edificios, ventanas por planta en las paredes.
const SOMBREADOR := """
shader_type spatial;
uniform float ventanas = 0.0;
varying vec3 wpos;
varying vec3 wn;
varying vec4 vc;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vc = COLOR;
}
void fragment() {
	vec3 base = pow(vc.rgb, vec3(2.2));
	float grano = ruido(wpos.xz * 0.7) * 0.5 + ruido(wpos.xz * 3.3) * 0.5;
	base *= 0.86 + 0.28 * grano;
	float rough = 0.95;
	if (ventanas > 0.5) {
		float pared = 1.0 - smoothstep(0.25, 0.6, abs(wn.y));
		float tramo = abs(wn.x) > abs(wn.z) ? wpos.z : wpos.x;
		vec2 g = vec2(tramo / 3.3, wpos.y / 3.1);
		vec2 id = floor(g);
		vec2 f = fract(g);
		float ven = step(0.2, f.x) * step(f.x, 0.8) * step(0.25, f.y) * step(f.y, 0.82) * pared;
		vec3 vidrio = mix(vec3(0.04, 0.07, 0.11), vec3(0.2, 0.3, 0.4), h21(id * 1.7));
		float enc = step(0.88, h21(id + 3.0));
		vidrio = mix(vidrio, vec3(0.75, 0.62, 0.35), enc * 0.6);
		base = mix(base, vidrio, ven);
		base *= 1.0 + pared * (1.0 - step(0.08, f.y)) * 0.3;
		rough = mix(0.95, 0.2, ven);
		// manchas de lluvia en las paredes
		base *= 1.0 - pared * 0.18 * ruido(vec2(tramo * 0.9, wpos.y * 0.12));
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = 0.0;
}
"""


func _init() -> void:
	var sh := Shader.new()
	sh.code = SOMBREADOR
	mat = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("ventanas", 0.0)
	mat_edif = ShaderMaterial.new()
	mat_edif.shader = sh
	mat_edif.set_shader_parameter("ventanas", 1.0)
	_preparar_farolas()


var farolas_datos: Dictionary = {}
var farola_partes: Array = []


func _preparar_farolas() -> void:
	var f := "res://assets/caracas/farolas.json"
	if FileAccess.file_exists(f):
		var j = JSON.parse_string(FileAccess.get_file_as_string(f))
		if j is Dictionary:
			farolas_datos = j
	var raiz: Node3D = Modelos.vehiculo("farola")
	if raiz == null:
		return
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != raiz:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		farola_partes.append({"mesh": (mi as MeshInstance3D).mesh, "xf": t})
	raiz.free()


func _poner_farolas(k: Vector2i, zona: Node3D) -> void:
	var lst: Array = farolas_datos.get("%d_%d" % [k.x, k.y], [])
	if lst.is_empty():
		return
	for parte in farola_partes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = parte["mesh"]
		mm.instance_count = lst.size()
		for i in lst.size():
			var q: Array = lst[i]
			var yaw: float = float((int(q[0] * 7.0) + int(q[2] * 13.0)) % 4) * (PI * 0.5)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), Vector3(q[0], q[1], q[2])) * (parte["xf"] as Transform3D))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end = 130.0
		zona.add_child(inst)


func _clave(p: Vector3) -> Vector2i:
	return Vector2i(int(floor((p.x - desplaz.x + L * 0.5) / T)), int(floor((p.z - desplaz.z + L * 0.5) / T)))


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
	var q: Vector3 = gp - desplaz
	if q.y < -40.0:
		objetivo.global_position = spawn_mundo
	elif absf(q.x) > L * 0.5 - 6.0 or absf(q.z) > L * 0.5 - 6.0:
		objetivo.global_position = desplaz + Vector3(clampf(q.x, -L * 0.5 + 8.0, L * 0.5 - 8.0), q.y, clampf(q.z, -L * 0.5 + 8.0, L * 0.5 - 8.0))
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
	zona.position = desplaz + Vector3(-L * 0.5 + (float(k.x) + 0.5) * T, 0.0, -L * 0.5 + (float(k.y) + 0.5) * T)
	var raiz: Node = ps.instantiate()
	zona.add_child(raiz)
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var nm: String = str(m.name)
		m.material_override = mat_edif if nm.begins_with("Edificios") else mat
		if nm.begins_with("Edificios") or nm.begins_with("Terreno"):
			m.create_trimesh_collision()
		else:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_poner_farolas(k, zona)
	add_child(zona)
	cargadas[k] = zona

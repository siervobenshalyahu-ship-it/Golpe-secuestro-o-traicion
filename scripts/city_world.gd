class_name CityWorld
extends Node3D
## Escenario 3D generado por código: calle, edificios con ventanas, barricadas, luces,
## fuego, niebla y explosiones lejanas. El aspecto cambia en cada capítulo.

var player: Player
var idle := true
var rng := RandomNumberGenerator.new()
var flicker_lights: Array = []
var blast_t := 3.0
var env_data: Dictionary = {}


func build(env: Dictionary, pdata: Dictionary) -> void:
	env_data = env
	rng.randomize()
	_build_environment()
	_build_ground()
	_build_city()
	_build_props()
	player = Player.new()
	player.setup(pdata)
	add_child(player)
	player.position = Vector3(0, 0.1, 0)
	player.yaw = rng.randf() * TAU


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


func _shade(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0.0, 1.0), clampf(c.g * f, 0.0, 1.0), clampf(c.b * f, 0.0, 1.0))


# ------------------------------------------------------------------ construcción
func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = env_data["sky"]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = env_data["ambient"]
	e.ambient_light_energy = 1.0
	e.fog_enabled = true
	e.fog_light_color = env_data["fog"]
	e.fog_density = float(env_data["fog_density"])
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = env_data["sun"]
	sun.light_energy = float(env_data["light"])
	sun.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)


func _build_ground() -> void:
	_box(Vector3(220, 1, 220), Vector3(0, -0.5, 0), Color(0.11, 0.11, 0.12))
	# Líneas de la calle
	for i in range(-8, 9):
		_box(Vector3(0.3, 0.03, 3.0), Vector3(0, 0.02, i * 6.0), Color(0.75, 0.7, 0.4), false)
	# Aceras
	_box(Vector3(5, 0.25, 220), Vector3(-9, 0.12, 0), Color(0.22, 0.22, 0.23), false)
	_box(Vector3(5, 0.25, 220), Vector3(9, 0.12, 0), Color(0.22, 0.22, 0.23), false)


func _build_city() -> void:
	var tint: Color = env_data["tint"]
	var win: Color = env_data["window"]
	for i in 30:
		var ang: float = TAU * float(i) / 30.0 + rng.randf_range(-0.08, 0.08)
		var r: float = rng.randf_range(26.0, 42.0)
		var w: float = rng.randf_range(8.0, 14.0)
		var d: float = rng.randf_range(8.0, 14.0)
		var h: float = rng.randf_range(10.0, 34.0)
		var pos := Vector3(cos(ang) * r, h * 0.5, sin(ang) * r)
		var b: Node3D = _box(Vector3(w, h, d), pos, _shade(tint, rng.randf_range(0.75, 1.15)))
		b.rotation.y = -ang
		# Ventanas encendidas en la cara que mira al centro (cara local -X)
		for k in 9:
			if rng.randf() < 0.6:
				var wm := MeshInstance3D.new()
				var wb := BoxMesh.new()
				wb.size = Vector3(0.12, 1.0, 1.4)
				wm.mesh = wb
				wm.material_override = _mat(win, 2.5)
				wm.position = Vector3(-w * 0.5 - 0.05, rng.randf_range(-h * 0.4, h * 0.4), rng.randf_range(-d * 0.4, d * 0.4))
				b.add_child(wm)
	# Silueta lejana
	for i in 26:
		var ang2: float = TAU * float(i) / 26.0 + rng.randf_range(-0.1, 0.1)
		var r2: float = rng.randf_range(62.0, 95.0)
		var h2: float = rng.randf_range(20.0, 60.0)
		_box(Vector3(rng.randf_range(10.0, 20.0), h2, rng.randf_range(10.0, 20.0)),
			Vector3(cos(ang2) * r2, h2 * 0.5, sin(ang2) * r2), _shade(tint, 0.55), false)


func _build_props() -> void:
	var metal := Color(0.22, 0.26, 0.24)
	# Barricadas
	for i in 11:
		var ang: float = rng.randf() * TAU
		var r: float = rng.randf_range(6.0, 16.0)
		var bar: Node3D = _box(Vector3(4.5, 1.1, 0.7), Vector3(cos(ang) * r, 0.55, sin(ang) * r), metal)
		bar.rotation.y = rng.randf() * PI
	# Cajas
	for i in 9:
		var ang: float = rng.randf() * TAU
		var r: float = rng.randf_range(5.0, 18.0)
		var cr: Node3D = _box(Vector3(1.2, 1.2, 1.2), Vector3(cos(ang) * r, 0.6, sin(ang) * r), Color(0.35, 0.26, 0.16))
		cr.rotation.y = rng.randf() * PI
	# Tanques de agua
	for i in 3:
		var ang: float = rng.randf() * TAU
		var r: float = rng.randf_range(10.0, 20.0)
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
		tank.position = Vector3(cos(ang) * r, 1.1, sin(ang) * r)
		add_child(tank)
	# Autos abandonados
	for i in 3:
		var ang: float = rng.randf() * TAU
		var r: float = rng.randf_range(9.0, 20.0)
		var car := _box(Vector3(4.2, 1.0, 1.9), Vector3(cos(ang) * r, 0.5, sin(ang) * r), Color(0.3, 0.12, 0.1))
		car.rotation.y = rng.randf() * PI
		var cab := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(2.2, 0.8, 1.7)
		cab.mesh = cb
		cab.material_override = _mat(Color(0.18, 0.1, 0.09))
		cab.position = Vector3(-0.2, 0.9, 0)
		car.add_child(cab)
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


# ------------------------------------------------------------------ efectos
func spawn_explosion(pos: Vector3, size: float) -> void:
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
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.omni_range = size * 4.0
	light.light_energy = 4.0
	m.add_child(light)
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * size, 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tw.tween_property(light, "light_energy", 0.0, 0.5)
	tw.chain().tween_callback(m.queue_free)


func spawn_enemy(kind: String) -> void:
	var e := Enemy.new()
	e.setup(kind, player, self)
	add_child(e)
	var ang: float = rng.randf() * TAU
	var r: float = rng.randf_range(28.0, 36.0)
	e.global_position = player.global_position + Vector3(cos(ang) * r, rng.randf_range(7.0, 12.0), sin(ang) * r)
	var big: bool = kind != "drone"
	e.died.connect(func(pos: Vector3): spawn_explosion(pos, 5.0 if big else 2.5))


func alive_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


func clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()


func _process(delta: float) -> void:
	if idle and player != null:
		player.yaw += delta * 0.12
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

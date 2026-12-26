class_name Radar
extends Control
## Mini mapa de los capítulos: la zona de Caracas alrededor del jugador con enemigos,
## aliados, objetivos y la salida. Norte arriba.

const LADO := 4000.0
const ALCANCE := 130.0      # metros que se ven desde el jugador hasta el borde
const TAM := 190.0

var mundo: Node = null       # CityWorld
var jugador: Node3D = null
var tex: Texture2D = null
var titulo := ""


func _ready() -> void:
	size = Vector2(TAM, TAM)
	custom_minimum_size = size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/caracas/minimapa.png"):
		tex = load("res://assets/caracas/minimapa.png") as Texture2D


func _process(_d: float) -> void:
	position = Vector2(get_viewport_rect().size.x - TAM - 12.0, 100.0)
	queue_redraw()


func _punto(p: Vector3, base: Vector3) -> Vector2:
	return Vector2(p.x - base.x, p.z - base.z) * (TAM * 0.5 / ALCANCE) + Vector2(TAM, TAM) * 0.5


func _dentro(d: Vector2) -> Vector2:
	# Lo que queda fuera del mapa se pega al borde, para saber hacia dónde está
	return Vector2(clampf(d.x, 8.0, TAM - 8.0), clampf(d.y, 8.0, TAM - 8.0))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(TAM, TAM)), Color(0.04, 0.05, 0.04, 0.85))
	if jugador == null or not is_instance_valid(jugador) or mundo == null or not is_instance_valid(mundo):
		return
	var base: Vector3 = jugador.global_position
	var cn = mundo.get("caracas_nodo")
	var des := Vector3.ZERO
	if cn != null:
		des = cn.get("desplaz")
	# Fondo: el plano de la ciudad alrededor del jugador
	if tex != null:
		var k: float = float(tex.get_width()) / LADO
		var c := Vector2(base.x - des.x + LADO * 0.5, base.z - des.z + LADO * 0.5) * k
		var w: float = ALCANCE * 2.0 * k
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, Vector2(TAM, TAM)), Rect2(c - Vector2(w, w) * 0.5, Vector2(w, w)), Color(1, 1, 1, 0.9))
	var fuente: Font = ThemeDB.fallback_font
	# Salida a la siguiente zona
	var sal = mundo.get("salida_pos")
	if sal is Vector3 and (sal as Vector3) != Vector3.ZERO:
		var d := _dentro(_punto(sal, base))
		draw_rect(Rect2(d - Vector2(6, 6), Vector2(12, 12)), Color(0.2, 0.9, 1.0))
	# Objetivos de la misión
	var objs = mundo.get("objetivos")
	if objs is Array:
		for o in objs:
			if o.hecho or o.nodo == null or not is_instance_valid(o.nodo):
				continue
			var d := _dentro(_punto(o.nodo.global_position, base))
			draw_colored_polygon(PackedVector2Array([d + Vector2(0, -8), d + Vector2(7, 0), d + Vector2(0, 8), d + Vector2(-7, 0)]), Color(1.0, 0.85, 0.15))
	# Aliados
	var alis = mundo.get("aliados")
	if alis is Array:
		for a in alis:
			if a != null and is_instance_valid(a):
				draw_circle(_dentro(_punto((a as Node3D).global_position, base)), 3.5, Color(0.2, 0.9, 0.35))
	# Enemigos: rojo en tierra, naranja/rosa los que vuelan, grande el jefe
	var n_en := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or bool(e.get("dead")):
			continue
		n_en += 1
		var p: Vector2 = _punto((e as Node3D).global_position, base)
		var d: Vector2 = _dentro(p)
		var fuera: bool = d != p
		var kind: String = str(e.get("kind"))
		if e.is_in_group("jefe"):
			draw_circle(d, 6.0, Color(1.0, 0.45, 0.0))
			draw_arc(d, 8.0, 0.0, TAU, 16, Color(1, 1, 1), 1.5)
		elif kind == "drone" or kind == "heli":
			draw_rect(Rect2(d - Vector2(3.5, 3.5), Vector2(7, 7)), Color(1.0, 0.3, 0.75))
		else:
			draw_circle(d, 3.5 if not fuera else 2.5, Color(1.0, 0.15, 0.15))
	# Jugador: flecha hacia donde mira
	var yaw: float = float(jugador.get("yaw"))
	var dir := Vector2(-sin(yaw), -cos(yaw))
	var lado := Vector2(-dir.y, dir.x)
	var m := Vector2(TAM, TAM) * 0.5
	draw_colored_polygon(PackedVector2Array([m + dir * 9.0, m - dir * 6.0 + lado * 6.0, m - dir * 2.0, m - dir * 6.0 - lado * 6.0]), Color(1, 1, 1))
	draw_rect(Rect2(Vector2.ZERO, Vector2(TAM, TAM)), Color(1, 1, 1, 0.85), false, 2.0)
	# Nombre de la zona y cuántos enemigos quedan
	var t := "%s · %d enem." % [titulo, n_en]
	draw_string_outline(fuente, Vector2(6, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0))
	draw_string(fuente, Vector2(6, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1))
	draw_string_outline(fuente, Vector2(TAM - 16, 30), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0))
	draw_string(fuente, Vector2(TAM - 16, 30), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1))

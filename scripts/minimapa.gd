class_name Minimapa
extends Control
## Mapa de la ciudad (arriba a la derecha): plano pre-dibujado con las calles, el rio y los edificios.
## Norte arriba. Los nombres salen de LUGARES y de assets/caracas/calles.json (si existe).

const LADO := 4000.0
const VENTANA := 450.0          # metros que se ven
const TAM := 250.0
const LUGARES := [
	{"n": "Plaza Bolívar", "x": 0.0, "z": 0.0},
	{"n": "Cuartel de la Montaña", "x": -1353.0, "z": -132.0},
	{"n": "Río Guaire", "x": 734.0, "z": 1300.0},
	{"n": "Autopista Fajardo", "x": 1203.0, "z": 1086.0},
]

var objetivo: Node3D = null
var tex: Texture2D = null
var nombres: Array = []


func _ready() -> void:
	custom_minimum_size = Vector2(TAM, TAM)
	size = Vector2(TAM, TAM)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/caracas/minimapa.png"):
		tex = load("res://assets/caracas/minimapa.png") as Texture2D
	nombres = LUGARES.duplicate()
	var f := "res://assets/caracas/calles.json"
	if FileAccess.file_exists(f):
		var j = JSON.parse_string(FileAccess.get_file_as_string(f))
		if j is Array:
			nombres.append_array(j)


func _process(_d: float) -> void:
	var vs: Vector2 = get_viewport_rect().size
	position = Vector2(vs.x - TAM - 14.0, 100.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(TAM, TAM)), Color(0.05, 0.06, 0.05, 0.9))
	if tex == null or objetivo == null or not is_instance_valid(objetivo):
		return
	var p: Vector3 = objetivo.global_position
	var k: float = float(tex.get_width()) / LADO
	var c := Vector2((p.x + LADO * 0.5) * k, (p.z + LADO * 0.5) * k)
	var w: float = VENTANA * k
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, Vector2(TAM, TAM)), Rect2(c - Vector2(w, w) * 0.5, Vector2(w, w)))
	var esc: float = TAM / VENTANA
	var fuente: Font = ThemeDB.fallback_font
	for l in nombres:
		var d := Vector2(float(l["x"]) - p.x, float(l["z"]) - p.z) * esc + Vector2(TAM, TAM) * 0.5
		if d.x < -60.0 or d.y < -10.0 or d.x > TAM + 60.0 or d.y > TAM + 10.0:
			continue
		draw_circle(d, 3.0, Color(1.0, 0.85, 0.2))
		var t := str(l["n"])
		draw_string_outline(fuente, d + Vector2(5, 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.9))
		draw_string(fuente, d + Vector2(5, 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1))
	# El jugador: flecha hacia donde mira la camara
	var yaw: float = float(objetivo.get("yaw"))
	var dir := Vector2(-sin(yaw), -cos(yaw))
	var lado := Vector2(-dir.y, dir.x)
	var m := Vector2(TAM, TAM) * 0.5
	draw_colored_polygon(PackedVector2Array([m + dir * 11.0, m - dir * 7.0 + lado * 7.0, m - dir * 3.0, m - dir * 7.0 - lado * 7.0]), Color(0.95, 0.15, 0.15))
	draw_rect(Rect2(Vector2.ZERO, Vector2(TAM, TAM)), Color(1, 1, 1, 0.85), false, 2.0)
	draw_string_outline(fuente, Vector2(TAM - 18, 18), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0))
	draw_string(fuente, Vector2(TAM - 18, 18), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))

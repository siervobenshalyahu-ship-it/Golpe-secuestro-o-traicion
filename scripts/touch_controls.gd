class_name TouchControls
extends CanvasLayer
## Controles táctiles: joystick (izquierda), mirar arrastrando (derecha),
## botón de fuego y botón de cobertura. Teclado de respaldo: flechas + Espacio.
## Todo se maneja con eventos de pantalla para permitir varios dedos a la vez.

var active := false
var player: Player

var move_touch := -1
var look_touch := -1
var fire_touch := -1
var stick_vec := Vector2.ZERO
var crouch_on := false

var stick_center := Vector2(210, 540)
var stick_radius := 110.0
var knob_radius := 48.0
var fire_center := Vector2(1090, 550)
var fire_radius := 95.0
var cover_center := Vector2(900, 620)
var cover_radius := 62.0
var jump_center := Vector2(1100, 400)
var jump_radius := 54.0
var jump_btn: Panel

var root: Control
var base: Panel
var knob: Panel
var fire_btn: Panel
var cover_btn: Panel
var emp_btn: Panel
var emp_label: Label
var emp_center := Vector2(900, 400)
var emp_radius := 56.0
var cover_label: Label
var misil_btn: Panel
var misil_label: Label
var misil_center := Vector2(900, 300)
var misil_radius := 58.0


func _ready() -> void:
	layer = 6
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	base = _circle(stick_radius, Color(1, 1, 1, 0.10), "")
	knob = _circle(knob_radius, Color(1, 1, 1, 0.30), "")
	fire_btn = _circle(fire_radius, Color(0.9, 0.2, 0.15, 0.38), "FUEGO")
	cover_btn = _circle(cover_radius, Color(0.2, 0.5, 0.9, 0.32), "COBERTURA")
	jump_btn = _circle(jump_radius, Color(0.3, 0.9, 0.4, 0.36), "SALTAR")
	(jump_btn.get_child(0) as Label).add_theme_font_size_override("font_size", 18)
	emp_btn = _circle(emp_radius, Color(0.2, 0.8, 1.0, 0.32), "EMP")
	emp_label = emp_btn.get_child(0) as Label
	misil_btn = _circle(misil_radius, Color(1.0, 0.55, 0.15, 0.36), "MISIL")
	misil_label = misil_btn.get_child(0) as Label
	misil_label.add_theme_font_size_override("font_size", 18)
	cover_label = cover_btn.get_child(0) as Label
	cover_label.add_theme_font_size_override("font_size", 14)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _circle(r: float, col: Color, text: String) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(r * 2.0, r * 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = Color(1, 1, 1, 0.5)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(r))
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	p.add_child(l)
	root.add_child(p)
	return p


func _width() -> float:
	return get_viewport().get_visible_rect().size.x


func _layout() -> void:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	stick_center = Vector2(210.0, sz.y - 180.0)
	fire_center = Vector2(sz.x - 190.0, sz.y - 170.0)
	cover_center = Vector2(sz.x - 390.0, sz.y - 100.0)
	base.position = stick_center - Vector2(stick_radius, stick_radius)
	knob.position = stick_center - Vector2(knob_radius, knob_radius)
	fire_btn.position = fire_center - Vector2(fire_radius, fire_radius)
	cover_btn.position = cover_center - Vector2(cover_radius, cover_radius)
	emp_center = Vector2(sz.x - 370.0, sz.y - 260.0)
	emp_btn.position = emp_center - Vector2(emp_radius, emp_radius)
	jump_center = Vector2(sz.x - 62.0, sz.y - 300.0)
	jump_btn.position = jump_center - Vector2(jump_radius, jump_radius)
	misil_center = Vector2(sz.x - 190.0, sz.y - 360.0)
	misil_btn.position = misil_center - Vector2(misil_radius, misil_radius)


func bind(p: Player) -> void:
	player = p
	crouch_on = false
	cover_label.text = "COBERTURA"
	release_all()


func release_all() -> void:
	move_touch = -1
	look_touch = -1
	fire_touch = -1
	stick_vec = Vector2.ZERO
	if knob != null:
		knob.position = stick_center - Vector2(knob_radius, knob_radius)
	if player != null and is_instance_valid(player):
		player.firing = false
		player.move_input = Vector2.ZERO


func _update_stick(pos: Vector2) -> void:
	var v: Vector2 = pos - stick_center
	if v.length() > stick_radius:
		v = v.normalized() * stick_radius
	knob.position = stick_center + v - Vector2(knob_radius, knob_radius)
	stick_vec = v / stick_radius
	if stick_vec.length() < 0.15:
		stick_vec = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not active or player == null or not is_instance_valid(player):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J:
		player.pedir_salto()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		var pos: Vector2 = st.position
		if st.pressed:
			if fire_touch == -1 and pos.distance_to(fire_center) <= fire_radius * 1.2:
				fire_touch = st.index
			elif pos.distance_to(jump_center) <= jump_radius * 1.25:
				player.pedir_salto()
			elif pos.distance_to(misil_center) <= misil_radius * 1.25:
				player.usar_misil()
			elif pos.distance_to(emp_center) <= emp_radius * 1.25:
				player.usar_emp()
			elif pos.distance_to(cover_center) <= cover_radius * 1.25:
				crouch_on = not crouch_on
				player.set_crouch(crouch_on)
				cover_label.text = "DE PIE" if crouch_on else "COBERTURA"
			elif move_touch == -1 and pos.x < _width() * 0.42:
				move_touch = st.index
				_update_stick(pos)
			elif look_touch == -1 and pos.x >= _width() * 0.42:
				look_touch = st.index
		else:
			if st.index == fire_touch:
				fire_touch = -1
			if st.index == move_touch:
				move_touch = -1
				stick_vec = Vector2.ZERO
				knob.position = stick_center - Vector2(knob_radius, knob_radius)
			if st.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == move_touch:
			_update_stick(sd.position)
		elif sd.index == look_touch:
			player.look_delta += sd.relative


func _process(_delta: float) -> void:
	if not active or player == null or not is_instance_valid(player):
		return
	var cd: float = player.emp_cd
	emp_label.text = "EMP" if cd <= 0.0 else str(int(ceil(cd)))
	misil_label.text = "MISIL %d" % player.misiles
	player.firing = fire_touch != -1 or Input.is_key_pressed(KEY_SPACE)
	var mv: Vector2 = stick_vec
	if move_touch == -1:
		mv = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	player.move_input = mv

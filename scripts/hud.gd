class_name Hud
extends CanvasLayer
## Interfaz durante el combate: vida, tiempo, enemigos, radio y mira.

var hp_bar: ProgressBar
var time_label: Label
var enemy_label: Label
var title_label: Label
var radio_label: Label
var flash_rect: ColorRect
var radio_tween: Tween
var objetivo_label: Label
var aviso_label: Label
var aviso_tween: Tween
var boss_bar: ProgressBar
var boss_label: Label
var armor_bar: ProgressBar
var ammo_bar: ProgressBar
var misil_bar: ProgressBar
var hp_txt: Label
var armor_txt: Label
var ammo_txt: Label
var misil_txt: Label


func _ready() -> void:
	layer = 5
	add_to_group("hud")
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	flash_rect = ColorRect.new()
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1, 0, 0, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)

	title_label = _label("", 22, Color(1.0, 0.8, 0.3))
	title_label.position = Vector2(24, 12)
	root.add_child(title_label)

	hp_bar = _barra(root, 50.0, Color(0.85, 0.2, 0.2), "VIDA")
	hp_txt = hp_bar.get_child(0) as Label
	armor_bar = _barra(root, 80.0, Color(0.25, 0.5, 0.95), "CHALECO")
	armor_txt = armor_bar.get_child(0) as Label
	ammo_bar = _barra(root, 110.0, Color(0.95, 0.78, 0.15), "BALAS")
	ammo_txt = ammo_bar.get_child(0) as Label
	misil_bar = _barra(root, 140.0, Color(0.95, 0.5, 0.15), "MISILES")
	misil_txt = misil_bar.get_child(0) as Label
	armor_bar.value = 0.0

	time_label = _label("0", 34, Color.WHITE)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor_box(time_label, 0.5, 0.0, -60.0, 8.0, 60.0, 56.0)
	root.add_child(time_label)

	enemy_label = _label("", 24, Color(1.0, 0.5, 0.4))
	enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_anchor_box(enemy_label, 1.0, 0.0, -280.0, 14.0, -24.0, 50.0)
	root.add_child(enemy_label)

	radio_label = _label("", 24, Color(0.7, 1.0, 0.8))
	radio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	radio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor_box(radio_label, 0.5, 0.0, -450.0, 70.0, 450.0, 150.0)
	radio_label.modulate.a = 0.0
	root.add_child(radio_label)

	objetivo_label = _label("", 24, Color(1.0, 0.85, 0.3))
	objetivo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objetivo_label.position = Vector2(24, 176)
	objetivo_label.custom_minimum_size = Vector2(560, 0)
	objetivo_label.size = Vector2(560, 60)
	root.add_child(objetivo_label)

	aviso_label = _label("", 48, Color(0.5, 1.0, 0.6))
	aviso_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor_box(aviso_label, 0.5, 0.3, -500.0, -40.0, 500.0, 40.0)
	aviso_label.modulate.a = 0.0
	root.add_child(aviso_label)

	boss_label = _label("DRON NODRIZA", 22, Color(1.0, 0.4, 0.3))
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor_box(boss_label, 0.5, 0.0, -300.0, 150.0, 300.0, 180.0)
	boss_label.visible = false
	root.add_child(boss_label)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bf := StyleBoxFlat.new()
	bf.bg_color = Color(0.9, 0.15, 0.1)
	boss_bar.add_theme_stylebox_override("fill", bf)
	_anchor_box(boss_bar, 0.5, 0.0, -300.0, 182.0, 300.0, 202.0)
	boss_bar.visible = false
	root.add_child(boss_bar)

	var cross := _label("+", 40, Color(1, 1, 1, 0.8))
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_anchor_box(cross, 0.5, 0.5, -24.0, -24.0, 24.0, 24.0)
	root.add_child(cross)


## Coloca un Control con anclas fijas (ax, ay) y desplazamientos desde esa ancla.
func _anchor_box(c: Control, ax: float, ay: float, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	return l


func set_title(t: String) -> void:
	title_label.text = t


func _barra(padre: Control, y: float, col: Color, nombre: String) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = Vector2(24, y)
	b.custom_minimum_size = Vector2(320, 24)
	b.size = Vector2(320, 24)
	b.show_percentage = false
	b.max_value = 100.0
	b.value = 100.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	b.add_theme_stylebox_override("fill", fill)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.05, 0.07, 0.65)
	b.add_theme_stylebox_override("background", fondo)
	var l := _label("%s 100%%" % nombre, 16, Color.WHITE)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 4)
	b.add_child(l)
	padre.add_child(b)
	return b


func set_hp(hp: float, max_hp: float) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	hp_txt.text = "VIDA %d%%" % int(round(hp / maxf(max_hp, 1.0) * 100.0))


## Chaleco (0-100), balas (0-100) y misiles (0 a Player.MAX_MISILES) en porcentaje.
func set_estado(armor: float, ammo: float, misiles: int) -> void:
	armor_bar.value = armor
	armor_txt.text = "CHALECO %d%%" % int(round(armor))
	ammo_bar.value = ammo
	ammo_txt.text = "BALAS %d%%" % int(round(ammo))
	var pm: float = float(misiles) / float(Player.MAX_MISILES) * 100.0
	misil_bar.value = pm
	misil_txt.text = "MISILES %d%%" % int(round(pm))


func set_time(t: float) -> void:
	time_label.text = str(maxi(int(ceil(t)), 0))


func set_enemies(n: int) -> void:
	enemy_label.text = "Enemigos: %d" % n


func set_objetivo(t: String) -> void:
	objetivo_label.text = t


func aviso(t: String) -> void:
	aviso_label.text = t
	aviso_label.modulate.a = 1.0
	if aviso_tween != null and aviso_tween.is_valid():
		aviso_tween.kill()
	aviso_tween = create_tween()
	aviso_tween.tween_interval(1.6)
	aviso_tween.tween_property(aviso_label, "modulate:a", 0.0, 0.8)


func set_boss(hp: float, max_hp: float, visible_: bool) -> void:
	boss_bar.visible = visible_
	boss_label.visible = visible_
	boss_bar.max_value = max_hp
	boss_bar.value = hp


func radio(text: String) -> void:
	Voz.linea(text)
	radio_label.text = text
	radio_label.modulate.a = 1.0
	if radio_tween != null and radio_tween.is_valid():
		radio_tween.kill()
	radio_tween = create_tween()
	radio_tween.tween_interval(5.0)
	radio_tween.tween_property(radio_label, "modulate:a", 0.0, 1.0)


## Funde la pantalla a negro (a=1) o la devuelve (a=0) en t segundos.
func fundir(a: float, t: float) -> void:
	flash_rect.color = Color(0, 0, 0, flash_rect.color.a)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", a, t)
	await tw.finished
	if a <= 0.0:
		flash_rect.color = Color(1, 0, 0, 0)


func flash() -> void:
	flash_rect.color.a = 0.35
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.35)

class_name GameUI
extends CanvasLayer
## Pantallas de historia: texto + opciones. Se usa con: var i: int = await ui.ask(...)

signal picked(index: int)

var root: Control


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)


func ask(title: String, body: String, options: Array, style: String = "normal") -> int:
	for c in root.get_children():
		c.queue_free()
	root.visible = true
	var black: bool = style == "black"

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 1.0) if black else Color(0.02, 0.03, 0.05, 0.6)
	root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1000, 480) if black else Vector2(980, 650)
	var sb := StyleBoxFlat.new()
	if black:
		sb.bg_color = Color(0, 0, 0, 0)
	else:
		sb.bg_color = Color(0.06, 0.07, 0.09, 0.95)
		sb.border_color = Color(1.0, 0.7, 0.2)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var tl := Label.new()
	tl.text = title
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.add_theme_font_size_override("font_size", 54 if black else 36)
	tl.add_theme_color_override("font_color", Color(1.0, 0.75, 0.2))
	if black:
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tl)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	var bl := Label.new()
	bl.text = body
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bl.add_theme_font_size_override("font_size", 30 if black else 24)
	bl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.94))
	if black:
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc.add_child(bl)

	var btns: Array = []
	for i in options.size():
		var b := Button.new()
		var label: String = str(options[i])
		b.text = label
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 80 if label.length() > 52 else 62)
		b.add_theme_font_size_override("font_size", 24)
		var idx: int = i
		b.pressed.connect(func():
			for x in btns:
				x.disabled = true
			picked.emit(idx)
		)
		vb.add_child(b)
		btns.append(b)

	var result: int = await picked
	root.visible = false
	return result

extends Node2D
# Equilibrio Caracas: un hombre camina por una cuerda entre los edificios de Caracas
# manteniendo el equilibrio con una vara. Todo se dibuja por codigo.

const W := 720.0
const LEVELS := 50
const LEVEL_LEN := 900.0
const WALK_SPEED := 62.0
const FALL_ANGLE := 1.0
const POLE_HALF := 250.0
const K0 := 2.4
const A_R := 800.0


class Bld:
	var z := 0.0
	var side := 1.0
	var w := 200.0
	var h := 900.0
	var dx := 240.0
	var depth := 190.0
	var col := Color(0.5, 0.5, 0.5)
	var seed_n := 0


class Bird:
	var side := 1.0
	var p := 0.0
	var yo := 0.0
	var done := false


class Wgt:
	var side := 1.0
	var t := 0.0
	var landed := false
	var ttl := 9.0


class Ball:
	var t := 0.0
	var dur := 11.0
	var phase := 0.0
	var cool := 0.0
	var x := 0.0
	var y := 0.0


var H := 1280.0
var clock := 0.0
var progress := 0.0
var theta := 0.0
var omega := 0.0
var falls := 0
var saves := 0
var near_fall := false
var state := "walk"
var fall_t := 0.0
var fall_dir := 1.0
var banner_t := 0.0
var win_t := 0.0
var level := 1
var level_start := 0.0
var grace := 1.0
var gust := 0.0
var msg := ""
var msg_t := 0.0

var t_bird := 6.0
var t_weight := 10.0
var t_ball := 20.0

var blds: Array[Bld] = []
var birds: Array[Bird] = []
var wgts: Array[Wgt] = []
var ball: Ball = null
var touches := {}


func _ready() -> void:
	randomize()
	_gen_city()
	_new_game()


func _new_game() -> void:
	progress = 0.0
	theta = 0.0
	omega = 0.0
	falls = 0
	saves = 0
	near_fall = false
	state = "walk"
	level = 1
	level_start = 0.0
	grace = 1.5
	banner_t = 1.6
	clock = 0.0
	_clear_hazards()


func _clear_hazards() -> void:
	birds.clear()
	wgts.clear()
	ball = null
	t_bird = randf_range(5.0, 8.0)
	t_weight = randf_range(9.0, 13.0)
	t_ball = randf_range(16.0, 22.0)


func _gen_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20241230
	var palette := [
		Color(0.62, 0.30, 0.24), Color(0.55, 0.55, 0.58), Color(0.35, 0.50, 0.62),
		Color(0.78, 0.66, 0.45), Color(0.42, 0.45, 0.52), Color(0.70, 0.42, 0.30),
		Color(0.30, 0.42, 0.40), Color(0.80, 0.78, 0.72)
	]
	var z := -300.0
	var total := LEVELS * LEVEL_LEN + 4000.0
	while z < total:
		for sd in [-1.0, 1.0]:
			var b := Bld.new()
			b.z = z + rng.randf_range(-40.0, 40.0)
			b.side = sd
			b.w = rng.randf_range(150.0, 280.0)
			b.h = rng.randf_range(520.0, 1500.0)
			b.dx = rng.randf_range(170.0, 380.0)
			b.depth = rng.randf_range(160.0, 230.0)
			b.col = palette[rng.randi_range(0, palette.size() - 1)]
			b.seed_n = rng.randi_range(0, 9999)
			blds.append(b)
		z += rng.randf_range(150.0, 240.0)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			touches[te.index] = te.position
			if state == "win" and win_t > 1.2:
				_new_game()
		else:
			touches.erase(te.index)
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		touches[de.index] = de.position


func _rect_l() -> Rect2:
	return Rect2(18.0, H - 235.0, 210.0, 205.0)


func _rect_r() -> Rect2:
	return Rect2(W - 228.0, H - 235.0, 210.0, 205.0)


func _rect_s() -> Rect2:
	return Rect2(246.0, H - 235.0, 228.0, 205.0)


func _held(r: Rect2) -> bool:
	for k in touches:
		var p: Vector2 = touches[k]
		if r.has_point(p):
			return true
	return false


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	clock += dt
	H = get_viewport_rect().size.y
	if banner_t > 0.0:
		banner_t -= dt
	if msg_t > 0.0:
		msg_t -= dt
	if state == "walk":
		_update_play(dt)
	elif state == "falling":
		fall_t += dt
		if fall_t > 1.7:
			_respawn()
	elif state == "win":
		win_t += dt
		if Input.is_physical_key_pressed(KEY_SPACE) and win_t > 1.2:
			_new_game()
	queue_redraw()


func _respawn() -> void:
	progress = level_start
	theta = 0.0
	omega = 0.0
	near_fall = false
	grace = 1.5
	state = "walk"
	_clear_hazards()


func _say(s: String) -> void:
	msg = s
	msg_t = 1.6


func _update_play(dt: float) -> void:
	var lvl := level
	grace = maxf(0.0, grace - dt)
	var ctrl := 0.0
	var stop := false
	if _held(_rect_l()) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		ctrl -= 1.0
	if _held(_rect_r()) or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		ctrl += 1.0
	if _held(_rect_s()) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_SPACE):
		stop = true

	# peso de las pesas puestas en la vara
	var wl := 0.0
	var wr := 0.0
	for w in wgts:
		if w.landed:
			if w.side < 0.0:
				wl += 1.0
			else:
				wr += 1.0
	var bias := (wr - wl) * 0.5
	gust = sin(clock * 0.7) * 0.5 * minf(1.0, float(lvl) * 0.04)
	var unstable := 2.5 + float(lvl) * 0.012
	var acc := unstable * sin(theta) + ctrl * 7.0 + bias + gust
	omega += acc * dt
	omega -= omega * 1.2 * dt
	omega = clampf(omega, -6.0, 6.0)
	theta += omega * dt

	# casi se cae y se recupera = salvada
	if absf(theta) > 0.72:
		near_fall = true
	elif near_fall and absf(theta) < 0.22:
		near_fall = false
		saves += 1
		_say("¡SALVADA!")

	if absf(theta) >= FALL_ANGLE:
		state = "falling"
		fall_t = 0.0
		fall_dir = 1.0 if theta > 0.0 else -1.0
		falls += 1
		return

	# avance
	var sp := WALK_SPEED * clampf(1.0 - absf(theta) / FALL_ANGLE * 0.9, 0.15, 1.0)
	if stop:
		sp = 0.0
	progress += sp * dt
	var nl := mini(LEVELS, 1 + int(progress / LEVEL_LEN))
	if nl > level:
		level = nl
		level_start = float(level - 1) * LEVEL_LEN
		banner_t = 1.6
	if progress >= float(LEVELS) * LEVEL_LEN:
		state = "win"
		win_t = 0.0
		return

	_update_hazards(dt, lvl)


func _update_hazards(dt: float, lvl: int) -> void:
	var rate := 1.0 + float(lvl) * 0.03
	if grace <= 0.0:
		if lvl >= 2:
			t_bird -= dt * rate
			if t_bird <= 0.0:
				t_bird = randf_range(5.0, 9.0)
				var b := Bird.new()
				b.side = 1.0 if randf() > 0.5 else -1.0
				b.yo = randf_range(-80.0, 40.0)
				birds.append(b)
				_say("¡PÁJARO!")
		if lvl >= 3:
			t_weight -= dt * rate
			if t_weight <= 0.0 and wgts.size() < 4:
				t_weight = randf_range(8.0, 13.0)
				var g := Wgt.new()
				g.side = 1.0 if randf() > 0.5 else -1.0
				wgts.append(g)
				_say("PESA " + ("DERECHA" if g.side > 0.0 else "IZQUIERDA"))
		if lvl >= 5 and ball == null:
			t_ball -= dt * rate
			if t_ball <= 0.0:
				t_ball = randf_range(16.0, 24.0)
				ball = Ball.new()
				ball.phase = randf_range(0.0, 6.28)
				_say("¡BOLA DE DEMOLICIÓN!")

	for b in birds:
		b.p += dt / 2.4
		if b.p >= 1.0 and not b.done:
			b.done = true
			omega += b.side * randf_range(2.0, 2.8)
	for i in range(birds.size() - 1, -1, -1):
		if birds[i].p > 1.35:
			birds.remove_at(i)

	for w in wgts:
		if not w.landed:
			w.t += dt / 0.9
			if w.t >= 1.0:
				w.landed = true
				w.ttl = 9.0
				omega += w.side * 0.9
		else:
			w.ttl -= dt
	for i in range(wgts.size() - 1, -1, -1):
		if wgts[i].landed and wgts[i].ttl <= 0.0:
			wgts.remove_at(i)

	if ball != null:
		var man_y := H * 0.36 + 160.0 * K0
		var lc := man_y - 90.0
		ball.t += dt
		ball.cool -= dt
		var ang := ball.phase + ball.t * 1.8
		var phi := 0.75 * sin(ang)
		ball.x = W * 0.5 + lc * sin(phi)
		ball.y = -30.0 + lc * cos(phi)
		if absf(ball.x - W * 0.5) < 52.0 and ball.cool <= 0.0:
			ball.cool = 0.9
			var dirv := 1.0 if cos(ang) > 0.0 else -1.0
			omega += dirv * 3.0
		if ball.t >= ball.dur:
			ball = null


# ------------------------------------------------------------------ dibujo

func _txt(s: String, pos: Vector2, fsize: int, col: Color, width: float = -1.0, al: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var f := ThemeDB.fallback_font
	draw_string_outline(f, pos, s, al, width, fsize, 7, Color(0, 0, 0, 0.85))
	draw_string(f, pos, s, al, width, fsize, col)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var yh := H * 0.36
	var man_y := yh + 160.0 * K0
	_draw_sky(yh)
	_draw_city(yh)
	_draw_rope(yh)
	_draw_roofs(yh)
	if ball != null:
		_draw_ball()
	_draw_scene_man(man_y)
	for b in birds:
		_draw_bird(b, man_y)
	for g in wgts:
		if not g.landed:
			_draw_falling_weight(g, man_y)
	_draw_hud(man_y)


func _draw_sky(yh: float) -> void:
	var sunset := clampf(float(level) / float(LEVELS), 0.0, 1.0) * 0.55
	var top := Color(0.22, 0.48, 0.85).lerp(Color(0.55, 0.30, 0.50), sunset)
	var hor := Color(0.78, 0.88, 0.96).lerp(Color(0.98, 0.70, 0.45), sunset)
	var n := 24
	var bh := yh / float(n)
	for i in range(n):
		var c := top.lerp(hor, float(i) / float(n - 1))
		draw_rect(Rect2(0.0, float(i) * bh, W, bh + 1.0), c)
	draw_rect(Rect2(0.0, yh, W, H - yh), Color(0.64, 0.70, 0.76))
	# nubes
	for i in range(5):
		var cx := fposmod(float(i) * 230.0 - progress * 0.12, W + 300.0) - 150.0
		var cy := 70.0 + float(i % 3) * 70.0
		var cc := Color(1, 1, 1, 0.8)
		draw_circle(Vector2(cx, cy), 34.0, cc)
		draw_circle(Vector2(cx + 36.0, cy + 6.0), 28.0, cc)
		draw_circle(Vector2(cx - 34.0, cy + 8.0), 26.0, cc)
	# El Avila
	var mc := Color(0.22, 0.38, 0.30)
	var pts := PackedVector2Array([
		Vector2(0, yh), Vector2(0, yh - 120), Vector2(90, yh - 200), Vector2(210, yh - 150),
		Vector2(340, yh - 250), Vector2(470, yh - 170), Vector2(600, yh - 230),
		Vector2(W, yh - 150), Vector2(W, yh)
	])
	draw_colored_polygon(pts, mc)
	# Torres de Parque Central
	var tc := Color(0.33, 0.37, 0.44)
	draw_rect(Rect2(250.0, yh - 330.0, 46.0, 330.0), tc)
	draw_rect(Rect2(310.0, yh - 345.0, 46.0, 345.0), tc)
	for r in range(0, 14):
		draw_rect(Rect2(256.0, yh - 320.0 + float(r) * 22.0, 34.0, 4.0), Color(0.6, 0.75, 0.85, 0.7))
		draw_rect(Rect2(316.0, yh - 335.0 + float(r) * 23.0, 34.0, 4.0), Color(0.6, 0.75, 0.85, 0.7))


func _scr_y(yh: float, height: float, s: float) -> float:
	return yh + (A_R + 160.0 - height) * s * K0


func _draw_city(yh: float) -> void:
	var i := blds.size() - 1
	while i >= 0:
		var b := blds[i]
		i -= 1
		var d := b.z - progress
		if d < -120.0 or d > 3000.0:
			continue
		_draw_building(b, d, yh)


func _draw_building(b: Bld, d: float, yh: float) -> void:
	var dn := maxf(d, -100.0)
	var df := dn + b.depth
	var sn := 1.0 / (1.0 + dn / 260.0)
	var sf := 1.0 / (1.0 + df / 260.0)
	var xin_n := W * 0.5 + b.side * b.dx * sn
	var xin_f := W * 0.5 + b.side * b.dx * sf
	var xout_n := W * 0.5 + b.side * (b.dx + b.w) * sn
	var yt_n := _scr_y(yh, b.h, sn)
	var yt_f := _scr_y(yh, b.h, sf)
	var fog := clampf(df / 3000.0, 0.0, 0.8)
	var base := b.col.lerp(Color(0.66, 0.72, 0.78), fog)
	var dark := base.darkened(0.25)
	# cara interior (hacia la cuerda)
	var poly := PackedVector2Array([
		Vector2(xin_n, yt_n), Vector2(xin_f, yt_f), Vector2(xin_f, H), Vector2(xin_n, H)
	])
	draw_colored_polygon(poly, dark)
	# cara frontal (mira hacia nosotros, al fondo del bloque)
	var xin_far := xin_f
	var xout_far := W * 0.5 + b.side * (b.dx + b.w) * sf
	var rx := minf(xin_far, xout_far)
	var rw := absf(xout_far - xin_far)
	draw_rect(Rect2(rx, yt_f, rw, H - yt_f), base)
	# cara lateral exterior visible cerca
	if rw > 14.0 and sf > 0.2:
		_draw_windows(rx, yt_f, rw, b, sf, fog)
	_draw_windows_side(xin_n, yt_n, xin_f, yt_f, b, sn, sf, fog)
	# azotea
	draw_line(Vector2(xin_n, yt_n), Vector2(xin_f, yt_f), base.lightened(0.25), 3.0)
	if xout_n != xin_n:
		pass


func _draw_windows(rx: float, ry: float, rw: float, b: Bld, s: float, fog: float) -> void:
	var cols := maxi(2, int(b.w / 55.0))
	var rows := mini(24, int(b.h / 62.0))
	var cw := rw / float(cols)
	var rh := 62.0 * s * K0
	if rh < 7.0 or cw < 6.0:
		return
	for j in range(rows):
		var y := ry + 10.0 * s * K0 + float(j) * rh
		if y > H or y + rh < 0.0:
			continue
		for c in range(cols):
			var lit := ((c * 7 + j * 13 + b.seed_n) % 6) == 0
			var col := Color(0.95, 0.85, 0.5) if lit else Color(0.20, 0.30, 0.42)
			col = col.lerp(Color(0.66, 0.72, 0.78), fog)
			draw_rect(Rect2(rx + float(c) * cw + cw * 0.2, y, cw * 0.55, rh * 0.55), col)


func _draw_windows_side(xn: float, yn: float, xf: float, yf: float, b: Bld, sn: float, sf: float, fog: float) -> void:
	var wdt := absf(xf - xn)
	if wdt < 10.0:
		return
	var rows := mini(22, int(b.h / 62.0))
	var cols := 3
	for j in range(rows):
		var hn := b.h - 20.0 - float(j) * 62.0
		var yn1 := _scr_y(yh_cache(), hn, sn)
		var yf1 := _scr_y(yh_cache(), hn, sf)
		if yn1 > H and yf1 > H:
			continue
		if yn1 < -60.0 and yf1 < -60.0:
			continue
		for c in range(cols):
			var u0 := (float(c) + 0.2) / float(cols)
			var u1 := (float(c) + 0.75) / float(cols)
			var x0 := lerpf(xn, xf, u0)
			var x1 := lerpf(xn, xf, u1)
			var y0 := lerpf(yn1, yf1, u0)
			var y1 := lerpf(yn1, yf1, u1)
			var hh := 30.0 * lerpf(sn, sf, 0.5) * K0
			var lit := ((c * 5 + j * 11 + b.seed_n) % 7) == 0
			var col := Color(0.95, 0.85, 0.5) if lit else Color(0.16, 0.24, 0.34)
			col = col.lerp(Color(0.66, 0.72, 0.78), fog)
			var q := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, y1 + hh), Vector2(x0, y0 + hh)])
			draw_colored_polygon(q, col)


func yh_cache() -> float:
	return H * 0.36


func _draw_rope(yh: float) -> void:
	var hw := 5.0 * (H - yh) / (160.0 * K0)
	var poly := PackedVector2Array([
		Vector2(W * 0.5 - 0.3, yh), Vector2(W * 0.5 + 0.3, yh),
		Vector2(W * 0.5 + hw, H), Vector2(W * 0.5 - hw, H)
	])
	draw_colored_polygon(poly, Color(0.85, 0.72, 0.35))
	var off := fposmod(progress, 55.0)
	for i in range(0, 48):
		var d := float(i) * 55.0 - off - 110.0
		var s := 1.0 / (1.0 + d / 260.0)
		var y := yh + 160.0 * K0 * s
		if y > H:
			continue
		draw_line(Vector2(W * 0.5 - 6.0 * s, y), Vector2(W * 0.5 + 6.0 * s, y), Color(0.45, 0.33, 0.12), maxf(1.0, 2.0 * s))


func _draw_roofs(yh: float) -> void:
	for k in range(0, LEVELS + 1):
		var z := float(k) * LEVEL_LEN
		var d := z - progress
		if d < -140.0 or d > 3000.0:
			continue
		var dn := maxf(d, -110.0)
		var df := d + 70.0
		var sn := 1.0 / (1.0 + dn / 260.0)
		var sf := 1.0 / (1.0 + df / 260.0)
		var yn := yh + 160.0 * K0 * sn
		var yf := yh + 160.0 * K0 * sf
		var wn := 300.0 * sn
		var wf := 300.0 * sf
		var poly := PackedVector2Array([
			Vector2(W * 0.5 - wf, yf), Vector2(W * 0.5 + wf, yf),
			Vector2(W * 0.5 + wn, yn), Vector2(W * 0.5 - wn, yn)
		])
		draw_colored_polygon(poly, Color(0.55, 0.52, 0.48))
		draw_line(Vector2(W * 0.5 - wn, yn), Vector2(W * 0.5 + wn, yn), Color(0.95, 0.80, 0.15), maxf(2.0, 7.0 * sn))
		# bandera de Venezuela en cada azotea
		var px := W * 0.5 + 260.0 * sn
		var py := yn
		var ph := 230.0 * sn
		draw_line(Vector2(px, py), Vector2(px, py - ph), Color(0.9, 0.9, 0.9), maxf(1.5, 5.0 * sn))
		var fw := 120.0 * sn
		var fh := 24.0 * sn
		draw_rect(Rect2(px, py - ph, fw, fh), Color(0.99, 0.80, 0.05))
		draw_rect(Rect2(px, py - ph + fh, fw, fh), Color(0.0, 0.2, 0.65))
		draw_rect(Rect2(px, py - ph + fh * 2.0, fw, fh), Color(0.80, 0.07, 0.10))


func _draw_ball() -> void:
	var anchor := Vector2(W * 0.5, -30.0)
	var pos := Vector2(ball.x, ball.y)
	draw_line(anchor, pos, Color(0.15, 0.15, 0.15), 5.0)
	draw_circle(pos, 50.0, Color(0.10, 0.10, 0.12))
	draw_circle(pos + Vector2(-14, -14), 14.0, Color(0.35, 0.35, 0.4))
	var st := PackedVector2Array([
		pos + Vector2(-50, 6), pos + Vector2(-42, -22), pos + Vector2(42, -22), pos + Vector2(50, 6),
		pos + Vector2(46, 26), pos + Vector2(-46, 26)
	])
	draw_polyline(st, Color(0.98, 0.80, 0.1), 5.0)
	draw_circle(pos + Vector2(0, -56), 8.0, Color(0.85, 0.12, 0.12))


func _draw_bird(b: Bird, man_y: float) -> void:
	var cx := W * 0.5 + b.side * (1.0 - b.p) * 520.0
	var cy := man_y - 190.0 + b.yo + sin(b.p * 6.0) * 20.0
	var flap := sin(clock * 20.0) * 18.0
	var dirx := -b.side
	var body := Color(0.15, 0.15, 0.2)
	draw_circle(Vector2(cx, cy), 15.0, body)
	draw_circle(Vector2(cx + dirx * 14.0, cy - 5.0), 9.0, body)
	var beak := PackedVector2Array([
		Vector2(cx + dirx * 21.0, cy - 6.0), Vector2(cx + dirx * 34.0, cy - 2.0), Vector2(cx + dirx * 21.0, cy)
	])
	draw_colored_polygon(beak, Color(0.98, 0.7, 0.1))
	var wing1 := PackedVector2Array([
		Vector2(cx - 4.0, cy - 4.0), Vector2(cx - dirx * 30.0, cy - 30.0 - flap), Vector2(cx + dirx * 8.0, cy - 6.0)
	])
	draw_colored_polygon(wing1, Color(0.25, 0.25, 0.32))
	var wing2 := PackedVector2Array([
		Vector2(cx - 4.0, cy + 2.0), Vector2(cx - dirx * 30.0, cy + 26.0 + flap), Vector2(cx + dirx * 8.0, cy + 6.0)
	])
	draw_colored_polygon(wing2, Color(0.2, 0.2, 0.26))
	if b.p < 0.6:
		var ex := 36.0 if b.side > 0.0 else W - 36.0
		_txt("!", Vector2(ex - 30.0, cy + 18.0), 56, Color(1, 0.3, 0.2), 60.0)


func _draw_dumbbell(c: Vector2) -> void:
	draw_rect(Rect2(c.x - 22.0, c.y - 4.0, 44.0, 8.0), Color(0.3, 0.3, 0.33))
	draw_rect(Rect2(c.x - 30.0, c.y - 20.0, 14.0, 40.0), Color(0.12, 0.12, 0.14))
	draw_rect(Rect2(c.x + 16.0, c.y - 20.0, 14.0, 40.0), Color(0.12, 0.12, 0.14))
	draw_rect(Rect2(c.x - 40.0, c.y - 13.0, 10.0, 26.0), Color(0.2, 0.2, 0.24))
	draw_rect(Rect2(c.x + 30.0, c.y - 13.0, 10.0, 26.0), Color(0.2, 0.2, 0.24))


func _draw_falling_weight(g: Wgt, man_y: float) -> void:
	var ex := W * 0.5 + g.side * (POLE_HALF - 30.0)
	var ty := man_y - 140.0 - 26.0
	var y := lerpf(-60.0, ty, g.t * g.t)
	_draw_dumbbell(Vector2(ex, y))


func _draw_scene_man(man_y: float) -> void:
	if state == "falling":
		var ft := fall_t
		var pos := Vector2(W * 0.5 + fall_dir * ft * 90.0, man_y + 900.0 * ft * ft)
		_draw_man(pos, fall_dir * ft * 3.2, theta + fall_dir * ft * 4.0)
	elif state == "win":
		_draw_man(Vector2(W * 0.5, man_y), 0.0, 0.0)
	else:
		_draw_man(Vector2(W * 0.5, man_y), theta * 0.15, theta)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_man(feet: Vector2, rot: float, pole_ang: float) -> void:
	var skin := Color(0.86, 0.62, 0.46)
	var swing := sin(clock * 6.0) * 5.0 if state == "walk" else 0.0
	draw_set_transform(feet, rot, Vector2.ONE)
	# piernas
	draw_rect(Rect2(-17.0 + swing, -72.0, 14.0, 72.0), Color(0.15, 0.18, 0.35))
	draw_rect(Rect2(3.0 - swing, -72.0, 14.0, 72.0), Color(0.15, 0.18, 0.35))
	draw_rect(Rect2(-19.0 + swing, -6.0, 18.0, 8.0), Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(1.0 - swing, -6.0, 18.0, 8.0), Color(0.1, 0.1, 0.1))
	# short colorido
	draw_rect(Rect2(-24.0, -104.0, 48.0, 40.0), Color(0.12, 0.55, 0.62))
	draw_rect(Rect2(-18.0, -98.0, 10.0, 10.0), Color(0.95, 0.75, 0.1))
	draw_rect(Rect2(6.0, -92.0, 10.0, 10.0), Color(0.85, 0.2, 0.25))
	draw_rect(Rect2(-6.0, -80.0, 10.0, 10.0), Color(0.95, 0.95, 0.95))
	# camiseta blanca
	draw_rect(Rect2(-27.0, -182.0, 54.0, 82.0), Color(0.96, 0.96, 0.96))
	draw_line(Vector2(0.0, -182.0), Vector2(0.0, -102.0), Color(0.8, 0.8, 0.8), 2.0)
	# cuello, cabeza y pelo
	draw_rect(Rect2(-7.0, -196.0, 14.0, 16.0), skin)
	draw_circle(Vector2(0.0, -214.0), 22.0, skin)
	draw_circle(Vector2(0.0, -218.0), 22.0, Color(0.14, 0.09, 0.06))
	draw_circle(Vector2(-22.0, -212.0), 5.0, skin)
	draw_circle(Vector2(22.0, -212.0), 5.0, skin)
	# brazos hacia la vara
	draw_line(Vector2(-26.0, -172.0), Vector2(-30.0, -142.0), skin, 11.0)
	draw_line(Vector2(26.0, -172.0), Vector2(30.0, -142.0), skin, 11.0)
	# vara (en el sistema de la pantalla, girada por el equilibrio)
	draw_set_transform(feet + Vector2(0.0, -142.0).rotated(rot), pole_ang, Vector2.ONE)
	draw_rect(Rect2(-POLE_HALF, -4.0, POLE_HALF * 2.0, 8.0), Color(0.55, 0.55, 0.6))
	draw_rect(Rect2(-POLE_HALF, -6.0, 12.0, 12.0), Color(0.9, 0.2, 0.2))
	draw_rect(Rect2(POLE_HALF - 12.0, -6.0, 12.0, 12.0), Color(0.9, 0.2, 0.2))
	draw_circle(Vector2(-30.0, 0.0), 9.0, skin)
	draw_circle(Vector2(30.0, 0.0), 9.0, skin)
	if state != "falling":
		var il := 0
		var ir := 0
		for g in wgts:
			if g.landed:
				var idx := il if g.side < 0.0 else ir
				var px := g.side * (POLE_HALF - 34.0 - float(idx) * 20.0)
				_draw_dumbbell(Vector2(px, -26.0))
				if g.side < 0.0:
					il += 1
				else:
					ir += 1
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _btn(r: Rect2, label: String, held: bool) -> void:
	var c := Color(0.1, 0.1, 0.12, 0.55)
	if held:
		c = Color(0.95, 0.75, 0.15, 0.75)
	draw_rect(r, c)
	draw_rect(r, Color(1, 1, 1, 0.55), false, 4.0)
	_txt(label, Vector2(r.position.x, r.position.y + r.size.y * 0.62), 54, Color(1, 1, 1), r.size.x)


func _draw_hud(man_y: float) -> void:
	# nivel y progreso
	_txt("NIVEL %d/%d" % [level, LEVELS], Vector2(0.0, 74.0), 54, Color(1, 1, 1), W)
	var bx := 150.0
	var bw := 420.0
	draw_rect(Rect2(bx, 96.0, bw, 20.0), Color(0, 0, 0, 0.55))
	var frac := clampf(progress / (float(LEVELS) * LEVEL_LEN), 0.0, 1.0)
	draw_rect(Rect2(bx + 2.0, 98.0, (bw - 4.0) * frac, 16.0), Color(0.3, 0.85, 0.4))
	var lf := clampf((progress - level_start) / LEVEL_LEN, 0.0, 1.0)
	draw_rect(Rect2(bx + 2.0, 118.0, (bw - 4.0) * lf, 6.0), Color(0.99, 0.80, 0.05))
	draw_rect(Rect2(bx, 96.0, bw, 20.0), Color(1, 1, 1, 0.8), false, 3.0)
	draw_circle(Vector2(bx + (bw - 4.0) * frac + 2.0, 106.0), 11.0, Color(1, 1, 1))

	# medidor de equilibrio
	var my := H - 262.0
	var mw := 360.0
	var mx := W * 0.5 - mw * 0.5
	draw_rect(Rect2(mx, my, mw, 16.0), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(mx + mw * 0.35, my, mw * 0.30, 16.0), Color(0.2, 0.7, 0.3, 0.8))
	draw_rect(Rect2(mx + mw * 0.15, my, mw * 0.20, 16.0), Color(0.9, 0.75, 0.15, 0.7))
	draw_rect(Rect2(mx + mw * 0.65, my, mw * 0.20, 16.0), Color(0.9, 0.75, 0.15, 0.7))
	draw_rect(Rect2(mx, my, mw * 0.15, 16.0), Color(0.85, 0.15, 0.15, 0.8))
	draw_rect(Rect2(mx + mw * 0.85, my, mw * 0.15, 16.0), Color(0.85, 0.15, 0.15, 0.8))
	var mk := mx + mw * 0.5 + clampf(theta / FALL_ANGLE, -1.0, 1.0) * mw * 0.5
	draw_rect(Rect2(mk - 5.0, my - 8.0, 10.0, 32.0), Color(1, 1, 1))

	# caidas y salvadas
	_txt("CAÍDAS %d    SALVADAS %d" % [falls, saves], Vector2(0.0, H - 284.0), 32, Color(1, 0.95, 0.7), W)

	# botones
	_btn(_rect_l(), "<", _held(_rect_l()) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	_btn(_rect_r(), ">", _held(_rect_r()) or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
	_btn(_rect_s(), "PARAR", _held(_rect_s()) or Input.is_physical_key_pressed(KEY_S))

	if clock < 9.0 and state == "walk" and level == 1:
		_txt("Pulsa el lado de la vara que está", Vector2(0.0, 240.0), 36, Color(1, 1, 1), W)
		_txt("ARRIBA para bajarlo", Vector2(0.0, 284.0), 36, Color(1, 0.9, 0.3), W)
	if msg_t > 0.0 and state == "walk":
		_txt(msg, Vector2(0.0, 190.0), 46, Color(1, 0.4, 0.3), W)
	if banner_t > 0.0 and state == "walk":
		_txt("NIVEL %d" % level, Vector2(0.0, H * 0.28), 96, Color(1, 0.95, 0.4), W)
	if state == "falling":
		_txt("¡TE CAÍSTE!", Vector2(0.0, H * 0.30), 90, Color(1, 0.3, 0.25), W)
	if state == "win":
		draw_rect(Rect2(0.0, 0.0, W, H), Color(0, 0, 0, 0.55))
		_txt("¡LLEGASTE A LA CIMA!", Vector2(0.0, H * 0.35), 64, Color(1, 0.95, 0.4), W)
		_txt("Cruzaste Caracas", Vector2(0.0, H * 0.35 + 70.0), 44, Color(1, 1, 1), W)
		_txt("Caídas %d  Salvadas %d" % [falls, saves], Vector2(0.0, H * 0.35 + 130.0), 36, Color(1, 1, 1), W)
		if win_t > 1.2:
			_txt("Toca para jugar otra vez", Vector2(0.0, H * 0.35 + 210.0), 38, Color(0.6, 1, 0.6), W)
	if man_y < 0.0:
		pass

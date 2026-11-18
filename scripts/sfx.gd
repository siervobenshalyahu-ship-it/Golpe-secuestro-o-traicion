class_name Sfx
extends RefCounted
## Sonidos generados por código (no hay archivos de audio): disparo, explosión, recoger, daño.

static var _cache: Dictionary = {}


static func _crear(dur: float, f0: float, f1: float, ruido: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n: int = int(dur * float(rate))
	var data := PackedByteArray()
	data.resize(n * 2)
	var fase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var k: float = float(i) / float(n)
		var f: float = lerpf(f0, f1, k)
		fase += TAU * f / float(rate)
		var env: float = pow(1.0 - k, 2.0)
		var s: float = (sin(fase) * (1.0 - ruido) + rng.randf_range(-1.0, 1.0) * ruido) * env * vol
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


static func _sonido(nombre: String) -> AudioStreamWAV:
	if _cache.has(nombre):
		return _cache[nombre] as AudioStreamWAV
	var w: AudioStreamWAV
	match nombre:
		"disparo":
			w = _crear(0.12, 900.0, 180.0, 0.7, 0.8)
		"explosion":
			w = _crear(0.7, 140.0, 35.0, 0.85, 1.0)
		"recoger":
			w = _crear(0.28, 520.0, 1300.0, 0.0, 0.6)
		"dano":
			w = _crear(0.22, 220.0, 90.0, 0.5, 0.9)
		"canon":
			w = _crear(0.3, 260.0, 55.0, 0.6, 1.0)
		"jet":
			w = _crear(2.6, 260.0, 120.0, 0.93, 0.55)
		"clic":
			w = _crear(0.05, 1800.0, 900.0, 0.3, 0.4)
		"emp":
			w = _crear(0.6, 1500.0, 120.0, 0.2, 0.8)
		_:
			w = _crear(0.1, 440.0, 440.0, 0.0, 0.4)
	_cache[nombre] = w
	return w


static func tocar(nodo: Node, nombre: String, db: float = -6.0) -> void:
	if nodo == null or not is_instance_valid(nodo) or not nodo.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = _sonido(nombre)
	p.volume_db = db
	nodo.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

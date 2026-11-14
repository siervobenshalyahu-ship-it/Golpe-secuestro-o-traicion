extends Node
## Estado global de la partida (autoload "GameState").

const STAT_KEYS := [
	"prevent", "permit", "escalate",   # rutas: evitar la captura / permitirla / escalar a guerra
	"trust", "clarity", "hidden",      # confianza del grupo, claridad informativa, infiltrados activos
	"pact", "civ", "guilt",            # inclinación al pacto, civiles salvados, culpa
	"caught", "wrongly", "wounds",     # infiltrados descubiertos, inocentes acusados, veces herido
	"captured",                        # 1 = el Presidente fue sacado del país
]

var protagonist: String = "miliciano"
var chapter: int = 0
var stats: Dictionary = {}


func reset(p: String) -> void:
	protagonist = p
	chapter = 0
	stats = {}
	for k in STAT_KEYS:
		stats[k] = 0
	stats["captured"] = 1


func add(effects: Dictionary) -> void:
	for k in effects:
		stats[k] = int(stats.get(k, 0)) + int(effects[k])


func get_stat(k: String) -> int:
	return int(stats.get(k, 0))


func dominant_route() -> String:
	var p: int = get_stat("prevent")
	var m: int = get_stat("permit")
	var e: int = get_stat("escalate")
	if p >= m and p >= e:
		return "prevent"
	if m >= e:
		return "permit"
	return "escalate"

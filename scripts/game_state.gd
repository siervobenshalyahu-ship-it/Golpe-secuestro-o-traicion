extends Node
## Estado global de la partida (autoload "GameState").

const STAT_KEYS := [
	"prevent", "permit", "escalate",   # rutas: evitar la captura / permitirla / escalar a guerra
	"trust", "clarity", "hidden",      # confianza del grupo, claridad informativa, infiltrados activos
	"pact", "civ", "guilt",            # inclinación al pacto, civiles salvados, culpa
	"caught", "wrongly", "wounds",     # infiltrados descubiertos, inocentes acusados, veces herido
	"captured",                        # 1 = el Presidente fue sacado del país
]

## Niveles de dificultad. cant = cantidad de enemigos, vida = vida enemiga,
## dano = daño que te hacen, tiempo = tiempo de la misión, botiquin = frecuencia de botiquines.
const DIFICULTADES := [
	{"nombre": "Fácil", "desc": "Para disfrutar la historia. Menos enemigos, más débiles, más tiempo y más botiquines.",
		"cant": 0.7, "vida": 0.7, "dano": 0.6, "tiempo": 1.25, "botiquin": 1.6},
	{"nombre": "Normal", "desc": "La experiencia pensada originalmente.",
		"cant": 1.0, "vida": 1.0, "dano": 1.0, "tiempo": 1.0, "botiquin": 1.0},
	{"nombre": "Difícil", "desc": "Más enemigos, más resistentes y más peligrosos. Menos tiempo y menos botiquines.",
		"cant": 1.4, "vida": 1.4, "dano": 1.4, "tiempo": 0.85, "botiquin": 0.6},
	{"nombre": "Pesadilla", "desc": "Solo para valientes: enemigos muy duros, que te destrozan en pocos disparos. Casi no hay botiquines.",
		"cant": 1.8, "vida": 1.9, "dano": 2.0, "tiempo": 0.75, "botiquin": 0.35},
]

var dificultad: int = 1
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


func dif(clave: String) -> float:
	return float(DIFICULTADES[clampi(dificultad, 0, DIFICULTADES.size() - 1)][clave])

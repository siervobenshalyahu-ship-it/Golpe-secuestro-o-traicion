extends Node
# Avisa si hay una versión nueva publicada (compara el número de compilación) y abre la descarga

const URL_API := "https://api.github.com/repos/siervobenshalyahu-ship-it/Chamos/releases/tags/golpe-ultimo"
var _http: HTTPRequest
var _url_apk := ""

func _ready() -> void:
	if OS.get_name() != "Android":
		return
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	add_child(_http)
	_http.request_completed.connect(_al_responder)
	_http.request(URL_API, ["Accept: application/vnd.github+json", "User-Agent: golpe"])

func _al_responder(_r: int, codigo: int, _h: PackedStringArray, cuerpo: PackedByteArray) -> void:
	if codigo != 200:
		return
	var j = JSON.parse_string(cuerpo.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY:
		return
	var rx := RegEx.new()
	rx.compile("build (\\d+)")
	var m := rx.search(str(j.get("body", "")))
	if m == null:
		return
	var nueva := int(m.get_string(1))
	var mia: int = preload("res://scripts/build_num.gd").N
	var assets = j.get("assets", [])
	if nueva > mia and assets is Array and assets.size() > 0:
		_url_apk = str(assets[0].get("browser_download_url", ""))
		var d := AcceptDialog.new()
		d.title = "Hay una versión nueva"
		d.dialog_text = "Descárgala y ábrela para actualizar Golpe, secuestro o traición."
		d.ok_button_text = "Descargar"
		d.confirmed.connect(func(): OS.shell_open(_url_apk))
		get_tree().root.add_child(d)
		d.popup_centered()

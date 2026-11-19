class_name Misiones
extends RefCounted
## Una misión distinta por capítulo. Cada misión es una lista de fases:
## aviso (llegar a los vecinos), zona (resistir en un punto), sabotaje (apagar antenas
## quedándote cerca), rescate (sacar civiles), salida (cruzar hasta el refugio),
## jefe (destruir el Dron Nodriza) y limpiar (eliminar a todos).


static func para(i: int) -> Dictionary:
	var lista: Array = [
		{
			"titulo": "Avisa a los vecinos", "tiempo": 85.0, "lugar": "barrio", "aa": 0, "sitio": "Barrio de Caracas",
			"voz": "Radio comunitaria: Los drones ya están sobre el barrio. Avisen casa por casa, rápido.",
			"fases": [
				{"tipo": "aviso", "n": 4, "texto": "Avisa a los vecinos"},
				{"tipo": "puerta", "texto": "Sal del barrio hacia la avenida", "lugar": "avenida"},
				{"tipo": "zona", "secs": 16.0, "texto": "Cruza la avenida"},
			],
		},
		{
			"titulo": "Defiende la antena", "tiempo": 80.0, "lugar": "avenida", "aa": 1, "sitio": "Avenida Urdaneta · Caracas",
			"voz": "La Voz: Si cae la antena nos quedamos sin radio. Aguanten ahí, nadie se mueva.",
			"fases": [
				{"tipo": "zona", "secs": 32.0, "texto": "Defiende la antena"},
				{"tipo": "puerta", "texto": "Sube al cerro", "lugar": "barrio"},
				{"tipo": "aviso", "n": 2, "texto": "Avisa a los vecinos del cerro"},
			],
		},
		{
			"titulo": "Apaga las antenas", "tiempo": 110.0, "lugar": "barrio", "aa": 0, "sitio": "Cerro y barrio alto",
			"voz": "Vecina: Esas antenas guían a los drones. Quédate junto a cada una hasta apagarla.",
			"fases": [
				{"tipo": "sabotaje", "n": 3, "texto": "Antena de control"},
				{"tipo": "puerta", "texto": "Baja a la avenida", "lugar": "avenida"},
				{"tipo": "rescate", "n": 2, "texto": "Rescata a los civiles"},
			],
		},
		{
			"titulo": "Rescata a los civiles", "tiempo": 100.0, "lugar": "avenida", "aa": 1, "sitio": "Avenida bombardeada",
			"voz": "Radio: Hay familias atrapadas entre los escombros. Sáquenlas de ahí antes de que caiga otra ráfaga.",
			"fases": [
				{"tipo": "rescate", "n": 5, "texto": "Rescata a los civiles"},
				{"tipo": "puerta", "texto": "Sigue hacia Miraflores", "lugar": "barrio"},
				{"tipo": "zona", "secs": 14.0, "texto": "Aguanta el cruce"},
			],
		},
		{
			"titulo": "Llega al Palacio de Miraflores", "tiempo": 130.0, "lugar": "avenida", "aa": 1, "sitio": "Avenida hacia Miraflores",
			"voz": "Radio: Las baterías antiaéreas cubren la plaza de Miraflores. Corre hasta el palacio y no te detengas.",
			"fases": [
				{"tipo": "zona", "secs": 14.0, "texto": "Abre paso por la avenida"},
				{"tipo": "puerta", "texto": "Entra a la plaza de Miraflores", "lugar": "miraflores", "aa": 2},
				{"tipo": "salida", "n": 1, "texto": "Llega al Palacio"},
			],
		},
		{
			"titulo": "El Dron Nodriza", "tiempo": 150.0, "lugar": "miraflores", "aa": 3, "sitio": "Palacio de Miraflores",
			"voz": "Radio: Es el Dron Nodriza, controla a los demás. Apaguen primero las antenas y luego vayan por él.",
			"fases": [
				{"tipo": "sabotaje", "n": 2, "texto": "Antena de control"},
				{"tipo": "jefe", "texto": "Destruye al Dron Nodriza"},
			],
		},
		{
			"titulo": "La última noche", "tiempo": 200.0, "lugar": "miraflores", "aa": 3, "sitio": "Palacio de Miraflores · la última noche",
			"voz": "La Voz: Esto se decide hoy. Salven a quien puedan, resistan y derriben a la Nodriza.",
			"fases": [
				{"tipo": "rescate", "n": 3, "texto": "Rescata a los civiles"},
				{"tipo": "zona", "secs": 22.0, "texto": "Resiste en la plaza"},
				{"tipo": "jefe", "texto": "Destruye al Dron Nodriza"},
			],
		},
	]
	var m: Dictionary = lista[clampi(i, 0, lista.size() - 1)]
	return m

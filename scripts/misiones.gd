class_name Misiones
extends RefCounted
## Una misión distinta por capítulo. Cada misión es una lista de fases:
## aviso (llegar a los vecinos), zona (resistir en un punto), sabotaje (apagar antenas
## quedándote cerca), rescate (sacar civiles), salida (cruzar hasta el refugio),
## jefe (destruir el Dron Nodriza) y limpiar (eliminar a todos).


static func para(i: int) -> Dictionary:
	var lista: Array = [
		{
			"titulo": "Avisa a los vecinos", "tiempo": 85.0,
			"voz": "Radio comunitaria: Los drones ya están sobre el barrio. Avisen casa por casa, rápido.",
			"fases": [{"tipo": "aviso", "n": 4, "texto": "Avisa a los vecinos"}],
		},
		{
			"titulo": "Defiende la antena", "tiempo": 80.0,
			"voz": "La Voz: Si cae la antena nos quedamos sin radio. Aguanten ahí, nadie se mueva.",
			"fases": [{"tipo": "zona", "secs": 32.0, "texto": "Defiende la antena"}],
		},
		{
			"titulo": "Apaga las antenas", "tiempo": 110.0,
			"voz": "Vecina: Esas antenas guían a los drones. Quédate junto a cada una hasta apagarla.",
			"fases": [{"tipo": "sabotaje", "n": 3, "texto": "Antena de control"}],
		},
		{
			"titulo": "Rescata a los civiles", "tiempo": 100.0,
			"voz": "Radio: Hay familias atrapadas entre los escombros. Sáquenlas de ahí antes de que caiga otra ráfaga.",
			"fases": [{"tipo": "rescate", "n": 5, "texto": "Rescata a los civiles"}],
		},
		{
			"titulo": "Cruza hasta el refugio", "tiempo": 90.0,
			"voz": "Radio: El refugio está al otro lado de la plaza. Corre y no te detengas.",
			"inicio": Vector3(-18.0, 0.1, 0.0),
			"fases": [{"tipo": "salida", "n": 1, "texto": "Llega al refugio"}],
		},
		{
			"titulo": "El Dron Nodriza", "tiempo": 150.0,
			"voz": "Radio: Es el Dron Nodriza, controla a los demás. Apaguen primero las antenas y luego vayan por él.",
			"fases": [
				{"tipo": "sabotaje", "n": 2, "texto": "Antena de control"},
				{"tipo": "jefe", "texto": "Destruye al Dron Nodriza"},
			],
		},
		{
			"titulo": "La última noche", "tiempo": 200.0,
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

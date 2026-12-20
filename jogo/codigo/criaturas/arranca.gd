class_name Arranca
extends Criatura
## Elite. A Arrancada cala quem ela pega por oito segundos; se erra, crava a mao no chao.

func _bater() -> String:
	var r := super()
	if r == "acertou" and _golpe.nome == "Arrancada":
		_jog.efeitos.aplicar("Calado", 0.0, 8.0)
	return r

func _pedir_vez() -> bool:
	_na_vez[self] = INF                     # elite ocupa as duas vezes de perto
	return true

func _investir(d: Vector3) -> void:
	super(d)
	boneco.ritmo = 0.0
	boneco.tocar("agarrar", true, 0.5)      # corre com o braco estendido

func _fim_da_corrida(parede: bool) -> void:
	super(parede)
	boneco.ritmo = 1.0
	if _bateu:
		efeitos.tirar("Caido")
		boneco.parar_gesto()
	else:
		boneco.tocar("bater_chao")

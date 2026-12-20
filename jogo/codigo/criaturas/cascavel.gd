class_name Cascavel
extends Criatura
## Nao persegue. Guarda quatro metros de chao e avisa com o chocalho por dois segundos.

var _aviso := 0.0

func _pensar(dt: float) -> void:
	var d := _jog.global_position - global_position
	var longe := Vector2(d.x, d.z).length()
	var b := boneco as Bicho
	var perto := longe < 4.6 and _jog.estado != Jogador.MORTO
	b.enrolada = move_toward(b.enrolada, 1.0 if perto or viu else 0.0, dt * 3.0)
	b.bravo = move_toward(b.bravo, 1.0 if perto else 0.0, dt * 4.0)
	if estado == GOLPEIA:
		_golpeando(d, longe)
		return
	if estado == ABERTA or estado == APANHOU or estado == FOGE:
		super(dt)
		return
	if not perto:
		_aviso = 0.0
		viu = false
		return
	_encarar(d)
	_aviso += dt
	if _aviso < (2.0 if vida >= vida_max else 0.4):
		return
	var g := _escolher_golpe(longe)
	if not g.is_empty() and _pedir_vez():
		viu = true
		_comecar(g)

func acordar(_chama := true) -> void:
	viu = true
	_aviso = 9.0

func avisa_com_som() -> bool:
	return (boneco as Bicho).bravo > 0.5

class_name Fatuo
extends Criatura
## Imita um fogo distante: recua quando alguem chega, e leva a pessoa para cima de um grupo escondido.

var _recuos := 0

func _corpo() -> Boneco:
	return Chama.new(Color(dados.cores[0]))

func _aproximar(d: Vector3, longe: float) -> void:
	var dir := Vector3(d.x, 0, d.z).normalized()
	if _recuos < 4 and vida >= vida_max:
		if longe < 8.0:
			if boneco.gesto != "chamado":
				boneco.tocar("chamado")
				_recuos += 1
			_anda = -dir * dados.corrida
		return
	super(d, longe)

func _morrer() -> void:
	if not morta and is_inside_tree():          # morto, estoura em quem estiver perto
		for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
			if c != self and not c.morta and c.global_position.distance_to(global_position) < 4.0:
				c.vida -= Especies.golpe("comum", nivel)
				if c.vida <= 0.0:
					c._vida_acabou.call_deferred()
		if _jog and _jog.global_position.distance_to(global_position) < 4.0:
			_jog.receber({de = self, dano = Especies.golpe("comum", nivel) * 0.6, tipo = "fogo", forte = false})
	super()

func _golpeando(d: Vector3, longe: float) -> void:
	super(d, longe)
	if _bateu and estado == GOLPEIA and boneco.momento() > 0.95:
		_morrer()

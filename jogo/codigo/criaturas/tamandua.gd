class_name Tamandua
extends Criatura
## Nao ataca. A seis metros fica de pe com os bracos abertos; a tres, abraca.

var _de_pe := false

func _pensar(dt: float) -> void:
	if estado in [GOLPEIA, ABERTA, FOGE, APANHOU]:
		super(dt)
		return
	var d := _jog.global_position - global_position
	var longe := Vector2(d.x, d.z).length()
	if _jog.estado == Jogador.MORTO:
		return
	if longe < 6.0 or viu and longe < 9.0:
		_encarar(d)
		var g := _escolher_golpe(longe)
		if (longe < 3.0 or viu) and not g.is_empty() and _pedir_vez():
			_de_pe = false
			_comecar(g)
		elif not _de_pe and boneco.gesto != "em_pe":
			_de_pe = true
			boneco.ritmo = 1.0
			boneco.tocar("em_pe", true)
		elif viu and longe > 3.2 and not _de_pe:
			_anda = Vector3(d.x, 0, d.z).normalized() * dados.corrida
		return
	if _de_pe:
		_de_pe = false
		boneco.parar_gesto()
		viu = false
	if longe < 16.0:                          # vai embora devagar, sem pressa
		_rumo = atan2(d.x, d.z)
		_anda = Vector3(-d.x, 0, -d.z).normalized() * dados.passo
	elif _t > 5.0:
		_t = 0.0
		_rumo += _sorte.randf_range(-1.2, 1.2)
	elif _t < 2.4 and global_position.distance_to(casa) < 14.0:
		_anda = Vector3(-sin(_rumo), 0, -cos(_rumo)) * dados.passo * 0.6

func _golpeando(d: Vector3, longe: float) -> void:
	super(d, longe)
	if estado != GOLPEIA:
		_de_pe = false

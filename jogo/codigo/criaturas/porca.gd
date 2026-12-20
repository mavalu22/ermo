class_name Porca
extends Criatura
## Chefe. Cada leitao preso no chiqueiro tira 8% da vida dela; cada leitao morto a deixa 10% mais forte.

signal mudou_de_fase(f: int)

var fase := 1
var leitoes: Array[Leitao] = []
var presos := 0
var _ronco := 8.0

func nascer_leitoes(pai: Node, chiqueiro: Vector3, r: float, altura_em: Callable) -> void:
	for i in 7:
		var l := Especies.criar("leitao", 1) as Leitao
		var a := i * TAU / 7.0
		var p := global_position + Vector3(cos(a), 0, sin(a)) * _sorte.randf_range(6.0, 11.0)
		l.position = Vector3(p.x, altura_em.call(p.x, p.z) + 0.3, p.z)
		l.chiqueiro = chiqueiro
		l.raio_do_chiqueiro = r
		l.mae = self
		l.de_missao = true
		l.preso.connect(_um_preso)
		l.morreu_uma.connect(func(_c: Criatura) -> void: dano_mult += 0.10)
		pai.add_child(l)
		leitoes.append(l)

func _um_preso(_l: Leitao) -> void:
	presos += 1
	vida = maxf(1.0, vida - vida_max * 0.08)
	_piscar = 1.0
	if presos >= 7:
		_entrar_na_fase_2()

func _entrar_na_fase_2() -> void:
	if fase == 1:
		fase = 2
		mudou_de_fase.emit(2)

func _pedir_vez() -> bool:
	_na_vez[self] = INF
	return true

func _serve(g: Dictionary) -> bool:
	return g.get("fase", 1) <= fase and not (g.nome == "Atropelo" and presos >= 7)

func _tempo_passa(dt: float) -> void:
	if presos >= 7:
		_postura_espera = 1.0               # com os sete presos a postura nao volta
	if vida < vida_max * 0.5:
		_entrar_na_fase_2()
	super(dt)

func _aproximar(d: Vector3, longe: float) -> void:
	_ronco -= get_physics_process_delta_time()
	if _ronco <= 0.0 and presos < 7:
		_ronco = 16.0
		boneco.tocar("relinchar")
		for l in leitoes:
			if is_instance_valid(l) and not l.morta and not l.esta_preso:
				l.chamado = true
	super(d, longe)

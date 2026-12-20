extends SceneTree
## O jeito de cada criatura dos Campos, contra um jogador de verdade, e os dois chefes do comeco ao fim.

var falhas := 0
var feitos := 0
var arena: Node3D
var jog: Jogador
var levou: Array = []

func certo(nome: String, ok: bool, extra: Variant = "") -> void:
	feitos += 1
	if not ok:
		falhas += 1
		print("FALHA %s %s" % [nome, extra])

func _initialize() -> void:
	seed(5)
	Boneco.ossos = Dados.ler_json("res://gerado/figuras/ossos.json").ossos
	Boneco.material = ShaderMaterial.new()
	await process_frame
	for t: Callable in [_todas_nascem, _vulto, _fatuo, _guara, _queixada, _cascavel, _tamandua, _arranca, _bandoleiro, _fuga, _luz_barra, _chuva, _porca, _mula]:
		await t.call()
		if is_instance_valid(arena):
			arena.queue_free()
		Zonas.limpar()
		Criatura.mundo = null
		Criatura._na_vez.clear()
		await process_frame
	print("criaturas: %d verificacoes, %d falhas" % [feitos, falhas])
	if falhas == 0:
		print("PRONTO")
	quit(0 if falhas == 0 else 1)

func _nova(vida := 99999.0) -> void:
	if is_instance_valid(arena):
		arena.queue_free()
	Zonas.limpar()
	Criatura._na_vez.clear()
	arena = Node3D.new()
	root.add_child(arena)
	var chao := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	chao.add_child(c)
	arena.add_child(chao)
	jog = Jogador.new(Jogo.ficha_de_partida("vaqueiro"))
	jog.manda = false
	arena.add_child(jog)
	jog.ficha.vida = vida
	levou = []
	jog.recebeu.connect(func(r: String, d: float) -> void: levou.append([r, d]))

func _por(especie: String, z: float, x := 0.0, nivel := 1) -> Criatura:
	var c := Especies.criar(especie, nivel)
	c.position = Vector3(x, 0, z)
	arena.add_child(c)
	c._rumo = PI if z < 0 else 0.0
	return c

func _q(n: int) -> void:
	for i in n:
		jog.ficha.vida = maxf(jog.ficha.vida, 5000.0)
		await physics_frame

func _ate(cond: Callable, seg: float) -> bool:
	for i in int(seg * 60):
		if cond.call():
			return true
		jog.ficha.vida = maxf(jog.ficha.vida, 5000.0)
		await physics_frame
	return false

func _todas_nascem() -> void:
	_nova()
	for n: String in Especies.LISTA:
		var c := _por(n, -20.0)
		await _q(2)
		certo(n + " tem corpo", c.boneco != null)
		for g: Dictionary in Especies.LISTA[n].golpes:
			certo("%s: gesto de %s existe" % [n, g.nome], c.boneco.tem_gesto(g.gesto), g.gesto)
		if c.boneco is Bicho:
			certo(n + ": esqueleto próprio", (c.boneco as Bicho)._o.size() == c.boneco.esqueleto.get_bone_count(), c.boneco.esqueleto.get_bone_count())
		certo(n + " toca cair", c.boneco.tem_gesto("cair"))
		c.queue_free()
		await process_frame

func _vulto() -> void:
	_nova()
	var c := _por("vulto", -7.0)
	jog.ficha.oleo = 100.0
	c.acordar()
	var sorveu: bool = await _ate(func() -> bool: return jog.ficha.oleo < 95.0, 12.0)
	certo("Vulto suga o óleo", sorveu, jog.ficha.oleo)
	var o := jog.ficha.oleo
	c.receber({de = jog, tipo = "corte", golpe = "leve", familia = "facao", dano = 1.0, postura = 1.0})
	await _q(20)
	certo("um golpe corta o fio", absf(jog.ficha.oleo - o) < 0.2 and not c._fio.visible, o - jog.ficha.oleo)
	certo("2 medidas por segundo, 3 s", 100.0 - o <= 6.6, 100.0 - o)

func _fatuo() -> void:
	_nova()
	var c := _por("fatuo", -6.0)
	c.acordar()
	await _q(120)
	certo("Fogo-Fátuo recua", c.global_position.distance_to(jog.global_position) > 7.5, c.global_position.distance_to(jog.global_position))
	var b := _por("sem_nome", -20.0)
	b.global_position = c.global_position + Vector3(1.5, 0, 0)
	var v := b.vida
	c.receber({de = jog, tipo = "frio", dano = 999.0})
	await _q(5)
	certo("morto, estoura em quem está perto", b.vida < v, [v, b.vida])

func _guara() -> void:
	_nova()
	Criatura.mundo = Estado.new()
	Criatura.mundo.hora = 0.8
	var c := _por("guara", -10.0)
	jog._rumo = 0.0
	c.acordar()
	var atacou := [false]
	for i in 6 * 60:
		jog._olhar_para(c.global_position)
		atacou[0] = atacou[0] or c.estado == Criatura.GOLPEIA
		await physics_frame
	certo("Guará não ataca quem olha para ele", not atacou[0])
	certo("e ronda a uns dez metros", absf(c.global_position.distance_to(jog.global_position) - 10.0) < 3.5, c.global_position.distance_to(jog.global_position))
	var v := false
	for i in 14 * 60:
		jog._olhar_para(jog.global_position - (c.global_position - jog.global_position))
		v = v or levou.size() > 0
		await physics_frame
	certo("ataca quem dá as costas", v)
	_nova()
	Criatura.mundo = Estado.new()
	c = _por("guara", -8.0)
	await _q(60)
	certo("de dia, foge", c.estado == Criatura.FOGE or not is_instance_valid(c))

func _queixada() -> void:
	_nova()
	var c := _por("queixada", -9.0)
	await _q(60)
	certo("Queixada avisa antes", c.estado == Criatura.DESCONFIADA, c.estado)
	jog.comando.mover = Vector2(0, -1)
	await _q(130)
	jog.comando.mover = Vector2.ZERO
	certo("quem recua não é atacado", c.estado == Criatura.PARADA and levou.is_empty(), c.estado)
	_nova()
	c = _por("queixada", -8.0)
	c.acordar()
	var investiu: bool = await _ate(func() -> bool: return c.estado == Criatura.INVESTE, 8.0)
	certo("investe em linha", investiu)
	var bateu: bool = await _ate(func() -> bool: return levou.size() > 0, 3.0)
	certo("a Disparada acerta quem fica parado", bateu)

func _cascavel() -> void:
	_nova()
	var c := _por("cascavel", -8.0)
	await _q(120)
	certo("Cascavel não persegue", c.global_position.distance_to(Vector3(0, 0, -8)) < 0.5)
	jog.global_position = Vector3(0, 0, -5.6)
	await _q(60)
	certo("avisa com o chocalho antes", c.avisa_com_som() and levou.is_empty())
	var mordeu: bool = await _ate(func() -> bool: return jog.efeitos.tem("Envenenado"), 5.0)
	certo("o bote envenena", mordeu)

func _tamandua() -> void:
	_nova()
	var c := _por("tamandua", -12.0)
	await _q(180)
	certo("Tamanduá não ataca de longe", levou.is_empty())
	jog.global_position = c.global_position + Vector3(0, 0, 5.0)
	await _q(60)
	certo("fica de pé a 6 m", c.boneco.gesto == "em_pe", c.boneco.gesto)
	jog.global_position = c.global_position + Vector3(0, 0, 2.2)
	var abracou: bool = await _ate(func() -> bool: return levou.any(func(x: Array) -> bool: return x[0] == "acertou"), 8.0)
	certo("a 3 m, abraça", abracou)

func _arranca() -> void:
	_nova()
	var c := _por("arranca", -9.0, 0.0, 4)
	c.acordar()
	var calou: bool = await _ate(func() -> bool: return jog.efeitos.tem("Calado"), 14.0)
	certo("a Arrancada cala", calou)
	jog.conjurar("Clarão")
	certo("sem voz não há Clarão", jog.estado != Jogador.CONJURA)
	_nova()
	c = _por("arranca", -9.0, 0.0, 4)
	c.acordar()
	await _ate(func() -> bool: return c.estado == Criatura.INVESTE, 10.0)
	jog.global_position += Vector3(6, 0, 0)
	await _ate(func() -> bool: return c.estado != Criatura.INVESTE, 4.0)
	certo("errou, fica com a mão no chão por 2 s", c.efeitos.tem("Caido") and c.efeitos.ativos["Caido"].resta > 1.5)

func _bandoleiro() -> void:
	_nova()
	var c := _por("bandoleiro", -3.0)
	c.acordar()
	var guardou: bool = await _ate(func() -> bool: return c.bloqueando, 40.0)
	certo("Bandoleiro ergue a guarda", guardou)
	c.bloqueando = true
	c.estado = Criatura.PERSEGUE
	c.boneco.rotation.y = atan2(-(jog.global_position.x - c.global_position.x), -(jog.global_position.z - c.global_position.z))
	var r := c.receber({de = jog, tipo = "corte", golpe = "leve", familia = "facao", dano = 10.0, postura = 10.0})
	certo("golpe leve não passa pela guarda", r.dano == 0.0)
	r = c.receber({de = jog, tipo = "corte", golpe = "pesado", familia = "facao", dano = 1.0, postura = 22.0})
	certo("pesado passa", r.dano > 0.0)
	c.vida = c.vida_max * 0.25
	c.receber({de = jog, tipo = "corte", golpe = "leve", familia = "facao", dano = 0.1, postura = 0.0})
	certo("sozinho e ferido, rende-se", c.estado == Criatura.RENDIDA, c.estado)
	c.poupar()
	var foi := [false]
	c.foi_embora.connect(func(_c: Criatura) -> void: foi[0] = true)
	await _q(600)
	certo("poupado, vai embora", foi[0])

func _fuga() -> void:
	_nova()
	var c := _por("queixada", -3.0)
	c.acordar()
	var foi := [false]
	c.foi_embora.connect(func(_c: Criatura) -> void: foi[0] = true)
	c.receber({de = jog, tipo = "corte", golpe = "leve", familia = "facao", dano = c.vida_max * 0.75, postura = 0.0})
	certo("bicho comum foge com 30% de vida", c.estado == Criatura.FOGE)
	await _q(620)
	certo("e some de vista", foi[0])

func _luz_barra() -> void:
	_nova()
	var z := Zonas.por("pavio", Vector3.ZERO, 5.0, 999.0)
	z.abriga = true
	var c := _por("sem_nome", -9.0)
	c.acordar()
	await _q(600)
	certo("o pavio barra o Sem-Nome", c.global_position.length() > 4.2, c.global_position.length())
	certo("e ele não bate em quem está dentro", levou.is_empty())
	var q := _por("queixada", 9.0)
	q.acordar()
	await _q(420)
	certo("bicho não liga para a luz", levou.size() > 0)

func _porca() -> void:
	_nova()
	var p := _por("porca", -14.0, 0.0, 4) as Porca
	p.de_missao = true
	certo("vida da Porca: 1.792", absf(p.vida_max - 1792.0) < 1.0, p.vida_max)
	certo("golpe forte 58", absf(Especies.golpe("chefe", 4) - 57.6) < 0.1)
	var chiq := Vector3(12, 0, 0)
	p.nascer_leitoes(arena, chiq, 3.4, func(_x: float, _z: float) -> float: return 0.0)
	await _q(5)
	certo("sete leitões", p.leitoes.size() == 7)
	var l := p.leitoes[0]
	l.global_position = Vector3(6, 0, 0)
	jog.global_position = Vector3(2, 0, 0)
	var entrou: bool = await _ate(func() -> bool: return l.esta_preso, 8.0)
	certo("a luz toca o leitão para o chiqueiro", entrou, l.global_position)
	certo("cada um preso tira 8%", absf(p.vida - p.vida_max * 0.92) < 20.0, p.vida / p.vida_max)
	p.leitoes[1]._morrer()
	certo("leitão morto dá 10% de dano a ela", absf(p.dano_mult - 1.1) < 0.001)
	p.vida = p.vida_max * 0.4
	await _q(3)
	certo("fase 2 abaixo da metade", p.fase == 2)
	p.acordar()
	var bateu: bool = await _ate(func() -> bool: return levou.size() > 0, 25.0)
	certo("a Porca acerta quem fica parado", bateu)

func _mula() -> void:
	_nova()
	var u := _por("mula", -18.0, 0.0, 6) as Mula
	certo("vida da Mula: 4.736", absf(u.vida_max - 4736.0) < 1.0, u.vida_max)
	u.lampioes.append({onde = Vector3(10, 0, -18), aceso = true, gasto = false})
	var bateu := [false]
	u.bateu_no_lampiao.connect(func(_i: int) -> void: bateu[0] = true)
	u.acordar()
	var foi: bool = await _ate(func() -> bool: return bateu[0], 12.0)
	certo("corre para o lampião aceso", foi)
	certo("e fica Aberta", u.efeitos.tem("Aberto"))
	certo("cada lampião serve uma vez", u.lampioes[0].gasto and not u.lampioes[0].aceso)
	u.vida = u.vida_max * 0.6
	await _q(3)
	certo("fase 2 em 65%", u.fase == 2)
	u.vida = u.vida_max * 0.25
	await _q(3)
	certo("fase 3 em 30%", u.fase == 3)
	await _ate(func() -> bool: return not u.efeitos.tem("Aberto"), 4.0)
	var apanhou: bool = await _ate(func() -> bool: return levou.size() > 0, 20.0)
	certo("na fase 3 ela empina e acerta", apanhou)
	var parou := [false]
	u.parou.connect(func() -> void: parou[0] = true)
	u.receber({de = jog, tipo = "luz", dano = 99999.0})
	certo("no fim ela para, e não cai", parou[0] and not u.morta and u.estado == Criatura.CENA)
	certo("parada, não leva dano", u.receber({de = jog, tipo = "luz", dano = 99999.0}).dano == 0.0)
	u.levantar()
	var antes := jog.ficha.vida
	u._golpe = u.dados.golpes[2]
	jog.efeitos.limpar()
	u._bater()
	certo("o Relincho assombra e não fere", jog.efeitos.tem("Assombrado") and jog.ficha.vida == antes)
	certo("sem o nome, levanta com 30%", absf(u.vida / u.vida_max - 0.30) < 0.001 and u.estado == Criatura.PERSEGUE)

## De costas, o bicho so ouve: corrida a 12 m no seco ele percebe, na chuva nao.
func _chuva() -> void:
	_nova()
	var c := _por("guara", -12.0)
	await _q(2)
	c.viu = false
	c._rumo = 0.0
	jog.velocity = Vector3(0, 0, 6)
	Acoes.fogo_na_chuva = 1.0
	certo("no seco ouve a corrida a 12 m", c._percebe(12.0, Vector3(0, 0, 12)))
	Acoes.fogo_na_chuva = 0.75
	certo("na chuva nao ouve a 12 m", not c._percebe(12.0, Vector3(0, 0, 12)))
	certo("na chuva ainda ouve a 8 m", c._percebe(8.0, Vector3(0, 0, 8)))
	Acoes.fogo_na_chuva = 1.0

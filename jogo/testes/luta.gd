extends SceneTree
## Joga lutas de verdade, sem janela, com o mesmo jogador e as mesmas criaturas do jogo.

var falhas := 0
var feitos := 0
var arena: Node3D
var jog: Jogador

func certo(nome: String, ok: bool, extra := "") -> void:
	feitos += 1
	if not ok:
		falhas += 1
		print("FALHA %s %s" % [nome, extra])

func _initialize() -> void:
	seed(7)
	Boneco.ossos = Dados.ler_json("res://gerado/figuras/ossos.json").ossos
	Boneco.material = ShaderMaterial.new()
	await process_frame
	for t: Callable in [_golpe_leve, _combo, _pesado_abre, _carregado, _esquiva, _aparo, _bloqueio, _agarrao, _fora_do_arco, _cabaca, _mira, _vez_de_atacar, _luta_inteira, _morrer]:
		await t.call()
		arena.queue_free()
		Criatura._na_vez.clear()
		await process_frame
	print("luta: %d verificacoes, %d falhas" % [feitos, falhas])
	if falhas == 0:
		print("PRONTO")
	quit(0 if falhas == 0 else 1)

func _montar(familia := "facao", classe := "vaqueiro") -> void:
	arena = Node3D.new()
	root.add_child(arena)
	var chao := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	chao.add_child(c)
	arena.add_child(chao)
	var f := Ficha.nova(classe)
	f.armas.assign([{mao = {familia = familia, nivel = 1}}])
	for p: String in Ficha.PARTES:
		f.armadura[p] = {categoria = "media", nivel = 1}
	jog = Jogador.new(f)
	jog.manda = false
	arena.add_child(jog)

func _por(z: float, x := 0.0, especie := "sem_nome", quieta := true) -> Criatura:
	var c := Criatura.new(especie, 1)
	c.position = Vector3(x, 0, z)
	arena.add_child(c)
	c.set_physics_process(not quieta)
	return c

func _quadros(n: int) -> void:
	for i in n:
		await physics_frame

func _ate(cond: Callable, seg: float) -> bool:
	for i in int(seg * 60):
		if cond.call():
			return true
		await physics_frame
	return false

func _golpe_leve() -> void:
	_montar()
	var c := _por(-1.6)
	await _quadros(5)
	var antes := jog.ficha.folego
	jog.comando.pedir("leve")
	certo("golpe leve acerta", await _ate(func() -> bool: return c.vida < c.vida_max, 1.5))
	var d := c.vida_max - c.vida
	var base := jog.ficha.dano(1.0)
	certo("dano do leve", absf(d - base) < 0.1 or absf(d - base * 1.5) < 0.1, "deu %.1f, base %.1f" % [d, base])
	certo("gastou folego do facao", absf(antes - jog.ficha.folego - 12.0) < 0.1, "%.1f" % (antes - jog.ficha.folego))
	certo("so um acerto por golpe", c.postura > 25.0, "postura %.0f" % c.postura)

func _combo() -> void:
	_montar()
	var c := _por(-1.6)
	c.vida = 9999.0
	c.vida_max = 9999.0
	c.postura = 9999.0
	await _quadros(5)
	var acertos := [0]
	jog.acertou.connect(func(_a: Node3D, _d: float, _c: bool) -> void: acertos[0] += 1)
	jog.ficha.atributos.fibra = 30
	jog.ficha.folego = 180.0
	for i in 4 * 60:
		jog.comando.pedir("leve")
		await physics_frame
	certo("ritmo do facao perto de 1,5 por segundo", absf(acertos[0] / 4.0 - 1.5) < 0.3, "%.2f" % (acertos[0] / 4.0))

func _pesado_abre() -> void:
	_montar()
	var c := _por(-1.6)
	c.vida = 9999.0
	await _quadros(5)
	for i in 2:
		jog.comando.pedir("pesado")
		await _quadros(85)
	certo("dois pesados abrem um comum (22 + 22 de 40)", c.efeitos.tem("Aberto") or c.estado == Criatura.ABERTA, "postura %.0f" % c.postura)
	var v := c.vida
	jog.comando.pedir("leve")
	await _quadros(45)
	certo("o golpe que aproveita a abertura nao abre outra", not c.efeitos.tem("Aberto") and c.postura > 30.0, "postura %.0f" % c.postura)
	certo("golpe em alvo aberto vale 2,5", absf((v - c.vida) - jog.ficha.dano(1.0) * 2.5) < 1.0, "%.1f" % (v - c.vida))

func _carregado() -> void:
	_montar()
	var c := _por(-1.6)
	c.vida = 9999.0
	await _quadros(5)
	jog.comando.pesado_segura = true
	jog.comando.pedir("pesado")
	await _quadros(75)
	var ainda := c.vida == 9999.0
	jog.comando.pesado_segura = false
	await _quadros(50)
	var d := 9999.0 - c.vida
	certo("segurar atrasa o golpe", ainda)
	certo("carregado vale 2,5", absf(d - jog.ficha.dano(2.5)) < 1.0 or absf(d - jog.ficha.dano(2.5) * 1.5) < 1.0, "%.1f de %.1f" % [d, jog.ficha.dano(2.5)])

func _ataque(c: Criatura, i := 0) -> Dictionary:
	return {de = c, dano = c.dano_do_golpe(c.dados.golpes[i]), tipo = c.dados.golpes[i].tipo, forte = c.dados.golpes[i].forte, agarrao = c.dados.golpes[i].get("agarrao", false)}

func _esquiva() -> void:
	_montar()
	var c := _por(-1.5)
	await _quadros(5)
	var p := jog.global_position
	jog.comando.mover = Vector2(1, 0)
	jog.comando.pedir("esquivar")
	await _quadros(4)
	certo("esquiva por um triz", jog.receber(_ataque(c)) == "triz")
	await _quadros(12)
	certo("ainda sem dano aos 0,27 s", jog.receber(_ataque(c)) == "esquivou")
	await _quadros(10)
	certo("depois de 0,35 s apanha", jog.receber(_ataque(c)) == "acertou")
	await _quadros(60)
	var parado := jog.global_position
	jog.comando.mover = Vector2.ZERO
	jog.comando.pedir("esquivar")
	await _quadros(30)
	var atras := Vector3(sin(jog._rumo), 0, cos(jog._rumo))
	certo("esquiva parado recua", (jog.global_position - parado).dot(atras) > 1.0, "%.1f m" % (jog.global_position - parado).dot(atras))
	certo("a esquiva anda", jog.global_position.distance_to(p) > 1.8, "%.1f m" % jog.global_position.distance_to(p))

func _aparo() -> void:
	_montar()
	var c := _por(-1.5)
	await _quadros(5)
	var folego := jog.ficha.folego
	jog.comando.bloquear = true
	await _quadros(5)
	certo("aparar nos primeiros 0,2 s", jog.receber(_ataque(c)) == "aparou")
	certo("aparar nao gasta folego", jog.ficha.folego == folego)
	certo("aparar tira 30 de postura", absf(c.postura - 10.0) < 0.5, "%.0f" % c.postura)
	await _quadros(40)
	certo("segurar a guarda nao renova o aparo", jog.receber(_ataque(c)) == "bloqueou")
	for i in 6:
		jog.comando.bloquear = i % 2 == 0
		await _quadros(6)
	jog.comando.bloquear = true
	await _quadros(4)
	certo("piscar a guarda nao renova o aparo", jog.receber(_ataque(c)) == "bloqueou")

func _bloqueio() -> void:
	_montar()
	var c := _por(-1.5)
	await _quadros(5)
	jog.comando.bloquear = true
	await _quadros(20)
	var f := jog.ficha.folego
	var v := jog.ficha.vida
	certo("bloquear", jog.receber(_ataque(c)) == "bloqueou")
	var esperado := c.dano_do_golpe(c.dados.golpes[0]) * (1.0 - jog.ficha.estabilidade())
	certo("folego do bloqueio", absf(f - jog.ficha.folego - esperado) < 0.1, "%.1f de %.1f" % [f - jog.ficha.folego, esperado])
	certo("bloqueio nao tira vida", jog.ficha.vida == v)
	jog.ficha.folego = 1.0
	certo("sem folego a guarda quebra", jog.receber(_ataque(c)) == "quebrou")
	certo("e fica aberto", jog.estado == Jogador.ABERTO)
	await _quadros(100)
	certo("por 1,5 s", jog.estado == Jogador.LIVRE)

func _agarrao() -> void:
	_montar()
	var c := _por(-1.5)
	await _quadros(5)
	jog.comando.bloquear = true
	await _quadros(20)
	certo("agarrao nao se bloqueia", jog.receber(_ataque(c, 1)) == "acertou")
	certo("dano de Breu enche o esquecimento", jog.ficha.esquecimento > 0.0)

func _fora_do_arco() -> void:
	_montar()
	var atras := _por(1.6)
	var longe := _por(-5.0)
	jog.camera = null
	await _quadros(5)
	jog.boneco.rotation.y = 0.0
	jog._golpe = {tipo = "leve", familia = "facao", gesto = "corte1", alcance = 1.8, arco = 120.0, gasto = false}
	jog._varrer()
	certo("nao acerta quem esta atras", atras.vida == atras.vida_max)
	certo("nao acerta quem esta longe", longe.vida == longe.vida_max)

func _cabaca() -> void:
	_montar()
	await _quadros(5)
	jog.ficha.vida = 20.0
	jog.comando.pedir("cabaca")
	await _quadros(120)
	certo("um gole cura 40%", absf(jog.ficha.vida - 20.0 - jog.ficha.vida_max() * 0.4) < 3.0, "%.1f" % (jog.ficha.vida - 20.0))
	certo("gasta um gole", jog.ficha.goles == 2, str(jog.ficha.goles))

func _mira() -> void:
	_montar("lanca")
	var c := _por(-6.0, 3.0)
	await _quadros(5)
	jog.comando.pedir("travar")
	await _quadros(40)
	certo("trava no alvo", jog.alvo == c)
	var d := c.global_position - jog.global_position
	certo("olha para o alvo", absf(angle_difference(jog.boneco.rotation.y, atan2(-d.x, -d.z))) < 0.1)

func _vez_de_atacar() -> void:
	_montar()
	jog.ficha.vida = 99999.0
	var l: Array[Criatura] = []
	for i in 5:
		l.append(_por(-3.0 * cos(i * 1.2), 3.0 * sin(i * 1.2), "sem_nome", false))
	var maior := 0
	var bateram := [0]
	jog.recebeu.connect(func(_r: String, _d: float) -> void: bateram[0] += 1)
	for i in 12 * 60:
		await physics_frame
		maior = maxi(maior, l.filter(func(c: Criatura) -> bool: return c.estado == Criatura.GOLPEIA).size())
	certo("no maximo dois atacam juntos", maior <= 2 and maior >= 1, str(maior))
	certo("eles atacam mesmo", bateram[0] >= 3, str(bateram[0]))

## Um jogador simples: anda ate o alvo, bate, e esquiva quando ve o aviso.
func _luta_inteira() -> void:
	for fam in ["facao", "lanca", "faca", "vara"]:
		if fam != "facao":
			arena.queue_free()
			Criatura._na_vez.clear()
			await process_frame
		_montar(fam)
		for i in 3:
			_por(-7.0 - i, -2.0 + i * 2.0, "sem_nome", false)
		var t := 0.0
		while t < 90.0 and jog.estado != Jogador.MORTO:
			var vivas := get_nodes_in_group("criaturas").filter(func(c: Criatura) -> bool: return not c.morta)
			if vivas.is_empty():
				break
			var c: Criatura = vivas[0]
			for o: Criatura in vivas:
				if o.global_position.distance_to(jog.global_position) < c.global_position.distance_to(jog.global_position):
					c = o
			var d := c.global_position - jog.global_position
			var perto := Vector2(d.x, d.z).length()
			jog.comando.mover = Vector2(d.x, -d.z).normalized() if perto > Armas.FAMILIAS[fam].alcance * 0.8 else Vector2.ZERO
			var perigo := vivas.any(func(o: Criatura) -> bool: return o.avisando() and o.boneco.momento() > 0.45 and o.global_position.distance_to(jog.global_position) < 2.6)
			if perigo and jog.ficha.folego > 25.0:
				jog.comando.mover = Vector2(d.z, d.x).normalized()
				jog.comando.pedir("esquivar")
			elif perto < Armas.FAMILIAS[fam].alcance + 0.3 and jog.ficha.folego > 15.0:
				jog.comando.pedir("leve")
			if jog.ficha.vida < 45.0 and jog.ficha.goles > 0:
				jog.comando.pedir("cabaca")
			await physics_frame
			t += 1.0 / 60.0
		var venceu := jog.estado != Jogador.MORTO and t < 90.0
		certo("vence tres Sem-Nome com " + fam, venceu, "vida %.0f em %.0f s" % [jog.ficha.vida, t])
		print("  %s: %.0f s, sobrou %.0f de %.0f de vida e %d goles" % [fam, t, jog.ficha.vida, jog.ficha.vida_max(), jog.ficha.goles])

func _morrer() -> void:
	_montar()
	var c := _por(-1.5)
	await _quadros(5)
	var avisou := [false]
	jog.morreu.connect(func() -> void: avisou[0] = true)
	for i in 30:
		jog.receber(_ataque(c, 1))
	certo("morre e avisa", avisou[0] and jog.estado == Jogador.MORTO)
	certo("morto nao apanha", jog.receber(_ataque(c)) == "nada")
	jog.renascer(Vector3(3, 0, 3))
	await _quadros(5)
	certo("renasce inteiro", jog.estado == Jogador.LIVRE and jog.ficha.vida == jog.ficha.vida_max())

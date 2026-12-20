class_name RoteiroDeJogo
extends Node
## Joga sozinho o comeco e fotografa: praca, estrada no Breu, luta, Lume aceso. Uso: --roteiro_jogo=pasta

var jogo: Jogo
var pasta := ""

func comecar(j: Jogo, p: String) -> void:
	jogo = j
	pasta = p
	jogo.jog.manda = false
	await _quadros(30)
	await _foto("1-praca")
	jogo.jog.comando.mover = Vector2(0, 1)
	jogo.jog.comando.correr = true
	await _quadros(90)
	await _foto("2-correndo")
	jogo.jog.comando.mover = Vector2.ZERO
	jogo.jog.comando.correr = false
	var l := _lume_de_teste()
	var d := Vector2(l.onde.x, l.onde.z)
	jogo.estado.hora = 0.25
	jogo.por_em(d.x + 26.0, d.y + 18.0, atan2(26.0, 18.0))
	await _quadros(220)
	await _foto("3-breu-de-dia")
	jogo.jog.comando.pedir("travar")
	await _quadros(50)
	await _foto("4-mira")
	await _lutar(60.0)
	await _foto("6-depois-da-luta")
	jogo.estado.hora = 0.80
	jogo.por_em(l.onde.x + 3.0, l.onde.z + 3.0, atan2(3.0, 3.0))
	jogo.camera.altura = 0.12
	await _quadros(200)
	await _foto("7-lume-apagado-noite")
	jogo.jog.comando.pedir("interagir")
	await _quadros(90)
	await _foto("8-lume-aceso")
	print("lumes acesos: %d, fagulhas: %d, nivel %d, xp %d, grau %d" % [jogo.estado.lumes.size(), jogo.jog.ficha.fagulhas, jogo.jog.ficha.nivel, jogo.jog.ficha.xp, jogo.breu.grau])
	print("PRONTO" if jogo.estado.lumes.size() == 1 and jogo.breu.grau == 0 else "FALHA: o Lume nao acendeu")
	get_tree().quit()

## Mede o jogo inteiro em tempo real: cidade, estrada no Breu e luta com seis. Uso: --medir_jogo=saida.json
func medir(j: Jogo, saida: String) -> void:
	jogo = j
	var jog := jogo.jog
	jog.manda = false
	var r := []
	var c := Dados.povoado("Candelária")
	jog.comando.mover = Vector2(0, 1)
	jog.comando.correr = true
	r.append(await _cronometrar("Correndo em Candelaria", 12.0, func(t: float) -> void: jogo.camera.giro += 0.35 / 60.0 if t > 2.0 else 0.0))
	var e: Array = []
	for x: Dictionary in Dados.mundo.estradas:
		if x.n == "Estrada do Barro" and x.p.size() > e.size():
			e = x.p
	var i := e.size() / 2
	jogo.estado.hora = 0.25
	jogo.por_em(e[i][0], e[i][1], atan2(-(e[i + 2][0] - e[i][0]), -(e[i + 2][1] - e[i][1])))
	r.append(await _cronometrar("Correndo na estrada, no Breu", 12.0, func(_t: float) -> void: pass))
	jog.comando.mover = Vector2.ZERO
	jog.comando.correr = false
	jogo._limpar_criaturas()
	jogo.nascer("sem_nome", jog.global_position, 6, 5.0)
	Jogador.dano_da_vida = 0.0
	r.append(await _cronometrar("Luta com seis, no Breu", 12.0, func(_t: float) -> void: if jog.ficha.folego > 30.0: jog.comando.pedir("leve")))
	jogo.chover(99.0)
	r.append(await _cronometrar("A mesma luta, na chuva", 12.0, func(_t: float) -> void: if jog.ficha.folego > 30.0: jog.comando.pedir("leve")))
	var f := FileAccess.open(saida, FileAccess.WRITE)
	f.store_string(JSON.stringify(r))
	f.close()
	get_tree().quit()

func _cronometrar(nome: String, seg: float, cada: Callable) -> Dictionary:
	await _quadros(120)
	var de := jogo.jog.global_position
	var tempos := PackedFloat32Array()
	var andado := 0.0
	var t0 := Time.get_ticks_usec()
	var antes := t0
	while antes - t0 < seg * 1e6:
		await get_tree().process_frame
		var agora := Time.get_ticks_usec()
		tempos.append((agora - antes) / 1000.0)
		antes = agora
		cada.call((agora - t0) / 1e6)
		andado += jogo.jog.global_position.distance_to(de)
		de = jogo.jog.global_position
	tempos.sort()
	var n := tempos.size()
	var lentos := 0
	for v in tempos:
		lentos += int(v > 16.7)
	return {nome = nome, quadros = n, mediana = tempos[n / 2], p99 = tempos[int(n * .99)], pior = tempos[n - 1], lentos = 100.0 * lentos / n, andado = andado, criaturas = get_tree().get_nodes_in_group("criaturas").size(), golpes = jogo.jog.ficha.pratica.values().reduce(func(a: int, b: int) -> int: return a + b, 0)}

func _lume_de_teste() -> Fogos.Fogo:
	var c := Dados.povoado("Candelária")
	var melhor: Fogos.Fogo = null
	for f in jogo.fogos.lista:
		if f.tipo == "lume_menor" and f.regiao == 0 and (melhor == null or f.onde.distance_to(Vector3(c.x, f.onde.y, c.z)) < melhor.onde.distance_to(Vector3(c.x, melhor.onde.y, c.z))):
			melhor = f
	return melhor

func _lutar(seg: float) -> void:
	var jog := jogo.jog
	var t := 0.0
	var fotos := 0
	while t < seg and jog.estado != Jogador.MORTO:
		var vivas := get_tree().get_nodes_in_group("criaturas").filter(func(c: Criatura) -> bool: return not c.morta and c.global_position.distance_to(jog.global_position) < 40.0)
		if vivas.is_empty():
			break
		vivas.sort_custom(func(a: Criatura, b: Criatura) -> bool: return a.global_position.distance_to(jog.global_position) < b.global_position.distance_to(jog.global_position))
		var c: Criatura = vivas[0]
		jog.travar(c)
		var d := c.global_position - jog.global_position
		var alc: float = Armas.FAMILIAS[jog.ficha.arma().familia].alcance
		var perto := Vector2(d.x, d.z).length()
		jog.comando.mover = Vector2(0, 1) if perto > alc * .8 else Vector2.ZERO
		if vivas.any(func(o: Criatura) -> bool: return o.avisando() and o.boneco.momento() > .45 and o.global_position.distance_to(jog.global_position) < 2.6) and jog.ficha.folego > 25.0:
			jog.comando.mover = Vector2(1, 0)
			jog.comando.pedir("esquivar")
		elif perto < alc + .2 and jog.ficha.folego > 15.0:
			jog.comando.pedir("leve")
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if jog.estado == Jogador.GOLPE and jog.boneco.momento() > .46 and perto < 3.0 and fotos < 1:
			fotos += 1
			await _foto("5-golpe")
	jog.comando.mover = Vector2.ZERO
	jog.travar(null)
	print("luta de %.0f s, vida %.0f de %.0f, oleo %.0f" % [t, jog.ficha.vida, jog.ficha.vida_max(), jog.ficha.oleo])

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [pasta, nome], .9)
	print("foto ", nome)

extends SceneTree
## Mede as lutas dos Campos com um jogador automatico simples, sem ajuda nenhuma. Nao julga gosto: mostra tempo, dano e mortes.

const LUTAS := [["3 Sem-Nome", ["sem_nome", "sem_nome", "sem_nome"], 2, 2], ["3 Sem-Nome e Vulto", ["sem_nome", "sem_nome", "sem_nome", "vulto"], 3, 3], ["4 Queixadas", ["queixada", "queixada", "queixada", "queixada"], 3, 3], ["3 Bandoleiros", ["bandoleiro", "bandoleiro", "bandoleiro"], 3, 3], ["Arranca-Línguas", ["arranca"], 4, 5], ["Porca, 4 presos", ["porca"], 4, 5], ["Mula", ["mula"], 6, 6]]
const VEZES := 6
var arena: Node3D
var jog: Jogador
var parou := false
var contas := {}                           ## golpe e resultado -> quantas vezes

## Com argumentos depois de --, so as lutas cujo nome comeca assim.
func _initialize() -> void:
	var so := OS.get_cmdline_user_args()
	Boneco.ossos = Dados.ler_json("res://gerado/figuras/ossos.json").ossos
	Boneco.material = ShaderMaterial.new()
	await process_frame
	var ruins := 0
	print("%-20s %-10s %8s %8s %8s %6s" % ["luta", "classe", "tempo s", "dano %", "goles", "mortes"])
	for l: Array in LUTAS:
		if not so.is_empty() and not so.has(l[0].get_slice(" ", 0)):
			continue
		for classe: String in ["vaqueiro", "mateiro", "acendedor"]:
			var s := [0.0, 0.0, 0.0, 0]
			contas = {}
			for k in VEZES:
				seed(100 + k)
				var r: Array = await _luta(l, classe)
				s[0] += r[0] / VEZES
				s[1] += r[1] / VEZES
				s[2] += r[2] / float(VEZES)
				s[3] += r[3]
			print("%-20s %-10s %8.0f %8.0f %8.1f %4d/%d" % [l[0], classe, s[0], s[1], s[2], s[3], VEZES])
			if not so.is_empty():
				print("      ", contas)
			if s[0] >= 400.0:
				ruins += 1
				print("FALHA luta sem fim: " + l[0] + " com " + classe)
	print("equilibrio: %d lutas, %d sem fim" % [LUTAS.size() * 3 * VEZES, ruins])
	if ruins == 0:
		print("PRONTO")
	quit(0 if ruins == 0 else 1)

func _ficha(classe: String, nivel: int) -> Ficha:
	var f := Jogo.ficha_de_partida(classe)
	while f.nivel < nivel:
		f.ganhar_xp(Ficha.custo_do_nivel(f.nivel))
	var par: Array = Ficha.CLASSES[classe].atributos
	for i in 99:
		if not f.por_ponto("vigor" if i % 3 == 2 else par[i % 2]):
			break
	for h: String in Habilidades.do_tronco(classe):
		while Habilidades.aprender(f, h) and Habilidades.grau(f, h) < 1:
			pass
	f.armas[0].mao.melhoria = clampi(nivel - 1, 0, 4)
	if nivel >= 4:
		for p: String in Ficha.PARTES:
			f.armadura[p] = Tabelas.parte_de_armadura("Terno de Couro Campeiro" if classe == "vaqueiro" else "Lida de Roça", 1)
	f.melhorias.goles = 1 if nivel >= 3 else 0
	f.encher()
	return f

func _luta(l: Array, classe: String) -> Array:
	if is_instance_valid(arena):
		arena.queue_free()
		await process_frame
	Zonas.limpar()
	Criatura._na_vez.clear()
	parou = false
	arena = Node3D.new()
	root.add_child(arena)
	var chao := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	chao.add_child(c)
	arena.add_child(chao)
	var f := _ficha(classe, l[3])
	jog = Jogador.new(f, Jogo.mochila_de_partida(f))
	jog.mochila.por("Flecha de Caça", 60)
	jog.manda = false
	jog.na_luz = false
	arena.add_child(jog)
	var grupo := []
	for i in l[1].size():
		var b := Especies.criar(l[1][i], l[2])
		b.position = Vector3(-4.0 + i * 2.6, 0.1, -11.0 - i)
		b.de_missao = l[1].size() == 1
		b.corda = 999.0
		arena.add_child(b)
		grupo.append(b)
	for b: Criatura in grupo:
		b.grupo = grupo
		b.acordar()
		if b is Porca:
			b.presos = 4
			b.vida -= b.vida_max * 0.32
		if b is Mula:
			for i in 3:
				b.lampioes.append({onde = Vector3(cos(i * 2.1) * 15.0, 0, sin(i * 2.1) * 15.0), aceso = true, gasto = false})
			b.parou.connect(func() -> void: parou = true)
	var dano := [0.0]
	jog.recebeu.connect(func(r: String, d: float) -> void:
		dano[0] += d
		var quem := ""
		for b: Variant in grupo:
			if is_instance_valid(b) and b._golpe.has("nome") and b._bateu:
				quem = b._golpe.nome
		var k := "%s: %s" % [quem, r]
		contas[k] = contas.get(k, 0) + 1)
	var goles := f.goles
	var t := 0.0
	while t < 420.0 and jog.estado != Jogador.MORTO and not parou:
		var vivas := get_nodes_in_group("criaturas").filter(func(x: Criatura) -> bool: return not x.morta and x.estado not in [Criatura.RENDIDA, Criatura.FOGE])
		if vivas.is_empty():
			break
		for b: Criatura in vivas:
			b.na_candeia = b.global_position.distance_to(jog.global_position) < 9.0
		_joga(vivas, classe)
		await physics_frame
		t += 1.0 / 60.0
	if jog.estado == Jogador.MORTO:
		var resta := 0.0
		for b: Variant in grupo:
			if is_instance_valid(b) and not b.morta:
				resta += 100.0 * b.vida / b.vida_max / grupo.size()
		contas["caiu com o inimigo em"] = contas.get("caiu com o inimigo em", []) + ["%d%%" % resta]
	return [t, 100.0 * dano[0] / f.vida_max(), goles - f.goles, int(jog.estado == Jogador.MORTO)]

## Nao e um bom jogador: reage tarde a um em cada quatro avisos.
func _joga(vivas: Array, classe: String) -> void:
	var f := jog.ficha
	vivas.sort_custom(func(a: Criatura, b: Criatura) -> bool: return a.global_position.distance_to(jog.global_position) < b.global_position.distance_to(jog.global_position))
	var c: Criatura = vivas[0]
	jog.travar(c)
	var d := c.global_position - jog.global_position
	var perto := Vector2(d.x, d.z).length() - c.raio
	var dir := Vector2(d.x, -d.z).normalized()
	var longe: bool = f.arma().familia == "arco"
	var alc: float = 14.0 if longe else Armas.FAMILIAS[f.arma().familia].alcance * 0.85
	jog.comando.correr = false
	jog.comando.mover = dir if perto > alc else -dir if longe and perto < 4.0 else Vector2.ZERO
	var perigo := vivas.any(func(o: Criatura) -> bool: return (o.avisando() and o.aviso_em() > 0.80 and o.global_position.distance_to(jog.global_position) < 3.4 + o.raio) or (o.estado == Criatura.INVESTE and o.global_position.distance_to(jog.global_position) < 4.5))
	if perigo and f.folego > 22.0 and Engine.get_physics_frames() / 45 % 4 != 0:
		jog.comando.mover = Vector2(dir.y, -dir.x)
		jog.comando.pedir("esquivar")
	elif Zonas.de("rastro").any(func(z: Zonas.Zona) -> bool: return z.dentro(jog.global_position, 0.6)):
		jog.comando.mover = Vector2(dir.y, -dir.x)
	elif f.vida < f.vida_max() * 0.42 and f.goles > 0:
		jog.comando.mover = -dir
		jog.comando.correr = true
		if perto > 4.0 or c.efeitos.tem("Aberto") or c.efeitos.tem("Caido"):
			jog.comando.correr = false
			jog.comando.pedir("cabaca")
	elif classe == "vaqueiro" and not jog.acoes.recargas.has("Laço") and perto < 10.0 and perto > 2.0:
		jog.comando.pedir("classe")
	elif classe == "acendedor" and f.brasa > 14.0 and perto < 20.0 and perto > 2.6:
		jog.comando.pedir("acao2")
	elif vivas.any(func(o: Criatura) -> bool: return o.avisando() and o.aviso_em() > 0.40 and o.global_position.distance_to(jog.global_position) < 3.4 + o.raio) and Engine.get_physics_frames() / 45 % 4 != 0:
		pass                                # viu o aviso: para de bater e espera para esquivar
	elif perto < alc + 0.3 and f.folego > 34.0:    # guarda folego para uma esquiva
		var parada := c.efeitos.tem("Aberto") or c.efeitos.tem("Caido")
		jog.comando.pesado_segura = false
		jog.comando.pedir("pesado" if parada and not longe else "leve")

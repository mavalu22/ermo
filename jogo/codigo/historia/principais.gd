class_name Principais
extends Caderno
## As oito missoes principais dos Campos do Lume Velho, da cripta ao dia seguinte (design/6-historia.md, secoes 2 e 5).

const CAPELINHA := 148                      ## indice do Lume menor da primeira legua
const GRANDE := 0                           ## o Lume Velho
const RUINA_DA_CANGALHA := 10
const LISTA := {
	"batismo": {nome = "Sem Nome de Batismo", tipo = "principal", fim = "Uma noviça abriu a porta da matriz e quis saber o seu nome.", passos = {
		1: "Olhe os nichos da parede e pegue o que for seu.", 2: "Suba a escada da cripta.", 3: "Alguém está parado diante da porta.", 4: "Abra a porta da matriz."}},
	"legua": {nome = "Primeira Légua", tipo = "principal", fim = "O primeiro Lume menor está aceso, e o povo já tem um nome para você.", passos = {
		1: "Fale com o Irmão Anselmo, à porta da matriz.", 2: "Passe no mercado: Ambrósio tem óleo, Lica tem comida.", 3: "Siga a Estrada Real com Belinha até o Lume da capelinha.", 4: "Vença quem ronda o Lume e acenda-o.", 5: "Volte a Candelária e conte a Anselmo."}},
	"linha": {nome = "Linha em Branco", tipo = "principal", fim = "Alguém levava fogo de Lume em Lume, no lombo de burro. O livro de fretes tinha o nome, e a tinta sumiu.", passos = {
		1: "Pergunte a Quina Barreto, no rancho dos Tropeiros, quem cuidava do Lume Velho.", 2: "Use Revelar junto do livro de fretes de Quina.", 3: "Procure a marca nos ranchos de Pouso do Tropeiro. Use Revelar."}},
	"cangalha": {nome = "Cangalha Vazia", tipo = "principal", fim = "A cangalha tem sete suportes de candeia e uma marca a ferro: LEME.", passos = {
		1: "Nhô Quim Rezende, na praça, viu a Mula passar. Pergunte por onde.", 2: "De noite, esconda-se à beira da estrada de Curral Velho e abafe a candeia (segure C).", 3: "Siga o rastro de casco queimado."}},
	"leitoes": {nome = "Sete Leitões", tipo = "principal", fim = "A Porca dormia em cima de um cincerro de madrinha de tropa.", passos = {
		1: "Dita Carmo, na praça, sabe da Porca que ronda Arraial do Pequi.", 2: "De noite, vá ao curral de pedra perto de Arraial do Pequi.", 3: "Toque os sete leitões para o chiqueiro com a luz da candeia e vença a Porca.", 4: "Veja o que a Porca guardava."}},
	"moda": {nome = "Moda da Madrinha", tipo = "principal", fim = "No terceiro verso a letra voltou: Inácia.", passos = {
		1: "Leve o cincerro a Mestre Bené, na praça.", 2: "Ouça a moda até o fim."}},
	"galope": {nome = "Galope", tipo = "principal", fim = "Inácia Leme entrou no fogo, e o Lume Velho acendeu.", passos = {
		1: "Vá à encruzilhada ao pé do Lume Velho.", 2: "Vença a Mula sem Cabeça. Ela corre para a luz mais forte.", 3: "Diga o nome dela.", 4: "Veja o Lume arder."}},
	"dia": {nome = "Dia Seguinte", tipo = "principal", fim = "Ninguém se lembra de Inácia Leme. Só você.", passos = {
		1: "Descanse até amanhecer num fogo de Candelária.", 2: "Procure, na cidade em festa, quem se lembre de Inácia.", 3: "Volte ao marco da estrada, ao pé do Lume Velho."}},
}
const PERGUNTADOS := ["Quina Barreto", "Mestre Bené", "Nhô Quim Rezende", "Belinha Souto"]

var _interior: Interior
var _sem_nome: Criatura
var _mula: Mula
var _porca: Porca
var _curral := Vector3.INF
var _chiqueiro := Vector3.INF
var _lampioes: Array[Node3D] = []

func lista() -> Dictionary:
	return LISTA

func lume() -> Fogos.Fogo:
	for f in jogo().fogos.lista:
		if f.tipo == "lume_menor" and int(f.id) == CAPELINHA:
			return f
	return null

func grande() -> Fogos.Fogo:
	for f in jogo().fogos.lista:
		if f.tipo == "grande_lume" and f.regiao == GRANDE:
			return f
	return null

func pista(n: String) -> bool:
	return e().marcas.has("pista_" + n)

func _achou_pista(n: String, texto: String) -> void:
	e().marcas["pista_" + n] = true
	var q := int(pista("oficio")) + int(pista("sobrenome")) + int(pista("nome"))
	jogo().hud.avisar("Pista: " + texto, "%d de 3 pistas do nome" % q, 5.5)

func abriu() -> void:
	if m.feita("legua"):
		_abrir_investigacao()

func _abrir_investigacao() -> void:
	for id: String in ["linha", "cangalha", "leitoes"]:
		if m.em(id) == 0:
			e().marcas.missoes[id] = 1
			preparar(id, 1)
	if m.em("galope") == 0:
		e().marcas.missoes["galope"] = 1
		preparar("galope", 1)

# ---------------------------------------------------------------- onde fica cada passo
func onde(id: String, passo: int) -> Vector3:
	match id:
		"legua":
			return [Vector3.INF, gente("Anselmo Brandão"), gente("Ambrósio Tosta") if not e().marcas.has("ganhou_oleo") else gente("Lica Prates"), Trilha.adiante(Trilha.caminho(vila("Candelária"), lume().onde), jog().global_position), lume().onde, gente("Anselmo Brandão")][passo]
		"linha":
			return gente("Quina Barreto") if passo < 3 else vila("Pouso do Tropeiro")
		"cangalha":
			return [Vector3.INF, gente("Nhô Quim Rezende"), _tocaia(), lugar(RUINA_DA_CANGALHA)][passo]
		"leitoes":
			return gente("Dita Carmo") if passo == 1 else curral()
		"moda":
			return gente("Mestre Bené")
		"galope":
			return encruzilhada()
		"dia":
			return [Vector3.INF, gente("Belinha Souto"), vila("Candelária"), _marco()][passo]
	return Vector3.INF

func curral() -> Vector3:
	if _curral == Vector3.INF:
		_curral = firme(vila("Arraial do Pequi") + Vector3(250, 0, -190), 90.0, 16.0)
	return _curral

func encruzilhada() -> Vector3:
	var g := grande().onde
	return no_chao(g + Vector3(38, 0, 46))

func _marco() -> Vector3:
	return no_chao(grande().onde + Vector3(26, 0, 33))

## Beira da estrada de Curral Velho, a uns 300 m da vila.
func _tocaia() -> Vector3:
	var v := vila("Curral Velho")
	for x: Dictionary in Dados.mundo.estradas:
		if x.n == "Estrada de Curral Velho":
			for p: Array in x.p:
				if Vector2(p[0] - v.x, p[1] - v.z).length() > 300.0:
					return no_chao(Vector3(p[0], 0, p[1]))
	return v

# ---------------------------------------------------------------- preparar o mundo
func preparar(id: String, passo: int) -> void:
	match id:
		"batismo":
			_batismo(passo)
		"legua":
			_legua(passo)
		"linha":
			_linha(passo)
		"cangalha":
			_cangalha(passo)
		"leitoes":
			_leitoes(passo)
		"moda":
			pass
		"galope":
			_galope(passo)
		"dia":
			_dia(passo)

# ---------------------------------------------------------------- 1. Sem Nome de Batismo
func _batismo(passo: int) -> void:
	if _interior == null:
		_interior = Interior.new()
		jogo().add_child(_interior)
		_interior.montar()
		jogo().fechado = true
	match passo:
		1:
			jogo().entrar_em(_interior.entrada, 0.0)
			jog().maos_vazias = true
			jog().vestir_arma()
			for i in 6:
				var n: Array = Interior.NICHOS[i]
				if i < 3:
					m.pontos.por("batismo.nicho%d" % i, _interior.nichos[i], n[1] + ": " + n[2], _pegar.bind(i), null, false, 1.9, false)
				else:
					m.pontos.por("batismo.nicho%d" % i, _interior.nichos[i], "Lacrado", func() -> void: jogo().hud.avisar("Lacrado", "A grade não cede. Este nicho espera outra pessoa."), null, false, 1.5, false)
			m.pontos.por("batismo.espelho", _interior.espelho, "Olhar o próprio rosto na água", func() -> void: jogo().menu.abrir("Espelho"), null, false, 2.4, false)
		2:
			m.pontos.por("batismo.espelho", _interior.espelho, "Olhar o próprio rosto na água", func() -> void: jogo().menu.abrir("Espelho"), null, false, 2.4, false)
			m.pontos.por("batismo.escada", _interior.escada, "Subir a escada", func() -> void: m.ir("batismo", 3), null, false, 2.2, false)
		3:
			jogo().entrar_em(Interior.ONDE + Interior.NAVE + Vector3(0, .1, 8.0), 0.0)
			_sem_nome = jogo().nascer_um("sem_nome", _interior.porta + Vector3(0, .1, 0), 1)
			_sem_nome.de_missao = true
			_sem_nome.corda = 60.0
			_sem_nome._rumo = 0.0
			jogo().hud.lembrar("Botão esquerdo golpeia. Espaço esquiva. Botão direito bloqueia.")
		4:
			m.pontos.por("batismo.porta", _interior.porta, "Abrir a porta", _porta, null, false, 2.6, false)

func _pegar(i: int) -> void:
	var n: Array = Interior.NICHOS[i]
	jogo().menu.abrir("Classe", n[0])

## Chamado pelo menu quando a classe e confirmada.
func escolheu(classe: String) -> void:
	jogo().comecar_como(classe)
	for i in 3:
		if Interior.NICHOS[i][0] == classe:
			_interior.objetos[i].visible = false
	m.ir("batismo", 2)

func _porta() -> void:
	m.pontos.tirar("batismo.porta")
	var b := m.ator("Belinha Souto", _interior.porta + Vector3(0, 0, -.6), PI)
	b.segurar("mao_e", "candeia", Vector3(0, -.06, .02), Vector3.ZERO)
	m.dizer("Belinha Souto", ["Ai, minha Nossa Senhora! Gente. É gente mesmo?", "Essa porta está trancada por fora há trinta anos. Ninguém entra na cripta. Ninguém entra, e você saiu.", "E essa candeia... está acesa. Acesa de verdade, sem tremer. Como é que você se chama?"], func() -> void:
		jogo().menu.abrir("Nome"))

## Chamado pelo menu quando o nome e dito.
func disse_o_nome() -> void:
	m.sai("Belinha Souto")
	m.dizer("Belinha Souto", ["%s. Bonito. Foi o primeiro que lhe veio, não foi? Serve." % jog().ficha.nome, "Eu sou Belinha, noviça da Irmandade. Venha, que o Irmão Anselmo precisa ver isso. Cuidado com o degrau."], func() -> void:
		jogo().sair_do_interior()
		_interior.queue_free()
		_interior = null
		m.fechar("batismo")
		m.ir("legua", 1))

# ---------------------------------------------------------------- 2. Primeira Legua
func _legua(passo: int) -> void:
	match passo:
		3:
			_chamar_belinha()
			var c := vila("Candelária")
			var l := lume().onde
			var rota := Trilha.caminho(c, l)
			var total := Trilha.comprimento(rota)
			m.gatilho("legua.portao", Trilha.a_metros(rota, 400.0), 60.0, func() -> void:
				jogo().hud.fala("Belinha Souto", "Daqui para a frente não tem mais lampião. Se o óleo chiar, use o frasco.")
				jogo().nascer("vulto", no_chao(Trilha.a_metros(rota, 470.0)), 2, 5.0))
			m.gatilho("legua.some", Trilha.a_metros(rota, total * 0.62), 60.0, func() -> void:
				jogo().hud.fala("Belinha Souto", "Cadê a estrada? Estava aqui. Estava aqui agora mesmo. Para que lado fica a cidade?")
				jogo().hud.lembrar("Revelar mostra as pedras da estrada debaixo do capim."))
			m.gatilho("legua.perto", l, 75.0, func() -> void: m.ir("legua", 4))
		4:
			_chamar_belinha()
			jogo().hud.fala("Belinha Souto", "Eles estão em volta do fogo apagado. Parece que esperam alguma coisa.")

func _chamar_belinha() -> void:
	if is_instance_valid(m.seguindo):
		return
	m.sai("Belinha Souto")
	var b := Boneco.new(Gente.LISTA["Belinha Souto"].modelo)
	var g: Dictionary = Gente.LISTA["Belinha Souto"]
	b.cores(Color(g.cores[0]), Color(g.cores[1]), Color(Boneco.PELES[g.pele]))
	b.segurar("mao_e", "candeia", Vector3(0, -.06, .02), Vector3.ZERO)
	var s := Companhia.new(jogo(), b, "Belinha Souto")
	jogo().add_child(s)
	s.global_position = no_chao(jog().global_position + Vector3(1.6, 0, 1.6))
	m.seguindo = s

func _soltar_companhia() -> void:
	if is_instance_valid(m.seguindo):
		m.seguindo.queue_free()
	m.seguindo = null
	jogo().moradores.voltar("Belinha Souto")

func _depois_do_lume() -> void:
	_passar_mula(lume().onde + Vector3(60, 0, -40), lume().onde + Vector3(-160, 0, 70))
	m.dizer("Belinha Souto", ["Acendeu. Olhe o capim... eu tinha esquecido que capim tinha cor.", "Ali embaixo é Pouso do Tropeiro, tudo apagado. E para trás, colada na cidade, aquela torre escura é o Lume Velho.", "Escute. Casco na pedra. Essa aí que passou correndo, com fogo no lugar da cabeça, ninguém sabe o nome.", "Vá e volte pelo fogo, se quiser: quem acende um Lume anda por ele. Eu conto tudo ao Irmão Anselmo."], func() -> void:
		_soltar_companhia()
		m.ir("legua", 5))

## Um risco de fogo atravessa a estrada: a Mula, so de passagem.
func _passar_mula(de: Vector3, ate: Vector3, dura := 5.5) -> void:
	var b := Bicho.new("mula")
	b.cores(Color("#3b2b22"), Color("#241b17"), Color("#3b2b22"))
	jogo().add_child(b)
	var f := Acoes._fogo(0.5)
	f.position = Vector3(0, 1.9, -1.0)
	b.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color("#ff8a3a")
	l.omni_range = 18.0
	l.light_energy = 7.0
	l.position = Vector3(0, 2.2, -1.0)
	b.add_child(l)
	var d := ate - de
	b.rotation.y = atan2(-d.x, -d.z)
	b.vel = Vector3(0, 0, -d.length() / dura)
	jogo().som.em("galope", de)
	var t := b.create_tween()
	t.tween_method(func(k: float) -> void: b.global_position = no_chao(de.lerp(ate, k)), 0.0, 1.0, dura)
	t.tween_callback(b.queue_free)

# ---------------------------------------------------------------- 3. Linha em Branco
func _linha(passo: int) -> void:
	match passo:
		2:
			var q := gente("Quina Barreto")
			var mesa := Obra.new()
			mesa.caixa(Vector3(0, .0, 0), Vector3(1.1, .78, .6), "tabua", "madeira").caixa(Vector3(0, .78, 0), Vector3(.46, .05, .34), "pano", "couro", false).caixa(Vector3(0, .83, 0), Vector3(.42, .02, .30), "pano", "creme", false)
			m.pontos.por("linha.mesa", q + Vector3(1.8, 0, .6), "", Callable(), mesa.erguer())
			m.pontos.por("linha.livro", q + Vector3(1.8, 0, .6), "Ler a página que apareceu", func() -> void:
				jogo().menu.papel("Livro de fretes, folha 212", "Sete candeias cheias, da cripta ao Lume do Pinhal, do Pinhal ao Cutelo, e de lá em diante, até fechar a roda.\n\nCarga: fogo.\nCondução: tropa de sete burros, com madrinha.\nRecebido de:\n\nA linha do nome está em branco. A tinta não borrou nem desbotou. Não está.")
				m.ir("linha", 3), null, true, 2.6)
		3:
			var v := vila("Pouso do Tropeiro")
			for i in 3:
				var p := firme(v + Vector3(cos(i * 2.1 + .6), 0, sin(i * 2.1 + .6)) * 34.0, 8.0, 3.0)
				var o := Obra.new()
				o.caixa(Vector3(0, 0, 0), Vector3(.22, 1.5, .22), "tabua", "madeira")
				for k in (7 if i == 1 else 3):
					o.torno(Vector3(0, 1.36 - k * .16, .13), [[.05, 0], [.06, .015], [.05, .03]], 10, "ferro", "latao")
				m.pontos.por("linha.mourao%d" % i, p, "Olhar o mourão de argolas", _mourao.bind(i), o.erguer(), true, 2.4)

func _mourao(i: int) -> void:
	if i != 1:
		m.pontos.tirar("linha.mourao%d" % i)
		jogo().hud.avisar("Três argolas", "Daqui saía tropa comum, de sal e toucinho", 3.4)
		return
	_achou_pista("oficio", "ela levava o fogo de um Lume a outro")
	jogo().menu.papel("Mourão de sete argolas", "Sete argolas de latão, uma abaixo da outra, gastas do lado de dentro. Cada uma segurava uma candeia.\n\nEmbaixo, a canivete: \"De Lume em Lume, sem apagar nenhum.\"\n\nAlguém tinha este ofício. Levava fogo no lombo de burro.")
	m.fechar("linha", 25)

# ---------------------------------------------------------------- 4. Cangalha Vazia
func _cangalha(passo: int) -> void:
	match passo:
		2:
			var t := _tocaia()
			m.gatilho("cangalha.tocaia", t, 22.0, func() -> void:
				jogo().hud.avisar("O chão treme", "Não olhe de frente. Fique com a candeia coberta.", 4.5)
				_passar_mula(t + Vector3(-70, 0, -50), t + Vector3(85, 0, 60), 6.5)
				m.acoes_depois(7.5, func() -> void:
					if m.em("cangalha") != 2:
						return
					if jog().acoes.abafada:
						m.ir("cangalha", 3)
					else:
						jogo().hud.avisar("Ela viu a luz e mudou de rumo", "Espere outra vez, com a candeia abafada", 4.5)
						_cangalha(2)), func() -> bool: return e().noite() and jog().acoes.abafada and not jog().montado())
			m.gatilho("cangalha.cedo", t, 30.0, func() -> void:
				jogo().hud.lembrar("Segure C para abafar a candeia." if e().noite() else "Ela só passa de noite. Espere escurecer junto a um fogo."))
		3:
			var de := _tocaia()
			var ate := lugar(RUINA_DA_CANGALHA)
			for i in 12:                    # marcas de casco queimado, da estrada a ruina
				var p := no_chao(de.lerp(ate, (i + .5) / 12.0) + Vector3(sin(i * 1.9) * 14.0, 0, cos(i * 2.3) * 14.0))
				var n := Node3D.new()
				var f := Acoes._fogo(0.07)
				n.add_child(f)
				m.pontos.por("cangalha.rastro%d" % i, p, "", Callable(), n)
			var c := Obra.new()
			c.caixa(Vector3(0, .0, 0), Vector3(1.2, .12, .5), "tabua", "madeira", false)
			for x: float in [-.5, .5]:
				c.caixa(Vector3(x, .0, 0), Vector3(.09, .75, .5), "tabua", "madeira", false)
			for k in 7:
				c.torno(Vector3(-.48 + k * .16, .62, .28), [[.05, 0], [.055, .015], [.045, .03]], 8, "ferro", "latao")
			m.pontos.por("cangalha.achado", firme(ate + Vector3(5, 0, 4), 8.0, 2.0), "Examinar a cangalha", func() -> void:
				_achou_pista("sobrenome", "a marca a ferro diz LEME")
				jogo().menu.papel("Cangalha vazia", "Madeira boa, escurecida de suor de burro. Sete suportes de candeia, todos vazios.\n\nNo arção, a marca a ferro: LEME.\n\nO rastro queimado acaba aqui. Ela vem todo dia ver se a carga está no lugar.")
				m.fechar("cangalha", 25), c.erguer())

# ---------------------------------------------------------------- 5. Sete Leitoes
func _montar_curral() -> void:
	var c := curral()
	var o := Obra.new()
	var n := 26
	for i in n:                             # cerca de pedra em volta, com duas aberturas
		var a := i * TAU / n
		if i in [0, 1, 13]:
			continue
		var p := Vector3(cos(a) * 15.0, 0, sin(a) * 15.0)
		var y := jogo().mundo.altura(c.x + p.x, c.z + p.z) - c.y
		o.caixa(p + Vector3(0, y - .3, 0), Vector3(3.8, 1.5 + .25 * sin(i * 2.7), .55), "pedra", "cinza", true, -a + PI / 2)
	m.pontos.por("leitoes.curral", c, "", Callable(), o.erguer())
	_chiqueiro = no_chao(c + Vector3(-8.0, 0, 0))
	var q := Obra.new()
	for i in 12:                            # o chiqueiro, com a porta virada para o meio
		var a := i * TAU / 12
		if i == 0:
			continue
		q.caixa(Vector3(cos(a) * 3.6, -.2, sin(a) * 3.6), Vector3(1.95, 1.0, .35), "pedra", "cinza", true, -a + PI / 2)
	m.pontos.por("leitoes.chiqueiro", _chiqueiro, "", Callable(), q.erguer())

func _leitoes(passo: int) -> void:
	if passo in [2, 3, 4]:
		_montar_curral()
	match passo:
		2, 3:
			if is_instance_valid(_porca) and not _porca.morta:
				return
			e().marcas.missoes["leitoes"] = 2
			m.gatilho("leitoes.chega", curral(), 34.0, _solta_a_porca, func() -> bool: return e().noite())
			m.gatilho("leitoes.cedo", curral(), 24.0, func() -> void:
				if not e().noite():
					jogo().hud.avisar("O curral está vazio", "Dita disse: ela só vem de noite", 4.0), func() -> bool: return not e().noite())
		4:
			var o := Obra.new()
			o.torno(Vector3.ZERO, [[.13, 0], [.14, .02], [.10, .17], [.04, .21], [.0, .22]], 12, "ferro", "latao")
			m.pontos.por("leitoes.cincerro", curral() + Vector3(2, 0, 1), "Pegar o cincerro", func() -> void:
				e().marcas["cincerro"] = true
				jogo().menu.papel("Cincerro de madrinha", "O sino que vai no pescoço da primeira mula, a que a tropa inteira segue.\n\nA Porca dormia em cima dele. Por dentro, na borda, sete riscos: um para cada candeia.\n\nMestre Bené toca uma moda nesse compasso, e não sabe de quem é.")
				m.fechar("leitoes", 40, {"Cristal de Rocha": 2, "Couro Cru": 4}, ["Leitoa de Latão"])
				m.ir("moda", 1), o.erguer())

func _solta_a_porca() -> void:
	var c := curral()
	_porca = jogo().nascer_um("porca", c + Vector3(5, .3, 0), 4) as Porca
	m.ir("leitoes", 3)
	_porca.de_missao = true
	_porca.corda = 45.0
	_porca.nascer_leitoes(jogo(), _chiqueiro, 3.4, jogo().mundo.altura)
	_porca.mudou_de_fase.connect(func(_f: int) -> void: jogo().hud.avisar("Ela conta os leitões com o focinho", "", 3.0))
	for l in _porca.leitoes:
		l.preso.connect(func(_x: Leitao) -> void: jogo().hud.avisar("Um leitão preso", "%d de 7" % _porca.presos, 2.0))
	_porca.morreu_uma.connect(func(_c: Criatura) -> void:
		for l in _porca.leitoes:
			if is_instance_valid(l) and not l.morta:
				l._morrer()
		m.acoes_depois(2.5, func() -> void: m.ir("leitoes", 4)))
	jogo().hud.chefe(_porca)
	jogo().som.luta_de_chefe(true)

# ---------------------------------------------------------------- 7. Galope
func _galope(passo: int) -> void:
	var c := encruzilhada()
	if passo in [1, 2, 3]:
		_montar_encruzilhada()
	match passo:
		1, 2, 3:
			if not is_instance_valid(_mula):
				e().marcas.missoes["galope"] = 1
				m.gatilho("galope.chega", c, 30.0, _solta_a_mula, func() -> bool: return m.feita("linha") or m.feita("cangalha") or pista("nome"))
				m.gatilho("galope.cedo", c, 30.0, func() -> void:
					jogo().hud.avisar("Cinza no chão e cheiro de casco queimado", "Ela volta aqui toda noite. Descubra antes quem ela foi.", 4.5), func() -> bool: return not (m.feita("linha") or m.feita("cangalha") or pista("nome")))

func _montar_encruzilhada() -> void:
	var c := encruzilhada()
	if m.pontos.tem("galope.lampiao0"):
		return
	_lampioes.clear()
	for i in 3:
		var a := i * TAU / 3.0 + .5
		var p := no_chao(c + Vector3(cos(a) * 17.0, 0, sin(a) * 17.0))
		var o := Obra.new()
		o.caixa(Vector3(0, -.3, 0), Vector3(.75, 1.9, .75), "cantaria", "cinza").caixa(Vector3(0, 1.6, 0), Vector3(.95, .14, .95), "cantaria", "cinza", false)
		o.torno(Vector3(0, 1.74, 0), [[.20, 0], [.23, .03], [.06, .08], [.06, .12]], 8, "ferro", "escuro")
		for k in 4:
			o.caixa(Vector3(cos(k * PI / 2 + .78) * .19, 1.80, sin(k * PI / 2 + .78) * .19), Vector3(.03, .48, .03), "ferro", "escuro", false)
		o.torno(Vector3(0, 2.28, 0), [[.26, 0], [.24, .05], [.05, .20], [0, .22]], 8, "ferro", "escuro")
		var no := o.erguer()
		_lampioes.append(no)
		m.pontos.por("galope.lampiao%d" % i, p, "Acender o lampião (5 medidas)", _acender_lampiao.bind(i), no, false, 2.6)

func _acender_lampiao(i: int) -> void:
	if jog().ficha.oleo < 5.0:
		jogo().hud.avisar("Falta óleo", "Um lampião gasta 5 medidas", 2.4)
		return
	jog().ficha.oleo -= 5.0
	m.pontos.todos["galope.lampiao%d" % i].usar = Callable()
	var f := Acoes._fogo(0.20)
	f.name = "fogo"
	f.position.y = 1.95
	var l := OmniLight3D.new()
	l.name = "luz"
	l.light_color = Color("#ffb45c")
	l.omni_range = 16.0
	l.light_energy = 5.0
	l.position.y = 2.3
	_lampioes[i].add_child(f)
	_lampioes[i].add_child(l)
	jogo().som.em("acender", _lampioes[i].global_position)
	if is_instance_valid(_mula):
		_mula.lampioes[i].aceso = true

func _apagar_lampiao(i: int) -> void:
	for n: String in ["fogo", "luz"]:
		var q := _lampioes[i].get_node_or_null(n)
		if q:
			q.queue_free()
	jog().tremer(0.8)
	jogo().som.em("pancada", _lampioes[i].global_position)

func _solta_a_mula() -> void:
	var c := encruzilhada()
	_mula = jogo().nascer_um("mula", c + Vector3(-30, .4, 12), 6) as Mula
	m.ir("galope", 2)
	_mula.de_missao = true
	_mula.levanta_com = jogo().opcoes.mula_levanta()
	_mula.lampioes.clear()
	for i in 3:
		_mula.lampioes.append({onde = m.pontos.todos["galope.lampiao%d" % i].onde, aceso = _lampioes[i].has_node("luz"), gasto = false})
	_mula.bateu_no_lampiao.connect(_apagar_lampiao)
	_mula.parou.connect(_parou)
	_mula.mudou_de_fase.connect(func(f: int) -> void:
		jogo().hud.avisar(["", "", "O chão começa a queimar", "Ela para de correr e se empina"][f], "", 3.0))
	_mula.acordar()
	jogo().hud.chefe(_mula)
	jogo().som.luta_de_chefe(true)

## Ela dobra as patas. Sem as tres pistas nao ha nome para dizer.
func _parou() -> void:
	m.limpar("galope")
	if pista("oficio") and pista("sobrenome") and pista("nome"):
		e().marcas.missoes["galope"] = 3
		jogo().hud.lembrar("Ela parou. Diga o nome.")
		m.pontos.por("galope.nome", _mula.global_position, "Dizer o nome", _dizer_o_nome, null, false, 6.0)
	else:
		jogo().hud.avisar("Falta o nome", "Ela espera um instante, e não ouve o que queria", 4.0)
		m.acoes_depois(4.0, func() -> void:
			if is_instance_valid(_mula):
				_montar_encruzilhada()
				_mula.levantar())

func _dizer_o_nome() -> void:
	m.pontos.tirar("galope.nome")
	_mula.apagar_fogo()
	jogo().som.luta_de_chefe(false)
	jogo().hud.chefe(null)
	var p := _mula.global_position
	m.dizer("Você", ["Inácia Leme."], func() -> void:
		_mula.queue_free()
		m.ator("Inácia Leme", p, atan2(p.x - jog().global_position.x, p.z - jog().global_position.z))
		m.dizer("Inácia Leme", ["...", "Faz tempo que ninguém me chama.", "Eu ia na frente. Sete burros, sete candeias, de Lume em Lume. Enquanto eu andasse, nenhum apagava.", "Me diga só uma coisa. A carga chegou?"], Callable(), [
			["Chegou. Todas as sete.", _chegou.bind(true), true], ["Não sei. Ninguém se lembra.", _chegou.bind(false), true]]))

func _chegou(sim: bool) -> void:
	e().marcas["disse_que_chegou"] = sim
	m.dizer("Inácia Leme", ["Carga entregue, tropa descansada. Era o que eu queria ouvir." if sim else "É. Estrada é assim: a gente passa, e ela esquece.", "Me dê um tição dessa sua candeia. Não precisa ter pena.", "A porta está puxando o ar. Está ouvindo? Eu conheço o caminho."], _entra_no_fogo)

func _entra_no_fogo() -> void:
	m.ir("galope", 4)
	var g := grande()
	m.sai("Inácia Leme")
	var b := Boneco.new("moradora4")
	var d: Dictionary = Gente.EXTRAS["Inácia Leme"]
	b.cores(Color(d.cores[0]), Color(d.cores[1]), Color(Boneco.PELES[d.pele]))
	b.segurar("mao_d", "candeia", Vector3(0, -.06, .02), Vector3.ZERO)
	var s := Companhia.new(jogo(), b, "Inácia Leme")
	jogo().add_child(s)
	s.vel = 2.2
	s.global_position = encruzilhada()
	s.destino = g.onde
	m.seguindo = s
	jogo().hud.fala("Inácia Leme", "Vai na frente quem conhece.")
	m.acoes_depois(13.0, func() -> void:
		if is_instance_valid(m.seguindo) and m.seguindo == s:
			s.queue_free()
			m.seguindo = null
		jogo().acender_grande(g)
		m.acoes_depois(6.0, func() -> void:
			e().marcas["pegou_ferradura"] = true
			jog().mochila.receitas["Sete Léguas"] = true
			jogo().hud.ganhou("Receita: Sete Léguas", 1)
			m.fechar("galope", 100, {"Ferradura da Mula": 1})
			jogo().menu.abrir("Lembrança", "Lume Velho")))

## Chamado pelo menu depois de escolhida a Lembranca.
func guardou_lembranca() -> void:
	m.ir("dia", 1)

# ---------------------------------------------------------------- 8. Dia Seguinte
func _dia(passo: int) -> void:
	match passo:
		2:
			e().marcas.erase("perguntou")
			e().marcas["perguntou"] = []
		3:
			var o := Obra.peca("marco")
			var c := _marco()
			m.gatilho("dia.capuz", c, 26.0, _mulher_de_capuz)
			m.pontos.por("dia.marco", c, "Parar diante do marco", _no_marco, o, false, 3.0)

func amanheceu() -> void:
	if m.em("dia") == 1:
		m.ir("dia", 2)

func _perguntar(nome: String) -> void:
	var r := {
		"Quina Barreto": ["Inácia? Não tive tropeira com esse nome. Veja o livro, se quiser.", "Folha 212. Aqui. Sete candeias, sete burros, e a linha de quem levou está em branco. Estranho. Parece que eu guardei essa página por algum motivo."],
		"Mestre Bené": ["Moda com letra? Essa aí nunca teve letra, não. É bonita assim mesmo.", "Engraçado. A mão sabe o compasso e a boca procura uma palavra. Deve ser fome."],
		"Nhô Quim Rezende": ["Mula? Que mula? A estrada está acesa até o portão, graças a Deus, e o povo ainda inventa assombração."],
		"Belinha Souto": ["O Lume acendeu sozinho, %s. Foi o que o Irmão Anselmo escreveu. Não foi?" % m.trato(), "Você está com uma cara. Aconteceu alguma coisa na encruzilhada?"],
	}
	m.dizer(nome, r[nome], func() -> void:
		var l: Array = e().marcas["perguntou"]
		if nome not in l:
			l.append(nome)
		if l.size() >= 3 and m.em("dia") == 2:
			m.ir("dia", 3))

func _mulher_de_capuz() -> void:
	var c := _marco()
	var d := jog().global_position - c
	d.y = 0
	m.ator("Uma mulher de capuz", no_chao(c + d.normalized().rotated(Vector3.UP, 0.45) * 5.2), 0.0)
	m.dizer("Uma mulher de capuz", ["Inácia."], func() -> void:
		jogo().hud.avisar("Ela disse o nome", "E foi embora antes que você chegasse perto", 5.0)
		m.acoes_depois(1.2, func() -> void: m.sai("Uma mulher de capuz")))

func _no_marco() -> void:
	m.dizer("O marco da estrada", ["Pedra lisa, sem nada escrito. A luz do Lume Velho bate de lado e mostra cada risco.", "O que for gravado à luz da candeia não some."], Callable(), [
		["Gravar: Inácia Leme, que foi na frente.", func() -> void: _fim(true), true], ["Deixar a pedra em branco.", func() -> void: _fim(false), true]])

func _fim(gravou: bool) -> void:
	e().marcas["gravou_inacia"] = gravou
	m.sai("Uma mulher de capuz")
	m.fechar("dia", 60)
	jogo().menu.abrir("Fim")

# ---------------------------------------------------------------- acontecimentos
func evento(tipo: String, o_que: Variant) -> void:
	match tipo:
		"matou":
			if o_que == _sem_nome and m.em("batismo") == 3:
				m.ir("batismo", 4)
			elif o_que == _porca:
				jogo().hud.chefe(null)
				jogo().som.luta_de_chefe(false)
		"acendeu":
			if o_que is Fogos.Fogo and o_que == lume() and m.em("legua") in [1, 2, 3, 4]:
				_depois_do_lume()
		"morreu":
			if m.em("leitoes") == 3:         # a Porca e a Mula recomecam
				jogo().hud.chefe(null)
				jogo().som.luta_de_chefe(false)
				_porca = null
				_leitoes(3)
			if m.em("galope") in [2, 3]:
				jogo().hud.chefe(null)
				jogo().som.luta_de_chefe(false)
				_mula = null
				m.limpar("galope")
				_galope(1)
			if m.em("batismo") == 3:
				jogo()._limpar_criaturas()
				_batismo(3)
		"amanheceu":
			amanheceu()
		"revelou":
			if m.em("legua") == 3:
				jogo().hud.lembrar("As pedras da estrada aparecem debaixo do capim: ela segue para o Lume.")

func terminou(id: String) -> void:
	if id == "legua":
		_abrir_investigacao()

# ---------------------------------------------------------------- conversas
func saudacao(nome: String) -> String:
	if nome == "Belinha Souto" and m.feita("galope"):
		return "Dá para ver a estrada acesa daqui até o morro. Eu fico olhando e não canso."
	if nome == "Anselmo Brandão" and m.feita("galope"):
		return "Um aceso. Faltam sete. Descanse, %s, que o fogo não vai a lugar nenhum." % m.trato()
	if nome == "Inácia Leme":
		return "Me diga só se chegou tudo."
	return ""

func assuntos(nome: String) -> Array:
	var l := []
	match nome:
		"Anselmo Brandão":
			if m.em("legua") == 1:
				l.append(["Belinha me trouxe.", func() -> void: m.dizer(nome, ["Essa candeia. Deixe eu ver... não, não precisa. Já vi.", "Há trinta anos os Lumes foram se apagando, um por um. Sem eles o Breu come a estrada, depois a casa, depois o nome da gente.", "A sua chama ele não apaga. Não me pergunte por quê, que eu não sei explicar direito.", "Uma légua daqui, na Estrada Real, tem um Lume menor junto de uma capelinha. Acenda. Belinha vai com você.", "Antes passe no mercado. Ninguém encheu essa candeia ainda."], func() -> void: m.ir("legua", 2))])
			elif m.em("legua") == 5:
				l.append(["O Lume da capelinha está aceso.", func() -> void: m.dizer(nome, ["Eu vi daqui. A cidade inteira viu.", "Na porta já estão lhe chamando de %s. É nome de quem leva a luz. Cuide dele." % m.trato(), "O Lume Velho não acende assim. Tem uma assombração rondando a encruzilhada dele, uma mula com fogo no lugar da cabeça. Ela não cai com golpe.", "O povo diz que assombração só descansa quando ouve o próprio nome. O dessa, ninguém sabe. Pergunte a Quina, a Nhô Quim, a Dita."], func() -> void:
					e().marcas.fama.irmandade += 1
					m.fechar("legua", 30, {"Óleo de Mamona": 1}))])
			if m.em("galope") == 1 and pista("oficio") and pista("sobrenome") and pista("nome"):
				l.append(["Eu sei o nome dela.", func() -> void: m.dizer(nome, ["Então não me diga. Diga a ela, na encruzilhada, e só quando ela parar.", "E fique até o fim. Alguém tem de ver."])])
		"Ambrósio Tosta":
			if m.em("legua") == 2 and not e().marcas.has("ganhou_oleo"):
				l.append(["Anselmo me mandou buscar óleo.", func() -> void: m.dizer(nome, ["Tome um frasco de mamona, por conta da Irmandade. Cinquenta medidas.", "Guarde até o chiado começar. Quando a candeia chia, faltam dez medidas, e aí não se pensa, se enche."], func() -> void:
					e().marcas["ganhou_oleo"] = true
					jog().mochila.por("Óleo de Mamona")
					jogo().hud.ganhou("Óleo de Mamona", 1)
					_passou_no_mercado())])
		"Lica Prates":
			if m.em("legua") == 2 and not e().marcas.has("ganhou_prato"):
				l.append(["Estou de saída para a estrada.", func() -> void: m.dizer(nome, ["De barriga vazia? Nem pensar. Leve este arroz com pequi.", "Roa devagar, que pequi tem espinho por dentro. Quem morde com pressa aprende na hora."], func() -> void:
					e().marcas["ganhou_prato"] = true
					jog().mochila.por("Arroz com Pequi")
					jogo().hud.ganhou("Arroz com Pequi", 1)
					_passou_no_mercado())])
		"Quina Barreto":
			if m.em("linha") == 1:
				l.append(["Quem cuidava do Lume Velho antes?", func() -> void: m.dizer(nome, ["Tropeiro anota tudo: peso, dia, quem levou. Tenho trinta anos de livro aqui.", "E tem uma folha que eu nunca joguei fora e não sei dizer por quê. O frete está lá, e o nome de quem levou não está.", "Olhe você. Essa sua luz mostra o que a minha não mostra."], func() -> void: m.ir("linha", 2))])
		"Nhô Quim Rezende":
			if m.em("cangalha") == 1:
				l.append(["O senhor viu a Mula?", func() -> void: m.dizer(nome, ["Vi e não olhei. Quem encara, ela leva.", "Passa toda noite na estrada de Curral Velho, galopando feito quem está atrasada para alguma entrega.", "Se quiser ver aonde ela vai, espere na beira, depois que escurecer, com a candeia debaixo do capote. Luz chama."], func() -> void: m.ir("cangalha", 2))])
		"Dita Carmo":
			if m.em("leitoes") == 1:
				l.append(["Me fale da Porca de Arraial do Pequi.", func() -> void: m.dizer(nome, ["Porca do tamanho de um boi, com sete filhos atrás. De noite ronda as casas, e foi por isso que o povo saiu.", "Ela não é ruim. Está guardando alguma coisa e não lembra o quê.", "Os leitões têm medo de luz. Se você tocar um por um para dentro do chiqueiro de pedra, ela sossega. Se matar, ela endoida.", "Fica num curral velho, para os lados do nascente da vila. Só de noite."], func() -> void: m.ir("leitoes", 2))])
		"Mestre Bené":
			if m.em("moda") == 1:
				l.append(["Trouxe um cincerro de madrinha.", func() -> void: m.dizer(nome, ["Me dê aqui. Escute só o compasso: um, dois, um, dois. É passo de burro em calçamento.", "Tem uma moda que eu toco desde menino e nunca teve letra. Vou tocar junto com o sino. Senta."], func() -> void:
					m.ir("moda", 2)
					_tocar_a_moda())])
			elif m.em("moda") == 2:
				l.append(["Toque outra vez, por favor.", _tocar_a_moda])
	if m.em("dia") == 2 and nome in PERGUNTADOS and nome not in e().marcas.get("perguntou", []):
		l.append(["Você se lembra de Inácia Leme?", _perguntar.bind(nome)])
	return l

func _passou_no_mercado() -> void:
	if m.em("legua") == 2 and e().marcas.has("ganhou_oleo") and e().marcas.has("ganhou_prato"):
		m.ir("legua", 3)

func _tocar_a_moda() -> void:
	jogo().som.tocar("moda")
	m.dizer("Mestre Bené", ["(A viola anda devagar, e o cincerro marca o passo. No primeiro verso ele só cantarola.)", "(No segundo, os lábios dele procuram uma palavra.)", "\"...e na frente ia Inácia, com sete fogos na mão...\"", "Ué. De onde foi que saiu isso? Essa moda não tinha letra."], func() -> void:
		if m.em("moda") == 2:
			_achou_pista("nome", "a moda a chama de Inácia")
			m.fechar("moda", 20))

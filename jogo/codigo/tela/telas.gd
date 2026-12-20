class_name Telas
extends RefCounted
## Telas de escolha e de conforto: classe, espelho, nome, Lembranca, contratos, papeis, opcoes, pausa e fim.

## As que nao se fecham sem escolher.
const PRESAS := ["Nome", "Lembrança"]
const CLASSES := {
	"vaqueiro": ["De perto, com lança e escudo.", "Laço (tecla F): puxa a fila para o seu lado. Quem é laçado fica preso.", "Fácil de começar: aguenta pancada e decide com quem luta."],
	"mateiro": ["De longe, com arco e facão.", "Candeia Abafada (tecla F): anda no escuro com a luz coberta, e o primeiro golpe é sempre crítico.", "Vence antes de ser visto. Cercado, aguenta pouco."],
	"acendedor": ["Com a vara de acender e as magias da candeia.", "Pavios (tecla F): finca até três luzes no chão. Dentro delas a magia custa menos e o Breu não entra.", "Prepara o terreno antes da luta e gasta óleo para isso."],
}

static func tem(aba: String) -> bool:
	return aba in ["Classe", "Espelho", "Nome", "Lembrança", "Contratos", "Papel", "Opções", "Pausa", "Fim"]

static func montar(m: Menu) -> void:
	match m.aba:
		"Classe":
			_classe(m)
		"Espelho":
			_espelho(m)
		"Nome":
			_nome(m)
		"Lembrança":
			_lembranca(m)
		"Contratos":
			_contratos(m)
		"Papel":
			_papel(m)
		"Opções":
			opcoes(_cartao(m, 900, 800), m.jogo.opcoes, m.jogo, m.abrir.bind("Pausa"))
		"Pausa":
			_pausa(m)
		"Fim":
			_fim(m)

## Um painel no meio da tela.
static func _cartao(m: Control, larg: int, alt := 0) -> VBoxContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(larg, alt)
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	return v

static func _espaco(v: Control, h := 8) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	v.add_child(c)

static func _classe(m: Menu) -> void:
	var v := _cartao(m, 820)
	var f: Dictionary = Ficha.CLASSES[m._modo]
	v.add_child(Estilo.titulo(f.nome[int(m.jogo.jog.ficha.feminino)], 40))
	for t: String in CLASSES[m._modo]:
		v.add_child(Estilo.nota(t, Estilo.CREME, 21))
	v.add_child(Estilo.nota("Armas: %s. Atributos de partida: %s." % [", ".join(PackedStringArray(f.familias.map(func(x: String) -> String: return Armas.FAMILIAS[x].nome))), ", ".join(PackedStringArray(f.atributos.map(func(x: String) -> String: return Menu.ATRIBUTOS[x][0])))]))
	v.add_child(Estilo.nota("A classe não muda depois.", Estilo.OURO))
	_espaco(v)
	v.add_child(Estilo.botao("Pegar", func() -> void:
		var qual := m._modo
		m.fechar()
		(m.jogo.missoes.cadernos[0] as Principais).escolheu(qual)))
	v.add_child(Estilo.botao("Deixar onde está", m.fechar))

static func _espelho(m: Menu) -> void:
	var v := _cartao(m, 620)
	(v.get_parent().get_parent() as Control).offset_left = -900   # o rosto fica a direita
	var f := m.jogo.jog.ficha
	v.add_child(Estilo.titulo("Na água parada", 36))
	v.add_child(Estilo.nota("Corpo"))
	var l := HBoxContainer.new()
	v.add_child(l)
	var refaz := func() -> void:
		m.jogo._por_jogador(f, m.jogo.jog.mochila)
		m.jogo.jog.maos_vazias = m.jogo.missoes.em("batismo") == 1
		m.jogo.jog.vestir_arma()
		m.refazer()
	for i in 2:
		l.add_child(_escolha("Primeiro" if i == 0 else "Segundo", int(f.feminino) == i, func() -> void:
			f.feminino = i == 1
			refaz.call()))
	v.add_child(Estilo.nota("Pele"))
	var p := HBoxContainer.new()
	v.add_child(p)
	for i in Boneco.PELES.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(70, 46)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(Boneco.PELES[i])
		s.set_border_width_all(4 if f.pele == i else 0)
		s.border_color = Estilo.OURO
		for e: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, s)
		b.pressed.connect(func() -> void:
			f.pele = i
			refaz.call())
		p.add_child(b)
	v.add_child(Estilo.nota("Como o povo vai chamar"))
	var t := HBoxContainer.new()
	v.add_child(t)
	for i in 2:
		t.add_child(_escolha("Candeeiro" if i == 0 else "Candeeira", int(f.candeeira) == i, func() -> void:
			f.candeeira = i == 1
			m.refazer()))
	_espaco(v)
	v.add_child(Estilo.botao("Está bem assim", m.fechar))

static func _escolha(t: String, marcado: bool, faz: Callable) -> Button:
	var b := Estilo.botao(("●  " if marcado else "○  ") + t, faz)
	if marcado:
		b.add_theme_color_override("font_color", Estilo.OURO)
	return b

static func _nome(m: Menu) -> void:
	var v := _cartao(m, 620)
	v.add_child(Estilo.titulo("Como é que você se chama?", 32))
	v.add_child(Estilo.nota("O primeiro nome que vier. Serve."))
	var e := LineEdit.new()
	e.max_length = 18
	e.placeholder_text = "Seu nome"
	e.add_theme_font_size_override("font_size", 26)
	v.add_child(e)
	var diz := func() -> void:
		var n := e.text.strip_edges()
		m.jogo.jog.ficha.nome = n if n else ("Candeeira" if m.jogo.jog.ficha.candeeira else "Candeeiro")
		m.fechar()
		(m.jogo.missoes.cadernos[0] as Principais).disse_o_nome()
	e.text_submitted.connect(func(_t: String) -> void: diz.call())
	v.add_child(Estilo.botao("Dizer", diz))
	e.grab_focus.call_deferred()

static func _lembranca(m: Menu) -> void:
	var v := _cartao(m, 1000)
	v.add_child(Estilo.titulo("Uma lembrança que a candeia não queimou", 34))
	v.add_child(Estilo.nota("Fique com uma. As outras se apagam."))
	for n: String in Tabelas.t().lembrancas:
		var l: Dictionary = Tabelas.t().lembrancas[n]
		if l.lume != m._modo or n in m.jogo.jog.ficha.lembrancas:
			continue
		v.add_child(Estilo.botao(n, func() -> void:
			m.jogo.jog.ficha.lembrancas.append(n)
			m.jogo.hud.ganhou("Lembrança: " + n, 1)
			m.fechar()
			(m.jogo.missoes.cadernos[0] as Principais).guardou_lembranca()))
		v.add_child(Estilo.nota(l.efeito, Estilo.CREME, 18))

static func _contratos(m: Menu) -> void:
	var v := _cartao(m, 1000)
	var j := m.jogo
	var c := j.missoes.cadernos[2] as Contratos
	v.add_child(Estilo.titulo("Quadro de contratos", 34))
	var atual: Dictionary = j.estado.marcas.get("contrato", {})
	if not atual.is_empty():
		v.add_child(Estilo.nota(atual.titulo, Estilo.OURO, 22))
		v.add_child(Estilo.nota(atual.texto, Estilo.CREME))
		if j.missoes.em("contrato") == 2:
			v.add_child(Estilo.botao("Receber %d vinténs" % int(atual.paga), func() -> void:
				c.receber()
				m.refazer()))
		else:
			v.add_child(Estilo.botao("Desistir", func() -> void:
				c.desistir()
				m.refazer()))
	else:
		var f: Array = j.estado.marcas.get("feitos_hoje", [])
		var hoje := f.size() if not f.is_empty() and int(f[0]) == j.estado.dia else 0
		v.add_child(Estilo.nota("Três por dia. Amanhã tem outros."))
		var q := c.quadro()
		for i in q.size():
			v.add_child(Estilo.botao("%s  (%d vinténs, %s)" % [q[i].titulo, q[i].paga, Contratos.FACCAO[Contratos.QUEM[q[i].tipo]]], func() -> void:
				m.fechar()
				c.aceitar(q[i]), hoje < 3))
			v.add_child(Estilo.nota(q[i].texto))
	_espaco(v)
	v.add_child(Estilo.botao("Fechar", m.fechar))

static func _papel(m: Menu) -> void:
	var v := _cartao(m, 760)
	v.add_child(Estilo.titulo(m.papel_titulo, 30))
	v.add_child(Estilo.nota(m.papel_texto, Estilo.CREME, 21))
	_espaco(v)
	var b := Estilo.botao("Guardar", m.fechar)
	v.add_child(b)
	b.grab_focus()

static func _pausa(m: Menu) -> void:
	var v := _cartao(m, 520)
	v.add_child(Estilo.titulo("Ermo", 44))
	v.add_child(Estilo.nota(m.jogo.retrato().resumo))
	v.add_child(Estilo.botao("Continuar", m.fechar))
	for a: String in ["Mapa", "Mochila", "Caderno"]:
		v.add_child(Estilo.botao(a, m.abrir.bind(a)))
	v.add_child(Estilo.botao("Opções", m.abrir.bind("Opções")))
	v.add_child(Estilo.botao("Teclas", m.abrir.bind("Papel", "teclas")))
	v.add_child(Estilo.botao("Sair para o título", func() -> void:
		m.jogo.salvar_sozinho()
		m.fechar()
		m.jogo.voltar_ao_titulo.emit()))

static func _fim(m: Menu) -> void:
	var v := _cartao(m, 900)
	var e := m.jogo.estado
	v.add_child(Estilo.titulo("Um Lume aceso", 46))
	var l := ["Candelária dorme de janela aberta pela primeira vez em trinta anos."]
	l.append("No marco da estrada há um nome, e quem passa acha que é de alguma santa." if e.marcas.get("gravou_inacia", false) else "O marco da estrada continua liso, e quem passa encosta nele para descansar.")
	var n := m.jogo.vilas_habitadas()
	l.append("%s dos Campos %s gente outra vez." % [["Nenhuma vila", "Uma vila", "Duas vilas", "Três vilas", "Quatro vilas", "As cinco vilas"][n], "têm" if n > 1 else "tem"])
	l.append("Uma mulher de capuz disse \"Inácia\" e foi embora. Ela se lembrava.")
	l.append("Faltam sete.")
	for t: String in l:
		v.add_child(Estilo.nota(t, Estilo.CREME, 22))
	_espaco(v, 16)
	v.add_child(Estilo.nota("Fim da primeira parte: Campos do Lume Velho. Você pode continuar andando pelos Campos: ainda há vilas, contratos e gente esperando.", Estilo.OURO))
	v.add_child(Estilo.botao("Continuar nos Campos", m.fechar))

# ---------------------------------------------------------------- opcoes: servem ao jogo e ao titulo
static func opcoes(v: VBoxContainer, o: Opcoes, j: Jogo, voltar: Callable) -> void:
	v.add_child(Estilo.titulo("Opções", 34))
	var mexeu := func() -> void:
		o.aplicar(j)
		o.gravar()
	var d := HBoxContainer.new()
	v.add_child(Estilo.nota("Dificuldade"))
	v.add_child(d)
	var dica := Estilo.nota("")
	var textos := {"Conto": "Para quem veio pela história: menos dano, avisos mais longos, morrer não custa nada.", "Caminhada": "O padrão.", "Travessia": "Cada luta apertada: mais dano, avisos curtos, três atacam juntos."}
	dica.text = textos[o.v.dificuldade]
	var bs := []
	for n: String in Opcoes.DIFICULDADES:
		var b := Estilo.botao(n, Callable(o, "get"))
		for c: Dictionary in b.pressed.get_connections():
			b.pressed.disconnect(c.callable)
		b.pressed.connect(func() -> void:
			o.v.dificuldade = n
			dica.text = textos[n]
			for x: Button in bs:
				x.add_theme_color_override("font_color", Estilo.OURO if x.text == n else Estilo.CREME)
			mexeu.call())
		b.add_theme_color_override("font_color", Estilo.OURO if n == o.v.dificuldade else Estilo.CREME)
		bs.append(b)
		d.add_child(b)
	v.add_child(dica)
	for x: Array in [["Volume geral", "geral", 0.0, 1.0], ["Música", "musica", 0.0, 1.0], ["Efeitos e ambiente", "efeitos", 0.0, 1.0], ["Sensibilidade do mouse", "sensivel", 0.3, 2.5], ["Tremor da câmera", "tremor", 0.0, 1.0], ["Brilho do Breu", "brilho", 0.6, 2.2], ["Tamanho das letras", "letra", 0.8, 1.5], ["Campo de visão", "campo", 50.0, 85.0]]:
		var l := HBoxContainer.new()
		var t := Estilo.nota(x[0], Estilo.CREME, 19)
		t.custom_minimum_size.x = 330
		l.add_child(t)
		var s := HSlider.new()
		s.min_value = x[2]
		s.max_value = x[3]
		s.step = (x[3] - x[2]) / 20.0
		s.value = o.v[x[1]]
		s.custom_minimum_size = Vector2(380, 30)
		s.value_changed.connect(func(q: float) -> void:
			o.v[x[1]] = q
			mexeu.call())
		l.add_child(s)
		v.add_child(l)
	for x: Array in [["Tela cheia", "tela_cheia"], ["Inverter o olhar para cima e para baixo", "inverter"]]:
		var c := CheckButton.new()
		c.text = x[0]
		c.button_pressed = o.v[x[1]]
		c.toggled.connect(func(q: bool) -> void:
			o.v[x[1]] = q
			mexeu.call())
		v.add_child(c)
	v.add_child(Estilo.botao("Voltar", voltar))

const TECLAS := "Andar: W A S D          Olhar: mouse
Golpe leve: botão esquerdo          Pesado: Shift + esquerdo (segure para carregar)
Bloquear ou aparar: botão direito          Travar a mira: botão do meio
Esquivar: Espaço (segure para correr)          Pular: Ctrl          Abaixar: X
Interagir: E          Mecânica da classe: F          Ações: 1 a 4
Cabaça: R          Consumível: Q (segure para trocar)          Avivar a Brasa com óleo: V
Candeia em punho: C (segure para abafar)          Trocar de arma: roda do mouse
Montaria: H          Mapa: M          Mochila: I          Caderno: J          Pausa: Esc

Também funciona com controle."

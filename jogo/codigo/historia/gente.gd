class_name Gente
extends RefCounted
## Quem vive nos Campos do Lume Velho: aparencia, lugar, oficio e o que diz (design/6-historia.md).

## lugar: predio de referencia em Candelaria ou nome da vila, e o deslocamento em metros: para a frente e para o lado
const LISTA := {
	"Anselmo Brandão": {modelo = "irmao", cores = ["#35618c", "#35618c"], pele = 4, perto = "matriz", frente = 5.0, lado = -2.6,
		falas = ["Primeiro se alimenta o fogo. Explicar fica para depois, se sobrar tempo.", "Essa candeia... faz tempo que não vejo uma acesa assim. Cuide dela."]},
	"Belinha Souto": {modelo = "novica", cores = ["#35618c", "#35618c"], pele = 2, perto = "matriz", frente = 6.0, lado = 2.4,
		falas = ["Eu vou na frente. Não: vai você, que a luz é sua.", "Minha mãe saiu de Boa Esperança numa noite só, com a mesa posta."]},
	"Irmão Malaquias": {modelo = "irmao", cores = ["#4d5a6b", "#4d5a6b"], pele = 1, perto = "matriz", frente = 4.0, lado = 7.5, mestre = ["Tição", "Chá de Arnica"],
		falas = ["Chegue mais perto do fogo, que de longe eu só vejo o vulto. Veio aprender?"]},
	"Quitéria Lobo": {modelo = "moradora3", cores = ["#7c3026", "#3a322b"], pele = 3, perto = "camara", frente = 4.5, lado = -3.0,
		falas = ["Luz custa, e alguém paga. Eu prefiro que seja com recibo."]},
	"Tibúrcio Cal": {modelo = "morador3", cores = ["#e3ddcc", "#5c4a6b"], pele = 0, perto = "camara", frente = 4.5, lado = 4.5,
		falas = ["Treze. Contei treze. Relógio não mente, quem mente é a hora."]},
	"Lica Prates": {modelo = "moradora2", cores = ["#c98a96", "#8c3b2f"], pele = 1, perto = "mercado", frente = 2.6, lado = -9.0, loja = "comida",
		falas = ["Prova antes de pagar. Se não gostar, paga do mesmo jeito, mas prova."]},
	"Ambrósio Tosta": {modelo = "morador4", cores = ["#d9c08a", "#4b3a2a"], pele = 3, perto = "mercado", frente = 2.6, lado = -4.5, loja = "oleo",
		falas = ["Óleo bom não faz fumaça. Guarde um frasco até o chiado começar: aí você já sabe que ficou longe demais."]},
	"A ferreira do mercado": {modelo = "moradora4", cores = ["#6b6b70", "#3a322b"], pele = 3, perto = "mercado", frente = 2.6, lado = 0.0, loja = "ferro",
		falas = ["Ferro Pardo eu compro, bato e vendo de volta mais caro. É assim que se vive."]},
	"O seleiro do mercado": {modelo = "morador2", cores = ["#a6663d", "#5a4632"], pele = 0, perto = "mercado", frente = 2.6, lado = 4.5, loja = "couro",
		falas = ["Couro de queixada é ruim de cortar e bom de vestir. Trouxe algum?"]},
	"A boticária do mercado": {modelo = "moradora1", cores = ["#6f7d4a", "#e3ddcc"], pele = 4, perto = "mercado", frente = 2.6, lado = 9.0, loja = "botica",
		falas = ["Arnica para pancada, barbatimão para corte. O resto é descanso."]},
	"Quina Barreto": {modelo = "moradora3", cores = ["#4d7147", "#7a5236"], pele = 2, perto = "mercado", frente = 22.0, lado = -24.0, loja = "tropa",
		falas = ["Burro bom não tem pressa. Quem tem pressa paga dobrado, escolha."]},
	"Zefa Mourão": {modelo = "moradora4", cores = ["#8c3b2f", "#4b5a6b"], pele = 1, perto = "mercado", frente = 25.0, lado = -20.0,
		falas = ["Ferradura eu faço. Só me falta a bigorna, que bandoleiro levou de Pouso do Tropeiro."]},
	"Mestre Bené": {modelo = "morador3", cores = ["#efe0bd", "#5a4632"], pele = 3, perto = "praca", frente = 4.0, lado = 3.0, mestre = ["Cantiga de Ninar", "Toada de Mutirão"],
		falas = ["Senta, que em pé ninguém escuta direito.", "Sei oito modas sem letra. Uma moda sem letra é uma casa sem gente."]},
	"Nhô Quim Rezende": {modelo = "morador3", cores = ["#a6663d", "#4b3a2a"], pele = 1, perto = "praca", frente = -9.0, lado = 8.0,
		falas = ["O gado de Curral Velho estourou numa noite de Breu. Boi vai atrás de luz, moço, se a luz for calma."]},
	"Maria Preá": {modelo = "moradora4", cores = ["#c99a3f", "#4d6b86"], pele = 3, perto = "praca", frente = -6.0, lado = -10.0, escala = 0.78,
		falas = ["Eu conheço todo atalho daqui até Três Porteiras. Os que sumiram também."]},
	"Dita Carmo": {modelo = "moradora1", cores = ["#e3ddcc", "#5c4a6b"], pele = 1, perto = "praca", frente = 10.0, lado = -8.0,
		falas = ["Porca que anda de noite com sete filhos não é porca. É pena que ninguém rezou."]},
}
## O que cada loja de Candelaria vende: itens, pecas e receitas, e a estacao que fica ao lado.
const LOJAS := {
	"comida": {nome = "Quitanda de Lica", itens = ["Caldo de Mocotó", "Torresmo de Queixada", "Broa de Mel", "Feijão-Tropeiro", "Arroz com Pequi", "Carne de Caça", "Pequi", "Sebo", "Lenha"], pecas = [], receitas = [], estacao = "Fogão a Lenha"},
	"oleo": {nome = "Prensa de Ambrósio", itens = ["Óleo de Mamona", "Óleo de Sebo", "Pote de Sebo", "Toco de Cera", "Mamona", "Cera de Abelha", "Trapo"], pecas = [], receitas = [], estacao = "Prensa"},
	"ferro": {nome = "Forja do mercado", itens = ["Ferro Pardo", "Chocalho de Cascavel"], pecas = ["Facão de Roçado", "Guiada de Vaqueiro"], receitas = ["Facão de Roçado", "Guiada de Vaqueiro", "Espevitadeira Comprida"], estacao = "Forja"},
	"couro": {nome = "Selaria do mercado", itens = ["Laço de Chão", "Flecha de Caça", "Flecha de Estopa", "Couro Cru", "Pelo de Guará"], pecas = ["Lida de Roça", "Rodela de Sola", "Arco de Caça", "Vara de Acender", "Viola de Feira", "Fivela de Arreio", "Anel de Arame"], receitas = ["Terno de Couro Campeiro", "Rodela de Sola", "Arco de Caça", "Forquilha de Cobra"], estacao = "Selaria"},
	"botica": {nome = "Botica do mercado", itens = ["Garrafada de Arnica", "Contrapeçonha", "Pinga de Centelha", "Unto de Cinza", "Arnica-do-Campo"], pecas = [], receitas = ["Anel de Chocalho", "Conta de Cristal"], estacao = "Pilão"},
	"mascate": {nome = "Trouxa do mascate", itens = ["Óleo de Sebo", "Óleo de Mamona", "Caldo de Mocotó", "Garrafada de Arnica", "Toco de Cera"], pecas = ["Bordão de Estrada"], receitas = [], estacao = "", mascate = true},
	"tropa": {nome = "Rancho dos Tropeiros", itens = ["Feijão-Tropeiro", "Óleo de Mamona"], pecas = ["Apito de Tropa"], receitas = [], estacao = "Bancada", burro = 350},
}
const PRECO_RECEITA := 60
## Quem nao mora na cidade: entra e sai com as missoes.
const EXTRAS := {
	"Rosalvo Trinca": {modelo = "bandoleiro", cores = ["#8c3b2f", "#3a322b"], pele = 1, falas = ["Fogueira tem lugar para mais um. Candeia, não."]},
	"Inácia Leme": {modelo = "moradora4", cores = ["#a6663d", "#4b3a2a"], pele = 3, falas = ["Me diga só se chegou tudo."]},
	"Uma mulher de capuz": {modelo = "custodia", cores = ["#2b2730", "#2b2730"], pele = 1, falas = ["..."]},
	"A moça do poço": {modelo = "sem_nome", cores = ["#a9a69e", "#8f8d88"], pele = 2, falas = ["(Ela segura a beira do poço e olha a casa do outro lado da praça.)"]},
	"O Saci": {modelo = "morador2", cores = ["#b23b2e", "#b23b2e"], pele = 3, escala = 0.82, falas = ["Fiado, só amanhã. E amanhã, por aqui, anda sumindo."]},
	"Um tropeiro dormindo": {modelo = "morador1", cores = ["#d9c08a", "#5a4632"], pele = 0, falas = ["(Ele ronca com a rédea na mão.)"]},
	"Um Sem-Nome sentado": {modelo = "sem_nome", cores = ["#8f8d88", "#6d6b66"], pele = 2, falas = ["(Não ataca. Está sentado à beira da estrada.)"]},
	"Um bandoleiro": {modelo = "bandoleiro", cores = ["#d9c08a", "#5a4632"], pele = 4, falas = ["Pedágio. Estrada dá trabalho."]},
	"Uma velha de cachimbo": {modelo = "moradora3", cores = ["#5c4a6b", "#3a322b"], pele = 3, falas = ["Tem fogo aí, por caridade?"]},
	"Um mascate de estrada": {modelo = "morador4", cores = ["#4d7147", "#a6663d"], pele = 5, falas = ["Óleo que não acaba! Só hoje!"]},
}
## Quem recebe numa vila habitada, pelo oficio da vila.
const DAS_VILAS := {
	"Pouso do Tropeiro": ["O ferreiro do Pouso", "morador4", "ferro"], "Curral Velho": ["A seleira de Curral Velho", "moradora4", "couro"],
	"Três Porteiras": ["O azeiteiro de Três Porteiras", "morador1", "oleo"], "Arraial do Pequi": ["A cozinheira do Arraial", "moradora2", "comida"],
	"Boa Esperança": ["O sineiro de Boa Esperança", "morador3", "ferro"],
}

static func dados(nome: String) -> Dictionary:
	if LISTA.has(nome):
		return LISTA[nome]
	if EXTRAS.has(nome):
		return EXTRAS[nome]
	for v: String in DAS_VILAS:
		if DAS_VILAS[v][0] == nome:
			return {modelo = DAS_VILAS[v][1], cores = ["#c9ab78", "#4b5a6b"], pele = hash(nome) % 6, loja = DAS_VILAS[v][2], falas = ["Faz pouco que voltei. A casa ainda cheira a fechada, mas é a minha casa.", "De noite eu abro a janela só para ver a luz."]}
		if nome == "Mascate de " + v:
			return {modelo = "morador1", cores = ["#6f7d4a", "#8c3b2f"], pele = hash(v) % 6, loja = "mascate", falas = ["Cobro metade a mais, e ainda assim sou o mais barato da vila. Sou o único."]}
	return {}

## Posicao no mundo de quem tem lugar certo.
static func onde(nome: String) -> Array:
	var g: Dictionary = LISTA[nome]
	var c := Dados.povoado("Candelária")
	var centro := Vector2(c.praca[0], c.praca[1])
	var a: float = c.praca[2]
	var fundo := 0.0
	if g.perto != "praca":
		for q: Array in c.pr:
			var m: Array = Dados.mundo.modelos[int(q[0])]
			if m[0] == g.perto:
				centro = Vector2(q[1], q[2])
				a = q[3]
				fundo = m[2] * 0.5
	var f := Vector2(sin(a), cos(a))
	var l := Vector2(cos(a), -sin(a))
	return [centro + f * (fundo + g.frente) + l * g.lado, atan2(-f.x, -f.y)]

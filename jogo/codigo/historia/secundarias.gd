class_name Secundarias
extends Caderno
## As doze missoes secundarias dos Campos: cinco devolvem uma vila, sete sao de gente (design/6-historia.md, secao 6).

const CAMPO_DE_ROSALVO := 228
const CAVERNA_DO_ARRANCA := 38
const LISTA := {
	"bigorna": {fim = "A bigorna voltou para Zefa, e o Pouso vai ter ferreira.", nome = "Bigorna Fria", tipo = "retorno", vila = "Pouso do Tropeiro", passos = {
		1: "A bigorna de Pouso do Tropeiro está no acampamento de Rosalvo Trinca.", 2: "Leve a bigorna a Zefa Mourão."}},
	"gado": {fim = "Os cinco bois estão no curral da beira de Curral Velho.", nome = "Gado na Luz", tipo = "retorno", vila = "Curral Velho", passos = {
		1: "Ache o gado estourado e leve-o até o curral, na beira de Curral Velho. Ele segue a luz da candeia.", 2: "Conte a Nhô Quim que o gado voltou."}},
	"roca": {fim = "As divisas de Três Porteiras estão decididas.", nome = "De Quem É a Roça", tipo = "retorno", vila = "Três Porteiras", passos = {
		1: "Ache, com Revelar, os marcos de divisa em volta de Três Porteiras.", 2: "Decida com Maria Preá de quem é a roça."}},
	"panela": {fim = "O cheiro de pequi abriu as portas de Arraial.", nome = "Primeira Panela", tipo = "retorno", vila = "Arraial do Pequi", passos = {
		1: "Acenda o fogo de praça de Arraial do Pequi e junte 3 Pequi.", 2: "Cozinhe no fogo da praça e tire a panela na hora certa.", 3: "Conte a Dita Carmo."}},
	"mesa": {fim = "O guardanapo de Tereza está com Belinha.", nome = "Mesa Posta", tipo = "retorno", vila = "Boa Esperança", passos = {
		1: "Procure, em Boa Esperança, a casa da mãe de Belinha. A mesa ficou posta.", 2: "Vá ao poço de Boa Esperança.", 3: "Conte a Belinha."}},
	"hora": {fim = "O relógio da câmara tem explicação.", nome = "Hora Errada", tipo = "mistério", passos = {
		1: "Suba à torre do relógio de noite.", 2: "Resolva o que fazer com o fogo do sino.", 3: "Conte a Tibúrcio."}},
	"azeite": {fim = "Você sabe prensar óleo de mamona.", nome = "Azeite de Primeira", tipo = "ofício", passos = {
		1: "Colha 3 Mamona à beira da estrada.", 2: "Prense um frasco na Prensa de Ambrósio.", 3: "Mostre o frasco a Ambrósio."}},
	"cancela": {fim = "A cancela da Estrada Real está resolvida, e alguém não gostou.", nome = "Cancela", tipo = "facção", passos = {
		1: "Ponha a cancela na saída da Estrada Real. Quina quer uma palavra antes.", 2: "Conte a Quitéria."}},
	"lampioes": {fim = "Os doze lampiões arderam, e a maré passou por fora.", nome = "Rua dos Lampiões", tipo = "classe", passos = {
		1: "Acenda os doze lampiões da rua da matriz antes da maré.", 2: "Fale com Irmão Malaquias."}},
	"sanfona": {fim = "A sanfona de oito baixos voltou para casa.", nome = "Oito Baixos", tipo = "gente", passos = {
		1: "Procure em Curral Velho a sanfona do marido de Lica.", 2: "Leve a sanfona a Lica."}},
	"lingua": {fim = "O gado amanhece inteiro outra vez.", nome = "Língua de Boi", tipo = "mistério", passos = {
		1: "Peça a Dita Carmo um boi de pano.", 2: "De noite, deixe a isca na boca da caverna perto de Três Porteiras.", 3: "Vença o Arranca-Línguas.", 4: "Conte a Nhô Quim."}},
	"trinca": {fim = "Quitéria respondeu ao pedido de Rosalvo.", nome = "Trinca de Paus", tipo = "gente", passos = {
		1: "Leve a Quitéria Lobo o pedido de Rosalvo.", 2: "Leve a resposta a Rosalvo, no acampamento."}},
}

var _rosalvo: Criatura
var _arranca: Criatura
var _fatuo: Criatura
var _gado: Array[Companhia] = []
var _tempo_dos_lampioes := 0.0
var _na_panela := 0.0
var _marcos := 0
var _curral_onde := Vector3.INF
var _postos := 0
var _relogio := 0.0

func lista() -> Dictionary:
	return LISTA

func _fama(q: String, v := 1) -> void:
	e().marcas.fama[q] = int(e().marcas.fama.get(q, 0)) + v

func agora(id: String) -> String:
	var t := super(id)
	match id:
		"panela":
			if m.em(id) == 1:
				t += " (%d de 3)" % mini(3, jog().mochila.quantos("Pequi"))
		"azeite":
			if m.em(id) == 1:
				t += " (%d de 3)" % mini(3, jog().mochila.quantos("Mamona"))
		"gado":
			if m.em(id) == 1:
				t += " (%d de 5 em casa)" % int(e().marcas.get("bois_em_casa", 0))
		"roca":
			if m.em(id) == 1:
				t += " (%d de 4)" % _marcos
	if LISTA[id].has("vila") and m.em(id) > 0:
		t += jogo().o_que_falta_na_vila(LISTA[id].vila)
	return t

func onde(id: String, passo: int) -> Vector3:
	match id:
		"bigorna":
			return lugar(CAMPO_DE_ROSALVO) if passo == 1 else gente("Zefa Mourão")
		"gado":
			return (_curral() if _perto_do_gado() else _pasto()) if passo == 1 else gente("Nhô Quim Rezende")
		"roca":
			return vila("Três Porteiras") if passo == 1 else gente("Maria Preá")
		"panela":
			return gente("Dita Carmo") if passo == 3 else vila("Arraial do Pequi")
		"mesa":
			return gente("Belinha Souto") if passo == 3 else vila("Boa Esperança")
		"hora":
			return gente("Tibúrcio Cal")
		"azeite":
			return Vector3.INF if passo == 1 else gente("Ambrósio Tosta")
		"cancela":
			return _saida_da_cidade() if passo == 1 else gente("Quitéria Lobo")
		"lampioes":
			return gente("Irmão Malaquias")
		"sanfona":
			return vila("Curral Velho") if passo == 1 else gente("Lica Prates")
		"lingua":
			return [Vector3.INF, gente("Dita Carmo"), lugar(CAVERNA_DO_ARRANCA), lugar(CAVERNA_DO_ARRANCA), gente("Nhô Quim Rezende")][passo]
		"trinca":
			return gente("Quitéria Lobo") if passo == 1 else lugar(CAMPO_DE_ROSALVO)
	return Vector3.INF

func _pasto() -> Vector3:
	return no_chao(vila("Curral Velho") + Vector3(330, 0, 210))

## Na beira da vila, do lado do pasto.
func _curral() -> Vector3:
	if _curral_onde == Vector3.INF:
		var v := vila("Curral Velho")
		var d := (_pasto() - v).normalized()
		_curral_onde = firme(v + Vector3(d.x, 0, d.z) * (float(Dados.povoado("Curral Velho").fora) + 22.0), 40.0, 12.0)
	return _curral_onde

func _erguer_curral() -> void:
	var c := _curral()
	var d := _pasto() - c
	var porteira := atan2(d.z, d.x)
	var o := Obra.new()
	for i in 18:
		var a := porteira + (i + .5) * TAU / 18.0
		if absf(angle_difference(a, porteira)) < .42:
			continue
		var p := Vector3(cos(a) * 11.0, 0, sin(a) * 11.0)
		var y := jogo().mundo.altura(c.x + p.x, c.z + p.z) - c.y
		o.caixa(p + Vector3(0, y - .3, 0), Vector3(.18, 1.6, .18), "tabua", "madeira", false)
		for h: float in [.45, .85, 1.2]:
			o.caixa(p + Vector3(0, y + h - .05, 0), Vector3(3.9, .10, .07), "tabua", "madeira", h > 1.0, -a + PI / 2)
	m.pontos.por("mundo.curral", c, "", Callable(), o.erguer())

func _saida_da_cidade() -> Vector3:
	return no_chao(Trilha.a_metros(Trilha.caminho(vila("Candelária"), lugar(Principais.CAPELINHA)), 340.0))

## Depois de feita, a missao de retorno ainda lembra o que falta para a vila encher.
func depois_de_feita(id: String) -> String:
	return jogo().o_que_falta_na_vila(LISTA[id].vila) if LISTA[id].has("vila") else ""

func abriu() -> void:
	if m.feita("gado"):
		_erguer_curral()
	if m.feita("bigorna") and not m.feita("trinca"):
		_rosalvo_no_campo()
	if e().marcas.get("cancela", "") == "posta":
		_erguer_cancela()

# ---------------------------------------------------------------- preparar
func preparar(id: String, passo: int) -> void:
	match id:
		"bigorna":
			if passo == 1:
				m.gatilho("bigorna.campo", lugar(CAMPO_DE_ROSALVO), 26.0, _chega_no_campo)
		"gado":
			_erguer_curral()
			if passo == 1:
				_soltar_gado()
		"roca":
			if passo == 1:
				_marcos = 0
				var v := vila("Três Porteiras")
				for i in 4:
					var p := firme(v + Vector3(cos(i * 1.57 + .4), 0, sin(i * 1.57 + .4)) * (105.0 + 18.0 * (i % 2)), 14.0, 3.0)
					var o := Obra.new()
					o.caixa(Vector3(0, -.2, 0), Vector3(.28, .95, .20), "pedra", "cinza")
					m.pontos.por("roca.marco%d" % i, p, "Ler o marco de divisa", _ler_marco.bind(i), o.erguer(), true, 2.4)
		"panela":
			if passo == 2:
				_por_panela()
		"mesa":
			_mesa(passo)
		"hora":
			if passo in [1, 2]:
				_torre()
		"lampioes":
			if passo == 1:
				_por_lampioes()
		"sanfona":
			if passo == 1:
				var v := vila("Curral Velho")
				var o := Obra.new()
				o.caixa(Vector3(0, 0, 0), Vector3(.22, .30, .16), "tabua", "vermelho", false).caixa(Vector3(.20, .02, 0), Vector3(.18, .26, .14), "pano", "escuro", false).caixa(Vector3(.40, 0, 0), Vector3(.20, .30, .16), "tabua", "vermelho", false)
				m.pontos.por("sanfona.achado", firme(v + Vector3(24, 0, 16), 10.0, 2.0), "Pegar a sanfona", _pegar_sanfona, o.erguer(), true, 2.4)
				m.gatilho("sanfona.perto", v, 60.0, func() -> void: jogo().hud.fala("Você", "Um fole, bem baixinho. Ou é o vento. Revelar mostra."))
		"lingua":
			if passo in [2, 3]:
				_isca()
		"cancela":
			if passo == 1:
				m.pontos.por("cancela.lugar", _saida_da_cidade(), "Instalar a cancela da Câmara", func() -> void: _resolver_cancela(true), null, false, 4.0)
		"trinca":
			_rosalvo_no_campo()

# ---------------------------------------------------------------- Bigorna Fria e Trinca de Paus
func _chega_no_campo() -> void:
	var d := lugar(CAMPO_DE_ROSALVO) - jog().global_position
	var p := no_chao(jog().global_position + Vector3(d.x, 0, d.z).normalized() * 4.5)
	m.ator("Rosalvo Trinca", p, atan2(p.x - jog().global_position.x, p.z - jog().global_position.z))
	m.dizer("Rosalvo Trinca", ["Alto lá. Candeia bonita. Dá para ver de longe, sabia?", "Se veio pela bigorna, ela tem preço. Se veio por outra coisa, também."], Callable(), [
		["Pago o resgate: 60 vinténs.", _pagar_rosalvo, true], ["Vou levar sem pagar.", _lutar_rosalvo, true], ["Volto depois.", func() -> void:
			m.acoes_depois(20.0, func() -> void: preparar("bigorna", m.em("bigorna")))]])

func _pagar_rosalvo() -> void:
	if jog().ficha.vintens < 60:
		m.dizer("Rosalvo Trinca", ["Isso aí não paga nem a corda. Volte com sessenta."], func() -> void:
			m.acoes_depois(20.0, func() -> void: preparar("bigorna", m.em("bigorna"))))
		return
	jog().ficha.vintens -= 60
	e().marcas["rosalvo"] = "pago"
	m.dizer("Rosalvo Trinca", ["Negócio limpo. Faz tempo que não faço um.", "Leve. E diga a Zefa que o ferro está sem uma mossa."], func() -> void: m.ir("bigorna", 2))

func _lutar_rosalvo() -> void:
	var p: Vector3 = lugar(CAMPO_DE_ROSALVO) + Vector3(3, 0, 2)
	m.sai("Rosalvo Trinca")
	_rosalvo = jogo().nascer_um("rosalvo", p, 3)
	_rosalvo.de_missao = true
	var l := jogo().nascer("bandoleiro", p, 2, 5.0)
	for c in l + [_rosalvo]:
		c.acordar()
	_rosalvo.morreu_uma.connect(func(_c: Criatura) -> void: _rosalvo_perde.call_deferred())
	_rosalvo.apanhou.connect(func(c: Criatura, _d: float, _x: bool) -> void:
		if c.vida < c.vida_max * 0.22 and c.estado != Criatura.RENDIDA:
			_rosalvo_perde.call_deferred())

func _rosalvo_perde() -> void:
	if not is_instance_valid(_rosalvo) or e().marcas.get("rosalvo", "") == "ferido":
		return
	e().marcas["rosalvo"] = "ferido"
	var p := _rosalvo.global_position
	_rosalvo.queue_free()
	for c: Criatura in jogo().get_tree().get_nodes_in_group("criaturas"):
		if c.especie == "bandoleiro" and not c.morta and c.global_position.distance_to(p) < 40.0:
			c.fugir(1.0, true)
	m.ator("Rosalvo Trinca", p, atan2(p.x - jog().global_position.x, p.z - jog().global_position.z))
	m.dizer("Rosalvo Trinca", ["Chega. Chega! Leve a bigorna. Eu já fui guarda, sei quando a ronda acabou."], func() -> void: m.ir("bigorna", 2))

func _rosalvo_no_campo() -> void:
	if not jogo().moradores.tem("Rosalvo Trinca"):
		m.ator("Rosalvo Trinca", no_chao(lugar(CAMPO_DE_ROSALVO) + Vector3(3, 0, 2)), 0.0)

func _resolver_trinca(anistia: bool) -> void:
	e().marcas["anistia"] = anistia
	if anistia:
		_fama("tropeiros")
		m.dizer("Quitéria Lobo", ["Guarda que vira ladrão pode virar guarda outra vez. Mais caro é contratar outro.", "Diga que a ronda da estrada é dele, e que eu conto os vinténs."], func() -> void: m.ir("trinca", 2))
	else:
		_fama("camara")
		m.sai("Rosalvo Trinca")
		m.dizer("Quitéria Lobo", ["Ótimo. Mando buscar hoje.", "Outro vai tomar o lugar dele, eu sei. Mas esse eu tinha de assinar."], func() -> void: m.fechar("trinca", 120))

# ---------------------------------------------------------------- Gado na Luz
func _soltar_gado() -> void:
	for b in _gado:
		if is_instance_valid(b):
			b.queue_free()
	_gado.clear()
	e().marcas["bois_em_casa"] = 0
	for i in 5:
		var c := Bicho.new("boi")
		c.cores(Color(["#b5a68e", "#8a6f55", "#a3937c", "#6f5a48", "#c2b59f"][i]), Color("#8d7a66"), Color("#cfb89a"))
		var b := Companhia.new(jogo(), c)
		b.vel = 4.6
		b.pela_luz = true
		b.alcance = 22.0
		b.perto = 3.4 + i * .9
		jogo().add_child(b)
		b.global_position = no_chao(_pasto() + Vector3(cos(i * 2.4) * 9.0, 0, sin(i * 2.4) * 9.0))
		b.perdeu_se.connect(_espalhou)
		_gado.append(b)

func _espalhou() -> void:
	if m.em("gado") != 1 or jog().ficha.oleo > 0.0 and not jog().acoes.abafada or _longe_do_gado():
		return
	jogo().hud.avisar("O gado se espalhou", "Sem luz, boi nenhum vem. Recomece do pasto.", 4.0)
	_soltar_gado()

func _perto_do_gado() -> bool:
	return _gado.any(func(b: Companhia) -> bool: return is_instance_valid(b) and not b.parado and b.segue() and b.global_position.distance_to(jog().global_position) < 20.0)

func _longe_do_gado() -> bool:
	return _gado.all(func(b: Companhia) -> bool: return not is_instance_valid(b) or b.global_position.distance_to(jog().global_position) > 22.0)

func _passo_do_gado(dt: float) -> void:
	var casa := _curral()
	var n := int(e().marcas.get("bois_em_casa", 0))
	for b in _gado:
		if not is_instance_valid(b):
			continue
		b.passo(dt)
		if not b.parado and Vector2(b.global_position.x - casa.x, b.global_position.z - casa.z).length() < 8.5:
			b.parado = true
			n += 1
			e().marcas["bois_em_casa"] = n
			jogo().hud.avisar("%d de 5 bois em casa" % n, "", 2.0)
	if n >= 5 and m.em("gado") == 1:
		m.ir("gado", 2)

# ---------------------------------------------------------------- De Quem E a Roca
func _ler_marco(i: int) -> void:
	m.pontos.todos["roca.marco%d" % i].usar = Callable()
	_marcos += 1
	jogo().hud.avisar(["Marco dos Preá", "Marco dos Seixas", "Marco dos Barros", "Marco dos Preá, outra vez"][i], "%d de 4" % _marcos, 2.6)
	if _marcos >= 4:
		m.ir("roca", 2)

# ---------------------------------------------------------------- Primeira Panela
func _por_panela() -> void:
	var f := jogo().fogos.da_vila("Arraial do Pequi")
	var o := Obra.new()
	o.torno(Vector3(0, .0, 0), [[.16, 0], [.30, .08], [.33, .24], [.28, .36], [.31, .40]], 14, "ferro", "escuro")
	_na_panela = 0.0
	m.pontos.por("panela.fogo", f.onde + Vector3(1.6, 0, .4), "Pôr o arroz com pequi no fogo", func() -> void:
		if jog().mochila.quantos("Pequi") < 3:
			jogo().hud.avisar("Faltam pequis", "A panela pede 3", 2.4)
			return
		jog().mochila.tirar("Pequi", 3)
		_na_panela = 0.01
		m.pontos.todos["panela.fogo"].convite = "Tirar a panela"
		m.pontos.todos["panela.fogo"].usar = _tirar_panela
		jogo().hud.avisar("A panela está no fogo", "Tire quando o cheiro mudar", 3.0), o.erguer(), false, 2.6)

func _tirar_panela() -> void:
	var t := _na_panela
	_na_panela = 0.0
	if t < 12.0:
		jogo().hud.avisar("Ainda está cru", "Deixe mais um pouco", 2.4)
		_na_panela = t
	elif t > 20.0:
		jogo().hud.avisar("Queimou", "Vai ter de colher outros pequis", 3.4)
		_por_panela()
	else:
		m.dizer("Alguém atrás de uma porta", ["Que cheiro é esse? É pequi? É pequi, menino, abre essa porta!", "Faz trinta anos que ninguém cozinha nessa praça."], func() -> void: m.ir("panela", 3))

# ---------------------------------------------------------------- Mesa Posta
func _mesa(passo: int) -> void:
	var v := vila("Boa Esperança")
	match passo:
		1:
			var o := Obra.new()
			o.caixa(Vector3.ZERO, Vector3(1.6, .06, .9), "tabua", "madeira", false)
			o = Obra.new()
			o.caixa(Vector3(0, .72, 0), Vector3(1.6, .06, .9), "tabua", "madeira").caixa(Vector3(0, .78, 0), Vector3(1.5, .015, .8), "pano", "creme", false)
			for x: float in [-.7, .7]:
				for z: float in [-.35, .35]:
					o.caixa(Vector3(x, 0, z), Vector3(.07, .72, .07), "tabua", "madeira", false)
				o.torno(Vector3(x * .7, .795, .1), [[.10, 0], [.12, .02]], 12, "reboco", "creme")
			m.pontos.por("mesa.mesa", firme(v + Vector3(-22, 0, 18), 8.0, 2.4), "Pegar o guardanapo bordado", func() -> void:
				e().marcas["guardanapo"] = true
				jogo().menu.papel("Guardanapo", "Linho grosso, dobrado em quatro ao lado do prato. No canto, em ponto miúdo:\n\nTereza.\n\nO feijão virou pó no fundo da travessa. Saíram com a comida servida.")
				m.ir("mesa", 2), o.erguer())
		2:
			var p := firme(v + Vector3(17, 0, -15), 8.0, 2.4)
			m.pontos.por("mesa.poco", p, "", Callable(), Obra.peca("poco"))
			m.ator("A moça do poço", no_chao(p + Vector3(1.7, 0, .3)), 1.2)

func _moca(disse: bool) -> void:
	e().marcas["disse_tereza"] = disse
	if disse:
		m.dizer("A moça do poço", ["Tereza.", "É. Era eu que punha a mesa. Minha filha demorava para vir, e eu deixava esfriar.", "Pode dizer a ela que a comida estava pronta."], func() -> void:
			m.sai("A moça do poço")
			jogo().hud.avisar("Ela se senta à mesa e se desfaz em cinza clara", "Em paz", 4.5)
			m.ir("mesa", 3))
	else:
		var p := jogo().moradores.onde_esta("A moça do poço")
		m.sai("A moça do poço")
		var l := jogo().nascer("sem_nome", p, 3, 2.5)
		for c in l:
			c.de_missao = true
			c.acordar()
		e().marcas["moca_luta"] = 3

# ---------------------------------------------------------------- Hora Errada
func _torre() -> void:
	m.pontos.por("hora.torre", gente("Tibúrcio Cal") + Vector3(2.4, 0, -1.0), "Subir à torre do relógio", func() -> void:
		if not e().noite():
			jogo().hud.avisar("O relógio está certo", "Ele só erra de madrugada. Volte de noite.", 3.2)
			return
		if m.em("hora") == 1:
			m.ir("hora", 2)
		m.dizer("O fogo do sino", ["(Dentro do sino, uma chama azul do tamanho de um punho. Ela bate treze vezes, devagar, e espera.)", "(Lá embaixo, na praça, um Sem-Nome que vinha entrando para, escuta e volta para o escuro.)"], Callable(), [
			["Expulsar o fogo.", func() -> void: _resolver_hora(true), true], ["Deixar o relógio errado.", func() -> void: _resolver_hora(false), true]]))

func _resolver_hora(expulsa: bool) -> void:
	e().marcas["treze_batidas"] = not expulsa
	m.pontos.tirar("hora.torre")
	if expulsa:
		_fatuo = jogo().nascer_um("fatuo", gente("Tibúrcio Cal") + Vector3(4, 0, 6), 2)
		_fatuo.de_missao = true
		_fatuo.acordar()
		jogo().hud.avisar("O fogo desceu para a praça", "", 2.6)
	else:
		m.ir("hora", 3)

# ---------------------------------------------------------------- Rua dos Lampioes
func _por_lampioes() -> void:
	_postos = 0
	_tempo_dos_lampioes = 150.0
	var c := vila("Candelária")
	var matriz := gente("Irmão Malaquias")
	var dir := (c - matriz).normalized()
	var lado := dir.cross(Vector3.UP)
	for i in 12:
		var p := no_chao(matriz + dir * (6.0 + (i / 2) * 11.0) + lado * (5.5 if i % 2 else -5.5))
		var no := Obra.peca("lampiao", Color("#3a322b"), Color("#3a322b"), false)
		m.pontos.por("lampioes.l%d" % i, p, "Acender o lampião", _acender_posto.bind(i), no, false, 4.4 if jog().ficha.arma().familia == "vara" or jog().ficha.classe == "acendedor" else 2.3)
	jogo().hud.contagem = func() -> String: return "Maré em %d s, %d de 12" % [int(_tempo_dos_lampioes), _postos] if m.em("lampioes") == 1 else ""

func _acender_posto(i: int) -> void:
	var p: Pontos.Ponto = m.pontos.todos["lampioes.l%d" % i]
	p.usar = Callable()
	var l := OmniLight3D.new()
	l.light_color = Color("#ffb45c")
	l.omni_range = 11.0
	l.light_energy = 3.5
	l.position.y = 3.2
	p.no.add_child(l)
	var f := Acoes._fogo(0.08)
	f.position.y = 3.0
	p.no.add_child(f)
	jogo().som.em("acender", p.onde)
	_postos += 1
	if _postos >= 12:
		m.ir("lampioes", 2)

# ---------------------------------------------------------------- Oito Baixos, Lingua de Boi e Cancela
func _pegar_sanfona() -> void:
	e().marcas["sanfona"] = true
	jogo().som.tocar("fole")
	m.dizer("Sanfona de oito baixos", ["(Ao pegar o fole, ele solta uma nota sozinho, e na parede da casa uma sombra bate o pé no compasso.)", "(Quando a luz firma, não há ninguém.)"], func() -> void: m.ir("sanfona", 2))

func _isca() -> void:
	var p := firme(lugar(CAVERNA_DO_ARRANCA) + Vector3(9, 0, 7), 8.0, 3.0)
	m.pontos.por("lingua.isca", p, "Deixar o boi de pano", func() -> void:
		if not e().noite():
			jogo().hud.avisar("Ainda é dia", "Ele só sai de noite", 2.6)
			return
		var b := Bicho.new("boi")
		b.cores(Color("#d9c08a"), Color("#8c3b2f"), Color("#d9c08a"))
		m.pontos.por("lingua.boi", p, "", Callable(), b)
		m.pontos.tirar("lingua.isca")
		if m.em("lingua") == 2:
			e().marcas.missoes["lingua"] = 3
		jogo().hud.avisar("Afaste-se e espere", "Ele bate no peito antes de correr. Saia de lado no fim.", 4.0)
		m.acoes_depois(6.0, func() -> void:
			_arranca = jogo().nascer_um("arranca", firme(p + Vector3(-5, 0, 13), 6.0, 2.0), 4)
			_arranca.de_missao = true
			_arranca.acordar()
			jogo().hud.chefe(_arranca)), null, false, 3.0)

func _resolver_cancela(posta: bool) -> void:
	e().marcas["cancela"] = "posta" if posta else "perdida"
	m.pontos.tirar("cancela.lugar")
	if posta:
		_erguer_cancela()
	m.ir("cancela", 2)

func _erguer_cancela() -> void:
	var o := Obra.new()
	for x: float in [-3.4, 3.4]:
		o.caixa(Vector3(x, -.2, 0), Vector3(.28, 1.7, .28), "tabua", "madeira")
	o.caixa(Vector3(1.3, 1.0, 0), Vector3(4.2, .14, .14), "tabua", "vermelho", false, .0)
	o.caixa(Vector3(-3.4, 1.5, .3), Vector3(.9, .5, .06), "tabua", "creme", false)
	var rota := Trilha.caminho(vila("Candelária"), lugar(Principais.CAPELINHA))
	var d := Trilha.a_metros(rota, 345.0) - Trilha.a_metros(rota, 335.0)
	var no := o.erguer()
	no.rotation.y = atan2(-d.z, d.x) + PI / 2   # atravessada na estrada
	m.pontos.por("mundo.cancela", _saida_da_cidade(), "", Callable(), no)

# ---------------------------------------------------------------- tempo e acontecimentos
func passar(dt: float) -> void:
	if m.em("gado") == 1:
		_passo_do_gado(dt)
	if m.em("panela") == 1:
		_relogio -= dt
		if _relogio <= 0.0:
			_relogio = 1.0
			if e().vila("Arraial do Pequi") > Estado.ABANDONADA and jog().mochila.quantos("Pequi") >= 3:
				m.ir("panela", 2)
	elif m.em("panela") == 2 and _na_panela > 0.0:
		var antes := _na_panela
		_na_panela += dt
		if antes < 12.0 and _na_panela >= 12.0:
			jogo().hud.avisar("O cheiro mudou", "Tire agora", 3.0)
		elif antes < 20.0 and _na_panela >= 20.0:
			jogo().hud.avisar("Cheiro de queimado", "", 2.0)
	if m.em("lampioes") == 1:
		_tempo_dos_lampioes -= dt
		if _tempo_dos_lampioes <= 0.0:
			jogo().hud.avisar("A maré chegou antes", "Os lampiões apagaram. Comece de novo.", 4.0)
			m.limpar("lampioes")
			_por_lampioes()
	if m.em("azeite") == 1 and jog().mochila.quantos("Mamona") >= 3:
		m.ir("azeite", 2)

func evento(tipo: String, o_que: Variant) -> void:
	match tipo:
		"matou":
			if o_que == _arranca and m.em("lingua") == 3:
				jogo().hud.chefe(null)
				m.ir("lingua", 4)
			elif o_que == _fatuo and m.em("hora") == 2:
				m.ir("hora", 3)
			elif m.em("mesa") == 2 and int(e().marcas.get("moca_luta", 0)) > 0 and o_que.especie == "sem_nome":
				e().marcas["moca_luta"] = int(e().marcas["moca_luta"]) - 1
				if e().marcas["moca_luta"] == 0:
					m.ir("mesa", 3)
		"fabricou":
			if o_que == "Óleo de Mamona" and m.em("azeite") in [1, 2]:
				m.ir("azeite", 3)
		"morreu":
			jogo().hud.contagem = Callable()
			if m.em("lingua") == 3:
				e().marcas.missoes["lingua"] = 2
				m.limpar("lingua")
				preparar("lingua", 2)
			if m.em("hora") == 2:
				_torre()
			if m.em("bigorna") == 1:
				m.sai("Rosalvo Trinca")
				preparar("bigorna", 1)
			if m.em("mesa") == 2:
				e().marcas.erase("moca_luta")
				m.limpar("mesa")
				_mesa(2)

func terminou(id: String) -> void:
	match id:
		"gado":
			for b in _gado:
				if is_instance_valid(b):
					b.parado = true
		"lampioes":
			jogo().hud.contagem = Callable()

# ---------------------------------------------------------------- conversas
func assuntos(nome: String) -> Array:
	var l := []
	if not m.feita("legua"):
		return l
	match nome:
		"Zefa Mourão":
			if m.em("bigorna") == 0:
				l.append(["E a sua forja?", func() -> void: m.dizer(nome, ["Ficou em Pouso do Tropeiro, fria. Bandoleiro levou a bigorna, e ferradora sem bigorna é só uma mulher forte.", "Está no acampamento de Rosalvo Trinca, para lá do Pouso. Se me trouxer, eu volto, e o povo da ferragem volta atrás."], func() -> void: m.ir("bigorna", 1))])
			elif m.em("bigorna") == 2:
				l.append(["Aqui está a bigorna.", func() -> void: m.dizer(nome, ["Olhe ela aqui. Escute esse som. Ferro bom canta.", "Vou bater uma melhoria para você, de graça. E quando o fogo do Pouso e o Lume de lá estiverem acesos, me procure na forja."], func() -> void:
					jogo().melhoria_de_presente()
					m.fechar("bigorna", 40))])
		"Nhô Quim Rezende":
			if m.em("gado") == 0:
				l.append(["E o gado de Curral Velho?", func() -> void: m.dizer(nome, ["Estourou numa maré. Cinco cabeças ainda andam num pasto ao sul da vila.", "Boi vai atrás de luz calma. Vá andando, sem correr demais, com a candeia descoberta, que eles vão atrás. Se a luz acabar, espalha tudo."], func() -> void: m.ir("gado", 1))])
			elif m.em("gado") == 2:
				l.append(["Os cinco estão no curral.", func() -> void: m.dizer(nome, ["Escutei o berro daqui. Cinquenta vinténs, e diga a Quina que o seu burro sai com desconto."], func() -> void:
					e().marcas["desconto_burro"] = true
					m.fechar("gado", 50))])
			if m.em("lingua") == 0 and m.em("gado") > 0:
				l.append(["Que história é essa de boi sem língua?", func() -> void: m.dizer(nome, ["Amanhece morto, inteiro, só falta a língua. Quem faz isso é o Arranca-Línguas. Mora numa caverna perto de Três Porteiras.", "Com gente ele não mexe, se tiver coisa melhor. Peça a Dita um boi de pano, que ela costura. Ponha na boca da caverna, de noite."], func() -> void: m.ir("lingua", 1))])
			elif m.em("lingua") == 4:
				l.append(["O bicho está morto.", func() -> void: m.dizer(nome, ["Então durmo hoje. Esse arco era do meu irmão, atira até de cima do burro. Fique com ele."], func() -> void: m.fechar("lingua", 70, {"Garra de Arranca-Línguas": 1}, ["Arco Campeiro"]))])
		"Maria Preá":
			if m.em("roca") == 0:
				l.append(["Por que o povo saiu de Três Porteiras?", func() -> void: m.dizer(nome, ["Por causa de cerca. As três famílias esqueceram onde acabava a roça de cada uma. Aí brigaram até não sobrar ninguém para brigar.", "Tem quatro marcos de pedra em volta da vila. Eu sei que tem, já tropecei em um. Só que não aparecem mais."], func() -> void: m.ir("roca", 1))])
			elif m.em("roca") == 2:
				l.append(["Achei os quatro marcos.", func() -> void: m.dizer(nome, ["E aí? De quem é?", "Pelo marco, quase tudo é dos Seixas. Os Preá ficam com o barranco. Mas marco a gente também pode mudar, se você não contar."], Callable(), [
					["Repor as divisas como estavam.", func() -> void: _roca(false), true], ["Repartir em três partes iguais.", func() -> void: _roca(true), true]])])
		"Dita Carmo":
			if m.em("panela") == 0 and m.feita("leitoes"):
				l.append(["A Porca não ronda mais.", func() -> void: m.dizer(nome, ["Então só falta o povo saber. Estão escondidos por perto, com medo de responder quando chamam.", "Grito não resolve. Cheiro resolve. Acenda o fogo da praça, junte três pequis e cozinhe ali mesmo."], func() -> void: m.ir("panela", 1))])
			elif m.em("panela") == 3:
				l.append(["O povo abriu as portas.", func() -> void: m.dizer(nome, ["Eu disse. Ninguém resiste a pequi.", "Essa cuia era da minha avó. Cada risco é uma pessoa que ela curou. Faça os seus."], func() -> void:
					jog().mochila.receitas["Arroz com Pequi"] = true
					m.fechar("panela", 30, {}, ["Cuia Riscada"]))])
			if m.em("lingua") == 1:
				l.append(["Preciso de um boi de pano.", func() -> void: m.dizer(nome, ["Boi de pano é em junho. Mas para o Arranca eu abro exceção.", "Leve. Enchi de capim e pus sebo na cara. Ele não enxerga bem, vai pelo cheiro."], func() -> void: m.ir("lingua", 2))])
		"Belinha Souto":
			if m.em("mesa") == 0:
				l.append(["Você fala muito de Boa Esperança.", func() -> void: m.dizer(nome, ["Minha mãe saiu de lá numa noite só, comigo no colo. Deixou a mesa posta.", "Ela dizia que a minha avó não quis vir. Ficou perto do poço, esperando esfriar a briga.", "Se passar por lá... a casa ficava do lado do poente da praça. Eu queria uma coisa de lá. Qualquer coisa."], func() -> void: m.ir("mesa", 1))])
			elif m.em("mesa") == 3:
				l.append(["Trouxe isto da casa da sua mãe.", func() -> void:
					var disse: bool = e().marcas.get("disse_tereza", false)
					m.dizer(nome, ["Tereza. É o nome da minha avó. Eu nunca tinha visto escrito.", "Ela disse que a comida estava pronta? Ela disse isso?" if disse else "Não tinha ninguém no poço? Só aqueles... Ah. Está bem. Obrigada por não mentir.", "Acho que não preciso mais do lampião. Fique com este anel, era do enxoval." if disse else "Fique com este anel. Era do enxoval dela."], func() -> void: m.fechar("mesa", 0, {}, ["Anel de Chocalho"]))])
		"A moça do poço":
			if m.em("mesa") == 2:
				l.append(["Tereza?", func() -> void: _moca(true)])
				l.append(["(Sacar a arma.)", func() -> void: _moca(false)])
		"Tibúrcio Cal":
			if m.em("hora") == 0:
				l.append(["O relógio bate treze?", func() -> void: m.dizer(nome, ["Toda madrugada. Desmontei, limpei, montei. Treze.", "Suba lá de noite e veja com os seus olhos, que os meus já estão achando normal."], func() -> void: m.ir("hora", 1))])
			elif m.em("hora") == 3:
				l.append(["Descobri o que é.", func() -> void:
					var fica: bool = e().marcas.get("treze_batidas", false)
					m.dizer(nome, ["Um fogo dentro do sino? E ele espanta os Sem-Nome da praça?", "Pois que bata treze. Nunca fui tão pontual." if fica else "Doze. Escute só. Doze! Tome, sessenta vinténs, e ainda acho pouco."], func() -> void: m.fechar("hora", 0 if fica else 60))])
		"Ambrósio Tosta":
			if m.em("azeite") == 0:
				l.append(["Quanto trabalho dá um frasco?", func() -> void: m.dizer(nome, ["Três bagas cheias de mamona e meia hora de prensa. Mais nada, e ninguém quer fazer.", "Mamona dá na beira da estrada. Traga três, que eu lhe ensino, e você nunca mais compra óleo de ninguém. Nem meu."], func() -> void:
					jog().mochila.receitas["Óleo de Mamona"] = true
					m.ir("azeite", 1))])
			elif m.em("azeite") == 3:
				l.append(["Este eu prensei.", func() -> void: m.dizer(nome, ["Claro, sem borra, sem cheiro de queimado. De primeira.", "Leve mais dois dos meus, para comparar."], func() -> void: m.fechar("azeite", 0, {"Óleo de Mamona": 2}))])
		"Quitéria Lobo":
			if m.em("cancela") == 0:
				l.append(["A Câmara precisa de alguma coisa?", func() -> void: m.dizer(nome, ["Preciso de uma cancela na Estrada Real. Luz gasta óleo, óleo custa, e quem passa pode pagar.", "A madeira já está lá, na saída. Só falta quem não tenha medo de ir até lá."], func() -> void: m.ir("cancela", 1))])
			elif m.em("cancela") == 2:
				l.append(["Sobre a cancela...", func() -> void:
					var posta: bool = e().marcas.get("cancela", "") == "posta"
					m.dizer(nome, ["Vi da janela. O primeiro já reclamou, o segundo já pagou. Oitenta vinténs, como combinado." if posta else "Perdeu o cadeado. Sei. E Quina não tem nada a ver com isso.", "Com recibo." if posta else "Vou lembrar disso. Eu anoto."], func() -> void:
						_fama("camara" if posta else "tropeiros")
						m.fechar("cancela", 80 if posta else 0))])
			if m.em("trinca") == 1:
				l.append(["Rosalvo Trinca pede perdão.", func() -> void: m.dizer(nome, ["O mesmo que saiu da guarda com a chave do paiol? E manda recado por você.", "Eu assino o que você achar justo. Assim, se der errado, a culpa tem nome."], Callable(), [
					["Anistia: o bando vira ronda da estrada.", func() -> void: _resolver_trinca(true), true], ["Entregar Rosalvo à Câmara.", func() -> void: _resolver_trinca(false), true]])])
		"Quina Barreto":
			if m.em("cancela") == 1:
				l.append(["Vou pôr a cancela de Quitéria.", func() -> void: m.dizer(nome, ["Estrada com cancela não é estrada, é fila.", "Se o cadeado caísse num buraco... acontece muito, com cadeado. Aí as tropas levavam você de graça por esses campos."], Callable(), [
					["Perder o cadeado.", func() -> void: _resolver_cancela(false), true], ["Prometi a Quitéria.", func() -> void: m.dizer(nome, ["Então ponha. Só não me peça para achar bonito."])]])])
		"Irmão Malaquias":
			if m.em("lampioes") == 0:
				l.append(["Precisa de ajuda com os lampiões?", func() -> void: m.dizer(nome, ["Doze lampiões na rua da matriz, e eu só acerto o pavio de três. Os olhos não ajudam.", "Vem uma maré de Breu hoje. Se os doze estiverem acesos, ela passa por fora. Corra, que ela não espera."], func() -> void: m.ir("lampioes", 1))])
			elif m.em("lampioes") == 2:
				l.append(["Os doze estão acesos.", func() -> void:
					var ac := jog().ficha.classe == "acendedor"
					m.dizer(nome, ["Doze. Eu contei pelo calor no rosto.", "Este folheto estava no arquivo. Ensina a soltar um pirilampo. Sirva-se."] + (["E este bordão foi de um acendedor da sua altura. Deve servir."] if ac else []), func() -> void:
						if "Pirilampo" not in jog().ficha.magias:
							jog().ficha.magias.append("Pirilampo")
							jogo().hud.ganhou("Magia: Pirilampo", 1)
						_fama("irmandade")
						m.fechar("lampioes", 20, {}, ["Bordão de Estrada"] if ac else []))])
		"Lica Prates":
			if m.em("sanfona") == 0:
				l.append(["O seu marido não ajuda na banca?", func() -> void: m.dizer(nome, ["Meu marido foi tocar em Curral Velho na noite em que o Lume apagou. Levou a sanfona de oito baixos.", "Não peço ele. Já fiz as contas. Peço a sanfona."], func() -> void: m.ir("sanfona", 1))])
			elif m.em("sanfona") == 2:
				l.append(["Achei a sanfona.", func() -> void: m.dizer(nome, ["É ela. Olhe o remendo no fole, fui eu que fiz.", "E ele? Tinha mais alguma coisa lá?"], Callable(), [
					["Só achei a sanfona.", func() -> void: _sanfona(false), true], ["Ele ainda toca por lá.", func() -> void: _sanfona(true), true]])])
		"Rosalvo Trinca":
			if m.feita("bigorna") and m.em("trinca") == 0:
				l.append(["Você disse que foi guarda.", func() -> void: m.dizer(nome, ["Guarda da Câmara, sete anos. Aí o Lume apagou, pararam de pagar, e eu levei a chave do paiol no bolso. Uma coisa puxa a outra.", "Leve um recado a Quitéria. Diga que peço perdão. Se ela rir, diga que eu peço assim mesmo."], func() -> void: m.ir("trinca", 1))])
			elif m.em("trinca") == 2:
				l.append(["Você é da ronda de novo.", func() -> void: m.dizer(nome, ["Ela assinou? Com o nome dela?", "Então hoje essa fogueira é posto de guarda. Passe quando quiser, que aqui ninguém mais cobra de você."], func() -> void: m.fechar("trinca", 60))])
	return l

func _roca(repartir: bool) -> void:
	e().marcas["roca_repartida"] = repartir
	m.dizer("Maria Preá", ["Em três! Vai ter resmungo até o meu neto nascer. Mas porteira nova todo mundo vai querer." if repartir else "Os Seixas com quase tudo. Está escrito na pedra, fazer o quê.", "Eu aviso o pessoal. Tome, é óleo da roça, a gente guardou."], func() -> void: m.fechar("roca", 40, {"Óleo de Mamona": 3}))

func _sanfona(toca: bool) -> void:
	e().marcas["prato_na_janela"] = toca
	m.dizer("Lica Prates", ["Ainda toca. Claro que toca. Aquele homem não sabe parar.", "Vou deixar um prato na janela. Comida chama, você viu em Arraial." if toca else "..."] if toca else ["Só a sanfona. É. Eu disse que não pedia mais nada.", "Dê para Bené tocar. Sanfona parada resseca."], func() -> void: m.fechar("sanfona", 50))

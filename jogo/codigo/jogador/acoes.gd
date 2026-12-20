class_name Acoes
extends Node3D
## Magias, habilidades de classe, tecnicas de arma, engenhos e a mecanica propria de cada classe.

signal negou(motivo: String)
signal fez(nome: String)

const SOM_A_M := 60.0                       ## zonas do jogador somem quando ele se afasta isto

var jog: Jogador
var recargas := {}                          ## nome -> segundos que faltam
var sustenta := ""                          ## magia sustentada
var lamina := 0.0                           ## segundos de Lamina Acesa
var revela := 0.0
var marcado: Criatura                       ## alvo do Ferro de Marcar
var marcado_resta := 0.0
var em_punho := false                       ## candeia na mao: foco da escola Candeia
var abafada := false
var _arapucas: Array[Dictionary] = []       ## {onde, dano, preso, forte, no, tipo}
var _quedas: Array[Dictionary] = []         ## golpes de area com atraso
static var _chama: ParticleProcessMaterial
static var _malha_chama: Mesh
static var fogo_na_chuva := 1.0

static func chove() -> bool:
	return fogo_na_chuva < 1.0


func _ready() -> void:
	top_level = true

func _exit_tree() -> void:
	Zonas.limpar()

func ficha() -> Ficha:
	return jog.ficha

# ---------------------------------------------------------------- pode ou nao
func porque_nao(n: String) -> String:
	var i := Habilidades.info(n)
	var f := ficha()
	if recargas.get(n, 0.0) > 0.0:
		return "Ainda não"
	if f.brasa < custo_de_brasa(n):
		return "Falta Brasa"
	if f.folego <= 0.0 and i.folego > 0.0:
		return "Sem fôlego"
	if f.oleo < i.oleo:
		return "Falta óleo"
	if i.familia and f.arma().familia != i.familia:
		return "Pede " + Armas.FAMILIAS[i.familia].nome
	if n == "Puxar a Chama" and _luz_para_puxar() == null:
		return "Nenhuma luz por perto para puxar"
	if i.familia == "arco" or n == "Tiro de Espera" and f.arma().familia == "arco":
		if jog.flecha() == "":
			return "Sem flechas"
	return ""

func alcance_de_revelar() -> float:
	return 25.0 if ficha().usa("Conta de Cristal") else 20.0

func custo_de_brasa(n: String) -> float:
	var b: float = Habilidades.info(n).brasa
	if n == "Revelar" and ficha().usa("Conta de Cristal"):
		b *= 0.5
	if Habilidades.tipo(n) == "magias" and Tabelas.t().magias[n].escola == "candeia":
		for z in Zonas.de("pavio"):
			if z.dentro(jog.global_position):
				return b * 0.70
	return b

## O gesto que o corpo faz, e em que ritmo.
func gesto(n: String) -> String:
	var g: String = Habilidades.info(n).gesto
	return g if g else Armas.FAMILIAS[ficha().arma().familia].forte

func parado(n: String) -> float:
	return {"Tiro de Espera": 1.5, "Mira Longa": 2.0, "Arapuca": 1.0}.get(n, 0.0)

# ---------------------------------------------------------------- tempo
func _physics_process(dt: float) -> void:
	for n: String in recargas.keys():
		recargas[n] -= dt
		if recargas[n] <= 0.0:
			recargas.erase(n)
	lamina = maxf(0.0, lamina - dt)
	revela = maxf(0.0, revela - dt)
	marcado_resta -= dt
	if marcado_resta <= 0.0 or not is_instance_valid(marcado) or marcado.morta:
		marcado = null
	if sustenta:
		var m: Dictionary = Tabelas.t().magias[sustenta]
		ficha().brasa -= m.por_segundo * dt * (0.667 if ficha().secundaria() == "viola" else 1.0)
		if ficha().brasa <= 0.0 or jog.estado == Jogador.MORTO:
			ficha().brasa = maxf(0.0, ficha().brasa)
			sustenta = ""
		elif sustenta == "Toada de Mutirão":
			jog.efeitos.aplicar("Animado", 0.0, 0.6)
			for a: Node3D in get_tree().get_nodes_in_group("aliados"):
				if a.global_position.distance_to(jog.global_position) < 10.0:
					a.get("efeitos").aplicar("Animado", 0.0, 0.6)
	_zonas(dt)
	_armadilhas()
	for q in _quedas.duplicate():
		q.em -= dt
		if q.em <= 0.0:
			_quedas.erase(q)
			q.faz.call()

func _zonas(dt: float) -> void:
	for z in Zonas.todas.duplicate():
		z.resta -= dt
		if z.resta <= 0.0 or z.a.distance_to(jog.global_position) > (SOM_A_M if z.tipo != "toco" else 400.0):
			Zonas.tirar(z)
			continue
		if z.tipo == "rastro" and z.dentro(jog.global_position) and jog.is_on_floor():
			jog.efeitos.aplicar("Queimando", 40.0, 1.0)   # o chao que a Mula deixou ardendo
		if z.queima > 0.0 or z.tipo == "cordao":
			for c in _criaturas():
				if not z.dentro(c.global_position, c.raio * 0.5):
					z.tocou.erase(c)
				elif not z.tocou.has(c):
					z.tocou[c] = true
					if z.tipo == "cordao" and c.do_breu():
						c.efeitos.aplicar("Ofuscado")
					else:
						c.efeitos.aplicar("Queimando", z.queima)
						c.acordar()

func _armadilhas() -> void:
	for a in _arapucas.duplicate():
		if a.onde.distance_to(jog.global_position) > SOM_A_M:
			_tirar_arapuca(a)
			continue
		for c in _criaturas():
			if c.voa or Vector2(c.global_position.x - a.onde.x, c.global_position.z - a.onde.z).length() > c.raio + 0.7:
				continue
			var t: float = a.preso.get(c.dados.faixa, 0.0)
			if t > 0.0:
				c.efeitos.aplicar("Preso", 0.0, t)
			if a.dano > 0.0:
				ferir(c, a.dano, "perfuracao")
			c.acordar()
			_tirar_arapuca(a)
			break

func _tirar_arapuca(a: Dictionary) -> void:
	_arapucas.erase(a)
	if is_instance_valid(a.no):
		a.no.queue_free()

func _criaturas() -> Array[Criatura]:
	var l: Array[Criatura] = []
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if not c.morta:
			l.append(c)
	return l

func _em_volta(p: Vector3, r: float) -> Array[Criatura]:
	var l: Array[Criatura] = []
	for c in _criaturas():
		if Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length() < r + c.raio and absf(c.global_position.y - p.y) < 5.0:
			l.append(c)
	return l

## Na frente, num corredor: usado por estocadas e linhas.
func _em_linha(longe: float, largo: float) -> Array[Criatura]:
	var l: Array[Criatura] = []
	var f := jog.frente()
	for c in _criaturas():
		var d := c.global_position - jog.global_position
		d.y = 0.0
		var k := d.dot(f)
		if k > -0.2 and k < longe + c.raio and (d - f * k).length() < largo + c.raio:
			l.append(c)
	return l

## Dano de magia ou habilidade, que nao passa pela tabela de golpes.
func ferir(c: Criatura, dano: float, tipo: String, postura := 0.0, critico := -1.0) -> Dictionary:
	var m := (1.0 + jog.efeitos.dano_causado() + bonus_contra(c)) * (fogo_na_chuva if tipo == "fogo" else 1.0)
	var r := c.receber({de = jog, tipo = tipo, dano = dano * m, postura = postura, critico = ficha().chance_critica() if critico < 0.0 else critico})
	jog.em_combate = 6.0
	jog.acertou.emit(c, r.dano, r.critico)
	return r

## Quanto a mais o jogador fere este alvo, somado aos outros bonus.
func bonus_contra(c: Criatura) -> float:
	return Habilidades.valor(ficha(), "Ferro de Marcar", [0.10, 0.15, 0.20]) if c == marcado else 0.0

# ---------------------------------------------------------------- pagar e fazer
func cobrar(n: String) -> void:
	var i := Habilidades.info(n)
	var f := ficha()
	f.brasa = maxf(0.0, f.brasa - custo_de_brasa(n))
	f.oleo = maxf(0.0, f.oleo - i.oleo)
	if i.folego > 0.0:
		jog._gastar(i.folego)
	if i.recarga > 0.0:
		recargas[n] = i.recarga

## Chamado no momento do gesto em que a coisa acontece.
func efeito(n: String) -> void:
	if porque_nao(n):
		negou.emit(porque_nao(n))
		return
	if Habilidades.tipo(n) == "magias" and Tabelas.t().magias[n].por_segundo and sustenta == n:
		sustenta = ""                       # cantar de novo encerra
		return
	cobrar(n)
	fez.emit(n)
	var f := ficha()
	var g := maxi(Habilidades.grau(f, n), 1) - 1
	match n:
		"Clarão":
			_clarao()
		"Lâmina Acesa":
			lamina = 30.0
		"Revelar":
			revela = 15.0
			_anel(jog.global_position, alcance_de_revelar(), Color("#ffe2a0"), 1.1)
		"Tição":
			_atirar(25.0, 24.0, _bola(0.12, Color("#ff9a3c"), true), func(c: Criatura, _p: Vector3) -> void:
				var d := Habilidades.poder(f, "candeia", em_punho) * 1.8
				ferir(c, d, "fogo")
				if not c.morta:
					c.efeitos.aplicar("Queimando", d))
		"Baga de Mamona":
			_atirar(15.0, 18.0, _bola(0.08, Color("#7c3b3a"), false), func(c: Criatura, _p: Vector3) -> void:
				ferir(c, Habilidades.poder(f, "raiz", em_punho) * 0.8, "peconha")
				if not c.morta:
					c.efeitos.aplicar("Envenenado", 1.0))
		"Pirilampo":
			var p := _ponto_mirado(30.0) + Vector3.UP * 1.6
			_luz_no_chao("pirilampo", p, 6.0, 20.0, Color("#d9ff9a"), 0.10).atrai = true
		"Rastilho":
			_rastilho(Habilidades.poder(f, "candeia", em_punho) * 1.2)
		"Chá de Arnica":
			jog.curar_aos_poucos(0.20, 6.0)
			jog.efeitos.sangue = 0.0
		"Cantiga de Ninar":
			var c := _mirado(12.0)
			if c and c.dados.faixa == "comum" and c.dados.natureza in ["bicho", "gente"]:
				c.adormecer(10.0)
			else:
				negou.emit("Só embala bicho ou gente comum")
		"Toada de Mutirão":
			sustenta = n
		"Aboio":
			_anel(jog.global_position, 12.0, Color("#e9d7a8"), 0.9)
			for c in _em_volta(jog.global_position, 12.0):
				if c.dados.natureza == "bicho" and c.dados.faixa == "comum":
					c.amansar([6.0, 9.0, 12.0][g])
				elif c.dados.natureza == "bicho" and c.dados.faixa == "forte":
					c.efeitos.aplicar("Ofuscado", 0.0, 2.0)
			if jog.em_combate <= 0.0:
				jog.chamou_montaria.emit([200.0, 400.0, 800.0][g])
		"Derrubada":
			for c in _em_volta(jog.global_position, 2.8):
				if jog.frente().dot((c.global_position - jog.global_position).normalized()) < -0.1:
					continue
				var preso: bool = c.efeitos.tem("Preso") and c.dados.faixa in ["comum", "forte"]
				ferir(c, f.dano([1.5, 1.75, 2.0][g]), "impacto", [30.0, 40.0, 50.0][g])
				if preso and not c.morta:
					c.abrir(2.0)
		"Ferro de Marcar":
			var l := _em_linha(3.2, 0.5)
			if not l.is_empty():
				var d := f.dano(1.8)
				ferir(l[0], d, "fogo", 26.0)
				marcado = l[0]
				marcado_resta = 20.0
				marcado.efeitos.aplicar("Queimando", d * 0.5)
		"Arapuca":
			_armar("arapuca", jog.global_position + jog.frente() * 0.9, Habilidades.poder_da_classe(f) * [1.0, 1.4, 1.8][g], {"comum": 3.0, "forte": 3.0, "elite": 1.5}, 2)
		"Isca de Luz":
			var alvo := _ponto_mirado(15.0)
			var z := _luz_no_chao("isca", alvo + Vector3.UP * 0.2, 4.0, [8.0, 11.0, 14.0][g], Color("#ffb45c"), 0.09)
			z.atrai = true
		"Tiro de Espera":
			var d := f.dano([2.2, 2.6, 3.0][g])
			if f.arma().familia == "arco":
				jog.atirar_flecha(d, 20.0, false)
			else:
				for c in _em_linha(Armas.FAMILIAS[f.arma().familia].alcance, 0.4):
					ferir(c, d, Armas.FAMILIAS[f.arma().familia].tipo, 26.0)
		"Estocada de Acender":
			for c in _em_linha(5.0, 0.45):
				var d := f.dano([1.6, 1.9, 2.2][g])
				ferir(c, d, "fogo", 14.0)
				if not c.morta:
					c.efeitos.aplicar("Queimando", d)
			_lingua(5.0)
			jog.acendeu_de_longe.emit(jog.global_position + jog.frente() * 4.0, 5.0)
		"Puxar a Chama":
			var z := _luz_para_puxar()
			var onde := z.a.lerp(z.b, 0.5)
			Zonas.tirar(z)
			_estouro(onde, 4.0)
			for c in _em_volta(onde, 4.0):
				ferir(c, Habilidades.poder_da_classe(f) * [2.0, 2.5, 3.0][g], "fogo", 20.0)
		"Cordão de Luz":
			var larg: float = [8.0, 10.0, 12.0][g]
			var m := jog.global_position + jog.frente() * 2.2
			var lado := jog.frente().cross(Vector3.UP) * larg * 0.5
			var z := Zonas.por("cordao", _no_chao(m - lado), 0.45, 12.0, _no_chao(m + lado))
			z.queima = Habilidades.poder_da_classe(f)
			_linha_de_fogo(z)
		_:
			_tecnica(n)

# ---------------------------------------------------------------- tecnicas de arma
func _tecnica(n: String) -> void:
	var f := ficha()
	var t: Dictionary = Tabelas.t().tecnicas[n]
	var d := f.dano(t.mult / t.golpes)
	var tipo: String = Armas.FAMILIAS[t.familia].tipo
	var p: float = Armas.FAMILIAS[t.familia].postura[1]
	match n:
		"Meia-Lua":
			for c in _em_volta(jog.global_position, 2.3):
				if jog.frente().dot(_plano(c.global_position - jog.global_position)) > -0.05:
					ferir(c, d, tipo, p)
					c.sangrar_de(0.25, jog)
		"Descasca":
			for c in _em_volta(jog.global_position, 2.1):
				if jog.frente().dot(_plano(c.global_position - jog.global_position)) > 0.3:
					c.baixar_guarda()
					ferir(c, d, tipo, p * 1.3)
					c.sangrar_de(0.5, jog)
		"Talho de Salto", "Salto de Vara":
			jog.saltar_para(4.0 if n == "Talho de Salto" else 6.0, func() -> void:
				var estourou := false
				for c in _em_volta(jog.global_position + jog.frente() * 0.9, 1.7):
					ferir(c, d, tipo, p * 1.5)
					if n == "Talho de Salto":
						estourou = c.sangrar_de(0.375, jog) or estourou
				if estourou:
					f.folego = minf(f.folego_max(), f.folego + t.folego)
				jog.tremer(0.5))
		"Ferroada":
			for c in _em_linha(4.5, 0.4):
				ferir(c, d, tipo, p)
		"Arremetida":
			jog.arremeter(8.0, func(c: Criatura) -> void:
				ferir(c, d, tipo, p * 2.0)
				if c.dados.faixa == "comum" and not c.morta:
					c.abrir(1.5))
		"Varrida":
			for c in _em_volta(jog.global_position, 2.7):
				ferir(c, d, tipo, 25.0)
				if c.dados.faixa == "comum" and not c.morta:
					c.derrubar()
		"Fincar":
			var z := _luz_no_chao("vara", jog.global_position + jog.frente() * 0.8, 5.0, 8.0, Color("#ffb45c"), 0.13)
			z.abriga = true
			for c in _em_volta(z.a, 2.2):
				ferir(c, d, "fogo", p)
			if f.armas.size() > 1:
				f.conjunto = 1 - f.conjunto
				jog.vestir_arma()
		"Girândola":
			for k in int(t.golpes):
				depois(k * 0.16, func() -> void:
					for c in _em_volta(jog.global_position, 2.8):
						ferir(c, d, tipo, 8.0)
						if lamina > 0.0 and not c.morta:
							c.efeitos.aplicar("Queimando", d))
		"Flecha Dupla":
			jog.atirar_flecha(d, 12.0, false, -0.025)
			jog.atirar_flecha(d, 12.0, false, 0.025)
		"Mira Longa":
			jog.atirar_flecha(d, 40.0, true)
		"Chuva Curta":
			var onde := _ponto_mirado(30.0)
			jog.gastar_flecha()
			for k in int(t.golpes):
				depois(0.7 + k * 0.14, func() -> void:
					var q := onde + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 2.0 * sqrt(randf())
					var s := Projetil.lancar(get_parent(), q + Vector3.UP * 9.0, Vector3.DOWN * 34.0, _flecha())
					s.raio = 0.9
					s.bateu.connect(func(c: Node3D, _p: Vector3) -> void:
						if c:
							ferir(c, d, tipo, 12.0)))

static func _plano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z).normalized()

func depois(seg: float, faz: Callable) -> void:
	_quedas.append({em = seg, faz = faz})

# ---------------------------------------------------------------- mecanica propria da classe
func da_classe() -> void:
	match ficha().classe:
		"vaqueiro":
			_laco()
		"mateiro":
			abafar(not abafada)
		"acendedor":
			_pavio()

const LACO_M := 12.0

func alcance_do_laco() -> float:
	return maxf(LACO_M, Habilidades.valor(ficha(), "Mão de Rédea", [14.0, 16.0, 18.0]))

func _laco() -> void:
	if recargas.get("Laço", 0.0) > 0.0:
		negou.emit("O laço ainda não voltou")
		return
	var c := _mirado(alcance_do_laco())
	if c == null:
		negou.emit("Ninguém ao alcance do laço")
		return
	jog.conjurar_livre("lancar", func() -> void:
		recargas["Laço"] = 6.0 if ficha().pecas_do("Terno de Couro Campeiro") >= 4 else 8.0
		fez.emit("Laço")
		if not is_instance_valid(c) or c.morta:
			return
		_corda(c)
		match c.dados.faixa:
			"comum":
				c.efeitos.aplicar("Preso", 0.0, 3.0)
				c.derrubar()
			"forte", "elite":
				c.efeitos.aplicar("Preso", 0.0, 1.5)
			_:
				c.perder_postura(30.0, jog)
		if c.voa and Habilidades.grau(ficha(), "Mão de Rédea") > 0:
			c.trazer_ao_chao(3.0)
		c.acordar())

## Chamado quando uma criatura morre: No Cego devolve tempo do laco.
func morreu_uma(c: Criatura) -> void:
	if c.efeitos.tem("Preso") and recargas.has("Laço"):
		recargas["Laço"] -= Habilidades.valor(ficha(), "Nó Cego", [2.0, 3.0, 4.0])
	_morte_calada(c)

var _desde_abafar := 99.0

func _process(dt: float) -> void:
	_desde_abafar += dt

func abafar(sim: bool) -> void:
	if sim == abafada:
		return
	abafada = sim
	_desde_abafar = 0.0
	if sim:
		em_punho = false
		if _morte_sem_ver > 0.0:
			_tampa_rapida()
	fez.emit("Abafar" if sim else "Descobrir")

var _morte_sem_ver := 0.0

func _morte_calada(c: Criatura) -> void:
	if not c.viu_quem_matou:
		_morte_sem_ver = 1.5
		depois(1.5, func() -> void: _morte_sem_ver = 0.0)
		if abafada:
			_tampa_rapida()

func _tampa_rapida() -> void:
	var r := Habilidades.valor(ficha(), "Tampa Rápida", [10.0, 8.0, 6.0])
	if r > 0.0:
		for c in _criaturas():
			if c.global_position.distance_to(jog.global_position) > r:
				c.perder_rastro()

func _pavio() -> void:
	var p := jog.global_position
	for z in Zonas.de("pavio"):             # perto de um pavio, recolhe
		if z.a.distance_to(p) < 1.6:
			Zonas.tirar(z)
			if Habilidades.grau(ficha(), "Torcida Longa") > 0:
				ficha().oleo = minf(ficha().reservatorio(), ficha().oleo + 3.0)
			fez.emit("Recolher")
			return
	if ficha().oleo < 5.0:
		negou.emit("Falta óleo: um pavio gasta 5 medidas")
		return
	jog.conjurar_livre("fincar", func() -> void:
		ficha().oleo = maxf(0.0, ficha().oleo - 5.0)
		var l := Zonas.de("pavio")
		if l.size() >= 3:
			Zonas.tirar(l[0])
		var z := _luz_no_chao("pavio", jog.global_position + jog.frente() * 0.9, 6.0, 60.0 + Habilidades.valor(ficha(), "Torcida Longa", [20.0, 40.0, 60.0]), Color("#ffb45c"), 0.16)
		z.abriga = true
		fez.emit("Pavio"))

# ---------------------------------------------------------------- engenhos da mochila
func engenho(n: String, modo: String) -> void:
	match modo:
		"armar":
			jog.conjurar_livre("fincar", func() -> void: _armar("laco", jog.global_position + jog.frente() * 0.9, 0.0, {"comum": 6.0, "forte": 3.0}, 4))
		"deixar":
			var z := _luz_no_chao("toco", jog.global_position + jog.frente() * 0.6, 3.0, 600.0, Color("#ffc06a"), 0.07)
			z.atrai = true
		"lancar":
			jog.conjurar_livre("lancar", func() -> void:
				var alvo := _ponto_mirado(16.0)
				var de := jog.global_position + Vector3.UP * 1.6
				var d := alvo - de
				var t := maxf(Vector2(d.x, d.z).length() / 13.0, 0.25)
				var p := Projetil.lancar(get_parent(), de, Vector3(d.x / t, d.y / t + 0.5 * 14.0 * t, d.z / t), _bola(0.13, Color("#8a5a32"), false), 14.0)
				p.gira = true
				p.bateu.connect(func(_c: Node3D, q: Vector3) -> void:
					var z := Zonas.por("sebo", _no_chao(q), 3.0, 6.0)
					z.queima = 14.0 + 2.0 * ficha().nivel
					_fogo_em_circulo(z)))

func _armar(tipo: String, p: Vector3, dano: float, preso: Dictionary, maximo: int) -> void:
	var l := _arapucas.filter(func(a: Dictionary) -> bool: return a.tipo == tipo)
	if l.size() >= maximo:
		_tirar_arapuca(l[0])
	p = _no_chao(p)
	var no := Node3D.new()
	for k in 7:
		var m := MeshInstance3D.new()
		var e := CylinderMesh.new()
		e.top_radius = 0.008
		e.bottom_radius = 0.018
		e.height = 0.26
		m.mesh = e
		m.material_override = _cor(Color("#7a5a3c"))
		m.position = Vector3(cos(k * 0.9) * 0.42, 0.08, sin(k * 0.9) * 0.42)
		m.rotation = Vector3(sin(k * 0.9) * 0.8, 0, -cos(k * 0.9) * 0.8)
		no.add_child(m)
	var aro := MeshInstance3D.new()
	var tr := TorusMesh.new()
	tr.inner_radius = 0.40
	tr.outer_radius = 0.43
	aro.mesh = tr
	aro.material_override = _cor(Color("#c9ab78"))
	aro.position.y = 0.04
	no.add_child(aro)
	get_parent().add_child(no)
	no.global_position = p
	_arapucas.append({tipo = tipo, onde = p, dano = dano, preso = preso, no = no})

# ---------------------------------------------------------------- mira
func _mirado(longe: float) -> Criatura:
	if is_instance_valid(jog.alvo) and not jog.alvo.morta and jog.alvo.global_position.distance_to(jog.global_position) < longe + jog.alvo.raio:
		return jog.alvo
	return jog._melhor_alvo(longe)

## Para onde a mao aponta: o alvo travado, ou o que esta no meio da tela.
func direcao_da_mira(de: Vector3, longe: float) -> Vector3:
	var c := _mirado(longe) if jog.alvo else null
	if c:
		return (c.global_position + Vector3.UP * minf(c.altura * 0.6, 1.2) - de).normalized()
	if jog.camera:
		return (_olhar(longe) - de).normalized()
	var p := jog._melhor_alvo(longe)
	return (p.global_position + Vector3.UP * minf(p.altura * 0.6, 1.2) - de).normalized() if p else jog.frente()

func _olhar(longe: float) -> Vector3:
	var k := jog.camera.camera.global_transform
	var q := PhysicsRayQueryParameters3D.create(k.origin, k.origin - k.basis.z * (longe + 4.0), 1 | 4)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position if not r.is_empty() else q.to

func _ponto_mirado(longe: float) -> Vector3:
	var c := _mirado(longe) if jog.alvo or jog.camera == null else null
	var p := c.global_position if c else _olhar(longe) if jog.camera else jog.global_position + jog.frente() * longe * 0.6
	var d := p - jog.global_position
	d.y = 0.0
	return _no_chao(jog.global_position + d.limit_length(longe))

func _no_chao(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 12.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position if not r.is_empty() else p

func _luz_para_puxar() -> Zonas.Zona:
	var melhor: Zonas.Zona = null
	var m := 20.0
	var perto := _mirado(20.0)
	for z in Zonas.todas:
		var d := z.a.distance_to(jog.global_position)
		if d < 20.0:
			var nota := z.a.distance_to(perto.global_position) if perto else d
			if nota < m:
				m = nota
				melhor = z
	return melhor

func _atirar(longe: float, v: float, malha: Node3D, acerta: Callable) -> void:
	var de := jog.global_position + Vector3.UP * 1.35 + jog.frente() * 0.5
	var p := Projetil.lancar(get_parent(), de, direcao_da_mira(de, longe) * v, malha)
	p.resta = longe / v
	p.raio = 0.30
	p.bateu.connect(func(c: Node3D, q: Vector3) -> void:
		_estouro(q, 0.9)
		if c:
			acerta.call(c, q))

# ---------------------------------------------------------------- efeitos que se veem
func _clarao() -> void:
	var r := 6.0 + float(ficha().melhorias.clarao)
	_anel(jog.global_position, r, Color("#fff0c8"), 0.55)
	var l := OmniLight3D.new()
	l.light_color = Color("#fff0c8")
	l.omni_range = r * 2.4
	l.light_energy = 14.0
	get_parent().add_child(l)
	l.global_position = jog.global_position + Vector3.UP * 2.1
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, 0.7).set_ease(Tween.EASE_OUT)
	t.tween_callback(l.queue_free)
	for c in _em_volta(jog.global_position, r):
		c.ofuscar(2.0 + 0.25 * float(ficha().melhorias.clarao))
		if c.do_breu():
			c.perder_postura(25.0, jog)
		c.acordar()

func _rastilho(d: float) -> void:
	var a := jog.global_position + jog.frente() * 0.8
	var z := Zonas.por("rastilho", _no_chao(a), 0.8, 4.0, _no_chao(a + jog.frente() * 12.0))
	z.queima = d
	_linha_de_fogo(z)
	for c in _em_linha(12.8, 0.8):
		z.tocou[c] = true
		ferir(c, d, "fogo", 18.0)
		if not c.morta:
			c.efeitos.aplicar("Queimando", d)

func _luz_no_chao(tipo: String, p: Vector3, raio: float, dura: float, cor: Color, chama: float) -> Zonas.Zona:
	var z := Zonas.por(tipo, p if tipo == "pirilampo" else _no_chao(p), raio, dura)
	z.no = Node3D.new()
	get_parent().add_child(z.no)
	z.no.global_position = z.a
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = raio * 1.5
	l.light_energy = 2.6
	l.position.y = 0.0 if tipo == "pirilampo" else 0.9
	z.no.add_child(l)
	if tipo in ["pavio", "vara"]:
		var h := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.018
		c.bottom_radius = 0.026
		c.height = 0.85
		h.mesh = c
		h.position.y = 0.42
		h.material_override = _cor(Color("#6b4a2e"))
		z.no.add_child(h)
	var q := _fogo(chama)
	q.position.y = {"pavio": 0.86, "vara": 0.9, "toco": 0.10}.get(tipo, 0.0)
	z.no.add_child(q)
	return z

func _linha_de_fogo(z: Zonas.Zona) -> void:
	z.no = Node3D.new()
	get_parent().add_child(z.no)
	z.no.global_position = z.a
	var n := int(z.a.distance_to(z.b) / 0.9) + 1
	for i in n:
		var p := _no_chao(z.a.lerp(z.b, float(i) / maxi(n - 1, 1)))
		var q := _fogo(0.16)
		q.position = p - z.a
		z.no.add_child(q)
		if i % 4 == 2:
			var l := OmniLight3D.new()
			l.light_color = Color("#ff9a45")
			l.omni_range = 5.5
			l.light_energy = 2.2
			l.position = p - z.a + Vector3.UP * 0.7
			z.no.add_child(l)

func _fogo_em_circulo(z: Zonas.Zona) -> void:
	z.no = Node3D.new()
	get_parent().add_child(z.no)
	z.no.global_position = z.a
	for i in 11:
		var r := z.raio * sqrt(i / 11.0)
		var q := _fogo(0.20)
		q.position = _no_chao(z.a + Vector3(cos(i * 2.4) * r, 0.3, sin(i * 2.4) * r)) - z.a
		z.no.add_child(q)
	var l := OmniLight3D.new()
	l.light_color = Color("#ff9a45")
	l.omni_range = 9.0
	l.light_energy = 4.0
	l.position.y = 1.0
	z.no.add_child(l)

func _lingua(longe: float) -> void:
	for i in 5:
		var q := _fogo(0.10)
		get_parent().add_child(q)
		q.one_shot = true
		q.global_position = jog.global_position + Vector3.UP * 1.1 + jog.frente() * longe * (i + 1) / 5.0
		get_tree().create_timer(1.2).timeout.connect(q.queue_free)

func _estouro(p: Vector3, r: float) -> void:
	_anel(p, r, Color("#ffab55"), 0.35)
	var q := _fogo(0.18 * r)
	get_parent().add_child(q)
	q.one_shot = true
	q.explosiveness = 0.9
	q.global_position = p + Vector3.UP * 0.2
	get_tree().create_timer(1.4).timeout.connect(q.queue_free)

func _anel(p: Vector3, r: float, cor: Color, dura: float) -> void:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.94
	t.outer_radius = 1.0
	m.mesh = t
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.albedo_color = cor
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(m)
	m.global_position = p + Vector3.UP * 0.35
	m.scale = Vector3.ONE * 0.4
	var w := create_tween().set_parallel()
	w.tween_property(m, "scale", Vector3(r, r * 0.35, r), dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	w.tween_property(mt, "albedo_color", Color(cor, 0.0), dura)
	w.chain().tween_callback(m.queue_free)

func _corda(c: Criatura) -> void:
	var m := MeshInstance3D.new()
	var b := CylinderMesh.new()
	b.top_radius = 0.013
	b.bottom_radius = 0.013
	b.height = 1.0
	b.radial_segments = 5
	m.mesh = b
	m.material_override = _cor(Color("#c9ab78"))
	get_parent().add_child(m)
	var t := create_tween()
	t.tween_method(func(_v: float) -> void:
		if not is_instance_valid(c):
			return
		var a := jog.global_position + Vector3.UP * 1.2 + jog.frente() * 0.3
		var d := c.global_position + Vector3.UP * minf(1.0, c.altura * 0.6) - a
		var y := d.normalized()
		var x := y.cross(Vector3.UP).normalized()
		m.global_transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), a + d * 0.5), 0.0, 1.0, 0.8)
	t.tween_callback(m.queue_free)

static func _cor(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m

static func _bola(r: float, cor: Color, acesa: bool) -> Node3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	var mt := _cor(cor)
	if acesa:
		mt.emission_enabled = true
		mt.emission = cor
		mt.emission_energy_multiplier = 5.0
		var l := OmniLight3D.new()
		l.light_color = cor
		l.omni_range = 6.0
		l.light_energy = 2.5
		m.add_child(l)
	m.material_override = mt
	return m

static func _flecha() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = load("res://gerado/figuras/mao_flecha.res")
	m.material_override = Boneco.material
	m.rotation_degrees.x = -90.0              # a ponta da malha olha para +y; a do projetil, para -z
	m.position.z = 0.35
	n.add_child(m)
	return n

static func _fogo(tam: float) -> GPUParticles3D:
	if _chama == null:
		_chama = ParticleProcessMaterial.new()
		_chama.direction = Vector3.UP
		_chama.spread = 14.0
		_chama.initial_velocity_min = 4.5
		_chama.initial_velocity_max = 8.5
		_chama.gravity = Vector3(0, 3.0, 0)
		_chama.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		_chama.emission_sphere_radius = 0.7
		var c := Curve.new()
		c.add_point(Vector2(0, .4))
		c.add_point(Vector2(.3, 1))
		c.add_point(Vector2(1, .05))
		var ct := CurveTexture.new()
		ct.curve = c
		_chama.scale_curve = ct
		var g := Gradient.new()
		g.set_color(0, Color(1.7, .78, .18, .26))
		g.add_point(.40, Color(1.5, .36, .05, .24))
		g.set_color(g.get_point_count() - 1, Color(.5, .08, .02, 0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		gt.use_hdr = true
		_chama.color_ramp = gt
		var q := QuadMesh.new()
		q.size = Vector2(1.55, 1.9)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mt.vertex_color_use_as_albedo = true
		mt.disable_fog = true
		var rad := GradientTexture2D.new()
		rad.fill = GradientTexture2D.FILL_RADIAL
		rad.fill_from = Vector2(.5, .5)
		rad.fill_to = Vector2(1, .5)
		var rg := Gradient.new()
		rg.set_color(0, Color(1, 1, 1, 1))
		rg.set_color(1, Color(1, 1, 1, 0))
		rad.gradient = rg
		mt.albedo_texture = rad
		q.material = mt
		_malha_chama = q
	var p := GPUParticles3D.new()
	p.amount = 14
	p.lifetime = 0.6
	p.process_material = _chama
	p.draw_pass_1 = _malha_chama
	p.scale = Vector3.ONE * tam
	p.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 9, 6))
	return p

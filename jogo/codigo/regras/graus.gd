class_name Graus
extends RefCounted
## Que grau de Breu vale em cada lugar, e o que cada grau cobra (design/README.md, secao 9).

const NOMES := ["Luz", "Breu Ralo", "Breu Fechado", "Breu Grosso", "Breu Cego"]
const OLEO_POR_MINUTO := [0.0, 2.0, 4.0, 8.0, 16.0]
const ALCANCE := [12.0, 12.0, 9.0, 6.0, 4.0]
const ESQUECE := [0.0, 2.0, 4.0, 8.0, 16.0]
## regiao apagada de dia e de noite, regiao acesa de dia e de noite
const ESTRADA := [1, 2, 0, 0]
const CAMPO := [2, 3, 0, 1]
const DENTRO := [3, 3, 2, 2]
const LUME_M := 500.0
const VILA_M := 150.0
const PE_DO_GRANDE := 150.0
const SEM_OLEO := 2.0
const ABAFADA := 3.0

static var _estradas := {}                  # balde de 64 m -> trechos de estrada real
static var _lumes: Array = []               # [indice, x, z]
static var _grandes: Array = []             # [regiao, x, z]
static var _dentro: Array = []              # cavernas e ruinas: [x, z]

static func preparar() -> void:
	if not _lumes.is_empty():
		return
	for i in Dados.mundo.lugares.size():
		var l: Array = Dados.mundo.lugares[i]
		match l[2]:
			"lume_menor":
				_lumes.append([i, float(l[0]), float(l[1])])
			"grande_lume":
				_grandes.append([int(l[3]), float(l[0]), float(l[1])])
			"caverna", "ruina":
				_dentro.append([float(l[0]), float(l[1])])
	for e: Dictionary in Dados.mundo.estradas:
		if int(e.t) != 0:
			continue
		for i in e.p.size() - 1:
			var a := Vector2(e.p[i][0], e.p[i][1])
			var b := Vector2(e.p[i + 1][0], e.p[i + 1][1])
			for k in 2:
				var m := a.lerp(b, float(k))
				_estradas.get_or_add(Vector2i(floori(m.x / 64.0), floori(m.y / 64.0)), []).append([a, b])

static func na_estrada(p: Vector2, folga := 7.0) -> bool:
	var c := Vector2i(floori(p.x / 64.0), floori(p.y / 64.0))
	for j in range(-1, 2):
		for i in range(-1, 2):
			for s: Array in _estradas.get(c + Vector2i(i, j), []):
				if Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p) < folga:
					return true
	return false

static func lume_perto(p: Vector2, e: Estado, raio := LUME_M) -> bool:
	for l: Array in _lumes:
		if e.lumes.has(l[0]) and Vector2(l[1], l[2]).distance_to(p) <= raio:
			return true
	return false

## Luz de Lume, de cidade ou de fogo de praca: abriga de tudo e barra qualquer criatura do Breu.
static func luz_forte(p: Vector2, e: Estado) -> bool:
	if lume_perto(p, e):
		return true
	for v: Dictionary in Dados.mundo.povoados:
		if absf(v.x - p.x) > 700.0 or absf(v.z - p.y) > 700.0:
			continue
		var d := Vector2(v.x, v.z).distance_to(p)
		if v.t == "cidade" and d < v.raio * 1.05 or v.t != "cidade" and d < VILA_M and e.vila(v.n) > Estado.ABANDONADA:
			return true
	return false

static func em(p: Vector2, e: Estado) -> int:
	if luz_forte(p, e):
		return 0
	var acesa: bool = e.grandes.has(Dados.regioes[Dados.indice(p.x, p.y)])
	var col := (2 if acesa else 0) + int(e.noite())
	var g: int = CAMPO[col]
	if na_estrada(p):
		g = ESTRADA[col]
	for l: Array in _dentro:
		if absf(l[0] - p.x) < 16.0 and absf(l[1] - p.y) < 16.0:
			g = DENTRO[col]
	for l: Array in _grandes:
		if not e.grandes.has(l[0]) and Vector2(l[1], l[2]).distance_to(p) < PE_DO_GRANDE:
			g = 3
	if e.mare > 0.0 and not acesa:
		g = mini(4, g + 1)
	return g

## Alcance da candeia em metros.
static func alcance(ficha: Ficha, grau: int, em_punho: bool, abafada: bool) -> float:
	if ficha.oleo <= 0.0 and grau > 0:
		return 6.0 if "A Janela Acesa de Casa" in ficha.lembrancas else SEM_OLEO
	if abafada:
		return ABAFADA
	return ALCANCE[grau] * ficha.alcance_da_luz() / 12.0 * (1.5 if em_punho else 1.0)

## Passa o tempo no escuro: gasta oleo e, sem ele, enche o Esquecimento.
static func cobrar(ficha: Ficha, grau: int, dt: float, economia := 0.0, _em_punho := false) -> void:
	if grau <= 0:
		return
	var gasta: float = OLEO_POR_MINUTO[grau] / 60.0 * dt * (1.0 - minf(economia, 0.60))
	if ficha.oleo > 0.0:
		ficha.oleo = maxf(0.0, ficha.oleo - gasta)
	else:
		ficha.esquecimento = minf(100.0, ficha.esquecimento + ESQUECE[grau] * dt * (0.5 if "A Janela Acesa de Casa" in ficha.lembrancas else 1.0))

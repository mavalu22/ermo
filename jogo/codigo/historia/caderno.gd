class_name Caderno
extends RefCounted
## Um bloco de missoes. Quem herda diz a lista, prepara cada passo no mundo e responde aos acontecimentos.

var m: Missoes

func _init(missoes: Missoes) -> void:
	m = missoes

func jogo() -> Jogo:
	return m.jogo

func jog() -> Jogador:
	return m.jogo.jog

func e() -> Estado:
	return m.jogo.estado

func lista() -> Dictionary:                 ## id -> {nome, tipo, passos: {numero: texto}, fim}
	return {}

func agora(id: String) -> String:
	return lista()[id].passos.get(m.em(id), "")

func depois_de_feita(_id: String) -> String:
	return ""

func abriu() -> void:
	pass

func preparar(_id: String, _passo: int) -> void:
	pass

func terminou(_id: String) -> void:
	pass

func evento(_tipo: String, _o_que: Variant) -> void:
	pass

func passar(_dt: float) -> void:
	pass

func onde(_id: String, _passo: int) -> Vector3:
	return Vector3.INF

func assuntos(_nome: String) -> Array:      ## [[texto, Callable], ...]
	return []

func saudacao(_nome: String) -> String:
	return ""

# ---------------------------------------------------------------- lugares
static func lugar(i: int) -> Vector3:
	var l: Array = Dados.mundo.lugares[i]
	return Vector3(l[0], 0, l[1])

static func vila(nome: String) -> Vector3:
	var v := Dados.povoado(nome)
	return Vector3(v.praca[0], 0, v.praca[1])

func no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, jogo().mundo.altura(p.x, p.z), p.z)

static func gente(nome: String) -> Vector3:
	var o := Gente.onde(nome)
	return Vector3(o[0].x, 0, o[0].y)

## Ha casa, muro ou roca ali?
static func _ocupado(q: Vector3, folga: float) -> bool:
	for v: Dictionary in Dados.mundo.povoados:
		if Vector2(v.x - q.x, v.z - q.z).length() > float(v.raio) * 2.5 + 60.0:
			continue
		for c: Array in v.pr:
			if Vector2(c[1] - q.x, c[2] - q.z).length() < folga + 7.0:
				return true
	return false

## Um ponto firme perto de `p`: plano, seco, fora da estrada e longe de parede.
func firme(p: Vector3, perto := 60.0, folga := 8.0) -> Vector3:
	var melhor := p
	var nota := INF
	var mu := jogo().mundo
	for i in 60:
		var r := perto * sqrt(i / 60.0)
		var q := p + Vector3(cos(i * 2.4) * r, 0, sin(i * 2.4) * r)
		if mu.na_agua(q.x, q.z) or Graus.na_estrada(Vector2(q.x, q.z), folga) or _ocupado(q, folga):
			continue
		var h := mu.altura(q.x, q.z)
		var d := 0.0
		for k in 6:
			d = maxf(d, absf(mu.altura(q.x + cos(k * 1.05) * folga, q.z + sin(k * 1.05) * folga) - h))
		if d + r * 0.01 < nota:
			nota = d + r * 0.01
			melhor = Vector3(q.x, h, q.z)
	return melhor

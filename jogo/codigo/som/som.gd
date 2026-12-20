class_name Som
extends Node
## Todo o som e feito na hora, por conta: golpes, fogo, vento, bichos e a musica da regiao. Nenhum arquivo de fora.

const TAXA := 22050
## tema dos Campos: grau da escala (modo mixolidio de sol), tempo em meios. Incompleto enquanto o Lume esta apagado.
const TEMA := [[0, 2], [2, 1], [4, 1], [5, 2], [4, 2], [6, 1], [5, 1], [4, 2], [2, 2], [4, 1], [5, 1], [4, 1], [2, 1], [1, 2], [0, 4], [-1, 0],
	[4, 2], [5, 1], [6, 1], [7, 2], [6, 2], [5, 1], [4, 1], [5, 2], [2, 2], [4, 1], [2, 1], [1, 1], [-3, 1], [0, 6]]
const FALTAM := [3, 6, 7, 11, 13, 19, 20, 23, 27]     ## notas que o Breu comeu
const ESCALA := [0, 2, 4, 5, 7, 9, 10]
const SOL := 98.0

var _sons := {}
var _vozes: Array[AudioStreamPlayer3D] = []
var _retas: Array[AudioStreamPlayer] = []
var _vento := AudioStreamPlayer.new()
var _bichos := AudioStreamPlayer.new()
var _candeia := AudioStreamPlayer.new()
var _musica := AudioStreamPlayer.new()
var _tambor := AudioStreamPlayer.new()
var _agua := AudioStreamPlayer.new()
var _passo := 0.0
var _chefe := false
var _completa := false
var _respiro := 12.0
var _pronto := false
var _fila := ["acerto", "acerto_forte", "apanhou", "vento", "bloqueou", "aparou", "quebrou", "rolar", "passo", "passo_laje", "flecha", "acender", "clarao", "magia", "revelar", "lume", "desfaz", "cai", "pegar", "anotar", "missao", "nivel", "morte", "breu", "mare", "galope", "pancada", "chocalho", "ronco", "uivo", "grito", "sopro", "assobio", "fole", "clique", "moda"]
var _tarefa := -1
var _trinco := Mutex.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Musica", "Efeitos"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in 14:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Efeitos"
		p.max_distance = 90.0
		p.unit_size = 7.0
		p.attenuation_filter_cutoff_hz = 9000
		add_child(p)
		_vozes.append(p)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		_retas.append(p)
	for p: AudioStreamPlayer in [_vento, _bichos, _candeia, _musica, _tambor, _agua]:
		p.bus = "Musica" if p in [_musica, _tambor] else "Efeitos"
		p.volume_db = -60.0
		add_child(p)
	_tarefa = WorkerThreadPool.add_task(_fazer_tudo)

func _exit_tree() -> void:
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1

# ---------------------------------------------------------------- tocar
func _pega(nome: String) -> AudioStream:
	_trinco.lock()
	var s: AudioStream = _sons.get(nome)
	_trinco.unlock()
	return s

func tocar(nome: String, volume := 0.0) -> void:
	var s := _pega(nome) if nome else null
	if s == null:
		return
	for p in _retas:
		if not p.playing:
			p.stream = s
			p.volume_db = volume
			p.pitch_scale = 1.0
			p.play()
			return

func em(nome: String, onde: Vector3, volume := 0.0) -> void:
	var s := _pega(nome) if nome else null
	if s == null:
		return
	for p in _vozes:
		if not p.playing:
			p.stream = s
			p.global_position = onde + Vector3.UP
			p.volume_db = volume
			p.pitch_scale = randf_range(0.92, 1.08)
			p.play()
			return

func luta_de_chefe(sim: bool) -> void:
	_chefe = sim

# ---------------------------------------------------------------- ambiente
func seguir(j: Jogo, dt: float) -> void:
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
		_pronto = true
		for par: Array in [[_vento, "ambiente_vento"], [_bichos, "ambiente_grilo"], [_candeia, "ambiente_fogo"], [_tambor, "tambor"], [_agua, "ambiente_chuva"]]:
			par[0].stream = _pega(par[1])
			par[0].play()
	if not _pronto:
		return
	var breu := float(j.breu.grau)
	var noite: float = j.mundo.ceu.atual.get("noite", 0.0)
	_levar(_vento, (-19.0 + 2.2 * breu) if not j.fechado else -34.0, dt)
	_levar(_bichos, -25.0 if breu == 0.0 and not j.fechado else -60.0, dt)       # no Breu os bichos se calam
	_bichos.pitch_scale = lerpf(1.35, 1.0, noite)
	_levar(_agua, (-25.0 if j._coberto else -18.0) if j.chuva > 0.0 else -60.0, dt)
	var f := j.jog.ficha
	var fraca := f.oleo < 20.0 and breu > 0.0
	_levar(_candeia, (-21.0 if breu > 0.0 or j.fechado else -38.0) + (6.0 * maxf(0.0, sin(Time.get_ticks_msec() * 0.013) * sin(Time.get_ticks_msec() * 0.0037)) if fraca else 0.0), dt * 3.0)
	var luta := j.jog.em_combate > 0.0 or _chefe
	_levar(_tambor, (-9.0 if _chefe else -15.0) if luta else -60.0, dt * 1.6)
	_tambor.pitch_scale = 1.18 if _chefe else 1.0
	_musicar(j, dt)
	_passos(j, dt)
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		_da_criatura(c, j)

func _levar(p: AudioStreamPlayer, alvo: float, dt: float) -> void:
	p.volume_db = lerpf(p.volume_db, alvo, 1.0 - exp(-dt * 1.4))

## O tema toca de tempos em tempos, com as notas que faltam enquanto o Lume da regiao esta apagado.
func _musicar(j: Jogo, dt: float) -> void:
	if _musica.playing:
		_levar(_musica, -13.0, dt)
		return
	_respiro -= dt
	if _respiro > 0.0:
		return
	_completa = j.estado.grandes.has(Dados.regiao_em(j.jog.global_position)) if not j.fechado else false
	_respiro = randf_range(18.0, 40.0) if j.breu.grau == 0 else randf_range(50.0, 90.0)
	_musica.stream = _pega("tema_inteiro" if _completa else "tema_falho")
	_musica.volume_db = -22.0
	_musica.play()

func _passos(j: Jogo, dt: float) -> void:
	var g := j.jog
	var v := Vector2(g.velocity.x, g.velocity.z).length()
	if v < 0.6 or not g.is_on_floor() or g.estado in [Jogador.ESQUIVA, Jogador.MORTO]:
		return
	_passo -= v * dt
	if _passo <= 0.0:
		_passo = 2.2 if g.montado() else 1.55 if v > 5.0 else 1.15
		var p := Vector2(g.global_position.x, g.global_position.z)
		var laje := j.fechado or Graus.na_estrada(p, 4.0) or Vector2(p.x - Dados.povoado("Candelária").x, p.y - Dados.povoado("Candelária").z).length() < 200.0
		em("passo_laje" if laje or g.montado() else "passo", g.global_position - Vector3.UP, -17.0 if g.comando.abaixar else -8.0 if v > 5.0 else -12.0)

## Cada uma avisa com um som proprio antes do golpe forte.
func _da_criatura(c: Criatura, j: Jogo) -> void:
	if c.morta:
		return
	var era: int = c.get_meta("som_estado", -1)
	if c is Cascavel:
		var b: bool = c.avisa_com_som()
		if b and Time.get_ticks_msec() > int(c.get_meta("som_em", 0)):
			c.set_meta("som_em", Time.get_ticks_msec() + 650)
			em("chocalho", c.global_position, 2.0)
	if c.estado == era:
		return
	c.set_meta("som_estado", c.estado)
	if c.global_position.distance_to(j.jog.global_position) > 60.0:
		return
	if c.estado == Criatura.GOLPEIA and (c._golpe.forte or c._golpe.get("sorvo", false)):
		em({"queixada": "ronco", "leitao": "ronco", "porca": "ronco", "guara": "uivo", "arranca": "grito", "mula": "galope", "vulto": "sopro", "fatuo": "sopro", "tamandua": "ronco", "sem_nome": "sopro"}.get(c.especie, "vento"), c.global_position, 3.0)
	elif c.estado == Criatura.INVESTE:
		em("galope", c.global_position, 2.0)

# ---------------------------------------------------------------- sintese
func _fazer_tudo() -> void:
	for n: String in _fila:
		_guardar(n, _som(n), false)
	_guardar("ambiente_vento", _ar(6.0, 420.0, 0.35), true)
	_guardar("ambiente_chuva", _ar(4.0, 5200.0, 0.30), true)
	_guardar("ambiente_grilo", _grilos(5.0), true)
	_guardar("ambiente_fogo", _estalos(4.0), true)
	_guardar("tambor", _caixa(), true)
	_guardar("tema_falho", _viola(false), false)
	_guardar("tema_inteiro", _viola(true), false)

func _guardar(nome: String, a: PackedFloat32Array, volta: bool) -> void:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TAXA
	var b := PackedByteArray()
	b.resize(a.size() * 2)
	for i in a.size():
		b.encode_s16(i * 2, int(clampf(a[i], -1.0, 1.0) * 32000.0))
	w.data = b
	if volta:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = a.size()
	_trinco.lock()
	_sons[nome] = w
	_trinco.unlock()

func _vazio(seg: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(seg * TAXA))
	return a

## Ruido filtrado com envelope: base de golpe, passo, vento de arma.
func _ruido(a: PackedFloat32Array, de: float, dura: float, forca: float, corte0: float, corte1: float, ataque := 0.004, grave := 0.0) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([de, dura, corte0, a.size()])
	var y := 0.0
	var z := 0.0
	var n := int(dura * TAXA)
	var o := int(de * TAXA)
	for i in n:
		if o + i >= a.size():
			return
		var k := float(i) / n
		var c := lerpf(corte0, corte1, k)
		var q := 1.0 - exp(-TAU * c / TAXA)
		y += (r.randf_range(-1, 1) - y) * q
		z += (y - z) * (1.0 - exp(-TAU * maxf(grave, 1.0) / TAXA))
		a[o + i] += (y - (z if grave > 0.0 else 0.0)) * forca * minf(1.0, float(i) / (ataque * TAXA)) * pow(1.0 - k, 2.2) * 2.4

func _tom(a: PackedFloat32Array, de: float, dura: float, forca: float, f0: float, f1: float, harm := [1.0], cai := 2.5, ataque := 0.004, treme := 0.0) -> void:
	var n := int(dura * TAXA)
	var o := int(de * TAXA)
	var fase := 0.0
	for i in n:
		if o + i >= a.size():
			return
		var k := float(i) / n
		fase += TAU * lerpf(f0, f1, k) * (1.0 + treme * sin(i * 0.0021)) / TAXA
		var s := 0.0
		for h in harm.size():
			s += sin(fase * (h + 1)) * harm[h]
		a[o + i] += s * forca * minf(1.0, float(i) / (ataque * TAXA)) * pow(1.0 - k, cai)

## Corda dedilhada (Karplus-Strong): a viola.
func _corda(a: PackedFloat32Array, de: float, dura: float, f: float, forca: float, brilho := 0.5) -> void:
	var n := maxi(2, int(TAXA / f))
	var b := PackedFloat32Array()
	b.resize(n)
	var r := RandomNumberGenerator.new()
	r.seed = int(f * 100.0)
	var antes := 0.0
	for i in n:
		antes = lerpf(antes, r.randf_range(-1, 1), brilho)
		b[i] = antes
	var o := int(de * TAXA)
	var m := int(dura * TAXA)
	var p := 0
	for i in m:
		if o + i >= a.size():
			return
		var q := (p + 1) % n
		var s := b[p]
		b[p] = (b[p] + b[q]) * 0.4985
		p = q
		a[o + i] += s * forca * minf(1.0, float(m - i) / 900.0)

func _som(n: String) -> PackedFloat32Array:
	var a := _vazio({"lume": 3.2, "missao": 2.4, "nivel": 1.8, "morte": 2.6, "breu": 1.8, "mare": 4.0, "galope": 2.4, "uivo": 1.2, "grito": 1.1, "moda": 9.0, "desfaz": 1.4, "fole": 1.4, "anotar": 0.8, "revelar": 1.3, "clarao": 1.0, "magia": 0.7, "assobio": 0.9, "sopro": 1.2, "ronco": 0.9, "acender": 0.9}.get(n, 0.45))
	match n:
		"acerto":
			_ruido(a, 0, .13, .9, 2600, 300)
			_tom(a, 0, .12, .5, 150, 70)
		"acerto_forte":
			_ruido(a, 0, .22, 1.1, 3800, 260)
			_tom(a, 0, .22, .7, 130, 45)
			_tom(a, 0.01, .25, .12, 1250, 900, [1.0, .5])
		"apanhou":
			_ruido(a, 0, .18, .9, 1300, 160)
			_tom(a, 0, .20, .7, 110, 50)
		"vento":
			_ruido(a, 0, .26, .55, 600, 3200, .09, 300)
		"bloqueou":
			_tom(a, 0, .25, .35, 420, 380, [1, .6, .4])
			_ruido(a, 0, .10, .8, 1800, 400)
		"aparou":
			_tom(a, 0, .42, .35, 1480, 1440, [1, .5, .5, .3], 3.0)
			_tom(a, 0, .42, .20, 2210, 2190, [1, .3], 3.0)
			_ruido(a, 0, .05, .7, 5000, 1500)
		"quebrou":
			_ruido(a, 0, .40, 1.0, 2400, 150)
			_tom(a, 0, .35, .5, 200, 60)
		"rolar":
			_ruido(a, 0, .40, .55, 900, 250, .05)
		"passo":
			_ruido(a, 0, .12, .55, 1700, 500, .012, 250)
		"passo_laje":
			_ruido(a, 0, .05, .7, 2600, 700)
			_tom(a, 0, .05, .25, 210, 130)
		"flecha":
			_corda(a, 0, .22, 196, .5, .9)
			_ruido(a, 0.02, .25, .4, 4000, 1200, .02, 800)
		"acender":
			_ruido(a, 0, .85, .7, 350, 1500, .20, 80)
			_ruido(a, .1, .1, .5, 5000, 2000)
		"clarao":
			_ruido(a, 0, .9, .8, 5200, 250, .01, 60)
			_tom(a, 0, .9, .25, 880, 660, [1, .5, .25], 2.0)
		"magia":
			_tom(a, 0, .7, .25, 440, 620, [1, .4, .2], 2.0, .05)
			_ruido(a, 0, .5, .4, 900, 2600, .1, 300)
		"revelar":
			for i in 5:
				_tom(a, i * .12, .8, .13, 660 * pow(2.0, [0, 4, 7, 11, 14][i] / 12.0), 660 * pow(2.0, [0, 4, 7, 11, 14][i] / 12.0), [1, .3], 2.5, .02)
		"lume":
			_ruido(a, 0, 2.6, 1.0, 180, 1600, .5, 40)
			for i in 4:
				_tom(a, .3 + i * .16, 2.4, .16, SOL * 2 * pow(2.0, [0, 4, 7, 12][i] / 12.0), SOL * 2 * pow(2.0, [0, 4, 7, 12][i] / 12.0), [1, .5, .3, .15], 1.6, .08)
		"desfaz":
			_ruido(a, 0, 1.3, .5, 2600, 300, .1, 500)
			_tom(a, 0, 1.2, .10, 392, 294, [1, .3], 1.5, .1)
		"cai":
			_ruido(a, .05, .25, .9, 700, 100)
			_tom(a, .05, .2, .6, 90, 45)
		"pegar":
			_tom(a, 0, .10, .22, 520, 560, [1, .4])
			_tom(a, .08, .16, .22, 780, 800, [1, .4])
		"clique":
			_ruido(a, 0, .03, .5, 3500, 1500)
		"anotar":
			_corda(a, 0, .7, SOL * 3, .4)
			_corda(a, .12, .6, SOL * 4, .4)
		"missao":
			for i in 5:
				_corda(a, i * .13, 1.8, SOL * 2 * pow(2.0, [0, 4, 7, 10, 12][i] / 12.0), .42, .7)
		"nivel":
			for i in 6:
				_corda(a, i * .09, 1.2, SOL * 2 * pow(2.0, [0, 2, 4, 7, 9, 12][i] / 12.0), .42, .8)
		"morte":
			_tom(a, 0, 2.5, .35, 130, 55, [1, .5, .3], 1.4, .02)
			_ruido(a, 0, 2.2, .5, 500, 80, .1)
		"breu":
			_ruido(a, 0, 1.7, .9, 900, 90, .5)
			_tom(a, 0, 1.7, .22, 62, 46, [1, .6], 1.0, .4)
		"mare":
			_ruido(a, 0, 3.9, 1.0, 160, 900, 1.6, 40)
			_tom(a, .4, 3.4, .22, 55, 74, [1, .7, .4], .8, 1.2)
		"galope":
			for i in 12:
				var t := (i / 3) * .56 + [0.0, .13, .27][i % 3] as float
				_ruido(a, t, .09, 1.0, 1900, 300)
				_tom(a, t, .08, .5, 170, 80)
		"pancada":
			_ruido(a, 0, .42, 1.3, 1600, 90)
			_tom(a, 0, .4, .8, 85, 35)
		"chocalho":
			for i in 16:
				_ruido(a, i * .026, .024, .55, 8000, 5000, .003, 2500)
		"ronco":
			for i in 3:
				_tom(a, i * .24, .28, .30, 88, 70, [1, .9, .8, .6, .5, .3], 1.0, .02, .06)
				_ruido(a, i * .24, .24, .45, 700, 350, .03)
		"uivo":
			_tom(a, 0, 1.1, .30, 330, 250, [1, .45, .2], 1.1, .12, .02)
		"grito":
			_tom(a, 0, 1.0, .30, 210, 130, [1, .9, .7, .6, .4, .3], 1.0, .03, .09)
			_ruido(a, 0, .9, .5, 1500, 500, .05)
		"sopro":
			_ruido(a, 0, 1.1, .7, 260, 950, .45, 120)
		"assobio":
			_tom(a, 0, .34, .25, 1400, 2100, [1.0], .6, .03)
			_tom(a, .40, .44, .25, 2100, 1300, [1.0], .9, .03)
		"fole":
			_tom(a, 0, 1.2, .16, SOL * 4, SOL * 4, [1, .7, .6, .5, .3, .2], .8, .12, .004)
			_tom(a, 0, 1.2, .12, SOL * 5, SOL * 5, [1, .7, .6, .4, .3], .8, .12, .004)
		"moda":
			_tocar_tema(a, 0.0, true, .30, 1.0, 16)
	return a

func _ar(seg: float, corte: float, forca: float) -> PackedFloat32Array:
	var a := _vazio(seg)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var y := 0.0
	var n := a.size()
	for i in n:
		var k := float(i) / n
		var c := corte * (1.0 + .55 * sin(k * TAU) + .30 * sin(k * TAU * 3.0))
		y += (r.randf_range(-1, 1) - y) * (1.0 - exp(-TAU * c / TAXA))
		a[i] = y * forca * 2.6 * (.75 + .25 * sin(k * TAU * 2.0 + 1.0))
	return _emendar(a)

func _grilos(seg: float) -> PackedFloat32Array:
	var a := _vazio(seg)
	for g in 3:
		var f: float = [3100.0, 3700.0, 2650.0][g]
		var t: float = g * .21
		while t < seg - .3:
			for i in 4:
				_tom(a, t + i * .034, .026, .10, f, f, [1.0], 1.0, .004)
			t += [.52, .83, 1.21][g]
	return a

func _estalos(seg: float) -> PackedFloat32Array:
	var a := _ar(seg, 260.0, 0.22)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in 34:
		_ruido(a, r.randf() * (seg - .1), r.randf_range(.008, .03), r.randf_range(.2, .9), 5200, 1800, .001, 600)
	return a

## Caixa de folia: percussao da luta.
func _caixa() -> PackedFloat32Array:
	var t := .5 * 60.0 / 112.0
	var a := _vazio(t * 16)
	for i in 16:
		if i in [0, 6, 8, 14]:
			_tom(a, i * t, .26, .8, 95, 52, [1, .4])
			_ruido(a, i * t, .05, .5, 900, 300)
		if i in [4, 12, 3, 11]:
			_ruido(a, i * t, .12, .55 if i in [4, 12] else .25, 3800, 1200, .002, 400)
		_ruido(a, i * t, .03, .12, 7000, 4000, .002, 2500)
	return a

func _viola(inteira: bool) -> PackedFloat32Array:
	var a := _vazio(27.0)
	_tocar_tema(a, 0.2, inteira, .34, 1.0, TEMA.size())
	return a

func _tocar_tema(a: PackedFloat32Array, de: float, inteira: bool, forca: float, passo: float, quantas: int) -> void:
	var t := de
	var meio := .5 * 60.0 / 92.0 * passo
	for i in quantas:
		var n: Array = TEMA[i]
		if n[1] == 0:
			continue
		var g: int = n[0]
		var oit := floori(g / 7.0)
		var semi: int = ESCALA[posmod(g, 7)] + oit * 12
		var f := SOL * 2.0 * pow(2.0, semi / 12.0)
		if inteira or i not in FALTAM:
			_corda(a, t, 1.9, f, forca, .75)
			_corda(a, t + .012, 1.9, f * 2.004, forca * .45, .85)    # o par de cordas da viola
		if int(round((t - de) / meio)) % 4 == 0 and (inteira or i % 3 != 1):
			_corda(a, t, 2.4, SOL * [1.0, 1.0, 1.335, .89][(i / 4) % 4], forca * .8, .45)
		t += n[1] * meio

## Faz o fim encontrar o comeco, para a volta nao estalar.
func _emendar(a: PackedFloat32Array) -> PackedFloat32Array:
	var n := 2400
	var m := a.size() - n
	for i in n:
		a[i] = lerpf(a[m + i], a[i], float(i) / n)
	return a.slice(0, m)

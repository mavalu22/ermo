class_name Bicho
extends Boneco
## Corpo de bicho ou de assombro: mesmas ordens de Boneco (vel, tocar, ritmo), outro esqueleto e outros gestos.

## corpo: altura, avanco, inclina, giro, tomba | tronco: inclina, giro | pescoco: inclina, giro | cabeca: inclina, queixo
## patas (frente esquerda, frente direita, tras esquerda, tras direita): frente, dobra | rabo: inclina, giro. Inclina positivo abaixa a frente.
const CAMPO := {q = 0, t = 5, p = 7, c = 9, fe = 11, fd = 13, te = 15, td = 17, r = 19}
const N := 21
## nome: [duracao, acerto de, acerto ate, [[momento, pose], ...]]
const GESTO4 := {
	"bote": [1.5, .58, .74, [[0, {}], [.40, {q = [-.16, -.10, 10], p = [18], c = [-16, 6], fe = [34, 44], fd = [34, 44], te = [26, 46], td = [26, 46], r = [-10]}], [.54, {q = [-.18, -.14, 8], p = [20], c = [-18, 10], fe = [36, 50], fd = [36, 50], te = [30, 54], td = [30, 54]}], [.66, {q = [.22, .55, -16], p = [-6], c = [10, 34], fe = [72, 30], fd = [66, 34], te = [-58, 10], td = [-54, 14]}], [.80, {q = [-.06, .25, 6], p = [10], c = [4, 8], fe = [20, 24], fd = [16, 20], te = [10, 30], td = [14, 30]}], [1, {}]]],
	"mordida": [.9, .46, .62, [[0, {}], [.34, {p = [-14, 18], c = [8, 18]}], [.54, {q = [0, .16, 5], p = [26, -16], c = [-6, 30]}], [.66, {q = [0, .12, 5], p = [24, -20], c = [2, 2]}], [1, {}]]],
	"dentada": [.95, .50, .66, [[0, {}], [.22, {p = [10, 24], c = [12, 10]}], [.40, {p = [14, -24], c = [12, 10]}], [.58, {q = [.02, .18, -8], p = [-22, 20], c = [-18, 26]}], [1, {}]]],
	"raspar": [1.0, 1, 1, [[0, {}], [.15, {q = [-.02, -.04, 5], p = [18], c = [14, 8], fe = [40, 60]}], [.38, {q = [-.02, 0, 5], p = [18], c = [14, 8], fe = [-26, 6]}], [.55, {q = [-.02, -.04, 5], p = [18], c = [14, 8], fe = [42, 62]}], [.80, {q = [-.02, 0, 5], p = [18], c = [14, 8], fe = [-28, 6]}], [1, {p = [16], c = [12, 4]}]]],
	"abraco": [2.6, .60, .70, [[0, {}], [.18, {q = [.16, -.34, -66], t = [-8], p = [26], c = [22], fe = [34, 10], fd = [34, 10], te = [58, 20], td = [58, 20], r = [34]}], [.56, {q = [.18, -.36, -70], t = [-8], p = [28], c = [24], fe = [64, 4], fd = [64, 4], te = [60, 20], td = [60, 20], r = [38]}], [.64, {q = [.06, .22, -50], t = [10], p = [30], c = [16], fe = [84, 62], fd = [84, 62], te = [40, 24], td = [40, 24], r = [26]}], [.80, {q = [.04, .20, -46], t = [10], p = [30], c = [16], fe = [80, 70], fd = [80, 70], te = [38, 24], td = [38, 24], r = [26]}], [1, {}]]],
	"em_pe": [.7, 1, 1, [[0, {}], [1, {q = [.18, -.36, -70], t = [-8], p = [28], c = [24], fe = [64, 4], fd = [64, 4], te = [60, 20], td = [60, 20], r = [38]}]]],
	"patada": [1.0, .50, .66, [[0, {}], [.36, {q = [0, 0, -8, 16], fe = [60, 70], p = [0, 16]}], [.58, {q = [-.03, .12, 6, -26], fe = [62, -6], p = [6, -22]}], [1, {}]]],
	"fucada": [1.1, .52, .68, [[0, {}], [.40, {q = [-.06, -.08, 10], p = [24], c = [26, 4]}], [.60, {q = [.05, .24, -12], p = [-24], c = [-26, 20]}], [1, {}]]],
	"espojar": [2.6, .45, .80, [[0, {}], [.30, {q = [-.34, 0, 0, 0, 34], fe = [40, 80], fd = [40, 80], te = [30, 80], td = [30, 80]}], [.48, {q = [-.62, 0, 0, 0, 180], fe = [30, 60], fd = [30, 60], te = [20, 60], td = [20, 60], p = [-20]}], [.70, {q = [-.62, 0, 0, 0, 380], fe = [40, 70], fd = [40, 70], te = [30, 70], td = [30, 70]}], [.80, {q = [-.50, 0, 0, 0, 372], fe = [50, 90], fd = [50, 90], te = [40, 90], td = [40, 90]}], [1, {q = [0, 0, 0, 0, 360]}]]],
	"coice": [1.1, .50, .66, [[0, {}], [.36, {q = [-.10, 0, -10], te = [34, 64], td = [34, 64], p = [-6]}], [.56, {q = [.10, .10, 26], te = [-86, -4], td = [-80, 0], fe = [-16, 6], fd = [-16, 6], p = [26], r = [-40]}], [.70, {q = [.06, .06, 16], te = [-50, 20], td = [-46, 24], p = [16]}], [1, {}]]],
	"empinar": [2.2, .66, .78, [[0, {}], [.28, {q = [.34, -.30, -50], t = [-6], p = [20], fe = [58, 92], fd = [72, 70], te = [44, 14], td = [44, 14], r = [20]}], [.58, {q = [.40, -.34, -56], t = [-6], p = [22], fe = [72, 70], fd = [58, 92], te = [48, 14], td = [48, 14], r = [22]}], [.68, {q = [-.10, .20, 10], p = [14], fe = [22, 16], fd = [22, 16], te = [-10, 20], td = [-10, 20]}], [.84, {q = [-.08, .16, 8], p = [12], fe = [18, 20], fd = [18, 20]}], [1, {}]]],
	"relinchar": [1.8, .60, .72, [[0, {}], [.35, {q = [-.03, -.06, 4], p = [30], fe = [10, 8]}], [.62, {q = [.04, .04, -10], p = [-30], fe = [12, 30]}], [.80, {q = [.02, .04, -8], p = [-26, 10]}], [1, {}]]],
	"dobrar": [2.0, 1, 1, [[0, {}], [.5, {q = [-.36, .10, 18], p = [22], fe = [40, 110], fd = [34, 110], te = [10, 20], td = [10, 20]}], [1, {q = [-.74, .04, 0], p = [30, 12], c = [10], fe = [60, 130], fd = [52, 130], te = [66, 120], td = [60, 120], r = [10]}]]],
	"apanhar": [.42, 1, 1, [[0, {}], [.24, {q = [-.05, -.12, -8, 10, 5], p = [-18, 16], c = [10, 20]}], [1, {}]]],
	"aberto": [.9, 1, 1, [[0, {}], [.3, {q = [-.16, -.04, 12, 4, 8], p = [34, 8], c = [10, 10], fe = [30, 70], fd = [10, 30], te = [16, 40], td = [4, 16]}], [1, {q = [-.18, -.04, 14, 4, 9], p = [38, 10], c = [10, 10], fe = [32, 76], fd = [12, 34], te = [18, 44], td = [6, 18]}]]],
	"cair": [1.1, 1, 1, [[0, {}], [.35, {q = [-.25, 0, 8, 4, 24], p = [30, 10], fe = [34, 80], fd = [20, 60], te = [20, 60], td = [10, 40]}], [.8, {q = [-.62, 0, 0, 6, 84], p = [10, 20], fe = [26, 30], fd = [14, 20], te = [-14, 30], td = [-22, 24]}], [1, {q = [-.64, 0, 0, 6, 88], p = [8, 24], c = [6, 8], fe = [24, 26], fd = [12, 18], te = [-16, 26], td = [-24, 20]}]]],
	"pastar": [3.0, 1, 1, [[0, {}], [.2, {p = [66], c = [-4], q = [0, 0, 3]}], [.5, {p = [68, 8], c = [4, 10], q = [0, 0, 3]}], [.8, {p = [66, -6], c = [-4], q = [0, 0, 3]}], [1, {}]]],
}
const GESTO_COBRA := {"bote": [1.9, .72, .82], "mordida": [.8, .5, .66], "apanhar": [.4, 1, 1], "aberto": [.9, 1, 1], "cair": [1.0, 1, 1], "avisar": [2.0, 1, 1]}
const GESTO_VULTO := {"sorvo": [4.2, .22, .95], "atravessar": [1.9, .60, .80], "apanhar": [.4, 1, 1], "aberto": [.9, 1, 1], "cair": [1.2, 1, 1], "chamado": [1.8, .5, .6], "estouro": [1.6, .86, .94]}

static var fichas: Dictionary = {}
var tipo := ""
var modelo := ""
var alto := 1.0
var comp := 1.0
var enrolada := 0.0                         ## cobra: 0 esticada, 1 enrolada de cabeca erguida
var bravo := 0.0                            ## orelhas, rabo e chocalho
var _b: PackedFloat32Array
var _o := {}                                ## nome do osso -> indice
var _ondas := randf() * 10.0

func _init(qual := "guara") -> void:
	if fichas.is_empty():
		fichas = Dados.ler_json("res://gerado/figuras/ossos.json").bichos
	modelo = qual
	var f: Dictionary = fichas[{"leitao": "queixada"}.get(qual, qual)]
	tipo = f.tipo
	alto = f.alt
	comp = f.comp
	_b.resize(N)
	_erguer(f.ossos, {"leitao": "queixada"}.get(qual, qual))
	for i in f.ossos.size():
		_o[f.ossos[i][0]] = i
	corpo.custom_aabb = AABB(Vector3(-2.2, -.4, -2.2), Vector3(4.4, 3.8, 4.4))

func tempos(nome: String) -> Array:
	var g: Dictionary = GESTO4 if tipo == "quatro" else GESTO_COBRA if tipo == "cobra" else GESTO_VULTO
	return g.get(nome, [1.0, 1.0, 1.0])

func tem_gesto(nome: String) -> bool:
	return (GESTO4 if tipo == "quatro" else GESTO_COBRA if tipo == "cobra" else GESTO_VULTO).has(nome)

func tocar(nome: String, prende := false, comeco := 0.0) -> void:
	gesto = nome
	_t = comeco * tempos(nome)[0]
	_avisado = false
	_prende = prende

func momento() -> float:
	return clampf(_t / tempos(gesto)[0], 0, 1) if gesto else 0.0

func avancar(dt: float) -> void:
	_respira += dt
	_ondas += dt * (1.0 + Vector2(vel.x, vel.z).length() * 2.2)
	var v := Vector2(vel.x, vel.z).length()
	if gesto:
		_t += dt * ritmo
	match tipo:
		"quatro":
			_quatro(dt, v)
		"cobra":
			_cobra(v)
		"vulto":
			_vulto(dt, v)
	if gesto:
		var t := tempos(gesto)
		var k := clampf(_t / t[0], 0, 1)
		if not _avisado and k >= t[1] and t[1] < 1:
			_avisado = true
			acertar.emit(gesto)
		if k >= 1.0 and not _prende:
			var n := gesto
			gesto = ""
			terminou.emit(n)

# ---------------------------------------------------------------- de quatro
func _quatro(dt: float, v: float) -> void:
	var galopa := smoothstep(alto * 3.0, alto * 4.4, v)
	_fase = fposmod(_fase + v * dt / (alto * lerpf(1.5, 3.4, galopa)), 1.0)
	var p := PackedFloat32Array()
	p.resize(N)
	var forca := clampf(v / (alto * 0.9), 0, 1) * (-1.0 if vel.z > 0.3 and absf(vel.z) > absf(vel.x) else 1.0)
	var amp := lerpf(24.0, 44.0, galopa)
	var ar := sin(_respira * 1.6)
	p[7] = ar * 1.2 - 4.0 * bravo
	p[5] = ar * 0.6
	p[19] = sin(_respira * 1.1) * 3.0 + bravo * -14.0
	p[20] = sin(_respira * 2.3) * 9.0
	if absf(forca) > 0.01:
		var i := 0
		for f: float in [0.0, 0.5, 0.5, 0.0]:             # trote: as patas cruzadas andam juntas
			var g: float = [0.0, 0.12, 0.55, 0.45][i]       # galope: as da frente e as de tras quase juntas
			var a := (_fase + lerpf(f, g, galopa)) * TAU
			p[11 + i * 2] = sin(a) * amp * forca
			p[12 + i * 2] = (maxf(0.0, cos(a)) * lerpf(46.0, 80.0, galopa) + 4.0) * absf(forca)
			i += 1
		p[0] = (absf(sin(_fase * TAU)) * lerpf(.018, .07, galopa) - .01) * alto * absf(forca)
		p[2] = sin(_fase * TAU + 0.9) * lerpf(1.2, 8.0, galopa) * absf(forca)
		p[5] += sin(_fase * TAU + 2.2) * lerpf(0.5, 9.0, galopa) * absf(forca)
		p[7] += sin(_fase * TAU * 2.0) * lerpf(2.5, 6.0, galopa) * absf(forca) + 5.0 * galopa
		p[19] -= 22.0 * galopa
	p[3] += clampf(rad_to_deg(atan2(-vel.x, maxf(absf(vel.z), .01))), -40, 40) * clampf(v, 0, 1) * 0.4
	p[7] -= olhar.y * 0.6
	p[8] += olhar.x * 0.6
	var rapido := 12.0
	if gesto and GESTO4.has(gesto):
		rapido = 20.0
		p = _do_gesto(gesto, momento(), p, v)
	if absf(_b[4] - p[4]) > 200.0:
		_b[4] -= 360.0 * signf(_b[4] - p[4])
	var m := 1.0 - exp(-dt * rapido)
	for i in N:
		_b[i] = lerpf(_b[i], p[i], m)
	var e := esqueleto
	e.set_bone_pose_position(0, e.get_bone_rest(0).origin + Vector3(0, _b[0] * _esc(), _b[1] * _esc()))
	e.set_bone_pose_rotation(0, _q(_b[2], _b[3], _b[4]))
	e.set_bone_pose_rotation(1, _q(_b[5] * .5, _b[6] * .5, 0))
	e.set_bone_pose_rotation(2, _q(_b[5] * .5, _b[6] * .5, 0))
	e.set_bone_pose_rotation(3, _q(_b[7], _b[8], 0))
	e.set_bone_pose_rotation(4, _q(_b[9], _b[8] * .3, 0))
	e.set_bone_pose_rotation(5, _q(_b[10], 0, 0))
	for i in 4:
		var o := 6 + i * 3
		var tras := 1.0 if i < 2 else -0.6
		e.set_bone_pose_rotation(o, _q(-_b[11 + i * 2] - (_b[12 + i * 2] * .34 if i >= 2 else 0.0), 0, 0))
		e.set_bone_pose_rotation(o + 1, _q(_b[12 + i * 2] * absf(tras) * (1.0 if i < 2 else 1.25), 0, 0))
		e.set_bone_pose_rotation(o + 2, _q((_b[11 + i * 2] - _b[12 + i * 2] * 0.55) * 0.5, 0, 0))
	e.set_bone_pose_rotation(18, _q(_b[19], _b[20], 0))
	e.set_bone_pose_rotation(19, _q(_b[19] * .7, _b[20] * 1.4, 0))

## Os gestos foram desenhados para um bicho de 0,75 m de cernelha.
func _esc() -> float:
	return alto / 0.75

func _do_gesto(nome: String, k: float, base: PackedFloat32Array, v: float) -> PackedFloat32Array:
	var qs: Array = GESTO4[nome][3]
	var i := 0
	while i < qs.size() - 2 and k > qs[i + 1][0]:
		i += 1
	var a := _com(qs[i][1], base)
	var b := _com(qs[i + 1][1], base)
	var t := clampf((k - qs[i][0]) / maxf(qs[i + 1][0] - qs[i][0], 0.001), 0, 1)
	t = t * t * (3.0 - 2.0 * t)
	for j in N:
		a[j] = lerpf(a[j], b[j], t)
	if v > alto * 1.2 and nome in ["mordida", "dentada", "fucada", "apanhar"]:
		for j in range(11, 19):             # correndo, as patas continuam o passo
			a[j] = base[j]
	return a

func _com(d: Dictionary, base: PackedFloat32Array) -> PackedFloat32Array:
	var r := base.duplicate()
	for c: String in d:
		var o: int = CAMPO[c]
		for i in d[c].size():
			r[o + i] = d[c][i]
	return r

# ---------------------------------------------------------------- cobra
var _bote := 0.0
var _ergue := 0.0

func _cobra(v: float) -> void:
	var e := esqueleto
	var n := _o.size()
	var passo := comp / n
	var k := momento()
	var quer_ergue := enrolada
	var quer_bote := 0.0
	var cai := 0.0
	match gesto:
		"bote":
			quer_ergue = 1.25 if k < .70 else 0.35
			quer_bote = 1.0 if k > .70 and k < .90 else -0.35 if k < .70 else 0.0
		"mordida":
			quer_bote = 0.6 if k > .45 and k < .7 else 0.0
		"aberto", "cair":
			cai = 1.0
			quer_ergue = 0.0
	_ergue = lerpf(_ergue, quer_ergue, 0.16)
	_bote = lerpf(_bote, quer_bote, 0.45)
	var rolo := clampf(_ergue, 0, 1)
	var pra_frente := maxf(_bote, 0.0)
	var p := PackedVector3Array()
	p.resize(n + 1)
	for i in n + 1:
		# esticada, ondulando no chao
		var reto := Vector3(sin(_ondas * 3.0 - i * 0.85) * lerpf(.03, .075, minf(v * 1.6, 1.0)) * minf(i * .4, 1.0), .045, -i * passo + comp * .3)
		# enrolada: do quinto gomo em diante, uma espiral deitada; antes dele, o pescoco em S
		var a := (i - 5) * 0.92
		var r := .13 + .012 * maxf(i - 5, 0)
		var espira := Vector3(cos(a) * r, .045 + .028 * maxf(0.0, 4.0 - absf(i - 6)) * .5, sin(a) * r)
		if i < 5:
			var u := i / 5.0
			espira = Vector3(0, lerpf(.40, .08, u) * maxf(_ergue, .2), lerpf(.16, .0, u) + sin(u * PI) * -.13).lerp(Vector3(.13, .06, 0), u * u)
		p[i] = reto.lerp(espira, rolo)
		p[i] += Vector3(0, -.14 * pra_frente * rolo if i < 4 else 0.0, pra_frente * .95 * maxf(0.0, 1.0 - i / 6.0))
	for i in n:                             # os gomos nao esticam, a nao ser um pouco no bote
		var d := p[i + 1] - p[i]
		p[i + 1] = p[i] + d.normalized() * passo * (1.0 + pra_frente * .5 if i < 6 else 1.0)
	for i in n:
		var f := (p[i] - p[i + 1]).normalized()
		var cima := Vector3.UP if absf(f.y) < .95 else Vector3.FORWARD
		var base := Basis.looking_at(-f, cima)
		var pos := p[i]
		if i == 0 and rolo > .3:
			base = base.slerp(Basis(), .75)   # a cabeca olha para a frente, nao para cima
		if i >= n - 2:
			base = base.rotated(base.y, sin(_respira * 70.0) * .4 * bravo)
			pos.y += .05 * bravo * rolo
		if cai > 0.0:
			base = base.rotated(f, PI * minf(k * 2.0, 1.0))
		e.set_bone_pose_position(i, pos)
		e.set_bone_pose_rotation(i, base.get_rotation_quaternion())

# ---------------------------------------------------------------- vulto
var _denso := 0.0

func _vulto(dt: float, v: float) -> void:
	var e := esqueleto
	var k := momento()
	var flutua := sin(_respira * 1.7) * .07
	var inclina := clampf(v * 7.0, 0, 26)
	var bra := [18.0, 12.0]                  # para a frente, para o lado
	var encolhe := 0.0
	match gesto:
		"sorvo":
			bra = [96.0, 6.0]
			inclina = 12.0
		"atravessar":
			encolhe = smoothstep(0.0, .45, k) * (1.0 - smoothstep(.56, .64, k))
			bra = [40.0, -24.0] if k < .56 else [120.0, 20.0]
			inclina = -14.0 if k < .56 else 46.0
		"apanhar":
			inclina = -20.0
		"aberto":
			inclina = 34.0
			bra = [10.0, 4.0]
			flutua -= .35 * minf(k * 3.0, 1.0)
		"cair":
			flutua -= .9 * k
			inclina = 50.0 * k
		"chamado", "estouro":
			encolhe = sin(k * PI * 6.0) * .2
	_denso = lerpf(_denso, encolhe, 1.0 - exp(-dt * 9.0))
	e.set_bone_pose_position(0, e.get_bone_rest(0).origin + Vector3(0, flutua - .12 * _denso, 0))
	e.set_bone_pose_rotation(0, e.get_bone_pose_rotation(0).slerp(_q(inclina, 0, sin(_respira * 1.1) * 3.0), 1.0 - exp(-dt * 8.0)))
	e.set_bone_pose_scale(0, Vector3.ONE * (1.0 - .22 * _denso))
	e.set_bone_pose_rotation(2, _q(-inclina * .5 + sin(_respira * .9) * 5.0, olhar.x, 0))
	for l in 2:
		var s := 1.0 if l == 0 else -1.0
		var alvo := _membro(bra[0] + sin(_respira * 1.3 + l) * 5.0, (bra[1] + sin(_respira * 1.5 + l * 2.0) * 4.0) * s)
		e.set_bone_pose_rotation(3 + l * 2, e.get_bone_pose_rotation(3 + l * 2).slerp(alvo, 1.0 - exp(-dt * 10.0)))
		e.set_bone_pose_rotation(4 + l * 2, _q(-14.0 - sin(_respira * 2.0 + l) * 6.0, 0, 0))
	e.set_bone_pose_rotation(7, _q(inclina * .7 + sin(_ondas * 1.6) * 9.0, 0, sin(_ondas * 1.2) * 6.0))
	e.set_bone_pose_rotation(8, _q(inclina * .6 + sin(_ondas * 1.6 - .8) * 15.0, 0, sin(_ondas * 1.2 - .8) * 10.0))

func segurar(_osso: String, _nome: String, _pos := Vector3.ZERO, _giro := Vector3.ZERO) -> MeshInstance3D:
	return null

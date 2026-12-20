class_name Chama
extends Boneco
## Um fogo que anda: so chama e luz, sem corpo.

const TEMPOS := {"estouro": [1.6, .75, .95], "chamado": [1.8, 1, 1], "apanhar": [.35, 1, 1], "aberto": [.9, 1, 1], "cair": [.5, 1, 1]}
var luz := OmniLight3D.new()
var _f: GPUParticles3D
var _cor := Color.WHITE

func _init(cor := Color("#7fb8ff")) -> void:
	_cor = cor
	_f = Acoes._fogo(0.26)
	_f.amount = 20
	var p := _f.process_material.duplicate() as ParticleProcessMaterial
	var g := Gradient.new()
	g.set_color(0, Color(cor.r * 3.0, cor.g * 3.0, cor.b * 4.0, .9))
	g.set_color(1, Color(cor.r * .2, cor.g * .2, cor.b * .6, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	gt.use_hdr = true
	p.color_ramp = gt
	_f.process_material = p
	_f.position.y = 1.2
	add_child(_f)
	luz.light_color = cor
	luz.omni_range = 9.0
	luz.light_energy = 3.0
	luz.position.y = 1.4
	add_child(luz)

func tempos(nome: String) -> Array:
	return TEMPOS.get(nome, [1.0, 1.0, 1.0])

func tem_gesto(nome: String) -> bool:
	return TEMPOS.has(nome)

func tocar(nome: String, prende := false, comeco := 0.0) -> void:
	gesto = nome
	_t = comeco * tempos(nome)[0]
	_avisado = false
	_prende = prende

func momento() -> float:
	return clampf(_t / tempos(gesto)[0], 0, 1) if gesto else 0.0

func avancar(dt: float) -> void:
	_respira += dt
	position.y = sin(_respira * 1.9) * 0.14
	var brilho := 1.0
	var tam := 0.26
	if gesto:
		_t += dt * ritmo
		var k := momento()
		match gesto:
			"chamado":
				brilho = 0.15 if fmod(k * 3.0, 1.0) < 0.35 else 1.5
			"estouro":
				tam = 0.26 + 0.5 * k
				brilho = 1.0 + k * 4.0
			"cair":
				tam = 0.8
				brilho = 6.0 * (1.0 - k)
		if k >= 1.0 and not _prende:
			var n := gesto
			gesto = ""
			terminou.emit(n)
	luz.light_energy = 3.0 * brilho
	_f.scale = Vector3.ONE * tam

func cores(_c1: Color, _c2: Color, _p := Color.WHITE) -> Boneco:
	return self

func efeito(_nome: String, _v: float) -> void:
	pass

func segurar(_osso: String, _nome: String, _pos := Vector3.ZERO, _giro := Vector3.ZERO) -> MeshInstance3D:
	return null

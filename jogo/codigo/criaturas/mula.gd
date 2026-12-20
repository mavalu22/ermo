class_name Mula
extends Criatura
## Grande Assombro dos Campos. Corre para a luz mais forte: primeiro os lampioes da encruzilhada, depois a candeia.

signal mudou_de_fase(f: int)
signal parou                                 ## a vida acabou: e a hora de dizer o nome
signal bateu_no_lampiao(i: int)

var fase := 1
var lampioes: Array[Dictionary] = []        ## {onde, aceso, gasto}
var tem_nome := false                       ## as tres pistas reunidas
var levanta_com := 0.30
var _alvo_da_corrida := Vector3.INF
var _rastro := 0.0
var _fogo: GPUParticles3D
var _luz := OmniLight3D.new()
var _relincho_azul := 0.0
var _volta := Vector3.INF                   ## para onde galopa antes de investir de novo
var _volta_ha := 0.0

func _ready() -> void:
	super()
	corda = 70.0
	var b := boneco as Bicho
	var a := BoneAttachment3D.new()
	a.bone_name = "pescoco"
	b.esqueleto.add_child(a)
	_fogo = Acoes._fogo(0.30)
	_fogo.amount = 30
	_fogo.position = Vector3(0, 0.44, 0.36)
	a.add_child(_fogo)
	_luz.light_color = Color("#ff8a3a")
	_luz.omni_range = 16.0
	_luz.light_energy = 6.0
	_luz.position = Vector3(0, 0.8, 0.5)
	a.add_child(_luz)

func _pedir_vez() -> bool:
	_na_vez[self] = INF
	return true

func _serve(g: Dictionary) -> bool:
	match g.nome:
		"Galope Aceso":
			return fase < 3
		"Coice de Ferradura":
			return fase < 3 or _atras()
		"Relincho sem Boca":
			return vida < vida_max * 0.9
	return g.get("fase", 1) <= fase

func _atras() -> bool:
	var f := Vector3(-sin(boneco.rotation.y), 0, -cos(boneco.rotation.y))
	return f.dot((_jog.global_position - global_position).normalized()) < -0.35

func _escolher_golpe(longe: float) -> Dictionary:
	if fase == 1 and _lampiao_aceso() >= 0 and _esperas.get("Galope Aceso", 0.0) <= 1.5:
		return dados.golpes[0]
	return super(longe)

## Nas duas primeiras fases ela nao para na frente de ninguem: galopa em volta, abre distancia e volta correndo.
func _aproximar(d: Vector3, longe: float) -> void:
	if fase >= 3:
		super(d, longe)
		return
	if _volta == Vector3.INF and longe < 9.0 and _esperas.get("Galope Aceso", 0.0) <= 0.3:
		var a := atan2(-d.z, -d.x) + _sorte.randf_range(-1.1, 1.1)
		_volta = casa.lerp(_jog.global_position, 0.7) + Vector3(cos(a), 0, sin(a)) * _sorte.randf_range(11.0, 15.0)
		_volta_ha = 0.0
	if _volta != Vector3.INF:
		var v := _volta - global_position
		v.y = 0
		_volta_ha += get_physics_process_delta_time()
		var g := _escolher_golpe(longe)
		if g.get("nome", "") == "Coice de Ferradura" and _atras() and _pedir_vez():
			_comecar(g)                     # quem corre atras leva o coice
			return
		if v.length() < 2.0 or _volta_ha > 2.2 or longe > 12.0:
			_volta = Vector3.INF
			_esperas["Galope Aceso"] = minf(_esperas.get("Galope Aceso", 0.0), 0.25)
			return
		_encarar(v)
		_anda = v.normalized() * dados.corrida
		return
	super(d, longe)

## Indice do lampiao aceso mais proximo, ou -1.
func _lampiao_aceso() -> int:
	var melhor := -1
	var m := 60.0
	for i in lampioes.size():
		if lampioes[i].aceso and not lampioes[i].gasto and lampioes[i].onde.distance_to(global_position) < m:
			m = lampioes[i].onde.distance_to(global_position)
			melhor = i
	return melhor

func _golpeando(d: Vector3, longe: float) -> void:
	var i := _lampiao_aceso()
	if _golpe.nome == "Galope Aceso" and fase == 1 and i >= 0:
		var p: Vector3 = lampioes[i].onde - global_position
		_alvo_da_corrida = lampioes[i].onde
		super(p, p.length())
		return
	_alvo_da_corrida = Vector3.INF
	if _golpe.nome == "Coice de Ferradura":
		if boneco.gesto != "coice":
			super(d, longe)
			return
		var t := boneco.tempos("coice")
		var k := boneco.momento()
		if k < t[1] * 0.7:                  # vira as ancas para quem esta perto: e esse o aviso
			_rumo = atan2(d.x, d.z)
			boneco.rotation.y = lerp_angle(boneco.rotation.y, _rumo, 0.12)
		if k >= t[1] and k <= t[2] and not _bateu and longe < _golpe.alcance + raio and Vector3(-sin(boneco.rotation.y), 0, -cos(boneco.rotation.y)).dot(d.normalized()) < -0.2:
			_bateu = true
			_bater()
		return
	if _golpe.nome == "Relincho sem Boca":
		_relincho_azul = 1.0 if boneco.momento() < 0.6 else 0.0
	super(d, longe)

## Contra o jogador, passa dele uns metros e para; contra um lampiao, vai ate bater.
func _investir(d: Vector3) -> void:
	super(d)
	if _alvo_da_corrida != Vector3.INF:
		_investida.resta = d.length() + 3.0
	else:
		_investida.resta = minf(_golpe.investe, d.length() + 6.0)

func _investindo(d: Vector3, longe: float, dt: float) -> void:
	_volta = Vector3.INF
	super(d, longe, dt)
	_rastro -= dt
	if fase == 2 and _rastro <= 0.0:
		_rastro = 0.16
		var z := Zonas.por("rastro", global_position, 0.8, 3.0 if Acoes.chove() else 6.0)
		z.no = Node3D.new()
		get_parent().add_child(z.no)
		z.no.global_position = global_position
		z.no.add_child(Acoes._fogo(0.15))
	if _alvo_da_corrida != Vector3.INF:
		for i in lampioes.size():
			var l := lampioes[i]
			if l.aceso and not l.gasto and Vector2(l.onde.x - global_position.x, l.onde.z - global_position.z).length() < 1.7:
				l.gasto = true
				l.aceso = false
				bateu_no_lampiao.emit(i)
				_fim_da_corrida(false)
				abrir(3.0)
				efeitos.aplicar("Caido", 0.0, 5.0)
				return

func _tempo_passa(dt: float) -> void:
	super(dt)
	_relincho_azul = move_toward(_relincho_azul, 0.0, dt * 0.5)
	_luz.light_color = Color("#ff8a3a").lerp(Color("#4a7dff"), _relincho_azul)
	_luz.light_energy = (6.0 - 4.0 * _relincho_azul) * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.02))
	var f := 3 if vida < vida_max * 0.30 else 2 if vida < vida_max * 0.65 else 1
	if f > fase:
		fase = f
		mudou_de_fase.emit(f)

## No fim da vida ela nao cai: para e espera ouvir o nome.
func _vida_acabou() -> void:
	vida = 1.0
	fase = 3
	_interromper()
	efeitos.limpar()
	_mudar(CENA)
	boneco.ritmo = 1.0
	boneco.tocar("dobrar", true)
	parou.emit()

## Sem o nome, levanta com parte da vida e a ultima fase recomeca.
func levantar() -> void:
	vida = vida_max * levanta_com
	fase = 3
	boneco.parar_gesto()
	_mudar(PERSEGUE)

func apagar_fogo() -> void:
	_fogo.emitting = false
	create_tween().tween_property(_luz, "light_energy", 0.0, 2.0)
	set_physics_process(false)

class_name Mundo
extends Node3D
## Monta o Ermo: terreno, agua, casas, matas, capim, luzes e colisoes em volta de quem olha.

const CAPIM_N := 46000
var terreno: Terrain3D
var ceu := Ceu.new()
var pecas := Semeadura.new()
var matas := Semeadura.new()
var lampadas: Array[OmniLight3D] = []
var pronto := false
var mat_objeto := ShaderMaterial.new()
var mat_folha := ShaderMaterial.new()
var mat_retrato := ShaderMaterial.new()
var mat_fogo := ShaderMaterial.new()
var _luzes: Array = []                      # [posicao, alcance, cor, forca, zona]
var _acesas: Array = []
var _rasteiras: Array[ShaderMaterial] = []
var _luz_vez := 0.0

func _ready() -> void:
	Dados.carregar()
	add_child(ceu)
	_materiais()
	_terreno()
	_agua()
	_pecas()
	_matas()
	_pontes()
	_rasteira()
	for i in 24:
		var l := OmniLight3D.new()
		l.visible = false
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		add_child(l)
		lampadas.append(l)

func _materiais() -> void:
	var cores := Dados.camadas("cor")
	var rel := Dados.camadas("rel")
	var folhas := Dados.camadas("folha")
	var ruido: Texture2D = load("res://gerado/ruido.res")
	mat_objeto.shader = load("res://sombreadores/objeto.gdshader")
	mat_folha.shader = load("res://sombreadores/folha.gdshader")
	mat_retrato.shader = load("res://sombreadores/retrato.gdshader")
	mat_objeto.set_shader_parameter("cores", cores)
	mat_objeto.set_shader_parameter("relevos", rel)
	mat_objeto.set_shader_parameter("ruido", ruido)
	mat_folha.set_shader_parameter("folhas", folhas)
	mat_fogo.shader = load("res://sombreadores/fogo.gdshader")
	for k: String in ["cores", "relevos", "ruido"]:
		mat_fogo.set_shader_parameter(k, mat_objeto.get_shader_parameter(k))
	mat_retrato.set_shader_parameter("retratos", Dados.camadas("retratos_cor"))
	mat_retrato.set_shader_parameter("retratos_normal", Dados.camadas("retratos_nor"))

func _terreno() -> void:
	terreno = Terrain3D.new()
	terreno.name = "Terreno"
	terreno.free_editor_textures = false
	terreno.vertex_spacing = 2.0
	terreno.region_size = Terrain3D.SIZE_1024
	terreno.data_directory = "res://gerado/terreno"
	terreno.mesh_lods = 8
	terreno.mesh_size = 48
	add_child(terreno)
	assert(terreno.data.get_region_count() == 64, "faltam regioes do terreno; rode ferramentas/gerar.sh")
	terreno.material.world_background = Terrain3DMaterial.NONE
	terreno.material.shader_override = load("res://sombreadores/chao.gdshader")
	terreno.material.shader_override_enabled = true
	terreno.material.show_checkered = false      # o Terrain3D liga o xadrez quando nao ha texturas dele
	for k: String in ["cores", "relevos", "ruido"]:
		terreno.material.set_shader_param(k, mat_objeto.get_shader_parameter(k))
	terreno.material.set_shader_param("regiao0", load("res://gerado/regiao0.res"))
	terreno.material.set_shader_param("regiao1", load("res://gerado/regiao1.res"))

func _agua() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/agua.gdshader")
	m.set_shader_parameter("ruido", load("res://gerado/ruido.res"))
	m.set_shader_parameter("regiao1", load("res://gerado/regiao1.res"))
	for nome in ["lagos", "rios"]:
		var a := MeshInstance3D.new()
		a.name = nome.capitalize()
		a.mesh = load("res://gerado/%s.res" % nome)
		a.material_override = m
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(a)
	var mar := MeshInstance3D.new()
	mar.name = "Mar"
	var p := PlaneMesh.new()
	p.size = Vector2(48000, 48000)
	p.subdivide_width = 24
	p.subdivide_depth = 24
	mar.mesh = p
	mar.material_override = m
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mar)

func _malha(nome: String) -> Mesh:
	var arq := "res://gerado/malhas/%s.res" % nome
	return load(arq) if ResourceLoader.exists(arq) else null

func _pecas() -> void:
	pecas.name = "Pecas"
	add_child(pecas)
	pecas.abrir("pecas")
	for tipo: String in ["lume_menor", "grande_lume"]:          # estes tem malha propria, em fogos.gd
		pecas.celulas.erase(tipo)
	for tipo: String in pecas.celulas:
		var t: Dictionary = Dados.visual.tipos[tipo]
		var perto := float(t.perto)
		var longe := float(t.longe)
		pecas.camada(tipo, [_malha(tipo + "_0")], [mat_objeto], -1.0, perto + 5.0, false)
		pecas.camada(tipo, [_malha(tipo + "_1")], [mat_objeto], perto, longe, longe > 420.0)

func _matas() -> void:
	matas.name = "Matas"
	add_child(matas)
	matas.abrir("matas")
	var info := Dados.ler_json("res://gerado/mundo/retratos.json")
	var cartao := QuadMesh.new()
	for tipo: String in matas.celulas:
		for q in 2:
			var malhas: Array[Mesh] = []
			var mats: Array[Material] = []
			for par in [["tronco", mat_objeto], ["copa", mat_folha]]:
				var m := _malha("%s_%s_%d" % [tipo, par[0], q])
				if m:
					malhas.append(m)
					mats.append(par[1])
			if malhas.is_empty():
				push_error("sem malha: " + tipo)
				continue
			matas.camada(tipo, malhas, mats, -1.0 if q == 0 else 60.0, 65.0 if q == 0 else 190.0, false)
		if info.esp.has(tipo):
			var e: Array = info.esp[tipo]
			matas.camada(tipo, [cartao], [mat_retrato], 185.0, 1500.0, true, false).retrato = Vector3(e[0], e[1], e[2])

func _pontes() -> void:
	for p: Array in Dados.mundo.pontesMalha:
		var m := MeshInstance3D.new()
		m.mesh = _malha("ponte%d" % int(p[0]))
		m.material_override = mat_objeto
		m.position = Vector3(p[1], p[2], p[3])
		m.rotation.y = p[4]
		m.visibility_range_end = 1800.0
		add_child(m)
		m.create_trimesh_collision()

func _rasteira() -> void:
	var cap: Array = Dados.visual.capim
	var dens := PackedFloat32Array(cap.map(func(v: float) -> float: return v / 2900.0))
	_tapete("capim_copa_0", CAPIM_N, 148.0, dens, PackedFloat32Array([-9, -9, -9, -9, -9, -9, -9, -9]), Vector2(.42, 1.27), true)
	_tapete("moita_copa_1", 2600, 360.0, PackedFloat32Array([.6, .0, .36, .42, .3, .15, 1.0, .7]), PackedFloat32Array([-.2, 0, -.1, -.2, 0, .1, -.5, -.5]), Vector2(.6, 1.4), false)
	_tapete("arbusto_copa_1", 1500, 360.0, PackedFloat32Array([.3, .4, .1, .4, .6, 0, .4, .6]), PackedFloat32Array([-.1, -.2, 0, -.1, -.3, 0, -.1, -.4]), Vector2(.5, 1.3), false)
	_tapete("samambaia_copa_1", 5200, 300.0, PackedFloat32Array([0, .5, 0, 0, 0, 0, 0, 1.0]), PackedFloat32Array([0, -.5, 0, 0, 0, 0, 0, -.9]), Vector2(.7, 1.9), false)
	_tapete("flores_copa_1", 1500, 220.0, PackedFloat32Array([.9, .3, .3, 0, 0, 0, .35, 0]), PackedFloat32Array([.05, .1, .1, 0, 0, 0, .1, 0]), Vector2(.7, 1.2), false)

func _tapete(malha: String, n: int, lado: float, dens: PackedFloat32Array, grupo: PackedFloat32Array, escala: Vector2, capim: bool) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/rasteira.gdshader")
	for k in {folhas = mat_folha.get_shader_parameter("folhas"), ruido = load("res://gerado/ruido.res"), regiao0 = load("res://gerado/regiao0.res"), regiao1 = load("res://gerado/regiao1.res")}:
		m.set_shader_parameter(k, {folhas = mat_folha.get_shader_parameter("folhas"), ruido = load("res://gerado/ruido.res"), regiao0 = load("res://gerado/regiao0.res"), regiao1 = load("res://gerado/regiao1.res")}[k])
	m.set_shader_parameter("lado", lado)
	m.set_shader_parameter("densidade", dens)
	m.set_shader_parameter("grupo", grupo)
	m.set_shader_parameter("escala", escala)
	m.set_shader_parameter("capim", capim)
	_rasteiras.append(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _malha(malha)
	mm.instance_count = n
	var r := RandomNumberGenerator.new()
	r.seed = hash(malha)
	var f := PackedFloat32Array()
	f.resize(n * 12)
	for i in n:
		f[i * 12] = 1.0
		f[i * 12 + 5] = 1.0
		f[i * 12 + 10] = 1.0
		f[i * 12 + 3] = r.randf() * lado
		f[i * 12 + 11] = r.randf() * lado
	mm.buffer = f
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = m
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(-9000, -300, -9000), Vector3(18000, 1500, 18000))
	add_child(no)

func _ligar_rasteiras() -> void:
	for m in _rasteiras:
		m.set_shader_parameter("_region_map", terreno.data.get_region_map())
		for par in [["_height_maps", terreno.data.get_height_maps_rid()], ["_control_maps", terreno.data.get_control_maps_rid()], ["_color_maps", terreno.data.get_color_maps_rid()]]:
			RenderingServer.material_set_param(m.get_rid(), par[0], par[1])

## Que luzes existem depende do estado: cidade sempre, vila acesa, estrada de regiao acesa ou perto de um Lume.
func rever_luzes(e: Estado) -> void:
	if _luzes.is_empty():
		for v: Array in Dados.mundo.luzes:
			if float(v[3]) in [15.0, 60.0]:          # lampioes e farol; os outros fogos sao de fogos.gd
				_luzes.append(v)
	var acesa := func(x: float, z: float) -> bool: return _tem_luz(x, z, e)
	_acesas = _luzes.filter(func(v: Array) -> bool: return _tem_luz(v[0], v[2], e))
	var mudou := 0
	for tipo: String in pecas.celulas:
		if tipo == "lampiao" or Dados.visual.tipos[tipo].get("casa", false):
			mudou += pecas.rever_luz(tipo, acesa)
	if mudou > 0:
		pecas.refazer()

func _tem_luz(x: float, z: float, e: Estado) -> bool:
	for p: Dictionary in Dados.mundo.povoados:
		if absf(p.x - x) < p.raio * 1.6 and absf(p.z - z) < p.raio * 1.6 and Vector2(p.x - x, p.z - z).length() < p.raio * 1.5:
			return p.t == "cidade" or e.vila(p.n) > Estado.ABANDONADA
	return e.grandes.has(Dados.regioes[Dados.indice(x, z)]) or Graus.lume_perto(Vector2(x, z), e)

## Altura da agua no ponto: mar ou lagoa.
func nivel_da_agua(x: float, z: float) -> float:
	return maxf(0.0, Dados.lagos[Dados.indice(x, z)])

## So lagoas e mar; rio e raso.
func na_agua(x: float, z: float) -> bool:
	var h := altura(x, z)
	return h < 0.1 or Dados.lagos[Dados.indice(x, z)] > h + 0.1

## Verdadeiro se nao ha ponte nem passarela por perto: so ai vale puxar quem caiu para cima do chao.
func piso_livre(p: Vector3) -> bool:
	for q: Array in Dados.mundo.pontesMalha:
		if absf(q[1] - p.x) < 40.0 and absf(q[3] - p.z) < 40.0:
			return false
	return true

func altura(x: float, z: float) -> float:
	return terreno.data.get_height(Vector3(x, 0, z))

## A cada quadro, com a posicao da camera. `tudo` monta de uma vez, para telas de carregamento e fotos.
func seguir(camera: Camera3D, tudo := false) -> void:
	var olho := camera.global_position
	RenderingServer.global_shader_parameter_set("olho", olho)
	if not pronto:
		terreno.set_camera(camera)
		_ligar_rasteiras()
	var a := pecas.atualizar(olho, tudo)
	var b := matas.atualizar(olho, tudo)
	pronto = pronto or (a and b)
	_luz_vez -= get_process_delta_time()
	if _luz_vez <= 0.0 or tudo:
		_luz_vez = 0.25
		_acender(olho)

func _acender(olho: Vector3) -> void:
	var k: float = ceu.atual.noite
	var l := []
	if k > 0.05:
		for v: Array in _acesas:
			var d := Vector2(v[0] - olho.x, v[2] - olho.z).length() - float(v[3]) * 0.6
			if d < 160.0:
				l.append([d, v])
		l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in lampadas.size():
		var o := lampadas[i]
		o.visible = i < l.size()
		if not o.visible:
			continue
		var v: Array = l[i][1]
		var f := maxf(v[4], maxf(v[5], v[6]))
		o.position = Vector3(v[0], v[1], v[2])
		o.omni_range = float(v[3]) * 1.15
		o.light_color = Color(v[4] / f, v[5] / f, v[6] / f).linear_to_srgb()
		o.light_energy = f * 2.2 * k

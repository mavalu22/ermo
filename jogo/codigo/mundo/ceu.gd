class_name Ceu
extends Node3D
## Sol, lua, ceu, nevoa e a passagem entre as luzes do dia.

const LUZES := {
	"dia": {sol = Vector3(.58, .60, .38), cor_sol = ["#ffefd0", 3.7], alto = ["#3f7fd0", .95], horiz = ["#c3dcec", 1.0], amb = ["#a9c8ea", .92], nevoa = 1.0 / 9500, altura = 900.0, noite = 0.0, nuvens = .85, expo = .80, vento = 1.0, breu = 0.0},
	"tarde": {sol = Vector3(-.82, .22, .36), cor_sol = ["#ffa257", 4.3], alto = ["#4d67a8", .72], horiz = ["#f3b183", .98], amb = ["#8f94c4", .66], nevoa = 1.0 / 5200, altura = 420.0, noite = .55, nuvens = .75, expo = .88, vento = .8, breu = 0.0},
	"noite": {sol = Vector3(.38, .70, -.5), cor_sol = ["#93abe0", .34], alto = ["#18264f", .55], horiz = ["#35456e", .46], amb = ["#5a70a8", .26], nevoa = 1.0 / 2600, altura = 300.0, noite = 1.0, nuvens = .5, expo = 1.15, vento = .7, breu = 0.0},
	"breu": {sol = Vector3(.38, .70, -.5), cor_sol = ["#6b6488", .08], alto = ["#120f19", .5], horiz = ["#241f2d", .5], amb = ["#4a4460", .12], nevoa = 1.0 / 85, altura = 60.0, noite = 1.0, nuvens = 1.0, expo = 1.15, vento = 1.4, breu = 1.0},
}
var sol := DirectionalLight3D.new()
var ambiente := Environment.new()
var atual: Dictionary
var alvo: Dictionary
var _ceu := ShaderMaterial.new()

func _ready() -> void:
	_ceu.shader = load("res://sombreadores/ceu.gdshader")
	_ceu.set_shader_parameter("ruido", load("res://gerado/ruido.res"))
	var s := Sky.new()
	s.sky_material = _ceu
	s.radiance_size = Sky.RADIANCE_SIZE_128
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = s
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ambiente.tonemap_mode = Environment.TONE_MAPPER_ACES
	ambiente.tonemap_white = 8.0
	ambiente.ssao_enabled = true
	ambiente.ssao_radius = 1.6
	ambiente.ssao_intensity = 2.2
	ambiente.ssao_light_affect = 0.08
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.45
	ambiente.glow_bloom = 0.02
	ambiente.glow_hdr_threshold = 1.4
	ambiente.fog_enabled = true
	ambiente.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	ambiente.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sol.directional_shadow_max_distance = 320.0
	sol.directional_shadow_split_1 = 0.05
	sol.directional_shadow_split_2 = 0.16
	sol.directional_shadow_split_3 = 0.42
	sol.directional_shadow_fade_start = 0.85
	sol.shadow_normal_bias = 1.4
	add_child(sol)
	usar("dia", true)

static func cor(v: Array) -> Color:
	var c := Color(v[0]).srgb_to_linear()
	return Color(c.r * v[1], c.g * v[1], c.b * v[1])

func usar(nome: String, ja := false) -> void:
	alvo = _resolver(LUZES[nome])
	if ja or atual.is_empty():
		atual = alvo.duplicate()
		_aplicar()

func _resolver(l: Dictionary) -> Dictionary:
	var r := l.duplicate()
	r.sol = (l.sol as Vector3).normalized()
	for k in ["cor_sol", "alto", "horiz", "amb"]:
		r[k] = cor(l[k])
	return r

## Luz da hora: 0 amanhece, 0.667 anoitece. O sol cruza o ceu de leste a oeste.
func da_hora(h: float) -> Dictionary:
	const QUANDO := [[0.0, "tarde"], [0.07, "dia"], [0.50, "dia"], [0.62, "tarde"], [0.70, "noite"], [0.95, "noite"], [1.0, "tarde"]]
	var i := 0
	while i < QUANDO.size() - 2 and h > QUANDO[i + 1][0]:
		i += 1
	var t := smoothstep(QUANDO[i][0], QUANDO[i + 1][0], h)
	var r := misturar(_resolver(LUZES[QUANDO[i][1]]), _resolver(LUZES[QUANDO[i + 1][1]]), t)
	var dia := h < 0.667
	var k := h / 0.667 if dia else (h - 0.667) / 0.333
	var a := lerpf(0.10, PI - 0.10, k)
	r.sol = Vector3(cos(a), maxf(sin(a) * 0.92, 0.10), 0.38).normalized()
	return r

## Cores dentro do Breu: cinza e baixo de dia, quase nada de noite.
func escuridao(noite: bool) -> Dictionary:
	var r := _resolver(LUZES.breu)
	if not noite:
		r.cor_sol = cor(["#8d8798", .34])
		r.alto = cor(["#4b4853", .34])
		r.horiz = cor(["#6b6670", .34])
		r.amb = cor(["#8a8592", .30])
		r.noite = 0.30
		r.breu = 1.0
	return r

## Poe uma luz ja resolvida, sem transicao: quem chama cuida da suavidade.
func por(l: Dictionary) -> void:
	atual = l
	alvo = l
	_aplicar()

func misturar(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var r := {}
	for k in a:
		r[k] = (a[k] as Vector3).slerp(b[k], t).normalized() if k == "sol" else lerp(a[k], b[k], t)
	return r

func _process(dt: float) -> void:
	if not atual.is_empty() and atual != alvo:
		atual = misturar(atual, alvo, 1.0 - exp(-dt * 2.6))
		_aplicar()

func _aplicar() -> void:
	var c: Color = atual.cor_sol
	var forca := maxf(c.r, maxf(c.g, c.b))
	sol.light_color = Color(c.r / forca, c.g / forca, c.b / forca).linear_to_srgb()
	sol.light_energy = forca
	sol.look_at_from_position(Vector3.ZERO, -(atual.sol as Vector3), Vector3.UP)
	var a: Color = atual.amb
	var fa := maxf(a.r, maxf(a.g, a.b))
	ambiente.ambient_light_color = Color(a.r / fa, a.g / fa, a.b / fa).linear_to_srgb()
	ambiente.ambient_light_energy = fa
	ambiente.tonemap_exposure = atual.expo * 0.70    # o ACES do Godot ja clareia 1,8 vez
	var h: Color = atual.horiz
	var fh := maxf(h.r, maxf(h.g, h.b))
	ambiente.fog_light_color = Color(h.r / fh, h.g / fh, h.b / fh).linear_to_srgb()
	ambiente.fog_light_energy = fh
	ambiente.fog_density = atual.nevoa
	ambiente.fog_sun_scatter = 0.05
	ambiente.adjustment_enabled = true
	ambiente.adjustment_saturation = atual.get("cor", 1.0)
	_ceu.set_shader_parameter("breu", atual.breu)
	for par in [["noite", atual.noite], ["vento", atual.vento], ["sol_direcao", atual.sol], ["nuvens", atual.nuvens], ["sol_cor", Vector3(c.r, c.g, c.b)], ["ceu_alto", _v(atual.alto)], ["ceu_horizonte", _v(atual.horiz)]]:
		RenderingServer.global_shader_parameter_set(par[0], par[1])

static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)

## 0 sem sombra do sol, 1 perto, 2 ate longe.
func sombras(q: int) -> void:
	sol.shadow_enabled = q > 0
	if q == 1:
		sol.directional_shadow_max_distance = minf(sol.directional_shadow_max_distance, 90.0)

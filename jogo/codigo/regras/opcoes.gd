class_name Opcoes
extends RefCounted
## Dificuldade, volumes e conforto. Ficam num arquivo a parte do jogo salvo.

const ARQ := "user://opcoes.json"
const DIFICULDADES := ["Conto", "Caminhada", "Travessia"]
## dano recebido, vida das criaturas, vezes de ataque, aviso, aparo, esquiva, oleo, levantar da Mula
const REGRAS := {
	"Conto": [0.60, 0.80, 1, 1.25, 0.30, 0.45, 0.75, 0.15],
	"Caminhada": [1.00, 1.00, 2, 1.00, 0.20, 0.35, 1.00, 0.30],
	"Travessia": [1.30, 1.20, 3, 0.85, 0.15, 0.30, 1.25, 0.50],
}
const NIVEL_DA_V1 := 6
const PADRAO := {dificuldade = "Caminhada", geral = 0.8, musica = 0.7, efeitos = 0.9, sensivel = 1.0, tremor = 1.0, brilho = 1.0, letra = 1.0, tela_cheia = false, inverter = false, campo = 62.0, sombras = 2}

var v := PADRAO.duplicate()

func _init() -> void:
	if FileAccess.file_exists(ARQ):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		if d is Dictionary:
			for k: String in PADRAO:
				if d.has(k) and typeof(d[k]) in [typeof(PADRAO[k]), TYPE_FLOAT]:
					v[k] = d[k]
	if v.dificuldade not in DIFICULDADES:
		v.dificuldade = "Caminhada"

func gravar() -> void:
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(v))

func regra(i: int) -> float:
	return REGRAS[v.dificuldade][i]

func nivel_maximo() -> int:
	return NIVEL_DA_V1

func deixa_trouxa() -> bool:
	return v.dificuldade != "Conto"

func mula_levanta() -> float:
	return regra(7)

func aplicar(j: Jogo = null) -> void:
	Jogador.dano_da_vida = regra(0)
	Especies.vida_mult = regra(1)
	Criatura.vezes = int(regra(2))
	Criatura.aviso = regra(3)
	Jogador.janela_aparo = regra(4)
	Jogador.janela_esquiva = regra(5)
	Breu.gasto = regra(6)
	Breu.brilho = v.brilho
	for par: Array in [["Master", v.geral], ["Musica", v.musica], ["Efeitos", v.efeitos]]:
		var i := AudioServer.get_bus_index(par[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(par[1], 0.0001)))
			AudioServer.set_bus_mute(i, par[1] <= 0.001)
	if DisplayServer.get_name() != "headless" and (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != bool(v.tela_cheia):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v.tela_cheia else DisplayServer.WINDOW_MODE_MAXIMIZED)
	if j:
		j.camera.sensivel = 0.0026 * v.sensivel
		j.camera.inverter = v.inverter
		j.camera.forca_do_tremor = v.tremor
		j.camera.camera.fov = v.campo
		j.hud.letra = v.letra
		j.mundo.ceu.sombras(int(v.sombras))

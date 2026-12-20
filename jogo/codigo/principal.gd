extends Node3D
## Abre o mundo. Com argumentos depois de "--", tira fotos ou mede desempenho e fecha:
##   --fotos=roteiro.json      lista de {arq, x, z, acima, giro, inclina, luz}
##   --medir=saida.json        percorre trechos e grava o tempo de cada quadro

var mundo: Mundo
var jogo: Jogo
var camera := CameraLivre.new()
var args := {}
var opcoes := Opcoes.new()
var titulo: Titulo
var _camada := CanvasLayer.new()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.trim_prefix("--").split("=", true, 1)
		args[v[0]] = v[1] if v.size() > 1 else ""
	var t := Time.get_ticks_msec()
	if args.has("fotos") or args.has("medir") or args.has("vitrine") or args.has("roteiro_jogo") or args.has("medir_jogo") or args.has("historia"):
		get_window().set_flag(Window.FLAG_NO_FOCUS, true)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if args.has("vitrine"):
		set_process(false)
		var v := Vitrine.new()
		add_child(v)
		v.montar(args.vitrine)
		return
	if args.has("roteiro_jogo") or args.has("medir_jogo") or args.has("classe") or args.has("historia"):
		_jogar()
		return
	if not (args.has("fotos") or args.has("medir")):
		set_process(false)
		add_child(_camada)
		_titulo()
		if args.has("foto_titulo"):
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(args.foto_titulo, .9)
			get_tree().quit()
		if args.has("teclado"):
			var k := Teclado.new()
			k.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(k)
			k.comecar(self)
		return
	mundo = Mundo.new()
	add_child(mundo)
	camera.far = 16000.0
	camera.near = 0.12
	camera.fov = 62.0
	add_child(camera)
	camera.make_current()
	var c := Dados.povoado("Candelária")
	_ir(c.x + 60, c.z + 90, 12.0, 0.5, -0.12)
	print("mundo montado em %.1f s" % ((Time.get_ticks_msec() - t) / 1000.0))
	if args.has("fotos"):
		_fotografar.call_deferred()
	elif args.has("medir"):
		_medir.call_deferred()

func _titulo() -> void:
	get_tree().paused = false
	if jogo:
		jogo.queue_free()
		jogo = null
		await get_tree().process_frame
	titulo = Titulo.new()
	titulo.opcoes = opcoes
	opcoes.aplicar()
	_camada.add_child(titulo)
	titulo.novo.connect(_comecar.bind({}))
	titulo.carregar.connect(func(n: String) -> void: _comecar(Salvo.ler(n)))

## Um jogo novo, se `d` estiver vazio; senao, o que estava guardado.
func _comecar(d: Dictionary) -> void:
	titulo.carregando()
	for i in 3:
		await get_tree().process_frame
	jogo = Jogo.new()
	add_child(jogo)
	if d.is_empty():
		var f := Jogo.ficha_de_partida("vaqueiro")
		f.oleo = 30.0
		jogo.montar(f, null, Mochila.new(f), opcoes)
		jogo.comecar_do_zero()
	else:
		var f := Ficha.abrir(d.ficha)
		jogo.montar(f, Estado.abrir(d.estado), Mochila.abrir(d.mochila, f), opcoes)
		jogo.retomar(d)
	jogo.voltar_ao_titulo.connect(_titulo)
	titulo.queue_free()
	titulo = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _jogar() -> void:
	set_process(false)
	jogo = Jogo.new()
	jogo.conduz = not (args.has("roteiro_jogo") or args.has("medir_jogo") or args.has("historia"))
	add_child(jogo)
	var f := Jogo.ficha_de_partida(args.get("classe", "vaqueiro"), args.has("ela"))
	jogo.montar(f, null, Jogo.mochila_de_partida(f), opcoes)
	if args.has("historia"):
		f.oleo = 30.0
		jogo.comecar_do_zero()
		var h := Historia.new()
		add_child(h)
		h.de = int(args.get("de", "0"))
		h.ate = int(args.get("ate", "99"))
		h.comecar(jogo, args.historia)
		return
	else:
		jogo.comecar_na_praca()
	if args.has("medir_jogo"):
		var r := RoteiroDeJogo.new()
		add_child(r)
		r.medir(jogo, args.medir_jogo)
	elif args.has("roteiro_jogo"):
		var r := RoteiroDeJogo.new()
		add_child(r)
		r.comecar(jogo, args.roteiro_jogo)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if jogo == null or jogo.menu.visible:
		return
	for par in [["menu", "Pausa"], ["mapa", "Mapa"], ["mochila", "Mochila"], ["caderno", "Caderno"]]:
		if e.is_action_pressed(par[0]) and jogo.jog.estado != Jogador.MORTO:
			get_viewport().set_input_as_handled()
			jogo.menu.abrir(par[1])
			return
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _ir(x: float, z: float, acima: float, giro: float, inclina: float) -> void:
	camera.position = Vector3(x, maxf(mundo.altura(x, z), 0.0) + acima, z)
	camera.rotation = Vector3(inclina, giro, 0)

func _process(_dt: float) -> void:
	mundo.seguir(camera)

## Cada trecho: {nome, pontos [[x, z], ...], vel, acima, luz, segundos}. Nada mais deve rodar na maquina enquanto isso.
func _medir() -> void:
	var saida := {placa = RenderingServer.get_video_adapter_name(), tela = [get_window().size.x, get_window().size.y], trechos = []}
	for q: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(args.roteiro)):
		var p: Array = q.pontos
		mundo.ceu.usar(q.luz, true)
		_ir(p[0][0], p[0][1], q.acima, atan2(-(p[1][0] - p[0][0]), -(p[1][1] - p[0][1])), q.get("inclina", -0.03))
		mundo.seguir(camera, true)
		for i in 90:
			await get_tree().process_frame
		var tempos := PackedFloat32Array()
		var andado := 0.0
		var trecho := 0
		var t0 := Time.get_ticks_usec()
		var antes := t0
		var fim: int = t0 + int(q.segundos * 1e6)
		while antes < fim and trecho < p.size() - 1:
			await get_tree().process_frame
			var agora := Time.get_ticks_usec()
			var dt := (agora - antes) / 1e6
			antes = agora
			tempos.append(dt * 1000.0)
			var passo: float = q.vel * minf(dt, 0.1)
			while passo > 0.0 and trecho < p.size() - 1:
				var alvo := Vector2(p[trecho + 1][0], p[trecho + 1][1])
				var aqui := Vector2(camera.position.x, camera.position.z)
				var falta := aqui.distance_to(alvo)
				if falta <= passo:
					trecho += 1
					passo -= falta
					andado += falta
					camera.position = Vector3(alvo.x, 0, alvo.y)
				else:
					var n := aqui.move_toward(alvo, passo)
					camera.position = Vector3(n.x, 0, n.y)
					andado += passo
					passo = 0.0
				camera.rotation.y = lerp_angle(camera.rotation.y, atan2(-(alvo.x - aqui.x), -(alvo.y - aqui.y)), minf(dt * 4.0, 1.0))
			camera.position.y = maxf(mundo.altura(camera.position.x, camera.position.z), 0.0) + q.acima
		tempos.sort()
		var n := tempos.size()
		var soma := 0.0
		var lentos := 0
		var engasgos := 0
		for v in tempos:
			soma += v
			lentos += int(v > 16.7)
			engasgos += int(v > 33.4)
		saida.trechos.append({nome = q.nome, quadros = n, andado_m = roundi(andado), media_ms = soma / n, mediana_ms = tempos[n / 2], p99_ms = tempos[int(n * 0.99)], pior_ms = tempos[n - 1], acima_de_16_7_pct = 100.0 * lentos / n, engasgos = engasgos,
			video_mb = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6, desenhos = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), triangulos_mi = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6})
	var s := []
	OS.execute("powershell", ["-NoProfile", "-Command", "(Get-Process -Id %d).PeakWorkingSet64" % OS.get_process_id()], s)
	saida.memoria_pico_mb = float(str(s[0]).strip_edges()) / 1e6
	var f := FileAccess.open(args.medir, FileAccess.WRITE)
	f.store_string(JSON.stringify(saida, " "))
	f.close()
	print("medido")
	get_tree().quit()

func _fotografar() -> void:
	var lista: Array = JSON.parse_string(FileAccess.get_file_as_string(args.fotos))
	for f: Dictionary in lista:
		mundo.ceu.usar(f.get("luz", "dia"), true)
		_ir(f.x, f.z, f.get("acima", 2.0), f.get("giro", 0.0), f.get("inclina", 0.0))
		mundo.seguir(camera, true)
		for i in 24:                       # sombras, ceu e exposicao assentam em alguns quadros
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.save_jpg(f.arq, 0.9)
		print("foto ", f.arq)
	get_tree().quit()

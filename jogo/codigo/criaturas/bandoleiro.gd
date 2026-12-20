class_name Bandoleiro
extends Criatura
## Gente: ergue a guarda entre um golpe e outro, tenta o flanco e joga terra nos olhos.

var _guarda_vez := 0.0

func _aproximar(d: Vector3, longe: float) -> void:
	_guarda_vez -= get_physics_process_delta_time()
	if _guarda_vez <= 0.0:
		_guarda_vez = _sorte.randf_range(0.9, 2.2)
		bloqueando = longe < 4.0 and _sorte.randf() < 0.55
		if bloqueando:
			boneco.tocar("bloquear", true)
		elif boneco.gesto == "bloquear":
			boneco.parar_gesto()
	super(d, longe)
	if bloqueando:
		_anda *= 0.6

func _bater() -> String:
	if _golpe.get("terra", false):
		_jog.efeitos.aplicar("Ofuscado", 0.0, 3.0)
		_jog.travar(null)
		return "terra"
	return super()

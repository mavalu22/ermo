class_name Queixada
extends Criatura
## Bando que bate o queixo antes de atacar: quem recua em tres segundos nao e atacado.

var _avisos := 0.0

func _pensar(dt: float) -> void:
	if estado != DESCONFIADA:
		super(dt)
		return
	var d := _jog.global_position - global_position
	var longe := Vector2(d.x, d.z).length()
	_encarar(d)
	(boneco as Bicho).bravo = 1.0
	boneco.olhar.y = sin(_t * 26.0) * 5.0
	_avisos += dt
	if longe > 17.0 or _jog.velocity.dot(d) > 0.0 and _avisos > 0.6 and longe > 11.0:
		_avisos = 0.0
		(boneco as Bicho).bravo = 0.0
		_mudar(PARADA)
	elif _avisos > 3.0 or longe < 5.0 or viu:
		acordar()

func _parada(_d: Vector3, longe: float, ve: bool, _dt: float) -> void:
	if ve and not mansa and longe < 14.0:
		_mudar(DESCONFIADA)
	elif not boneco.gesto and _sorte.randf() < 0.006:
		boneco.tocar("pastar")

## Numa cerca ou num muro, o bando desiste.
func _aproximar(d: Vector3, longe: float) -> void:
	if d.y > 1.0 and longe < 4.0:
		_sem_ver += get_physics_process_delta_time() * 4.0
		if _sem_ver > 6.0:
			perder_rastro()
		return
	super(d, longe)

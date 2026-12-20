class_name Guara
extends Criatura
## Ronda a dez metros. So ataca quem vira as costas ou bebe da cabaca. De dia, foge.

func _parada(d: Vector3, longe: float, ve: bool, dt: float) -> void:
	if ve and longe < 14.0 and mundo and not mundo.noite() and not de_missao:
		fugir(5.0, true)
		return
	super(d, longe, ve, dt)

func _descuidado() -> bool:
	var f := _jog.frente()
	return _jog.estado == Jogador.BEBENDO or f.dot((global_position - _jog.global_position).normalized()) < -0.1 or vida < vida_max * 0.7

func _aproximar(d: Vector3, longe: float) -> void:
	var dir := Vector3(d.x, 0, d.z).normalized()
	(boneco as Bicho).bravo = 1.0
	if _descuidado():
		super(d, longe)
		return
	_devolver_vez()
	_anda = dir.cross(Vector3.UP) * _lado * 3.4
	if longe > 11.5:
		_anda += dir * 3.0
	elif longe < 8.5:
		_anda -= dir * 3.4
	_rumo = lerp_angle(atan2(-_anda.x, -_anda.z), atan2(-d.x, -d.z), 0.35)
	if _sorte.randf() < 0.004:
		_lado = -_lado

func _golpeando(d: Vector3, longe: float) -> void:
	var era := _golpe.nome as String
	super(d, longe)
	if estado == PERSEGUE and era == "Mordida de Passagem":
		_lado = -_lado

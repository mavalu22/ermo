class_name Leitao
extends Criatura
## Filhote da Porca. Foge da luz da candeia; dentro do chiqueiro, fica preso.

signal preso(l: Leitao)

var chiqueiro := Vector3.INF
var raio_do_chiqueiro := 4.0
var esta_preso := false
var chamado := false                        ## a mae chamou: corre ate ela mordendo
var mae: Criatura

func _pensar(_dt: float) -> void:
	var d := _jog.global_position - global_position
	var longe := Vector2(d.x, d.z).length()
	if esta_preso:
		if Vector2(global_position.x - chiqueiro.x, global_position.z - chiqueiro.z).length() > raio_do_chiqueiro * 0.55:
			var c := chiqueiro - global_position
			_encarar(c)
			_anda = Vector3(c.x, 0, c.z).normalized() * dados.passo
		return
	if chiqueiro != Vector3.INF and Vector2(global_position.x - chiqueiro.x, global_position.z - chiqueiro.z).length() < raio_do_chiqueiro * 0.8:
		esta_preso = true
		preso.emit(self)
		return
	if estado == GOLPEIA:
		_golpeando(d, longe)
		return
	if chamado and is_instance_valid(mae) and not mae.morta:
		var m := mae.global_position - global_position
		if longe < 1.0 and _esperas.get("Mordida", 0.0) <= 0.0:
			_comecar(dados.golpes[0])
			return
		_encarar(m)
		_anda = Vector3(m.x, 0, m.z).normalized() * dados.corrida
		if Vector2(m.x, m.z).length() < 2.6:
			chamado = false
		return
	var foge := Zonas.isca(global_position, 5.0) != null or longe < minf(_jog.alcance_agora, 7.0) and not _jog.acoes.abafada
	if foge:
		var f := -Vector3(d.x, 0, d.z).normalized()
		if chiqueiro != Vector3.INF:        # encostado na porta do chiqueiro, entra
			var c := chiqueiro - global_position
			c.y = 0
			if c.length() < raio_do_chiqueiro * 2.2 and f.dot(c.normalized()) > 0.2:
				f = (f + c.normalized() * 1.4).normalized()
		_rumo = atan2(-f.x, -f.z)
		_anda = f * dados.corrida
	elif _t > 2.5:
		_t = 0.0
		_rumo += _sorte.randf_range(-1.6, 1.6)
	elif _t < 1.2:
		_anda = Vector3(-sin(_rumo), 0, -cos(_rumo)) * dados.passo * 0.6
	if not esta_preso and global_position.distance_to(casa) > 26.0:
		var v := casa - global_position
		_rumo = atan2(-v.x, -v.z)
		_anda = Vector3(v.x, 0, v.z).normalized() * dados.passo

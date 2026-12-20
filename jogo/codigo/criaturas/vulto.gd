class_name Vulto
extends Criatura
## Fica a seis metros e suga o oleo por um fio escuro. Um golpe ou o Clarao corta o fio.

var _fio := MeshInstance3D.new()

func _ready() -> void:
	super()
	var c := CylinderMesh.new()
	c.top_radius = 0.02
	c.bottom_radius = 0.05
	c.height = 1.0
	c.radial_segments = 6
	_fio.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#0b0810")
	m.emission_enabled = true
	m.emission = Color("#5a2a86")
	m.emission_energy_multiplier = 0.8
	_fio.material_override = m
	_fio.visible = false
	_fio.top_level = true
	add_child(_fio)

func _aproximar(d: Vector3, longe: float) -> void:
	var dir := Vector3(d.x, 0, d.z).normalized()
	var g := _escolher_golpe(longe)
	if not g.is_empty() and _pedir_vez():
		_comecar(g)
		return
	if longe > 7.0:
		_anda = dir * (dados.corrida if longe > 11.0 else dados.passo)
	elif longe < 5.0:
		_anda = -dir * dados.passo
	_anda += dir.cross(Vector3.UP) * _lado * dados.passo * 0.5
	_nao_amontoar()

func _golpeando(d: Vector3, longe: float) -> void:
	_fio.visible = false
	if not _golpe.get("sorvo", false) or boneco.gesto != "sorvo":
		super(d, longe)
		return
	_encarar(d)
	var k := boneco.momento()
	if k < 0.22 or k > 0.95:
		return
	if longe > _golpe.alcance:
		boneco.parar_gesto()
		return
	_jog.ficha.oleo = maxf(0.0, _jog.ficha.oleo - 2.0 * get_physics_process_delta_time())
	_jog.em_combate = 6.0
	var a := global_position + Vector3.UP * 1.35 + Vector3(d.x, 0, d.z).normalized() * 0.6
	var b := _jog.global_position + Vector3.UP * 1.0
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP).normalized()
	_fio.global_transform = Transform3D(Basis(x, y * a.distance_to(b), x.cross(y)), a.lerp(b, 0.5))
	_fio.visible = true

func _interromper() -> void:
	_fio.visible = false
	super()

func _reagir(g: Dictionary, de: Node3D) -> void:
	if estado == GOLPEIA and _golpe.get("sorvo", false):
		g = g.duplicate()
		g.golpe = "pesado"                  # qualquer golpe corta o fio
	super(g, de)

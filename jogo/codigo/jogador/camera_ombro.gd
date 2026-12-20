class_name CameraOmbro
extends Node3D
## Por cima do ombro. Encolhe para nao atravessar parede e, com a mira travada, enquadra os dois.

var quem: Node3D
var alvo: Node3D
var giro := 0.0
var altura := -0.12
var distancia := 3.9
var camera := Camera3D.new()
var sensivel := 0.0026
var inverter := false
var forca_do_tremor := 1.0
var _longe := 3.9
var _tremor := 0.0
var _fala := Vector3.INF
var espelho := false                        ## de frente para o rosto, na agua da cripta
var _raio := PhysicsRayQueryParameters3D.new()

func _ready() -> void:
	top_level = true
	camera.fov = 62.0
	camera.near = 0.08
	camera.far = 16000.0
	add_child(camera)
	_raio.collision_mask = 1

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		giro -= e.relative.x * sensivel
		altura = clampf(altura - e.relative.y * sensivel * (-1.0 if inverter else 1.0), -1.25, 0.95)

func tremer(f: float) -> void:
	_tremor = maxf(_tremor, f * forca_do_tremor)

func frente() -> Vector3:
	return Vector3(-sin(giro), 0, -cos(giro))

func direita() -> Vector3:
	return Vector3(cos(giro), 0, -sin(giro))

func seguir(dt: float) -> void:
	if quem == null:
		return
	if espelho:
		var r: float = quem.boneco.rotation.y
		var f := Vector3(-sin(r), 0, -cos(r))
		var de := quem.global_position + f * 1.75 + Vector3.UP * 1.50 + f.cross(Vector3.UP) * 0.46
		camera.global_position = de
		camera.look_at(quem.global_position + Vector3.UP * 1.42 + f.cross(Vector3.UP) * 0.46)
		return
	if InputMap.has_action("olhar_direita"):
		giro -= Input.get_axis("olhar_esquerda", "olhar_direita") * dt * 2.8
		altura = clampf(altura - Input.get_axis("olhar_cima", "olhar_baixo") * dt * 2.0, -1.25, 0.95)
	var foco := quem.global_position + Vector3.UP * 1.55
	var quer := distancia
	if _fala != Vector3.INF:
		var f := _fala - quem.global_position
		quer = 3.0
		giro = lerp_angle(giro, atan2(-f.x, -f.z) + 0.30, 1.0 - exp(-dt * 5.0))
		altura = lerpf(altura, -0.06, 1.0 - exp(-dt * 5.0))
	if is_instance_valid(alvo):
		var d := alvo.global_position + Vector3.UP * 1.0 - foco
		var plano := Vector2(d.x, d.z).length()
		giro = lerp_angle(giro, atan2(-d.x, -d.z), 1.0 - exp(-dt * 7.0))
		altura = lerpf(altura, clampf(atan2(d.y, plano) - 0.16, -0.7, 0.3), 1.0 - exp(-dt * 5.0))
		quer += clampf(plano * 0.12, 0.0, 1.4)
	global_position = global_position.lerp(foco, 1.0 - exp(-dt * 18.0)) if global_position.distance_squared_to(foco) < 16.0 else foco
	var b := Basis.from_euler(Vector3(altura, giro, 0))
	var ombro := b.x * 0.48
	var para := b.z * quer
	var livre := quer
	if is_inside_tree():
		_raio.from = global_position
		_raio.to = global_position + ombro + para * 1.05
		var r := get_world_3d().direct_space_state.intersect_ray(_raio)
		if not r.is_empty():
			livre = clampf(global_position.distance_to(r.position) - 0.22, 0.5, quer)
	_longe = livre if livre < _longe else lerpf(_longe, livre, 1.0 - exp(-dt * 5.0))
	_tremor = maxf(0.0, _tremor - dt * 2.4)
	var t := Vector3(randf() - .5, randf() - .5, 0) * _tremor * _tremor * 0.35
	camera.transform = Transform3D(b, ombro * (_longe / quer) + b.z * _longe + b * t)

## Vira devagar para quem esta falando.
func olhar_para(p: Vector3) -> void:
	_fala = p

## Chamado uma vez ao comecar ou depois de teleporte.
func assentar(olhando: float) -> void:
	giro = olhando
	_longe = distancia
	global_position = quem.global_position + Vector3.UP * 1.55

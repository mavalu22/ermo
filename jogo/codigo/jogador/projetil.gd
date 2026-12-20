class_name Projetil
extends Node3D
## Flecha, ticao, pote: voa, cai com o peso que tiver e avisa em que bateu.

signal bateu(alvo: Node3D, onde: Vector3)   ## alvo nulo quando foi no chao ou numa parede

var vel := Vector3.ZERO
var peso := 0.0
var resta := 3.0
var raio := 0.12                            ## folga do acerto
var contra := "criaturas"                   ## grupo em que acerta
var atravessa := false
var gira := false
var _bateu_em := {}
var _raio := PhysicsRayQueryParameters3D.new()

static func lancar(pai: Node, de: Vector3, v: Vector3, malha: Node3D, cai := 0.0) -> Projetil:
	var p := Projetil.new()
	p.vel = v
	p.peso = cai
	p.add_child(malha)
	pai.add_child(p)
	p.global_position = de
	p._virar()
	return p

func _ready() -> void:
	_raio.collision_mask = 1

func _virar() -> void:
	if vel.length() > 0.1 and not gira:
		look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.99 else Vector3.RIGHT)

func _physics_process(dt: float) -> void:
	resta -= dt
	if resta <= 0.0:
		queue_free()
		return
	var de := global_position
	vel.y -= peso * dt
	var ate := de + vel * dt
	_raio.from = de
	_raio.to = ate
	var r := get_world_3d().direct_space_state.intersect_ray(_raio)
	var fim := ate if r.is_empty() else r.position as Vector3
	for c: Node3D in get_tree().get_nodes_in_group(contra):
		if _bateu_em.has(c) or c.get("morta") == true:
			continue
		var alto: float = c.get("altura") if c.get("altura") else 1.75
		var gordo: float = (c.get("raio") if c.get("raio") else 0.35) + raio
		var pe := c.global_position
		var par := Geometry3D.get_closest_points_between_segments(de, fim, pe + Vector3.UP * minf(gordo, alto * 0.5), pe + Vector3.UP * maxf(alto - gordo, alto * 0.5))
		if par[0].distance_to(par[1]) < gordo:
			_bateu_em[c] = true
			bateu.emit(c, par[0])
			if not atravessa:
				queue_free()
				return
	if not r.is_empty():
		bateu.emit(null, fim)
		queue_free()
		return
	global_position = ate
	if gira:
		rotate_object_local(Vector3.RIGHT, dt * 12.0)
	else:
		_virar()

class_name Dados
extends RefCounted
## O que o gerador de mundo diz: regioes, lugares, povoados, estradas, e as tabelas visuais.

const LADO := 16384.0
const MEIO := 8192.0
const GRADE := 1024

static var mundo: Dictionary
static var visual: Dictionary
static var regioes: PackedByteArray
static var lagos: PackedFloat32Array

static func carregar() -> void:
	if not mundo.is_empty():
		return
	mundo = ler_json("res://gerado/mundo/mundo.json")
	visual = ler_json("res://gerado/mundo/visual.json")
	regioes = FileAccess.get_file_as_bytes("res://gerado/mundo/regioes.u8")
	lagos = FileAccess.get_file_as_bytes("res://gerado/mundo/lagos.f32").to_float32_array()

static func ler_json(arq: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(arq))
	assert(v is Dictionary, "nao li " + arq)
	return v

## Texturas em camadas sao montadas ao abrir, a partir das imagens ja comprimidas.
static func camadas(nome: String) -> Texture2DArray:
	var lista: Array[Image] = []
	lista.assign(load("res://gerado/%s.res" % nome).get_meta("camadas"))
	var t := Texture2DArray.new()
	var erro := t.create_from_images(lista)
	assert(erro == OK, "camadas de " + nome)
	return t

static func indice(x: float, z: float) -> int:
	return clampi(int((z + MEIO) / 16.0), 0, GRADE - 1) * GRADE + clampi(int((x + MEIO) / 16.0), 0, GRADE - 1)

static func regiao_em(p: Vector3) -> int:
	return regioes[indice(p.x, p.z)]

static func povoado(nome: String) -> Dictionary:
	for p: Dictionary in mundo.povoados:
		if p.n == nome:
			return p
	return {}

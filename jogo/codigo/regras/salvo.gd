class_name Salvo
extends RefCounted
## Grava e le o jogo: tres posicoes automaticas em rodizio e as manuais. Escreve ao lado e troca, para nunca perder o anterior.

const PASTA := "user://salvos"
const VERSAO := 1

static func gravar(nome: String, d: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(PASTA)
	d.versao = VERSAO
	d.quando = Time.get_unix_time_from_system()
	var arq := "%s/%s.json" % [PASTA, nome]
	var f := FileAccess.open(arq + ".novo", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	var confere: Variant = JSON.parse_string(FileAccess.get_file_as_string(arq + ".novo"))
	if not confere is Dictionary or not confere.has("ficha"):
		return false
	if FileAccess.file_exists(arq):
		DirAccess.remove_absolute(arq)
	return DirAccess.rename_absolute(arq + ".novo", arq) == OK

static func automatico(d: Dictionary) -> bool:
	var velho := "auto1"
	var quando := INF
	for n: String in ["auto1", "auto2", "auto3"]:
		var l := ler(n)
		var q: float = l.get("quando", 0.0)
		if q < quando:
			quando = q
			velho = n
	return gravar(velho, d)

static func ler(nome: String) -> Dictionary:
	var arq := "%s/%s.json" % [PASTA, nome]
	if not FileAccess.file_exists(arq):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(arq))
	return d if d is Dictionary and int(d.get("versao", 0)) == VERSAO else {}

## Do mais novo para o mais velho: {nome, quando, resumo}
static func lista() -> Array:
	var l := []
	if not DirAccess.dir_exists_absolute(PASTA):
		return l
	for a in DirAccess.get_files_at(PASTA):
		if a.ends_with(".json"):
			var d := ler(a.trim_suffix(".json"))
			if not d.is_empty():
				l.append({nome = a.trim_suffix(".json"), quando = d.quando, resumo = d.get("resumo", "")})
	l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.quando > y.quando)
	return l

static func apagar(nome: String) -> void:
	DirAccess.remove_absolute("%s/%s.json" % [PASTA, nome])

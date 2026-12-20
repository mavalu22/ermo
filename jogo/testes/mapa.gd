extends SceneTree
## As estradas ligam mesmo os lugares dos Campos? E os lugares das missoes sao firmes e secos?

func _initialize() -> void:
	Dados.carregar()
	var falhas := 0
	var feitos := 0
	var c := Caderno.vila("Candelária")
	for x: Array in [["Lume da capelinha", Caderno.lugar(Principais.CAPELINHA)], ["Pouso do Tropeiro", Caderno.vila("Pouso do Tropeiro")], ["Curral Velho", Caderno.vila("Curral Velho")], ["Três Porteiras", Caderno.vila("Três Porteiras")], ["Arraial do Pequi", Caderno.vila("Arraial do Pequi")], ["Boa Esperança", Caderno.vila("Boa Esperança")], ["Lume Velho", Caderno.lugar(0)]]:
		var l := Trilha.caminho(c, x[1])
		var reta := Vector2(c.x - x[1].x, c.z - x[1].z).length()
		var d := Trilha.comprimento(l)
		var maior := 0.0
		for i in range(1, l.size() - 2):
			maior = maxf(maior, l[i].distance_to(l[i + 1]))
		feitos += 1
		print("  %s: %.1f km pela estrada, %.1f em linha reta, maior vao %.0f m" % [x[0], d / 1000.0, reta / 1000.0, maior])
		if l.size() < 6 or d < reta or d > reta * 3.2 or maior > 420.0:
			falhas += 1
			print("FALHA caminho ate " + x[0])
	print("mapa: %d caminhos, %d falhas" % [feitos, falhas])
	if falhas == 0:
		print("PRONTO")
	quit(0 if falhas == 0 else 1)

# Ermo

RPG de mundo aberto em terceira pessoa, para PC, com paisagens, cidades e criaturas brasileiras.

Uma escuridão chamada **Breu** cobriu o Ermo, e onde nenhum fogo fica aceso o mundo é esquecido. Você carrega a última candeia que não apaga e sai para reacender os oito Grandes Lumes.

![A Mula sem Cabeça](planejamento/imagens/jogo-mula.jpg)

**Situação:** a primeira região, Campos do Lume Velho, está jogável do começo ao fim: 3 classes, 8 missões principais, 12 secundárias, 5 vilas para reerguer, 11 criaturas, 2 chefes, contratos, lojas, ofícios, som e salvamento. As outras sete regiões já existem como paisagem, mas ainda não têm missões, criaturas próprias nem chefes.

| | |
|---|---|
| ![A cripta](planejamento/imagens/jogo-cripta.jpg) | ![O mapa](planejamento/imagens/jogo-mapa.jpg) |

## O que há aqui

| Arquivo | O que é |
|---|---|
| [design/README.md](design/README.md) | **Comece por aqui.** O documento do jogo: história, classes, magias, armas, itens, criaturas e missões |
| [PLANO.md](PLANO.md) | Mundo, nível gráfico, tecnologia, etapas e riscos |
| [jogo/](jogo/) | O jogo, em Godot 4.8 com Terrain3D 1.1 |
| [ferramentas/gerar.sh](ferramentas/gerar.sh) | Refaz relevo, modelos, texturas e posições, que não ficam no repositório |
| [planejamento/maquete.html](planejamento/maquete.html) | Maquete 3D do mundo: 8 cidades, 40 vilas, estradas e mapa |
| [planejamento/gerar_mapa.py](planejamento/gerar_mapa.py) | Programa que gera o mundo a partir de um número-semente |

## Abrir o jogo

Precisa de Godot 4.8, Node 20 e Microsoft Edge. Na primeira vez, rode `GD=/caminho/do/godot ferramentas/gerar.sh` no Git Bash (cerca de 4 minutos) e depois abra a pasta `jogo` no Godot e aperte F5, ou rode `godot --path jogo`.

As teclas estão no menu **Teclas** da tela de título. Também funciona com controle.

## Testar

| Comando | O que faz |
|---|---|
| `ferramentas/testar.sh` | Regras, itens, lutas, ações, criaturas, equilíbrio, caminhos e o começo do jogo só com teclado |
| `ferramentas/historia.sh` | Joga a história inteira sozinho, da cripta ao dia seguinte, em menos de 1 minuto |

## Ver a maquete

Baixe o repositório e abra `planejamento/maquete.html` no Edge, Chrome ou Firefox. Não precisa instalar nada. Uma placa de vídeo dedicada é recomendada.

## Gerar outro mundo

Precisa de Python 3 e numpy:

```
python planejamento/gerar_mapa.py 12
```

![Mapa do Ermo](planejamento/imagens/mapa.jpg)

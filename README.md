# Ermo

RPG de mundo aberto em terceira pessoa, para PC, com paisagens, cidades e criaturas brasileiras.

Uma escuridão chamada **Breu** cobriu o Ermo, e onde nenhum fogo fica aceso o mundo é esquecido. Você carrega a última candeia que não apaga e sai para reacender os oito Grandes Lumes.

![Praça de Candelária](planejamento/imagens/candelaria-dia.jpg)

**Situação:** em planejamento. O jogo ainda não começou a ser programado.

## O que há aqui

| Arquivo | O que é |
|---|---|
| [design/README.md](design/README.md) | **Comece por aqui.** O documento do jogo: história, classes, magias, armas, itens, criaturas e missões |
| [PLANO.md](PLANO.md) | Mundo, nível gráfico, tecnologia, etapas e riscos |
| [planejamento/maquete.html](planejamento/maquete.html) | Maquete 3D do mundo: 8 cidades, 40 vilas, estradas e mapa |
| [planejamento/gerar_mapa.py](planejamento/gerar_mapa.py) | Programa que gera o mundo a partir de um número-semente |

## Ver a maquete

Baixe o repositório e abra `planejamento/maquete.html` no Edge, Chrome ou Firefox. Não precisa instalar nada. Uma placa de vídeo dedicada é recomendada.

## Gerar outro mundo

Precisa de Python 3 e numpy:

```
python planejamento/gerar_mapa.py 12
```

![Mapa do Ermo](planejamento/imagens/mapa.jpg)

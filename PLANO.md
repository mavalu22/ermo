# Ermo: plano inicial

RPG de mundo aberto em terceira pessoa, para um jogador, no PC.

Este documento é uma proposta e trata do mundo, do nível gráfico, da tecnologia e das etapas. O jogo em si (classes, magias, armas, itens, criaturas e história) está em [design/README.md](design/README.md), que também reúne tudo o que depende de você decidir. Para ver e andar no mundo, abra [planejamento/maquete.html](planejamento/maquete.html) no navegador.

![Praça de Candelária, a capital](planejamento/imagens/candelaria-dia.jpg)

## A ideia

Uma escuridão chamada **Breu** cobriu o Ermo. Onde nenhum fogo fica aceso, o mundo é esquecido: as estradas somem, as vilas esvaziam, e coisas que deviam estar mortas andam. Você carrega a última candeia que não apaga e sai para reacender os oito **Grandes Lumes**, um em cada região.

Escolhi essa premissa porque ela resolve problemas reais de um mundo grande:

| Problema | Como a premissa ajuda |
|---|---|
| Mundo grande parece vazio | Acender um Lume muda a região: o mapa se revela, a estrada fica segura, as pessoas voltam para a vila |
| O jogador se perde | Os Lumes são torres com fogo, visíveis a quilômetros, inclusive no Breu |
| Andar longe não tem peso | No Breu a candeia gasta óleo. Ir longe exige planejar e acender pontos no caminho |
| É conteúdo demais para fazer de uma vez | Cada região é uma unidade fechada, feita e testada uma por vez |

### Três regras para decidir qualquer coisa

1. **Se dá para ver, dá para chegar.** Sem paredes invisíveis e sem tela de carregamento ao ar livre.
2. **A luz muda o mundo.** Todo sistema novo precisa conversar com luz, óleo ou Breu. Se não conversa, provavelmente não entra.
3. **Grande, mas com o que fazer.** Melhor cortar uma região do que espalhar conteúdo repetido.

## O mundo

![Mapa do Ermo](planejamento/imagens/mapa.jpg)

O mapa tem **16,4 × 16,4 km**, com 167 km² de terra firme. Cruzar de ponta a ponta leva 45 minutos correndo ou 19 montado. São **296 lugares** marcados, a cerca de 660 m um do outro: em média, menos de 1 minuto a cavalo entre uma descoberta e a próxima.

As paisagens são brasileiras, o que dá identidade própria e foge do medieval europeu de sempre. A distância por estrada até a capital define a ordem de dificuldade:

| Região | Paisagem | Terra | Cidade principal | Estrada desde a capital | Criatura marcante |
|---|---|---:|---|---:|---|
| Campos do Lume Velho | Cerrado aberto, região inicial | 19,5 km² | Candelária | 0 km | Mula sem cabeça |
| Pinheirais | Mata de araucárias, frio | 18,6 km² | Pinhal Alto | 3,9 km | Lobisomem |
| Chapadas Rubras | Platôs e paredões vermelhos | 20,1 km² | Barro Rubro | 4,2 km | Caipora |
| Sertão de Osso | Caatinga com morros isolados | 17,9 km² | Cruz do Sertão | 5,8 km | Corpo-seco |
| Alagado Grande | Pantanal, água rasa, carnaúbas | 25,7 km² | Carnaubal | 6,1 km | Boitatá |
| Mata Funda | Floresta densa e escura | 25,3 km² | Clareira Grande | 7,7 km | Mapinguari |
| Areal das Mil Lagoas | Dunas com lagoas | 18,2 km² | Porto das Dunas | 10,3 km | a criar |
| Serra do Cutelo | Montanhas de até 844 m, neve no alto | 21,5 km² | Ouro Frio | 13,7 km | a criar |

### Cidades

Cada cidade tem arquitetura própria, para você saber onde está só de olhar a rua.

| Cidade | Construções | O que a distingue |
|---|---:|---|
| **Candelária** | 646 | A capital: matriz de três portas, casa de câmara com relógio, mercado em arcos, sobrados de sacada corrida |
| **Porto das Dunas** | 412 | Forte, farol, cais com barcos, casario colorido na beira do mar |
| **Cruz do Sertão** | 382 | A maior feira do mundo, casas de platibanda de cores fortes |
| **Ouro Frio** | 362 | Ladeiras de pedra, igreja barroca, araucárias na praça |
| **Barro Rubro** | 245 | Adobe e telha, praça de ipês amarelos no alto da chapada |
| **Pinhal Alto** | 216 | Casas de madeira com lambrequim e varanda, serrarias |
| **Clareira Grande** | 187 | Cresceu em volta de uma sumaúma gigante, no meio da mata |
| **Carnaubal** | 164 | Palafitas, com ruas de madeira sobre a lagoa |

| Ouro Frio | Porto das Dunas | Carnaubal |
|---|---|---|
| ![](planejamento/imagens/ouro-frio-rua.jpg) | ![](planejamento/imagens/porto-das-dunas.jpg) | ![](planejamento/imagens/carnaubal.jpg) |

Além delas há **40 vilas** com nome, cinco por região, com 16 construções ou mais cada uma: praça, capela, poço ou cruzeiro, feirinha, roças cercadas e chácaras na beira da estrada.

### Estradas

Nenhuma cidade ou vila fica isolada. São três níveis, com desenho diferente no mapa e no chão:

| Nível | Extensão | No chão |
|---|---:|---|
| Estrada real | 38 km | Calçada de pedra, com lampiões, entre as oito cidades |
| Estrada de terra | 71 km | Liga as vilas à rede e entre si |
| Trilha | 45 km | Leva a parte das ruínas, cavernas, acampamentos e Lumes menores |

As estradas reais têm nome (Rota do Sal, Caminho do Ouro, Estrada das Boiadas) e contornam morros e lagoas. Onde cruzam rio há ponte: 35 ao todo, de pedra nas reais e de madeira nas outras.

### De onde sai tudo isso

O relevo, os rios, as estradas e o traçado das ruas saem de [gerar_mapa.py](planejamento/gerar_mapa.py) e [povoados.py](planejamento/povoados.py), a partir de um número-semente. Não gostou do desenho? `python planejamento/gerar_mapa.py 12` gera outro mundo com as mesmas regras. O resultado é um arquivo de dados, que o Godot também poderá ler.

### Como encher quase 300 lugares sem enlouquecer

| Como é feito | O quê | Quantidade |
|---|---|---:|
| À mão, um por um, sobre o traçado gerado | Cidades (8) e Grandes Lumes (8) | 16 |
| Montado com peças prontas e retocado | Vilas (40), cavernas (44), ruínas (68) | 152 |
| Colocado por regras | Lumes menores (49), acampamentos (47), marcos (32) | 128 |

## O que se faz no jogo

O ciclo é: ver algo no horizonte, preparar óleo e comida, atravessar o Breu, resolver o que está lá, acender o fogo, ver a região mudar, enxergar mais longe.

**Entra na primeira versão**

- **Exploração:** correr, pular, nadar, montaria, mapa que se revela pela luz, viagem rápida entre Lumes acesos.
- **Candeia:** o óleo é o seu alcance no Breu. Toda classe usa a candeia para ofuscar com um clarão e revelar coisas escondidas.
- **Combate:** em tempo real, com ataque leve e pesado, defesa, esquiva, arco e trava de mira. Poucos golpes, bem-feitos.
- **Classes e magia:** três das seis classes (Vaqueiro, Mateiro e Acendedor), com 10 magias. As regras estão no [documento do jogo](design/README.md).
- **Vilas:** três estados (abandonada, acesa, habitada), com comércio e missões que surgem conforme o estado.
- **Missões:** uma linha principal por região e tarefas secundárias, com diálogo em texto.

**Fica de fora por enquanto:** multijogador, dublagem, construção de casas, escalada livre (só se sobe em lugares marcados), celular e console. Multijogador é o único que sairia muito caro acrescentar depois; se fizer questão dele, precisa ser decidido agora.

## Nível gráfico

**Estilizado, com materiais e luz ricos.** As formas continuam legíveis e um pouco simplificadas, mas tudo tem textura, relevo e desgaste: telha com musgo, reboco manchado, calçamento irregular, folhas recortadas. Este nível substitui o low-poly de cores chapadas da primeira versão, que ficou simples demais.

| Cruz do Sertão, entardecer | Candelária, à noite | Geada, vila dos Pinheirais |
|---|---|---|
| ![](planejamento/imagens/cruz-do-sertao-tarde.jpg) | ![](planejamento/imagens/candelaria-noite.jpg) | ![](planejamento/imagens/geada.jpg) |

| Estrada do Barro | Mata Funda |
|---|---|
| ![](planejamento/imagens/estrada-do-barro.jpg) | ![](planejamento/imagens/mata-funda.jpg) |

O que a maquete já mostra: 25 modelos de construção, 20 materiais e 24 espécies de planta e pedra, todos feitos por código, sem nenhum arquivo baixado. Tem sombra em três distâncias, água com profundidade e transparência, nuvens, janelas e lampiões que acendem, e 2,3 mil moradores, 900 deles caminhando.

O que ela **não** mostra, e só vem com o jogo: animação de verdade (os movimentos são simples), rostos com expressão, interiores das casas e som. **As pessoas são hoje a parte mais fraca**, e é onde pacotes prontos mais ajudam.

Limites para manter tudo coerente (metas, a confirmar na etapa 0):

| Item | Meta |
|---|---|
| Desempenho | 60 quadros por segundo em 1080p, com folga no seu PC |
| Triângulos na tela | até 5 milhões |
| Personagem / árvore / sobrado | 8 mil / mil / 6 mil triângulos de perto |
| Versões por modelo | de perto, de longe e, para árvores, um retrato plano |
| Texturas | 1.024 px, compartilhadas por todas as construções |
| Distância visível | terreno até o horizonte, cidades até 6 km, árvores até 1,5 km |

**Medido na sua RX 6750 XT, em 1080p** (60 fps permitem 16,7 ms por quadro):

| Situação | Tempo por quadro |
|---|---|
| Parado na praça das 8 cidades, de dia e no Breu | 6,7 a 9,5 ms |
| A cavalo na Mata Funda, o trecho mais pesado | 8,9 ms em geral; 2,6% dos quadros passam de 16,7 ms |
| Voo alto a 260 m/s | 10,7 ms em geral; 4% passam de 16,7 ms |

É só a parte gráfica: não há inteligência artificial, física nem som. Em máquina fraca a maquete baixa a resolução sozinha, mas isso ajuda pouco: no vídeo integrado do seu processador ela vai de 12 para cerca de 15 fps. Se o jogo tiver de rodar em notebook simples, vai precisar de um modo com menos plantas e sombras.

## Stack

| Parte | Escolha | Observação |
|---|---|---|
| Engine | **Godot 4.8** | Versão estável de 10/12/2026, gratuita e sem royalties |
| Linguagem | **GDScript** | Parecida com Python. C++ só em trecho que a medição mostrar lento |
| Terreno | **Terrain3D 1.1** | Extensão gratuita, compatível com Godot 4.5 a 4.8 |
| Física | **Jolt** | Já vem no Godot |
| Geração do mundo | **Python + numpy** | Já funcionando em `planejamento/` |
| Construções e plantas | **Receitas próprias** | Já existem na maquete. Precisam ser convertidas para o Godot |
| Pessoas, criaturas e animações | Pacotes prontos, como **Quaternius** e **KayKit** | Uso comercial liberado, sem exigir crédito. Escolher os que combinem com o novo visual e conferir a licença ao baixar |
| Acabamento dos modelos | **Blender** | Para retocar o que sair das receitas e criar as criaturas |
| Itens, missões, diálogos | Arquivos de texto do Godot | Dá para comparar versões e editar em lote |
| Versões | **Git + Git LFS** | LFS guarda os arquivos grandes, como modelos e sons |

### Por que Godot e não outra

O critério principal foi **como vamos trabalhar**. No Godot, cenas, scripts e dados são arquivos de texto, e o jogo roda por linha de comando. Assim eu consigo criar, revisar e testar quase tudo direto daqui.

- **Unreal** tem o melhor sistema pronto para mundo aberto. Mas fases e Blueprints são arquivos binários que eu não edito diretamente, e o peso dela só compensa em gráfico realista, que não é o caso.
- **Unity** daria conta. É mais pesada, tem licença comercial e não traz vantagem clara para este estilo.
- **Navegador (Three.js)** foi ótimo para a maquete, mas num jogo completo teríamos de escrever boa parte da engine. A maquete só passa de bonita a jogável com animação, física, som e salvamento, que o Godot já traz.

O ponto fraco do Godot é justamente não trazer carregamento de mundo aberto pronto. Por isso ele é a primeira coisa que o plano testa.

## Como o mundo grande funciona por dentro

**Precisão.** Longe do centro do mapa, as contas da engine perdem precisão e os objetos tremem. A documentação do Godot recomenda até 8.192 m do centro para jogos em terceira pessoa. O mapa tem exatamente 8.192 m para cada lado, o maior tamanho possível sem recompilar a engine.

**Memória.** O Terrain3D ainda não carrega o terreno aos pedaços, então o mapa todo fica na memória, a 12 bytes por ponto. Com um ponto a cada 1 m seriam 3,2 GB. Com um a cada **2 m**, cai para cerca de 800 MB. A maquete usa os mesmos 2 m perto do jogador, e o detalhe fino vem das texturas. Esse valor é cálculo, não medição.

**Objetos.** O mundo é dividido em blocos de 256 m. Só os próximos existem de verdade; os outros são dados. Três níveis de vida:

| Distância | O que acontece |
|---|---|
| Até ~250 m | Tudo completo: inteligência, física, animação |
| Até ~1 km | Visível e simplificado |
| Além disso | Só números: "a vila 12 está acesa, com 9 moradores" |

**Salvamento.** Grava apenas o que mudou em relação ao mundo original: Lumes acesos, baús abertos, missões.

## Etapas

Cada etapa termina em algo jogável e em uma decisão de seguir ou ajustar.

| # | Etapa | Pronto quando |
|---|---|---|
| 0 | **Prova técnica.** Projeto no Godot, mapa e estradas importados no Terrain3D, Candelária montada com as receitas, um boneco simples | Dá para atravessar os 16 km e a capital a 60 fps sem engasgos, com memória medida |
| 1 | **Andar é bom.** Personagem, câmera, animações, montaria, vegetação, dia, noite e Breu | Passear 10 minutos sem objetivo já é agradável |
| 2 | **Ciclo do jogo.** Óleo, combate, um inimigo, um Lume menor, salvar e carregar | O ciclo inteiro funciona em 5 minutos de jogo |
| 3 | **Primeira região completa.** Campos do Lume Velho com vila, missões, cavernas e o Grande Lume | Alguém de fora joga 1 hora sem ajuda e quer continuar |
| 4 | **Segunda região.** Pinheirais, feita com ferramentas e peças reaproveitadas | Sabemos quanto custa uma região e decidimos quantas fazer |
| 5 | **Demais regiões**, uma por vez | Cada uma passa no mesmo teste da etapa 3 |
| 6 | **Acabamento e lançamento** | |

**Etapa 0 medida em 20/12/2026** (Radeon RX 6750 XT, 1920 × 1061, `python ferramentas/medir.py`):

| Trecho | Quadro típico | 99% abaixo de | Pior quadro |
|---|---:|---:|---:|
| Praça de Candelária, dia | 3,4 ms | 5,3 ms | 10,4 ms |
| Praça de Candelária, noite | 3,6 ms | 4,4 ms | 9,9 ms |
| Estrada do Barro, a cavalo | 2,7 ms | 3,2 ms | 9,4 ms |
| Mata Funda, a cavalo | 3,6 ms | 4,1 ms | 10,9 ms |
| Pinheirais, a cavalo | 3,6 ms | 4,1 ms | 10,3 ms |
| Voo alto, 60 m/s | 3,0 ms | 9,2 ms | 10,8 ms |

A meta é 16,7 ms, e nenhum quadro passou dela. O jogo usou 1,5 GB de memória e 1,3 GB de vídeo, com o mapa inteiro carregado a 2 m por ponto. Falta medir em placa mais fraca.

Com o jogo completo da primeira região rodando (`--medir_jogo`), o quadro típico foi de 4,6 ms correndo em Candelária, 3,1 ms na estrada dentro do Breu e 3,2 ms numa luta com seis, com ou sem chuva. Nas duas últimas medições o pior quadro levou 15,1 ms; numa anterior, um quadro isolado chegou a 24,6 ms em Candelária.

**Etapas 1 a 3 construídas em 20/12/2026.** A região dos Campos se joga da cripta ao fim. O critério da etapa 3 é gente, e não teste: falta alguém de fora jogar 1 hora sem ajuda.

| O que os testes medem | Resultado |
|---|---|
| História completa, jogada por um roteiro automático | 8 principais, 12 secundárias, contrato e 6 encontros de estrada sem falha |
| Grupo comum de 3 ou 4 | 3 a 30 s, sem mortes |
| Arranca-Línguas (elite) | cerca de 25 a 50 s |
| Porca, com 4 leitões presos | cerca de 40 a 70 s; derruba o Acendedor que luta só de perto |
| Mula sem Cabeça | derruba sempre um jogador automático que erra um em cada quatro avisos e não usa comida, garrafada nem técnica |

**O que a primeira versão prometia e ainda não tem:** subir escada de mão; escolher rosto, cabelo, barba e voz; trocar as teclas; paletas para daltonismo e opção de apertar em vez de segurar; esconder partes da tela uma a uma; e a roda de consumíveis (segurar Q passa para o próximo).

A Mula é o número que mais precisa de gente: se ficar dura demais, os ajustes estão em `jogo/codigo/criaturas/especies.gd`.

A etapa 3 já é um jogo pequeno e completo. Se o projeto parar ali, ainda existe algo para mostrar.

## Riscos

| Risco | O que fazer |
|---|---|
| **Conteúdo demais.** É o que mais mata projetos assim | Etapa 4 mede o custo real. O mapa aceita lançar com 3 ou 4 regiões e crescer depois |
| O Terrain3D não aguentar o mapa inteiro | Etapa 0 testa isso primeiro. O plano B é terreno próprio em blocos, como a maquete já faz |
| Modelos de pacotes diferentes não combinarem | Os mesmos 20 materiais para tudo, e pacotes só para gente e criaturas |
| Combate sem graça | Ele entra na etapa 2, antes de produzir conteúdo em volta |
| Projeto dentro do OneDrive | O Godot recria milhares de arquivos de cache, e a sincronização pode travá-los. Mover para fora antes da etapa 0 |

## Decisões

Já decidido: o visual sobe de nível, com cidades principais, vilas caprichadas e estradas, tudo no mapa, e as dez recomendações de [O que preciso que você decida](design/README.md#o-que-preciso-que-você-decida).

Em aberto: seguir para a segunda região ou ajustar a primeira depois de jogar, e baixar ou não os modelos de exportação do Godot (1,35 GB), necessários para gerar um `.exe`.

## Fontes

- [Versões do Godot](https://github.com/godotengine/godot/releases) e [coordenadas de mundos grandes](https://docs.godotengine.org/en/stable/tutorials/physics/large_world_coordinates.html)
- Terrain3D: [versões](https://github.com/TokisanGames/Terrain3D/releases), [limites de tamanho](https://terrain3d.readthedocs.io/en/stable/docs/introduction.html), [carregamento em partes](https://terrain3d.readthedocs.io/en/stable/docs/tips.html), [formato dos mapas](https://terrain3d.readthedocs.io/en/stable/api/class_terrain3dregion.html)
- Licenças dos modelos: [Quaternius](https://quaternius.com/faq.html), [KayKit](https://kaylousberg.itch.io/kaykit-adventurers), [Kenney](https://kenney.nl/support)
- Medidas do mundo: [planejamento/numeros.json](planejamento/numeros.json)

# Tela, controles, som e produção

[Voltar ao documento principal](README.md)

Esta parte trata do que cerca o jogo: o que aparece na tela, como se controla, o que se ouve, como tudo é salvo e em que ordem construir a primeira versão.

## Na tela

![Como a tela pode ficar em combate](imagens/tela.jpg)

A imagem é uma montagem sobre a maquete, o mundo 3D de teste que abre no navegador ([planejamento/maquete.html](../planejamento/maquete.html)). Serve para discutir a posição das coisas; ainda não é o jogo.

| Elemento | Onde fica | Regra |
|---|---|---|
| Candeia | Embaixo, à esquerda do centro | Mostra as medidas de óleo, o grau do Breu e quantos minutos restam nesse grau. É o número mais consultado do jogo, por isso é o maior |
| Vida, Fôlego, Brasa | Canto de baixo, à esquerda | Somem depois de 5 segundos cheios e fora de combate |
| Esquecimento | Escurece as bordas da tela, e não é uma barra | A partir de 50, os nomes no mapa e na bússola começam a falhar. A partir de 80, o som abafa |
| Ações | Centro de baixo, de 4 a 6 espaços | A recarga aparece como um relógio sobre o ícone |
| Cabaça e consumível em uso | Ao lado das ações | Um botão cada. Segurar abre a roda com os outros consumíveis |
| Bússola | Em cima | Mostra a missão marcada, Lumes acesos, a trouxa e povoados já conhecidos |
| Alvo | Em cima, só com a mira travada | Vida e postura. Chefes usam uma barra larga embaixo |
| Missão marcada | Em cima, à esquerda | Nome e próximo passo. Ao entrar num lugar, o nome dele aparece ali por alguns segundos |
| Nível, arma em uso e vinténs | Embaixo, à direita | Aparecem quando mudam e somem |

Todo elemento pode ser desligado separadamente. Com tudo desligado o jogo ainda precisa ser jogável, porque a própria luz da candeia encolhe conforme o óleo acaba.

### Telas de menu

| Tela | O que tem |
|---|---|
| Mapa | O mesmo da maquete: começa coberto de escuro e se revela com os Lumes. Aceita marcas do jogador e mostra a rota com o óleo estimado para a ida |
| Mochila | Itens por categoria, peso, e o boneco vestido com o equipamento |
| Ofício | Árvore da classe, Prática das armas, Lembranças e atributos. Só se altera num fogo aceso, mas se consulta em qualquer lugar |
| Ações | Os espaços de ação, as magias e as técnicas aprendidas |
| Caderno | Missões, pistas dos nomes, receitas, criaturas já vistas e gente conhecida. Vilas e pessoas esquecidas aparecem riscadas |
| Fama | As cinco facções e o que cada grau abriu |

![Como a mochila pode ficar](imagens/mochila.jpg)

O mapa calcular o óleo da ida é importante: o jogador decide a viagem sabendo a conta, e o erro passa a ser de escolha e não de informação escondida.

## Controles

Todos os botões podem ser trocados.

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Andar, olhar | W A S D, mouse | Alavanca esquerda, alavanca direita |
| Golpe leve, golpe pesado (segurar carrega) | Botão esquerdo, Shift + botão esquerdo | RB, RT |
| Bloquear ou mirar; aparar é bloquear na hora certa | Botão direito | LB |
| Esquivar; segurar corre | Espaço | B |
| Pular | Ctrl | A |
| Abaixar | X | Apertar a alavanca esquerda |
| Interagir, colher, acender | E | X |
| Ações 1 a 6 | 1 a 6 | LT + X, Y, B, A, RB, RT |
| Mecânica própria da classe | F | Y |
| Cabaça, consumível em uso | R, Q | Direcional para cima, para baixo |
| Trocar conjunto de arma | Roda do mouse | Direcional para a direita |
| Candeia em punho ou na cintura; segurar abafa | C | Direcional para a esquerda |
| Avivar a Brasa com óleo | V | Segurar direcional para cima |
| Travar mira | Botão do meio | Apertar a alavanca direita |
| Chamar montaria | H | Segurar direcional para a direita |
| Mapa, mochila, caderno | M, I, J | Botões do meio |

## Conversa

Toda fala é escrita por inteiro e aparece embaixo, com o nome de quem fala, no máximo três linhas por vez. O jogador responde com até quatro opções. As que mudam alguma coisa no mundo trazem uma brasa pequena ao lado, sem dizer o que muda. Uma opção que existe por causa da classe, da fama ou de uma Lembrança mostra o motivo. Não há sorte nem teste de conversa. O que foi dito fica no caderno.

## Criar o personagem

A classe se escolhe pegando um objeto na cripta. O resto se escolhe num espelho de água: corpo (dois tipos, iguais nas regras), tom de pele, rosto, cabelo e barba entre opções prontas, cicatriz e voz. O modo como as pessoas tratam o jogador, Candeeiro ou Candeeira, é uma escolha à parte do corpo. O nome vem por último, quando Belinha pergunta.

## Depois do final

O jogo guarda um ponto antes da descida à cripta. Terminado o epílogo, dá para voltar a ele e continuar explorando, ou recomeçar com outra classe levando o caderno de receitas e de criaturas.

## Câmera

Por cima do ombro, como na maquete. Aproxima sozinha em rua estreita, caverna e mata fechada, para não atravessar parede nem folhagem, e se afasta em luta com chefe grande. Com a mira travada, enquadra o jogador e o alvo.

## Aprender jogando

Não há tela de tutorial. Os primeiros 30 minutos ensinam uma coisa por vez, e cada uma é cobrada logo em seguida. Um lembrete curto de botão aparece só quando o jogador para por alguns segundos diante de algo que ainda não fez, e nunca duas vezes.

## Som e música

| Camada | Ideia |
|---|---|
| Ambiente | Cada região tem bichos, vento e água próprios, e muda entre dia e noite. No Breu os bichos se calam, e é assim que o jogador percebe que entrou nele antes de ver |
| Candeia | Um crepitar baixo e constante. Fica irregular abaixo de 20 medidas |
| Criaturas | Cada uma tem um som de aviso antes do golpe forte, reconhecível sem olhar |
| Música no mundo | Viola, rabeca, pífano, sanfona e caixa, poucos instrumentos por vez. Cada região tem um tema curto, incompleto enquanto ela está apagada. Acender o Grande Lume completa o tema, e ele passa a tocar inteiro na cidade |
| Combate | A mesma música da região com percussão por cima, sem corte |
| Voz | Sem dublagem de diálogo. Gente fala com interjeições curtas, e as toadas do Cantador são cantadas sem letra |

O tema que se completa dá ao jogador uma recompensa que ele ouve, e custa pouco: são oito temas em duas versões.

## Conforto e acesso

- Legendas com tamanho ajustável e nome de quem fala. Aviso visual para todo som de ataque.
- Três paletas para quem não distingue bem as cores. Nenhuma informação depende só de cor.
- Fator de brilho do Breu ajustável, porque monitor e vista variam muito. O ajuste muda a imagem e não a regra do óleo.
- Segurar ou alternar, à escolha, para correr, bloquear e mirar. Janela do Compasso do Cantador ajustável.
- Tremor de câmera e clarões fortes com controle de intensidade.
- Três dificuldades, trocáveis em qualquer fogo aceso, sem punição.

## Salvamento

Salva sozinho ao acender, descansar, concluir missão e a cada 5 minutos fora de combate, em três posições rotativas, com salvamento manual em qualquer fogo. O arquivo guarda apenas o que mudou em relação ao mundo original: Lumes, vilas, pavios, missões, baús e o personagem.

## Das tabelas para o jogo

Cada tabela deste documento vira uma planilha de dados que o Godot lê. Uma arma nova, uma magia que usa um efeito já existente ou uma receita entram sem programação. O trabalho de programar fica nos sistemas, que são poucos:

| Sistema | Do que depende | Já existe algo? |
|---|---|---|
| Mundo, cidades, estradas, mapa | Dados do gerador | Sim, na maquete; falta levar para o Godot |
| Luz e Breu | Mapa de graus, óleo, Esquecimento | Só o visual |
| Personagem e combate | Esqueleto, golpes, postura, mira | Não |
| Efeitos e ações | Tabela de efeitos; gestos de animação | Não |
| Criaturas | Percepção, grupos, golpes com aviso | Não |
| Estado do mundo | Lumes, vilas, lojas, preços | Os dados existem, as regras não |
| Missões e conversa | Etapas, condições, escolhas | Não |
| Itens, ofícios, lojas | Tabelas | Não |
| Menus, salvar e carregar | Todos os acima | Só o mapa |

## Ordem de construção da v1

Cada passo termina em algo que dá para jogar. A ordem põe primeiro o que pode derrubar o projeto. Ela abre em passos menores as etapas 0 a 3 do [PLANO.md](../PLANO.md): o passo 1 é a etapa 0; os passos 2 a 4 são as etapas 1 e 2; os passos 5 a 8 são a etapa 3.

| # | Passo | Pronto quando |
|---:|---|---|
| 1 | Mundo no Godot: terreno, estradas, Candelária, mapa | Dá para cruzar Campos a 60 fps, com a memória medida |
| 2 | Andar e lutar: um personagem, Facão, esquiva, bloqueio, Sem-Nome | Uma luta contra três Sem-Nomes é divertida sem nenhum item, nível ou magia |
| 3 | A candeia: óleo, graus do Breu, Esquecimento, acender um Lume menor | Atravessar 1 km no escuro dá tensão, e acender dá alívio |
| 4 | O ciclo: experiência, itens, loja, cabaça, salvar, uma vila que muda de estado | Uma hora de jogo se sustenta sem missão escrita |
| 5 | As três classes da v1, com as armas e magias delas | Cada uma vence a mesma ruína de um jeito diferente |
| 6 | Criaturas dos Campos, montarias, contratos, as cinco vilas | Dá para abrir a região inteira na ordem que quiser |
| 7 | História: as 8 missões principais, as 12 secundárias, a Porca dos Sete Leitões e a Mula sem Cabeça | Alguém de fora joga do começo ao fim sem ajuda e quer saber o que vem depois |
| 8 | Acabamento: som, música, menus, acessibilidade, equilíbrio | A v1 pode ser mostrada em público |

O passo 2 é o primeiro ponto de parada honesto. Se lutar não for bom com um facão e três inimigos, nenhuma lista de armas conserta, e vale voltar atrás antes de seguir.

Este documento não traz prazo, porque nada foi medido ainda. Os passos 1 e 2 dão a primeira medida real, e o fim da v1 diz quanto custa uma região. Também falta levantar o preço dos pacotes de personagens e animações; os gratuitos citados no PLANO são o ponto de partida.

### Modelos e animações que a v1 exige

| O que | Quantidade | Origem provável |
|---|---:|---|
| Personagem do jogador, com 3 corpos de classe e os 3 conjuntos de armadura | 1 base | Pacote pronto, com roupas próprias |
| Moradores | 6 a 8 bases, variando roupa e cor | Pacote pronto |
| Criaturas e chefes | 11, em 6 esqueletos | Pacote para bichos comuns; próprios para Vulto, Fogo-Fátuo, Arranca-Línguas e Mula sem Cabeça |
| Animações do jogador | 4 conjuntos de arma, escudo, 6 gestos, montaria, esquiva, queda | Pacote pronto, ajustado |
| Construções e vegetação | As da maquete | Receitas próprias, já feitas |

### Se for preciso cortar

Nesta ordem, do que menos faz falta ao que mais faz: contratos, a montaria, metade dos acessórios e das comidas, uma das três classes (o Mateiro), duas das cinco vilas. A candeia, a mudança das vilas, a luta com a Mula e a cena da manhã seguinte não se cortam, porque são o que diferencia o jogo.

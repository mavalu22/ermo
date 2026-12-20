#!/usr/bin/env bash
# Refaz tudo o que o jogo precisa e que nao fica no repositorio (cerca de 4 minutos).
# Precisa de: Node 20, Microsoft Edge e Godot 4.8 (caminho em GD).
set -e; cd "$(dirname "$0")/.."; r=ferramentas/registro; mkdir -p $r jogo/gerado/{bruto,mundo,malhas,terreno}; touch jogo/gerado/bruto/.gdignore
export GD="${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64.exe}"
junto() { local f=0; for p in "$@"; do wait "$p" || f=1; done; return $f; }          # falha se qualquer um falhar
nav() { (cd ferramentas/exportar && node --experimental-websocket navegador.mjs "$1.mjs" > "../registro/nav_$1.txt" 2>&1) || { echo "FALHA $1"; cat "$r/nav_$1.txt"; return 1; }; }
echo "1/3 materiais, retratos e relevo"                      # os dois do navegador usam a placa de video, um depois do outro
(nav texturas && nav retratos) & a=$!
node ferramentas/exportar/terreno.mjs & b=$!
junto $a $b
echo "2/3 casas, plantas, agua e posicoes"                   # precisa do ruido pintado no passo 1
node ferramentas/exportar/pecas.mjs & a=$!
node ferramentas/exportar/figuras.mjs & b=$!
junto $a $b
node ferramentas/exportar/mapa.mjs                        # usa o relevo e as regioes
echo "3/3 recursos do Godot"
"$GD" --headless --path jogo --import > $r/importa.txt 2>&1
ps=(); for e in texturas retratos malhas figuras terreno; do ferramentas/passo.sh $e 420 & ps+=($!); done
junto "${ps[@]}"
echo "tudo pronto"

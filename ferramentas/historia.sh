#!/usr/bin/env bash
# Joga a historia inteira sem janela, em tres pedacos ao mesmo tempo, e falha se algo nao se completar.
# Uso: historia.sh [de-ate ...]   (capitulos: 0 cripta, 1 legua, 2 pistas, 3 vilas, 4 gente, 5 contratos, 6 galope, 7 dia, 8 menus)
cd "$(dirname "$0")/.."; r=ferramentas/registro/historia; mkdir -p $r
um() { local a=${1%-*} b=${1#*-} t="$r/$1.txt"; timeout 540 "${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64.exe}" --headless --fixed-fps 60 --path jogo -- --historia="$PWD/$r" --de=$a --ate=$b > "$t" 2>&1; local s=$?
  { echo "== capitulos $1 (saida $s)"; grep -E '^FALHA|SCRIPT ERROR|^historia|^     perto|^     [0-9]+ s' "$t" | awk '!v[$0]++' | head -${LINHAS:-30}; grep -A1 'SCRIPT ERROR' "$t" | grep 'at:' | awk '!v[$0]++' | head -12; } > "$t.resumo"
  [ $s = 0 ] && grep -q '^PRONTO' "$t" && ! grep -q 'SCRIPT ERROR' "$t"; }
[ $# = 0 ] && set -- 0-3 3-4 4-9; ps=(); f=0
for c in "$@"; do um "$c" & ps+=($!); done; for p in "${ps[@]}"; do wait "$p" || f=1; done
for c in "$@"; do cat "$r/$c.txt.resumo"; done; exit $f

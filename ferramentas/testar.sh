#!/usr/bin/env bash
# Roda os testes de jogo/testes sem janela, todos juntos, e falha se algum falhar. Uso: testar.sh [nome...]
cd "$(dirname "$0")/.."; r=ferramentas/registro; mkdir -p $r
teclado() { timeout 180 "${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64.exe}" --headless --fixed-fps 60 --path jogo -- --teclado > "$r/teste_teclado.txt" 2>&1; s=$?
  if [ $s = 0 ] && grep -q '^PRONTO' "$r/teste_teclado.txt" && ! grep -q 'SCRIPT ERROR' "$r/teste_teclado.txt"; then echo "ok    $(grep -m1 '^teclado:' "$r/teste_teclado.txt")"; else echo "FALHA teclado (saida $s)"; grep -E 'FALHA|SCRIPT ERROR|at:' "$r/teste_teclado.txt" | head -20; return 1; fi; }
um() { [ $1 = teclado ] && { teclado; return; }; timeout 400 "${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64.exe}" --headless --fixed-fps 60 --path jogo -s "res://testes/$1.gd" > "$r/teste_$1.txt" 2>&1; s=$?
  if [ $s = 0 ] && grep -q '^PRONTO' "$r/teste_$1.txt" && ! grep -q 'SCRIPT ERROR' "$r/teste_$1.txt"; then echo "ok    $1: $(grep -m1 "^$1:" "$r/teste_$1.txt")"; else echo "FALHA $1 (saida $s)"; grep -E 'FALHA|ERROR|at:' "$r/teste_$1.txt" | head -20; return 1; fi; }
[ $# = 0 ] && set -- $(cd jogo/testes && ls *.gd | sed 's/\.gd$//') teclado; ps=(); f=0
for t in "$@"; do um "$t" & ps+=($!); done; for p in "${ps[@]}"; do wait "$p" || f=1; done; exit $f

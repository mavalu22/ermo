#!/usr/bin/env bash
# Registra os scripts no Godot e falha se algum dos nossos tiver erro. Rode antes de abrir o jogo ou os testes.
cd "$(dirname "$0")/.."; r=ferramentas/registro/importa.txt; mkdir -p ferramentas/registro
timeout 240 "${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64.exe}" --headless --path jogo --import > "$r" 2>&1 || { echo "FALHA ao importar"; tail -5 "$r"; exit 1; }
if grep -qE 'Parse Error|Failed to load script "res://(codigo|testes|assar)' "$r"; then echo "FALHA nos scripts"; grep -E 'Parse Error|at: GDScript' "$r" | awk '!v[$0]++' | head -20; exit 1; fi
timeout 120 "${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64.exe}" --headless --path jogo -s res://testes/compila.gd > "$r" 2>&1
grep -q '^PRONTO' "$r" || { echo "FALHA nos scripts"; grep -E 'Parse Error|at: GDScript|^FALHA' "$r" | awk '!v[$0]++' | head -${LINHAS:-30}; exit 1; }
echo "scripts ok"
